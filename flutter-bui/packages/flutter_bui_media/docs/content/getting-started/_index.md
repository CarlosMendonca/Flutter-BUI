---
title: Getting Started
weight: 10
sidebar:
  open: true
---

`flutter_bui_media` extends `flutter_bui` with cross-platform hardware-accelerated video playback and native OS file dialogs while preserving 100% Dart/Flutter portability and automatic headless/fallback behavior.

## Package Architecture

| Layer | Implementation | Purpose |
| :--- | :--- | :--- |
| **Video Controller** | `BuiVideoPlayerController` (`extends BuiVideoController`) | Drives `VideoPlayerPlatform.instance` directly across macOS, iOS, Windows, Android, and Web/Wasm, falling back to `BuiProceduralVideoController` whenever native playback is unavailable. |
| **Source Routing** | Conditional `bui_video_source_stub.dart` / `bui_video_source_io.dart` | Classifies `http://`, `https://`, `blob:`, `data:`, `asset:`, `file://`, and local filesystem paths without unconditionally importing `dart:io`. |
| **Native File Dialogs** | `BuiNativeFileDialog` + `BuiFileTypeGroup` | Wraps `package:file_selector` with input/output sanitization, exception-safe cancellation semantics, and Blender-oriented file-type presets. |
| **Viewport & Transport UI** | `BuiVideo` (from `flutter_bui`) | Renders the live video surface or procedural turntable with Blender Video Sequencer transport controls, scrubber, loop toggle, and mute/volume slider. |

## Next Steps

{{< cards >}}
  {{< card link="installation/" title="Installation & Setup" subtitle="Add flutter_bui_media, configure macOS sandbox entitlements, and run your first player." icon="download" >}}
  {{< card link="platform-support/" title="Platform Support" subtitle="Backend breakdown across macOS, iOS, Windows, Android, Web/Wasm, and Linux." icon="desktop-computer" >}}
{{< /cards >}}
