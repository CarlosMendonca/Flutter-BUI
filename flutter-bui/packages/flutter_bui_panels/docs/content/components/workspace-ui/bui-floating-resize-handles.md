---
title: BuiFloatingResizeHandles
weight: 7
description: "Eight-way edge and corner hit targets for resizing floating panels with minimum size constraints and cursor feedback."
---

`BuiFloatingResizeHandles` surrounds a floating panel with 8 invisible hit targets—4 edges (`n`, `s`, `e`, `w`, `8px` thick) and 4 corners (`ne`, `nw`, `se`, `sw`, `14 x 14px`)—complete with native OS resize cursors (`SystemMouseCursors.resizeUpDown`, `resizeLeftRight`, `resizeUpRightDownLeft`, `resizeUpLeftDownRight`), accessibility semantics, and deterministic `BuiPanelKeys.resizeHandle(panelId, dir.code)` keys.

## Interactive Floating Panel 8-Way Resize

Drag any edge or corner of the floating inspector panel below to resize it smoothly while clamping to minimum dimensions (`kBuiMinFloatWidth = 160px`, `kBuiMinFloatBodyHeight = 60px`) and keeping normalized `[0, 1]` coordinates reachable.

{{< flutter-preview route="/floating-resize/interactive" height="380px" title="Live 8-Way Floating Panel Resize" mode="auto" >}}
```dart
Stack(
  clipBehavior: Clip.none,
  children: <Widget>[
    Positioned.fill(child: floatingPanelFrame),
    Positioned.fill(
      child: BuiFloatingResizeHandles(
        panelId: floating.panel.id,
        onResizeStart: (panelId, direction, event) {
          // Begin BuiFloatResizeSession using direction.north/south/east/west
        },
      ),
    ),
  ],
)
```
{{< /flutter-preview >}}

## Standalone Resize Handles Inspector

Mount `BuiFloatingResizeHandles` directly around a custom floating card to inspect which `BuiResizeDirection` (`code`, `north`, `south`, `east`, `west`, `semanticLabel`) is active as you resize.

{{< flutter-preview route="/floating-resize/standalone-overlay" height="340px" title="Standalone BuiFloatingResizeHandles" mode="click" >}}
```dart
BuiFloatingResizeHandles(
  panelId: 'custom-float',
  onResizeStart: (panelId, direction, event) {
    setState(() => activeDirection = direction);
  },
)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `panelId` | `String` | *(required)* | Identifier forwarded to `onResizeStart` and used to key each handle (`BuiPanelKeys.resizeHandle(panelId, dir.code)`). |
| `onResizeStart` | `BuiFloatResizeStartCallback` | *(required)* | Callback `(String panelId, BuiResizeDirection direction, PointerDownEvent event)` invoked on primary mouse down on any edge or corner handle. |

### `BuiResizeDirection` Enum Values

| Value | Code | Flags | Cursor |
| :--- | :--- | :--- | :--- |
| `BuiResizeDirection.n` | `'n'` | `north: true` | `SystemMouseCursors.resizeUpDown` |
| `BuiResizeDirection.s` | `'s'` | `south: true` | `SystemMouseCursors.resizeUpDown` |
| `BuiResizeDirection.e` | `'e'` | `east: true` | `SystemMouseCursors.resizeLeftRight` |
| `BuiResizeDirection.w` | `'w'` | `west: true` | `SystemMouseCursors.resizeLeftRight` |
| `BuiResizeDirection.ne` | `'ne'` | `north: true, east: true` | `SystemMouseCursors.resizeUpRightDownLeft` |
| `BuiResizeDirection.nw` | `'nw'` | `north: true, west: true` | `SystemMouseCursors.resizeUpLeftDownRight` |
| `BuiResizeDirection.se` | `'se'` | `south: true, east: true` | `SystemMouseCursors.resizeUpLeftDownRight` |
| `BuiResizeDirection.sw` | `'sw'` | `south: true, west: true` | `SystemMouseCursors.resizeUpRightDownLeft` |
