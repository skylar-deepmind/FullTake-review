import CoreGraphics
import CoreML
import Foundation

struct FoodCoverageModel {
    static let inputSize = 384
    static let maskSize = 96
    private let model: MLModel

    init(compiledModel url: URL) throws {
        model = try MLModel(contentsOf: url, configuration: MLModelConfiguration())
    }

    static let bundled: Self? = Bundle.main.url(forResource: "FoodCoverage", withExtension: "mlmodelc")
        .flatMap { try? Self(compiledModel: $0) }

    func coverage(for image: CGImage) throws -> FoodCoverageEvidence? {
        guard let input = MealModelInput(image, side: Self.inputSize),
              let normal = try prediction(input, mirrored: false),
              let mirror = try prediction(input, mirrored: true) else { return nil }
        return FoodCoverageEvidence(normal: normal, mirrored: mirror)
    }

    private func prediction(_ photo: MealModelInput, mirrored: Bool) throws -> [UInt8]? {
        let input = try photo.array(mirrored: mirrored)
        let inputFeatures = try MLDictionaryFeatureProvider(dictionary: ["photo": input])
        let output = try model.prediction(from: inputFeatures)
        let size = Self.maskSize
        guard let probabilities = output.featureValue(for: "food")?.multiArrayValue,
              probabilities.shape == [1, 1, NSNumber(value: size), NSNumber(value: size)],
              probabilities.dataType == .float16 else { return nil }
        let rowStride = probabilities.strides[2].intValue
        let columnStride = probabilities.strides[3].intValue
        return probabilities.withUnsafeBufferPointer(ofType: Float16.self) { buffer in
            var mask = [UInt8](repeating: 0, count: size * size)
            for y in 0..<size {
                for x in 0..<size {
                    let sourceX = mirrored ? size - x - 1 : x
                    let probability = Float(buffer[y * rowStride + sourceX * columnStride])
                    if probability.isFinite {
                        mask[y * size + x] = UInt8(clamping: Int(probability * 255))
                    }
                }
            }
            return mask
        }
    }
}

/// Food probabilities are compared in original photo coordinates before a mask is accepted.
struct FoodCoverageEvidence {
    static let side = FoodCoverageModel.maskSize
    private static let minimumComponentSize = 32
    private let confidence: [UInt8]
    private let mean: [UInt8]
    private let components: [[Int]]
    private let count: Int
    private let agreement: Double

    init(normal: [UInt8], mirrored: [UInt8]) {
        confidence = zip(normal, mirrored).map { min($0, $1) }
        mean = zip(normal, mirrored).map { UInt8((Int($0) + Int($1)) / 2) }
        components = Self.connectedComponents(confidence.map { $0 >= 174 })
        count = components.reduce(0) { $0 + $1.count }
        var union = 0
        var shared = 0
        for index in normal.indices {
            if max(normal[index], mirrored[index]) >= 128 { union += 1 }
            if min(normal[index], mirrored[index]) >= 128 { shared += 1 }
        }
        agreement = Double(shared) / Double(max(union, 1))
    }

    // Count substantial disconnected portions, ignoring small garnishes.
    func hasDistributedDishes(aspect: Double) -> Bool {
        let substantial = components.filter { $0.count >= max(100, count / 12) }
        guard substantial.count >= 3, (substantial.map(\.count).max() ?? 0) * 2 <= count else { return false }
        // Several foods clustered on one plate can still use its complete cutout.
        let centered = substantial.reduce(0) { $0 + centeredCount($1, aspect: aspect, radius: 0.40) }
        return centered * 10 < count * 8
    }

    func supportsBowl(aspect: Double) -> Bool {
        // The mask is square, but distance to the rim must be measured in photo coordinates.
        guard agreement >= 0.75, count >= Self.side * Self.side / 4,
              let main = components.max(by: { $0.count < $1.count }), main.count * 10 >= count * 9 else {
            return false
        }
        return centeredCount(main, aspect: aspect, radius: 0.46) * 4 >= count * 3
    }

    private func centeredCount(_ indices: [Int], aspect: Double, radius: Double) -> Int {
        let center = Double(Self.side - 1) / 2
        let radius = Double(Self.side) * radius
        return indices.count { index in
            let x = (Double(index % Self.side) - center) * max(1, aspect)
            let y = (Double(index / Self.side) - center) * max(1, 1 / aspect)
            return x * x + y * y <= radius * radius
        }
    }

    var canRecover: Bool {
        count >= 784 && Self.longestBorderRun(confidence, at: 151) < 6
    }

    func preservesMeal(_ mask: [UInt8]) -> Bool {
        guard Self.longestBorderRun(mask, at: 97) < 14, !hasClippedFoodContour(in: mask) else { return false }
        if count == 0 { return true }
        let nearby = Self.expanded(mask.map { $0 >= 128 })
        var totalKept = 0
        for component in components {
            let kept = component.reduce(0) { $0 + (nearby[$1] ? 1 : 0) }
            guard kept * 100 >= component.count * 77 else { return false }
            totalKept += kept
        }
        return totalKept * 100 >= count * 94
    }

    func supportsFullSubject(_ mask: [UInt8]) -> Bool {
        let visible = mask.count(where: { $0 >= 128 })
        guard count * 100 >= visible * 23, preservesMeal(mask) else { return false }
        return Self.connectedComponents(mask.map { $0 >= 128 }).allSatisfy { component in
            component.count(where: { confidence[$0] >= 140 }) >= min(8, component.count / 4)
        }
    }

    func foodMask(supportedBy evidence: [UInt8]) -> [UInt8]? {
        guard agreement >= 0.84 else { return nil }
        let alpha = mean.map { Self.opacity($0, low: 59, span: 107) }
        var subject = Array(repeating: false, count: alpha.count)
        for component in Self.connectedComponents(alpha.map({ $0 >= 128 })) {
            let confirmed = component.count(where: { confidence[$0] >= 174 })
            if confirmed >= min(15, Int(Double(component.count) * 0.16)) {
                for index in component { subject[index] = true }
            }
        }
        let rim = Self.expanded(subject)
        let nearby = Self.expanded(rim)
        var combined = alpha
        var supported = 0
        var foreground = 0
        for index in combined.indices {
            guard nearby[index] else {
                combined[index] = 0
                continue
            }
            let edge = Int(Self.opacity(evidence[index], low: 77, span: 128))
            let food = Int(Self.opacity(mean[index], low: 31, span: 61))
            let refinement = edge * food / (rim[index] ? 255 : 510)
            combined[index] = max(combined[index], UInt8(refinement))
            if combined[index] >= 128 {
                foreground += 1
                if evidence[index] >= 102 { supported += 1 }
            }
        }
        let retained = components.reduce(0) { total, component in
            total + component.count(where: { combined[$0] >= 128 })
        }
        guard foreground > 0, supported * 100 >= foreground * 86,
              retained * 100 >= count * 96, preservesMeal(combined) else { return nil }
        return combined
    }

    static func samples(in mask: CGImage) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: side * side)
        let rendered = pixels.withUnsafeMutableBytes { buffer in
            guard let bitmap = CGContext(data: buffer.baseAddress, width: side, height: side,
                                         bitsPerComponent: 8, bytesPerRow: side,
                                         space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0) else { return false }
            bitmap.interpolationQuality = .medium
            bitmap.draw(mask, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        return rendered ? pixels : nil
    }

    static func image(from mask: [UInt8]) -> CGImage? {
        guard let source = CGDataProvider(data: Data(mask) as CFData) else { return nil }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: source,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    private static func opacity(_ value: UInt8, low: Int, span: Int) -> UInt8 {
        UInt8(clamping: (Int(value) - low) * 255 / span)
    }

    private static func expanded(_ pixels: [Bool]) -> [Bool] {
        var output = pixels
        for index in pixels.indices where pixels[index] {
            let x = index % side
            let y = index / side
            for row in max(0, y - 1)...min(side - 1, y + 1) {
                for column in max(0, x - 1)...min(side - 1, x + 1) {
                    output[row * side + column] = true
                }
            }
        }
        return output
    }

    private static func connectedComponents(_ pixels: [Bool]) -> [[Int]] {
        var remaining = pixels
        var components: [[Int]] = []
        for first in remaining.indices where remaining[first] {
            var component = [first]
            var index = 0
            remaining[first] = false
            while index < component.count {
                let current = component[index]
                let x = current % side
                let y = current / side
                for row in max(0, y - 1)...min(side - 1, y + 1) {
                    for column in max(0, x - 1)...min(side - 1, x + 1) {
                        let neighbor = row * side + column
                        if remaining[neighbor] {
                            component.append(neighbor)
                            remaining[neighbor] = false
                        }
                    }
                }
                index += 1
            }
            if component.count >= minimumComponentSize { components.append(component) }
        }
        return components
    }

    private func hasClippedFoodContour(in mask: [UInt8]) -> Bool {
        let side = Self.side
        let last = side - 1
        let sides = [(0, 1, side), (last * side, 1, -side), (0, side, 1), (last, side, -1)]
        for (start, across, inward) in sides {
            for inset in 1...6 {
                var run = 0
                for step in 0..<side {
                    let outside = start + step * across + (inset - 1) * inward
                    let inside = outside + 3 * inward
                    let clipped = mask[outside] <= 57 && mask[inside] >= 185
                        && confidence[outside] >= 151 && confidence[inside] >= 166
                    run = clipped ? run + 1 : 0
                    if run >= 17 { return true }
                }
            }
        }
        return false
    }

    private static func longestBorderRun(_ pixels: [UInt8], at threshold: UInt8) -> Int {
        let last = side - 1
        // Read the four outer rows or columns. A sustained run at the frame is a clipped edge.
        let directions = [(0, 1), (last * side, 1), (0, side), (last, side)]
        var longest = 0
        for (start, stride) in directions {
            var length = 0
            for i in 0..<side {
                length = pixels[start + i * stride] >= threshold ? length + 1 : 0
                longest = max(longest, length)
            }
        }
        return longest
    }
}
