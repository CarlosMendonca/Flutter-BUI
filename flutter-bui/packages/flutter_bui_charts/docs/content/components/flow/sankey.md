---
title: "Sankey"
weight: 46
description: "Nodes joined by ribbons whose width is the amount that flows between them."
---

**Derived Chart · #46** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiSankey` · **10 runnable examples**

Nodes joined by ribbons whose width is the amount that flows between them.

{{< flutter-stage id="chart-stage" route="/chart/sankey?variant=0" height="460px" title="Sankey" subtitle="Energy flows" >}}

## Overview

Named after Captain Matthew Sankey’s 1898 steam-engine efficiency diagram, Sankey charts conserve flow width from sources on the left to sinks on the right so dominant paths and losses stand out immediately.

Vertical node bars arranged in justified topological columns, joined by smooth cubic S-curve ribbons scaled by a single global pixels-per-unit factor.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Energy flows" subtitle="Sources to uses; hover a node or a band for its amount." route="/chart/sankey?variant=0" open="true" >}}
Sources to uses; hover a node or a band for its amount.

```dart
BuiSankey(data: energyFlows, source: (f) => f.from, target: (f) => f.to, value: (f) => f.amount)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Household budget" subtitle="Income into one budget and out into categories." route="/chart/sankey?variant=1" >}}
Income into one budget and out into categories.

```dart
BuiSankey(data: budgetFlows, nodeWidth: 18, linkOpacity: 0.55, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Acquisition" subtitle="Where visitors come from and where they go." route="/chart/sankey?variant=2" >}}
Where visitors come from and where they go.

```dart
BuiSankey(data: acquisitionFlows, nodePadding: 24, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Thin links" subtitle="Narrow nodes and faint bands." route="/chart/sankey?variant=3" >}}
Narrow nodes and faint bands.

```dart
BuiSankey(data: energyFlows, nodeWidth: 6, linkOpacity: 0.2, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="No tooltip" subtitle="Tight node spacing and no hover tooltip." route="/chart/sankey?variant=4" >}}
Tight node spacing and no hover tooltip.

```dart
BuiSankey(data: energyFlows, nodePadding: 4, tooltip: BuiTooltipConfig.hidden(), ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Water supply" subtitle="From rivers and wells to users and losses." route="/chart/sankey?variant=5" >}}
From rivers and wells to users and losses.

```dart
BuiSankey(data: waterFlows, nodeWidth: 16, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Supply chain" subtitle="Grain through a mill to shops and pubs." route="/chart/sankey?variant=6" >}}
Grain through a mill to shops and pubs.

```dart
BuiSankey(data: supplyFlows, nodePadding: 20, linkOpacity: 0.5, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Income statement" subtitle="Revenue down to net income, wider nodes." route="/chart/sankey?variant=7" >}}
Revenue down to net income, wider nodes.

```dart
BuiSankey(data: incomeFlows, nodeWidth: 20, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="University admissions" subtitle="Applicants narrowed to enrolled students by subject." route="/chart/sankey?variant=8" >}}
Applicants narrowed to enrolled students by subject.

```dart
BuiSankey(data: admissionFlows, ...)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Emissions" subtitle="Fuel to sector emissions with loose spacing." route="/chart/sankey?variant=9" >}}
Fuel to sector emissions with loose spacing.

```dart
BuiSankey(data: emissionFlows, nodeWidth: 10, nodePadding: 32, linkOpacity: 0.65, ...)
```
{{< /flutter-variant >}}

## API Reference (`BuiSankey`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `source` | `String Function(T row)` | *required* | Callback or accessor for source. |
| `target` | `String Function(T row)` | *required* | Callback or accessor for target. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `nodeWidth` | `double` | `12.0` | Configures node width. |
| `nodePadding` | `double` | `12.0` | Configures node padding. |
| `linkOpacity` | `double` | `0.4` | Configures link opacity. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Sankey'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to show where a conserved quantity goes: money through a budget, energy through a grid, or traffic through pages.
- Losses and splits across stages are central to the story.
- Flows form a directed acyclic graph from sources to sinks.

### When to Avoid

- Flows contain cycles or bidirectional pairs — use Chord Diagram.
- You need exact numerical lookup across many source-target pairs — use Sankey Matrix.
- Data consists of per-item multi-stage categorical trajectories — use Alluvial.

## Reading & Practical Tips

- Read left to right from sources to justified sinks.
- Compare ribbon widths (never lengths or slopes): one scale factor governs the entire canvas.
- Hover a node or ribbon to inspect exact flow totals and dim unrelated paths.
- Nodes are matched by name across rows; use distinct stage names if stages represent separate steps.
- Ribbon color inherits from its source node.

## Related Charts

- [Alluvial](../../flow/alluvial/): Follows categorical cohorts across ordered stages coloured by origin.
- [Sankey Matrix](../../hybrid/sankey-matrix/): Replaces crossing ribbons with an exact grid of area-scaled squares and depleting row bands.
- [Sankey Funnel](../../flow/sankey-funnel/): Specialises flow layout for multi-channel conversion funnels with explicit drop-off sinks.

