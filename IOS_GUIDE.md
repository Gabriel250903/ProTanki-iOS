# ProTanki Client (iOS) — Experimental v1 (Custom Controls)

Welcome to **ProTanki Client for iOS (Experimental v1)**! This is a `WKWebView` custom client for `play-protanki.com` featuring **Custom Mobile Touch Controls & HUD Layout Editor**, **Gyroscope Aiming**, **Haptic Feedback**, and a draggable floating **PT** settings button in fullscreen landscape mode.

> **Current Status (v1):** This initial iOS release focuses on **Custom Mobile Controls**, **Gyroscope**, and **Haptics** so players can test touch gameplay and stability on real iPhones/iPads. **ProTanki Pack** shaders/modules, **On-Device Texture Swapper**, **Local Replays / History / Chat Translator**, **FFmpeg MP4 Export**, and **Discord Rich Presence** are **not** included yet.

---

## Device Compatibility & Requirements

- **iOS / iPadOS Version:** Requires **iOS 15.0** or newer (WebGL2 requirement; iPhone and iPad, landscape orientation).
- **No Jailbreak Required:** Installable on stock iOS using a free Apple ID via **Sideloadly**, **AltStore**, or **SideStore** (or **TrollStore** on supported older iOS versions).
- **PC/Mac Needed for First Sideload:** You need a Windows PC or Mac to install the unsigned `.ipa` the first time (and refresh every 7 days with a free Apple ID; **SideStore** can auto-refresh over Wi-Fi without a PC after initial setup).

---

## 1. How to Install (Sideloadly — Free Apple ID)

1. Download `ProTankiClient-unsigned.ipa` from **GitHub Releases** (or GitHub Actions artifacts).
2. Install **Sideloadly** (`sideloadly.io`) on Windows or Mac.
   - *Windows users:* Install standalone **iTunes** (from Apple, not Microsoft Store) and **iCloud** so Apple USB drivers work.
3. Connect your iPhone/iPad via USB and tap **Trust** on the device.
4. Open Sideloadly, select your device, drag in `ProTankiClient-unsigned.ipa`, enter your **Apple ID**, and click **Start**.
5. On your iPhone/iPad:
   - **Settings → General → VPN & Device Management** → tap your Apple ID → **Trust**.
   - *(iOS 16+)* **Settings → Privacy & Security → Developer Mode** → **ON** (reboot when prompted).

---

## 2. What's Included in v1

- **Custom Mobile Touch Controls & HUD Editor** (joysticks, buttons, layout presets, sensitivity, opacity)
- **Gyroscope Aiming** (`CoreMotion`)
- **Haptic Feedback** on controls
- **Floating PT Button** (tap to open Mobile Controls settings; drag anywhere; supports Visible / Ghost / Hidden modes)
- **Fullscreen Landscape Mode** with auto-sleep disabled

### Not Yet Available on iOS
- **ProTanki Pack** visual shaders & lobby/battle modules
- **On-Device Texture Swapper**
- **Battle History / Replays / Chat Translator / Profile Viewer**
- **FFmpeg MP4 Replay Export** & **Discord Rich Presence**

For the full Android feature set, see `ANDROID_GUIDE.md` in the main repository.

---

## 3. Troubleshooting

- **App won't open after 7 days?** Re-sign `ProTankiClient-unsigned.ipa` with Sideloadly (or refresh in SideStore/AltStore) without deleting the app so your saved HUD layout stays intact.
- **PT button doesn't open settings right away?** Wait until `play-protanki.com` finishes loading, then tap **PT** again.
- **Game reloads or crashes in heavy battles?** `WKWebView` enforces strict RAM limits on older devices. Close background apps and lower in-game graphics settings if needed.
