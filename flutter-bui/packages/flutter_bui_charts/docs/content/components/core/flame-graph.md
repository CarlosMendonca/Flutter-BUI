---
title: "Flame Graph"
weight: 6
description: "A profile drawn as stacked boxes: width is time spent, height is call depth, and the wide ones are your problem."
---

**Base Chart · #6** · Family: [Core Charts](../) · Widget: `BuiFlameGraph` · **16 runnable examples**

A profile drawn as stacked boxes: width is time spent, height is call depth, and the wide ones are your problem.

{{< flutter-stage id="chart-stage" route="/chart/flame-graph?variant=0" height="460px" title="Flame Graph" subtitle="Flame graph and top table" >}}

## Overview

Brendan Gregg invented the flame graph around 2011 to turn thousands of stack samples into a single picture of where CPU time, wall time, or memory goes. Shared stack prefixes merge, each callee stacks atop its caller, and width encodes sample share so hot paths become wide plateaus.

Horizontal width encodes cumulative sample share; vertical rows show stack depth; uncovered horizontal space on a parent frame represents self time; optional Top Table, Call Tree, and Sandwich callers/callees panes provide exact tabular and bidirectional inspection.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (16)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Flame graph and top table" subtitle="Folded stacks with the default split view. Click a frame for its menu, search above." route="/chart/flame-graph?variant=0" open="true" >}}
Folded stacks with the default split view. Click a frame for its menu, search above.

```dart
BuiFlameGraph(data: BuiProfile.fromFolded(cpuStacks))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Embedded" subtitle="Just the flame graph: no header, one pane." route="/chart/flame-graph?variant=1" >}}
Just the flame graph: no header, one pane.

```dart
BuiFlameGraph(data: profile, header: false, layout: BuiFlamePaneLayout.single(BuiFlamePane.flameGraph))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Colour by value" subtitle="Hotter frames are redder, relative to the current view." route="/chart/flame-graph?variant=2" >}}
Hotter frames are redder, relative to the current view.

```dart
BuiFlameGraph(data: profile, colorScheme: BuiFlameColors.byValue)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Right-aligned labels" subtitle="Function names stay readable on narrow frames." route="/chart/flame-graph?variant=3" >}}
Function names stay readable on narrow frames.

```dart
BuiFlameGraph(data: profile, textAlign: BuiFlameLabelAlign.right)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Time" subtitle="Nanosecond samples, shown in the top table as ns / µs / ms." route="/chart/flame-graph?variant=4" >}}
Nanosecond samples, shown in the top table as ns / µs / ms.

```dart
BuiFlameGraph(data: profile, unit: BuiFlameSampleUnit.nanoseconds, layout: BuiFlamePaneLayout.single(BuiFlamePane.topTable))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Custom value text" subtitle="Your own text for every value." route="/chart/flame-graph?variant=5" >}}
Your own text for every value.

```dart
BuiFlameGraph(data: profile, format: (v) => "${v.round()} samples")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Memory" subtitle="Byte samples, shown as KiB / MiB." route="/chart/flame-graph?variant=6" >}}
Byte samples, shown as KiB / MiB.

```dart
BuiFlameGraph(data: profile, unit: BuiFlameSampleUnit.bytes)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Diff" subtitle="Two profiles compared: red grew, green shrank." route="/chart/flame-graph?variant=7" >}}
Two profiles compared: red grew, green shrank.

```dart
BuiFlameGraph(data: BuiProfile.diff(before, after))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Diff, colour-blind" subtitle="The same diff in blue and red." route="/chart/flame-graph?variant=8" >}}
The same diff in blue and red.

```dart
BuiFlameGraph(data: BuiProfile.diff(before, after), colorScheme: BuiFlameColors.diffColorBlind)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Call tree" subtitle="Expandable tree with self and total, plus its own search." route="/chart/flame-graph?variant=9" >}}
Expandable tree with self and total, plus its own search.

```dart
BuiFlameGraph(data: profile, layout: BuiFlamePaneLayout.single(BuiFlamePane.callTree))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Top table and call tree" subtitle="Any two panes side by side." route="/chart/flame-graph?variant=10" >}}
Any two panes side by side.

```dart
BuiFlameGraph(data: profile, layout: BuiFlamePaneLayout.split(BuiFlamePane.topTable, BuiFlamePane.callTree))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Stacked panes" subtitle="Panes stacked vertically for tall layouts." route="/chart/flame-graph?variant=11" >}}
Panes stacked vertically for tall layouts.

```dart
BuiFlameGraph(data: profile, vertical: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="No collapsing" subtitle="Every frame on its own row, no grouped chains." route="/chart/flame-graph?variant=12" >}}
Every frame on its own row, no grouped chains.

```dart
BuiFlameGraph(data: profile, collapsing: false)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Custom actions" subtitle="Your own entry in the frame menu." route="/chart/flame-graph?variant=13" >}}
Your own entry in the frame menu.

```dart
BuiFlameGraph(data: profile, actions: [BuiFlameFrameAction(label: "Log to console", onRun: ...)])
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="15" title="Nested set rows" subtitle="Grafana's level / label / value / self format." route="/chart/flame-graph?variant=14" >}}
Grafana's level / label / value / self format.

```dart
BuiFlameGraph(data: BuiProfile.fromNestedSet(rows))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="16" title="Live profile" subtitle="A signal as data: the graph redraws when it changes." route="/chart/flame-graph?variant=15" >}}
A signal as data: the graph redraws when it changes.

```dart
BuiFlameGraph(listenableData: profileNotifier, keepFocusOnDataChange: true)
```
{{< /flutter-variant >}}

## API Reference (`BuiFlameGraph`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiProfile?` | `null` | Static hierarchical call-stack profile to render. |
| `listenableData` | `ValueListenable<BuiProfile>?` | `null` | Reactive profile source that updates the flame graph when notified. |
| `unit` | `BuiFlameSampleUnit` | `BuiFlameSampleUnit.count` | Measurement unit (`count`, `nanoseconds`, `bytes`, etc.) for sample totals. |
| `format` | `String Function(double value)?` | `null` | Optional custom formatter overriding [unit] for frame values and tooltips. |
| `decimals` | `int?` | `null` | Fixed decimal precision applied when formatting numeric sample values. |
| `layout` | `BuiFlamePaneLayout` | `BuiFlamePaneLayout.defaultSplit` | Pane layout selecting flame graph, top table, call tree, or split view. |
| `header` | `bool` | `true` | Shows the top toolbar with search, view toggles, and reset controls. |
| `colorScheme` | `BuiFlameColors?` | `null` | Coloring mode for stack frames (by package, value intensity, or diff). |
| `textAlign` | `BuiFlameLabelAlign` | `BuiFlameLabelAlign.left` | Alignment (`left` or `right`) of frame labels inside clipped bars. |
| `collapsing` | `bool` | `true` | Collapses long single-child chains into expandable summary groups. |
| `vertical` | `bool` | `false` | Renders the flame graph in vertical icicle orientation when `true`. |
| `keepFocusOnDataChange` | `bool` | `false` | Preserves the currently focused frame when [data] or [listenableData] updates. |
| `actions` | `List<BuiFlameFrameAction>` | `const <BuiFlameFrameAction>[]` | Custom context-menu actions displayed when right-clicking a frame bar. |
| `semanticLabel` | `String` | `'Flame Graph'` | Screen-reader label announced for the flame graph widget. |

## Design Guidance

### When to Use

- You need to find where a program spends CPU time, wall time, memory or allocations from stack samples.
- You want to compare two builds with a differential profile colouring relative regressions and speedups.
- The profile has hundreds of thousands of samples and needs interactive zoom into hot subtrees.
- A flat top table is not enough because you need to know who called the expensive function and what it called.

### When to Avoid

- You have measurements over time rather than stack samples — use Trend or Time Series.
- The hierarchy is a set of static categories with sizes — Icicle or Sunburst is a closer fit.
- The profile has very few samples (e.g. 40 samples), where widths mostly reflect sampling noise.

## Reading & Practical Tips

- Read width first: it is the share of the profile that includes a function and its callees. Height is depth, not cost.
- Look for wide boxes with nothing on top of them — that uncovered span is self time and usually the real hot spot.
- Click a frame to focus on it or open the Sandwich view to see all callers and callees across the profile.
- Width is not self time: check what sits above a wide frame before optimising it.
- Left-to-right sibling order is not a timeline — do not read chronological sequence into the horizontal axis.
- Construct BuiProfile once and pass it or wrap it in a ValueListenable rather than re-parsing folded text every build.

## Related Charts

- [Icicle](../../flow/icicle/): The same block layout hanging downward from root at top for non-stack hierarchies.
- [Sunburst](../../diagram/sunburst/): A radial hierarchy of sizes on concentric rings for shallow trees.
- [Traces](../../core/traces/): When you have individual timed requests across services on a real clock.

