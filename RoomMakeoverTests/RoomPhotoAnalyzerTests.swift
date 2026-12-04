import Foundation
@testable import RoomMakeover
import XCTest

final class RoomPhotoAnalyzerTests: XCTestCase {
    func testSceneAliasesAreNormalized() {
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("living_room, sitting room", 0.8)]), .usable)
    }

    func testIncidentalPersonDoesNotRejectRoom() {
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("living_room", 0.77), ("person", 0.8)]), .usable)
    }

    func testExteriorsAndPortraitsAreUnsupported() {
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("garden", 0.8)]), .unsupported)
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("portrait", 0.8)]), .unsupported)
    }

    func testWeakOrConflictingEvidenceAsksForRetake() {
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("living_room", 0.1)]), .retake)
        XCTAssertEqual(RoomPhotoAnalyzer.classify([("living_room", 0.53), ("portrait", 0.56)]), .retake)
        XCTAssertEqual(RoomPhotoAnalyzer.classify([]), .retake)
    }

    func testCorruptPhotoAsksForRetake() async {
        let outcome = await RoomPhotoAnalyzer.analyze(Data("not an image".utf8))
        XCTAssertEqual(outcome.verdict, .retake)
    }
}
