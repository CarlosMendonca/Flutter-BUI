---
title: "Parallel Coordinates"
weight: 59
description: "One vertical axis per measure and one polyline per row, so patterns across many measures show up as bundles of lines."
---

**Derived Chart · #59** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiParallelCoordinates` · **10 runnable examples**

One vertical axis per measure and one polyline per row, so patterns across many measures show up as bundles of lines.

{{< flutter-stage id="chart-stage" route="/chart/parallel-coordinates?variant=0" height="460px" title="Parallel Coordinates" subtitle="Three species" >}}

## Overview

A scatter plot is a marvellous invention that stops working at the third dimension. Add a colour for a fourth, a size for a fifth, and by the sixth you are explaining the legend to someone who has stopped listening. Real data usually has ten columns, not two, and you would like to look at all of them at once without building a small museum.

[Parallel coordinates](https://en.wikipedia.org/wiki/Parallel_coordinates) do it with a change of viewpoint. Instead of putting the axes at right angles, lay them out side by side, all vertical, all parallel. A row of data is then a path: it crosses the first axis at its value for the first measure, the second axis at its value for the second, and so on, and you connect the dots with a line. A thousand rows are a thousand lines, and any two measures can be compared by looking at what the lines do between neighbouring axes.

The idea was developed into a working tool by [Alfred Inselberg](https://en.wikipedia.org/wiki/Alfred_Inselberg), who spent decades showing that a point in many dimensions becomes a line in this picture and a line becomes a point. For you, the practical version is simpler. If the lines between two axes run parallel, the measures rise and fall together. If they criss-cross in an X, one goes up as the other goes down. If they bundle into a thick ribbon, you have found a cluster.

Each axis is scaled from its own minimum to its maximum, both written at its ends. Hover near a line to highlight it and read all its values. A missing value breaks the line. It takes the same axes / value data as `<Spider>`.

Zoom: hold Ctrl (Cmd on macOS) and scroll, or pinch, to zoom about the pointer. Drag a rectangle to zoom into it, Shift and drag to pan, and double-click to reset.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Three species" subtitle="Each flower is one line across four measures, coloured by species; hover a line to read it." route="/chart/parallel-coordinates?variant=0" open="true" >}}
Each flower is one line across four measures, coloured by species; hover a line to read it.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: const ['Sepal length', 'Sepal width', 'Petal length', 'Petal width'],
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Twelve flowers" subtitle="Without a group every line has its own colour." route="/chart/parallel-coordinates?variant=1" >}}
Without a group every line has its own colour.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers.take(12).toList()),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  lineWidth: 2.0,
  lineOpacity: 0.9,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Dense lines" subtitle="Ninety flowers drawn thin and faint to show the density." route="/chart/parallel-coordinates?variant=2" >}}
Ninety flowers drawn thin and faint to show the density.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  lineWidth: 1.0,
  lineOpacity: 0.25,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Bold lines" subtitle="Thirty flowers with thick, opaque lines." route="/chart/parallel-coordinates?variant=3" >}}
Thirty flowers with thick, opaque lines.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers.take(30).toList()),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  lineWidth: 3.0,
  lineOpacity: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No legend" subtitle="Species colours without a legend." route="/chart/parallel-coordinates?variant=4" >}}
Species colours without a legend.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No tooltip" subtitle="Hovering a line shows nothing." route="/chart/parallel-coordinates?variant=5" >}}
Hovering a line shows nothing.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Car classes" subtitle="Twelve cars across mileage, power, weight, acceleration and price." route="/chart/parallel-coordinates?variant=6" >}}
Twelve cars across mileage, power, weight, acceleration and price.

```dart
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: const ['MPG', 'Horsepower', 'Weight', '0–60 s', 'Price'],
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  group: (c) => c.carClass,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Car models" subtitle="Every car in its own colour with thicker lines." route="/chart/parallel-coordinates?variant=7" >}}
Every car in its own colour with thicker lines.

```dart
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: carAxes,
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  lineWidth: 2.5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Legend on the right" subtitle="Car classes with the legend beside the chart." route="/chart/parallel-coordinates?variant=8" >}}
Car classes with the legend beside the chart.

```dart
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: carAxes,
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  group: (c) => c.carClass,
  lineOpacity: 0.9,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="One species" subtitle="Only Setosa, so every line shares a colour." route="/chart/parallel-coordinates?variant=9" >}}
Only Setosa, so every line shares a colour.

```dart
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(setosaFlowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiParallelCoordinates`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `axes` | `List<String>` | *required* | Configures axes. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row, int axisIndex)` | *required* | Callback or accessor for value. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `lineOpacity` | `double` | `0.6` | Configures line opacity. |
| `lineWidth` | `double` | `1.5` | Stroke width in logical pixels for series lines and outlines. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Parallel Coordinates chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have **many rows across several measures**, say five to fifteen, and want to look for clusters, trends and outliers at once.
- The measures are in different units and you have no wish to rescale them: each axis has its own range.
- You have a class label and want to see which measures separate the classes: colour by `group` and look for axes where the colours do not overlap.
- You want a quick overview before choosing which pairs to look at in a scatter plot.

### When to Avoid

- You only have two or three measures. A scatter plot is simpler and more accurate.
- You have tens of thousands of rows. The lines overprint into a solid block. Bin them first, or sample.
- The axes cannot be put in a meaningful order. The chart is sensitive to adjacency, and a bad order hides what is there.
- You need to compare absolute heights across axes. Each axis has its own scale, so only the shapes and the relative positions are comparable.

## Reading & Practical Tips

- Read the axis labels first: the top number is the maximum for that measure and the bottom is the minimum. Each axis has a different scale.
- Look at the gaps between neighbouring axes. Parallel lines mean the measures move together. Crossing lines mean they move in opposition.
- Look for thick bundles of one colour. A bundle is a cluster, and when it separates from other colours on some axis, that measure tells the classes apart.
- Find the lone line that does something different from the rest: that is an outlier, and it is easy to spot here.
- Hover a line to read the row and bring it to the front. Click a legend entry to isolate a group.
- **Axis order is part of the answer.** Patterns show up between neighbours. If two related measures are at opposite ends, their relationship will not be visible. Reorder before concluding there is nothing there.
- **Every axis has its own range.** The heights on different axes are not comparable. A line that is high on two axes is high *relative to each axis's range*, not equal in size.
- **Outliers stretch an axis.** One extreme value expands that axis and flattens everything else. Remove or clip it if it is an error.
- **Too many lines is a solid block.** Lower `line_opacity`, narrow `line_width`, or group rows by class before drawing.
- **Missing values split the line.** A gap in a row's data breaks its line, rather than joining across it.

## Related Charts

- [Spider](../../flow/spider/): When there are only a few items to compare and every measure shares the same scale.
- [Dendrogram](../../flow/dendrogram/): When you want to find the groups first and then look at what separates them.
- [Heatmap](../../core/heatmap/): When you want a compact grid of values and not lines.

