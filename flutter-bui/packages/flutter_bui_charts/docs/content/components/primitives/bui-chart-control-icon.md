---
title: "BuiChartControlIcon"
weight: 6
description: "All 22 crisp 24×24 vector stroke icons used across chart toolbars, legends, traces, and validation states."
---

`BuiChartControlIcon` paints all **22** resolution-independent vector stroke icons ported from BUI Charts (`BuiChartControlIconName`) directly on Flutter's `Canvas` with crisp round caps and joins — requiring zero icon fonts or bitmap assets.

{{< flutter-preview route="/primitive/bui-chart-control-icon?variant=0" height="380px" title="All 22 BuiChartControlIcon Glyphs" >}}
```dart
BuiChartControlIcon(
  name: BuiChartControlIconName.maximize,
  color: BuiChartTheme.of(context).frame.foreground,
  size: 16.0,
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartControlIcon`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name` | `BuiChartControlIconName` | *required* | One of the 22 built-in vector glyphs (`arrowDown`, `arrowLeft`, `arrowRight`, `arrowUp`, `check`, `chevronDown`, `chevronLeft`, `chevronRight`, `chevronUp`, `chevronsUpDown`, `circleAlert`, `circleCheck`, `close`, `copy`, `ellipsisVertical`, `externalLink`, `maximize`, `minimize`, `minus`, `plus`, `search`, `triangleAlert`). |
| `color` | `Color` | *required* | Stroke and dot color applied to the icon geometry. |
| `size` | `double` | `14.0` | Square bounding box size in logical pixels. |
