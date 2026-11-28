import Foundation

public enum PrefixError: Error, Equatable {
    case notDigits, tooShort, tooLong, duplicate
    public var message: String { "" }
}

public enum PrefixRules {
    public static let nationalLength = 10
    public static let minPrefixLength = 4
    public static let maxPrefixLength = 9

    public static func normalizedPrefix(_ raw: String) -> String { raw }
    public static func validate(_ prefix: String, existing: [String]) -> PrefixError? { nil }
    public static func normalizedCountryCode(_ raw: String) -> String? { nil }
    public static func ranges(countryCode: String, prefixes: [String]) -> [ClosedRange<Int64>] { [] }
    public static func count(_ ranges: [ClosedRange<Int64>]) -> Int64 { 0 }
}
