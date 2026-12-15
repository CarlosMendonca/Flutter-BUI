---
title: "Traces"
weight: 14
description: "One request, drawn as nested bars across every service it touched."
---

**Derived Chart · #14** · Family: [Core Charts](../) · Widget: `BuiTraces` · **14 runnable examples**

One request, drawn as nested bars across every service it touched.

{{< flutter-stage id="chart-stage" route="/chart/traces?variant=0" height="460px" title="Traces" subtitle="Trace view" >}}

## Overview

A distributed trace waterfall records each unit of work across microservices as a timed span with parent causality, descending from Google Dapper, Zipkin, Jaeger, and OpenTelemetry.

Left tree column shows indented service and operation names; right timeline places span bars on a shared microsecond clock with critical-path highlights, overview minimap zoom, filter chips, and inline expandable span attribute/log/exception cards.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (14)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Trace view" subtitle="Header, minimap, filters and the span timeline. Click a span for its details." route="/chart/traces?variant=0" open="true" >}}
Header, minimap, filters and the span timeline. Click a span for its details.

```dart
BuiTraces(data: BuiTrace.fromSpans(checkoutSpans))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Embedded" subtitle="hideHeaderDetails keeps only the title above the timeline." route="/chart/traces?variant=1" >}}
hideHeaderDetails keeps only the title above the timeline.

```dart
BuiTraces(data: trace, hideHeaderDetails: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Errors only" subtitle="Preset filters: status = error, showing matches only." route="/chart/traces?variant=2" >}}
Preset filters: status = error, showing matches only.

```dart
BuiTraces(data: trace, filters: BuiSpanFilters().withTag("status", BuiSpanFilterOp.eq, "error").withMatchesOnly(true))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Critical path" subtitle="Only spans on the critical path match." route="/chart/traces?variant=3" >}}
Only spans on the critical path match.

```dart
BuiTraces(data: trace, filters: BuiSpanFilters().withCriticalPathOnly(true))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Search" subtitle="Free text plus a duration filter; step through matches with the arrows." route="/chart/traces?variant=4" >}}
Free text plus a duration filter; step through matches with the arrows.

```dart
BuiTraces(data: trace, filters: BuiSpanFilters().withText("redis postgres").withDuration(BuiSpanFilterOp.ge, "50ms"))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Focused span" subtitle="Opens and scrolls to a span by id." route="/chart/traces?variant=5" >}}
Opens and scrolls to a span by id.

```dart
BuiTraces(data: trace, focusedSpan: "payment-db")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Labels from a tag" subtitle="A tag instead of the duration next to each name, with a narrow name column." route="/chart/traces?variant=6" >}}
A tag instead of the duration next to each name, with a narrow name column.

```dart
BuiTraces(data: trace, hideHeaderDetails: true, barLabel: BuiSpanBarLabel.tag("db.system"), nameColumn: 0.3)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Share link and actions" subtitle="Your own buttons in the span details, plus a Share link." route="/chart/traces?variant=7" >}}
Your own buttons in the span details, plus a Share link.

```dart
BuiTraces(data: trace, shareLink: (t, s) => "https://traces.example.com/$t?span=$s", focusedSpan: "pay")
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="From Jaeger JSON" subtitle="BuiTrace.fromJaegerJson reads a Jaeger API response." route="/chart/traces?variant=8" >}}
BuiTrace.fromJaegerJson reads a Jaeger API response.

```dart
BuiTraces(data: BuiTrace.fromJaegerJson(jaegerJson))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="From OTLP JSON" subtitle="BuiTrace.fromOtlpJson reads OpenTelemetry's JSON export." route="/chart/traces?variant=9" >}}
BuiTrace.fromOtlpJson reads OpenTelemetry's JSON export.

```dart
BuiTraces(data: BuiTrace.fromOtlpJson(otlpJson))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="601 spans" subtitle="Only the visible rows are drawn." route="/chart/traces?variant=10" >}}
Only the visible rows are drawn.

```dart
BuiTraces(data: bigTrace601Spans)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="12" title="Live data" subtitle="A signal as data: the view updates when the trace changes." route="/chart/traces?variant=11" >}}
A signal as data: the view updates when the trace changes.

```dart
BuiTraces(listenableData: traceNotifier, hideHeaderDetails: true)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="13" title="Summary spans" subtitle="Aggregated spans from Grafana's adaptive traces." route="/chart/traces?variant=12" >}}
Aggregated spans from Grafana's adaptive traces.

```dart
BuiTraces(data: BuiTrace.fromSpans(summarySpans))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="14" title="Empty" subtitle="What an empty trace shows." route="/chart/traces?variant=13" >}}
What an empty trace shows.

```dart
BuiTraces(data: const BuiTrace.empty())
```
{{< /flutter-variant >}}

## API Reference (`BuiTraces`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiTrace?` | `null` | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `listenableData` | `ValueListenable<BuiTrace>?` | `null` | Configures listenable data. |
| `hideHeaderDetails` | `bool` | `false` | Controls whether hide header details is enabled. |
| `filters` | `BuiSpanFilters` | `const BuiSpanFilters()` | Configures filters. |
| `focusedSpan` | `String?` | `null` | Configures focused span. |
| `barLabel` | `BuiSpanBarLabel` | `const BuiSpanBarLabel.duration()` | Configures bar label. |
| `nameColumn` | `double` | `0.4` | Configures name column. |
| `shareLink` | `String Function(String traceId, String spanId)?` | `null` | Callback or accessor for share link. |
| `actions` | `List<BuiSpanAction>` | `const <BuiSpanAction>[]` | Configures actions. |
| `onSelectSpan` | `ValueChanged<BuiSelectedSpan>?` | `null` | Callback or accessor for on select span. |
| `semanticLabel` | `String` | `'Traces'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You are chasing latency across multiple services and need to see where time went in a specific request.
- You have Jaeger or OpenTelemetry OTLP JSON exports to inspect directly via BuiTrace.fromJaegerJson or fromOtlpJson.
- You want to separate active work from waiting using the backward-walk Critical Path highlight and filter.
- You are debugging distributed failures and want tags, events, process attributes, and stack traces in context.

### When to Avoid

- You want latency distributions across thousands of requests — use Histogram or Heatmap.
- You want aggregated service-to-service topology independent of one request — use Node Graph.
- You want in-process CPU sample breakdowns rather than timed RPC spans — use Flame Graph.

## Reading & Practical Tips

- Read the header for root operation, total duration, service/span counts, and the first-error alert banner.
- Scan bars top-to-bottom: staircase steps indicate sequential blocking calls; vertically aligned bars run in parallel.
- Toggle Critical Path to isolate spans whose speedup would directly shorten total end-to-end latency.
- Clock skew between hosts can make child spans appear slightly outside parent bounds.
- Spans with a start timestamp of 0 are ignored during trace construction.
- Drag horizontally on the overview minimap or timeline ruler to zoom into dense microsecond bursts.

## Related Charts

- [Node Graph](../../core/node-graph/): Shows the aggregated call topology and health of the whole system.
- [Flame Graph](../../core/flame-graph/): Shows sampled CPU/memory call stacks within a single process.
- [Gantt](../../flow/gantt/): Draws planned task schedules rather than recorded distributed spans.

