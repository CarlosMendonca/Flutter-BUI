---
title: "Checkout Service Dashboard"
linkTitle: "Checkout Service"
weight: 1
description: "Multi-panel SRE observability workspace combining XY scatter, p95 time series, distributed traces, CPU flame graphs, disk bar gauges, and service node graphs."
---

**Widget:** `BuiCheckoutServiceDashboard` · **Registry ID:** `checkout_service`

Composes latency vs load ([XY Chart](../../core/xy-chart/)), p95 latency ([Time Series](../../core/time-series/)), distributed request spans ([Traces](../../core/traces/)), CPU profiles ([Flame Graph](../../core/flame-graph/)), disk utilization ([Bar Gauge](../../core/bar-gauge/)), and service dependencies ([Node Graph](../../core/node-graph/)) inside resizable, tabbed Blender workspace panels.

{{< flutter-preview route="/dashboard/checkout-service" height="540px" title="Checkout Service Dashboard" >}}
```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

Widget buildCheckoutDashboard() {
  return const BuiCheckoutServiceDashboard(seed: 0);
}
```
{{< /flutter-preview >}}

## API Reference (`BuiCheckoutServiceDashboard`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `seed` | `int` | `0` | Deterministic PRNG seed controlling synthetic telemetry generation and refresh ticks. |
| `specResolver` | `BuiChartSpecResolver?` | `null` | Optional resolver overriding chart specs looked up by slug inside dashboard panels. |
