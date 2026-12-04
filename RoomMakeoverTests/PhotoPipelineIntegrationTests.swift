import Foundation
@testable import RoomMakeover
import UIKit
import XCTest

final class PhotoPipelineIntegrationTests: XCTestCase {
    @MainActor
    func testVisionProcessesAnEncodedPhoto() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 640, height: 480), format: format)
        let photo = renderer.jpegData(withCompressionQuality: 0.85) { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 640, height: 480))
            UIColor.white.setFill()
            context.fill(CGRect(x: 100, y: 120, width: 150, height: 90))
        }

        let result = await RoomPhotoAnalyzer.analyze(photo, longEdge: 384, mode: .vision)

        XCTAssertEqual(result.status, .classified, result.detail)
        XCTAssertNotEqual(result.verdict, .usable, "A simple graphic should not be accepted as a room.")
    }

    #if DEBUG
    func testBatchExportsEachCombinationEvenWhenAnInputIsInvalid() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let category = root.appending(path: "retake")
        try FileManager.default.createDirectory(at: category, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("corrupt JPEG".utf8).write(to: category.appending(path: "sample.jpg"))

        let csv = try await PhotoBenchmark.run(folder: root) { _, _ in }
        let rows = csv.split(whereSeparator: \.isNewline)

        XCTAssertEqual(rows.count, 7)
        XCTAssertEqual(rows.first, "photo_id,expected,method,long_edge_px,verdict,model_status,elapsed_ms")
        for mode in RoomPhotoMode.allCases {
            for size in [384, 768, 1280] {
                let expectedPrefix = "\"retake/sample.jpg\",\"retake\",\"\(mode.rawValue)\",\"\(size)\",\"retake\",\"invalidInput\","
                XCTAssertEqual(rows.filter { $0.hasPrefix(expectedPrefix) }.count, 1)
            }
        }
    }
    #endif
}
