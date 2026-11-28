import Foundation

public enum AppIdentifiers {
    public static let extensionSuffix = ".CallBlocker"
    public static let fallbackAppGroupID = "group.com.example.prefixblocker"
    public static func appBundleID(fromCurrent current: String) -> String { "" }
    public static func extensionID(appBundleID: String) -> String { "" }
    public static func appGroupID(appBundleID: String) -> String { "" }
    public static func candidateAppGroupIDs(currentBundleID: String) -> [String] { [] }
}
