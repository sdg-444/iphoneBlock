# Prefix Call Blocker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A personal iPhone app that blocks every number under user-chosen prefixes, built on GitHub Actions and installed with AltStore.

**Architecture:** A local Swift package `BlockerCore` holds all logic (validation, prefix → number ranges, settings storage) and is unit-tested with `swift test`. A SwiftUI app edits the settings in an App Group; a Call Directory extension reads them and adds every number. XcodeGen generates the Xcode project in CI; the workflow ad-hoc signs with entitlements and uploads an `.ipa`.

**Tech Stack:** Swift 5.9+, SwiftUI, CallKit (`CXCallDirectoryProvider`, `CXCallDirectoryManager`), XcodeGen, GitHub Actions (`macos-14`).

**Spec:** `docs/superpowers/specs/2026-11-28-prefix-call-blocker-design.md`

## Global Constraints

- No local Xcode or Swift toolchain on this Mac (`xcrun` missing). **Every compile and test runs in GitHub Actions**; "run" steps below mean: commit, push, and read the workflow result (`gh run watch` / `gh run view --log-failed`).
- iOS deployment target 16.0; device is iOS 17.6.1.
- National number length 10; prefix 4–9 digits; default country code `91`.
- Placeholder bundle ID `com.example.prefixblocker`; extension `com.example.prefixblocker.CallBlocker`; App Group `group.com.example.prefixblocker`.
- AltStore rewrites bundle IDs and App Group IDs by appending the team ID, so **no code may hard-code these IDs**: derive them at runtime (Task 1 `AppIdentifiers`).
- Entitlements must be embedded in the `.ipa` (ad-hoc signature) or AltStore will not request the App Group.

## Review Focus

1. **App Group renamed by AltStore** → the app and extension must still find the same storage; if the container is unavailable the app must say so on screen, not silently block nothing. (Task 1 `AppIdentifiers` tests; Task 3 status line.)
2. **Prefix typed with spaces, dashes or a leading `+91`/`0`** (e.g. `98765 4`) → spaces and dashes are stripped; anything else non-digit is rejected with a clear message. (Task 1 `normalizedPrefix` tests.)
3. **Overlapping or adjacent prefixes** (`9876` + `987654`, `987654` + `987655`) → numbers added once, strictly ascending (CallKit fails the whole load otherwise). (Task 1 `ranges` tests.)
4. **Corrupt or missing stored settings** → defaults (`91`, no prefixes), never a crash in the extension. (Task 1 `SettingsStore` tests.)
5. **Extension disabled in Settings** → app shows OFF and how to enable; reload errors are shown, not swallowed. (Task 3.)

---

### Task 1: Repository, CI test job, and `BlockerCore`

**Files:**
- Create: `.gitignore`, `.github/workflows/build.yml` (test job only for now)
- Create: `BlockerCore/Package.swift` (library `BlockerCore`, platforms iOS 16 / macOS 13, test target `BlockerCoreTests`)
- Create: `BlockerCore/Sources/BlockerCore/PrefixRules.swift`, `SettingsStore.swift`, `AppIdentifiers.swift`
- Test: `BlockerCore/Tests/BlockerCoreTests/PrefixRulesTests.swift`, `SettingsStoreTests.swift`, `AppIdentifiersTests.swift`

**Interfaces:**
- Produces:
  - `public struct BlockerSettings: Codable, Equatable { public var countryCode: String; public var prefixes: [String]; public static let `default` = BlockerSettings(countryCode: "91", prefixes: []) }`
  - `public enum PrefixError: Error, Equatable { case notDigits, tooShort, tooLong, duplicate }` with `public var message: String` (user-facing: "Digits only", "Use at least 4 digits", "Use at most 9 digits", "Already in the list")
  - `public enum PrefixRules` with `nationalLength = 10`, `minPrefixLength = 4`, `maxPrefixLength = 9`, and
    - `static func normalizedPrefix(_ raw: String) -> String` — removes spaces and `-`
    - `static func validate(_ prefix: String, existing: [String]) -> PrefixError?` — expects normalized input; `nil` = valid
    - `static func normalizedCountryCode(_ raw: String) -> String?` — strips `+`/spaces; 1–3 digits, not starting with `0`, else `nil`
    - `static func ranges(countryCode: String, prefixes: [String]) -> [ClosedRange<Int64>]` — skips invalid entries, sorted, overlapping/adjacent merged
    - `static func count(_ ranges: [ClosedRange<Int64>]) -> Int64`
  - `public struct SettingsStore { public init(defaults: UserDefaults); public func load() -> BlockerSettings; public func save(_ s: BlockerSettings) }` — JSON under key `"blockerSettings"`
  - `public enum AppIdentifiers { static let extensionSuffix = ".CallBlocker"; static func appBundleID(fromCurrent: String) -> String; static func extensionID(appBundleID: String) -> String; static func appGroupID(appBundleID: String) -> String }`

- [ ] **Step 1: `git init`, `.gitignore` (`.build/`, `*.xcodeproj`, `build/`, `.DS_Store`), commit the spec and plan.**

- [ ] **Step 2: GitHub hookup (needs the user).** User creates a free GitHub account and an empty repo `iphoneBlock`; `brew install gh`; user runs `gh auth login`. Add remote, push. Expected: `gh repo view` shows the repo.

- [ ] **Step 3: Write the failing tests**

```swift
// PrefixRulesTests
func testNormalizeStripsSpacesAndDashes() { XCTAssertEqual(PrefixRules.normalizedPrefix(" 98765 4-"), "987654") }
func testValidPrefix() { XCTAssertNil(PrefixRules.validate("987654", existing: [])) }
func testRejectsLetters() { XCTAssertEqual(PrefixRules.validate("98a654", existing: []), .notDigits) }
func testRejectsPlus() { XCTAssertEqual(PrefixRules.validate("+91987", existing: []), .notDigits) }
func testTooShort() { XCTAssertEqual(PrefixRules.validate("987", existing: []), .tooShort) }
func testTooLong() { XCTAssertEqual(PrefixRules.validate("9876543210", existing: []), .tooLong) }
func testDuplicate() { XCTAssertEqual(PrefixRules.validate("987654", existing: ["987654"]), .duplicate) }
func testCountryCode() {
  XCTAssertEqual(PrefixRules.normalizedCountryCode("+91"), "91")
  XCTAssertNil(PrefixRules.normalizedCountryCode(""))
  XCTAssertNil(PrefixRules.normalizedCountryCode("0"))
  XCTAssertNil(PrefixRules.normalizedCountryCode("1234"))
}
func testSixDigitPrefixRange() {
  let r = PrefixRules.ranges(countryCode: "91", prefixes: ["987654"])
  XCTAssertEqual(r, [919876540000...919876549999]); XCTAssertEqual(PrefixRules.count(r), 10_000)
}
func testOverlapMerged() { XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["987654", "9876"]), [919876000000...919876999999]) }
func testAdjacentMerged() { XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["987655", "987654"]), [919876540000...919876559999]) }
func testSortedOutput() { XCTAssertEqual(PrefixRules.ranges(countryCode: "1", prefixes: ["555123", "200300"]).map(\.lowerBound), [12003000000, 15551230000]) }
func testInvalidEntriesSkipped() { XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: ["abc", "12", "987654"]).count, 1) }
func testEmpty() { XCTAssertEqual(PrefixRules.ranges(countryCode: "91", prefixes: []), []) }

// SettingsStoreTests (UserDefaults(suiteName: "test-\(UUID())")!)
func testLoadEmptyGivesDefault()  // == .default
func testRoundTrip()              // save(BlockerSettings(countryCode: "44", prefixes: ["123456"])) then load() equal
func testCorruptDataGivesDefault() // defaults.set(Data("x".utf8), forKey: "blockerSettings") → .default

// AppIdentifiersTests
func testFromApp()       { XCTAssertEqual(AppIdentifiers.appBundleID(fromCurrent: "com.example.prefixblocker.ABC123"), "com.example.prefixblocker.ABC123") }
func testFromExtension() { XCTAssertEqual(AppIdentifiers.appBundleID(fromCurrent: "com.example.prefixblocker.ABC123.CallBlocker"), "com.example.prefixblocker.ABC123") }
func testDerived() {
  XCTAssertEqual(AppIdentifiers.extensionID(appBundleID: "a.b"), "a.b.CallBlocker")
  XCTAssertEqual(AppIdentifiers.appGroupID(appBundleID: "a.b"), "group.a.b")
}
```

- [ ] **Step 4: Workflow test job** — `build.yml` on `push` + `workflow_dispatch`, job `test` on `macos-14`: checkout, `cd BlockerCore && swift test`. Commit tests + package with empty stubs, push. Expected: job FAILS on assertions (not on compile).

- [ ] **Step 5: Implement `PrefixRules`, `SettingsStore`, `AppIdentifiers`.** Range for prefix `p` with country code `c`: `low = Int64(c + p + zeros(10 - p.count))`, `high = low + 10^(10 - p.count) - 1`; sort by `lowerBound`, merge when `next.lowerBound <= current.upperBound + 1`.

- [ ] **Step 6: Push; expected: `test` job PASS.**

- [ ] **Step 7: Commit** `feat: BlockerCore prefix rules, settings store, identifiers`.

---

### Task 2: Xcode project, Call Directory extension, and `.ipa` build

**Files:**
- Create: `project.yml` (XcodeGen: app target `PrefixBlocker`, app-extension target `CallBlocker` with `NSExtensionPointIdentifier = com.apple.callkit.call-directory`, both depend on local package `BlockerCore`, `CODE_SIGNING_ALLOWED: NO`, deployment 16.0)
- Create: `App/PrefixBlockerApp.swift` (placeholder `Text("Prefix Blocker")` for now), `App/PrefixBlocker.entitlements`
- Create: `CallBlocker/CallDirectoryHandler.swift`, `CallBlocker/CallBlocker.entitlements`
- Modify: `.github/workflows/build.yml` — add job `ipa` (needs `test`)

**Interfaces:**
- Consumes: `SettingsStore`, `PrefixRules.ranges`, `AppIdentifiers` from Task 1.
- Produces: artifact `PrefixBlocker-ipa` containing `PrefixBlocker.ipa`.

- [ ] **Step 1: Entitlements.** Both files: `com.apple.security.application-groups = [group.com.example.prefixblocker]`.

- [ ] **Step 2: `CallDirectoryHandler: CXCallDirectoryProvider`.** `beginRequest(with:)`: group ID = `AppIdentifiers.appGroupID(appBundleID: AppIdentifiers.appBundleID(fromCurrent: Bundle.main.bundleIdentifier!))`; `UserDefaults(suiteName:)`, falling back to `group.com.example.prefixblocker` if the derived container (`FileManager.containerURL(forSecurityApplicationGroupIdentifier:)`) is nil; if `context.isIncremental`, call `removeAllBlockingEntries()`; loop every `Int64` in each range calling `addBlockingEntry(withNextSequentialPhoneNumber:)`; wrap each 1,000 numbers in `autoreleasepool`; `completeRequest()`.

- [ ] **Step 3: `ipa` job.** `brew install xcodegen`; `xcodegen generate`; `xcodebuild -project PrefixBlocker.xcodeproj -scheme PrefixBlocker -configuration Release -sdk iphoneos -derivedDataPath build CODE_SIGNING_ALLOWED=NO build`; then ad-hoc sign the inner part first, then the app:

```bash
APP=build/Build/Products/Release-iphoneos/PrefixBlocker.app
codesign -f -s - --entitlements CallBlocker/CallBlocker.entitlements "$APP/PlugIns/CallBlocker.appex"
codesign -f -s - --entitlements App/PrefixBlocker.entitlements "$APP"
mkdir Payload && cp -R "$APP" Payload/ && zip -qr PrefixBlocker.ipa Payload
```
Upload with `actions/upload-artifact@v4` as `PrefixBlocker-ipa`.

- [ ] **Step 4: Push; expected: both jobs PASS, artifact present. Verify entitlements in the log with `codesign -d --entitlements - "$APP/PlugIns/CallBlocker.appex"` showing the group.**

- [ ] **Step 5: Commit** `feat: call directory extension and ipa build`.

---

### Task 3: App screen

**Files:**
- Create: `App/BlockerModel.swift`, `App/ContentView.swift`
- Modify: `App/PrefixBlockerApp.swift` (show `ContentView`)

**Interfaces:**
- Consumes: Task 1 API; extension ID via `AppIdentifiers.extensionID(appBundleID: Bundle.main.bundleIdentifier!)`.
- Produces: `@MainActor final class BlockerModel: ObservableObject` with `@Published settings: BlockerSettings`, `@Published status: Status` (`.unknown, .enabled, .disabled, .error(String)`), `@Published storageAvailable: Bool`, `func add(_ raw: String) -> PrefixError?`, `func delete(at: IndexSet)`, `func setCountryCode(_ raw: String) -> Bool`, `func refresh()`, `var blockedCount: Int64`.

- [ ] **Step 1: `BlockerModel`.** Same group lookup as the extension (`storageAvailable = container != nil`). Every change → `store.save` → `CXCallDirectoryManager.sharedInstance.reloadExtension(withIdentifier:)`; on error set `.error(localizedDescription)`. `refresh()` uses `getEnabledStatusForExtension` and is called on launch and when the scene becomes active.

- [ ] **Step 2: `ContentView`** (`NavigationStack`, `Form`):
  - Status section: "Blocker is ON" (green) / "Blocker is OFF — turn it on in Settings → Phone → Call Blocking & Identification" with an **Open Settings** button (`CXCallDirectoryManager.sharedInstance.openSettings`); error text if `.error`; red warning "Shared storage unavailable — prefixes can't reach the blocker (see README)" if `!storageAvailable`.
  - "Country code" text field (number pad, prefilled `+91`); invalid → inline "1–3 digits".
  - "Add prefix" field + **Add** button; `PrefixError.message` shown under it; cleared on success.
  - Prefix list, each row `987654XXXX`, swipe to delete; footer "Blocking N numbers".

- [ ] **Step 3: Push; expected: both jobs PASS.**

- [ ] **Step 4: Commit** `feat: prefix blocker screen`.

---

### Task 4: Install guide and on-device check

**Files:**
- Create: `README.md`

- [ ] **Step 1: README** sections: What it does / limits (prefix 4–9 digits, 10-digit numbers); Getting the .ipa (Actions → latest run → `PrefixBlocker-ipa`, unzip); One-time AltStore setup on macOS Monterey (AltServer from altstore.io, Mail plug-in enable, install AltStore to iPhone over cable, trust profile, Developer Mode on iOS 17); Installing the .ipa in AltStore (My Apps → +); Turning the blocker on; Weekly refresh (Mac awake on same Wi-Fi, AltServer running); Troubleshooting (storage warning → fallback; "Blocker is OFF"; 7-day expiry; free account 3-app limit).

- [ ] **Step 2: On-device check (user).** Install, add the user's real prefix, enable in Settings; app shows ON and "Blocking 10,000 numbers"; a call from a matching number does not ring.

- [ ] **Step 3: Commit** `docs: install guide`.
