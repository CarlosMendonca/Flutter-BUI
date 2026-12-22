---
title: Installation
description: Install flutter_bui_media, wire BuiVideoPlayerController with BuiNativeFileDialog, and configure Apple SwiftPM and macOS sandbox entitlements.
weight: 1
---

Add both `flutter_bui` and `flutter_bui_media` to your Flutter project.

## 1. Add Dependencies

```bash
flutter pub add flutter_bui flutter_bui_media
```

Or declare them directly in `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_bui: ^0.4.1
  flutter_bui_media: ^0.4.1
```

`flutter_bui_media` depends exclusively on official federated Flutter plugins (`video_player`, `video_player_platform_interface`, `file_selector`). macOS, iOS, Android, and Web work out of the box with no external FFmpeg, libmpv, or CocoaPods setup required; Windows and Linux opt into native playback with a 1-line federated backend in your application's `pubspec.yaml`.

## 2. Minimal Quickstart

Pair `BuiVideoPlayerController` with `BuiVideo` from `flutter_bui` and `BuiNativeFileDialog` to open and play user-selected clips:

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

## 3. Optional Desktop Video Backends (Windows & Linux)

`flutter_bui_media` intentionally depends only on official `flutter.dev` plugins, keeping third-party desktop video backends **optional** so Windows and Linux apps without extra native dependencies run cleanly with automatic `BuiProceduralVideoController` fallback.

To enable hardware-accelerated native playback on **Windows** (Media Foundation via `video_player_win`) and/or **Linux** (GStreamer with OpenGL texture rendering and automatic pixel-buffer fallback via `video_player_linux`), add the desired federated plugin directly to your **application's** `pubspec.yaml`—zero Dart registration code is required because Flutter's federated `video_player` plugin mechanism registers `WindowsVideoPlayer` and `VideoPlayerLinux` automatically:

```yaml
dependencies:
  flutter_bui: ^0.4.1
  flutter_bui_media: ^0.4.1
  # Optional desktop federated video backends (Windows & Linux):
  video_player_win: ^3.3.2   # Windows (Media Foundation)
  video_player_linux: ^0.1.0 # Linux (GStreamer; once published to pub.dev)
```

While testing against a local sibling checkout before `video_player_linux` is published to `pub.dev`, keep `video_player_linux: ^0.1.0` in your app's `pubspec.yaml` and copy `flutter-bui/pubspec_overrides.yaml.example` to a gitignored `pubspec_overrides.yaml`:

```yaml
# pubspec_overrides.yaml (gitignored)
dependency_overrides:
  video_player_linux:
    path: ../../video_player_linux
```

Remove either dependency from your app's `pubspec.yaml` at any time to revert to automatic `BuiProceduralVideoController` fallback on that platform. At runtime, inspect `controller.isNativeBackendRegistered` and `controller.backendName` (reports `'Media Foundation (video_player_win)'` on Windows and `'GStreamer (video_player_linux)'` on Linux during active playback).

## 4. Apple SwiftPM & macOS Sandbox Entitlements

All Apple plugins used by `flutter_bui_media` (`video_player_avfoundation`, `file_selector_macos`, `file_selector_ios`) ship native `Package.swift` manifests and build cleanly under Flutter's Swift Package Manager with **zero CocoaPods (`Podfile` / `Pods`)**.

If your macOS runner enables App Sandbox (`com.apple.security.app-sandbox`), add file-picker and network entitlements to both `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
<key>com.apple.security.network.client</key>
<true/>
```

- `com.apple.security.files.user-selected.read-write` enables `BuiNativeFileDialog` open, save, and directory pickers.
- `com.apple.security.network.client` enables streaming `https://` video sources with `BuiVideoPlayerController.open()`.

## 5. Android & iOS Network Permissions

- **Android**: Add `<uses-permission android:name="android.permission.INTERNET"/>` in `android/app/src/main/AndroidManifest.xml` when streaming remote `http://` or `https://` video URLs.
- **iOS**: `https://` streams work out of the box with App Transport Security (ATS). Avoid plaintext `http://` URLs in production unless explicitly permitted in `Info.plist`.
