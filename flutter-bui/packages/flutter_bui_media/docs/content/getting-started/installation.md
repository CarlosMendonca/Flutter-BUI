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

`flutter_bui_media` depends on official federated Flutter plugins (`video_player`, `video_player_platform_interface`, `file_selector`) plus `video_player_win` for Windows Media Foundation playback. No external FFmpeg, libmpv, or CocoaPods setup is required.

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

## 3. Apple SwiftPM & macOS Sandbox Entitlements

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

## 4. Android & iOS Network Permissions

- **Android**: Add `<uses-permission android:name="android.permission.INTERNET"/>` in `android/app/src/main/AndroidManifest.xml` when streaming remote `http://` or `https://` video URLs.
- **iOS**: `https://` streams work out of the box with App Transport Security (ATS). Avoid plaintext `http://` URLs in production unless explicitly permitted in `Info.plist`.
