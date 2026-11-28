import BlockerCore
import CallKit
import Foundation

/// Holds the prefix list, saves it to the shared App Group and makes sure iOS
/// reloads the Call Directory extension after every change.
@MainActor
final class BlockerModel: ObservableObject {
    enum Status: Equatable {
        case unknown, enabled, disabled
        case error(String)
    }

    @Published private(set) var settings: BlockerSettings
    @Published private(set) var status: Status = .unknown
    /// Last failed update of the blocker; cleared only when an update succeeds.
    @Published private(set) var lastReloadError: String?
    /// False when the App Group could not be opened: the extension would see no prefixes.
    let storageAvailable: Bool

    private let store: SettingsStore
    private let extensionID: String
    private let manager = CXCallDirectoryManager.sharedInstance
    private let coordinator: ReloadCoordinator

    init(bundleID: String = Bundle.main.bundleIdentifier ?? "") {
        if let shared = SharedStorage.sharedStore(currentBundleID: bundleID) {
            store = shared
            storageAvailable = true
        } else {
            store = SettingsStore(defaults: .standard)
            storageAvailable = false
        }
        settings = store.load()

        let id = AppIdentifiers.extensionID(appBundleID: AppIdentifiers.appBundleID(fromCurrent: bundleID))
        let manager = CXCallDirectoryManager.sharedInstance
        extensionID = id
        coordinator = ReloadCoordinator(
            defaults: .standard,
            reload: { done in
                manager.reloadExtension(withIdentifier: id) { error in
                    let code: Int? = error.map { ($0 as? CXErrorCodeCallDirectoryManagerError)?.code.rawValue ?? -1 }
                    DispatchQueue.main.async { done(code) }
                }
            },
            retryAfter: { delay, work in DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work) }
        )
        coordinator.onResult = { [weak self] code in
            guard let self else { return }
            self.lastReloadError = code.map(ReloadCoordinator.message(forCode:))
            self.refresh(retryPending: false)
        }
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

    /// Reads the ON/OFF state; also re-sends an update that previously failed.
    func refresh(retryPending: Bool = true) {
        if retryPending, coordinator.needsReload {
            coordinator.request()
        }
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
        coordinator.request()
    }
}
