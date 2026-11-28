import Foundation

/// Sideloading tools (AltStore) append the team ID to bundle and App Group IDs,
/// so identifiers are derived from the running bundle instead of being hard-coded.
public enum AppIdentifiers {
    public static let extensionSuffix = ".CallBlocker"
    public static let fallbackAppGroupID = "group.com.example.prefixblocker"

    /// The main app's bundle ID, whether called from the app or from the extension.
    public static func appBundleID(fromCurrent current: String) -> String {
        current.hasSuffix(extensionSuffix) ? String(current.dropLast(extensionSuffix.count)) : current
    }

    public static func extensionID(appBundleID: String) -> String { appBundleID + extensionSuffix }

    public static func appGroupID(appBundleID: String) -> String { "group." + appBundleID }

    /// App Group IDs to try, best guess first.
    public static func candidateAppGroupIDs(currentBundleID: String) -> [String] {
        let derived = appGroupID(appBundleID: appBundleID(fromCurrent: currentBundleID))
        return derived == fallbackAppGroupID ? [derived] : [derived, fallbackAppGroupID]
    }
}
