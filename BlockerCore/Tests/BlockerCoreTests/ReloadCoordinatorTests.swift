import XCTest
@testable import BlockerCore

final class ReloadCoordinatorTests: XCTestCase {
    private var defaults: UserDefaults!
    private var completions: [(Int?) -> Void] = []
    private var results: [Int?] = []

    override func setUp() {
        defaults = UserDefaults(suiteName: "test-\(UUID())")!
        completions = []
        results = []
    }

    /// Reload calls are captured; tests finish them by calling `completions[i](code)`.
    private func makeCoordinator() -> ReloadCoordinator {
        let c = ReloadCoordinator(defaults: defaults,
                                  reload: { [unowned self] done in self.completions.append(done) },
                                  retryAfter: { _, work in work() })
        c.onResult = { [unowned self] in self.results.append($0) }
        return c
    }

    func testSuccessClearsFlagAndReportsNil() {
        let c = makeCoordinator()
        c.request()
        XCTAssertTrue(c.needsReload)
        completions[0](nil)
        XCTAssertFalse(c.needsReload)
        XCTAssertEqual(results, [nil])
    }

    func testRequestWhileLoadingRunsOnceMoreAfterwards() {
        let c = makeCoordinator()
        c.request()
        c.request()
        c.request()
        XCTAssertEqual(completions.count, 1)
        completions[0](nil)
        XCTAssertEqual(completions.count, 2)
        completions[1](nil)
        XCTAssertEqual(completions.count, 2)
        XCTAssertFalse(c.needsReload)
    }

    func testCurrentlyLoadingIsRetried() {
        let c = makeCoordinator()
        c.request()
        completions[0](ReloadCoordinator.currentlyLoadingCode)
        XCTAssertEqual(completions.count, 2)
        completions[1](nil)
        XCTAssertFalse(c.needsReload)
        XCTAssertEqual(results, [nil])
    }

    func testRetryGivesUpAfterMaxAttempts() {
        let c = makeCoordinator()
        c.request()
        for i in 0..<ReloadCoordinator.maxAttempts {
            completions[i](ReloadCoordinator.currentlyLoadingCode)
        }
        XCTAssertEqual(completions.count, ReloadCoordinator.maxAttempts)
        XCTAssertEqual(results, [ReloadCoordinator.currentlyLoadingCode])
        XCTAssertTrue(c.needsReload)
    }

    func testDisabledIsNotAnErrorAndClearsFlag() {
        let c = makeCoordinator()
        c.request()
        completions[0](ReloadCoordinator.extensionDisabledCode)
        XCTAssertFalse(c.needsReload)
        XCTAssertEqual(results, [nil])
    }

    func testOtherErrorIsReportedAndKeepsFlag() {
        let c = makeCoordinator()
        c.request()
        completions[0](5)
        XCTAssertTrue(c.needsReload)
        XCTAssertEqual(results, [5])
    }

    func testFlagSurvivesRestart() {
        makeCoordinator().request()
        XCTAssertTrue(makeCoordinator().needsReload)
    }

    func testMessages() {
        XCTAssertEqual(ReloadCoordinator.message(forCode: 2), "Too many numbers to load — remove a prefix and try again.")
        XCTAssertEqual(ReloadCoordinator.message(forCode: 5), "Too many numbers to load — remove a prefix and try again.")
        XCTAssertEqual(ReloadCoordinator.message(forCode: 1), "The blocker part of the app is missing — reinstall the app and keep its extension.")
        XCTAssertEqual(ReloadCoordinator.message(forCode: 7), "The blocker is busy — it will retry when you reopen the app.")
        XCTAssertEqual(ReloadCoordinator.message(forCode: 99), "The blocker couldn't be updated (code 99). Switch it off and on in Settings.")
    }
}
