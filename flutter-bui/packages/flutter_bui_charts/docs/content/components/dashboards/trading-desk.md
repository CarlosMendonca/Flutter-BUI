---
title: "Trading Desk Dashboard"
linkTitle: "Trading Desk"
weight: 2
description: "Multi-panel market & portfolio workspace combining Candlestick, Heikin-Ashi, Renko, intraday P&L, waterfall attribution, sector honeycomb, and efficient frontier."
---

**Widget:** `BuiTradingDeskDashboard` · **Registry ID:** `trading_desk`

Composes OHLC price action ([Candlestick](../../core/candlestick/), [Heikin-Ashi](../../finance/heikin-ashi/), [Renko](../../finance/renko/)), intraday P&L ([Time Series](../../core/time-series/)), KPI tiles ([Stat](../../core/stat/), [Gauge](../../core/gauge/)), sector heat ([HoneyComb](../../diagram/honeycomb/)), P&L attribution ([Waterfall](../../category/waterfall/)), desk risk ([Spider](../../flow/spider/)), and Markowitz portfolio optimization ([Efficient Frontier](../../science/efficient-frontier/)).

{{< flutter-preview route="/dashboard/trading-desk" height="540px" title="Trading Desk Dashboard" >}}
```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

Widget buildTradingDeskDashboard() {
  return const BuiTradingDeskDashboard(seed: 0);
}
```
{{< /flutter-preview >}}

## API Reference (`BuiTradingDeskDashboard`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `seed` | `int` | `0` | Deterministic PRNG seed controlling market series and portfolio attribution data. |
| `specResolver` | `BuiChartSpecResolver?` | `null` | Optional resolver overriding chart specs looked up by slug inside dashboard panels. |
