---
title: flutter_bui_media
linkTitle: Overview
cascade:
  type: docs
---

Optional hardware-accelerated video playback and native OS file-dialog companion package for **`flutter_bui`**.

`flutter_bui_media` pairs Flutter's official `video_player` (`VideoPlayerPlatform.instance`, plus optional `video_player_win` and `video_player_linux` desktop backends) with automatic `BuiProceduralVideoController` fallback, alongside Blender-preset `file_selector` wrappers — 100% Apple SwiftPM native with zero CocoaPods dependencies.

<div class="site-actions">
  {{< action-button href="getting-started/installation/" label="Get Started" variant="primary" >}}
  {{< action-button href="components/" label="Explore Components" variant="secondary" >}}
  {{< action-button href="https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui_media" label="View Source" variant="secondary" >}}
</div>

{{< callout type="info" >}}
**Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models ([Contributing](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).
{{< /callout >}}

<p>
  <img src="images/demo-dark.webp" data-dark-src="images/demo-dark.webp" data-light-src="images/demo-light.webp" alt="flutter_bui_media Blender 5.x showcase preview" style="border-radius: 0.625rem; border: 1px solid var(--bui-border);" />
</p>

## Highlights

- **Direct `VideoPlayerPlatform.instance` integration** — drives official `video_player_avfoundation` (macOS/iOS via SwiftPM), `video_player_android` (ExoPlayer), and `video_player_web` (HTML5 `<video>`) out of the box, plus optional `video_player_win` (Windows Media Foundation) and `video_player_linux` (GStreamer) desktop backends, with zero unconditional `dart:io` imports, making it Web and Wasm safe.
- **Automatic procedural fallback** — seamlessly switches to `BuiProceduralVideoController` on Windows without `video_player_win`, Linux desktop without `video_player_linux` (or another custom `VideoPlayerPlatform`), in headless CI widget tests, or when a source fails to decode.
- **Studio-ready native OS file dialogs** — `BuiNativeFileDialog` wraps `package:file_selector` with null-byte/whitespace sanitization and five curated `BuiFileTypeGroup` presets (`blenderFiles`, `threeDAssets`, `images`, `videos`, `pythonScripts`).
- **Blender 5.x Dark & Light theme parity** — pairs directly with `BuiVideo` transport chrome and inherits active `BuiApp` / `BuiScope` metrics and themes.

## Documentation Sections

{{< cards >}}
  {{< card link="getting-started/" title="Getting Started" subtitle="Installation, Apple SwiftPM setup, macOS entitlements, and 6-platform support matrix." icon="book-open" >}}
  {{< card link="components/video-playback/" title="Video Playback" subtitle="BuiVideoPlayerController lifecycle, transport controls, source routing, and procedural fallback." icon="play" >}}
  {{< card link="components/native-dialogs/" title="Native OS Dialogs" subtitle="BuiNativeFileDialog pickers and BuiFileTypeGroup studio presets with live playgrounds." icon="folder-open" >}}
{{< /cards >}}

## Interactive Showcase Preview

Explore the full `flutter_bui_media` playground below, or browse individual component variations under [Components](components/).

{{< flutter-preview route="/video/fallback" height="390px" title="BuiVideoPlayerController — Procedural Fallback Preview" mode="auto" >}}
```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_media/flutter_bui_media.dart';

class QuickMediaPreview extends StatefulWidget {
  const QuickMediaPreview({super.key});

  @override
  State<QuickMediaPreview> createState() => _QuickMediaPreviewState();
}

class _QuickMediaPreviewState extends State<QuickMediaPreview> {
  final BuiVideoPlayerController _controller = BuiVideoPlayerController(
    looping: true,
    initialVolume: 0.8,
    fallbackTitle: 'SH042_Cycles_Turntable_v03.mp4',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BuiVideo(controller: _controller);
  }
}
```
{{< /flutter-preview >}}
