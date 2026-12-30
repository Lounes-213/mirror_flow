# MirrorFlow

<p align="center">
  <img src="assets/images/brand_banner.svg" alt="MirrorFlow Banner" width="840" />
</p>

**Simple, safe, bilingual (English / العربية) desktop GUI for [scrcpy](https://github.com/Genymobile/scrcpy) on Windows, macOS, and Linux.**

---

## Highlights

- **Simple Mode (default):** Pick your phone, choose one of 4 quality presets (**Fast**, **Balanced**, **Ultra**, **Gaming**), toggle quick options, and click **Start mirroring**.
- **Advanced Mode:** Full access to all `scrcpy` configuration dialogs (Video, Audio, Recording, Window, Control, HID/OTG, Device Behavior, Camera, Virtual Display, Misc, Library, Profiles, Updates, and live Console).
- **Bilingual EN / AR with true RTL:** Switch live between **English (LTR)** and **العربية (RTL)** right from the top bar. Uses `Inter` for English and `Cairo` for Arabic.
- **PC-Safe Process Management:**
  - Invokes resolved `scrcpy` and `adb` binaries directly (`runInShell: false`) — avoids command injection and handles spaces/Unicode paths cleanly.
  - **Never** runs `pkill -f scrcpy` or global `taskkill /IM scrcpy.exe` — tracks and closes **only** its own session PID tree (including on OS window close via `WindowListener`).
  - Enforces timeouts on helper commands and decodes output with `Utf8Decoder(allowMalformed: true)` so Windows locales never crash streams.
  - Validates IPv4 addresses, ports, 6-digit pairing codes, paths, and `.apk` files before execution.
- **Custom Vector Brand System & Multi-Platform Icons:** Obsidian-slate palette (`#0B0F12`) with signal-teal accent (`#2DD4BF`), vector SVG artwork (`assets/images/`), Windows multi-resolution `.ico`, macOS iconset PNGs, and Linux `app_icon.png`.
- **Automated Tests & CI:** Includes unit tests under `test/` and GitHub Actions workflow running `flutter analyze` and `flutter test` before building Windows, Linux, and macOS bundles.

---

## Getting Started

### Prerequisites
- Flutter SDK `>= 3.10.4`
- `scrcpy` & `adb` (auto-detected on `PATH`, common folders, or Android SDK; or pick manually in the app)
- Android device with USB debugging enabled (or Wireless debugging on Android 11+)

### Run & Verify

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows   # or macos / linux
```

### Build Release

```bash
flutter build windows --release
flutter build macos --release
flutter build linux --release
```

---

## Credits & License

- Licensed under **GNU General Public License v3.0** (see [LICENSE](LICENSE)).
- Based on open-source [Super Scrcpy](https://github.com/anandssm/super_scrcpy) by Anand Kumar (`@anandssm`).
- Powered by [scrcpy](https://github.com/Genymobile/scrcpy) by Genymobile.
