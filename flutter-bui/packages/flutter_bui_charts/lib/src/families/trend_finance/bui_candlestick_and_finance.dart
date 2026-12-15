// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/core.dart';
import 'bui_trend_engine.dart';
import 'bui_trend_options.dart';

const List<(BuiTrendCandlePart, String, List<String>)> _kCandleAliases =
    <(BuiTrendCandlePart, String, List<String>)>[
      (BuiTrendCandlePart.open, 'Open', <String>['open', 'o']),
      (BuiTrendCandlePart.high, 'High', <String>['high', 'h', 'max']),
      (BuiTrendCandlePart.low, 'Low', <String>['low', 'l', 'min']),
      (BuiTrendCandlePart.close, 'Close', <String>['close', 'c']),
      (BuiTrendCandlePart.volume, 'Volume', <String>['volume', 'v']),
    ];

BuiInternalTrendField<T>? _buildCandlePartField<T>({
  required BuiTrendCandlePart part,
  required double Function(T row) y,
  required BuiCandleMode mode,
  required Color tint,
}) {
  final wanted = switch (part) {
    BuiTrendCandlePart.high || BuiTrendCandlePart.low => mode.showsPrice,
    BuiTrendCandlePart.volume => mode.showsVolume,
    BuiTrendCandlePart.open || BuiTrendCandlePart.close => true,
  };
  if (!wanted) return null;
  final name = _kCandleAliases.firstWhere((e) => e.$1 == part).$2;
  return BuiInternalTrendField<T>(
    name: name,
    y: y,
    color: tint,
    yAxis: (part == BuiTrendCandlePart.volume && mode.showsPrice)
        ? const BuiAxisConfig(placement: BuiAxisPlacement.hidden)
        : null,
    style: const BuiResolvedTrendStyle(hideFrom: BuiHideFrom.quietLegend),
    part: part,
  );
}

/// Rounds positive [value] to two significant figures (`round_size` in `finance.rs`).
double buiFinanceRoundSize(double value) {
  if (value <= 0.0 || !value.isFinite) return 1.0;
  final power = math
      .pow(10.0, (math.log(value) / math.ln10).floorToDouble() - 1.0)
      .toDouble();
  return (value / power).roundToDouble() * power;
}

/// Computes default Renko / Point-and-Figure box size (`1/25` of range, rounded to 2 sig figs).
double buiFinanceDefaultBoxSize(Iterable<double> closes) {
  var minV = double.infinity;
  var maxV = double.negativeInfinity;
  for (final v in closes) {
    if (!v.isFinite) continue;
    if (v < minV) minV = v;
    if (v > maxV) maxV = v;
  }
  if (!minV.isFinite || !maxV.isFinite) return 1.0;
  return buiFinanceRoundSize((maxV - minV) / 25.0);
}

/// Base chart `#3`: `<Candlestick>` (`BuiCandlestick`) — OHLC candles or bars
/// with optional split volume pane, `OpenClose` vs `CloseClose` hollow-up
/// coloring, frame auto-detection, moving-average overlays, annotations, and
/// X drag-zoom (`addons/bui-charts/src/candlestick/mod.rs`).
class BuiCandlestick<T> extends StatelessWidget {
  /// Creates an OHLC candlestick or bar chart with optional volume pane and overlays.
  const BuiCandlestick({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.open,
    this.high,
    this.low,
    this.close,
    this.volume,
    this.mode = BuiCandleMode.candlesVolume,
    this.candleStyle = BuiCandleStyle.candles,
    this.colorStrategy = BuiCandleColorStrategy.openClose,
    this.up,
    this.down,
    this.flat,
    this.includeAllFields = false,
    this.overlays = const <BuiTrendSeriesSpec<Never>>[],
    this.xAxis,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.annotations = const <BuiTrendAnnotation>[],
    this.orientation = BuiTrendOrientation.auto,
    this.timezones = const <int>[],
    this.keyboard = true,
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Candlestick chart',
  });

  /// Dataset supplying OHLC(V) rows or columnar `BuiDataFrame` fields.
  final BuiDataset<T> data;

  /// Accessor returning the epoch-ms or ordered X position for each bar.
  final double Function(T row)? x;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Accessor returning the period opening price.
  final double Function(T row)? open;

  /// Accessor returning the period high price.
  final double Function(T row)? high;

  /// Accessor returning the period low price.
  final double Function(T row)? low;

  /// Accessor returning the period closing price.
  final double Function(T row)? close;

  /// Optional accessor returning traded volume for the lower volume pane.
  final double Function(T row)? volume;

  /// Pane visibility mode (`candles`, `volume`, or `candlesVolume`).
  final BuiCandleMode mode;

  /// Glyph rendering style (`candles` vs OHLC `ohlcBars`).
  final BuiCandleStyle candleStyle;

  /// Coloring rule (`openClose` solid bodies vs `closeClose` hollow-up bodies).
  final BuiCandleColorStrategy colorStrategy;

  /// Color override for bullish (rising) candles; defaults to theme `good`.
  final Color? up;

  /// Color override for bearish (falling) candles; defaults to theme `bad`.
  final Color? down;

  /// Color override for unchanged candles; defaults to theme `neutral`.
  final Color? flat;

  /// Plots non-OHLC numeric frame columns as extra overlay lines when `true`.
  final bool includeAllFields;

  /// Additional trend series (such as moving averages) drawn over the price pane.
  final List<BuiTrendSeriesSpec<T>> overlays;

  /// Optional horizontal time or numeric X-axis configuration.
  final BuiAxisConfig? xAxis;

  /// Vertical price Y-axis configuration.
  final BuiAxisConfig yAxis;

  /// Interactive legend configuration.
  final BuiLegendConfig legend;

  /// Hover tooltip configuration (defaults to multi-row OHLC readout).
  final BuiTooltipConfig tooltip;

  /// Vertical marker lines and shaded event bands overlaid on the chart.
  final List<BuiTrendAnnotation> annotations;

  /// Chart orientation (`auto`, `horizontal`, or `vertical`).
  final BuiTrendOrientation orientation;

  /// Additional UTC offset rows (in minutes) rendered beneath the time X axis.
  final List<int> timezones;

  /// Enables `ArrowLeft`/`ArrowRight` keyboard stepping across candles.
  final bool keyboard;

  /// Callback invoked when the user drags a zoom/selection range.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the candlestick chart.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final tint = flat ?? colors.neutral;
    final look = BuiInternalCandleLook(
      mode: mode,
      style: candleStyle,
      strategy: colorStrategy,
      up: up ?? colors.good,
      down: down ?? colors.bad,
      flat: tint,
    );

    final fields = <BuiInternalTrendField<T>>[];
    final explicitParts = <(BuiTrendCandlePart, double Function(T row)?)>[
      (BuiTrendCandlePart.open, open),
      (BuiTrendCandlePart.high, high),
      (BuiTrendCandlePart.low, low),
      (BuiTrendCandlePart.close, close),
      (BuiTrendCandlePart.volume, volume),
    ];
    for (final entry in explicitParts) {
      if (entry.$2 != null) {
        final built = _buildCandlePartField<T>(
          part: entry.$1,
          y: entry.$2!,
          mode: mode,
          tint: tint,
        );
        if (built != null) fields.add(built);
      }
    }

    var effX = x;
    final schema = data.frameSchema;
    if (schema != null && schema.names.isNotEmpty) {
      final xIdx = (xField != null ? schema.indexOfField(xField!) : null) ?? 0;
      effX ??= (T row) {
        final r = row as List<double>;
        return xIdx < r.length ? r[xIdx] : double.nan;
      };
      if (fields.isEmpty) {
        final used = <int>{xIdx};
        for (final aliasSpec in _kCandleAliases) {
          int? foundIdx;
          for (var c = 0; c < schema.names.length; c++) {
            final lower = schema.names[c].toLowerCase();
            if (aliasSpec.$3.contains(lower)) {
              foundIdx = c;
              break;
            }
          }
          if (foundIdx != null) {
            final col = foundIdx;
            final built = _buildCandlePartField<T>(
              part: aliasSpec.$1,
              y: (T row) {
                final r = row as List<double>;
                return col < r.length ? r[col] : double.nan;
              },
              mode: mode,
              tint: tint,
            );
            if (built != null) {
              used.add(col);
              fields.add(built);
            }
          }
        }
        if (includeAllFields) {
          for (var c = 0; c < schema.names.length; c++) {
            if (used.contains(c)) continue;
            final col = c;
            fields.add(
              BuiInternalTrendField<T>(
                name: schema.names[col],
                y: (T row) {
                  final r = row as List<double>;
                  return col < r.length ? r[col] : double.nan;
                },
                style: const BuiResolvedTrendStyle(),
              ),
            );
          }
        }
      }
    }

    const overlayDefaults = BuiResolvedTrendStyle();
    for (final ov in overlays) {
      fields.add(
        BuiInternalTrendField<T>(
          y: ov.y,
          name: ov.name,
          color: ov.color,
          yAxis: ov.yAxis,
          thresholds: ov.thresholds,
          scheme: ov.scheme,
          style: BuiResolvedTrendStyle.merge(ov, overlayDefaults),
        ),
      );
    }

    var resolvedXAxis = xAxis ?? BuiAxisConfig.time();
    if (timezones.isNotEmpty) {
      resolvedXAxis = resolvedXAxis.copyWith(utcOffsetMinutes: timezones.first);
    }

    return BuiTrendEngineWidget<T>(
      data: data,
      x: effX,
      fields: fields,
      xAxis: resolvedXAxis,
      yAxis: yAxis,
      candles: look,
      annotations: annotations,
      vertical: orientation == BuiTrendOrientation.vertical,
      timezones: timezones,
      keyboard: keyboard,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// Derived chart `#16`: `<HeikinAshi>` (`BuiHeikinAshi`) — exponentially
/// smoothed OHLC candles (`haClose = (O+H+L+C)/4`, `haOpen_t = (haOpen_{t-1}+haClose_{t-1})/2`)
/// ported 1:1 from `addons/bui-charts/src/derived/finance.rs`.
class BuiHeikinAshi<T> extends StatelessWidget {
  const BuiHeikinAshi({
    super.key,
    required this.data,
    required this.x,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.volume,
    this.mode,
    this.candleStyle = BuiCandleStyle.candles,
    this.up,
    this.down,
    this.xAxis,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Heikin-Ashi chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final double Function(T row) open;
  final double Function(T row) high;
  final double Function(T row) low;
  final double Function(T row) close;
  final double Function(T row)? volume;
  final BuiCandleMode? mode;
  final BuiCandleStyle candleStyle;
  final Color? up;
  final Color? down;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes `[x, haOpen, haHigh, haLow, haClose, volume]` rows (`heikin_ashi` in `finance.rs`).
  static List<List<double>> computeRows<T>({
    required List<T> rows,
    required double Function(T row) x,
    required double Function(T row) open,
    required double Function(T row) high,
    required double Function(T row) low,
    required double Function(T row) close,
    double Function(T row)? volume,
  }) {
    (double, double)? prev;
    final out = <List<double>>[];
    for (final item in rows) {
      final o = open(item);
      final h = high(item);
      final l = low(item);
      final c = close(item);
      final nextClose = (o + h + l + c) * 0.25;
      final nextOpen = prev == null ? (o + c) * 0.5 : (prev.$1 + prev.$2) * 0.5;
      prev = (nextOpen, nextClose);
      out.add(<double>[
        x(item),
        nextOpen,
        math.max(h, math.max(nextOpen, nextClose)),
        math.min(l, math.min(nextOpen, nextClose)),
        nextClose,
        volume != null ? volume(item) : double.nan,
      ]);
    }
    return out;
  }

  Widget _buildChart(BuildContext context, List<T> rows) {
    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final effMode = volume != null
        ? (mode ?? BuiCandleMode.candlesVolume)
        : BuiCandleMode.candles;
    final tint = colors.neutral;
    final look = BuiInternalCandleLook(
      mode: effMode,
      style: candleStyle,
      strategy: BuiCandleColorStrategy.openClose,
      up: up ?? colors.good,
      down: down ?? colors.bad,
      flat: tint,
    );

    final haRows = computeRows<T>(
      rows: rows,
      x: x,
      open: open,
      high: high,
      low: low,
      close: close,
      volume: volume,
    );

    final partSpecs = <(BuiTrendCandlePart, int)>[
      (BuiTrendCandlePart.open, 1),
      (BuiTrendCandlePart.high, 2),
      (BuiTrendCandlePart.low, 3),
      (BuiTrendCandlePart.close, 4),
      if (volume != null) (BuiTrendCandlePart.volume, 5),
    ];
    final fields = <BuiInternalTrendField<List<double>>>[];
    for (final ps in partSpecs) {
      final built = _buildCandlePartField<List<double>>(
        part: ps.$1,
        y: (List<double> r) => r[ps.$2],
        mode: effMode,
        tint: tint,
      );
      if (built != null) fields.add(built);
    }

    return BuiTrendEngineWidget<List<double>>(
      data: BuiDataset<List<double>>.list(haRows),
      x: (List<double> r) => r[0],
      fields: fields,
      xAxis: xAxis ?? BuiAxisConfig.time(),
      yAxis: yAxis,
      candles: look,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildChart(context, data.rows),
      );
    }
    return _buildChart(context, data.rows);
  }
}

/// Derived chart `#17`: `<Renko>` (`BuiRenko`) — fixed-price staircase bricks
/// ignoring time (`renko` in `addons/bui-charts/src/derived/finance.rs`).
class BuiRenko<T> extends StatelessWidget {
  const BuiRenko({
    super.key,
    required this.data,
    required this.close,
    this.boxSize,
    this.up,
    this.down,
    this.yAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Renko chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) close;
  final double? boxSize;
  final Color? up;
  final Color? down;
  final BuiAxisConfig yAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes `(fromPrice, toPrice)` bricks (`renko_bricks` in `finance.rs`).
  static List<(double, double)> renkoBricks(List<double> closes, double size) {
    final bricks = <(double, double)>[];
    if (size <= 0.0 || !size.isFinite) return bricks;
    final start = closes.where((v) => v.isFinite).firstOrNull;
    if (start == null) return bricks;

    final base = (start / size).floorToDouble() * size;
    var low = base;
    var high = base + size;
    for (final price in closes) {
      if (!price.isFinite) continue;
      while (price >= high + size - 1e-12) {
        bricks.add((high, high + size));
        low = high;
        high += size;
      }
      while (price <= low - size + 1e-12) {
        bricks.add((low, low - size));
        high = low;
        low -= size;
      }
    }
    return bricks;
  }

  Widget _buildChart(BuildContext context, List<T> rows) {
    final closes = <double>[for (final r in rows) close(r)];
    final size = (boxSize != null && boxSize! > 0.0)
        ? boxSize!
        : buiFinanceDefaultBoxSize(closes);
    final bricks = renkoBricks(closes, size);
    if (bricks.isEmpty) {
      return const BuiChartEmptyState();
    }

    final brickRows = <List<double>>[
      for (var i = 0; i < bricks.length; i++)
        <double>[
          i.toDouble(),
          bricks[i].$1,
          math.max(bricks[i].$1, bricks[i].$2),
          math.min(bricks[i].$1, bricks[i].$2),
          bricks[i].$2,
        ],
    ];

    final colors = BuiChartTheme.of(context).colors;
    final tint = colors.neutral;
    final look = BuiInternalCandleLook(
      mode: BuiCandleMode.candles,
      style: BuiCandleStyle.candles,
      strategy: BuiCandleColorStrategy.openClose,
      up: up ?? colors.good,
      down: down ?? colors.bad,
      flat: tint,
    );

    final fields = <BuiInternalTrendField<List<double>>>[
      for (final ps in const <(BuiTrendCandlePart, int)>[
        (BuiTrendCandlePart.open, 1),
        (BuiTrendCandlePart.high, 2),
        (BuiTrendCandlePart.low, 3),
        (BuiTrendCandlePart.close, 4),
      ])
        _buildCandlePartField<List<double>>(
          part: ps.$1,
          y: (List<double> r) => r[ps.$2],
          mode: BuiCandleMode.candles,
          tint: tint,
        )!,
    ];

    return BuiTrendEngineWidget<List<double>>(
      data: BuiDataset<List<double>>.list(brickRows),
      x: (List<double> r) => r[0],
      fields: fields,
      xAxis: const BuiAxisConfig(decimals: 0, label: 'Brick'),
      yAxis: yAxis,
      candles: look,
      legend: const BuiLegendConfig.hidden(),
      tooltip: tooltip,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildChart(context, data.rows),
      );
    }
    return _buildChart(context, data.rows);
  }
}

/// Derived chart `#18`: `<Kagi>` (`BuiKagi`) — thick Yang (`3.5px`) and thin
/// Yin (`1.5px`) step lines switching at prior shoulder/waist extremes upon
/// reversal (`kagi` in `addons/bui-charts/src/derived/finance.rs`).
class BuiKagi<T> extends StatelessWidget {
  const BuiKagi({
    super.key,
    required this.data,
    required this.close,
    this.reversal,
    this.yang,
    this.yin,
    this.yAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.legend = const BuiLegendConfig.list(),
    this.controller,
    this.semanticLabel = 'Kagi chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) close;
  final double? reversal;
  final Color? yang;
  final Color? yin;
  final BuiAxisConfig yAxis;
  final BuiTooltipConfig tooltip;
  final BuiLegendConfig legend;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes `(levels, yangMask)` (`kagi_lines` in `finance.rs`).
  static (List<double>, List<bool>) kagiLines(
    List<double> closes,
    double reversal,
  ) {
    final finite = closes.where((v) => v.isFinite).toList(growable: false);
    if (finite.isEmpty) return (const <double>[], const <bool>[]);
    final first = finite.first;
    final levels = <double>[first];
    var direction = 0.0;

    for (var i = 1; i < finite.length; i++) {
      final price = finite[i];
      final last = levels.last;
      if (direction == 0.0) {
        if ((price - first).abs() >= reversal) {
          direction = (price - first).sign;
          levels.add(price);
        }
        continue;
      }
      if ((price - last) * direction > 0.0) {
        levels[levels.length - 1] = price;
      } else if ((last - price).abs() >= reversal) {
        direction = -direction;
        levels.add(price);
      }
    }

    final yangFlags = List<bool>.filled(levels.length, false);
    var shoulder = double.negativeInfinity;
    var waist = double.infinity;
    var state = levels.length > 1 && levels[1] > first;
    for (var i = 1; i < levels.length; i++) {
      final from = levels[i - 1];
      final to = levels[i];
      if (to > from) {
        if (to > shoulder) state = true;
        shoulder = to;
      } else {
        if (to < waist) state = false;
        waist = to;
      }
      yangFlags[i] = state;
    }
    return (levels, yangFlags);
  }

  Widget _buildChart(BuildContext context, List<T> rows) {
    final closes = <double>[for (final r in rows) close(r)];
    final finite = closes.where((v) => v.isFinite).toList(growable: false);
    if (finite.isEmpty) return const BuiChartEmptyState();

    final meanVal = finite.fold<double>(0.0, (a, b) => a + b) / finite.length;
    final rev = (reversal != null && reversal! > 0.0)
        ? reversal!
        : buiFinanceRoundSize(meanVal.abs() * 0.02);
    final (levels, thick) = kagiLines(closes, rev);
    if (levels.isEmpty) return const BuiChartEmptyState();

    final kagiRows = <List<double>>[
      for (var i = 0; i < levels.length; i++)
        <double>[
          i.toDouble(),
          levels[i],
          (thick[i] || (i + 1 < thick.length && thick[i + 1]))
              ? levels[i]
              : double.nan,
        ],
    ];

    final colors = BuiChartTheme.of(context).colors;
    BuiResolvedTrendStyle stepStyle(double width) => BuiResolvedTrendStyle(
      drawStyle: BuiTrendDrawStyle.line,
      interpolation: BuiTrendInterpolation.stepAfter,
      lineWidth: width,
      showPoints: BuiPointsMode.never,
    );

    final fields = <BuiInternalTrendField<List<double>>>[
      BuiInternalTrendField<List<double>>(
        name: 'Yin',
        y: (List<double> r) => r[1],
        color: yin ?? colors.bad,
        style: stepStyle(1.5),
      ),
      BuiInternalTrendField<List<double>>(
        name: 'Yang',
        y: (List<double> r) => r[2],
        color: yang ?? colors.good,
        style: stepStyle(3.5),
      ),
    ];

    return BuiTrendEngineWidget<List<double>>(
      data: BuiDataset<List<double>>.list(kagiRows),
      x: (List<double> r) => r[0],
      fields: fields,
      xAxis: const BuiAxisConfig(decimals: 0, label: 'Line'),
      yAxis: yAxis,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildChart(context, data.rows),
      );
    }
    return _buildChart(context, data.rows);
  }
}

/// Derived chart `#19`: `<PointFigure>` (`BuiPointFigure`) — locked-aspect
/// columns of `X` marks for rallies and `O` marks for declines with configurable
/// box size and reversal count (`point_figure` in `derived/finance.rs`).
class BuiPointFigure<T> extends StatefulWidget {
  const BuiPointFigure({
    super.key,
    required this.data,
    required this.close,
    this.boxSize,
    this.reversal = 3,
    this.up,
    this.down,
    this.yAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.hidden(),
    this.controller,
    this.semanticLabel = 'Point & Figure chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) close;
  final double? boxSize;
  final int reversal;
  final Color? up;
  final Color? down;
  final BuiAxisConfig yAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes `(rising, lowBoxIndex, highBoxIndex)` columns (`figure_columns` in `finance.rs`).
  static List<(bool, int, int)> figureColumns(
    List<double> closes,
    double size,
    int reversal,
  ) {
    if (size <= 0.0 || !size.isFinite) return const <(bool, int, int)>[];
    final boxes = <int>[
      for (final p in closes)
        if (p.isFinite) (p / size).floor(),
    ];
    if (boxes.isEmpty) return const <(bool, int, int)>[];

    final start = boxes.first;
    final turn = math.max(1, reversal);
    final columns = <(bool, int, int)>[];

    for (var i = 1; i < boxes.length; i++) {
      final level = boxes[i];
      if (columns.isEmpty) {
        if (level > start) {
          columns.add((true, start, level));
        } else if (level < start) {
          columns.add((false, level, start));
        }
        continue;
      }
      final last = columns.last;
      if (last.$1) {
        // Rising column
        if (level > last.$3) {
          columns[columns.length - 1] = (true, last.$2, level);
        } else if (level <= last.$3 - turn) {
          columns.add((false, level, last.$3 - 1));
        }
      } else {
        // Falling column
        if (level < last.$2) {
          columns[columns.length - 1] = (false, level, last.$3);
        } else if (level >= last.$2 + turn) {
          columns.add((true, last.$2 + 1, level));
        }
      }
    }
    return columns;
  }

  @override
  State<BuiPointFigure<T>> createState() => _BuiPointFigureState<T>();
}

class _BuiPointFigureState<T> extends State<BuiPointFigure<T>> {
  static const double _glyphRadius = 0.35;

  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        lockedAspect: true,
      ));

  @override
  void didUpdateWidget(BuiPointFigure<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final merged = Listenable.merge(<Listenable>[
      _controller,
      if (widget.data.listenable != null) widget.data.listenable!,
    ]);

    return ListenableBuilder(
      listenable: merged,
      builder: (BuildContext context, _) {
        final rows = widget.data.rows;
        final closes = <double>[for (final r in rows) widget.close(r)];
        final size = (widget.boxSize != null && widget.boxSize! > 0.0)
            ? widget.boxSize!
            : buiFinanceDefaultBoxSize(closes);
        final cols = BuiPointFigure.figureColumns(
          closes,
          size,
          widget.reversal,
        );
        if (cols.isEmpty) {
          return const BuiChartEmptyState();
        }

        var minBox = cols.first.$2;
        var maxBox = cols.first.$3;
        for (final c in cols) {
          if (c.$2 < minBox) minBox = c.$2;
          if (c.$3 > maxBox) maxBox = c.$3;
        }
        const rawXMin = -0.55;
        final rawXMax = (cols.length - 1) + 0.55;
        final rawYMin = minBox * size;
        final rawYMax = (maxBox + 1) * size;

        const xAxisCfg = BuiAxisConfig(decimals: 0, label: 'Column');
        final yAxisCfg = widget.yAxis;

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final canvasW = math.max(
              1.0,
              constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0,
            );
            final canvasH = math.max(
              1.0,
              constraints.maxHeight.isFinite ? constraints.maxHeight : 240.0,
            );
            final canvasSize = Size(canvasW, canvasH);
            final canvasBounds = Offset.zero & canvasSize;

            final xScale = _controller.zoomX != null
                ? BuiNumericScale.exact(
                    extent: _controller.zoomX,
                    hardMin: _controller.zoomX!.$1,
                    hardMax: _controller.zoomX!.$2,
                  )
                : BuiNumericScale.exact(
                    extent: (rawXMin, rawXMax),
                    hardMin: rawXMin,
                    hardMax: rawXMax,
                  );
            final yScale = _controller.zoomY != null
                ? BuiNumericScale.exact(
                    extent: _controller.zoomY,
                    hardMin: _controller.zoomY!.$1,
                    hardMax: _controller.zoomY!.$2,
                  )
                : BuiNumericScale.nice(
                    extent: (rawYMin, rawYMax),
                    softMin: yAxisCfg.softMin,
                    softMax: yAxisCfg.softMax,
                    hardMin: yAxisCfg.min,
                    hardMax: yAxisCfg.max,
                  );

            // Base outer margins, then lock aspect ratio so 1 column == 1 box (`xy_locked`)
            final baseArranged = BuiAxisLabelsLayout.layoutCartesianPlot(
              canvasBounds: canvasBounds,
              xScale: xScale,
              yScale: yScale,
              xAxis: xAxisCfg,
              yAxis: yAxisCfg,
              metrics: chartTheme.metrics,
            );

            final xSpan = xScale.max - xScale.min;
            final ySpanBoxes = (yScale.max - yScale.min) / size;
            var fittedRect = baseArranged.plotRect;
            if (xSpan > 0.0 &&
                ySpanBoxes > 0.0 &&
                fittedRect.width > 0.0 &&
                fittedRect.height > 0.0) {
              final unit = math.max(
                xSpan / fittedRect.width,
                ySpanBoxes / fittedRect.height,
              );
              final fw = math.max(16.0, xSpan / unit);
              final fh = math.max(16.0, ySpanBoxes / unit);
              fittedRect = Rect.fromLTWH(
                fittedRect.left + (fittedRect.width - fw) * 0.5,
                fittedRect.top + (fittedRect.height - fh) * 0.5,
                fw,
                fh,
              );
            }

            final yLabels = BuiAxisLabelsLayout.compute(
              scale: yScale,
              axis: yAxisCfg,
              metrics: chartTheme.metrics,
              lengthPx: fittedRect.height,
              spacingPx: BuiAxisLabelsLayout.yTickSpacing,
              toLocalPx: (double f) =>
                  fittedRect.top + fittedRect.height * (1.0 - f),
            );
            final xLabels = BuiAxisLabelsLayout.compute(
              scale: xScale,
              axis: xAxisCfg,
              metrics: chartTheme.metrics,
              lengthPx: fittedRect.width,
              spacingPx: BuiAxisLabelsLayout.xTickSpacing,
              toLocalPx: (double f) => fittedRect.left + fittedRect.width * f,
            );

            final upColor = widget.up ?? chartTheme.colors.good;
            final downColor = widget.down ?? chartTheme.colors.bad;

            Widget surface = CustomPaint(
              size: canvasSize,
              painter: _PointFigurePainter(
                canvasBounds: canvasBounds,
                plotRect: fittedRect,
                xAxis: xAxisCfg,
                yAxis: yAxisCfg,
                xScale: xScale,
                yScale: yScale,
                xLabels: xLabels,
                yLabels: yLabels,
                columns: cols,
                boxSize: size,
                upColor: upColor,
                downColor: downColor,
                glyphRadius: _glyphRadius,
                chartTheme: chartTheme,
              ),
            );

            surface = Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                surface,
                BuiChartCrosshairAndTooltipOverlay(
                  controller: _controller,
                  plotRect: fittedRect,
                  tooltipConfig: widget.tooltip,
                ),
              ],
            );

            surface = MouseRegion(
              onHover: widget.tooltip.isVisible
                  ? (PointerHoverEvent e) {
                      if (!fittedRect.contains(e.localPosition)) {
                        _controller.clearHover();
                        return;
                      }
                      final fx =
                          (e.localPosition.dx - fittedRect.left) /
                          fittedRect.width;
                      final colIdx = xScale.invert(fx).round();
                      if (colIdx < 0 || colIdx >= cols.length) {
                        _controller.clearHover();
                        return;
                      }
                      final col = cols[colIdx];
                      _controller.setHover(
                        localPosition: e.localPosition,
                        pointIndex: colIdx,
                        tooltip: BuiTooltipPayload(
                          localAnchor: e.localPosition,
                          viewportSize: canvasSize,
                          title: 'Column $colIdx (${col.$1 ? 'X' : 'O'})',
                          accentColor: col.$1 ? upColor : downColor,
                          rows: <BuiTooltipRow>[
                            BuiTooltipRow(
                              label: 'Low',
                              value: yAxisCfg.formatValue(col.$2 * size),
                            ),
                            BuiTooltipRow(
                              label: 'High',
                              value: yAxisCfg.formatValue((col.$3 + 1) * size),
                            ),
                            BuiTooltipRow(
                              label: 'Boxes',
                              value: '${col.$3 - col.$2 + 1}',
                            ),
                          ],
                        ),
                      );
                    }
                  : null,
              onExit: (_) => _controller.clearHover(),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (PointerDownEvent e) {
                  if (e.buttons == kPrimaryMouseButton &&
                      fittedRect.contains(e.localPosition)) {
                    final now = DateTime.now();
                    if (_lastPrimaryDownTime != null &&
                        _lastPrimaryDownPos != null &&
                        now.difference(_lastPrimaryDownTime!).inMilliseconds <=
                            300 &&
                        (e.localPosition - _lastPrimaryDownPos!).distance <=
                            12.0) {
                      _lastPrimaryDownTime = null;
                      _lastPrimaryDownPos = null;
                      _controller.resetZoom();
                      return;
                    }
                    _lastPrimaryDownTime = now;
                    _lastPrimaryDownPos = e.localPosition;
                  }
                },
                onPointerSignal: (PointerSignalEvent signal) {
                  if (signal is PointerScrollEvent) {
                    _controller.handleCartesianWheelZoom(
                      event: signal,
                      plotRect: fittedRect,
                      xScale: xScale,
                      yScale: yScale,
                    );
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (DragStartDetails d) {
                    if (!fittedRect.contains(d.localPosition)) return;
                    final pan =
                        HardwareKeyboard.instance.isShiftPressed &&
                        _controller.isZoomed;
                    _controller.beginDrag(d.localPosition, pan: pan);
                  },
                  onPanUpdate: (DragUpdateDetails d) => _controller.updateDrag(
                    d.localPosition,
                    plotRect: fittedRect,
                    xScale: xScale,
                    yScale: yScale,
                  ),
                  onPanEnd: (_) => _controller.endCartesianDrag(
                    plotRect: fittedRect,
                    xScale: xScale,
                    yScale: yScale,
                  ),
                  child: surface,
                ),
              ),
            );

            return BuiChartSemantics.wrapChart(
              context: context,
              chartLabel: widget.semanticLabel,
              summaryValue:
                  '${cols.length} X/O columns, box size ${BuiChartFormat.trimmed(size)}',
              onResetZoom: _controller.isZoomed ? _controller.resetZoom : null,
              child: surface,
            );
          },
        );
      },
    );
  }
}

class _PointFigurePainter extends CustomPainter {
  const _PointFigurePainter({
    required this.canvasBounds,
    required this.plotRect,
    required this.xAxis,
    required this.yAxis,
    required this.xScale,
    required this.yScale,
    required this.xLabels,
    required this.yLabels,
    required this.columns,
    required this.boxSize,
    required this.upColor,
    required this.downColor,
    required this.glyphRadius,
    required this.chartTheme,
  });

  final Rect canvasBounds;
  final Rect plotRect;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiNumericScale xScale;
  final BuiNumericScale yScale;
  final BuiAxisLabelsLayout xLabels;
  final BuiAxisLabelsLayout yLabels;
  final List<(bool, int, int)> columns;
  final double boxSize;
  final Color upColor;
  final Color downColor;
  final double glyphRadius;
  final BuiChartTheme chartTheme;

  Offset _map(double x, double y) => Offset(
    plotRect.left + plotRect.width * xScale.fraction(x),
    plotRect.bottom - plotRect.height * yScale.fraction(y),
  );

  @override
  void paint(Canvas canvas, Size size) {
    BuiAxesAndGridPainter.paintCartesianGrid(
      canvas,
      canvasBounds: canvasBounds,
      plotRect: plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: xLabels,
      yLabels: yLabels,
      chartTheme: chartTheme,
    );

    canvas
      ..save()
      ..clipRect(plotRect);

    final strokeW = 2.0 * chartTheme.metrics.scale;
    final upPaint = Paint()
      ..color = upColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    final downPaint = Paint()
      ..color = downColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..isAntiAlias = true;

    final dx = glyphRadius;
    final dy = boxSize * glyphRadius;

    for (var colIdx = 0; colIdx < columns.length; colIdx++) {
      final (rising, low, high) = columns[colIdx];
      final x = colIdx.toDouble();
      for (var level = low; level <= high; level++) {
        final y = (level + 0.5) * boxSize;
        final topLeft = _map(x - dx, y + dy);
        final bottomRight = _map(x + dx, y - dy);
        if (rising) {
          canvas
            ..drawLine(
              Offset(topLeft.dx, bottomRight.dy),
              Offset(bottomRight.dx, topLeft.dy),
              upPaint,
            )
            ..drawLine(topLeft, bottomRight, upPaint);
        } else {
          canvas.drawOval(Rect.fromPoints(topLeft, bottomRight), downPaint);
        }
      }
    }

    canvas.restore();

    BuiAxesAndGridPainter.paintCartesianAxesLabels(
      canvas,
      canvasBounds: canvasBounds,
      plotRect: plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: xLabels,
      yLabels: yLabels,
      chartTheme: chartTheme,
    );
  }

  @override
  bool shouldRepaint(_PointFigurePainter oldDelegate) =>
      oldDelegate.canvasBounds != canvasBounds ||
      oldDelegate.plotRect != plotRect ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.yAxis != yAxis ||
      oldDelegate.xScale != xScale ||
      oldDelegate.yScale != yScale ||
      oldDelegate.xLabels != xLabels ||
      oldDelegate.yLabels != yLabels ||
      !listEquals(oldDelegate.columns, columns) ||
      oldDelegate.boxSize != boxSize ||
      oldDelegate.upColor != upColor ||
      oldDelegate.downColor != downColor ||
      oldDelegate.glyphRadius != glyphRadius ||
      oldDelegate.chartTheme != chartTheme;
}
