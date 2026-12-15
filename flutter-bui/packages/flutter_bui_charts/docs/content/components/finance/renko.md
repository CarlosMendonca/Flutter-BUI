---
title: "Renko"
weight: 17
description: "A chart that only draws a brick when the price has moved a fixed amount, and ignores the clock."
---

**Derived Chart · #17** · Family: [Finance Charts](../) · Widget: `BuiRenko` · **10 runnable examples**

A chart that only draws a brick when the price has moved a fixed amount, and ignores the clock.

{{< flutter-stage id="chart-stage" route="/chart/renko?variant=0" height="460px" title="Renko" subtitle="Automatic box size" >}}

## Overview

Named after renga (Japanese for brick), Renko discards time completely and appends equal-sized diagonal price bricks only when close prices advance or retreat by full multiples of boxSize. Quiet sideways weeks collapse to a couple of bricks while sharp moves expand proportionally.

Sequential Brick index X axis, price Y axis, diagonal upward and downward bricks of uniform height boxSize, and brick price range tooltips.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Automatic box size" subtitle="Bricks of 1/25 of the price range; time is ignored." route="/chart/renko?variant=0" open="true" >}}
Bricks of 1/25 of the price range; time is ignored.

```dart
BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Fixed box size" subtitle="Each brick is $2; a reversal needs two boxes." route="/chart/renko?variant=1" >}}
Each brick is $2; a reversal needs two boxes.

```dart
BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, boxSize: 2)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Custom colours" subtitle="Small $1 bricks in custom colours." route="/chart/renko?variant=2" >}}
Small $1 bricks in custom colours.

```dart
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 1,
  up: Color(0xFF04A5E5),
  down: Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Half-dollar bricks" subtitle="A $0.50 box shows every small move." route="/chart/renko?variant=3" >}}
A $0.50 box shows every small move.

```dart
BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, boxSize: 0.5)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Five-dollar bricks" subtitle="A $5 box over 300 days keeps only big moves." route="/chart/renko?variant=4" >}}
A $5 box over 300 days keeps only big moves.

```dart
BuiRenko<Bar>(data: BuiDataset.list(bars300), close: (b) => b.close, boxSize: 5)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="A falling market with the tooltip hidden." route="/chart/renko?variant=5" >}}
A falling market with the tooltip hidden.

```dart
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Labelled price axis" subtitle="$3 bricks with a price label on the y axis." route="/chart/renko?variant=6" >}}
$3 bricks with a price label on the y axis.

```dart
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 3,
  yAxis: BuiAxisConfig(label: 'Price ($)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Long history" subtitle="Five hundred days of a sideways market in $2 bricks." route="/chart/renko?variant=7" >}}
Five hundred days of a sideways market in $2 bricks.

```dart
BuiRenko<Bar>(data: BuiDataset.list(bars500), close: (b) => b.close, boxSize: 2)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Amber and blue" subtitle="Amber up bricks and blue down bricks." route="/chart/renko?variant=8" >}}
Amber up bricks and blue down bricks.

```dart
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  up: Color(0xFFDF8E1D),
  down: Color(0xFF1E66F5),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Sharp decline" subtitle="A steep fall with $4 bricks and deep red down bricks." route="/chart/renko?variant=9" >}}
A steep fall with $4 bricks and deep red down bricks.

```dart
BuiRenko<Bar>(
  data: BuiDataset.list(crashBars),
  close: (b) => b.close,
  boxSize: 4,
  down: Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiRenko`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `close` | `double Function(T row)` | *required* | Callback or accessor for close. |
| `boxSize` | `double?` | `null` | Configures box size. |
| `up` | `Color?` | `null` | Configures up. |
| `down` | `Color?` | `null` | Configures down. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Renko chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to filter out time and minor price noise so every plotted mark represents equal price travel.
- You want clear support and resistance ceilings where brick staircases repeatedly reverse.
- You only have close prices at arbitrary resolution.

### When to Avoid

- Wall-clock timing or duration is essential — adjacent bricks can span seconds or weeks.
- Intra-period wicks or trading volume are needed.

## Reading & Practical Tips

- Long staircases of one color show sustained directional travel measured in brick multiples.
- Because reversing direction requires a two-brick counter-move, every color flip represents a substantive turn.
- Horizontal alignments of brick reversals highlight support and resistance zones.
- Experiment with boxSize: smaller bricks show fine swings; larger bricks isolate macro trends.
- Default boxSize is 1/25 of the dataset price span rounded to 2 significant digits.

## Related Charts

- [Point & Figure](../../finance/point-figure/): Also discards time, packing moves into vertical X and O columns.
- [Kagi](../../finance/kagi/): Draws fixed-size reversals as a single connected Yin/Yang line.
- [Heikin-Ashi](../../finance/heikin-ashi/): Smooths noise while keeping wall-clock time on the X axis.

