---
title: "Bland-Altman"
weight: 23
description: "Plots the difference between two measurement methods against their average, with the limits within which they agree."
---

**Derived Chart · #23** · Family: [Quality Charts](../) · Widget: `BuiBlandAltman` · **10 runnable examples**

Plots the difference between two measurement methods against their average, with the limits within which they agree.

{{< flutter-stage id="chart-stage" route="/chart/bland-altman?variant=0" height="460px" title="Bland-Altman" subtitle="Two methods" >}}

## Overview

Introduced by Martin Bland and Douglas Altman in 1986, this plot evaluates whether two instruments, assays, or algorithms agree by plotting each pair's difference `A − B` against its mean `(A + B) / 2`, rather than relying on correlation.

Draws one scatter point per paired sample, a solid horizontal `Bias` line at the mean difference, and two dashed Limits of Agreement at `bias ± z·SD` (`z = 1.96` default for 95% agreement).

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Two methods" subtitle="Difference against mean, with the bias and 95% limits of agreement." route="/chart/bland-altman?variant=0" open="true" >}}
Difference against mean, with the bias and 95% limits of agreement.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Cuff',
  bLabel: 'Arterial line',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="99% limits" subtitle="agreement 2.58 widens the limits to 99%." route="/chart/bland-altman?variant=1" >}}
agreement 2.58 widens the limits to 99%.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 2.58,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Proportional bias" subtitle="One method reads 8% high: the differences grow with the mean." route="/chart/bland-altman?variant=2" >}}
One method reads 8% high: the differences grow with the mean.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(biasedReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="No legend or tooltip" subtitle="Only the points and the three lines." route="/chart/bland-altman?variant=3" >}}
Only the points and the three lines.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  legend: const BuiLegendConfig.hidden(),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="±1 SD limits" subtitle="agreement 1 narrows the limits to about 68%." route="/chart/bland-altman?variant=4" >}}
agreement 1 narrows the limits to about 68%.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 1.0,
  color: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Constant offset" subtitle="The cuff reads 10 mmHg high everywhere, so the bias line sits above zero." route="/chart/bland-altman?variant=5" >}}
The cuff reads 10 mmHg high everywhere, so the bias line sits above zero.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(offsetReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Cuff',
  bLabel: 'Arterial line',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Under-reading" subtitle="A wrist device reads 10% low, with the legend on the right." route="/chart/bland-altman?variant=6" >}}
A wrist device reads 10% low, with the legend on the right.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(wristReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Wrist',
  bLabel: 'Arterial line',
  color: const Color(0xFFDF8E1D),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="3 SD limits" subtitle="A very conservative band of agreement." route="/chart/bland-altman?variant=7" >}}
A very conservative band of agreement.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 3.0,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Methods swapped" subtitle="Swapping a and b flips the sign of the differences." route="/chart/bland-altman?variant=8" >}}
Swapping a and b flips the sign of the differences.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.arterial,
  b: (r) => r.cuff,
  aLabel: 'Arterial line',
  bLabel: 'Cuff',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="One-sided 95%" subtitle="A small bias and 1.645 SD limits for a one-sided check." route="/chart/bland-altman?variant=9" >}}
A small bias and 1.645 SD limits for a one-sided check.

```dart
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Oscillometric',
  bLabel: 'Invasive',
  agreement: 1.645,
  color: const Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBlandAltman`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `a` | `double Function(T row)` | *required* | Callback or accessor for a. |
| `b` | `double Function(T row)` | *required* | Callback or accessor for b. |
| `agreement` | `double` | `1.96` | Configures agreement. |
| `aLabel` | `String` | `'A'` | Configures a label. |
| `bLabel` | `String` | `'B'` | Configures b label. |
| `color` | `Color?` | `null` | Configures color. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig?` | `null` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `onSelect` | `ValueChanged<BuiSelectedRange>?` | `null` | Callback invoked when the user finishes a marquee box/range drag selection. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Bland-Altman plot'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Comparing a new sensor, clinical device, or estimator against an established method on the same samples.
- Quantifying systematic offset (bias) and worst-case disagreement in native measurement units.
- Detecting proportional bias or heteroscedastic fan-out across the measurement range.

### When to Avoid

- The two variables measure different quantities or units.
- Differences are heavily skewed without log/ratio transformation.
- Sample count is tiny (fewer than ~15 pairs leaves wide uncertainty on limits).

## Reading & Practical Tips

- Check how far the solid Bias line sits from zero to spot constant over- or under-reading.
- Judge whether the vertical span between the two dashed Limits of Agreement is clinically or operationally acceptable.
- Inspect cloud shape: a slope indicates proportional bias; a funnel indicates magnitude-dependent noise.
- Pass `aLabel` and `bLabel` so X (`Mean of A and B`) and Y (`A − B`) axes document the subtraction direction clearly.
- Use `agreement: 2.58` for 99% limits or `1.645` for one-sided 95% checks.

## Related Charts

- [XY Chart](../../core/xy-chart/): For pairing raw A-vs-B scatter alongside the difference plot.
- [Control Chart](../../quality/control-chart/): Mean and standard-deviation limits applied to one process over time.
- [Forest](../../category/forest/): Comparing effect estimates and confidence intervals across multiple studies.

