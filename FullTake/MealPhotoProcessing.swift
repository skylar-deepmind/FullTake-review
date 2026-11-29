import CoreImage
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

struct PreparedMealPhoto: Sendable {
    struct Cutout: Sendable {
        let mask: Data
        let vessel: MealVessel
    }

    let original: Data
    let format: MealPhotoFormat
    let cutout: Cutout?
}

enum MealPhotoProcessing {
    private static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    private static let context = CIContext(options: [.cacheIntermediates: false])
    static let storedMaxPixels = 2560

    static func prepare(_ data: Data, model: () -> MealSubjectModel? = { .bundled }) throws -> PreparedMealPhoto {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let normalized = downsample(source, maxPixels: storedMaxPixels) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let original = compactOriginal(data, normalized: normalized)
        let analysisImage = downsample(source, maxPixels: 1024) ?? normalized
        let cutout = try? cutout(for: analysisImage, model: model)
        return PreparedMealPhoto(original: original.data, format: original.format, cutout: cutout)
    }

    static func compactOriginal(_ jpeg: Data, normalized: CGImage) -> (data: Data, format: MealPhotoFormat) {
        if let heic = encode(normalized, as: .heic, quality: 0.88), heic.count < jpeg.count {
            return (heic, .heic)
        }
        return (jpeg, .jpeg)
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
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let rowBytes = (width + 63) / 64 * 64
        var pixels = Data(count: rowBytes * height)
        pixels.withUnsafeMutableBytes { buffer in
            guard let base = buffer.baseAddress else { return }
            context.render(resized.clampedToExtent(), toBitmap: base, rowBytes: rowBytes, bounds: bounds,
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

    private static func vessel(for image: CGImage, region: MaskRegion, subjects: Int) -> MealVessel? {
        let imageRect = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let scale = CGAffineTransform(scaleX: imageRect.width, y: imageRect.height)
        let bounds = region.bounds.applying(scale)
        let padded = bounds.insetBy(dx: -imageRect.width * 0.04, dy: -imageRect.height * 0.04)
        let cropped = image.cropping(to: padded.integral.intersection(imageRect)) ?? image
        let request = VNClassifyImageRequest()
        try? VNImageRequestHandler(cgImage: cropped).perform([request])
        let labels = Dictionary(request.results?.map { ($0.identifier, $0.confidence) } ?? [], uniquingKeysWith: max)
        let food = labels["food"] ?? 0
        let drink = labels["drink"] ?? 0
        guard food >= 0.18 || drink >= 0.42 else { return nil }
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

    private static func candidate(for image: CGImage) throws -> Candidate? {
        guard let result = try segmentation(for: image), !result.selected.isEmpty,
              !result.hasOtherSubjects, let mask = try mask(for: result.selected, in: result),
              let region = renderedRegion(of: mask) else { return nil }
        return Candidate(mask: mask, region: region, subjects: result.selected.count)
    }

    static func cutout(for image: CGImage, model: () -> MealSubjectModel?) throws -> PreparedMealPhoto.Cutout? {
        guard let first = try candidate(for: image) else { return nil }
        var candidate = first
        if !first.canPlate,
           (0.17...0.30).contains(first.region.borderContact),
           let contrasted = adjustedContrast(image),
           let refined = try? Self.candidate(for: contrasted), refined.canPlate,
           refined.region.borderContact < first.region.borderContact - 0.008,
           first.subjects == refined.subjects,
           (0.82...1.12).contains(refined.region.coverage / first.region.coverage) {
            candidate = refined
        }
        if !candidate.canPlate, let alternative = recoveredCandidate(for: image, from: first, model: model) {
            candidate = alternative
        }
        guard candidate.canPlate,
              let style = vessel(for: image, region: candidate.region, subjects: candidate.subjects),
              let data = encode(candidate.mask, as: .png) else { return nil }
        return PreparedMealPhoto.Cutout(mask: data, vessel: style)
    }

    private static func recoveredCandidate(for image: CGImage, from original: Candidate,
                                           model: () -> MealSubjectModel?) -> Candidate? {
        guard original.subjects == 1, original.region.coverage >= 0.24,
              original.region.centerDistance < 0.23, original.region.borderContact >= 0.17,
              let model = model(), let mask = try? model.mask(for: image), let region = renderedRegion(of: mask),
              region.borderContact < 0.08, region.coverage >= original.region.coverage * 0.30
        else { return nil }
        let bounds = region.bounds
        let overlap = bounds.intersection(original.region.bounds)
        let area = bounds.width * bounds.height
        guard overlap.width * overlap.height >= area * 0.89, region.coverage >= area * 0.43 else { return nil }
        return Candidate(mask: mask, region: region, subjects: 1)
    }

    static func foreground(of image: CGImage, mask: CGImage) -> CGImage? {
        let width = mask.width
        let height = mask.height
        var pixels = [UInt8](repeating: 0, count: width * height)
        let bounds = pixels.withUnsafeMutableBytes { buffer -> CGRect? in
            guard let bitmap = CGContext(data: buffer.baseAddress, width: width, height: height,
                                         bitsPerComponent: 8, bytesPerRow: width,
                                         space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
            else { return nil }
            bitmap.draw(mask, in: CGRect(x: 0, y: 0, width: width, height: height))
            let samples = buffer.bindMemory(to: UInt8.self)
            var left = width
            var right = -1
            var top = height
            var bottom = -1
            for y in 0..<height {
                for x in 0..<width where samples[y * width + x] > 24 {
                    left = min(left, x)
                    right = max(right, x)
                    top = min(top, y)
                    bottom = max(bottom, y)
                }
            }
            guard right >= left, bottom >= top else { return nil }
            return CGRect(x: left, y: height - bottom - 1, width: right - left + 1, height: bottom - top + 1)
        }
        guard let bounds else { return nil }
        let source = CIImage(cgImage: image)
        let scaleX = source.extent.width / CGFloat(width)
        let scaleY = source.extent.height / CGFloat(height)
        let alpha = CIImage(cgImage: mask, options: [.colorSpace: NSNull()])
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
            .clampedToExtent()
        let crop = bounds.applying(CGAffineTransform(scaleX: scaleX, y: scaleY))
            .insetBy(dx: -2, dy: -2).integral.intersection(source.extent)
        let composite = source.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputMaskImageKey: alpha,
            kCIInputBackgroundImageKey: CIImage(color: .clear)
        ])
        return context.createCGImage(composite, from: crop, format: .RGBA8, colorSpace: colorSpace)
    }
}
