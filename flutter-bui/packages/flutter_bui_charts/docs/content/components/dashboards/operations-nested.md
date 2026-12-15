---
title: "Operations (Nested) Dashboard"
linkTitle: "Operations (Nested)"
weight: 4
description: "Deeply nested multi-region datacenter workspace combining time series, histograms, flame graphs, status history, heatmaps, gauges, and Catppuccin palette switching."
---

**Widget:** `BuiOperationsNestedDashboard` · **Registry ID:** `operations_nested`

Organizes 4 datacenter regions (`North`, `South`, `East`, `West`) into deeply nested, resizable multi-split Blender panels combining [Time Series](../../core/time-series/), [Histogram](../../core/histogram/), [Stat](../../core/stat/), [Flame Graph](../../core/flame-graph/), [Status History](../../core/status-history/), [Heatmap](../../core/heatmap/), [Gauge](../../core/gauge/), and [Bar Gauge](../../core/bar-gauge/) tiles, complete with region drill-down and a live Catppuccin Mocha/Latte palette toggle.

{{< flutter-preview route="/dashboard/operations-nested" height="560px" title="Operations (Nested) Dashboard" >}}
```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

Widget buildOperationsDashboard() {
  return const BuiOperationsNestedDashboard(seed: 0);
}
```
{{< /flutter-preview >}}

## API Reference (`BuiOperationsNestedDashboard`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `seed` | `int` | `0` | Deterministic PRNG seed controlling synthetic multi-region telemetry across all 4 clusters. |
| `specResolver` | `BuiChartSpecResolver?` | `null` | Optional resolver overriding chart specs looked up by slug inside nested workspace tiles. |
