import Foundation

public final class ReloadCoordinator {
    public typealias Reload = (_ done: @escaping (_ errorCode: Int?) -> Void) -> Void
    public static let extensionDisabledCode = 6
    public static let currentlyLoadingCode = 7
    public static let maxAttempts = 5
    public var onResult: ((Int?) -> Void)?
    public var needsReload: Bool { false }
    public init(defaults: UserDefaults, reload: @escaping Reload,
                retryAfter: @escaping (TimeInterval, @escaping () -> Void) -> Void) {}
    public func request() {}
    public static func message(forCode code: Int) -> String { "" }
}
