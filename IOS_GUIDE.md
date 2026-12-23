# ProTanki Client (iOS) — Experimental v1 (Custom Controls)

Welcome to **ProTanki Client for iOS (Experimental v1)**! This is a `WKWebView` custom client for `play-protanki.com` featuring **Custom Mobile Touch Controls & HUD Layout Editor**, **Gyroscope Aiming**, **Haptic Feedback**, and a draggable floating **PT** settings button in fullscreen landscape mode.

> **Current Status (v1):** This initial iOS release focuses on **Custom Mobile Controls**, **Gyroscope**, and **Haptics** so players can test touch gameplay and stability on real iPhones/iPads.

---

## Device Compatibility & Requirements

- **iOS / iPadOS Version:** Requires **iOS 15.0** or newer (WebGL2 requirement; iPhone and iPad, landscape orientation).
- **No Jailbreak Required:** Installable on stock iOS using a free Apple ID via **Sideloadly**, **AltStore**, or **SideStore** (or **TrollStore** on supported older iOS versions).
- **PC/Mac Needed for First Sideload:** You need a Windows PC or Mac to install the unsigned `.ipa` the first time. Free Apple ID signatures expire every **7 days** (with a **3-app limit**).

---

## 1. Choosing an Install Method (.ipa Alternatives)

Pick whichever sideload tool fits your setup:

### Option A — SideStore (Recommended for PC-Free Refresh)
- **Best for:** Refreshing every 7 days **directly on your iPhone/iPad over Wi-Fi** without needing a PC/Mac again.
- **How it works:** Use a PC/Mac **once** to install **SideStore** (`sidestore.io`), then import `ProTankiClient-unsigned.ipa` inside SideStore on your device. You can also set up an iOS Shortcut to auto-refresh before the 7-day timer expires.

### Option B — Sideloadly (Easiest One-Time Setup)
1. Download `ProTankiClient-unsigned.ipa` from **GitHub Releases** (or GitHub Actions artifacts).
2. Install **Sideloadly** (`sideloadly.io`) on Windows or Mac.
   - *Windows users:* Install standalone **iTunes** (from Apple, not Microsoft Store) and **iCloud** so Apple USB drivers work.
3. Connect your iPhone/iPad via USB and tap **Trust** on the device.
4. Open Sideloadly, select your device, drag in `ProTankiClient-unsigned.ipa`, enter your **Apple ID**, and click **Start**.
5. *(Optional)* Enable **Wi-Fi Auto-Refresh** in Sideloadly so it re-signs automatically whenever your device and PC are on the same Wi-Fi.

### Option C — AltStore
- Similar to Sideloadly, using **AltServer** (`altstore.io`) on your Windows PC or Mac. Open AltStore on your iPhone/iPad while on the same Wi-Fi as AltServer to install and refresh `ProTankiClient-unsigned.ipa`.

### Option D — TrollStore (Permanent, Older iOS Only)
- If your device is on a supported version (**iOS 15.0 – 16.6.1 / 17.0** depending on device/exploit), **TrollStore** (`github.com/opa334/TrollStore`) installs `ProTankiClient-unsigned.ipa` **permanently** with no 7-day expiry, no 3-app limit, and no PC needed.

---

## 2. Required First-Time iOS Settings (Options A / B / C)

Before opening the app for the first time:
1. **Trust the Certificate:** **Settings → General → VPN & Device Management** → tap your Apple ID → **Trust**.
2. **Enable Developer Mode (iOS 16+):** **Settings → Privacy & Security → Developer Mode** → **ON** (reboot when prompted).

---

## 3. What's Included in v1

- **Custom Mobile Touch Controls & HUD Editor** (joysticks, buttons, layout presets, sensitivity, opacity)
- **Gyroscope Aiming** (`CoreMotion`)
- **Haptic Feedback** on controls
- **Floating PT Button** (tap to open Mobile Controls settings; drag anywhere; supports Visible / Ghost / Hidden modes)
- **Fullscreen Landscape Mode** with auto-sleep disabled

---

## 4. Troubleshooting

- **App won't open after 7 days?** Re-sign `ProTankiClient-unsigned.ipa` with Sideloadly (or refresh in SideStore/AltStore) without deleting the app so your saved HUD layout stays intact.
- **PT button doesn't open settings right away?** Wait until `play-protanki.com` finishes loading, then tap **PT** again.
- **Game reloads or crashes in heavy battles?** `WKWebView` enforces strict RAM limits on older devices. Close background apps and lower in-game graphics settings if needed.
