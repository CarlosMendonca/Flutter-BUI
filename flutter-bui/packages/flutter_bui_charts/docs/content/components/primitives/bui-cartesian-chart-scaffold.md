---
title: "BuiCartesianChartScaffold"
weight: 1
description: "Reusable Cartesian chart scaffold wiring axes, gridlines, clipped data plot, crosshairs, tooltips, zoom/pan, legend, and Semantics."
---

`BuiCartesianChartScaffold` handles axis layout, tick measurement, clipped custom painting, `Ctrl+Wheel` and marquee drag-zoom, `Shift+Drag` pan, double-click zoom reset, interactive legends, keyboard point stepping, and screen-reader `Semantics` so custom Cartesian charts only need to supply `paintPlot` and `resolveHover`.

{{< flutter-preview route="/primitive/bui-cartesian-chart-scaffold?variant=0" height="380px" title="BuiCartesianChartScaffold Interactive Plot" >}}
```dart
BuiCartesianChartScaffold(
  xExtent: const (0.0, 47.0),
  yExtent: const (0.0, 100.0),
  xAxis: const BuiAxisConfig(label: 'Frame'),
  yAxis: const BuiAxisConfig(label: 'Utilization %'),
  seriesCount: 2,
  legendConfig: const BuiLegendConfig.list(),
  tooltipConfig: const BuiTooltipConfig.multi(),
  selectionMode: BuiSelectionMode.xy,
  semanticLabel: 'Cartesian scaffold demonstration',
  paintPlot: (canvas, layout, controller) {
    // Map domain values with layout.mapDomain(x, y) and paint directly onto canvas.
  },
  resolveHover: (local, layout, controller) {
    final (domainX, domainY) = layout.unmapLocal(local);
    return BuiTooltipPayload(
      localAnchor: local,
      viewportSize: layout.canvasBounds.size,
      crosshairX: local.dx,
      crosshairY: local.dy,
      title: 'Frame ${domainX.round()}',
      rows: [BuiTooltipRow(label: 'Value', value: domainY.toStringAsFixed(1))],
    );
  },
)
```
{{< /flutter-preview >}}

## API Reference (`BuiCartesianChartScaffold`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `paintPlot` | `void Function(Canvas, BuiCartesianPlotLayout, BuiChartInteractionController)` | *required* | Paints clipped series geometry inside `layout.plotRect`. |
| `paintForeground` | `void Function(Canvas, BuiCartesianPlotLayout, BuiChartInteractionController)?` | `null` | Optional unclipped foreground pass painted above data and axes. |
| `resolveHover` | `BuiTooltipPayload? Function(Offset, BuiCartesianPlotLayout, BuiChartInteractionController)?` | `null` | Maps local pointer coordinates to crosshair positions and tooltip rows. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridlines. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridlines. |
| `xExtent` | `(double, double)?` | `null` | Explicit `(min, max)` domain bounds for the X axis. |
| `yExtent` | `(double, double)?` | `null` | Explicit `(min, max)` domain bounds for the Y axis. |
| `exactX` | `bool` | `false` | Skips outward nice-number rounding on the X axis when `true`. |
| `exactY` | `bool` | `false` | Skips outward nice-number rounding on the Y axis when `true`. |
| `legendConfig` | `BuiLegendConfig` | `const BuiLegendConfig.hidden()` | Controls legend mode (`list`, `table`, `hidden`), placement, and calcs. |
| `legendEntriesBuilder` | `List<BuiLegendSeriesEntry> Function(BuiChartTheme, Set<int>)?` | `null` | Builds legend rows reflecting active hidden series state. |
| `seriesCount` | `int` | `0` | Total series count used for legend isolate/toggle bookkeeping. |
| `tooltipConfig` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Configures single vs multi-row popover behavior, sorting, and sizing. |
| `selectionMode` | `BuiSelectionMode` | `BuiSelectionMode.x` | Marquee drag selection axis (`x`, `y`, or `xy`). |
| `zoomMode` | `BuiZoomMode` | `BuiZoomMode.cooperative` | Wheel zoom policy (`cooperative` requires `Ctrl/Cmd`; `wheel` zooms directly). |
| `lockedAspect` | `bool` | `false` | Preserves equal X/Y aspect ratio during marquee box zoom. |
| `enableZoomAndSelect` | `bool` | `true` | Enables wheel zoom, drag marquee zoom, `Shift+Drag` pan, and double-click reset. |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Invoked when a marquee range selection completes. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external controller for cross-chart hover, zoom, and legend sync. |
| `semanticLabel` | `String` | `'Chart'` | Accessible region label announced via Flutter `Semantics`. |
| `isEmpty` | `bool` | `false` | Renders `BuiChartEmptyState(message: emptyMessage)` when `true`. |
| `emptyMessage` | `String` | `'No data'` | Placeholder message shown when `isEmpty` is `true`. |
