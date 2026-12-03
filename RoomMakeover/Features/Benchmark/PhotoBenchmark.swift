#if DEBUG
import Foundation

enum PhotoBenchmark {
    enum DatasetError: LocalizedError {
        case empty

        var errorDescription: String? {
            "Add HEIC, JPEG or PNG photos to usable, unsupported or retake subfolders."
        }
    }

    private struct Sample {
        let label: String
        let file: URL
    }

    private static let sizes = [384, 768, 1280]

    nonisolated static func run(
        folder: URL,
        progress: @escaping @Sendable (Int, Int) async -> Void
    ) async throws -> String {
        let hasScopedAccess = folder.startAccessingSecurityScopedResource()
        defer {
            if hasScopedAccess { folder.stopAccessingSecurityScopedResource() }
        }

        let samples = try loadSamples(from: folder)
        guard !samples.isEmpty else { throw DatasetError.empty }

        let modes = RoomPhotoMode.allCases
        let total = samples.count * sizes.count * modes.count
        var completed = 0
        var rows = ["photo_id,expected,method,long_edge_px,verdict,model_status,elapsed_ms"]
        await progress(completed, total)

        for sample in samples {
            try Task.checkCancellation()
            let data = readPhoto(sample.file)
            for mode in modes {
                for size in sizes {
                    try Task.checkCancellation()
                    let row = await benchmark(sample, data: data, mode: mode, size: size)
                    rows.append(row)
                    completed += 1
                    await progress(completed, total)
                }
            }
        }

        try Task.checkCancellation()
        return rows.joined(separator: "\n") + "\n"
    }

    private static func loadSamples(from folder: URL) throws -> [Sample] {
        let fileManager = FileManager.default
        let extensions = Set(["heic", "heif", "jpg", "jpeg", "png"])
        var samples: [Sample] = []

        for label in ["usable", "unsupported", "retake"] {
            let directory = folder.appending(path: label, directoryHint: .isDirectory)
            guard fileManager.fileExists(atPath: directory.path) else { continue }
            let files = try fileManager.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.isRegularFileKey], options: .skipsHiddenFiles
            )
            for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                guard extensions.contains(file.pathExtension.lowercased()),
                      try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
                else { continue }
                samples.append(Sample(label: label, file: file))
            }
        }
        return samples
    }

    private static func readPhoto(_ file: URL) -> Data? {
        guard let bytes = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              bytes <= RoomPhotoAnalyzer.maximumSourceBytes else { return nil }
        return try? Data(contentsOf: file, options: .mappedIfSafe)
    }

    private static func benchmark(_ sample: Sample, data: Data?, mode: RoomPhotoMode, size: Int) async -> String {
        let fields = [
            sample.label + "/" + sample.file.lastPathComponent,
            sample.label,
            mode.rawValue,
            String(size)
        ]
        guard let data else { return csv(fields + ["retake", "unreadableOrOversize", ""]) }

        let result = await RoomPhotoAnalyzer.analyze(data, longEdge: size, mode: mode)
        return csv(fields + [result.verdict.rawValue, result.status.rawValue, String(result.elapsedMilliseconds)])
    }

    private static func csv(_ fields: [String]) -> String {
        fields.map { field in
            "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }.joined(separator: ",")
    }
}
#endif
