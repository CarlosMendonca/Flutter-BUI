# flutter_bui_example

Unified desktop & cross-platform showcase gallery recreating **all 18 upstream BUI example applications** using 100% native Dart/Flutter widgets from [`flutter_bui`](../README.md).

## Running the Gallery

```bash
# Linux desktop
flutter run -d linux

# macOS desktop (run from a local GUI Terminal session, not SSH)
flutter run -d macos

# Windows desktop
flutter run -d windows

# Web (Chrome)
flutter run -d chrome
```

### Interactive Shell Controls
- **App Switcher / Quick Jump (`Ctrl+K`):** Switch instantly across all 18 recreated BUI apps (Blender Core, Desktop & Studio Tools, Web & Rust Ports, Scale & Media).
- **Theme Preset:** Toggle live between **Blender 5.x Dark** and **Blender 5.x Light**.
- **UI Scale (`0.75x`–`2.0x`):** Live Blender DPI unit scaling (`20px` base unit at `1.0x`).
- **Focus Mode:** Toggle between `BuiFocusMode.blenderClassic` (hover shortcuts, `Tab` in text/number fields) and `BuiFocusMode.fullAccessible` (full keyboard `Tab` focus rings).
- **Undo / Redo (`Ctrl+Z` / `Ctrl+Shift+Z`):** Global 128-step coalescing undo history.

## Platform Caveats & Troubleshooting

- **macOS `Failed to foreground app; open returned 1`:**
  - Ensure you run `flutter run -d macos` from a **local GUI Terminal** on the Mac (over SSH, `/usr/bin/open` cannot talk to `WindowServer` and exits with `1`).
  - To inspect native stderr directly without `/usr/bin/open`, run:
    ```bash
    ./build/macos/Build/Products/Debug/flutter_bui_example.app/Contents/MacOS/flutter_bui_example
    ```
- **macOS Swift Package Manager (SwiftPM):**
  - `macos/` is configured for Flutter Swift Package Manager (`FlutterGeneratedPluginSwiftPackage`, `MACOSX_DEPLOYMENT_TARGET = 12.0`) with zero CocoaPods files (`Podfile`/`Podfile.lock`/`Pods`) and zero external native plugins.
- **macOS App Sandbox (`macos/Runner/*.entitlements`):**
  - Default Flutter macOS entitlements enable `com.apple.security.app-sandbox` without `network.client` or `files.user-selected.read-write`. Add those keys (or set `app-sandbox` to `false`) if testing real host filesystem dialogs or remote HTTP streams.
- **Video Playback (`Asset Browser & Media Player` — App #18):**
  - Uses `flutter_bui`'s built-in 60 fps `BuiProceduralVideoController` and modal `BuiFileDialog` with zero native plugin dependencies. For hardware-accelerated `video_player` playback and OS-native file dialogs, see [`flutter_bui_media`](../../flutter_bui_media/README.md).
- **Cursor Warping on Wayland / Web:**
  - Infinite screen-edge scrubbing wraps the OS cursor on Windows, macOS, and Linux X11; on pure Wayland and Web it gracefully falls back to hidden-cursor delta tracking.

See the full architectural breakdown in [`../README.md` — Good to know](../README.md#good-to-know).
