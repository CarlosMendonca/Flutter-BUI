<h1 align="center">flutter_bui_media</h1>

<p align="center">
  Optional hardware-accelerated video playback and native OS file-dialog companion package for <a href="https://pub.dev/packages/flutter_bui">flutter_bui</a>.<br>
  Pairs SwiftPM-native <code>BuiVideoPlayerController</code> (official <code>video_player</code> + optional Windows/Linux desktop backends, with automatic procedural fallback) and Blender-preset <code>BuiNativeFileDialog</code> wrappers.
</p>

<p align="center">
  <a href="https://pub.dev/packages/flutter_bui_media"><img src="https://img.shields.io/pub/v/flutter_bui_media.svg" alt="pub package"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml"><img src="https://github.com/CarlosMendonca/Flutter-BUI/actions/workflows/flutter-test.yaml/badge.svg" alt="Flutter Test CI"></a>
  <a href="https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_media/LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL-3.0-or-later"></a>
</p>

<p align="center">
  <a href="https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_media/">Docs</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#light-and-dark-mode">Light &amp; Dark</a> ·
  <a href="#credits">Credits</a> ·
  <a href="#licenses">Licenses</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_media/docs/static/images/demo-dark.webp">
  <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_media/docs/static/images/demo-light.webp" alt="flutter_bui_media showcase demo app">
</picture>

> **Experimental port:** This project is an experiment using Gemini models to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter and comes with no guarantees or warranties (see [CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Quick start

```bash
flutter pub add flutter_bui flutter_bui_media
```

macOS, iOS, Android, and Web work out of the box via Flutter's official `video_player` plugin. For native desktop playback on Windows or Linux, add the optional 1-line federated backend directly to your **application's** `pubspec.yaml` (e.g., `flutter pub add video_player_linux` — zero Dart wiring required):

```yaml
# Optional desktop backends (Windows & Linux)
dependencies:
  video_player_win: ^3.3.2   # Windows (Media Foundation)
  video_player_linux: ^0.1.1 # Linux (GStreamer; https://pub.dev/packages/video_player_linux)
```

```dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_media/flutter_bui_media.dart';

void main() => runApp(const BuiApp(home: MediaPlayerDemo()));

class MediaPlayerDemo extends StatefulWidget {
  const MediaPlayerDemo({super.key});

  @override
  State<MediaPlayerDemo> createState() => _MediaPlayerDemoState();
}

class _MediaPlayerDemoState extends State<MediaPlayerDemo> {
  late final BuiVideoPlayerController _controller = BuiVideoPlayerController(
    looping: true,
    initialVolume: 0.8,
  );

  Future<void> _openVideo() async {
    final path = await BuiNativeFileDialog.openFile(
      typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
      confirmButtonText: 'Open Video',
    );
    if (path != null && mounted) {
      await _controller.open(path, play: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: BuiPanel(
        title: 'Media Player',
        children: <Widget>[
          SizedBox(height: 240, child: BuiVideo(controller: _controller)),
          BuiButton(
            text: 'Open Video...',
            icon: BuiIcons.fileMovie,
            onPressed: () => unawaited(_openVideo()),
          ),
        ],
      ),
    );
  }
}
```

Read the full setup and API guide in the **[flutter_bui_media documentation](https://carlosmendonca.github.io/Flutter-BUI/flutter_bui_media/)** or browse the runnable **[example app](https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui_media/example)**.

## Light and dark mode

`BuiVideo` transport chrome, controls, and surrounding panels automatically inherit the active Blender 5.x Dark (`BuiThemeData.dark()`) or Light (`BuiThemeData.light()`) theme from `BuiApp` / `BuiScope`.

<table>
  <tr>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_media/docs/static/images/demo-dark.webp" alt="flutter_bui_media Blender Dark theme">
      <br>
      <sub><b>Blender Dark</b> (<code>BuiThemeData.dark()</code>)</sub>
    </td>
    <td align="center">
      <img src="https://raw.githubusercontent.com/CarlosMendonca/Flutter-BUI/main/flutter-bui/packages/flutter_bui_media/docs/static/images/demo-light.webp" alt="flutter_bui_media Blender Light theme">
      <br>
      <sub><b>Blender Light</b> (<code>BuiThemeData.light()</code>)</sub>
    </td>
  </tr>
</table>

Toggle between Blender Dark and Light themes at the root `BuiApp` or `BuiScope`:

```dart
BuiApp(
  theme: isDark ? BuiThemeData.dark() : BuiThemeData.light(),
  home: const MediaPlayerDemo(),
)
```

## Good to know

- **Cross-platform playback & automatic fallback**: `BuiVideoPlayerController` depends solely on Flutter's official `video_player` (`video_player_avfoundation` on macOS/iOS, `video_player_android` on Android, `video_player_web` on Web) and automatically detects optional federated desktop backends (`video_player_win` for Windows Media Foundation, `video_player_linux` for Linux GStreamer) when added to your app's `pubspec.yaml`—zero Dart wiring required. On platforms without a registered `VideoPlayerPlatform` (such as Windows without `video_player_win`, Linux without `video_player_linux`, or headless CI tests), it falls back cleanly to `BuiProceduralVideoController`, inspectable via `controller.isUsingFallback`, `controller.isNativeBackendRegistered`, `controller.backendName`, and `controller.lastErrorCode`.
- **Optional desktop backends (`video_player_win` & `video_player_linux`)**: Add [`video_player_win: ^3.3.2`](https://pub.dev/packages/video_player_win) (Windows Media Foundation) and/or [`video_player_linux: ^0.1.1`](https://pub.dev/packages/video_player_linux) (Linux GStreamer) directly to your **application's** `pubspec.yaml` (or run `flutter pub add video_player_linux`) for native desktop decoding. Omit either backend to keep automatic procedural fallback with zero third-party native media dependencies.
- **100% CocoaPods-free Apple SwiftPM**: All native Apple plugins (`video_player_avfoundation`, `file_selector_macos`, and `file_selector_ios`) ship `Package.swift` manifests, so macOS and iOS apps depending on `flutter_bui_media` build cleanly with Flutter Swift Package Manager and zero CocoaPods (`Podfile` / `Pods`).
- **macOS App Sandbox entitlements**: Add `com.apple.security.files.user-selected.read-write` and `com.apple.security.network.client` to `macos/Runner/DebugProfile.entitlements` and `Release.entitlements` when `com.apple.security.app-sandbox` is enabled (or disable sandboxing for non-App-Store desktop tools).
- **Web & Wasm compatibility**: `BuiVideoPlayerController` never imports `dart:io` unconditionally—`http://`, `https://`, `rtsp://`, `rtmp://`, `blob:`, `data:`, and `asset:` sources are classified portably (with `http://`, `https://`, `blob:`, `data:`, and `asset:` played via `video_player_web` HTML5 `<video>`), while local filesystem paths cleanly fall back to `BuiProceduralVideoController` on Web/Wasm. `BuiNativeFileDialog` delegates to `file_selector`'s browser picker (directory selection is unsupported on Web).
- **Experimental port**: This project is strictly an experiment in using Gemini models to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with no guarantees or warranties.
- **Best-effort contributions**: Pull requests may be accepted on a best-effort basis; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models (see [CONTRIBUTING.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).

## Credits

`flutter_bui_media` is part of an experimental port created using Gemini models to bring **[BUI](https://github.com/ppmpreetham/BUI)** by Preetham ([bui.preetham.top](https://bui.preetham.top)) to 100% native Dart and Flutter, inspired by Blender's user interface design, and builds on Flutter's official [`video_player`](https://pub.dev/packages/video_player) and [`file_selector`](https://pub.dev/packages/file_selector) plugins. It comes with no guarantees or warranties; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models.

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.

## Licenses

| Component | License | Reference |
| --- | --- | --- |
| `flutter_bui_media` | GPL-3.0-or-later | [LICENSE](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_media/LICENSE) |
| `flutter_bui` & upstream BUI integration | GPL-3.0-or-later | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_media/THIRD_PARTY_NOTICES.md) |
| `video_player`, `video_player_platform_interface`, `file_selector`, Flutter SDK (direct dependencies) | BSD-3-Clause | [THIRD_PARTY_NOTICES.md](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/flutter-bui/packages/flutter_bui_media/THIRD_PARTY_NOTICES.md) |
