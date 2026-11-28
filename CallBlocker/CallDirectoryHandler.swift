import BlockerCore
import CallKit
import Foundation

/// Called by iOS when the app asks for a reload (and when the user enables the blocker).
/// Adds every number under every saved prefix, in ascending order, as required by CallKit.
final class CallDirectoryHandler: CXCallDirectoryProvider, CXCallDirectoryExtensionContextDelegate {
    override func beginRequest(with context: CXCallDirectoryExtensionContext) {
        context.delegate = self

        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let settings = SharedStorage.sharedStore(currentBundleID: bundleID)?.load()
            ?? BlockerSettings(countryCode: HardcodedFallback.countryCode, prefixes: HardcodedFallback.prefixes)
        let ranges = PrefixRules.ranges(countryCode: settings.countryCode, prefixes: settings.prefixes)

        // We always send the full list, so clear what was there before.
        if context.isIncremental {
            context.removeAllBlockingEntries()
        }

        for range in ranges {
            var next = range.lowerBound
            while next <= range.upperBound {
                autoreleasepool {
                    let end = min(next + 999, range.upperBound)
                    var number = next
                    while number <= end {
                        context.addBlockingEntry(withNextSequentialPhoneNumber: number)
                        number += 1
                    }
                    next = end + 1
                }
            }
        }

        context.completeRequest()
    }

    func requestFailed(for extensionContext: CXCallDirectoryExtensionContext, withError error: Error) {
        // Nothing to clean up; the app reads the error from reloadExtension's completion.
    }
}
