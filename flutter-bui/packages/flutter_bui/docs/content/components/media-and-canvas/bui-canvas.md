---
title: BuiCanvas
weight: 3
description: "BuiCanvas pairs with BuiCanvasController to render retained-mode 2D vector primitives with tag-based mutations, hit testing, and SVG export."
---

`BuiCanvas` pairs with `BuiCanvasController` to manage retained-mode 2D vector primitives (`line`, `rect`, `roundRect`, `oval`, `arc`, `polygon`, `polyline`, `text`) with `zIndex` ordering, dash patterns, and built-in item-level down/drag/hover hit-testing.

## Blender Interaction Parity

- Ideal for custom gizmos, 2D blueprints, UV overlays, and interactive diagramming inside Blender panels.
- Mutations on `BuiCanvasController` notify and repaint efficiently without rebuilding surrounding widget trees.

## Variations

### Draggable Retained-Mode Shapes

Drag the rounded rectangle or oval directly inside `BuiCanvas` using `onItemDrag`.

{{< flutter-preview route="/media-and-canvas/bui-canvas/interactive-shapes" height="280px" title="BuiCanvas — Draggable Retained-Mode Shapes" mode="auto" >}}
```dart
BuiCanvas(
  controller: controller,
  showGrid: true,
  onItemDrag: (BuiCanvasItem item, Offset pos, Offset delta) {
    if (item.bounds != null) {
      controller.addItem(item.copyWith(bounds: item.bounds!.shift(delta)));
    }
  },
);
```
{{< /flutter-preview >}}

### Grid & Dashed Vector Overlay

Render dashed polylines and translucent polygons over Blender's optional blueprint grid.

{{< flutter-preview route="/media-and-canvas/bui-canvas/blueprint-grid" height="260px" title="BuiCanvas — Grid & Dashed Vector Overlay" mode="click" >}}
```dart
controller.addItem(
  BuiCanvasItem(
    id: 1,
    shape: BuiCanvasShapeType.polyline,
    points: const <Offset>[Offset(30, 140), Offset(110, 60), Offset(210, 120)],
    strokeColor: const Color(0xFF5E8FD6),
    strokeWidth: 2.2,
    dashPattern: const <double>[6, 4],
  ),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `controller` | `BuiCanvasController` | **required** | Retained-mode item store driving canvas painting and hit-testing. |
| `width` | `double?` | `null` | Optional explicit canvas width. |
| `height` | `double?` | `null` | Optional explicit canvas height. |
| `backgroundColor` | `Color?` | `null` (`theme.box.inner`) | Optional canvas fill color. |
| `showGrid` | `bool` | `false` | Draws a subtle technical background grid when `true`. |
| `borderRadius` | `double` | `4.0` | Outer border rounding radius. |
| `semanticLabel` | `String?` | `null` | Screen-reader label. |
| `onItemDown` | `void Function(BuiCanvasItem, Offset)?` | `null` | Fired on pointer press over a canvas item. |
| `onItemDrag` | `void Function(BuiCanvasItem, Offset, Offset delta)?` | `null` | Fired continuously while dragging a hit-tested item. |
| `onItemHover` | `void Function(BuiCanvasItem?, Offset)?` | `null` | Fired as the hovered item changes. |
| `onCanvasDown` | `ValueChanged<Offset>?` | `null` | Fired on pointer press over empty canvas background. |
| `onCanvasDrag` | `void Function(Offset, Offset delta)?` | `null` | Fired while dragging over empty canvas background. |
