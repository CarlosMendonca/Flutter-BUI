---
title: "H-R Diagram"
weight: 65
description: "Stars placed by temperature and brightness, where their whole life story turns out to be a map."
---

**Derived Chart · #65** · Family: [Science Charts](../) · Widget: `BuiHrDiagram` · **11 runnable examples**

Stars placed by temperature and brightness, where their whole life story turns out to be a map.

{{< flutter-stage id="chart-stage" route="/chart/h-r-diagram?variant=0" height="460px" title="H-R Diagram" subtitle="Stars" >}}

## Overview

Scatter a few thousand stars by how hot they are and how bright they are, and they do not fall in a cloud. They fall in bands: a long diagonal stripe, a puddle of faint hot things in the lower left, a scattering of enormous cool ones in the upper right. Each band is a stage of a star's life, which means a chart with no time axis has somehow drawn the history of the universe's furnaces.

[Ejnar Hertzsprung](https://en.wikipedia.org/wiki/Ejnar_Hertzsprung) made the first version around 1911 and [Henry Norris Russell](https://en.wikipedia.org/wiki/Henry_Norris_Russell) arrived at the same picture independently a couple of years later, which is why it carries both their names and a hyphen that nobody has ever had the energy to dispute. The convention they left behind is the strange part: temperature runs from hot on the left to cool on the right, backwards from every other chart you own. It is a historical accident, inherited from spectral classes, and the diagram has been defended against reform ever since.

The chart keeps the convention. You hand it a temperature and a luminosity per star, and it flips the axis, takes the logarithm of both and colours each dot by temperature using a blackbody gradient from deep orange to blue-white. Optionally it also sizes the dot by radius, which turns out to be the quickest way to see why a red giant is called one.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (11)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Stars" subtitle="Hot stars on the left, bright stars on top, coloured by temperature: main sequence, giants and white dwarfs." route="/chart/h-r-diagram?variant=0" open="true" >}}
Hot stars on the left, bright stars on top, coloured by temperature: main sequence, giants and white dwarfs.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Sized by radius" subtitle="Point size by stellar radius." route="/chart/h-r-diagram?variant=1" >}}
Point size by stellar radius.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Large points" subtitle="Bigger points for a sparse sky." route="/chart/h-r-diagram?variant=2" >}}
Bigger points for a sparse sky.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 9.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Small points" subtitle="Smaller points to separate crowded stars." route="/chart/h-r-diagram?variant=3" >}}
Smaller points to separate crowded stars.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 2.5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No tooltip" subtitle="Tooltip hidden." route="/chart/h-r-diagram?variant=4" >}}
Tooltip hidden.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Sized, no tooltip" subtitle="Radius sizing without the tooltip." route="/chart/h-r-diagram?variant=5" >}}
Radius sizing without the tooltip.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Main sequence" subtitle="Only the diagonal band of hydrogen-burning stars." route="/chart/h-r-diagram?variant=6" >}}
Only the diagonal band of hydrogen-burning stars.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.take(250).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Red giants" subtitle="Cool, luminous and very large stars." route="/chart/h-r-diagram?variant=7" >}}
Cool, luminous and very large stars.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.skip(250).take(40).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="White dwarfs" subtitle="Hot but faint remnants below the main sequence." route="/chart/h-r-diagram?variant=8" >}}
Hot but faint remnants below the main sequence.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.skip(290).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 6.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Cool stars" subtitle="Only stars below 5000 K." route="/chart/h-r-diagram?variant=9" >}}
Only stars below 5000 K.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.where((s) => s.kelvin < 5000).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Hot stars" subtitle="Stars above 10 000 K sized by radius." route="/chart/h-r-diagram?variant=10" >}}
Stars above 10 000 K sized by radius.

```dart
BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.where((s) => s.kelvin > 10000).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHrDiagram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `temperature` | `double Function(T row)` | *required* | Callback or accessor for temperature. |
| `luminosity` | `double Function(T row)` | *required* | Callback or accessor for luminosity. |
| `radius` | `double Function(T row)?` | `null` | Callback or accessor for radius. |
| `pointSize` | `double` | `6.0` | Marker diameter in logical pixels. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'H-R Diagram'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a catalogue with temperature and luminosity (or absolute magnitude converted to luminosity) and want to classify stars by evolutionary stage.
- You are plotting a star cluster and want to find the turn-off point from the main sequence, which dates the cluster.
- You want to show students where the Sun is, what it will become and what happens to the stars that are too big to stay.
- You want a size channel for radius, to see that a bright cool star is simply a very large one.

### When to Avoid

- You have only colour and apparent magnitude. Without distances, apparent brightness mixes distance with luminosity and the bands blur into a cloud.
- Your temperatures come from a rough colour index with large errors. The chart will make precise claims about stars that you cannot make.
- You need to compare stellar masses. Mass is not a plotted variable here. It is read from the position on the main sequence, and only there.
- The audience will read the left-to-right axis as time or growth. Explain the reversal once, aloud.

## Reading & Practical Tips

- Find the main sequence, the diagonal band from the hot bright upper left to the cool faint lower right. Most stars, the Sun among them, are on it, burning hydrogen.
- Look above it and to the right: red giants and supergiants. They are cool, so they would be dim, but they are so large that they are luminous.
- Look below it and to the left: white dwarfs. Hot, faint, tiny. They are what is left when a star runs out.
- Hover a dot for its values. If you passed a radius, compare dot sizes: along a diagonal of equal slope, size should grow steadily.
- **Reading the x axis as normal.** Temperature decreases to the right. Fix this in your head before you annotate the chart.
- **Non-positive values.** Both axes are logarithmic, so a temperature or luminosity of zero or below cannot be placed. Filter those rows out first.
- **Luminosity units.** The axis is labelled in solar luminosities. If you pass watts or magnitudes, the labels will be wrong by many orders of magnitude without any warning.
- **Colour is not an extra variable.** It repeats the temperature. Do not tell the audience that blue stars are special beyond being hot.

## Related Charts

- [XY Chart](../../core/xy-chart/): When you want a general scatter with your own axes and scales rather than the astronomical convention.
- [Ternary](../../earth/ternary/): When your three variables are proportions of a whole, as in mineral compositions, rather than two physical measurements.
- [Beeswarm](../../distribution/beeswarm/): When you want to compare the distribution of one variable, for example temperature, across groups of stars.

