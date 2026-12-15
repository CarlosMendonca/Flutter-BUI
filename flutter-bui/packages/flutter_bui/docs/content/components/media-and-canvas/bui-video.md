---
title: BuiVideo
weight: 2
description: "BuiVideo renders any BuiVideoController with a Blender timeline transport bar, defaulting to the pure-Flutter BuiProceduralVideoController."
---

`BuiVideo` renders any `BuiVideoController`—defaulting to the 100% pure-Flutter `BuiProceduralVideoController` (VSync-driven Cycles turntable preview that works everywhere including Web and tests) or pairing with `flutter_bui_media` for native hardware-decoded video files.

## Blender Interaction Parity

- Built-in Timeline transport bar (`showControls: true`) with Play/Pause, scrubbable timecode (`mm:ss.ff`), `LOOP_BACK` toggle, and volume slider.
- Pressing `Space` while hovered or focused toggles playback.

## Variations

### Procedural Cycles Turntable & Transport

Play, scrub the timeline bar, toggle looping, and adjust audio volume using `BuiProceduralVideoController`.

{{< flutter-preview route="/media-and-canvas/bui-video/procedural-transport" height="320px" title="BuiVideo — Procedural Cycles Turntable & Transport" mode="auto" >}}
```dart
final controller = BuiProceduralVideoController(
  title: 'Cycles Turntable Preview',
  duration: const Duration(seconds: 12),
  looping: true,
);

BuiVideo(
  controller: controller,
  showControls: true,
);
```
{{< /flutter-preview >}}

### Frameless Viewport Monitor

Hide the transport bar (`showControls: false`) and drive playback externally via controller methods.

{{< flutter-preview route="/media-and-canvas/bui-video/frameless-preview" height="300px" title="BuiVideo — Frameless Viewport Monitor" mode="click" >}}
```dart
BuiVideo(
  controller: controller,
  showControls: false,
  fit: BoxFit.cover,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `controller` | `BuiVideoController?` | `null` (internal procedural) | Playback backend (`BuiProceduralVideoController` or `flutter_bui_media` adapter). |
| `fit` | `BoxFit` | `BoxFit.contain` | Aspect-ratio fit mode inside the video viewport. |
| `showControls` | `bool` | `true` | Shows the Blender Timeline transport bar below the viewport. |
| `autoPlay` | `bool` | `false` | Starts playback automatically on mount when `true`. |
| `fps` | `double` | `60.0` | Frame rate used for timecode formatting and procedural controller pacing. |
| `width` | `double?` | `null` | Optional explicit width. |
| `height` | `double?` | `null` | Optional explicit height. |
| `semanticLabel` | `String?` | `null` | Accessibility description. |
