@testable import RoomMakeover
import XCTest

final class RoomAdviceGeneratorTests: XCTestCase {
    func testRequestTrimsKeepItemAndRejectsBlankInput() {
        XCTAssertNil(RoomAdviceRequest(keepItem: " \n ", goal: .moreOpen))
        XCTAssertEqual(
            RoomAdviceRequest(keepItem: "  grey sofa  ", goal: .moreOpen),
            RoomAdviceRequest(keepItem: "grey sofa", goal: .moreOpen)
        )
    }

    func testMoreOpenAdviceIsDeterministicAndCaveated() throws {
        let request = try XCTUnwrap(RoomAdviceRequest(keepItem: "grey sofa", goal: .moreOpen))
        let advice = RoomAdviceGenerator.generate(for: request)

        XCTAssertEqual(advice.count, 3)
        XCTAssertEqual(advice, RoomAdviceGenerator.generate(for: request))
        XCTAssertTrue(advice.joinedText.contains("grey sofa"))
        XCTAssertTrue(advice.joinedText.localizedCaseInsensitiveContains("measure or walk"))
        XCTAssertFalse(advice.joinedText.localizedCaseInsensitiveContains("will fit"))
    }

    func testLessClutteredAdviceUsesTheChosenItemWithoutFitClaims() throws {
        let request = try XCTUnwrap(RoomAdviceRequest(keepItem: "bookcase", goal: .lessCluttered))
        let advice = RoomAdviceGenerator.generate(for: request)

        XCTAssertEqual(advice.count, 3)
        XCTAssertEqual(advice.first?.title, "Make bookcase the anchor")
        XCTAssertTrue(advice.joinedText.contains("bookcase"))
        XCTAssertFalse(advice.joinedText.localizedCaseInsensitiveContains("is visible"))
        XCTAssertFalse(advice.joinedText.localizedCaseInsensitiveContains("will fit"))
    }
}

private extension Array where Element == RoomAdviceStep {
    var joinedText: String { map { "\($0.title) \($0.detail)" }.joined(separator: " ") }
}
