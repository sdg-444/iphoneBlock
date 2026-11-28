import Foundation

public enum PrefixError: Error, Equatable {
    case notDigits, tooShort, tooLong, duplicate, leadingZero, includesCountryCode

    public var message: String {
        switch self {
        case .notDigits: return "Digits only"
        case .tooShort: return "Use at least \(PrefixRules.minPrefixLength) digits"
        case .tooLong: return "Use at most \(PrefixRules.maxPrefixLength) digits"
        case .duplicate: return "Already in the list"
        case .leadingZero: return "Leave out the leading 0"
        case .includesCountryCode: return "Leave out the country code — type only the digits after it"
        }
    }
}

public enum PrefixRules {
    /// Length of the national number (without country code).
    public static let nationalLength = 10
    public static let minPrefixLength = 4
    public static let maxPrefixLength = 9

    /// Removes spaces and dashes so "98765 4" becomes "987654".
    public static func normalizedPrefix(_ raw: String) -> String {
        raw.filter { $0 != " " && $0 != "-" }
    }

    /// Validates an already-normalized prefix. Returns nil when it is valid.
    public static func validate(_ prefix: String, existing: [String]) -> PrefixError? {
        if prefix.isEmpty { return .tooShort }
        if prefix.hasPrefix("+") { return .includesCountryCode }
        guard isAllASCIIDigits(prefix) else { return .notDigits }
        // National numbers never start with the trunk 0 once the country code is added.
        if prefix.hasPrefix("0") { return .leadingZero }
        if prefix.count < minPrefixLength { return .tooShort }
        if prefix.count > maxPrefixLength { return .tooLong }
        if existing.contains(prefix) { return .duplicate }
        return nil
    }

    /// Strips "+" and spaces; valid codes are 1–3 digits not starting with 0.
    public static func normalizedCountryCode(_ raw: String) -> String? {
        let code = raw.filter { $0 != "+" && $0 != " " }
        guard (1...3).contains(code.count), isAllASCIIDigits(code), code.first != "0" else { return nil }
        return code
    }

    /// Every blocked number as sorted, merged ranges of full international numbers
    /// (country code + national number). Invalid entries are skipped.
    public static func ranges(countryCode: String, prefixes: [String]) -> [ClosedRange<Int64>] {
        guard let cc = normalizedCountryCode(countryCode) else { return [] }
        let raw: [ClosedRange<Int64>] = prefixes.compactMap { p in
            guard validate(p, existing: []) == nil else { return nil }
            let free = nationalLength - p.count
            guard let low = Int64(cc + p + String(repeating: "0", count: free)) else { return nil }
            return low...(low + pow10(free) - 1)
        }
        var merged: [ClosedRange<Int64>] = []
        for r in raw.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = merged.last, r.lowerBound <= last.upperBound + 1 {
                merged[merged.count - 1] = last.lowerBound...max(last.upperBound, r.upperBound)
            } else {
                merged.append(r)
            }
        }
        return merged
    }

    public static func count(_ ranges: [ClosedRange<Int64>]) -> Int64 {
        ranges.reduce(0) { $0 + ($1.upperBound - $1.lowerBound + 1) }
    }

    private static func isAllASCIIDigits(_ s: String) -> Bool {
        !s.isEmpty && s.allSatisfy { ("0"..."9").contains($0) }
    }

    private static func pow10(_ n: Int) -> Int64 {
        (0..<n).reduce(Int64(1)) { acc, _ in acc * 10 }
    }
}
