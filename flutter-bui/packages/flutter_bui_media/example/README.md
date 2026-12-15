# flutter_bui_media_example

Minimal runnable showcase for [`flutter_bui_media`](../README.md) demonstrating:

- **`BuiVideoPlayerController`** driving **`BuiVideo`** (powered by `video_player` + `video_player_win` with automatic fallback to `BuiProceduralVideoController` when native video playback is unavailable).
- **`BuiNativeFileDialog`** with Blender-oriented **`BuiFileTypeGroup`** presets (`videos`, `blenderFiles`, `images`).

## Running

```bash
flutter run -d linux
```
