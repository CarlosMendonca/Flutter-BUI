---
title: "Circos"
weight: 50
description: "Segments laid out end to end on a circle, with histogram tracks inside and ribbons linking positions on them."
---

**Derived Chart · #50** · Family: [Diagram Charts](../) · Widget: `BuiCircos` · **10 runnable examples**

Segments laid out end to end on a circle, with histogram tracks inside and ribbons linking positions on them.

{{< flutter-stage id="chart-stage" route="/chart/circos?variant=0" height="460px" title="Circos" subtitle="Genome view" >}}

## Overview

A genome is a very long string cut into 23 pieces, and the interesting questions are all about relationships between places on those pieces. Which region on chromosome 3 has been swapped with one on chromosome 12? Where are the mutations dense? A linear plot of one chromosome cannot show that, and 23 linear plots cannot show relationships between them.

Circos, described by Martin Krzywinski and colleagues in a 2009 paper in Genome Research, solved it by putting all the chromosomes on one circle. Place each segment as an arc, with its length proportional to its size. Draw tracks of numbers inside it. Then connect positions with ribbons that cut through the middle. The picture is dense, and it is also the one genomics figure that people outside genomics recognise on sight.

The layout has since left biology. Anything with long segments and positions along them fits: modules of a codebase, a year cut into months with events linked across it, or the 23 offices of a company that sometimes email each other. If your data is segments, tracks and links, this is the chart.

Segments form the outer ring. Each track is a ring of bars scaled to its own maximum, outermost first. Links with zero-width ranges draw as curves, sized by weight; links over ranges draw as ribbons. Everything has a tooltip.

Zoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Genome view" subtitle="Twelve chromosomes, two value tracks and links between regions; hover anything." route="/chart/circos?variant=0" open="true" >}}
Twelve chromosomes, two value tracks and links between regions; hover anything.

```dart
BuiCircos(
  segments: chromosomes(12),
  tracks: [track1, track2],
  links: genomeLinks,
  ticks: 50.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Segments only" subtitle="The outer ring with ticks every 25 units." route="/chart/circos?variant=1" >}}
The outer ring with ticks every 25 units.

```dart
BuiCircos(
  segments: chromosomes(8),
  ticks: 25.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Point links" subtitle="Zero-width links become curves." route="/chart/circos?variant=2" >}}
Zero-width links become curves.

```dart
BuiCircos(
  segments: chromosomes(10),
  links: pointLinks,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Wide ribbons" subtitle="Links that cover ranges become ribbons." route="/chart/circos?variant=3" >}}
Links that cover ranges become ribbons.

```dart
BuiCircos(
  segments: chromosomes(6),
  links: wideLinks,
  linkOpacity: 0.4,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Three tracks" subtitle="Bar tracks without links." route="/chart/circos?variant=4" >}}
Bar tracks without links.

```dart
BuiCircos(
  segments: chromosomes(10),
  tracks: [track1, track2, track3],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Wide gaps" subtitle="gap 10°." route="/chart/circos?variant=5" >}}
gap 10°.

```dart
BuiCircos(
  segments: chromosomes(5),
  links: links,
  gap: 10.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Messages between teams" subtitle="Any segments, not only genomes." route="/chart/circos?variant=6" >}}
Any segments, not only genomes.

```dart
BuiCircos(
  segments: const [('Sales', 120), ('Support', 80), ('Product', 100), ('Ops', 60)],
  links: messageLinks,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="One track" subtitle="Sixteen segments with a 1° gap." route="/chart/circos?variant=7" >}}
Sixteen segments with a 1° gap.

```dart
BuiCircos(
  segments: chromosomes(16),
  tracks: [track],
  links: pointLinks,
  gap: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Dense links" subtitle="120 faint links." route="/chart/circos?variant=8" >}}
120 faint links.

```dart
BuiCircos(
  segments: chromosomes(22),
  links: denseLinks,
  linkOpacity: 0.25,
  gap: 0.8,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Small" subtitle="Labels and rings shrink to fit." route="/chart/circos?variant=9" >}}
Labels and rings shrink to fit.

```dart
BuiCircos(
  segments: chromosomes(6),
  links: smallLinks,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiCircos`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `segments` | `List<(String, double)>` | *required* | Configures segments. |
| `links` | `List<BuiCircosLink>` | `const <BuiCircosLink>[]` | Directed or weighted connections linking nodes or groups. |
| `tracks` | `List<List<BuiCircosBin>>` | `const <List<BuiCircosBin>>[]` | Configures tracks. |
| `gap` | `double` | `2.0` | Configures gap. |
| `ticks` | `double?` | `null` | Configures ticks. |
| `linkOpacity` | `double` | `0.55` | Configures link opacity. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheel` | Camera wheel and marquee drag-zoom interaction mode. |
| `semanticLabel` | `String` | `'Circos chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have **long segments with positions on them**, and the relationships between positions on different segments are the point: [translocations](https://en.wikipedia.org/wiki/Chromosomal_translocation), gene fusions, module dependencies, cross-references.
- You want a quantity along each segment (density, coverage, error rate) next to the links that connect them. The tracks give you that in the same picture.
- There are a handful to a few dozen segments and up to a few hundred links.
- You want one figure that says the data is rich. It does that more convincingly than any other chart here, which is a mixed blessing.

### When to Avoid

- You just have flows between groups and no positions on them. [Chord diagram](../../diagram/chord-diagram/) is simpler.
- You have thousands of links. They will turn the middle into a solid disc. Filter to the significant ones or lower `link_opacity`.
- You need to compare values between tracks. Each track scales to its own maximum, so the heights are not comparable across tracks. A table or a [heatmap](../../core/heatmap/) can say it better.
- Your segments are of very different lengths and the short ones matter. A segment 1% of the total is 3.6 degrees wide, and its links and bins will be very narrow.

## Reading & Practical Tips

- The outer ring is the segments. Arc length is segment length, and ticks give the scale.
- The rings inside are the tracks. Within a ring, compare heights along the circle. Do not compare one ring's height with another's.
- The ribbons in the middle are the links. A wide ribbon is a long range. Its colour is the segment it starts from.
- Hover a segment for its length, a bin for its range and value, and a ribbon for both ends and its weight.
- **Each track has its own scale.** The tallest bin in each track fills its ring. Never compare heights between tracks, and add the units to the caption.
- **Link ends must stay on their segments.** Positions are in the segment's unit. A position beyond the segment length draws past the end of its arc.
- **Segment indices.** Links and bins refer to segments by their index in the `segments` list, so reordering the list changes what they point to.
- **Overlapping ribbons hide each other.** With many links the centre saturates. Lower `link_opacity`, filter by weight or sort so important links draw last.
- **Small segments are hard to see.** A short segment gets a short arc, and a label that does not fit may overlap its neighbour.

## Related Charts

- [Chord Diagram](../../diagram/chord-diagram/): When links join whole groups and there are no positions on them.
- [Arc Diagram](../../diagram/arc-diagram/): When you have positions on a single line and want links drawn as arcs above it.
- [Sequence Logo](../../diagram/sequence-logo/): When the data is aligned sequences and you want to see which letters are conserved at each position.

