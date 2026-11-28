/// Used ONLY when the app's shared storage (App Group) is unavailable, so the
/// extension cannot read the list you edit in the app. To use it, type your prefixes
/// here (e.g. ["987654"]), push to GitHub, and install the new .ipa.
enum HardcodedFallback {
    static let countryCode = "91"
    static let prefixes: [String] = []
}
