import Foundation

public struct BlockerSettings: Codable, Equatable {
    public var countryCode: String
    public var prefixes: [String]

    public init(countryCode: String, prefixes: [String]) {
        self.countryCode = countryCode
        self.prefixes = prefixes
    }

    public static let `default` = BlockerSettings(countryCode: "91", prefixes: [])
}

/// Saves settings as JSON in a UserDefaults suite (the shared App Group in the app).
public struct SettingsStore {
    public static let key = "blockerSettings"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public func load() -> BlockerSettings {
        guard let data = defaults.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(BlockerSettings.self, from: data)
        else { return .default }
        return settings
    }

    public func save(_ s: BlockerSettings) {
        if let data = try? JSONEncoder().encode(s) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
