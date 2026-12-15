---
title: "Sankey Funnel"
weight: 53
description: "A conversion funnel fed by several channels, with the leak at every step drawn as its own band."
---

**Derived Chart · #53** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiSankeyFunnel` · **10 runnable examples**

A conversion funnel fed by several channels, with the leak at every step drawn as its own band.

{{< flutter-stage id="chart-stage" route="/chart/sankey-funnel?variant=0" height="460px" title="Sankey Funnel" subtitle="Acquisition funnel" >}}

## Overview

Combines multi-channel entry cohorts on the left with sequential conversion stages across the middle and per-stage drop-off sinks peeling downward in each channel’s colour.

Entry channel nodes in column 0, shared conversion stage nodes in columns 1..K, continuing ribbons, and optional "Dropped after <stage>" sink nodes collecting step-by-step attrition.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Acquisition funnel" subtitle="Several entry channels flow through each stage; drop-offs peel off at every step. Hover a band." route="/chart/sankey-funnel?variant=0" open="true" >}}
Several entry channels flow through each stage; drop-offs peel off at every step. Hover a band.

```dart
BuiSankeyFunnel(data: signup, stages: steps, name: (c) => c.name, value: (c, i) => c.counts[i])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Without drop-offs" subtitle="drops false shows only the people who continue." route="/chart/sankey-funnel?variant=1" >}}
drops false shows only the people who continue.

```dart
BuiSankeyFunnel(data: signup, drops: false, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Custom labels" subtitle="sourceLabel and dropLabel." route="/chart/sankey-funnel?variant=2" >}}
sourceLabel and dropLabel.

```dart
BuiSankeyFunnel(data: signup, sourceLabel: "Channel", dropLabel: "Lost", ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Checkout by device" subtitle="Mobile loses most at shipping." route="/chart/sankey-funnel?variant=3" >}}
Mobile loses most at shipping.

```dart
BuiSankeyFunnel(data: devices, stages: ["Cart", "Shipping", "Payment", "Order"], ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Hiring pipeline" subtitle="Five stages from three sources." route="/chart/sankey-funnel?variant=4" >}}
Five stages from three sources.

```dart
BuiSankeyFunnel(data: hiring, stages: ["Applied", "Screened", "Interviewed", "Offer", "Hired"], ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="One channel" subtitle="A plain funnel with drop-offs." route="/chart/sankey-funnel?variant=5" >}}
A plain funnel with drop-offs.

```dart
BuiSankeyFunnel(data: singleChannel, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Two stages" subtitle="The shortest funnel." route="/chart/sankey-funnel?variant=6" >}}
The shortest funnel.

```dart
BuiSankeyFunnel(data: signup, stages: ["Visit", "Sign-up"], ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Strong bands" subtitle="Wider nodes and stronger bands." route="/chart/sankey-funnel?variant=7" >}}
Wider nodes and stronger bands.

```dart
BuiSankeyFunnel(data: signup, linkOpacity: 0.7, nodeWidth: 18, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="App onboarding" subtitle="Retention through onboarding steps." route="/chart/sankey-funnel?variant=8" >}}
Retention through onboarding steps.

```dart
BuiSankeyFunnel(data: platforms, stages: ["Install", "Open", "Profile", "First task", "Day 7"], ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="More spacing" subtitle="nodePadding 28." route="/chart/sankey-funnel?variant=9" >}}
nodePadding 28.

```dart
BuiSankeyFunnel(data: signup, nodePadding: 28, ...)
```
{{< /flutter-variant >}}

## API Reference (`BuiSankeyFunnel`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `stages` | `List<String>` | *required* | Configures stages. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row, int stageIndex)` | *required* | Callback or accessor for value. |
| `sourceLabel` | `String` | `'Source'` | Configures source label. |
| `dropLabel` | `String` | `'Dropped'` | Configures drop label. |
| `drops` | `bool` | `true` | Controls whether drops is enabled. |
| `nodeWidth` | `double` | `12.0` | Configures node width. |
| `nodePadding` | `double` | `12.0` | Configures node padding. |
| `linkOpacity` | `double` | `0.4` | Configures link opacity. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Sankey Funnel'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Multiple acquisition channels or devices feed a shared multi-step funnel and you need to see which channel leaks at which step.
- Flat conversion percentage tables hide absolute volume vs drop-off magnitude.

### When to Avoid

- Only a single channel exists and drop-off bands are unnecessary — use Funnel.
- Counts are non-monotonic cohorts rather than nested funnel steps.

## Reading & Practical Tips

- Compare leftmost channel heights for entry volume.
- Inspect "Dropped after" boxes at each step: a box dominated by one colour pinpoints a channel-specific bottleneck.
- Stage counts are automatically clamped to be non-negative and non-increasing per channel.
- Set drops: false to show only surviving flows.

## Related Charts

- [Funnel](../../category/funnel/): Simpler single-series conversion bars when entry channels are not split.
- [Alluvial](../../flow/alluvial/): General categorical transitions when items switch categories rather than dropping out.

