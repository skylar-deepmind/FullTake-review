import Foundation
import ImageIO
import UniformTypeIdentifiers

// Run against a directory of original JPEGs. The outputs are local test evidence.
@main
struct MealPhotoBenchmark {
    struct Result: Encodable {
        let image: String
        let rawSubjects: Int
        let style: MealPhotoStyle
        let vessel: MealVessel?
        let sourceBytes: Int
        let storedBytes: Int
        let maskBytes: Int
        let storedFormat: MealPhotoFormat
        let milliseconds: Int
    }

    static func main() throws {
        guard CommandLine.arguments.count == 3 else {
            throw CocoaError(.fileReadInvalidFileName)
        }
        let input = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let manager = FileManager.default
        try manager.createDirectory(at: output, withIntermediateDirectories: true)
        let photos = try manager.contentsOfDirectory(at: input, includingPropertiesForKeys: nil)
            .filter { ["jpg", "jpeg"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let modelPath = ProcessInfo.processInfo.environment["FULLTAKE_PHOTO_MODEL"]
        let model = try modelPath.map { try MealSubjectModel(compiledModel: URL(fileURLWithPath: $0)) }
        let foodPath = ProcessInfo.processInfo.environment["FULLTAKE_FOOD_MODEL"]
        let foodModel = try foodPath.map { try FoodCoverageModel(compiledModel: URL(fileURLWithPath: $0)) }
        let results = try photos.map { url in
            try autoreleasepool { try process(url, in: output, model: model, foodModel: foodModel) }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(results).write(to: output.appending(path: "results.json"))
        print("Processed \(results.count) photos and plated \(results.filter { $0.vessel != nil }.count).")
    }

    private static func process(_ url: URL, in output: URL, model: MealSubjectModel?,
                                foodModel: FoodCoverageModel?) throws -> Result {
        let name = url.deletingPathExtension().lastPathComponent
        let raw = try Data(contentsOf: url)
        let start = Date.now
        let prepared = try MealPhotoProcessing.prepare(raw, model: { model }, foodModel: { foodModel })
        let time = Int(Date.now.timeIntervalSince(start) * 1_000)
        let photoFolder = output.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: photoFolder, withIntermediateDirectories: true)
        try prepared.original.write(to: photoFolder.appending(path: prepared.format.filename))
        if let cutout = prepared.cutout {
            try cutout.mask.write(to: photoFolder.appending(path: "mask.png"))
        }

        guard let source = CGImageSourceCreateWithData(raw as CFData, nil),
              let analysis = MealPhotoProcessing.downsample(source, maxPixels: 1024) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let baseline = try? MealPhotoProcessing.segmentation(for: analysis)
        if let baseline {
            let all = baseline.observation.allInstances
            if let mask = try? MealPhotoProcessing.mask(for: all, in: baseline) {
                try saveCutout(analysis, mask: mask, to: photoFolder.appending(path: "baseline.png"))
            }
        }
        if let cutout = prepared.cutout,
           let maskSource = CGImageSourceCreateWithData(cutout.mask as CFData, nil),
           let mask = CGImageSourceCreateImageAtIndex(maskSource, 0, nil) {
            try saveCutout(analysis, mask: mask, to: photoFolder.appending(path: "approved.png"))
        }
        return Result(image: url.lastPathComponent, rawSubjects: baseline?.observation.allInstances.count ?? 0,
                      style: prepared.presentation.style, vessel: prepared.cutout?.vessel,
                      sourceBytes: raw.count, storedBytes: prepared.original.count,
                      maskBytes: prepared.cutout?.mask.count ?? 0, storedFormat: prepared.format, milliseconds: time)
    }

    private static func saveCutout(_ photo: CGImage, mask: CGImage, to url: URL) throws {
        if let foreground = MealPhotoProcessing.foreground(of: photo, mask: mask),
           let data = MealPhotoProcessing.encode(foreground.image, as: .png) {
            try data.write(to: url)
        }
    }
}
