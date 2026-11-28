import XCTest
@testable import BlockerCore

final class AppIdentifiersTests: XCTestCase {
    func testFromApp() {
        XCTAssertEqual(AppIdentifiers.appBundleID(fromCurrent: "com.example.prefixblocker.ABC123"),
                       "com.example.prefixblocker.ABC123")
    }

    func testFromExtension() {
        XCTAssertEqual(AppIdentifiers.appBundleID(fromCurrent: "com.example.prefixblocker.ABC123.CallBlocker"),
                       "com.example.prefixblocker.ABC123")
    }

    func testDerived() {
        XCTAssertEqual(AppIdentifiers.extensionID(appBundleID: "a.b"), "a.b.CallBlocker")
        XCTAssertEqual(AppIdentifiers.appGroupID(appBundleID: "a.b"), "group.a.b")
    }

    func testCandidateGroupsDerivedFirstThenFallback() {
        XCTAssertEqual(AppIdentifiers.candidateAppGroupIDs(currentBundleID: "com.example.prefixblocker.ABC123.CallBlocker"),
                       ["group.com.example.prefixblocker.ABC123", "group.com.example.prefixblocker"])
    }

    func testCandidateGroupsDeduped() {
        XCTAssertEqual(AppIdentifiers.candidateAppGroupIDs(currentBundleID: "com.example.prefixblocker"),
                       ["group.com.example.prefixblocker"])
    }
}
