# Prefix Blocker

A small personal iPhone app that blocks incoming calls from every number that starts with digits you choose.
Example: prefix `987654` with country code `+91` blocks `+91 987654 0000` to `+91 987654 9999`, which is 10,000 numbers.

- Numbers are treated as 10 digits after the country code.
- A prefix can be 4 to 9 digits long. A 6-digit prefix blocks 10,000 numbers, and a 4-digit prefix blocks 1,000,000.
- You can add several prefixes. Overlapping ones are merged automatically.

iOS has no built-in prefix blocking, so the app gives iOS every number under each prefix through Apple's
Call Directory ("Call Blocking & Identification") feature.

---

## 1. Get the `.ipa` file (the app)

The app is built on GitHub's Mac servers, so you don't need Xcode on your Mac.

1. Open this repository on GitHub → **Actions** tab → the latest **build** run with a green tick.
2. Under **Artifacts**, click **PrefixBlocker-ipa**. A zip file downloads.
3. Unzip it to get `PrefixBlocker.ipa`.

If there's no recent run, or the artifact has expired (after 90 days), open **Actions** → **build** → **Run workflow**.

## 2. One-time setup: AltStore

AltStore installs apps signed with your own free Apple ID. A free Apple ID is enough.

**On the Mac**
1. Download **AltServer for macOS** from <https://altstore.io> (use AltStore Classic, not AltStore PAL).
   Move it to Applications and open it. It shows up as an icon in the menu bar.
2. If AltServer asks for the **Mail plug-in**, click its menu bar icon → **Install Mail Plug-in**. Then open
   Mail → Settings → General → **Manage Plug-ins**, tick **AltPlugin**, and click **Apply and Restart Mail**.
3. Connect the iPhone with a cable and tap **Trust** on the phone.
   In Finder, select the iPhone and tick **Show this iPhone when on Wi-Fi**. This lets the app renew itself over Wi-Fi later.
4. Click the AltServer menu bar icon → **Install AltStore** → choose your iPhone → sign in with your Apple ID.

**On the iPhone**
1. Settings → General → **VPN & Device Management** → tap your Apple ID → **Trust**.
2. Settings → Privacy & Security → **Developer Mode** → turn it on. The phone restarts. After it restarts, confirm **Turn On**.
3. Open **AltStore** → Settings → sign in with the **same** Apple ID.

## 3. Install Prefix Blocker

1. Move `PrefixBlocker.ipa` to the iPhone. AirDrop it from the Mac and save it to **Files**.
2. On the iPhone, open AltStore → **My Apps** → **+** (top left) → pick `PrefixBlocker.ipa`.
3. If AltStore asks whether to keep the **app extension**, choose **Keep**. The extension is the part that does the blocking.

## 4. Turn the blocker on

1. Open **Prefix Blocker**, check the country code (default `+91`), and add your prefix, e.g. `987654`.
2. Settings → **Phone** → **Call Blocking & Identification** → switch on **Prefix Blocker**.
   The app's **Open Settings** button takes you close to this screen.
3. Back in the app, the status should say **Blocker is ON**, with **Blocking 10,000 numbers** under the list.

Whenever you add or delete a prefix, the app updates the blocker straight away.

## 5. Keep it working (every 7 days)

Apps installed with a free Apple ID stop opening after 7 days unless they're refreshed.

- **Automatic:** AltStore refreshes in the background when the iPhone is on the same Wi-Fi as the Mac and AltServer is running.
  If you installed the Mail plug-in, Mail also has to be open.
- **Manual:** open AltStore → **My Apps** → **Refresh All**.

If the app does expire, refreshing or re-installing brings it back with your prefixes intact.

---

## Troubleshooting

| What you see | What to do |
|---|---|
| **Blocker is OFF** | Turn it on in Settings → Phone → Call Blocking & Identification. |
| **"Shared storage unavailable"** in red | The sideloading tool didn't grant the app's shared storage (App Group), so the blocking part can't read your list. Fallback: put your prefixes in `CallBlocker/HardcodedFallback.swift` (e.g. `prefixes: ["987654"]`), push the change, then download the new `.ipa` and install it. |
| **Couldn't update the blocker** | Read the message under it. "Too many numbers" → remove a prefix. Otherwise switch the blocker off and on in Settings; the app retries the update each time you open it until it succeeds. |
| AltStore says you've hit the app limit | Free Apple IDs allow 3 sideloaded apps at once (AltStore counts as one). Remove an app in AltStore. |
| App won't open: "no longer available" | It wasn't refreshed in time. Open AltStore → My Apps → Refresh All. |

## For developers

- `BlockerCore/` is a Swift package with all the logic: prefix validation, prefix → number ranges, settings storage, and App Group lookup.
  Tests run with `swift test`.
- `App/` is the SwiftUI screen. `CallBlocker/` is the Call Directory extension.
- `project.yml` is the XcodeGen spec. `.github/workflows/build.yml` runs the tests, builds unsigned, ad-hoc signs
  with the App Group entitlements, and uploads `PrefixBlocker.ipa`.
