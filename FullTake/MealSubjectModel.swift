import CoreGraphics
import CoreML
import Foundation

struct MealSubjectModel {
    private static let side = 320
    private static let plane = side * side
    private let model: MLModel

    static let bundled: Self? = Bundle.main.url(forResource: "MealSubject", withExtension: "mlmodelc")
        .flatMap { try? Self(compiledModel: $0) }

    init(compiledModel url: URL) throws {
        model = try MLModel(contentsOf: url, configuration: MLModelConfiguration())
    }

    func mask(for image: CGImage) throws -> CGImage? {
        let side = Self.side
        let plane = Self.plane
        guard let input = MealModelInput(image, side: side),
              let normal = try prediction(input, flipped: false),
              let mirrored = try prediction(input, flipped: true) else { return nil }
        // A reflected image should produce the same silhouette after reversing the reflection.
        var union = 0
        var intersection = 0
        var mask = Data(count: plane)
        mask.withUnsafeMutableBytes { buffer in
            let bytes = buffer.bindMemory(to: UInt8.self)
            for y in 0..<side {
                let row = y * side
                for x in 0..<side {
                    let index = row + x
                    let first = normal[index]
                    let second = mirrored[row + side - x - 1]
                    if max(first, second) >= 0.5 { union += 1 }
                    if min(first, second) >= 0.5 { intersection += 1 }
                    let combined = (first + second) / 2
                    let alpha = min(1, max(0, (combined - 0.31) / 0.38))
                    bytes[index] = UInt8(alpha * 255)
                }
            }
        }
        guard union > 0, Double(intersection) / Double(union) >= 0.87,
              let provider = CGDataProvider(data: mask as CFData) else { return nil }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                       space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: provider,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    private func prediction(_ photo: MealModelInput, flipped: Bool) throws -> [Float]? {
        let side = Self.side
        let plane = Self.plane
        let input = try photo.array(mirrored: flipped)
        // These names are part of the converted model’s feature description.
        let features = try MLDictionaryFeatureProvider(dictionary: ["input_1": input])
        let prediction = try model.prediction(from: features)
        guard let result = prediction.featureValue(for: "var_2227")?.multiArrayValue,
              result.shape == [1, 1, NSNumber(value: side), NSNumber(value: side)],
              result.dataType == .float16 else { return nil }
        let rowStride = result.strides[2].intValue
        let colStride = result.strides[3].intValue
        var numbers = [Float](repeating: 0, count: plane)
        result.withUnsafeBufferPointer(ofType: Float16.self) { buffer in
            for y in 0..<side {
                for x in 0..<side { numbers[y * side + x] = Float(buffer[y * rowStride + x * colStride]) }
            }
        }
        guard numbers.allSatisfy(\.isFinite), let max = numbers.max(), let min = numbers.min(),
              max >= 0.65, max - min > 0.25 else { return nil }
        return numbers.map { ($0 - min) / (max - min) }
    }
}


struct MealModelInput {
    private let pixels: [UInt8]
    private let side: Int

    init?(_ image: CGImage, side: Int) {
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let rendered = pixels.withUnsafeMutableBytes { buffer in
            guard let bitmap = CGContext(data: buffer.baseAddress, width: side, height: side,
                                         bitsPerComponent: 8, bytesPerRow: side * 4,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                         bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            bitmap.interpolationQuality = .high
            bitmap.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard rendered else { return nil }
        self.pixels = pixels
        self.side = side
    }

    func array(mirrored: Bool) throws -> MLMultiArray {
        let input = try MLMultiArray(shape: [1, 3, NSNumber(value: side), NSNumber(value: side)], dataType: .float32)
        let means: [Float] = [0.485, 0.456, 0.406]
        let deviations: [Float] = [0.229, 0.224, 0.225]
        input.withUnsafeMutableBufferPointer(ofType: Float.self) { buffer, strides in
            for channel in 0..<3 {
                let mean = means[channel]
                let deviation = deviations[channel]
                let offset = channel * strides[1]
                for y in 0..<side {
                    let row = y * side
                    for x in 0..<side {
                        let sourceX = mirrored ? side - x - 1 : x
                        let sample = Float(pixels[(row + sourceX) * 4 + channel]) / 255
                        buffer[offset + y * strides[2] + x * strides[3]] = (sample - mean) / deviation
                    }
                }
            }
        }
        return input
    }
}
