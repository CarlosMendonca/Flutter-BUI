---
title: "BuiChartCrosshairAndTooltipOverlay"
weight: 2
description: "Non-interactive overlay rendering vertical/horizontal crosshairs, marquee zoom boxes, and quadrant-aware Blender popover tooltips."
---

`BuiChartCrosshairAndTooltipOverlay` listens to a `BuiChartInteractionController` and renders crisp 1px crosshairs, translucent marquee zoom rectangles, and quadrant-aware Blender popover tooltips that automatically flip left/right and above/below the pointer so they never clip outside the viewport.

{{< flutter-preview route="/primitive/bui-chart-crosshair-and-tooltip-overlay?variant=0" height="360px" title="Crosshair & Quadrant-Aware Tooltip Overlay" >}}
```dart
Stack(
  fit: StackFit.expand,
  children: <Widget>[
    myChartCanvas,
    BuiChartCrosshairAndTooltipOverlay(
      controller: interactionController,
      plotRect: plotRect,
      tooltipConfig: const BuiTooltipConfig.multi(
        sort: BuiSortOrder.descending,
      ),
    ),
  ],
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartCrosshairAndTooltipOverlay`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `controller` | `BuiChartInteractionController` | *required* | Controller supplying `tooltipPayload` and `activeSelectionRect(plotRect)`. |
| `plotRect` | `Rect` | *required* | Plot area bounds clipping crosshair lines and marquee selection rectangles. |
| `tooltipConfig` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Controls visibility (`single`, `multi`, `hidden`), zero filtering (`hideZeros`), row sorting (`sort`), and popover `maxWidth` / `maxHeight`. |
