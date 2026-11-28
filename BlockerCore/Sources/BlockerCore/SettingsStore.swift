import Foundation

public struct BlockerSettings: Codable, Equatable {
    public var countryCode: String
    public var prefixes: [String]
    public init(countryCode: String, prefixes: [String]) {
        self.countryCode = countryCode
        self.prefixes = prefixes
    }
    public static let `default` = BlockerSettings(countryCode: "", prefixes: ["stub"])
}

public struct SettingsStore {
    public init(defaults: UserDefaults) {}
    public func load() -> BlockerSettings { BlockerSettings(countryCode: "", prefixes: []) }
    public func save(_ s: BlockerSettings) {}
}
