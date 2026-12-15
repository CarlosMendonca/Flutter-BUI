---
title: BuiScrollView
weight: 11
description: "BuiScrollView ports UI_view2d_scrollers_draw (bk_cls_scroll)."
---

`BuiScrollView` ports `UI_view2d_scrollers_draw` (`bk_cls_scroll`). It suppresses platform scrollbars and draws Blender's `theme.scroll` pill thumb (`5px` idle), smoothly expanding to `9px` when the pointer approaches within `14px` of the track or drags the thumb.

## Blender Interaction Parity

- Supports direct thumb dragging and track-click page jumping in both vertical and horizontal orientations.
- When `height` is omitted under unbounded constraints, sizes automatically to `rows * metrics.unitDouble`.

## Variations

### Vertical View2D Proximity Scrollbar

Move your pointer near the right edge to watch the View2D scrollbar pill expand from `5px` to `9px`.

{{< flutter-preview route="/layout/bui-scroll-view/vertical-view2d" height="250px" title="BuiScrollView — Vertical View2D Proximity Scrollbar" mode="auto" >}}
```dart
BuiScrollView(
  height: 170,
  padding: const EdgeInsets.all(8),
  child: BuiColumn(
    children: <Widget>[
      for (var i = 1; i <= 18; i++)
        BuiLabel(text: 'Scene Layer #$i', icon: BuiIcons.outlinerCollection),
    ],
  ),
);
```
{{< /flutter-preview >}}

### Horizontal Scroll Strip

Set `horizontal: true` for horizontally scrollable preset or toolbar strips.

{{< flutter-preview route="/layout/bui-scroll-view/horizontal-strip" height="190px" title="BuiScrollView — Horizontal Scroll Strip" mode="click" >}}
```dart
BuiScrollView(
  horizontal: true,
  height: 54,
  padding: const EdgeInsets.all(8),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (var i = 1; i <= 12; i++) BuiButton(text: 'Preset $i', onPressed: () {}),
    ],
  ),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `child` | `Widget` | **required** | Scrollable content subtree. |
| `height` | `double?` | `null` | Explicit viewport height (or cross-axis height when `horizontal: true`). |
| `rows` | `double` | `8.0` | Fallback row extent (`rows * metrics.unitDouble`) when `height` is omitted under unbounded constraints. |
| `horizontal` | `bool` | `false` | Scrolls horizontally when `true`, vertically when `false`. |
| `controller` | `ScrollController?` | `null` | Optional external `ScrollController`. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional inner content padding. |
| `physics` | `ScrollPhysics?` | `null` (`ClampingScrollPhysics`) | Custom Flutter scroll physics. |
