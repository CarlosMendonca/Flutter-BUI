---
title: BuiSplitter
weight: 12
description: "BuiSplitter ports Blender's screen area divider, separating two panes with a crisp 2px border, resize cursor feedback, and drag resizing."
---

`BuiSplitter` ports Blender's screen area divider (`ED_screen_draw_edges`), separating `first` and `second` panes with a crisp `2px` border, resize cursor feedback, `minExtent` clamping, and both pointer drag and keyboard nudging.

## Blender Interaction Parity

- Supports both uncontrolled (`initialRatio`) and controlled (`ratio` + `onRatioChanged`) workflows.
- Nest horizontal and vertical `BuiSplitter` widgets to assemble classic multi-editor studio workspaces.

## Variations

### Horizontal Resizable Split View

Drag the vertical center border left or right to dynamically resize both panes.

{{< flutter-preview route="/layout/bui-splitter/horizontal" height="220px" title="BuiSplitter — Horizontal Resizable Split View" mode="auto" >}}
```dart
BuiSplitter(
  axis: Axis.horizontal,
  ratio: ratio,
  onRatioChanged: (double r) => setState(() => ratio = r),
  first: const OutlinerPane(),
  second: const ViewportPane(),
);
```
{{< /flutter-preview >}}

### Vertical Top/Bottom Split View

Set `axis: Axis.vertical` to stack a viewport above a timeline.

{{< flutter-preview route="/layout/bui-splitter/vertical" height="240px" title="BuiSplitter — Vertical Top/Bottom Split View" mode="click" >}}
```dart
const BuiSplitter(
  axis: Axis.vertical,
  initialRatio: 0.62,
  minExtent: 56,
  first: ViewportPane(),
  second: TimelinePane(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `axis` | `Axis` | `Axis.horizontal` | Split orientation (`Axis.horizontal` left/right or `Axis.vertical` top/bottom). |
| `first` | `Widget` | **required** | Leading pane (left or top). |
| `second` | `Widget` | **required** | Trailing pane (right or bottom). |
| `initialRatio` | `double` | `0.5` | Starting split fraction (`0.0..1.0`) when uncontrolled. |
| `ratio` | `double?` | `null` | Controlled split fraction overriding internal state. |
| `minExtent` | `double` | `64.0` | Minimum logical pixel extent enforced for both panes. |
| `onRatioChanged` | `ValueChanged<double>?` | `null` | Invoked when the divider is dragged or keyboard-nudged. |
| `enabled` | `bool` | `true` | Locks the divider when `false`. |
