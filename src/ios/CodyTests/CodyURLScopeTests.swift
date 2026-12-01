import XCTest
@testable import Cody

/// [T-ios-codyurl-cross-session-isolation] Scope rules shared by the UI
/// resolver and the `cody://` scheme handler. Pure path math — no App Group,
/// WebKit, or Keychain — so cross-session reads and `../` escapes are pinned
/// independently of the device.
final class CodyURLScopeTests: XCTestCase {

    private let sessionRoot = URL(fileURLWithPath: "/tmp/cody-base/SESSION-A", isDirectory: true)

    func testOwnSessionFileIsContained() {
        XCTAssertTrue(CodyURLScope.isContained(
            path: sessionRoot.path + "/attachments/a.png", in: sessionRoot.path))
    }

    func testOtherSessionFileIsRejected() {
        XCTAssertFalse(CodyURLScope.isContained(
            path: "/tmp/cody-base/SESSION-B/attachments/a.png", in: sessionRoot.path))
    }

    func testSiblingPrefixIsRejected() {
        XCTAssertFalse(CodyURLScope.isContained(
            path: sessionRoot.path + "-evil/a.png", in: sessionRoot.path))
    }

    func testDotDotTraversalIsRejected() {
        XCTAssertFalse(CodyURLScope.isContained(
            path: sessionRoot.path + "/../SESSION-B/attachments/a.png", in: sessionRoot.path))
        XCTAssertFalse(CodyURLScope.isContained(
            path: sessionRoot.path + "/../../etc/passwd", in: sessionRoot.path))
    }

    func testHostSegmentMustBeASingleComponent() {
        XCTAssertTrue(CodyURLScope.isSafeHostSegment("attachments"))
        XCTAssertFalse(CodyURLScope.isSafeHostSegment(""))
        XCTAssertFalse(CodyURLScope.isSafeHostSegment("."))
        XCTAssertFalse(CodyURLScope.isSafeHostSegment(".."))
        XCTAssertFalse(CodyURLScope.isSafeHostSegment("a/b"))
    }

    func testCandidateRejectsEscapingSubPath() {
        XCTAssertNil(CodyURLScope.candidate(
            host: "attachments", subPath: "../SESSION-B/x", under: sessionRoot))
        XCTAssertNotNil(CodyURLScope.candidate(
            host: "attachments", subPath: "ok.png", under: sessionRoot))
    }

    func testSessionIdDerivedFromFilePath() {
        XCTAssertEqual(
            CodyURLScope.sessionId(containing: URL(fileURLWithPath: "/tmp/cody-base/SESSION-A/workspace/x.html"),
                                   under: URL(fileURLWithPath: "/tmp/cody-base", isDirectory: true)),
            "SESSION-A")
        XCTAssertNil(
            CodyURLScope.sessionId(containing: URL(fileURLWithPath: "/tmp/elsewhere/x.html"),
                                   under: URL(fileURLWithPath: "/tmp/cody-base", isDirectory: true)))
    }
}
