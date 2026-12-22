# flutter_bui_media_example

Minimal runnable showcase for [`flutter_bui_media`](../README.md) demonstrating:

- **`BuiVideoPlayerController`** driving **`BuiVideo`** (powered by `video_player` + `video_player_win`, plus optional `video_player_linux` GStreamer playback on Linux desktop, with automatic fallback to `BuiProceduralVideoController` when native video playback is unavailable).
- **`BuiNativeFileDialog`** with Blender-oriented **`BuiFileTypeGroup`** presets (`videos`, `blenderFiles`, `images`), plus network stream loading (`http://`, `https://`, `rtsp://`, `rtmp://`) and playback speed controls (`0.5x`–`2.0x`).

## Running

```bash
flutter run -d linux
```
