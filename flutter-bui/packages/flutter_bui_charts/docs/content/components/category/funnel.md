---
title: "Funnel"
weight: 31
description: "Centered bars, one per stage, so you can see how many are left at every step."
---

**Derived Chart · #31** · Family: [Category Charts](../) · Widget: `BuiFunnel` · **10 runnable examples**

Centered bars, one per stage, so you can see how many are left at every step.

{{< flutter-stage id="chart-stage" route="/chart/funnel?variant=0" height="460px" title="Funnel" subtitle="Sign-up funnel" >}}

## Overview

Turns sequential conversion counts into a centered silhouette: every stage bar is as long as its remaining volume and centered on a shared midline so pinches and steep leaks stand out without arithmetic.

Stages ordered along the category axis at 85% slot thickness, centered at widest / 2 with a hidden numeric axis and in-bar/adjacent count callouts.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Sign-up funnel" subtitle="Each stage centred, as wide as its count." route="/chart/funnel?variant=0" open="true" >}}
Each stage centred, as wide as its count.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(signupStages),
  name: (s) => s.name,
  value: (s) => s.value,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="One colour" subtitle="A sales pipeline in a single colour." route="/chart/funnel?variant=1" >}}
A sales pipeline in a single colour.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(salesPipeline),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF1E66F5),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Vertical" subtitle="Hiring stages as centred columns." route="/chart/funnel?variant=2" >}}
Hiring stages as centred columns.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(hiringStages),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Checkout, no labels" subtitle="Shop conversion without the value labels." route="/chart/funnel?variant=3" >}}
Shop conversion without the value labels.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(checkoutStages),
  name: (s) => s.name,
  value: (s) => s.value,
  showValues: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No tooltip" subtitle="An advertising funnel with the hover tooltip off." route="/chart/funnel?variant=4" >}}
An advertising funnel with the hover tooltip off.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(adStages),
  name: (s) => s.name,
  value: (s) => s.value,
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Pink columns" subtitle="Webinar attendance as vertical pink stages." route="/chart/funnel?variant=5" >}}
Webinar attendance as vertical pink stages.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(webinarStages),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  color: const Color(0xFFEA76CB),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Eight stages" subtitle="A long marketing funnel from awareness to advocacy." route="/chart/funnel?variant=6" >}}
A long marketing funnel from awareness to advocacy.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(marketingStages),
  name: (s) => s.name,
  value: (s) => s.value,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Three stages" subtitle="A short email funnel in teal." route="/chart/funnel?variant=7" >}}
A short email funnel in teal.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(emailStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Support tickets" subtitle="Orange columns for ticket handling without labels." route="/chart/funnel?variant=8" >}}
Orange columns for ticket handling without labels.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(ticketStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFFFE640B),
  showValues: false,
  horizontal: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="App retention" subtitle="Installs to day 30 in purple with the tooltip off." route="/chart/funnel?variant=9" >}}
Installs to day 30 in purple with the tooltip off.

```dart
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(retentionStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF8839EF),
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiFunnel`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `showValues` | `bool` | `true` | Renders formatted numeric value labels directly on marks when enabled. |
| `horizontal` | `bool` | `true` | Controls whether horizontal is enabled. |
| `color` | `Color?` | `null` | Configures color. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Funnel chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Tracking sequential stage counts across 3 to 8 steps (signup, checkout, hiring, support triage).
- Aligning a team on which stage leaks the most relative to the prior step.

### When to Avoid

- Categories are unordered peers rather than sequential stages — use Lollipop.
- Drop-off destinations branch into named paths — use Sankey Funnel.

## Reading & Practical Tips

- Compare each stage bar's width ratio against the bar immediately above it.
- Hover any stage to read exact count, share of initial volume, and step-to-step conversion.
- Count the same unit (users or sessions) at every stage so ratios remain valid.
- Pass a single color when stage hue should not imply categorical grouping.

## Related Charts

- [Sankey Funnel](../../flow/sankey-funnel/): Draws explicit drop-off bands alongside surviving flows.
- [Waterfall](../../category/waterfall/): Draws stage losses and gains as floating signed deltas.
- [Lollipop](../../category/lollipop/): Compares non-sequential category magnitudes.

