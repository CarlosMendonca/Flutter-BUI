---
title: BuiPanelDropPreviewOverlay
weight: 9
description: "Non-interactive drag-and-drop preview layer displaying dock splits, tab insertion slots, stage targets, and floating window outlines."
---

`BuiPanelDropPreviewOverlay` renders the non-interactive visual feedback layer during tab and panel drag-and-drop: a translucent accent drop-slot rectangle (`BuiPanelKeys.dropSlot`) with a centered pill label (`Split Left`, `Split Right`, `Split Top`, `Split Bottom`, `Add as Tab`, `Dock in Stage`, or `Float Panel`) plus the lifted ghost card (`BuiPanelKeys.liftedPreview`) tracking the pointer.

## Previewing All Four `BuiPanelDropTarget` Variants

Switch between `BuiDropTargetDock`, `BuiDropTargetTab`, `BuiDropTargetStage`, and `BuiDropTargetFloat` to inspect how `BuiPanelDropPreviewOverlay` renders each drop zone and lifted ghost card.

{{< flutter-preview route="/drop-preview/targets" height="360px" title="Drop Preview Overlay Variants" mode="auto" >}}
```dart
BuiPanelDropPreviewOverlay(
  session: dragSession,
  controller: controller,
  palette: BuiPanelPalette.of(context),
  viewport: constraints.biggest,
)
```
{{< /flutter-preview >}}

## Live Drag-to-Split, Tab Join, and Tear-Off

Drag any tab inside the live workspace below: drag horizontally along the tab bar to reorder, drag past `kBuiTabDetachSlop` (`32px`) to tear off into a floating window, or hover over another panel's edge or tab strip to trigger `BuiPanelDropPreviewOverlay`.

{{< flutter-preview route="/drop-preview/live-drag" height="380px" title="Live Workspace Drag & Drop Preview" mode="click" >}}
```dart
// BuiPanelWorkspace automatically mounts BuiPanelDropPreviewOverlay
// whenever an active BuiPanelDragSession is in progress.
BuiPanelWorkspace(controller: controller)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `session` | `BuiPanelDragSession` | *(required)* | Active drag session holding `sourcePanel`, `movingViewId`, `currentLocal`, and resolved `target` (`BuiPanelDropTarget?`). |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Controller queried for the lifted view's title and icon. |
| `palette` | `BuiPanelPalette` | *(required)* | Panel palette providing `slotFill`, `slotBorder`, `toastBackground`, `toastText`, `panel`, `accent`, and `shadow`. |
| `viewport` | `Size` | *(required)* | Enclosing workspace viewport size used to clamp the floating ghost card within `4px` margins. |

### Sealed `BuiPanelDropTarget` Subtypes

| Subtype | Fields | Overlay Pill Label |
| :--- | :--- | :--- |
| `BuiDropTargetDock` | `spec` (`BuiDockTargetSpec`), `previewRect`, `label` | `Split Left` / `Split Right` / `Split Top` / `Split Bottom` |
| `BuiDropTargetTab` | `panelId`, `previewRect`, `insertIndex` | `Add as Tab` |
| `BuiDropTargetStage` | `stageId`, `previewRect` | `Dock in Stage` |
| `BuiDropTargetFloat` | `previewRect` | `Float Panel` |
