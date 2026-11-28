# Prefix Call Blocker — Design (short)

Date: 2026-11-28

## Intent
A personal iPhone app (not for the App Store) that blocks incoming calls from any
number starting with a chosen set of digits. Typical case: the first 6 digits of a
10-digit number are fixed, the last 4 vary → block all 10,000 numbers.

## Goals
- Add / remove prefixes from a simple one-screen app.
- Block every number under each prefix via Apple's Call Directory extension.
- Show whether the blocker is turned on in iOS Settings, and how many numbers are blocked.
- Build without a local Xcode; install with AltStore on an iPhone running iOS 17.6.1.

## Non-goals
- App Store distribution, call logs, identifying (labelling) callers, SMS blocking.
- Wildcards in the middle of a number.

## Constraints
- iOS has no prefix blocking: every full number must be listed, in ascending order,
  as an integer including the country code (e.g. country code 91 + 10 digits).
- The Mac (MacBook Air 7,2, macOS 12.7.6, 1.7 GB free) cannot run Xcode 15+, so builds
  happen on GitHub Actions' macOS runners.
- Free Apple ID: installs expire after 7 days; AltStore refreshes them over Wi-Fi.
- App and extension share the prefix list through an App Group. AltStore registers
  App Groups for free accounts; if that fails, fallback is a hard-coded list in the
  extension (change = rebuild on GitHub).

## Approaches considered
1. GitHub build + Sideloadly install — simplest setup, weekly manual re-install.
2. **GitHub build + AltStore install — chosen.** Fiddlier one-time setup
   (AltServer + Mail plug-in on the Mac) but renews itself over Wi-Fi.
3. Paid developer account ($99/yr) — one-year installs; not wanted for now.
Local Xcode build is ruled out by the Mac's hardware/OS limit and disk space.

## Design
- **App (SwiftUI, iOS 16+ target):** one screen with
  - country code field (set once, default 91 — editable),
  - list of prefixes with add / swipe-to-delete; a prefix is 4–9 digits of the
    10-digit national number (6 is the normal case; 4 digits = 1,000,000 numbers, the cap),
  - status line: "Blocker is ON / OFF in Settings" + total numbers blocked,
  - a short hint on enabling it: Settings → Phone → Call Blocking & Identification.
  On every change it saves to the App Group and asks iOS to reload the extension.
- **Call Directory extension:** reads country code + prefixes, turns each prefix
  into a numeric range, merges overlapping ranges (e.g. 9876 and 987654), and adds
  every number in ascending order. Full reload each time (counts are small).
- **Shared logic** (validation, prefix → range, merge) lives in one Swift file used
  by both targets and covered by unit tests.
- **Build:** `project.yml` (XcodeGen) generates the Xcode project in CI. A GitHub
  Actions workflow builds unsigned, packages `Payload/PrefixBlocker.app` into
  `PrefixBlocker.ipa`, runs unit tests on a simulator, and uploads the .ipa as a
  download. AltStore re-signs it with the user's Apple ID.
- **Docs:** `README.md` with step-by-step: GitHub setup, downloading the .ipa,
  AltServer + AltStore install, Developer Mode, enabling the blocker in Settings.

## Left to the builder
Bundle IDs (placeholder `com.example.prefixblocker`, AltStore rewrites them),
exact UI styling, workflow runner image version.
