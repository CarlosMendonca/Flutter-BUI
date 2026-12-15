---
title: BuiFreeNavGestureOverlay
weight: 13
description: "Non-interactive visual feedback overlay rendering marquee framing boxes and active gesture badges in free-camera navigation mode."
---

`BuiFreeNavGestureOverlay` renders the non-interactive visual feedback layer during `BuiNavigationMode.free` camera gestures: a translucent accented marquee selection box (`BuiPanelKeys.marquee`) and an accented `2px` snap-preview border around the panel or split group that the camera will frame on release.

## Interactive Marquee & Snap Preview

Drag anywhere across the simulated panel grid below to draw a marquee rectangle. As the selection box moves, `BuiFreeNavGestureOverlay` draws both `marquee` and the resolved `snapPreview` highlight around the best-fitting target.

{{< flutter-preview route="/free-nav-overlay/marquee-preview" height="360px" title="Interactive Marquee & Snap Preview" mode="auto" >}}
```dart
BuiFreeNavGestureOverlay(
  marquee: controller.navigation.marquee,
  snapPreview: controller.navigation.snapPreview,
  palette: BuiPanelPalette.of(context),
)
```
{{< /flutter-preview >}}

## Live Free-Camera Workspace

In `BuiNavigationMode.free`, `BuiPanelWorkspace` mounts `BuiFreeNavGestureOverlay` automatically when you pan (`Middle drag`, `Space+drag`, or dragging empty backdrop), zoom (`Ctrl+Scroll` / pinch), or draw a marquee (`Ctrl+Shift+drag`).

{{< flutter-preview route="/free-nav-overlay/live-free-canvas" height="380px" title="Live Free Navigation Canvas" mode="click" >}}
```dart
final controller = BuiPanelWorkspaceController(
  types: types,
  options: BuiWorkspaceOptions(
    navigationMode: BuiNavigationMode.free,
    initialDocument: doc,
  ),
);

BuiPanelWorkspace(controller: controller)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `marquee` | `BuiPanelRect?` | *(required)* | Screen-space rectangle of the active marquee selection box, or `null` when hidden. |
| `snapPreview` | `BuiPanelRect?` | *(required)* | Screen-space rectangle of the candidate node that will be framed on release, or `null` when hidden. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved panel palette providing `accent` and `panelRadius`. |

> **Note:** When both `marquee` and `snapPreview` are `null`, `BuiFreeNavGestureOverlay` returns `const SizedBox.shrink()`.
