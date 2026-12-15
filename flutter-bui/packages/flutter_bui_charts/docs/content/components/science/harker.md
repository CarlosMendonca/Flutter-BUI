---
title: "Harker"
weight: 67
description: "A grid of scatter plots, one per oxide, each against silica, for reading how a rock suite evolved."
---

**Derived Chart · #67** · Family: [Science Charts](../) · Widget: `BuiHarker` · **10 runnable examples**

A grid of scatter plots, one per oxide, each against silica, for reading how a rock suite evolved.

{{< flutter-stage id="chart-stage" route="/chart/harker?variant=0" height="460px" title="Harker" subtitle="Volcanic suite" >}}

## Overview

Igneous rocks from one volcano, or one batholith, are usually cousins. They share a parent magma, and the question that makes geologists lean over a table is how that parent turned into the many children in the drawer. The trick for telling is to pick one oxide as a ruler, silica, and plot every other oxide against it. If the rocks are related, the points do not scatter. They line up.

[Alfred Harker](https://en.wikipedia.org/wiki/Alfred_Harker), a Cambridge petrologist, popularised this kind of [variation diagram](https://en.wikipedia.org/wiki/Harker_diagram) in his 1909 book on the natural history of igneous rocks, and geochemists have been drawing them ever since. A grid of small plots, one for magnesium, one for calcium, one for potassium, is still the first figure in half the geochemistry papers published, which is roughly the same fraction that then spend a paragraph explaining why one panel does not quite behave.

The chart is the grid. You give it the rows and the silica value, add one child per oxide, and it lays out the panels on a shared silica axis. Because the panels are separate plots, each oxide gets a y axis that fits its own range, and a trace element that varies by a few parts per million is not flattened by a major oxide that varies by ten percent.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Volcanic suite" subtitle="Six oxides against silica, one small plot each." route="/chart/harker?variant=0" open="true" >}}
Six oxides against silica, one small plot each.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  oxides: [
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Two oxides" subtitle="Two columns in a custom colour." route="/chart/harker?variant=1" >}}
Two columns in a custom colour.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFFD20F39),
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="One oxide" subtitle="A single plot of alumina against silica." route="/chart/harker?variant=2" >}}
A single plot of alumina against silica.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 1,
  color: Color(0xFF179299),
  oxides: [BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Mafic oxides" subtitle="FeO, MgO and CaO in three columns, all falling with silica." route="/chart/harker?variant=3" >}}
FeO, MgO and CaO in three columns, all falling with silica.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 3,
  color: Color(0xFF40A02B),
  oxides: [
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Alkalis" subtitle="Na₂O and K₂O rise with silica." route="/chart/harker?variant=4" >}}
Na₂O and K₂O rise with silica.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFF8839EF),
  oxides: [
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Large points" subtitle="Bigger points for a small suite." route="/chart/harker?variant=5" >}}
Bigger points for a small suite.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  pointSize: 6.0,
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Small points" subtitle="Smaller points in a custom colour." route="/chart/harker?variant=6" >}}
Smaller points in a custom colour.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  pointSize: 2.0,
  color: Color(0xFFFE640B),
  oxides: [
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Basalts" subtitle="Only samples below 55 wt% silica." route="/chart/harker?variant=7" >}}
Only samples below 55 wt% silica.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite.where((r) => r.silica < 55).toList()),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFF1E66F5),
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Rhyolites" subtitle="Only samples above 65 wt% silica." route="/chart/harker?variant=8" >}}
Only samples above 65 wt% silica.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite.where((r) => r.silica > 65).toList()),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFFD20F39),
  oxides: [
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Four columns" subtitle="Four oxides in a single row." route="/chart/harker?variant=9" >}}
Four oxides in a single row.

```dart
BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 4,
  oxides: [
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiHarker`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `silica` | `double Function(T row)` | *required* | Callback or accessor for silica. |
| `oxides` | `List<BuiHarkerOxideSpec<T>>` | *required* | Configures oxides. |
| `columns` | `int` | `3` | Configures columns. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `5.0` | Marker diameter in logical pixels. |
| `showTrendline` | `bool` | `true` | Controls whether show trendline is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Harker'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have major-element analyses of a related rock suite and want to see whether the variation looks like mixing, crystal removal or something else.
- You are screening data before a deeper model: a panel with a scatter that should be a line is a quick flag for a bad analysis or a different rock.
- You want to compare how several oxides respond to the same driver in one figure, with a fitted y range for each.
- You want the first figure of a geochemistry paper that a reviewer will recognise at a glance.

### When to Avoid

- The samples are not from one suite. Plotting unrelated rocks against silica produces a cloud, and a cloud can be read as anything.
- You want to classify the rock. A total-alkali against silica diagram is the standard tool for names. This chart is for trends.
- You want to compare oxides on one set of axes. The panels have different y ranges on purpose.
- You have more than about a dozen oxides. The panels shrink until the trends are unreadable. Choose the six or eight that tell the story.

## Reading & Practical Tips

- Check the silica axis first. All panels share it, so a gap in silica appears as a gap in every panel.
- Look for the overall slope in each panel: oxides that fall as silica rises (magnesium, iron, calcium) and ones that rise (potassium, sodium) are the textbook pattern.
- Look for bends. A change of slope is usually a mineral joining or leaving the crystallising assemblage.
- Look for outliers: one point off the trend in one panel only is more often an analytical error or an altered sample than a new magma.
- **Wrong units.** The axes are labelled in weight percent. Trace elements in ppm will have y values in the hundreds under a percent label. Convert or relabel before presenting.
- **Normalise first.** Analyses are usually recalculated to 100 percent on a volatile-free basis before plotting. Raw totals that vary from 96 to 101 add scatter that is not geology.
- **One colour only.** All points share one colour, so you cannot tell different units or ages apart. If groups matter, plot them separately with the `color` prop and compare the figures.
- **Oxides with different scales.** Panels fit their own y ranges, so two panels with a similar slope can represent very different amounts of change. Read the tick labels.

## Related Charts

- [Ternary](../../earth/ternary/): When three components sum to a whole and you want to see all of them at once, as in a mineral or rock classification.
- [Piper](../../earth/piper/): When the data are water chemistry and you want to see the mix of major ions in a sample.
- [XY Chart](../../core/xy-chart/): When you want a single panel with full control of axes, series and tooltips.

