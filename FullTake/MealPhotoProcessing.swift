import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

enum MealPhotoFormat: String, Codable, Sendable {
    case jpeg, heic

    var filename: String {
        "photo.\(filenameSuffix)"
    }

    var filenameSuffix: String { self == .heic ? "heic" : "jpg" }
}

enum MealVessel: String, Codable, Sendable {
    case plate, bowl, board, coaster
}

enum MealPhotoStyle: String, Codable, Sendable {
    case plated, paper, porcelain, original
}

struct PreparedMealPhoto: Sendable {
    enum Presentation: Sendable {
        case cutout(Cutout), paper, porcelain

        var style: MealPhotoStyle {
            switch self {
            case .cutout: .plated
            case .paper: .paper
            case .porcelain: .porcelain
            }
        }
    }

    struct Cutout: Sendable {
        let mask: Data
        let vessel: MealVessel
    }

    let original: Data
    let format: MealPhotoFormat
    let presentation: Presentation

    var cutout: Cutout? {
        if case let .cutout(value) = presentation { return value }
        return nil
    }

    init(original: Data, format: MealPhotoFormat, presentation: Presentation) {
        self.original = original
        self.format = format
        self.presentation = presentation
    }

    init(original: Data, format: MealPhotoFormat, cutout: Cutout?) {
        self.init(original: original, format: format, presentation: cutout.map(Presentation.cutout) ?? .paper)
    }
}

struct MealForeground: Sendable {
    let image: CGImage
    // Each occupied row's farthest edges from the crop center, as fractions of its width and height.
    let outline: [CGSize]
}

enum MealPhotoProcessing {
    private static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    private static let context = CIContext(options: [.cacheIntermediates: false])
    private static let storedMaxPixels = 1920

    static let warmUp: Void = {
        // Exercise the Vision request before the first full-resolution photo arrives.
        if let image = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
                                 space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)?.makeImage() {
            _ = try? segmentation(for: image)
        }
        _ = FoodCoverageModel.bundled
    }()

    static func prepare(_ data: Data, model: () -> MealSubjectModel? = { .bundled },
                        foodModel: () -> FoodCoverageModel? = { .bundled }) throws -> PreparedMealPhoto {
        let original = try prepareOriginal(data)
        let presentation = try preparePresentation(data, model: model, foodModel: foodModel)
        return PreparedMealPhoto(original: original.data, format: original.format, presentation: presentation)
    }

    static func prepareOriginal(_ data: Data) throws -> (data: Data, format: MealPhotoFormat) {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let normalized = downsample(source, maxPixels: storedMaxPixels) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try compactOriginal(data, source: source, normalized: normalized)
    }

    static func preparePresentation(_ data: Data, model: () -> MealSubjectModel? = { .bundled },
                                    foodModel: () -> FoodCoverageModel? = { .bundled }) throws -> PreparedMealPhoto.Presentation {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = downsample(source, maxPixels: 1024)
                ?? downsample(source, maxPixels: storedMaxPixels) else { return .paper }
        let coverage = try? foodModel()?.coverage(for: image)
        try Task.checkCancellation()
        let aspect = Double(image.width) / Double(image.height)
        if coverage?.hasDistributedDishes(aspect: aspect) == true { return .paper }

        let labels = classify(image)
        let segmentation = try? segmentation(for: image)
        try Task.checkCancellation()
        if let style = fullPhotoPresentation(labels: labels, aspect: aspect, coverage: coverage,
                                             multipleSubjects: (segmentation?.selected.count ?? 0) > 1
                                                 || segmentation?.hasOtherSubjects == true) {
            return style
        }
        let cutout = try? cutout(for: image, result: segmentation, model: model, coverage: coverage)
        try Task.checkCancellation()
        return cutout.map(PreparedMealPhoto.Presentation.cutout) ?? .paper
    }

    // Classify the whole scene before cropping. A pot and a small side dish can both look like soup.
    static func fullPhotoPresentation(labels: [String: Float], aspect: Double, coverage: FoodCoverageEvidence?,
                                      multipleSubjects: Bool) -> PreparedMealPhoto.Presentation? {
        func score(_ key: String) -> Float { labels[key] ?? 0 }
        let soup = score("soup")
        let ramen = score("ramen")
        if score("cookware") >= 0.35 || score("hot_pot") >= 0.25 || score("stew") >= 0.35 { return .paper }
        guard soup >= 0.3 || ramen >= 0.35 else { return nil }
        let noodles = ramen >= 0.35 || score("spaghetti") >= 0.2
            || (soup >= 0.8 && score("chopsticks") >= 0.3)
        guard !multipleSubjects, (0.70...1.40).contains(aspect), noodles,
              score("bowl") >= 0.5, score("cookware") < 0.12,
              coverage?.supportsBowl(aspect: aspect) == true else { return .paper }
        return .porcelain
    }

    private static func classify(_ image: CGImage) -> [String: Float] {
        let request = VNClassifyImageRequest()
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return Dictionary(request.results?.map { ($0.identifier, $0.confidence) } ?? [], uniquingKeysWith: max)
    }

    private static func compactOriginal(_ data: Data, source: CGImageSource, normalized: CGImage)
        throws -> (data: Data, format: MealPhotoFormat) {
        let originalFormat: MealPhotoFormat?
        switch CGImageSourceGetType(source) as String? {
        case UTType.jpeg.identifier: originalFormat = .jpeg
        case UTType.heic.identifier: originalFormat = .heic
        default: originalFormat = nil
        }
        if let heic = encode(normalized, as: .heic, quality: 0.88), originalFormat == nil || heic.count < data.count {
            return (heic, .heic)
        }
        if let originalFormat { return (data, originalFormat) }
        guard let jpeg = encode(normalized, as: .jpeg, quality: 0.94) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return (jpeg, .jpeg)
    }

    static func captureTimestamp(in data: Data, fallbackDate: Date, timeZone: TimeZone) -> (Date, TimeZone) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any],
              let value = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String else {
            return (fallbackDate, timeZone)
        }
        let offset = exif[kCGImagePropertyExifOffsetTimeOriginal as String] as? String
        let captureZone = offset.flatMap { TimeZone(identifier: "GMT" + $0) } ?? timeZone
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        formatter.timeZone = captureZone
        guard let capturedAt = formatter.date(from: value) else { return (fallbackDate, timeZone) }
        return (capturedAt, captureZone)
    }

    static func downsample(_ source: CGImageSource, maxPixels: Int) -> CGImage? {
        CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ] as CFDictionary)
    }

    static func encode(_ image: CGImage, as type: UTType, quality: Double? = nil) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else {
            return nil
        }
        let properties = quality.map { [kCGImageDestinationLossyCompressionQuality: $0] as CFDictionary }
        CGImageDestinationAddImage(destination, image, properties)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    struct MaskRegion {
        let bounds: CGRect
        let coverage: Double
        let edgeFraction: Double
        let borderContact: Double
        let centerDistance: Double
    }

    private struct MaskCounts {
        var count = 0
        var edges = 0
        var leftEdge = 0
        var rightEdge = 0
        var topEdge = 0
        var bottomEdge = 0
        var left = Int.max
        var right = 0
        var top = Int.max
        var bottom = 0
        var sumX = 0
        var sumY = 0

        mutating func add(x: Int, y: Int, width: Int, height: Int, edgeInset: Int) {
            count += 1
            if x < edgeInset || y < edgeInset || x >= width - edgeInset || y >= height - edgeInset { edges += 1 }
            if x == 0 { leftEdge += 1 }
            if x == width - 1 { rightEdge += 1 }
            if y == 0 { topEdge += 1 }
            if y == height - 1 { bottomEdge += 1 }
            left = min(left, x)
            right = max(right, x)
            top = min(top, y)
            bottom = max(bottom, y)
            sumX += x
            sumY += y
        }

        func region(width: Int, height: Int) -> MaskRegion? {
            guard count > 0 else { return nil }
            let bounds = CGRect(x: Double(left) / Double(width), y: Double(top) / Double(height),
                                width: Double(right - left + 1) / Double(width),
                                height: Double(bottom - top + 1) / Double(height))
            let centerX = Double(sumX) / Double(count * width)
            let centerY = Double(sumY) / Double(count * height)
            let borderContact = max(Double(max(leftEdge, rightEdge)) / Double(height),
                                    Double(max(topEdge, bottomEdge)) / Double(width))
            return MaskRegion(bounds: bounds, coverage: Double(count) / Double(width * height),
                              edgeFraction: Double(edges) / Double(count),
                              borderContact: borderContact,
                              centerDistance: hypot(centerX - 0.5, centerY - 0.5))
        }
    }

    private static func regions(in buffer: CVPixelBuffer) -> [Int: MaskRegion] {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent8 else { return [:] }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) else { return [:] }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        let edgeInset = max(2, min(width, height) / 90)
        var counts = Array(repeating: MaskCounts(), count: 256)
        for y in 0..<height {
            for x in 0..<width {
                let label = Int(base[y * stride + x])
                if label != 0 { counts[label].add(x: x, y: y, width: width, height: height, edgeInset: edgeInset) }
            }
        }
        return Dictionary(uniqueKeysWithValues: counts.enumerated().compactMap { index, count in
            count.region(width: width, height: height).map { (index, $0) }
        })
    }

    struct Segmentation {
        let handler: VNImageRequestHandler
        let observation: VNInstanceMaskObservation
        let selected: IndexSet
        let hasOtherSubjects: Bool
    }

    static func segmentation(for image: CGImage) throws -> Segmentation? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        request.revision = VNGenerateForegroundInstanceMaskRequestRevision1
        let handler = VNImageRequestHandler(cgImage: image, orientation: .up)
        try handler.perform([request])
        guard let observation = request.results?.first, !observation.allInstances.isEmpty else { return nil }
        let regions = regions(in: observation.instanceMask)
        let selected = IndexSet(observation.allInstances.filter { label in
            guard let region = regions[label] else { return false }
            return region.coverage >= 0.015 && region.centerDistance <= 0.36
        })
        let hasOtherSubjects = observation.allInstances.subtracting(selected).contains { label in
            (regions[label]?.coverage ?? 0) >= 0.035
        }
        return Segmentation(handler: handler, observation: observation, selected: selected, hasOtherSubjects: hasOtherSubjects)
    }

    static func mask(for instances: IndexSet, in result: Segmentation) throws -> CGImage? {
        let buffer = try result.observation.generateScaledMaskForImage(forInstances: instances, from: result.handler)
        let source = CIImage(cvPixelBuffer: buffer, options: [.colorSpace: NSNull()])
        let scale = min(1, 640 / max(source.extent.width, source.extent.height))
        let resized = source.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let width = Int(resized.extent.width.rounded())
        let height = Int(resized.extent.height.rounded())
        return renderMask(resized, width: width, height: height)
    }

    private static func renderMask(_ image: CIImage, width: Int, height: Int) -> CGImage? {
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let rowBytes = (width + 63) / 64 * 64
        var pixels = Data(count: rowBytes * height)
        pixels.withUnsafeMutableBytes { buffer in
            guard let base = buffer.baseAddress else { return }
            context.render(image.clampedToExtent(), toBitmap: base, rowBytes: rowBytes, bounds: bounds,
                           format: .L8, colorSpace: nil)
        }
        guard let provider = CGDataProvider(data: pixels as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: rowBytes,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: provider,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    static func renderedRegion(of mask: CGImage) -> MaskRegion? {
        guard let data = mask.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return nil }
        let width = mask.width
        let height = mask.height
        let edgeInset = max(2, min(width, height) / 90)
        var counts = MaskCounts()
        for y in 0..<height {
            for x in 0..<width where bytes[y * mask.bytesPerRow + x] >= 128 {
                counts.add(x: x, y: y, width: width, height: height, edgeInset: edgeInset)
            }
        }
        return counts.region(width: width, height: height)
    }

    private static func adjustedContrast(_ image: CGImage) -> CGImage? {
        let source = CIImage(cgImage: image)
        let adjusted = source.applyingFilter("CIColorControls", parameters: [kCIInputContrastKey: 1.19])
        return context.createCGImage(adjusted, from: source.extent)
    }

    private static func vessel(for image: CGImage, region: MaskRegion, subjects: Int,
                               preservesContainer: Bool) -> MealVessel? {
        let imageRect = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let scale = CGAffineTransform(scaleX: imageRect.width, y: imageRect.height)
        let bounds = region.bounds.applying(scale)
        let padded = bounds.insetBy(dx: -imageRect.width * 0.04, dy: -imageRect.height * 0.04)
        let cropped = image.cropping(to: padded.integral.intersection(imageRect)) ?? image
        let labels = classify(cropped)
        let food = labels["food"] ?? 0
        let drink = labels["drink"] ?? 0
        guard food >= 0.18 || drink >= 0.42 else { return nil }
        if !preservesContainer && (drink >= 0.45 || (labels["soup"] ?? 0) >= 0.36) { return nil }
        if containsHand(in: image, region: region.bounds) { return nil }

        if subjects > 1 { return .board }
        if drink >= 0.52 && drink > food + 0.15 { return .coaster }
        if (labels["soup"] ?? 0) >= 0.28 || (labels["stew"] ?? 0) >= 0.35 { return .bowl }
        let board = ["bread", "sandwich", "burger", "pizza", "sushi", "pastry", "baklava", "cutting_board"]
        if bounds.width > bounds.height * 1.55 || board.contains(where: { (labels[$0] ?? 0) >= 0.43 }) {
            return .board
        }
        if (labels["bowl"] ?? 0) >= 0.50 && (labels["plate"] ?? 0) < 0.60 { return .bowl }
        return .plate
    }

    private static func containsHand(in image: CGImage, region: CGRect) -> Bool {
        let request = VNDetectHumanHandPoseRequest()
        request.maximumHandCount = 2
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return request.results?.contains { hand in
            guard let points = try? hand.recognizedPoints(.all) else { return false }
            return points.values.filter {
                $0.confidence >= 0.45 && region.contains(CGPoint(x: $0.location.x, y: 1 - $0.location.y))
            }.count >= 5
        } ?? false
    }

    private struct Candidate {
        let mask: CGImage
        let region: MaskRegion
        let subjects: Int

        var canPlate: Bool {
            (0.08...0.79).contains(region.coverage) && region.centerDistance < 0.23
                && region.edgeFraction < 0.016 && region.borderContact < 0.17
        }
    }

    private static func candidate(from mask: CGImage, subjects: Int) -> Candidate? {
        guard let region = renderedRegion(of: mask) else { return nil }
        return Candidate(mask: mask, region: region, subjects: subjects)
    }

    private static func candidate(from result: Segmentation?) throws -> Candidate? {
        guard let result, !result.selected.isEmpty, !result.hasOtherSubjects,
              let mask = try mask(for: result.selected, in: result) else { return nil }
        return candidate(from: mask, subjects: result.selected.count)
    }

    private static func cutout(for image: CGImage, result: Segmentation?, model: () -> MealSubjectModel?,
                               coverage: FoodCoverageEvidence?) throws -> PreparedMealPhoto.Cutout? {
        let first = try candidate(from: result)
        var subjectMask: CGImage?
        var triedSubjectMask = false
        func subject() -> CGImage? {
            if !triedSubjectMask {
                subjectMask = try? model()?.mask(for: image)
                triedSubjectMask = true
            }
            return subjectMask
        }

        let initial = first.flatMap { originalCandidate(for: image, first: $0, subjectMask: subject) }
        if let initial, initial.canPlate {
            let preserved = coverage.map { meal in
                FoodCoverageEvidence.samples(in: initial.mask).map(meal.preservesMeal) ?? false
            } ?? true
            if preserved, let cutout = encodeCutout(initial, photo: image) { return cutout }
        }
        guard let coverage, coverage.canRecover else { return nil }
        var evidence = [UInt8](repeating: 0, count: FoodCoverageEvidence.side * FoodCoverageEvidence.side)
        var sources: [(mask: CGImage, samples: [UInt8], subjects: Int)] = []
        func assess(_ mask: CGImage?, subjects: Int) -> PreparedMealPhoto.Cutout? {
            guard let mask, let samples = FoodCoverageEvidence.samples(in: mask) else { return nil }
            if coverage.supportsFullSubject(samples),
               let candidate = candidate(from: mask, subjects: subjects), candidate.canPlate,
               let cutout = encodeCutout(candidate, photo: image) {
                return cutout
            }
            for index in evidence.indices { evidence[index] = max(evidence[index], samples[index]) }
            sources.append((mask, samples, subjects))
            return nil
        }

        try Task.checkCancellation()
        let full = result.flatMap { try? mask(for: $0.observation.allInstances, in: $0) }
        if let cutout = assess(full, subjects: result?.observation.allInstances.count ?? 1) { return cutout }
        try Task.checkCancellation()
        if let cutout = assess(try? paddedMask(for: image), subjects: 1) { return cutout }
        try Task.checkCancellation()
        if let cutout = assess(subject(), subjects: 1) { return cutout }

        guard let food = coverage.foodMask(supportedBy: evidence) else { return nil }
        if let cutout = cutout(from: food, keeping: nil, subjects: 1, coverage: coverage, photo: image) {
            return cutout
        }

        // Restore confirmed food only where another segmentation also sees foreground.
        let supportedFood = zip(food, evidence).map { $1 >= 102 ? $0 : 0 }
        for source in sources.reversed() {
            let combined = zip(source.samples, supportedFood).map { max($0, $1) }
            if coverage.supportsFullSubject(combined),
               let cutout = cutout(from: supportedFood, keeping: source.mask, subjects: source.subjects,
                                  coverage: coverage, photo: image) {
                return cutout
            }
        }
        return nil
    }

    private static func encodeCutout(_ candidate: Candidate, photo: CGImage,
                                     preservesContainer: Bool = true) -> PreparedMealPhoto.Cutout? {
        guard let style = vessel(for: photo, region: candidate.region, subjects: candidate.subjects,
                                 preservesContainer: preservesContainer),
              let data = encode(candidate.mask, as: .png) else { return nil }
        return .init(mask: data, vessel: style)
    }

    private static func cutout(from food: [UInt8], keeping existing: CGImage?, subjects: Int,
                               coverage: FoodCoverageEvidence, photo: CGImage) -> PreparedMealPhoto.Cutout? {
        guard let draft = FoodCoverageEvidence.image(from: food) else { return nil }
        let side: CGFloat = 384
        let original = CIImage(cgImage: photo).transformed(by: CGAffineTransform(
            scaleX: side / CGFloat(photo.width), y: side / CGFloat(photo.height)
        ))
        let small = CIImage(cgImage: draft, options: [.colorSpace: NSNull()])
        let filter = CIFilter.edgePreserveUpsample()
        filter.inputImage = original
        filter.smallImage = small
        filter.spatialSigma = 3
        filter.lumaSigma = 0.10
        let refined = filter.outputImage ?? small.transformed(by: CGAffineTransform(
            scaleX: side / CGFloat(draft.width), y: side / CGFloat(draft.height)
        ))
        let mask: CIImage
        if let existing {
            let previous = CIImage(cgImage: existing, options: [.colorSpace: NSNull()]).transformed(by: CGAffineTransform(
                scaleX: side / CGFloat(existing.width), y: side / CGFloat(existing.height)
            ))
            mask = refined.applyingFilter("CIMaximumCompositing", parameters: [kCIInputBackgroundImageKey: previous])
        } else {
            mask = refined
        }
        guard let rendered = renderMask(mask, width: Int(side), height: Int(side)),
              let samples = FoodCoverageEvidence.samples(in: rendered), coverage.preservesMeal(samples),
              let candidate = candidate(from: rendered, subjects: subjects), candidate.canPlate else { return nil }
        return encodeCutout(candidate, photo: photo, preservesContainer: existing != nil)
    }

    private static func paddedMask(for photo: CGImage) throws -> CGImage? {
        let source = CIImage(cgImage: photo)
        // Inference gets context beyond the frame, then its mask is aligned to the unchanged source.
        let extent = source.extent.insetBy(dx: -source.extent.width * 0.12, dy: -source.extent.height * 0.12).integral
        guard let padded = context.createCGImage(source.clampedToExtent(), from: extent),
              let result = try segmentation(for: padded),
              let mask = try mask(for: result.observation.allInstances, in: result) else { return nil }
        let insetX = (Double(mask.width) * -extent.minX / extent.width).rounded()
        let insetY = (Double(mask.height) * -extent.minY / extent.height).rounded()
        return mask.cropping(to: CGRect(x: insetX, y: insetY,
                                       width: Double(mask.width) - 2 * insetX, height: Double(mask.height) - 2 * insetY))
    }

    private static func originalCandidate(for image: CGImage, first: Candidate,
                                          subjectMask: () -> CGImage?) -> Candidate {
        if !first.canPlate,
           (0.17...0.30).contains(first.region.borderContact),
           let contrasted = adjustedContrast(image),
           let refined = try? candidate(from: segmentation(for: contrasted)), refined.canPlate,
           refined.region.borderContact < first.region.borderContact - 0.008,
           first.subjects == refined.subjects,
           (0.82...1.12).contains(refined.region.coverage / first.region.coverage) {
            return refined
        }
        if !first.canPlate, first.subjects == 1, first.region.coverage >= 0.24,
           first.region.centerDistance < 0.23, first.region.borderContact >= 0.17,
           let mask = subjectMask(), let recovered = candidate(from: mask, subjects: 1),
           recovered.region.borderContact < 0.08, recovered.region.coverage >= first.region.coverage * 0.30 {
            let bounds = recovered.region.bounds
            let overlap = bounds.intersection(first.region.bounds)
            let area = bounds.width * bounds.height
            if overlap.width * overlap.height >= area * 0.89, recovered.region.coverage >= area * 0.43 {
                return recovered
            }
        }
        return first
    }

    static func foreground(of image: CGImage, mask: CGImage, tracesOutline: Bool = false) -> MealForeground? {
        let width = mask.width
        let height = mask.height
        var pixels = [UInt8](repeating: 0, count: width * height)
        var rows: [CGRect] = []
        let bounds = pixels.withUnsafeMutableBytes { buffer -> CGRect? in
            guard let bitmap = CGContext(data: buffer.baseAddress, width: width, height: height,
                                         bitsPerComponent: 8, bytesPerRow: width,
                                         space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
            else { return nil }
            bitmap.draw(mask, in: CGRect(x: 0, y: 0, width: width, height: height))
            let samples = buffer.bindMemory(to: UInt8.self)
            var bounds = CGRect.null
            for y in 0..<height {
                let start = y * width
                let row = samples[start..<(start + width)]
                guard let first = row.firstIndex(where: { $0 > 24 }),
                      let last = row.lastIndex(where: { $0 > 24 }) else { continue }
                let occupied = CGRect(x: first - start, y: height - y - 1, width: last - first + 1, height: 1)
                bounds = bounds.union(occupied)
                if tracesOutline { rows.append(occupied) }
            }
            return bounds.isNull ? nil : bounds
        }
        guard let bounds else { return nil }
        let source = CIImage(cgImage: image)
        let scaleX = source.extent.width / CGFloat(width)
        let scaleY = source.extent.height / CGFloat(height)
        let alpha = CIImage(cgImage: mask, options: [.colorSpace: NSNull()])
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
            .clampedToExtent()
        let transform = CGAffineTransform(scaleX: scaleX, y: scaleY)
        let crop = bounds.applying(transform)
            .insetBy(dx: -2, dy: -2).integral.intersection(source.extent)
        let composite = source.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputMaskImageKey: alpha,
            kCIInputBackgroundImageKey: CIImage(color: .clear)
        ])
        guard let foreground = context.createCGImage(composite, from: crop, format: .RGBA8, colorSpace: colorSpace)
        else { return nil }
        let outline = rows.map { row in
            let line = row.applying(transform)
            return CGSize(
                width: max(crop.midX - line.minX, line.maxX - crop.midX) / crop.width,
                height: max(crop.midY - line.minY, line.maxY - crop.midY) / crop.height
            )
        }
        return MealForeground(image: foreground, outline: outline)
    }
}
