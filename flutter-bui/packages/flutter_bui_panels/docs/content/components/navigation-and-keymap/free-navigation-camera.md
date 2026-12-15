---
title: Free Navigation Camera
weight: 1
description: "Critically damped spring camera supporting docked framing, overview, 2D directional navigation, free pan/zoom/marquee, and saved framings."
---

`BuiPanelNavigationEngine` turns any fractal split tree into a zoomable, frameable spatial workspace powered by `BuiRectSpring` (`stiffness: 210.0`, `damping: 29.0`). Switch between `BuiNavigationMode.off`, `BuiNavigationMode.docked` (maximize, overview, step-out, back/forward history, directional focus), and `BuiNavigationMode.free` (adds smooth pan, anchored zoom with rubber-band limits, momentum swipe, and marquee-rect framing).

## Free-Camera Pan, Zoom, Framing & Overview

Use the toolbar controls—or drag directly on the canvas / zoom—to pan, zoom, frame individual panels or the stage, step out one hierarchy level, toggle Overview, and traverse Back/Forward history (`up to 100 visits`) while watching the live normalized `cameraRect`.

{{< flutter-preview route="/navigation/free-camera" height="400px" title="Free Navigation Spring Camera" mode="auto" >}}
```dart
final controller = BuiPanelWorkspaceController(
  types: types,
  options: BuiWorkspaceOptions(
    navigationMode: BuiNavigationMode.free,
    initialDocument: doc,
  ),
);

// Frame a single panel, frame the stage, or zoom back out to overview
controller.framePanel('docs');
controller.frameStage();
controller.stepOut();
controller.toggleOverview();
controller.navigateBack();
```
{{< /flutter-preview >}}

## Saved Framings & 2D Geometric Directional Navigation

Bookmark the current camera framing under a name with `controller.saveFraming('Review')` (`BuiFraming`), jump back via `controller.goFraming(id)`, and move focus geometrically across adjacent splits using `navigateLeft()`, `navigateRight()`, `navigateUp()`, and `navigateDown()`.

{{< flutter-preview route="/navigation/framings-and-directional" height="380px" title="Saved Framings & 2D Directional Focus" mode="click" >}}
```dart
// Bookmark the current camera frame (serialized inside BuiNavigationState)
final bookmark = controller.saveFraming('Editor + Console');

// Recall a saved framing
if (bookmark != null) {
  controller.goFraming(bookmark.id);
}

// 2D geometric neighbor traversal
controller.navigateRight();
controller.navigateDown();
```
{{< /flutter-preview >}}

## API Reference

### `BuiNavigationMode`

| Value | Capabilities |
| :--- | :--- |
| `BuiNavigationMode.off` | Disables framing and camera transforms; the full layout always fills the viewport. |
| `BuiNavigationMode.docked` | Enables maximize/frame (`toggleMaximize`, `frame`), `overview`, `stepOut`, `stepIn`, back/forward history, saved `BuiFraming`s, and 2D directional focus. |
| `BuiNavigationMode.free` | Enables everything in `docked` plus free `panCamera`, `zoomCamera`, `swipeCamera`, and `BuiNavDragMode.rect` marquee framing. |

### `BuiPanelNavigationEngine` & `BuiRectSpring` Parameters

| Type / Member | Parameters / Signature | Default | Description |
| :--- | :--- | :--- | :--- |
| `BuiPanelNavigationEngine` | `{BuiNavigationMode mode, bool reducedMotion}` | `docked`, `false` | Pure-Dart spatial navigation & camera state machine owned by `controller.navigation`. |
| `BuiRectSpring` | `(BuiPanelRect initial, {double stiffness, double damping})` | `stiffness: 210.0`, `damping: 29.0` | Critically damped 4-channel rectangle spring (`kBuiSpringMaxStep = 0.032`, `kBuiSpringEpsilon = 0.0001`). |
| `BuiFrameTarget` | `.all()`, `.stage()`, `.ids(List<String>)` | — | Sealed target passed to `controller.frame(target)`. |
| `panCamera` | `bool panCamera(double dx, double dy)` | — | Pans the free camera by logical pixels `(dx, dy)`. |
| `zoomCamera` | `bool zoomCamera(double factor, double x, double y, {double panX, double panY, bool banded})` | `panX: 0, panY: 0, banded: false` | Zooms anchored at pixel `(x, y)` with optional rubber-band clamping. |
| `saveFraming` / `goFraming` / `removeFraming` | `BuiFraming? saveFraming(String name)` | — | Creates, activates, and deletes named `BuiFraming` bookmarks persisted in `BuiNavigationState`. |
| `navigateDirection` | `String? navigateDirection(double dx, double dy)` | — | Geometric 2D neighbor lookup (`navigateLeft`, `navigateRight`, `navigateUp`, `navigateDown`). |
