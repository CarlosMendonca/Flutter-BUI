---
title: BuiVideoPlayerController
description: Hardware-accelerated VideoPlayerPlatform controller for BuiVideo with automatic procedural fallback, transport controls, and portable source routing.
weight: 1
---

`BuiVideoPlayerController` extends `BuiVideoController` to provide hardware-accelerated video playback through `VideoPlayerPlatform.instance` (official `video_player` on macOS, iOS, Android, and Web, plus optional `video_player_win` on Windows and `video_player_linux` on Linux) with automatic fallback to `BuiProceduralVideoController`.

## Procedural Fallback Preview

When constructed without a `source` — or whenever the host runtime has no registered `VideoPlayerPlatform` implementation (such as Windows without `video_player_win`, Linux desktop without `video_player_linux`, or headless widget tests) — `BuiVideoPlayerController` activates `BuiProceduralVideoController` automatically. You can customize the fallback preview's duration, resolution, title, and frame rate via `fallbackDuration`, `fallbackVideoSize`, `fallbackTitle`, and `fallbackFps`, and inspect `isUsingFallback` at runtime.

{{< flutter-preview route="/video/fallback" height="390px" title="Procedural Fallback Preview" mode="auto" >}}
```dart
final controller = BuiVideoPlayerController(
  looping: true,
  initialVolume: 0.8,
  fallbackDuration: const Duration(seconds: 12),
  fallbackVideoSize: const Size(1920, 1080),
  fallbackTitle: 'SH042_Cycles_Turntable_v03.mp4',
  fallbackFps: 60.0,
);

// Render inside BuiVideo with Blender Video Sequencer transport controls.
BuiVideo(
  controller: controller,
  fit: BoxFit.contain,
  fps: 60.0,
);
```
{{< /flutter-preview >}}

## Transport, Speed & Volume Controls

`BuiVideoPlayerController` implements the full `BuiVideoController` transport contract (`play`, `pause`, `togglePlayPause`, `seekTo`, `setLooping`, `setVolume`) plus convenience helpers `seek`, `setPlaybackSpeed`, and `setMuted`. Calling `setMuted(true)` stores the previous non-zero volume and restores it when `setMuted(false)` is called; `setPlaybackSpeed(speed)` validates finite positive rates, clamps to `[minPlaybackSpeed, maxPlaybackSpeed]` (`0.1`–`16.0`), forwards to `VideoPlayerPlatform.setPlaybackSpeed`, and degrades gracefully in procedural fallback mode or if a backend throws `UnimplementedError`.

{{< flutter-preview route="/video/transport" height="410px" title="Transport & Volume Controls" mode="auto" >}}
```dart
final controller = BuiVideoPlayerController(
  looping: true,
  initialVolume: 0.75,
);

// Programmatic transport, playback rate & audio control:
await controller.play();
await controller.seek(const Duration(seconds: 4));
await controller.setPlaybackSpeed(1.5);
await controller.setLooping(true);
await controller.setVolume(0.6);
await controller.setMuted(true);  // remembers 0.6
await controller.setMuted(false); // restores 0.6
```
{{< /flutter-preview >}}

## Network, Asset & File Source Routing

`open(String source, {bool play = true})` and `openAsset(String assetPath, {String? package, bool play = true})` classify sources without unconditionally importing `dart:io`:

- **Network & streaming URIs** (`http://`, `https://`, `rtsp://`, `rtmp://`, `blob:`, `data:`) → `DataSourceType.network` (all platforms including Web/Wasm; `rtsp://` and `rtmp://` are supported by native streaming backends such as `video_player_linux`).
- **Bundled Flutter assets** (`asset:path/to/clip.mp4` or `openAsset(...)`) → `DataSourceType.asset` (all platforms including Web/Wasm).
- **Local OS files** (`file://...` or native filesystem paths) → `DataSourceType.file` on IO targets; gracefully falls back to `BuiProceduralVideoController` on Web/Wasm.
- **Input validation & error codes** — rejects empty strings, null bytes (`\x00`), and ASCII control characters (`\x00`–`\x1F`, `\x7F`), setting `lastError = 'Invalid media resource'` and `lastErrorCode = 'invalid_source'` without crashing. Structured platform error codes (such as `missing_codec`, `unsupported_source`, and `gstreamer_error`) are preserved cleanly via `lastErrorCode` without leaking raw filesystem paths.

{{< flutter-preview route="/video/sources" height="430px" title="Network, Asset & File Source Routing" mode="click" >}}
```dart
// Open a remote HTTPS stream (all platforms, subject to CORS on Web):
await controller.open('https://example.com/dailies/turntable.mp4', play: true);

// Open a bundled Flutter asset:
await controller.openAsset('assets/clips/turntable.mp4', play: false);

// Or via the asset: URI scheme:
await controller.open('asset:assets/clips/turntable.mp4', play: false);

// Open a local file path (native desktop/mobile; graceful fallback on Web):
await controller.open('/renders/sh042/turntable_v03.mp4', play: true);
```
{{< /flutter-preview >}}

## API Reference

### Constructor Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `source` | `String?` | `null` | Optional initial network URI, `asset:` URI, or local file path. Immediately calls `open()` when non-empty; otherwise activates the procedural fallback. |
| `autoPlay` | `bool` | `false` | Whether to begin playback immediately after initialization or fallback activation. |
| `looping` | `bool` | `false` | Initial looping mode applied to both native playback and procedural fallback. |
| `initialVolume` | `double` | `0.8` | Initial audio volume clamped to `0.0..1.0`. Non-finite values default to `0.8`; values `<= 0.0001` start muted. |
| `fallbackDuration` | `Duration` | `Duration(seconds: 12)` | Duration of the built-in `BuiProceduralVideoController` preview. |
| `fallbackVideoSize` | `Size` | `Size(1920, 1080)` | Nominal frame dimensions reported while using the procedural fallback. |
| `fallbackTitle` | `String` | `'Cycles Turntable Preview'` | Title overlay rendered by the procedural fallback turntable. |
| `fallbackFps` | `double` | `60.0` | Target frame rate of the procedural fallback preview. |
| `platform` | `VideoPlayerPlatform?` | `null` | `@visibleForTesting` override for injecting a mock `VideoPlayerPlatform` in unit/widget tests. |

### Properties & Getters

| Property | Type | Description |
| :--- | :--- | :--- |
| `isUsingFallback` | `bool` | `true` when playback is currently driven by `BuiProceduralVideoController`. |
| `isNativeBackendRegistered` | `bool` | `true` when a concrete federated `VideoPlayerPlatform` backend (not the default placeholder implementation) is registered. |
| `backendName` | `String` | Human-readable label for the active backend (e.g. `'GStreamer (video_player_linux)'`, `'Media Foundation (video_player_win)'`, `'AVFoundation'`, `'ExoPlayer'`, `'HTML5 Video'`, or `'Procedural Fallback'`). |
| `isInitialized` | `bool` | `true` when a native `VideoPlayerPlatform` player is initialized and active (not using fallback). |
| `playerId` | `int?` | Active platform texture/player ID when native playback is active, or `null` in fallback mode. |
| `currentSource` | `String?` | Most recently requested source URI, `asset:` label, or file path, if any. |
| `lastError` | `String?` | Sanitized last validation or playback error message (never exposing raw filesystem paths), or `null` when healthy. |
| `lastErrorCode` | `String?` | Sanitized last error code (such as `'missing_codec'`, `'unsupported_source'`, `'gstreamer_error'`, `'unimplemented'`, `'missing_plugin'`, or `'invalid_source'`), or `null` when healthy. |
| `playbackSpeed` | `double` | Current playback speed multiplier (defaults to `1.0`). |
| `rotationCorrection` | `int` | Clockwise rotation correction in degrees reported by the platform backend (`0` in fallback mode). |
| `isMuted` | `bool` | `true` when muted via `setMuted(true)` or when `volume <= 0.0001`. |
| `position` | `Duration` | Current playback position (polled every `200ms` during native playback). |
| `duration` | `Duration` | Total media duration reported by the active backend or fallback. |
| `isPlaying` | `bool` | Whether the player is currently advancing frames. |
| `isLooping` | `bool` | Whether playback restarts automatically at the end of the stream. |
| `volume` | `double` | Current normalized audio volume in `0.0..1.0`. |
| `videoSize` | `Size` | Intrinsic frame width and height reported by the active stream or fallback. |

### Methods

| Method | Signature | Description |
| :--- | :--- | :--- |
| `open` | `Future<void> open(String source, {bool play = true})` | Validates and opens a network URI (`http://`, `https://`, `rtsp://`, `rtmp://`, `blob:`, `data:`), `asset:` URI, or local OS file path; falls back to `BuiProceduralVideoController` on failure. |
| `openAsset` | `Future<void> openAsset(String assetPath, {String? package, bool play = true})` | Validates and opens a bundled Flutter asset video, optionally scoped to `package`. |
| `play` | `Future<void> play()` | Starts or resumes playback (activating procedural fallback if no player is initialized). |
| `pause` | `Future<void> pause()` | Pauses playback and stops position polling. |
| `togglePlayPause` | `Future<void> togglePlayPause()` | Inherited from `BuiVideoController`; calls `pause()` when playing or `play()` when paused. |
| `seekTo` | `Future<void> seekTo(Duration position)` | Seeks to `position` (clamped at `Duration.zero`). |
| `seek` | `Future<void> seek(Duration position)` | Convenience alias for `seekTo(position)`. |
| `setPlaybackSpeed` | `Future<void> setPlaybackSpeed(double speed)` | Validates finite positive rates, clamps to `[minPlaybackSpeed, maxPlaybackSpeed]` (`0.1`–`16.0`), forwards to `VideoPlayerPlatform.setPlaybackSpeed`, and stores state gracefully in fallback mode or when unimplemented. |
| `setLooping` | `Future<void> setLooping(bool loop)` | Enables or disables looping across native and fallback controllers. |
| `setVolume` | `Future<void> setVolume(double vol)` | Sets volume clamped to `0.0..1.0` and updates mute state automatically. |
| `setMuted` | `Future<void> setMuted(bool muted)` | Mutes audio (`0.0`) or restores the previous non-zero volume (`0.8` fallback if none). |
| `buildViewport` | `Widget buildViewport(BuildContext context, BoxFit fit)` | Builds the live native texture (with `rotationCorrection`) or procedural turntable surface. |
| `buildSurface` | `Widget buildSurface(BuildContext context, {BoxFit fit = BoxFit.contain})` | Convenience alias for `buildViewport(context, fit)`. |
| `dispose` | `void dispose()` | Cancels timers/subscriptions and safely disposes native and fallback resources. |
