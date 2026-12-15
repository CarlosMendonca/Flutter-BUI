---
title: "Ramachandran"
weight: 66
description: "The two backbone angles of every amino-acid residue, on one square that shows which folds are possible."
---

**Derived Chart · #66** · Family: [Science Charts](../) · Widget: `BuiRamachandran` · **10 runnable examples**

The two backbone angles of every amino-acid residue, on one square that shows which folds are possible.

{{< flutter-stage id="chart-stage" route="/chart/ramachandran?variant=0" height="460px" title="Ramachandran" subtitle="Backbone angles" >}}

## Overview

A protein is a chain, and a chain can only bend where it has joints. Along the backbone each residue has two joints that matter, rotations called phi and psi. Spin them freely and you would expect any pair of angles to be possible. They are not. Atoms get in each other's way, so most of the square from minus 180 to plus 180 degrees is off limits, and the allowed patches are the shapes that proteins are actually built from.

[G. N. Ramachandran](https://en.wikipedia.org/wiki/Ramachandran_plot) drew this in 1963 with his colleagues C. Ramakrishnan and V. Sasisekharan at the University of Madras, working out by hand and by hard-sphere geometry which angle pairs avoid steric clashes. The idea was to predict from geometry which regions should be full and which empty, and as measured structures piled up the map held.

That is why the plot is still the first sanity check on a structure. If a refined model has residues in the forbidden zones, either the protein is doing something interesting or someone has made a mistake, and statistically the second is much more likely.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Backbone angles" subtitle="α-helix, β-sheet and left-handed clusters." route="/chart/ramachandran?variant=0" open="true" >}}
α-helix, β-sheet and left-handed clusters.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Small points" subtitle="Smaller points for dense data." route="/chart/ramachandran?variant=1" >}}
Smaller points for dense data.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  pointSize: 2.5,
  color: Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="α-helix only" subtitle="A tight cluster near φ = −63°, ψ = −43°." route="/chart/ramachandran?variant=2" >}}
A tight cluster near φ = −63°, ψ = −43°.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(helixCluster),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  color: Color(0xFFD20F39),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="β-sheet only" subtitle="A looser cluster in the upper left." route="/chart/ramachandran?variant=3" >}}
A looser cluster in the upper left.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(sheetCluster),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  color: Color(0xFF1E66F5),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Left-handed helix" subtitle="A rare cluster on the positive φ side." route="/chart/ramachandran?variant=4" >}}
A rare cluster on the positive φ side.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(leftHandedCluster),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  pointSize: 5.0,
  color: Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Polyproline II" subtitle="Extended chains near φ = −75°, ψ = 145°." route="/chart/ramachandran?variant=5" >}}
Extended chains near φ = −75°, ψ = 145°.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(ppiiCluster),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  color: Color(0xFFFE640B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Disordered region" subtitle="Wide scatter with no preferred conformation." route="/chart/ramachandran?variant=6" >}}
Wide scatter with no preferred conformation.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(disordered),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  pointSize: 2.0,
  color: Color(0xFF7C7F93),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Large points" subtitle="Bigger points to emphasise the clusters." route="/chart/ramachandran?variant=7" >}}
Bigger points to emphasise the clusters.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  pointSize: 7.0,
  color: Color(0xFF40A02B),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip" subtitle="Tooltip hidden." route="/chart/ramachandran?variant=8" >}}
Tooltip hidden.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  tooltip: BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Compact" subtitle="A shorter chart in a custom colour." route="/chart/ramachandran?variant=9" >}}
A shorter chart in a custom colour.

```dart
BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.$1,
  psi: (r) => r.$2,
  pointSize: 3.0,
  color: Color(0xFFDF8E1D),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiRamachandran`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `phi` | `double Function(T row)` | *required* | Callback or accessor for phi. |
| `psi` | `double Function(T row)` | *required* | Callback or accessor for psi. |
| `color` | `Color?` | `null` | Configures color. |
| `pointSize` | `double` | `4.0` | Marker diameter in logical pixels. |
| `showContours` | `bool` | `true` | Controls whether show contours is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Ramachandran'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want a first quality check on a protein model, a crystal structure or a simulation snapshot: are the angles in plausible places?
- You want to show the secondary-structure content of a protein at a glance. A helical protein piles up in one patch, a beta-barrel in another.
- You are following a simulation and want to see which residues moved from one region to another.
- You teach structural biology and want students to see why helices and sheets exist.

### When to Avoid

- You need a verdict on every residue. The chart shows a cloud, not a list of violations. Use a validation tool for per-residue outliers.
- You are comparing proteins of very different sizes by eye. A small protein makes a sparse plot, and the shape means less.
- You want to separate glycine, proline and general residues. Draw one chart per class, since their allowed regions differ.
- Your angles are in radians. The axes are labelled in degrees and will show a tiny dot in the middle.

## Reading & Practical Tips

- Look for the three main clusters and name them: alpha helix on the left towards the bottom, beta sheet in the top left, left-handed region on the right.
- Notice the empty areas. They are not missing data but forbidden territory. A lone point in one is worth looking up.
- Check the edges. A cluster that appears to be cut at $\pm 180^{\circ}$ continues on the other side.
- Hover a point to read its exact angles, then trace it back to the residue in your own data.
- **Radians versus degrees.** The axes are fixed from minus 180 to plus 180 degrees. Convert before plotting.
- **Forgetting the wrap.** The left and right edges are the same angle, as are the top and bottom. A cluster that is sliced by the border is one cluster.
- **Mixing residue types.** Glycine and proline have different allowed regions from everything else. A single combined plot hides outliers of one type inside the permitted area of another.
- **Treating density as quality.** A beautiful Ramachandran plot is necessary, not sufficient. Models can be refined into the allowed regions while the structure is still wrong.

## Related Charts

- [XY Chart](../../core/xy-chart/): When you want a general scatter without the fixed angular axes.
- [Sequence Logo](../../diagram/sequence-logo/): When you want to see which amino acids occupy each position in an alignment.
- [Hodograph](../../science/hodograph/): When the angle is a direction in a flow and you want the path through successive values, not a cloud.

