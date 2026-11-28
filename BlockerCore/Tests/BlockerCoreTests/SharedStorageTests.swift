import XCTest
@testable import BlockerCore

final class SharedStorageTests: XCTestCase {
    private let ext = "com.example.prefixblocker.ABC123.CallBlocker"

    func testPicksDerivedGroupWhenItExists() {
        XCTAssertEqual(SharedStorage.resolveGroupID(currentBundleID: ext, containerExists: { _ in true }),
                       "group.com.example.prefixblocker.ABC123")
    }

    func testFallsBackToOriginalGroup() {
        XCTAssertEqual(SharedStorage.resolveGroupID(currentBundleID: ext,
                                                    containerExists: { $0 == "group.com.example.prefixblocker" }),
                       "group.com.example.prefixblocker")
    }

    func testNilWhenNoContainer() {
        XCTAssertNil(SharedStorage.resolveGroupID(currentBundleID: ext, containerExists: { _ in false }))
    }
}
