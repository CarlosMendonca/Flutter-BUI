---
title: Platform Support
description: Backend matrix and platform-specific details for flutter_bui_media across macOS, iOS, Windows, Android, Web/Wasm, and Linux.
weight: 2
---

`flutter_bui_media` runs cleanly across all 6 Flutter target platforms and WebAssembly (Wasm) without unconditional `dart:io` imports.

## Platform Matrix

| Platform | Video Playback Backend | File Dialog Backend | Packaging & Notes |
| :--- | :--- | :--- | :--- |
| **macOS** | `video_player_avfoundation` (AVFoundation) | `file_selector_macos` (NSOpenPanel / NSSavePanel) | 100% SwiftPM — zero CocoaPods. Requires sandbox entitlements when sandboxed. |
| **iOS** | `video_player_avfoundation` (AVFoundation) | `file_selector_ios` (UIDocumentPicker) | 100% SwiftPM — zero CocoaPods. `saveFile` / `selectDirectory` may return `null` where unsupported by iOS. |
| **Windows** | Optional `video_player_win` (Windows Media Foundation) or automatic `BuiProceduralVideoController` fallback | `file_selector_windows` (IFileDialog) | Add `video_player_win: ^3.3.2` to app `pubspec.yaml` for native Media Foundation playback (zero Dart wiring); omit for automatic fallback without `MissingPluginException`. |
| **Android** | `video_player_android` (Media3 ExoPlayer) | `file_selector_android` (Storage Access Framework) | Hardware-accelerated ExoPlayer texture view. Add `INTERNET` permission for network streams. |
| **Web / Wasm** | `video_player_web` (HTML5 `<video>`) | `file_selector_web` (Browser `<input type="file">`) | Supports `http://`, `https://`, `blob:`, `data:`, and `asset:`. Local filesystem paths fall back cleanly to `BuiProceduralVideoController`. |
| **Linux** | Optional `video_player_linux` (GStreamer) or automatic `BuiProceduralVideoController` fallback | `file_selector_linux` (GTK / XDG Desktop Portal) | Add `video_player_linux` to app `pubspec.yaml` for native GStreamer playback (zero Dart wiring); omit for automatic fallback without `MissingPluginException`. |

## Platform-Specific Details

### macOS & iOS (AVFoundation + SwiftPM)

`flutter_bui_media` drives Flutter's official `video_player_avfoundation` backend via `VideoPlayerPlatform.instance` and uses `file_selector_macos` / `file_selector_ios` for OS pickers. Because every native Apple plugin includes a `Package.swift` manifest, Flutter projects build with Swift Package Manager and require no CocoaPods installation.

### Windows Desktop & Optional `video_player_win` (Media Foundation)

Flutter's official `video_player` package does not ship a built-in Windows backend. `flutter_bui_media` supports both zero-dependency fallback and 1-line opt-in federated Media Foundation playback on Windows:

1. **Optional `video_player_win` (zero Dart wiring)**: Add `video_player_win: ^3.3.2` to your **application's** `pubspec.yaml`. Flutter's federated plugin registrant automatically registers `WindowsVideoPlayer` with `VideoPlayerPlatform.instance` using Windows Media Foundation (no external DLL bundling needed). `BuiVideoPlayerController` immediately handles texture creation, volume, looping, rotation correction, and clean teardown on `dispose()`, reporting `controller.isNativeBackendRegistered == true` and `controller.backendName == 'Media Foundation (video_player_win)'`.
2. **Zero-crash automatic fallback**: Without `video_player_win`, calling `open()` or `openAsset()` catches `MissingPluginException` / `UnimplementedError` and activates `BuiProceduralVideoController` automatically, setting `controller.isUsingFallback == true`, `controller.backendName == 'Procedural Fallback'`, and populating `controller.lastError` and `controller.lastErrorCode`.

Native Windows file dialogs (`openFile`, `openFiles`, `saveFile`, `selectDirectory`) work out of the box via `file_selector_windows` (`IFileDialog`).

### Android (ExoPlayer)

`video_player_android` renders decoded frames into a Flutter texture (`VideoViewType.textureView`), honoring `rotationCorrection` metadata automatically via `RotatedBox` inside `BuiVideoPlayerController.buildViewport()`.

### Web & WebAssembly (HTML5 `<video>` & Browser Caveats)

Because `BuiVideoPlayerController` isolates `dart:io`-dependent source handling via conditional imports (`bui_video_source_stub.dart` vs `bui_video_source_io.dart`), the package compiles cleanly to both JS and Wasm (`dart2wasm`):

- **Supported sources on Web**: `http://`, `https://`, `blob:`, `data:`, and bundled Flutter assets (`asset:...` or `openAsset(...)`).
- **CORS requirements**: Remote `http://` / `https://` streams played in HTML5 `<video>` must serve appropriate `Access-Control-Allow-Origin` headers for browser playback.
- **Autoplay policy**: Modern browsers may block unmuted `autoPlay: true` playback until the user interacts with the page. Start muted (`initialVolume: 0.0`) or call `play()` from a button click handler.
- **Local file paths**: Passing a desktop filesystem path (such as `/renders/clip.mp4`) on Web throws an internal `UnsupportedError` which `BuiVideoPlayerController` catches and converts into a graceful `BuiProceduralVideoController` fallback with `lastError = 'Media source is unsupported on this platform'`.
- **Browser file pickers**: `BuiNativeFileDialog.openFile` and `openFiles` trigger the browser's native file chooser. `selectDirectory` is unsupported by browsers and returns `null` safely.

### Linux Desktop & Optional `video_player_linux` (GStreamer)

Flutter's official `video_player` package does not ship a built-in Linux backend. `flutter_bui_media` supports both zero-dependency fallback and opt-in federated GStreamer playback on Linux:

1. **Optional `video_player_linux` (zero Dart wiring)**: Add `video_player_linux` to your **application's** `pubspec.yaml` (`video_player_linux: ^0.1.0` once published to `pub.dev`, or a local `path:` dependency for local development). Flutter's federated plugin registrant automatically registers `VideoPlayerLinux` with `VideoPlayerPlatform.instance`. `BuiVideoPlayerController` immediately routes `http://`, `https://`, `rtsp://`, `rtmp://`, `asset:`, and local file sources through GStreamer, reports `controller.isNativeBackendRegistered == true` and `controller.backendName == 'GStreamer (video_player_linux)'`, forwards `setPlaybackSpeed(...)`, and surfaces structured error codes (such as `missing_codec`, `unsupported_source`, and `gstreamer_error`) via `controller.lastErrorCode`.
2. **Zero-crash automatic fallback**: Without `video_player_linux` (and in headless `flutter test` environments), calling `open()` or `openAsset()` catches `MissingPluginException` / `UnimplementedError` and activates `BuiProceduralVideoController` automatically, setting `controller.isUsingFallback == true`, `controller.backendName == 'Procedural Fallback'`, and populating `controller.lastError` and `controller.lastErrorCode`.
3. **Custom `VideoPlayerPlatform` registration**: Because `BuiVideoPlayerController` talks directly to `VideoPlayerPlatform.instance`, you can also register any other custom Linux `VideoPlayerPlatform` implementation before creating controllers:

```dart
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  // Optional: register a custom VideoPlayerPlatform backend if not using
  // federated plugin auto-registration (such as video_player_win or
  // video_player_linux):
  // VideoPlayerPlatform.instance = MyDesktopVideoPlayerPlatform();
  runApp(const BuiApp(home: MediaPlayerDemo()));
}
```

Native Linux file dialogs (`openFile`, `openFiles`, `saveFile`, `selectDirectory`) work out of the box via `file_selector_linux` (GTK / XDG Desktop Portal).
