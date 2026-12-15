---
title: "Bullet"
weight: 30
description: "A compact bar showing one measure against a target and three performance bands."
---

**Derived Chart · #30** · Family: [Category Charts](../) · Widget: `BuiBullet` · **10 runnable examples**

A compact bar showing one measure against a target and three performance bands.

{{< flutter-stage id="chart-stage" route="/chart/bullet?variant=0" height="460px" title="Bullet" subtitle="Revenue" >}}

## Overview

Designed by Stephen Few to replace space-hungry dashboard dials, a Bullet graph packs an actual measure bar, a perpendicular target marker, and poor/fair/satisfactory qualitative shading into a single crisp strip.

Three nested neutral background bands ([poor, fair, satisfactory] at 75% slot thickness), a 30% inner measure bar, and a 60% perpendicular target tick.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Revenue" subtitle="Value bar over poor / fair / good bands, with the target tick." route="/chart/bullet?variant=0" open="true" >}}
Value bar over poor / fair / good bands, with the target tick.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis.first]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="KPIs as % of range" subtitle="Several KPIs on one shared percentage scale." route="/chart/bullet?variant=1" >}}
Several KPIs on one shared percentage scale.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(normalisedKpis),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Vertical" subtitle="Two KPIs as columns." route="/chart/bullet?variant=2" >}}
Two KPIs as columns.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(kpis.take(2).toList()),
  name: (k) => k.name,
  value: (k) => k.value / k.bands[2] * 100,
  target: (k) => k.target / k.bands[2] * 100,
  ranges: (k) => [for (final b in k.bands) b / k.bands[2] * 100],
  horizontal: false,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Server utilisation" subtitle="Five resources against a shared 0 to 100 percent scale." route="/chart/bullet?variant=3" >}}
Five resources against a shared 0 to 100 percent scale.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Upright, purple" subtitle="The same resources as purple columns." route="/chart/bullet?variant=4" >}}
The same resources as purple columns.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  horizontal: false,
  color: const Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Target colour" subtitle="A blue bar with a red target tick." route="/chart/bullet?variant=5" >}}
A blue bar with a red target tick.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  color: const Color(0xFF1E66F5),
  targetColor: const Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Server utilisation with the hover tooltip off." route="/chart/bullet?variant=6" >}}
Server utilisation with the hover tooltip off.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Titled axis" subtitle="Three resources with a titled value axis." route="/chart/bullet?variant=7" >}}
Three resources with a titled value axis.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers.take(3).toList()),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  valueAxis: const BuiAxisConfig(min: 0, label: 'Utilisation (%)'),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Profit" subtitle="One KPI in green that misses its target." route="/chart/bullet?variant=8" >}}
One KPI in green that misses its target.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis[1]]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  color: const Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Rating from 3" subtitle="A score axis starting at 3 with an orange target." route="/chart/bullet?variant=9" >}}
A score axis starting at 3 with an orange target.

```dart
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis[3]]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  valueAxis: const BuiAxisConfig(min: 3.0),
  targetColor: const Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiBullet`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `target` | `double Function(T row)?` | `null` | Callback or accessor for target. |
| `ranges` | `List<double> Function(T row)?` | `null` | Callback or accessor for ranges. |
| `color` | `Color?` | `null` | Configures color. |
| `targetColor` | `Color?` | `null` | Configures target color. |
| `horizontal` | `bool` | `true` | Controls whether horizontal is enabled. |
| `valueAxis` | `BuiAxisConfig?` | `null` | Configures value axis. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Bullet chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Reporting multiple KPIs side-by-side against targets and qualitative thresholds.
- Building high-density operational or executive dashboards.

### When to Avoid

- Metrics have neither targets nor qualitative bands — use Lollipop or Bar Gauge.
- Unnormalised metrics differ by orders of magnitude on one shared axis — scale to % of range first.

## Reading & Practical Tips

- Compare the coloured measure bar against the perpendicular target tick.
- Check which grey background band (dark = poor, medium = fair, light = satisfactory) contains the bar tip.
- Supply ranges in ascending order [poor, fair, satisfactory].
- Normalise heterogeneous KPIs to percentages when stacking them on one shared scale.

## Related Charts

- [Gauge](../../core/gauge/): Single-metric radial arc when space allows.
- [Bar Gauge](../../core/bar-gauge/): Shows fullness across thresholded bars without qualitative bands.
- [Stat](../../core/stat/): Highlights a big KPI figure alongside a sparkline trend.

