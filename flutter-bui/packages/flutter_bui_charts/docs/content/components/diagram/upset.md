---
title: "UpSet"
weight: 42
description: "A bar chart of set intersections, with a dot matrix underneath saying which sets each bar belongs to."
---

**Derived Chart · #42** · Family: [Diagram Charts](../) · Widget: `BuiUpSet` · **10 runnable examples**

A bar chart of set intersections, with a dot matrix underneath saying which sets each bar belongs to.

{{< flutter-stage id="chart-stage" route="/chart/upset?variant=0" height="460px" title="UpSet" subtitle="Movie genres" >}}

## Overview

Put five circles in a Venn diagram and you get something a florist would be proud of and a statistician would send back. There are 31 ways to belong to some of five sets, the circles can only draw a handful of them well, and the labels end up wedged into slivers the width of a hair. The Venn diagram is a lovely idea that scales to about three.

[UpSet](https://upset.app/), introduced by Alexander Lex, Nils Gehlenborg and colleagues in a 2014 paper, throws out the circles and keeps the idea. Every combination of sets that actually occurs becomes a **column**. The bar on top says how many items are in exactly that combination. Under it, a column of dots says which sets those are: filled for yes, grey for no, a line joining the filled ones. It looks like a bar chart that is wearing a small spreadsheet, and it works far better than it sounds.

The result is that you can read off the biggest intersections in order, instead of squinting at overlapping lenses. The price is that it is a plot you have to be taught to read once. After that it is hard to go back.

Bars at the top are exact combinations, the dot matrix below shows which sets each one contains, and the bars on the left are set sizes. Use it when there are too many sets for a Venn diagram.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Movie genres" subtitle="Bars are exact combinations, the matrix shows which sets, and the left bars are set sizes." route="/chart/upset?variant=0" open="true" >}}
Bars are exact combinations, the matrix shows which sets, and the left bars are set sizes.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Top five" subtitle="max_intersections 5." route="/chart/upset?variant=1" >}}
max_intersections 5.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  maxIntersections: 5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="At least 100" subtitle="min_size drops small combinations." route="/chart/upset?variant=2" >}}
min_size drops small combinations.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  minSize: 100,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="From items" subtitle="Each row is one item; combinations are counted." route="/chart/upset?variant=3" >}}
Each row is one item; combinations are counted.

```dart
BuiUpSet<String>(
  data: BuiDataset.list(sessionPlatforms),
  sets: (s) => s,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Two sets" subtitle="Where a Venn diagram would also work." route="/chart/upset?variant=4" >}}
Where a Venn diagram would also work.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(const [('Read', 500), ('Write', 300), ('Read&Write', 220)]),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Co-mutations" subtitle="Genes mutated together." route="/chart/upset?variant=5" >}}
Genes mutated together.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(coMutations),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Comma separator" subtitle="Editors people use together." route="/chart/upset?variant=6" >}}
Editors people use together.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(editors),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  separator: ',',
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Skill overlap" subtitle="Seven combinations." route="/chart/upset?variant=7" >}}
Seven combinations.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(skills),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Eight sets" subtitle="UpSet scales where Venn diagrams cannot." route="/chart/upset?variant=8" >}}
UpSet scales where Venn diagrams cannot.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(eightSets),
  sets: (m) => m.$1,
  value: (m) => m.$2,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Compact" subtitle="A short chart." route="/chart/upset?variant=9" >}}
A short chart.

```dart
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.$1,
  value: (m) => m.$2,
  maxIntersections: 8,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiUpSet`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `sets` | `String Function(T row)` | *required* | Callback or accessor for sets. |
| `value` | `double Function(T row)?` | `null` | Callback or accessor for value. |
| `separator` | `String` | `'&'` | Configures separator. |
| `maxIntersections` | `int` | `20` | Configures max intersections. |
| `minSize` | `double` | `0.0` | Configures min size. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'UpSet chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have **four or more sets** and you want to know which combinations are common and which are rare.
- You care about exact sizes. Every bar has a number and a common baseline, so comparing 412 to 389 is something the eye can actually do.
- The data is genomic, survey, tag or feature-flag data, where items belong to many categories at once and the interesting question is which categories travel together.
- You want to see that most items belong to just one set (a very tall first few bars, then a long tail) or the opposite (a lot of items in many sets at once).

### When to Avoid

- You have two or three sets and the audience has never seen an UpSet plot. [Venn](../../diagram/venn/) answers the same question with no tutorial.
- Hundreds of combinations all matter. You will only see the top 20 by default and it is easy to make the picture worse by raising the limit.
- You need to see containment (every item in A is also in B). A [sunburst](../../diagram/sunburst/) or tree shows nesting better than dots do.

## Reading & Practical Tips

- Start at the top bars and read left to right: columns are sorted from the biggest combination to the smallest.
- For any bar, look straight down to the dots. The filled dots, joined by a line, are the sets whose intersection this bar counts, and nothing else.
- Use the bars on the left to see which sets are big. A big set whose members mostly sit in single-set columns is a set that stands on its own.
- Hover a column for the exact size and its share of all items. Hover a left bar for the full size of that set.
- **Exclusive versus total.** A column counts items in exactly that combination. If you add the "A and B" bar to the "A, B and C" bar you get the pairwise overlap, but no bar shows that on its own.
- **The 20-column default.** Combinations beyond `max_intersections` are not drawn, so the visible bars may not sum to the total. Raise the limit or filter with `min_size` deliberately.
- **Sets with the separator in the name.** `&` is the default separator, so a set called `R&D` is read as two sets. Pass `separator`.
- **Counting items versus counting rows.** With no `value`, each row counts as 1. If your rows are already aggregated (one row per combination with a count), pass the count as `value` or every bar will be 1.
- **Row order is not meaningful.** Sets appear in the order they were first seen in the data, not by size. If you want the biggest set on top, sort your input.

## Related Charts

- [Venn](../../diagram/venn/): For two or three sets, where overlapping circles are easier to read than dots.
- [Sankey Matrix](../../hybrid/sankey-matrix/): When you also want to show how each group splits across a second grouping, not just how groups overlap.
- [Mekko](../../diagram/mekko/): When groups are exclusive and you want their sizes and make-up in one picture.

