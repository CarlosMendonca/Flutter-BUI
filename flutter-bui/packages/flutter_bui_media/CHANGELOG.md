# Changelog

All notable changes to `flutter_bui_media` will be documented in this file.

## 0.4.1

- **BREAKING**: Migrated video playback from `media_kit` / `media_kit_video` (`BuiMediaKitController`) to SwiftPM-native `video_player: ^2.14.1` and `video_player_win: ^3.3.2`, introducing `BuiVideoPlayerController` with Web/Wasm-safe conditional source loading (`http://`, `https://`, `blob:`, `data:`, `asset:`, `openAsset`, and native `dart:io` local files) and automatic graceful fallback to `BuiProceduralVideoController`.
- Achieved 100% CocoaPods-free Apple Swift Package Manager (SwiftPM) support across all native Apple plugins (`video_player_avfoundation`, `file_selector_macos`, and `file_selector_ios` all ship `Package.swift`).
- Upgraded Flutter SDK target to `3.50.3` (Dart `3.14.3`, `environment: sdk: ^3.12.0`, `flutter: '>=3.44.0'`) and updated dependency constraints to `file_selector: ^1.1.0`, `video_player: ^2.14.1`, `video_player_win: ^3.3.2`, `flutter_bui: ^0.4.1`, and `flutter_lints: ^6.0.0` with clean `pub upgrade` and `pub downgrade` analysis.
- Synced upstream `BUI` reference submodule to `4037f759` and cleaned up `dart doc --validate-links` warnings and README links.

## 0.4.0

- Initial public `pub.dev` release of `flutter_bui_media`, the optional hardware-accelerated video and native OS file-dialog companion package for `flutter_bui`.
- Added `BuiMediaKitController`, implementing `BuiVideoController` on top of `media_kit` and `media_kit_video` with automatic graceful fallback to `BuiProceduralVideoController` when native `libmpv` libraries are unavailable.
- Added `BuiNativeFileDialog` and `BuiFileTypeGroup` presets (`blenderFiles`, `threeDAssets`, `images`, `videos`, `pythonScripts`) wrapping `file_selector` with null-byte path sanitization.
- Added a minimal runnable showcase application in `example/`.
