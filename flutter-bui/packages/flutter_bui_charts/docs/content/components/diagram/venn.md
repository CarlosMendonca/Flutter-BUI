---
title: "Venn"
weight: 41
description: "Overlapping circles whose areas and overlaps are sized to the number of items in each set."
---

**Derived Chart · #41** · Family: [Diagram Charts](../) · Widget: `BuiVenn` · **10 runnable examples**

Overlapping circles whose areas and overlaps are sized to the number of items in each set.

{{< flutter-stage id="chart-stage" route="/chart/venn?variant=0" height="460px" title="Venn" subtitle="Two sets" >}}

## Overview

Every team has a meeting where somebody draws two circles on a whiteboard and says "so, who are we building this for?" The circles are never to scale. The overlap is wherever the marker happened to land. And yet everybody nods, because a Venn diagram is the only chart that has been understood by every adult since roughly the invention of the whiteboard.

John Venn published his version in 1880, in a paper about representing logical propositions diagrammatically, and was gracious enough to call the circles "Eulerian" in honour of the man who got there first. The classic textbook picture is a logic device: every possible combination gets a region whether or not anything lives there. This chart does something different. It is an **[area-proportional Euler diagram](https://en.wikipedia.org/wiki/Euler_diagram)**: each circle is sized to the number of items in its set, and each pair is pushed together or apart until the overlap is the right size.

That is a harder trick than it sounds, and it is why you should be a little suspicious of any Venn diagram that looks too tidy. With two sets the picture can be exact. With three it is a good approximation. With four, nature declines to cooperate, and you want a different chart.

Rows with the same combination add up. Circle areas follow the set sizes, and each pair is placed so its overlap area matches the shared count. Up to three sets are exact where circles allow; more sets are placed as close as possible. Each region shows the count of items in exactly that combination.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Two sets" subtitle="Circle areas follow set sizes and the overlap follows the shared count." route="/chart/venn?variant=0" open="true" >}}
Circle areas follow set sizes and the overlap follows the shared count.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('Python', 420),
    ('Rust', 180),
    ('Python&Rust', 90),
  ]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Three channels" subtitle="Every region shows its exclusive count." route="/chart/venn?variant=1" >}}
Every region shows its exclusive count.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('Email', 300), ('Push', 200), ('SMS', 120),
    ('Email&Push', 80), ('Email&SMS', 40), ('Push&SMS', 30),
    ('Email&Push&SMS', 15),
  ]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="No overlap" subtitle="Sets with nothing in common sit apart." route="/chart/venn?variant=2" >}}
Sets with nothing in common sit apart.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Cats', 120), ('Dogs', 160)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="A subset" subtitle="One set inside another." route="/chart/venn?variant=3" >}}
One set inside another.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Mammals', 400), ('Mammals&Primates', 60)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="From items" subtitle="Without value each row counts once." route="/chart/venn?variant=4" >}}
Without value each row counts once.

```dart
BuiVenn<String>(
  data: BuiDataset.list(const ['A', 'A', 'A&B', 'B', 'B&C', 'C', 'C', 'A&B&C']),
  sets: (s) => s,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Comma separator" subtitle="separator &quot;,&quot;." route="/chart/venn?variant=5" >}}
separator ",".

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('iOS', 50), ('Android', 70), ('iOS, Android', 25)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  separator: ',',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Stronger fill" subtitle="fill_opacity 0.55." route="/chart/venn?variant=6" >}}
fill_opacity 0.55.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Read', 500), ('Write', 300), ('Read&Write', 220)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  fillOpacity: 0.55,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="With a legend" subtitle="Click a set to hide it." route="/chart/venn?variant=7" >}}
Click a set to hide it.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(members),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  legend: const BuiLegendConfig.list(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Four sets" subtitle="Placed as close to the overlaps as circles allow." route="/chart/venn?variant=8" >}}
Placed as close to the overlaps as circles allow.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('A', 50), ('B', 40), ('C', 30), ('D', 25),
    ('A&B', 12), ('B&C', 10), ('C&D', 8), ('A&D', 6),
  ]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Equal sets" subtitle="Two equal circles." route="/chart/venn?variant=9" >}}
Two equal circles.

```dart
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Left', 100), ('Right', 100), ('Left&Right', 50)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiVenn`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `sets` | `String Function(T row)` | *required* | Callback or accessor for sets. |
| `value` | `double Function(T row)?` | `null` | Callback or accessor for value. |
| `separator` | `String` | `'&'` | Configures separator. |
| `fillOpacity` | `double` | `0.25` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `fourEllipseMode` | `bool` | `false` | Controls whether four ellipse mode is enabled. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Venn chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have **two or three sets** and the question is how much they overlap: customers on two plans, papers tagged with three topics, users on web, iOS and Android.
- The overlap is the story. When a reader should feel that two groups are mostly the same people, a big shared lens says it faster than a table.
- You want a picture for a non-specialist audience. Nobody needs a legend for a Venn diagram, and nobody has ever been confused about what intersection means after seeing one.

### When to Avoid

- You have four or more sets. Circles cannot represent every combination of four sets with correct areas, so the picture starts to lie. Use [UpSet](../../diagram/upset/) instead.
- You need exact numbers for every combination, including the smallest. A tiny region gets a tiny label or none, and a table or UpSet bar will not hide it.
- The sets are nested (every X is a Y). Circles inside circles work but you are then drawing a hierarchy, and a [sunburst](../../diagram/sunburst/) or a plain bar chart will serve better.

## Reading & Practical Tips

- Compare circle areas first, not diameters. A circle with twice the radius holds four times as many items.
- Each number inside a region is the count of items that belong to exactly those sets, nothing more, so the numbers across the whole diagram add up to the total.
- A large overlap relative to the smaller circle means the smaller set is nearly a subset of the larger one.
- Hover a circle to see its full size (including the shared parts), how many items belong to that set alone, and its share of everything. Click a legend entry to hide a set.
- **Three circles, three overlaps, one triple region.** With three sets, the pairwise distances are matched but the centre region is whatever the geometry gives, and it can be larger or smaller than your data suggests. Trust the number printed in it, not the area.
- **Counts include the shared items.** The size of a set is its whole circle. If you wanted only the exclusive part, that is the "only this set" row in the tooltip.
- **Tiny regions lose their labels.** A region with a handful of items out of thousands is a few pixels wide. If it matters, say so in the caption or show it in an UpSet.
- **Set names containing the separator.** The default separator is `&`, so a set called `R&D` will be split in two. Pass a different `separator`.
- **Nothing counts as zero.** Rows with a value of zero or less, or an empty set list, are ignored. They are not drawn as empty circles.

## Related Charts

- [UpSet](../../diagram/upset/): For four or more sets, or whenever you need exact sizes for every combination.
- [Mekko](../../diagram/mekko/): When the question is how big each group is and what it is made of, rather than how groups overlap.
- [Sunburst](../../diagram/sunburst/): When one set contains another and the nesting is the point.

