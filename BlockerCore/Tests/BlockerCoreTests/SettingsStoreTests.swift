import XCTest
@testable import BlockerCore

final class SettingsStoreTests: XCTestCase {
    private func freshDefaults() -> UserDefaults { UserDefaults(suiteName: "test-\(UUID())")! }

    func testLoadEmptyGivesDefault() {
        XCTAssertEqual(SettingsStore(defaults: freshDefaults()).load(), .default)
        XCTAssertEqual(BlockerSettings.default, BlockerSettings(countryCode: "91", prefixes: []))
    }

    func testRoundTrip() {
        let store = SettingsStore(defaults: freshDefaults())
        let s = BlockerSettings(countryCode: "44", prefixes: ["123456"])
        store.save(s)
        XCTAssertEqual(store.load(), s)
    }

    func testCorruptDataGivesDefault() {
        let d = freshDefaults()
        d.set(Data("x".utf8), forKey: "blockerSettings")
        XCTAssertEqual(SettingsStore(defaults: d).load(), .default)
    }
}
