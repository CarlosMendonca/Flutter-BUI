# flutter_bui_media_example

Minimal runnable showcase for [`flutter_bui_media`](../README.md) demonstrating:

- **`BuiVideoPlayerController`** driving **`BuiVideo`** (powered by official `video_player` on macOS, iOS, Android, and Web, plus optional `video_player_win` on Windows and `video_player_linux` on Linux desktop, with automatic fallback to `BuiProceduralVideoController` when native video playback is unavailable).
- **`BuiNativeFileDialog`** with Blender-oriented **`BuiFileTypeGroup`** presets (`videos`, `blenderFiles`, `images`), plus network stream loading (`http://`, `https://`, `rtsp://`, `rtmp://`) and playback speed controls (`0.5x`–`2.0x`).

## Running

`video_player_linux: ^0.1.0` is resolved directly from [pub.dev](https://pub.dev/packages/video_player_linux):

```bash
flutter run -d linux
```
