import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct SatietySheet: Sendable {
    static let maximumInputBytes = 30 * 1_024 * 1_024
    let tiles: [Data]

    enum ImportError: Error, Equatable {
        case png, photoNeedsOriginal, size, opaque, empty(Fullness), edges(Fullness), unreadable, tooLarge
    }

    static func readInput(from url: URL) throws -> Data {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let data = try file.read(upToCount: maximumInputBytes + 1) ?? Data()
        guard data.count <= maximumInputBytes else { throw ImportError.tooLarge }
        return data
    }

    static func read(_ data: Data) throws -> Self {
        guard data.count <= maximumInputBytes else { throw ImportError.tooLarge }
        guard hasPNGSignature(data) else { throw ImportError.png }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == UTType.png.identifier,
              CGImageSourceGetCount(source) == 1,
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = info[kCGImagePropertyPixelWidth] as? Int,
              let height = info[kCGImagePropertyPixelHeight] as? Int else { throw ImportError.unreadable }
        guard width >= 768, height >= 256, Double(width) / Double(height) >= 1.45 else { throw ImportError.size }
        guard width <= 16_384, height <= 16_384 else { throw ImportError.tooLarge }
        let limit = min(width, 1_536)
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: limit
        ] as CFDictionary) else { throw ImportError.unreadable }

        let size = CGSize(width: image.width, height: image.height)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let format = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        guard let canvas = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                     bytesPerRow: image.width * 4, space: colorSpace, bitmapInfo: format),
              let bytes = canvas.data?.assumingMemoryBound(to: UInt8.self) else { throw ImportError.unreadable }
        canvas.draw(image, in: CGRect(origin: .zero, size: size))

        let corners = [(0, 0), (image.width - 1, 0), (0, image.height - 1), (image.width - 1, image.height - 1)]
        guard corners.allSatisfy({ bytes[($0.1 * image.width + $0.0) * 4 + 3] <= 4 }) else {
            throw ImportError.opaque
        }

        let panels = try Fullness.allCases.map {
            try bounds(for: $0, pixels: bytes, width: image.width, height: image.height)
        }
        let longest = panels.map { max($0.width, $0.height) }.max() ?? 1
        let scale = 316 / longest
        let tiles = try panels.map { panel -> Data in
            guard let crop = image.cropping(to: panel),
                  let tile = CGContext(data: nil, width: 384, height: 384, bitsPerComponent: 8,
                                       bytesPerRow: 384 * 4, space: colorSpace, bitmapInfo: format) else {
                throw ImportError.unreadable
            }
            let width = panel.width * scale
            let height = panel.height * scale
            tile.interpolationQuality = .high
            tile.draw(crop, in: CGRect(x: (384 - width) / 2, y: (384 - height) / 2, width: width, height: height))
            guard let result = tile.makeImage() else { throw ImportError.unreadable }
            let data = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
                throw ImportError.unreadable
            }
            CGImageDestinationAddImage(destination, result, nil)
            guard CGImageDestinationFinalize(destination) else { throw ImportError.unreadable }
            return data as Data
        }
        return Self(tiles: tiles)
    }

    static func hasPNGSignature(_ data: Data) -> Bool {
        data.starts(with: [137, 80, 78, 71, 13, 10, 26, 10])
    }

    private static func bounds(for fullness: Fullness, pixels: UnsafePointer<UInt8>,
                               width: Int, height: Int) throws -> CGRect {
        let index = fullness.carouselIndex
        let start = Int((Double(index * width) / 3).rounded())
        let end = Int((Double((index + 1) * width) / 3).rounded())
        let columnWidth = end - start
        var left = end, top = height, right = -1, bottom = -1, count = 0

        for y in 0..<height {
            for x in start..<end where pixels[(y * width + x) * 4 + 3] >= 32 {
                left = min(left, x)
                top = min(top, y)
                right = max(right, x)
                bottom = max(bottom, y)
                count += 1
            }
        }

        let subjectWidth = right - left + 1, subjectHeight = bottom - top + 1
        guard count >= columnWidth * height / 100,
              max(subjectWidth, subjectHeight) >= min(columnWidth, height) / 5 else { throw ImportError.empty(fullness) }
        let safeX = max(2, Int((Double(columnWidth) * 0.035).rounded()))
        let safeY = max(2, Int((Double(height) * 0.035).rounded()))
        guard left - start >= safeX, end - right - 1 >= safeX,
              top >= safeY, height - bottom - 1 >= safeY else { throw ImportError.edges(fullness) }
        return CGRect(x: left - 2, y: top - 2, width: subjectWidth + 4, height: subjectHeight + 4)
    }
}
