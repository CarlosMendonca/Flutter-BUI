---
title: Video Playback
weight: 1
sidebar:
  open: true
---

Hardware-accelerated video playback for `BuiVideo`, driving Flutter's official `VideoPlayerPlatform.instance` directly with automatic fallback to `BuiProceduralVideoController`.

## How It Connects to `flutter_bui`

`flutter_bui` defines the abstract `BuiVideoController` interface and the `BuiVideo` Blender Video Sequencer widget. `flutter_bui_media` provides `BuiVideoPlayerController`, a drop-in subclass of `BuiVideoController` that:

1. Initializes and manages federated `video_player` backends (`video_player_avfoundation`, `video_player_android`, and `video_player_web` out of the box, plus optional `video_player_win` on Windows and `video_player_linux` on Linux).
2. Polls playback position while playing, tracks `VideoEvent` lifecycle updates, and applies `rotationCorrection` automatically.
3. Falls back seamlessly to `BuiProceduralVideoController` when constructed without a source, on platforms without a registered `VideoPlayerPlatform` (such as Windows or Linux desktop without an optional backend, or headless tests), or if a source fails to initialize.

{{< cards >}}
  {{< card link="bui-video-player-controller/" title="BuiVideoPlayerController" subtitle="Procedural fallback, transport & volume controls, source routing, and complete API reference." icon="film" >}}
{{< /cards >}}
