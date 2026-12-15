---
title: BuiMeter
weight: 6
description: "BuiMeter implements HTML5/BUI scalar threshold evaluation (meterRegion) over [min, max] using low, high, and optimum markers."
---

`BuiMeter` implements HTML5/BUI scalar threshold evaluation (`meterRegion`) over `[min, max]` using `low`, `high`, and `optimum` markers. Its fill bar automatically transitions between `optimalColor` (green), `suboptimalColor` (amber), and `criticalColor` (red).

## Blender Interaction Parity

- Supports both low-is-good gauges (CPU/VRAM/thermal with `optimum < low`) and high-is-good gauges (cache hit rate / battery with `optimum > high`).

## Variations

### Optimal / Suboptimal / Critical

Drag the VRAM slider across `low: 0.5` and `high: 0.8` thresholds to watch the gauge change color automatically.

{{< flutter-preview route="/buttons/bui-meter/thresholds" height="240px" title="BuiMeter — Optimal / Suboptimal / Critical" mode="auto" >}}
```dart
BuiMeter(
  value: vram,
  low: 0.5,
  high: 0.8,
  optimum: 0.2,
  text: 'VRAM ${(16 * vram).toStringAsFixed(1)} / 16 GB',
);
```
{{< /flutter-preview >}}

### High-Optimum Telemetry Gauge

Place `optimum` above `high` so higher percentages render green and low reserves alert red.

{{< flutter-preview route="/buttons/bui-meter/high-optimum" height="220px" title="BuiMeter — High-Optimum Telemetry Gauge" mode="click" >}}
```dart
const BuiMeter(
  value: 94,
  min: 0,
  max: 100,
  low: 40,
  high: 75,
  optimum: 95,
  text: 'Cache Hit Rate: 94%',
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `double` | **required** | Current measured scalar value. |
| `min` | `double` | `0.0` | Lower bound of the gauge scale. |
| `max` | `double` | `1.0` | Upper bound of the gauge scale. |
| `low` | `double?` | `null` | Lower threshold dividing gauge regions. |
| `high` | `double?` | `null` | Upper threshold dividing gauge regions. |
| `optimum` | `double?` | `null` | Ideal target value determining which side of `low`/`high` is optimal. |
| `text` | `String?` | `null` | Optional centered readout label. |
