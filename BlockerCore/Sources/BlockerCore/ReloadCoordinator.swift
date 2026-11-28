import Foundation

/// Makes sure the latest saved prefixes always reach the Call Directory extension:
/// - only one reload runs at a time; changes made meanwhile trigger one more reload,
/// - "already loading" (busy) is retried a few times,
/// - a persisted "needs reload" flag lets the app retry on its next launch/foreground.
/// Error codes are CXErrorCodeCallDirectoryManagerError raw values (CallKit-free for testing).
public final class ReloadCoordinator {
    public typealias Reload = (_ done: @escaping (_ errorCode: Int?) -> Void) -> Void

    public static let extensionDisabledCode = 6
    public static let currentlyLoadingCode = 7
    public static let maxAttempts = 5
    static let flagKey = "needsReload"

    /// nil = blocker up to date (or disabled, which iOS reloads itself on enable); otherwise the error code.
    public var onResult: ((Int?) -> Void)?
    public var needsReload: Bool { defaults.bool(forKey: Self.flagKey) }

    private let defaults: UserDefaults
    private let reload: Reload
    private let retryAfter: (TimeInterval, @escaping () -> Void) -> Void
    private var loading = false
    private var pending = false
    private var attempts = 0

    public init(defaults: UserDefaults, reload: @escaping Reload,
                retryAfter: @escaping (TimeInterval, @escaping () -> Void) -> Void) {
        self.defaults = defaults
        self.reload = reload
        self.retryAfter = retryAfter
    }

    public func request() {
        defaults.set(true, forKey: Self.flagKey)
        if loading {
            pending = true
            return
        }
        attempts = 0
        start()
    }

    private func start() {
        loading = true
        pending = false // this load reads the settings as they are now
        attempts += 1
        reload { [weak self] code in self?.finish(code) }
    }

    private func finish(_ code: Int?) {
        if code == Self.currentlyLoadingCode, attempts < Self.maxAttempts {
            retryAfter(1.5) { [weak self] in self?.start() }
            return
        }
        loading = false
        if pending {
            attempts = 0
            start()
            return
        }
        if code == nil || code == Self.extensionDisabledCode {
            defaults.set(false, forKey: Self.flagKey)
            onResult?(nil)
        } else {
            onResult?(code)
        }
    }

    public static func message(forCode code: Int) -> String {
        switch code {
        case 2, 5: return "Too many numbers to load — remove a prefix and try again."
        case 1: return "The blocker part of the app is missing — reinstall the app and keep its extension."
        case currentlyLoadingCode: return "The blocker is busy — it will retry when you reopen the app."
        default: return "The blocker couldn't be updated (code \(code)). Switch it off and on in Settings."
        }
    }
}
