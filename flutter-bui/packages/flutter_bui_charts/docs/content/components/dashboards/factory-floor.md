---
title: "Factory Floor Dashboard"
linkTitle: "Factory Floor"
weight: 3
description: "Industrial telemetry & quality control workspace combining machine timelines, furnace trends, Shewhart SPC, spindle oscilloscope, OEE gauge, Pareto, and energy Sankey."
---

**Widget:** `BuiFactoryFloorDashboard` · **Registry ID:** `factory_floor`

Composes machine states ([Status History](../../core/status-history/), [State Timeline](../../core/state-timeline/)), furnace and coolant telemetry ([Time Series](../../core/time-series/)), statistical process control ([Control Chart](../../quality/control-chart/)), spindle vibration ([Oscilloscope](../../science/oscilloscope/)), line OEE ([Gauge](../../core/gauge/)), shift yield ([Waffle](../../matrix/waffle/)), defect root causes ([Pareto](../../quality/pareto/)), and plant energy balance ([Sankey](../../flow/sankey/)).

{{< flutter-preview route="/dashboard/factory-floor" height="540px" title="Factory Floor Dashboard" >}}
```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

Widget buildFactoryFloorDashboard() {
  return const BuiFactoryFloorDashboard(seed: 0);
}
```
{{< /flutter-preview >}}

## API Reference (`BuiFactoryFloorDashboard`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `seed` | `int` | `0` | Deterministic PRNG seed controlling machine telemetry, defect counts, and SPC series. |
| `specResolver` | `BuiChartSpecResolver?` | `null` | Optional resolver overriding chart specs looked up by slug inside dashboard panels. |
