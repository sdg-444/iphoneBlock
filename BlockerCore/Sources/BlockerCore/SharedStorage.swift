import Foundation

/// Finds the App Group both the app and the extension can open.
public enum SharedStorage {
    /// The first candidate App Group whose container exists, or nil if none does
    /// (e.g. the sideloading tool did not grant the App Group).
    public static func resolveGroupID(
        currentBundleID: String,
        containerExists: (String) -> Bool = {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        }
    ) -> String? {
        AppIdentifiers.candidateAppGroupIDs(currentBundleID: currentBundleID).first(where: containerExists)
    }

    /// Settings store backed by the shared App Group, if available.
    public static func sharedStore(currentBundleID: String) -> SettingsStore? {
        guard let id = resolveGroupID(currentBundleID: currentBundleID),
              let defaults = UserDefaults(suiteName: id) else { return nil }
        return SettingsStore(defaults: defaults)
    }
}
