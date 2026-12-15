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
| **Windows** | `video_player_win` (Windows Media Foundation) | `file_selector_windows` (IFileDialog) | Native Media Foundation H.264/MP4 decoding; no external DLL bundling needed. |
| **Android** | `video_player_android` (Media3 ExoPlayer) | `file_selector_android` (Storage Access Framework) | Hardware-accelerated ExoPlayer texture view. Add `INTERNET` permission for network streams. |
| **Web / Wasm** | `video_player_web` (HTML5 `<video>`) | `file_selector_web` (Browser `<input type="file">`) | Supports `http://`, `https://`, `blob:`, `data:`, and `asset:`. Local filesystem paths fall back cleanly to `BuiProceduralVideoController`. |
| **Linux** | Automatic `BuiProceduralVideoController` fallback (or custom `VideoPlayerPlatform`) | `file_selector_linux` (GTK / XDG Desktop Portal) | Never throws `MissingPluginException` when no native Linux video backend is registered. |

## Platform-Specific Details

### macOS & iOS (AVFoundation + SwiftPM)

`flutter_bui_media` drives Flutter's official `video_player_avfoundation` backend via `VideoPlayerPlatform.instance` and uses `file_selector_macos` / `file_selector_ios` for OS pickers. Because every native Apple plugin includes a `Package.swift` manifest, Flutter projects build with Swift Package Manager and require no CocoaPods installation.

### Windows (Windows Media Foundation)

`video_player_win` registers itself as the Windows `VideoPlayerPlatform` implementation using Windows Media Foundation. `BuiVideoPlayerController` automatically handles texture creation, volume, looping, rotation correction, and clean teardown on `dispose()`.

### Android (ExoPlayer)

`video_player_android` renders decoded frames into a Flutter texture (`VideoViewType.textureView`), honoring `rotationCorrection` metadata automatically via `RotatedBox` inside `BuiVideoPlayerController.buildViewport()`.

### Web & WebAssembly (HTML5 `<video>` & Browser Caveats)

Because `BuiVideoPlayerController` isolates `dart:io`-dependent source handling via conditional imports (`bui_video_source_stub.dart` vs `bui_video_source_io.dart`), the package compiles cleanly to both JS and Wasm (`dart2wasm`):

- **Supported sources on Web**: `http://`, `https://`, `blob:`, `data:`, and bundled Flutter assets (`asset:...` or `openAsset(...)`).
- **CORS requirements**: Remote `http://` / `https://` streams played in HTML5 `<video>` must serve appropriate `Access-Control-Allow-Origin` headers for browser playback.
- **Autoplay policy**: Modern browsers may block unmuted `autoPlay: true` playback until the user interacts with the page. Start muted (`initialVolume: 0.0`) or call `play()` from a button click handler.
- **Local file paths**: Passing a desktop filesystem path (such as `/renders/clip.mp4`) on Web throws an internal `UnsupportedError` which `BuiVideoPlayerController` catches and converts into a graceful `BuiProceduralVideoController` fallback with `lastError = 'Media source is unsupported on this platform'`.
- **Browser file pickers**: `BuiNativeFileDialog.openFile` and `openFiles` trigger the browser's native file chooser. `selectDirectory` is unsupported by browsers and returns `null` safely.

### Linux Desktop & Custom `VideoPlayerPlatform` Registration

Flutter's official `video_player` package does not ship a built-in Linux backend. On Linux desktop (and in headless `flutter test` environments):

1. **Zero-crash automatic fallback**: Calling `open()` or `openAsset()` catches `MissingPluginException` / `UnimplementedError` and activates `BuiProceduralVideoController` automatically, setting `controller.isUsingFallback == true` and populating `controller.lastError`.
2. **Opt-in custom Linux backend**: Because `BuiVideoPlayerController` talks directly to `VideoPlayerPlatform.instance`, you can register any community Linux `VideoPlayerPlatform` implementation before creating controllers:

```dart
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  // Register a custom VideoPlayerPlatform backend on Linux if desired:
  // VideoPlayerPlatform.instance = MyLinuxVideoPlayerPlatform();
  runApp(const BuiApp(home: MediaPlayerDemo()));
}
```

Native Linux file dialogs (`openFile`, `openFiles`, `saveFile`, `selectDirectory`) work out of the box via `file_selector_linux` (GTK / XDG Desktop Portal).
