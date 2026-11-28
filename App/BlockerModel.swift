import BlockerCore
import CallKit
import Foundation

/// Holds the prefix list, saves it to the shared App Group and asks iOS to
/// reload the Call Directory extension after every change.
@MainActor
final class BlockerModel: ObservableObject {
    enum Status: Equatable {
        case unknown, enabled, disabled
        case error(String)
    }

    @Published private(set) var settings: BlockerSettings
    @Published private(set) var status: Status = .unknown
    /// False when the App Group could not be opened: the extension would see no prefixes.
    let storageAvailable: Bool

    private let store: SettingsStore
    private let extensionID: String
    private let manager = CXCallDirectoryManager.sharedInstance

    init(bundleID: String = Bundle.main.bundleIdentifier ?? "") {
        if let shared = SharedStorage.sharedStore(currentBundleID: bundleID) {
            store = shared
            storageAvailable = true
        } else {
            store = SettingsStore(defaults: .standard)
            storageAvailable = false
        }
        settings = store.load()
        extensionID = AppIdentifiers.extensionID(appBundleID: AppIdentifiers.appBundleID(fromCurrent: bundleID))
    }

    var blockedCount: Int64 {
        PrefixRules.count(PrefixRules.ranges(countryCode: settings.countryCode, prefixes: settings.prefixes))
    }

    /// Adds a prefix (spaces/dashes allowed). Returns the problem if it is not valid.
    func add(_ raw: String) -> PrefixError? {
        let prefix = PrefixRules.normalizedPrefix(raw)
        if let error = PrefixRules.validate(prefix, existing: settings.prefixes) { return error }
        settings.prefixes.append(prefix)
        settings.prefixes.sort()
        apply()
        return nil
    }

    func delete(at offsets: IndexSet) {
        settings.prefixes.remove(atOffsets: offsets)
        apply()
    }

    /// Returns false (and changes nothing) if the code is not 1–3 digits.
    func setCountryCode(_ raw: String) -> Bool {
        guard let code = PrefixRules.normalizedCountryCode(raw) else { return false }
        if code != settings.countryCode {
            settings.countryCode = code
            apply()
        }
        return true
    }

    func refresh() {
        manager.getEnabledStatusForExtension(withIdentifier: extensionID) { [weak self] status, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.status = .error(error.localizedDescription)
                } else {
                    self.status = status == .enabled ? .enabled : .disabled
                }
            }
        }
    }

    func openSettings() {
        manager.openSettings { _ in }
    }

    private func apply() {
        store.save(settings)
        manager.reloadExtension(withIdentifier: extensionID) { [weak self] error in
            Task { @MainActor in
                guard let self else { return }
                if let error, (error as? CXErrorCodeCallDirectoryManagerError)?.code != .extensionDisabled {
                    self.status = .error(error.localizedDescription)
                } else {
                    // Disabled is not an error: refresh shows the OFF state and how to fix it.
                    self.refresh()
                }
            }
        }
    }
}
