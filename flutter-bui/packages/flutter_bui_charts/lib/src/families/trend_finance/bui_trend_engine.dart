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
import 'dart:typed_data' show Float64List;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/core.dart';
import 'bui_trend_options.dart';

/// Internal OHLCV part tag matching `Part` in `trend/options.rs`.
enum BuiTrendCandlePart { open, high, low, close, volume }

/// Internal candle look configuration matching `Candles` in `candlestick/options.rs`.
@immutable
class BuiInternalCandleLook {
  const BuiInternalCandleLook({
    required this.mode,
    required this.style,
    required this.strategy,
    this.up,
    this.down,
    this.flat,
    this.volumeAlpha = 0.5,
  });

  final BuiCandleMode mode;
  final BuiCandleStyle style;
  final BuiCandleColorStrategy strategy;
  final Color? up;
  final Color? down;
  final Color? flat;
  final double volumeAlpha;
}

/// Resolved internal series style (`Style` in `trend/options.rs`).
@immutable
class BuiResolvedTrendStyle {
  const BuiResolvedTrendStyle({
    this.drawStyle = BuiTrendDrawStyle.line,
    this.interpolation = BuiTrendInterpolation.linear,
    this.lineWidth = 1.0,
    this.lineStyle = const BuiLineStyle.solid(),
    this.fillOpacity = 0.0,
    this.gradient = BuiTrendGradientMode.none,
    this.fillBelowTo = '',
    this.showPoints = BuiPointsMode.auto,
    this.pointSize = 5.0,
    this.showValues = false,
    this.spanNulls = const BuiTrendNullSpan.never(),
    this.insertNulls = double.infinity,
    this.barAlignment = BuiTrendBarAlignment.center,
    this.barWidthFactor = 0.6,
    this.barMaxWidth = 200.0,
    this.stacking = const BuiTrendStacking.none(),
    this.transform = BuiTrendValueTransform.none,
    this.thresholdsStyle = BuiTrendThresholdsStyle.off,
    this.hideFrom = BuiHideFrom.none,
  });

  final BuiTrendDrawStyle drawStyle;
  final BuiTrendInterpolation interpolation;
  final double lineWidth;
  final BuiLineStyle lineStyle;
  final double fillOpacity;
  final BuiTrendGradientMode gradient;
  final String fillBelowTo;
  final BuiPointsMode showPoints;
  final double pointSize;
  final bool showValues;
  final BuiTrendNullSpan spanNulls;
  final double insertNulls;
  final BuiTrendBarAlignment barAlignment;
  final double barWidthFactor;
  final double barMaxWidth;
  final BuiTrendStacking stacking;
  final BuiTrendValueTransform transform;
  final BuiTrendThresholdsStyle thresholdsStyle;
  final BuiHideFrom hideFrom;

  factory BuiResolvedTrendStyle.merge(
    BuiTrendSeriesSpec<dynamic>? spec,
    BuiResolvedTrendStyle defaults,
  ) {
    final ext = spec is BuiTrendFieldSpec<dynamic> ? spec : null;
    return BuiResolvedTrendStyle(
      drawStyle: spec?.drawStyle ?? defaults.drawStyle,
      interpolation: spec?.interpolation ?? defaults.interpolation,
      lineWidth: spec?.lineWidth ?? defaults.lineWidth,
      lineStyle: spec?.lineStyle ?? defaults.lineStyle,
      fillOpacity: spec?.fillOpacity ?? defaults.fillOpacity,
      gradient: spec?.gradient ?? defaults.gradient,
      fillBelowTo: spec?.fillBelowTo ?? defaults.fillBelowTo,
      showPoints: spec?.showPoints ?? defaults.showPoints,
      pointSize: spec?.pointSize ?? defaults.pointSize,
      showValues: spec?.showValues ?? defaults.showValues,
      spanNulls: ext?.spanNulls ?? defaults.spanNulls,
      insertNulls: ext?.insertNulls ?? defaults.insertNulls,
      barAlignment: ext?.barAlignment ?? defaults.barAlignment,
      barWidthFactor: ext?.barWidthFactor ?? defaults.barWidthFactor,
      barMaxWidth: ext?.barMaxWidth ?? defaults.barMaxWidth,
      stacking: ext?.stacking ?? defaults.stacking,
      transform: ext?.transform ?? defaults.transform,
      thresholdsStyle: ext?.thresholdsStyle ?? defaults.thresholdsStyle,
      hideFrom: spec?.hideFrom ?? defaults.hideFrom,
    );
  }

  BuiResolvedTrendStyle copyWith({
    BuiTrendDrawStyle? drawStyle,
    BuiTrendInterpolation? interpolation,
    double? lineWidth,
    BuiLineStyle? lineStyle,
    double? fillOpacity,
    BuiTrendGradientMode? gradient,
    String? fillBelowTo,
    BuiPointsMode? showPoints,
    double? pointSize,
    bool? showValues,
    BuiTrendNullSpan? spanNulls,
    double? insertNulls,
    BuiTrendBarAlignment? barAlignment,
    double? barWidthFactor,
    double? barMaxWidth,
    BuiTrendStacking? stacking,
    BuiTrendValueTransform? transform,
    BuiTrendThresholdsStyle? thresholdsStyle,
    BuiHideFrom? hideFrom,
  }) {
    return BuiResolvedTrendStyle(
      drawStyle: drawStyle ?? this.drawStyle,
      interpolation: interpolation ?? this.interpolation,
      lineWidth: lineWidth ?? this.lineWidth,
      lineStyle: lineStyle ?? this.lineStyle,
      fillOpacity: fillOpacity ?? this.fillOpacity,
      gradient: gradient ?? this.gradient,
      fillBelowTo: fillBelowTo ?? this.fillBelowTo,
      showPoints: showPoints ?? this.showPoints,
      pointSize: pointSize ?? this.pointSize,
      showValues: showValues ?? this.showValues,
      spanNulls: spanNulls ?? this.spanNulls,
      insertNulls: insertNulls ?? this.insertNulls,
      barAlignment: barAlignment ?? this.barAlignment,
      barWidthFactor: barWidthFactor ?? this.barWidthFactor,
      barMaxWidth: barMaxWidth ?? this.barMaxWidth,
      stacking: stacking ?? this.stacking,
      transform: transform ?? this.transform,
      thresholdsStyle: thresholdsStyle ?? this.thresholdsStyle,
      hideFrom: hideFrom ?? this.hideFrom,
    );
  }
}

/// Internal field descriptor supporting regular series, time-compare twins, and OHLCV parts.
class BuiInternalTrendField<T> {
  const BuiInternalTrendField({
    required this.y,
    this.name,
    this.color,
    this.yAxis,
    this.thresholds,
    this.scheme,
    required this.style,
    this.compareSourceIndex,
    this.part,
    this.floor,
  });

  final double Function(T row) y;
  final String? name;
  final Color? color;
  final BuiAxisConfig? yAxis;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
  final BuiResolvedTrendStyle style;
  final int? compareSourceIndex;
  final BuiTrendCandlePart? part;
  final double Function(T row)? floor;
}

class _TrendLineData {
  _TrendLineData({
    required this.raw,
    required this.values,
    required this.base,
    required this.percent,
  });

  final List<double> raw;
  final List<double> values;
  final List<double> base;
  final bool percent;

  BuiExtent get extent => BuiExtent.of(values).merge(BuiExtent.of(base));
}

class _TrendComputedData {
  const _TrendComputedData({
    required this.xs,
    required this.ends,
    required this.lines,
    required this.ascending,
  });

  final List<double> xs;
  final List<double> ends;
  final List<_TrendLineData> lines;
  final bool ascending;

  double centerAt(int index) {
    final x = xs[index];
    if (index < ends.length) {
      return (x + ends[index]) * 0.5;
    }
    return x;
  }
}

class _PlottedSeries {
  const _PlottedSeries({
    required this.index,
    required this.part,
    required this.name,
    required this.color,
    required this.style,
    required this.hidden,
    required this.axisIndex,
    required this.belowSeriesPos,
    required this.thresholds,
    required this.scheme,
  });

  final int index;
  final BuiTrendCandlePart? part;
  final String name;
  final Color color;
  final BuiResolvedTrendStyle style;
  final bool hidden;
  final int axisIndex;
  final int? belowSeriesPos;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
}

class _ResolvedYAxis {
  const _ResolvedYAxis({
    required this.config,
    required this.scale,
    required this.right,
    required this.color,
  });

  final BuiAxisConfig config;
  final BuiNumericScale scale;
  final bool right;
  final Color color;
}

class _AxisLabelsEntry {
  const _AxisLabelsEntry({
    required this.axisIndex,
    required this.edge,
    required this.labels,
  });

  final int axisIndex;
  final double edge;
  final BuiAxisLabelsLayout labels;
}

class _TimeRowEntry {
  const _TimeRowEntry({required this.edge, required this.labels});

  final double edge;
  final BuiAxisLabelsLayout labels;
}

/// Resolved layout & model for the shared Trend/TimeSeries/Candlestick/Histogram/Oscilloscope engine.
class _TrendLayout {
  const _TrendLayout({
    required this.canvasBounds,
    required this.plotRect,
    required this.logicalRect,
    required this.xScale,
    required this.xAxis,
    required this.yAxes,
    required this.xRows,
    required this.yLabels,
    required this.series,
    required this.totalFieldCount,
    required this.data,
    required this.vertical,
    required this.thresholds,
    required this.scheme,
    required this.annotations,
    required this.exemplars,
    required this.exemplarColor,
    required this.candles,
    required this.chartTheme,
    required this.graticuleSubdivisions,
  });

  final Rect canvasBounds;
  final Rect plotRect;
  final Rect logicalRect;
  final BuiNumericScale xScale;
  final BuiAxisConfig xAxis;
  final List<_ResolvedYAxis> yAxes;
  final List<_TimeRowEntry> xRows;
  final List<_AxisLabelsEntry> yLabels;
  final List<_PlottedSeries> series;
  final int totalFieldCount;
  final _TrendComputedData data;
  final bool vertical;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
  final List<BuiTrendAnnotation> annotations;
  final List<(double, double)> exemplars;
  final Color exemplarColor;
  final BuiInternalCandleLook? candles;
  final BuiChartTheme chartTheme;
  final bool graticuleSubdivisions;

  double mapLogicalX(double value) =>
      logicalRect.left + logicalRect.width * xScale.fraction(value);

  double mapLogicalY(int axisIndex, double value) =>
      logicalRect.bottom -
      logicalRect.height * yAxes[axisIndex].scale.fraction(value);

  Offset toScreen(Offset logical) {
    if (vertical) {
      return Offset(
        plotRect.left + (logicalRect.bottom - logical.dy),
        plotRect.top + (logical.dx - logicalRect.left),
      );
    }
    return logical;
  }

  Offset toLogical(Offset screen) {
    if (vertical) {
      return Offset(
        logicalRect.left + (screen.dy - plotRect.top),
        logicalRect.bottom - (screen.dx - plotRect.left),
      );
    }
    return screen;
  }

  Rect toScreenRect(Rect logicalArea) {
    final a = toScreen(logicalArea.topLeft);
    final b = toScreen(logicalArea.bottomRight);
    return Rect.fromLTRB(
      math.min(a.dx, b.dx),
      math.min(a.dy, b.dy),
      math.max(a.dx, b.dx),
      math.max(a.dy, b.dy),
    );
  }

  int? nearestXIndex(double logicalCursorX) {
    final xs = data.xs;
    if (xs.isEmpty) return null;
    var lo = 0;
    var hi = xs.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final mx = xs[mid];
      if (!mx.isFinite || mapLogicalX(mx) < logicalCursorX) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    int? bestIdx;
    var bestDist = double.infinity;
    for (final candidate in <int>[lo - 1, lo]) {
      if (candidate >= 0 && candidate < xs.length && xs[candidate].isFinite) {
        final d = (mapLogicalX(xs[candidate]) - logicalCursorX).abs();
        if (d < bestDist) {
          bestDist = d;
          bestIdx = candidate;
        }
      }
    }
    return bestIdx;
  }
}

/// Shared widget engine backing `<Trend>`, `<TimeSeries>`, `<Histogram>`,
/// `<Candlestick>`, `<HeikinAshi>`, `<Renko>`, `<Kagi>`, and `<Oscilloscope>`.
class BuiTrendEngineWidget<T> extends StatefulWidget {
  const BuiTrendEngineWidget({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.ends,
    this.fields = const <BuiInternalTrendField<Never>>[],
    this.defaultStyle = const BuiResolvedTrendStyle(),
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.thresholds,
    this.scheme,
    this.vertical = false,
    this.timezones = const <int>[],
    this.annotations = const <BuiTrendAnnotation>[],
    this.exemplars = const <(double, double)>[],
    this.exemplarColor,
    this.candles,
    this.compareShift,
    this.keyboard = true,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Trend chart',
    this.graticuleSubdivisions = false,
    this.enableZoomAndSelect = true,
  });

  final BuiDataset<T> data;
  final double Function(T row)? x;
  final String? xField;
  final double Function(T row)? ends;
  final List<BuiInternalTrendField<T>> fields;
  final BuiResolvedTrendStyle defaultStyle;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
  final bool vertical;
  final List<int> timezones;
  final List<BuiTrendAnnotation> annotations;
  final List<(double, double)> exemplars;
  final Color? exemplarColor;
  final BuiInternalCandleLook? candles;
  final double? compareShift;
  final bool keyboard;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;
  final bool graticuleSubdivisions;
  final bool enableZoomAndSelect;

  @override
  State<BuiTrendEngineWidget<T>> createState() =>
      _BuiTrendEngineWidgetState<T>();
}

class _BuiTrendEngineWidgetState<T> extends State<BuiTrendEngineWidget<T>> {
  static const String _unsortedMessage = 'Values must be in ascending order';
  static const Color _defaultExemplarColor = Color(0xFF00FFB3);
  static const Color _defaultNoteColor = Color(0xFF00D3FF);

  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: widget.vertical
            ? BuiSelectionMode.y
            : BuiSelectionMode.x,
      ));

  @override
  void didUpdateWidget(BuiTrendEngineWidget<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        oldWidget.vertical != widget.vertical) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: widget.vertical
            ? BuiSelectionMode.y
            : BuiSelectionMode.x,
      );
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  (double Function(T row)?, List<BuiInternalTrendField<T>>) _resolveFields(
    BuiChartColors colors,
  ) {
    var xAcc = widget.x;
    var resolvedFields = <BuiInternalTrendField<T>>[
      for (final f in widget.fields)
        BuiInternalTrendField<T>(
          y: f.y,
          name: f.name,
          color: f.color,
          yAxis: f.yAxis,
          thresholds: f.thresholds,
          scheme: f.scheme,
          style: f.style,
          compareSourceIndex: f.compareSourceIndex,
          part: f.part,
          floor: f.floor,
        ),
    ];

    final schema = widget.data.frameSchema;
    if ((xAcc == null || resolvedFields.isEmpty) &&
        schema != null &&
        schema.names.isNotEmpty) {
      final xIdx = widget.xField != null
          ? schema.indexOfField(widget.xField!)
          : 0;
      if (xIdx != null && xIdx >= 0 && xIdx < schema.names.length) {
        xAcc ??= (T row) {
          final r = row as List<double>;
          return xIdx < r.length ? r[xIdx] : double.nan;
        };
        if (resolvedFields.isEmpty && schema.names.length > 1) {
          final yIndices = <int>[
            for (var i = 0; i < schema.names.length; i++)
              if (i != xIdx) i,
          ];
          final rawNames = <String>[
            for (final idx in yIndices) schema.names[idx],
          ];
          final (_, trimmedNames) = BuiDataFrame.trimSharedAffixes(rawNames);
          resolvedFields = <BuiInternalTrendField<T>>[
            for (var k = 0; k < yIndices.length; k++)
              () {
                final colIdx = yIndices[k];
                return BuiInternalTrendField<T>(
                  name: trimmedNames[k],
                  y: (T row) {
                    final r = row as List<double>;
                    return colIdx < r.length ? r[colIdx] : double.nan;
                  },
                  style: widget.defaultStyle,
                );
              }(),
          ];
        }
      }
    }

    final shift = widget.compareShift;
    if (shift != null && shift != 0.0 && resolvedFields.isNotEmpty) {
      final ago = BuiChartTime.span(shift.abs());
      final origCount = resolvedFields.length;
      for (var i = 0; i < origCount; i++) {
        final f = resolvedFields[i];
        if (f.style.hideFrom.viz) continue;
        final baseName = f.name ?? 'Series ${i + 1}';
        final c = f.color ?? colors.series(i);
        resolvedFields.add(
          BuiInternalTrendField<T>(
            name: '$baseName ($ago ago)',
            y: (_) => double.nan,
            color: c,
            yAxis: f.yAxis,
            style: f.style.copyWith(
              lineStyle: BuiLineStyle.dashedStyle,
              fillOpacity: 0.0,
              stacking: const BuiTrendStacking.none(),
              showPoints: BuiPointsMode.never,
              fillBelowTo: '',
            ),
            compareSourceIndex: i,
          ),
        );
      }
    }

    return (xAcc, resolvedFields);
  }

  _TrendComputedData _computeData(
    List<T> rows,
    double Function(T row) xAcc,
    double Function(T row)? endsAcc,
    List<BuiInternalTrendField<T>> fields,
    Set<int> hidden,
    double shift,
  ) {
    final xs = <double>[for (final r in rows) xAcc(r)];
    final ends = endsAcc != null
        ? <double>[for (final r in rows) endsAcc(r)]
        : const <double>[];

    var ascending = true;
    var prevX = double.negativeInfinity;
    for (final xv in xs) {
      if (!xv.isFinite) continue;
      if (xv < prevX) {
        ascending = false;
        break;
      }
      prevX = xv;
    }

    final lines = <_TrendLineData>[];
    for (var fIdx = 0; fIdx < fields.length; fIdx++) {
      final field = fields[fIdx];
      if (field.style.hideFrom.viz || field.compareSourceIndex != null) {
        lines.add(
          _TrendLineData(
            raw: <double>[],
            values: <double>[],
            base: <double>[],
            percent: false,
          ),
        );
        continue;
      }
      final raw = <double>[for (final r in rows) field.y(r)];
      final sign = field.style.transform == BuiTrendValueTransform.negativeY
          ? -1.0
          : 1.0;
      final values = <double>[for (final v in raw) v * sign];
      final base = <double>[];
      if (field.floor != null) {
        for (var i = 0; i < rows.length; i++) {
          final b = field.floor!(rows[i]);
          base.add(b);
          values[i] += b;
        }
      }
      lines.add(
        _TrendLineData(raw: raw, values: values, base: base, percent: false),
      );
    }

    if (shift != 0.0 && xs.isNotEmpty) {
      var minGap = double.infinity;
      for (var i = 0; i + 1 < xs.length; i++) {
        final d = xs[i + 1] - xs[i];
        if (d > 0 && d < minGap) minGap = d;
      }
      final tolerance = minGap * 0.5;
      for (var fIdx = 0; fIdx < fields.length; fIdx++) {
        final src = fields[fIdx].compareSourceIndex;
        if (src == null) continue;
        final srcValues = lines[src].raw;
        final compRaw = <double>[];
        for (final xVal in xs) {
          final target = xVal - shift;
          var lo = 0;
          var hi = xs.length;
          while (lo < hi) {
            final mid = (lo + hi) >> 1;
            if (xs[mid] < target) {
              lo = mid + 1;
            } else {
              hi = mid;
            }
          }
          var matched = double.nan;
          for (final cand in <int>[lo - 1, lo]) {
            if (cand >= 0 &&
                cand < xs.length &&
                (xs[cand] - target).abs() <= tolerance &&
                cand < srcValues.length) {
              matched = srcValues[cand];
              break;
            }
          }
          compRaw.add(matched);
        }
        lines[fIdx] = _TrendLineData(
          raw: compRaw,
          values: List<double>.of(compRaw),
          base: <double>[],
          percent: false,
        );
      }
    }

    // Stacking groups
    (String, bool)? groupKey(int index) {
      final f = fields[index];
      if (hidden.contains(index) ||
          f.style.hideFrom.viz ||
          f.floor != null ||
          !f.style.stacking.isEnabled) {
        return null;
      }
      return (f.style.stacking.group!, f.style.stacking.percent);
    }

    final len = xs.length;
    for (var first = 0; first < fields.length; first++) {
      final key = groupKey(first);
      if (key == null) continue;
      var seenEarlier = false;
      for (var e = 0; e < first; e++) {
        if (groupKey(e) == key) {
          seenEarlier = true;
          break;
        }
      }
      if (seenEarlier) continue;

      final isPercent = key.$2;
      final members = <int>[
        for (var idx = first; idx < fields.length; idx++)
          if (groupKey(idx) == key) idx,
      ];
      final totals = List<double>.filled(len, 0.0);
      final positive = List<double>.filled(len, 0.0);
      final negative = List<double>.filled(len, 0.0);

      if (isPercent) {
        for (final idx in members) {
          final vals = lines[idx].values;
          for (var i = 0; i < len && i < vals.length; i++) {
            if (vals[i].isFinite) totals[i] += vals[i].abs();
          }
        }
      }

      for (final idx in members) {
        final oldLine = lines[idx];
        final nextValues = List<double>.of(oldLine.values);
        final nextBase = List<double>.filled(len, 0.0);
        for (var i = 0; i < len; i++) {
          final rawVal = i < nextValues.length ? nextValues[i] : double.nan;
          final val = (isPercent && totals[i] > 0.0)
              ? (rawVal / totals[i])
              : rawVal;
          if (val < 0.0) {
            nextBase[i] = negative[i];
            if (val.isFinite) {
              negative[i] += val;
              if (i < nextValues.length) nextValues[i] = negative[i];
            }
          } else {
            nextBase[i] = positive[i];
            if (val.isFinite) {
              positive[i] += val;
              if (i < nextValues.length) nextValues[i] = positive[i];
            }
          }
        }
        lines[idx] = _TrendLineData(
          raw: oldLine.raw,
          values: nextValues,
          base: nextBase,
          percent: isPercent,
        );
      }
    }

    return _TrendComputedData(
      xs: xs,
      ends: ends,
      lines: lines,
      ascending: ascending,
    );
  }

  _TrendLayout _buildLayout({
    required Size canvasSize,
    required BuiChartTheme chartTheme,
    required List<BuiInternalTrendField<T>> fields,
    required _TrendComputedData data,
    required Set<int> hidden,
    required (double, double)? zoomDomainOverride,
  }) {
    final colors = chartTheme.colors;
    final metrics = chartTheme.metrics;
    final scaleFactor = metrics.scale;

    final axisConfigs = <BuiAxisConfig>[];
    BuiAxisConfig? pendingChartAxis = widget.yAxis;
    final plotted = <_PlottedSeries>[];

    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      if (f.style.hideFrom.viz) continue;
      int axisIdx;
      if (f.yAxis == null) {
        if (pendingChartAxis != null) {
          axisConfigs.insert(0, pendingChartAxis);
          pendingChartAxis = null;
          for (var s = 0; s < plotted.length; s++) {
            final prev = plotted[s];
            plotted[s] = _PlottedSeries(
              index: prev.index,
              part: prev.part,
              name: prev.name,
              color: prev.color,
              style: prev.style,
              hidden: prev.hidden,
              axisIndex: prev.axisIndex + 1,
              belowSeriesPos: prev.belowSeriesPos,
              thresholds: prev.thresholds,
              scheme: prev.scheme,
            );
          }
        }
        axisIdx = 0;
      } else {
        final cfg = f.yAxis!;
        int? sharedIdx;
        if (cfg.label != null) {
          for (var a = 0; a < axisConfigs.length; a++) {
            if (axisConfigs[a].label == cfg.label) {
              sharedIdx = a;
              break;
            }
          }
        }
        if (sharedIdx != null) {
          axisIdx = sharedIdx;
        } else {
          axisConfigs.add(cfg);
          axisIdx = axisConfigs.length - 1;
        }
      }
      plotted.add(
        _PlottedSeries(
          index: i,
          part: f.part,
          name: f.name ?? 'Series ${i + 1}',
          color: f.color ?? colors.series(i),
          style: f.style,
          hidden: hidden.contains(i),
          axisIndex: axisIdx,
          belowSeriesPos: null,
          thresholds: f.thresholds,
          scheme: f.scheme,
        ),
      );
    }
    if (pendingChartAxis != null && axisConfigs.isEmpty) {
      axisConfigs.add(pendingChartAxis);
    }

    for (var p = 0; p < plotted.length; p++) {
      final target = plotted[p].style.fillBelowTo;
      if (target.isNotEmpty) {
        final found = plotted.indexWhere((other) => other.name == target);
        if (found >= 0) {
          final cur = plotted[p];
          plotted[p] = _PlottedSeries(
            index: cur.index,
            part: cur.part,
            name: cur.name,
            color: cur.color,
            style: cur.style,
            hidden: cur.hidden,
            axisIndex: cur.axisIndex,
            belowSeriesPos: found,
            thresholds: cur.thresholds,
            scheme: cur.scheme,
          );
        }
      }
    }

    var effXAxis = widget.xAxis;
    if (widget.timezones.isNotEmpty) {
      effXAxis = effXAxis.copyWith(utcOffsetMinutes: widget.timezones.first);
    }
    if (zoomDomainOverride != null) {
      effXAxis = effXAxis.copyWith(
        min: zoomDomainOverride.$1,
        max: zoomDomainOverride.$2,
      );
    }

    final xExtent = BuiExtent.of(
      data.xs,
    ).merge(BuiExtent.of(data.ends)).forScale(effXAxis.scale);
    final xScale = BuiNumericScale.exact(
      kind: effXAxis.scale,
      extent: xExtent,
      softMin: effXAxis.softMin,
      softMax: effXAxis.softMax,
      hardMin: effXAxis.min,
      hardMax: effXAxis.max,
      centeredZero: effXAxis.centeredZero,
      isTime: effXAxis.isTime,
      utcOffsetMinutes: effXAxis.utcOffsetMinutes,
      reverse: effXAxis.reverse,
    );

    var hasLeft = false;
    final yAxes = <_ResolvedYAxis>[];
    for (var a = 0; a < axisConfigs.length; a++) {
      var cfg = axisConfigs[a];
      final members = plotted
          .where((s) => s.axisIndex == a && !s.hidden)
          .toList(growable: false);
      final allPercent =
          members.isNotEmpty &&
          members.every((s) => data.lines[s.index].percent);
      if (allPercent) {
        cfg = cfg.copyWith(
          min: cfg.min ?? 0.0,
          max: cfg.max ?? 1.0,
          format:
              cfg.format ??
              (cfg.decimals == null
                  ? (double v) => '${BuiChartFormat.trimmed(v * 100.0)}%'
                  : null),
        );
      }

      var ext = const BuiExtent();
      for (final m in members) {
        ext = ext.merge(data.lines[m.index].extent);
      }

      final isSplitVolume =
          widget.candles != null &&
          widget.candles!.mode.showsPrice &&
          members.isNotEmpty &&
          members.every((s) => s.part == BuiTrendCandlePart.volume);
      final extBounds = ext.forScale(cfg.scale);
      if (isSplitVolume && extBounds != null) {
        final maxV = extBounds.$2 > 0 ? extBounds.$2 * 5.0 : 1.0;
        cfg = cfg.copyWith(min: 0.0, max: maxV);
      }

      final scale = BuiNumericScale.nice(
        kind: cfg.scale,
        extent: extBounds,
        softMin: cfg.softMin,
        softMax: cfg.softMax,
        hardMin: cfg.min,
        hardMax: cfg.max,
        centeredZero: cfg.centeredZero,
        isTime: cfg.isTime,
        utcOffsetMinutes: cfg.utcOffsetMinutes,
        reverse: cfg.reverse,
      );

      final isRight = switch (cfg.placement) {
        BuiAxisPlacement.right => true,
        BuiAxisPlacement.auto => hasLeft,
        _ => false,
      };
      if (!isRight && cfg.isVisible) {
        hasLeft = true;
      }
      final axisColor = members.isNotEmpty
          ? members.first.color
          : colors.fallback;
      yAxes.add(
        _ResolvedYAxis(
          config: cfg,
          scale: scale,
          right: isRight,
          color: axisColor,
        ),
      );
    }

    final canvasBounds = Offset.zero & canvasSize;
    final pad = BuiAxisLabelsLayout.padding * scaleFactor;
    final zoneConfigs = <BuiAxisConfig>[
      effXAxis,
      for (final tz in widget.timezones.skip(1))
        BuiAxisConfig(
          placement: effXAxis.placement,
          grid: effXAxis.grid,
          border: effXAxis.border,
          min: effXAxis.min,
          max: effXAxis.max,
          isTime: effXAxis.isTime,
          utcOffsetMinutes: tz,
          reverse: effXAxis.reverse,
          decimals: effXAxis.decimals,
          format: effXAxis.format,
        ),
    ];

    if (!widget.vertical) {
      final xOnTop = effXAxis.placement == BuiAxisPlacement.top;
      final singleRowH = BuiAxisLabelsLayout.horizontalGutterHeight(
        effXAxis.copyWith(label: ''),
        metrics,
      );
      final xGutter =
          BuiAxisLabelsLayout.horizontalGutterHeight(effXAxis, metrics) +
          singleRowH * math.max(0, zoneConfigs.length - 1);
      final anyYTitle = yAxes.any(
        (ax) =>
            ax.config.isVisible &&
            ax.config.label != null &&
            ax.config.label!.isNotEmpty,
      );
      final topInset =
          pad +
          (anyYTitle ? BuiAxisLabelsLayout.labelHeight * scaleFactor : 0.0) +
          (xOnTop ? xGutter : 0.0);
      final bottomInset = pad + (xOnTop ? 0.0 : xGutter);
      final plotH = math.max(
        16.0,
        canvasBounds.height - topInset - bottomInset,
      );

      var leftAccum = 0.0;
      var rightAccum = 0.0;
      final rawYLabels = <(int, double, BuiAxisLabelsLayout)>[];
      for (var a = 0; a < yAxes.length; a++) {
        final ax = yAxes[a];
        if (!ax.config.isVisible) continue;
        final lbls = BuiAxisLabelsLayout.compute(
          scale: ax.scale,
          axis: ax.config,
          metrics: metrics,
          lengthPx: plotH,
          spacingPx: BuiAxisLabelsLayout.yTickSpacing,
          toLocalPx: (double f) => topInset + plotH * (1.0 - f),
        );
        final w = lbls.measureVerticalAxisWidth(ax.config, metrics);
        if (ax.right) {
          rawYLabels.add((a, rightAccum, lbls));
          rightAccum += w;
        } else {
          rawYLabels.add((a, leftAccum, lbls));
          leftAccum += w;
        }
      }

      final leftInset = pad + leftAccum;
      final rightInset = pad + rightAccum;
      final plotW = math.max(16.0, canvasBounds.width - leftInset - rightInset);

      final yLabels = <_AxisLabelsEntry>[
        for (final item in rawYLabels)
          _AxisLabelsEntry(
            axisIndex: item.$1,
            edge: yAxes[item.$1].right
                ? leftInset + plotW + item.$2
                : leftInset - item.$2,
            labels: item.$3,
          ),
      ];

      final xRows = <_TimeRowEntry>[
        for (var r = 0; r < zoneConfigs.length; r++)
          _TimeRowEntry(
            edge: xOnTop
                ? topInset - singleRowH * (r + 1)
                : topInset + plotH + singleRowH * r,
            labels: BuiAxisLabelsLayout.compute(
              scale: xScale,
              axis: zoneConfigs[r],
              metrics: metrics,
              lengthPx: plotW,
              spacingPx: BuiAxisLabelsLayout.xTickSpacing,
              toLocalPx: (double f) => leftInset + plotW * f,
            ),
          ),
      ];

      final plotRect = Rect.fromLTWH(leftInset, topInset, plotW, plotH);
      return _TrendLayout(
        canvasBounds: canvasBounds,
        plotRect: plotRect,
        logicalRect: plotRect,
        xScale: xScale,
        xAxis: effXAxis,
        yAxes: yAxes,
        xRows: xRows,
        yLabels: yLabels,
        series: plotted,
        totalFieldCount: fields.length,
        data: data,
        vertical: false,
        thresholds: widget.thresholds,
        scheme: widget.scheme,
        annotations: widget.annotations,
        exemplars: widget.exemplars,
        exemplarColor: widget.exemplarColor ?? _defaultExemplarColor,
        candles: widget.candles,
        chartTheme: chartTheme,
        graticuleSubdivisions: widget.graticuleSubdivisions,
      );
    } else {
      // Vertical orientation: X runs down the left edge, Y axes run horizontally.
      var topInset = pad;
      var bottomInset = pad;
      final yRowSpecs = <(int, bool, double)>[];
      for (var a = 0; a < yAxes.length; a++) {
        final ax = yAxes[a];
        if (!ax.config.isVisible) continue;
        final g = BuiAxisLabelsLayout.horizontalGutterHeight(
          ax.config,
          metrics,
        );
        if (ax.right) {
          yRowSpecs.add((a, true, topInset));
          topInset += g;
        } else {
          yRowSpecs.add((a, false, bottomInset));
          bottomInset += g;
        }
      }
      if (effXAxis.isVisible &&
          effXAxis.label != null &&
          effXAxis.label!.isNotEmpty) {
        topInset += BuiAxisLabelsLayout.labelHeight * scaleFactor;
      }

      final plotH = math.max(
        16.0,
        canvasBounds.height - topInset - bottomInset,
      );
      var leftInset = pad;
      final xRows = <_TimeRowEntry>[];
      for (final zCfg in zoneConfigs) {
        final lbls = BuiAxisLabelsLayout.compute(
          scale: xScale,
          axis: zCfg,
          metrics: metrics,
          lengthPx: plotH,
          spacingPx: BuiAxisLabelsLayout.yTickSpacing,
          toLocalPx: (double f) => topInset + plotH * f,
        );
        leftInset += lbls.measureVerticalAxisWidth(effXAxis, metrics);
        xRows.add(_TimeRowEntry(edge: leftInset, labels: lbls));
      }
      final plotW = math.max(16.0, canvasBounds.width - leftInset - pad);

      final yLabels = <_AxisLabelsEntry>[
        for (final spec in yRowSpecs)
          _AxisLabelsEntry(
            axisIndex: spec.$1,
            edge: spec.$2 ? spec.$3 : (topInset + plotH + spec.$3 - pad),
            labels: BuiAxisLabelsLayout.compute(
              scale: yAxes[spec.$1].scale,
              axis: yAxes[spec.$1].config,
              metrics: metrics,
              lengthPx: plotW,
              spacingPx: BuiAxisLabelsLayout.xTickSpacing,
              toLocalPx: (double f) => leftInset + plotW * f,
            ),
          ),
      ];

      final plotRect = Rect.fromLTWH(leftInset, topInset, plotW, plotH);
      final logicalRect = Rect.fromLTWH(leftInset, topInset, plotH, plotW);
      return _TrendLayout(
        canvasBounds: canvasBounds,
        plotRect: plotRect,
        logicalRect: logicalRect,
        xScale: xScale,
        xAxis: effXAxis,
        yAxes: yAxes,
        xRows: xRows,
        yLabels: yLabels,
        series: plotted,
        totalFieldCount: fields.length,
        data: data,
        vertical: true,
        thresholds: widget.thresholds,
        scheme: widget.scheme,
        annotations: widget.annotations,
        exemplars: widget.exemplars,
        exemplarColor: widget.exemplarColor ?? _defaultExemplarColor,
        candles: widget.candles,
        chartTheme: chartTheme,
        graticuleSubdivisions: widget.graticuleSubdivisions,
      );
    }
  }

  BuiTooltipPayload? _resolveHover(Offset cursor, _TrendLayout layout) {
    if (!layout.plotRect.contains(cursor)) return null;
    final logical = layout.toLogical(cursor);
    final scaleFactor = layout.chartTheme.metrics.scale;
    final markReach = 7.0 * scaleFactor;
    final markerH = 8.0 * scaleFactor;

    // 1. Check annotations near bottom edge
    if ((layout.logicalRect.bottom - logical.dy) <= markerH + markReach) {
      for (var i = 0; i < layout.annotations.length; i++) {
        final note = layout.annotations[i];
        final startPx = layout.mapLogicalX(note.time);
        final hit = note.end != null
            ? (logical.dx >= startPx &&
                  logical.dx <= layout.mapLogicalX(note.end!))
            : ((startPx - logical.dx).abs() <= markReach);
        if (hit) {
          final when = note.end != null
              ? '${layout.xAxis.formatValue(note.time)} – ${layout.xAxis.formatValue(note.end!)}'
              : layout.xAxis.formatValue(note.time);
          return BuiTooltipPayload(
            localAnchor: cursor,
            viewportSize: layout.canvasBounds.size,
            title: note.title,
            accentColor: note.color ?? _defaultNoteColor,
            rows: <BuiTooltipRow>[
              BuiTooltipRow(label: 'Time', value: when),
              if (note.text.isNotEmpty)
                BuiTooltipRow(label: 'Note', value: note.text),
            ],
          );
        }
      }
    }

    // 2. Check exemplars
    if (layout.yAxes.isNotEmpty) {
      for (var i = 0; i < layout.exemplars.length; i++) {
        final ex = layout.exemplars[i];
        final dx = (layout.mapLogicalX(ex.$1) - logical.dx).abs();
        final dy = (layout.mapLogicalY(0, ex.$2) - logical.dy).abs();
        if (math.max(dx, dy) <= markReach) {
          return BuiTooltipPayload(
            localAnchor: cursor,
            viewportSize: layout.canvasBounds.size,
            title: 'Exemplar',
            accentColor: layout.exemplarColor,
            rows: <BuiTooltipRow>[
              BuiTooltipRow(
                label: 'Time',
                value: layout.xAxis.formatValue(ex.$1),
              ),
              BuiTooltipRow(
                label: 'Value',
                value: layout.yAxes.first.config.formatValue(ex.$2),
              ),
            ],
          );
        }
      }
    }

    // 3. Regular X / bucket hover
    int? hitIndex;
    if (layout.data.ends.isEmpty) {
      hitIndex = layout.nearestXIndex(logical.dx);
    } else {
      for (var i = 0; i < layout.data.xs.length; i++) {
        final left = layout.mapLogicalX(layout.data.xs[i]);
        final right = i < layout.data.ends.length
            ? layout.mapLogicalX(layout.data.ends[i])
            : left;
        if (logical.dx >= left && logical.dx <= right) {
          hitIndex = i;
          break;
        }
      }
    }
    if (hitIndex == null) return null;

    int? singleSeriesIdx;
    if (widget.tooltip.mode == BuiTooltipMode.single) {
      var bestGap = double.infinity;
      for (final s in layout.series) {
        if (s.hidden || s.style.hideFrom.tooltip) continue;
        final vals = layout.data.lines[s.index].values;
        if (hitIndex >= vals.length || !vals[hitIndex].isFinite) continue;
        final gap =
            (layout.mapLogicalY(s.axisIndex, vals[hitIndex]) - logical.dy)
                .abs();
        if (gap < bestGap) {
          bestGap = gap;
          singleSeriesIdx = s.index;
        }
      }
    }

    return _buildTooltipAtIndex(hitIndex, singleSeriesIdx, cursor, layout);
  }

  BuiTooltipPayload? _buildTooltipAtIndex(
    int index,
    int? singleSeriesIdx,
    Offset localAnchor,
    _TrendLayout layout,
  ) {
    if (index < 0 || index >= layout.data.xs.length) return null;
    final xVal = layout.data.xs[index];
    if (!xVal.isFinite) return null;

    final rows = <BuiTooltipRow>[];
    for (final s in layout.series) {
      if (s.hidden || s.style.hideFrom.tooltip) continue;
      if (widget.tooltip.mode == BuiTooltipMode.single &&
          singleSeriesIdx != null &&
          s.index != singleSeriesIdx) {
        continue;
      }
      final rawList = layout.data.lines[s.index].raw;
      if (index >= rawList.length) continue;
      final rawVal = rawList[index];
      if (!rawVal.isFinite) continue;
      if (widget.tooltip.hideZeros && rawVal == 0.0) continue;

      final formatted =
          (!layout.data.lines[s.index].percent &&
              s.axisIndex < layout.yAxes.length)
          ? layout.yAxes[s.axisIndex].config.formatValue(rawVal)
          : BuiChartFormat.trimmed(rawVal);
      rows.add(
        BuiTooltipRow(
          color: s.color,
          label: s.name,
          value: formatted,
          numericValue: rawVal,
          highlighted: singleSeriesIdx == s.index,
        ),
      );
    }
    if (rows.isEmpty) return null;

    final title = index < layout.data.ends.length
        ? '${layout.xAxis.formatValue(xVal)} - ${layout.xAxis.formatValue(layout.data.ends[index])}'
        : layout.xAxis.formatValue(xVal);

    return BuiTooltipPayload(
      localAnchor: localAnchor,
      viewportSize: layout.canvasBounds.size,
      title: title,
      rows: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final mergedListenables = Listenable.merge(<Listenable>[
      _controller,
      if (widget.data.listenable != null) widget.data.listenable!,
    ]);

    return ListenableBuilder(
      listenable: mergedListenables,
      builder: (BuildContext context, _) {
        final rows = widget.data.rows;
        final (xAcc, resolvedFields) = _resolveFields(chartTheme.colors);
        if (xAcc == null || resolvedFields.isEmpty || rows.isEmpty) {
          return const BuiChartEmptyState();
        }

        final computed = _computeData(
          rows,
          xAcc,
          widget.ends,
          resolvedFields,
          _controller.hiddenSeries,
          widget.compareShift ?? 0.0,
        );
        if (!computed.ascending) {
          return const BuiChartErrorState(message: _unsortedMessage);
        }

        // Check if any finite x exists
        if (!computed.xs.any((double v) => v.isFinite)) {
          return const BuiChartEmptyState();
        }

        final zoomOverride = widget.vertical
            ? _controller.zoomY
            : _controller.zoomX;

        final canvasPane = Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final w = math.max(
                1.0,
                constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0,
              );
              final h = math.max(
                1.0,
                constraints.maxHeight.isFinite ? constraints.maxHeight : 240.0,
              );
              final canvasSize = Size(w, h);
              final layout = _buildLayout(
                canvasSize: canvasSize,
                chartTheme: chartTheme,
                fields: resolvedFields,
                data: computed,
                hidden: _controller.hiddenSeries,
                zoomDomainOverride: zoomOverride,
              );

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _TrendEnginePainter(
                  layout: layout,
                  controller: _controller,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  BuiChartCrosshairAndTooltipOverlay(
                    controller: _controller,
                    plotRect: layout.plotRect,
                    tooltipConfig: widget.tooltip,
                  ),
                ],
              );

              final dummyYScale = layout.yAxes.isNotEmpty
                  ? layout.yAxes.first.scale
                  : BuiNumericScale.nice();

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) {
                  if (_controller.isDragging) return;
                  if (!layout.plotRect.contains(e.localPosition)) {
                    _controller.clearHover();
                    return;
                  }
                  final payload = _resolveHover(e.localPosition, layout);
                  if (payload == null) {
                    _controller.clearHover();
                  } else {
                    final logical = layout.toLogical(e.localPosition);
                    final idx = layout.nearestXIndex(logical.dx);
                    _controller.setHover(
                      localPosition: e.localPosition,
                      pointIndex: idx,
                      seriesIndex: widget.tooltip.mode == BuiTooltipMode.single
                          ? layout.series
                                .where(
                                  (s) =>
                                      !s.hidden &&
                                      payload.rows.any(
                                        (r) => r.label == s.name,
                                      ),
                                )
                                .firstOrNull
                                ?.index
                          : null,
                      tooltip: payload,
                    );
                  }
                },
                onExit: (_) => _controller.clearHover(),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent e) {
                    if (widget.enableZoomAndSelect &&
                        e.buttons == kPrimaryMouseButton &&
                        layout.plotRect.contains(e.localPosition)) {
                      final now = DateTime.now();
                      if (_lastPrimaryDownTime != null &&
                          _lastPrimaryDownPos != null &&
                          now
                                  .difference(_lastPrimaryDownTime!)
                                  .inMilliseconds <=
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
                    if (widget.enableZoomAndSelect &&
                        signal is PointerScrollEvent) {
                      _controller.handleCartesianWheelZoom(
                        event: signal,
                        plotRect: layout.plotRect,
                        xScale: widget.vertical ? null : layout.xScale,
                        yScale: widget.vertical ? layout.xScale : null,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: widget.enableZoomAndSelect
                        ? (DragStartDetails d) {
                            if (!layout.plotRect.contains(d.localPosition)) {
                              return;
                            }
                            final pan =
                                HardwareKeyboard.instance.isShiftPressed &&
                                _controller.isZoomed;
                            _controller.beginDrag(d.localPosition, pan: pan);
                          }
                        : null,
                    onPanUpdate: widget.enableZoomAndSelect
                        ? (DragUpdateDetails d) => _controller.updateDrag(
                            d.localPosition,
                            plotRect: layout.plotRect,
                            xScale: widget.vertical ? null : layout.xScale,
                            yScale: widget.vertical ? layout.xScale : null,
                          )
                        : null,
                    onPanEnd: widget.enableZoomAndSelect
                        ? (_) {
                            final selected = _controller.endCartesianDrag(
                              plotRect: layout.plotRect,
                              xScale: widget.vertical
                                  ? dummyYScale
                                  : layout.xScale,
                              yScale: widget.vertical
                                  ? layout.xScale
                                  : dummyYScale,
                              onSelect: widget.vertical
                                  ? (BuiSelectedRange r) {
                                      if (r.y != null) {
                                        widget.onSelect?.call(
                                          BuiSelectedRange(x: r.y!),
                                        );
                                      }
                                    }
                                  : widget.onSelect,
                            );
                            if (selected != null) {
                              _controller.clearHover();
                            }
                          }
                        : null,
                    child: surface,
                  ),
                ),
              );

              final visibleSeriesNames = layout.series
                  .where((s) => !s.hidden && !s.style.hideFrom.legend)
                  .map((s) => s.name)
                  .toList(growable: false);
              final summary = visibleSeriesNames.isNotEmpty
                  ? '${visibleSeriesNames.length} series (${visibleSeriesNames.take(4).join(', ')}), ${computed.xs.length} samples'
                  : '${computed.xs.length} samples';

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue: summary,
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                onKeyEvent: (widget.keyboard && computed.xs.isNotEmpty)
                    ? (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: computed.xs.length,
                            onActivateIndex: (int nextIdx) {
                              final lx = layout.mapLogicalX(
                                computed.centerAt(nextIdx),
                              );
                              final anchor = layout.toScreen(
                                Offset(lx, layout.logicalRect.top + 12.0),
                              );
                              final tip = _buildTooltipAtIndex(
                                nextIdx,
                                _controller.hoveredSeriesIndex,
                                anchor,
                                layout,
                              );
                              _controller.setHover(
                                localPosition: anchor,
                                pointIndex: nextIdx,
                                seriesIndex: _controller.hoveredSeriesIndex,
                                tooltip: tip,
                              );
                            },
                          )
                    : null,
                child: surface,
              );
            },
          ),
        );

        // Legend entries
        final legendEntries = <BuiLegendSeriesEntry>[];
        if (widget.legend.isVisible) {
          for (var i = 0; i < resolvedFields.length; i++) {
            final f = resolvedFields[i];
            if (f.style.hideFrom.viz || f.style.hideFrom.legend) continue;
            final name = f.name ?? 'Series ${i + 1}';
            final color = f.color ?? chartTheme.colors.series(i);
            legendEntries.add(
              BuiLegendSeriesEntry(
                index: i,
                name: name,
                color: color,
                hidden: _controller.isSeriesHidden(i),
                values: computed.lines[i].raw,
              ),
            );
          }
        }

        if (legendEntries.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane],
          );
        }

        final legendWidget = BuiChartLegend(
          config: widget.legend,
          entries: legendEntries,
          onToggleSeries: (int idx, {required bool append}) => _controller
              .toggleLegendSeries(idx, resolvedFields.length, append: append),
        );

        if (widget.legend.isOnRight) {
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints rowConstraints) {
              final rawWidth =
                  (widget.legend.width ??
                      (widget.legend.mode == BuiLegendMode.table
                          ? 236.0
                          : 136.0)) *
                  chartTheme.metrics.scale;
              final boundedWidth = rowConstraints.maxWidth.isFinite
                  ? rawWidth
                        .clamp(
                          64.0,
                          math.max(64.0, rowConstraints.maxWidth * 0.45),
                        )
                        .toDouble()
                  : rawWidth;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  canvasPane,
                  SizedBox(width: boundedWidth, child: legendWidget),
                ],
              );
            },
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[canvasPane, legendWidget],
        );
      },
    );
  }
}

class _TrendEnginePainter extends CustomPainter {
  _TrendEnginePainter({required this.layout, required this.controller})
    : super(repaint: controller);

  static const double _bandOpacity = 0.35;
  static const double _thresholdLineAlpha = 0.70;
  static const double _thresholdAreaAlpha = 0.15;
  static const double _hoverAlpha = 0.40;
  static const Color _defaultNoteColor = Color(0xFF00D3FF);

  final _TrendLayout layout;
  final BuiChartInteractionController controller;

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrid(canvas);

    final pointValueLabels = <(String, Offset)>[];
    canvas
      ..save()
      ..clipRect(layout.plotRect);

    _paintThresholds(canvas);
    _paintCandles(canvas);

    for (final s in layout.series) {
      if (s.hidden || s.part != null) continue;
      _paintSeries(canvas, s);
    }
    for (final s in layout.series) {
      if (s.hidden || s.part != null) continue;
      _paintPoints(canvas, s, pointValueLabels);
    }
    _paintMarks(canvas);
    _paintHoverHighlight(canvas);

    canvas.restore();

    final metrics = layout.chartTheme.metrics;
    final fontSize =
        BuiAxisLabelsLayout.textSize * metrics.scale * metrics.textScale;
    for (final item in pointValueLabels) {
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        item.$1,
        item.$2,
        metrics: metrics,
        color: layout.chartTheme.frame.mutedForeground,
        fontSize: fontSize,
        align: TextAlign.center,
      );
    }

    _paintLabels(canvas);
  }

  double _columnGap() {
    double? prev;
    var gap = layout.logicalRect.width;
    for (final x in layout.data.xs) {
      if (!x.isFinite) continue;
      final at = layout.mapLogicalX(x);
      if (prev != null) {
        final d = at - prev;
        if (d > 0 && d < gap) gap = d;
      }
      prev = at;
    }
    return gap;
  }

  void _paintGrid(Canvas canvas) {
    final px = layout.chartTheme.metrics.px;
    final gridPaint = Paint()
      ..color = layout.chartTheme.frame.chartGrid
      ..strokeWidth = px;
    final borderPaint = Paint()
      ..color = layout.chartTheme.frame.border
      ..strokeWidth = px;

    final plot = layout.plotRect;

    if (layout.xAxis.grid && layout.xRows.isNotEmpty) {
      for (final tick in layout.xRows.first.labels.ticks) {
        if (layout.vertical) {
          final y = tick.offsetPx.roundToDouble();
          if (y >= plot.top - 0.5 && y <= plot.bottom + 0.5) {
            canvas.drawLine(
              Offset(plot.left, y),
              Offset(plot.right, y),
              gridPaint,
            );
          }
        } else {
          final x = tick.offsetPx.roundToDouble();
          if (x >= plot.left - 0.5 && x <= plot.right + 0.5) {
            canvas.drawLine(
              Offset(x, plot.top),
              Offset(x, plot.bottom),
              gridPaint,
            );
          }
        }
      }
    }

    final gridYEntry = layout.yLabels
        .where((e) => layout.yAxes[e.axisIndex].config.grid)
        .firstOrNull;
    if (gridYEntry != null) {
      for (final tick in gridYEntry.labels.ticks) {
        if (layout.vertical) {
          final x = tick.offsetPx.roundToDouble();
          if (x >= plot.left - 0.5 && x <= plot.right + 0.5) {
            canvas.drawLine(
              Offset(x, plot.top),
              Offset(x, plot.bottom),
              gridPaint,
            );
          }
        } else {
          final y = tick.offsetPx.roundToDouble();
          if (y >= plot.top - 0.5 && y <= plot.bottom + 0.5) {
            canvas.drawLine(
              Offset(plot.left, y),
              Offset(plot.right, y),
              gridPaint,
            );
          }
        }
      }
    }

    // Optional CRT oscilloscope graticule crosshair subdivisions
    if (layout.graticuleSubdivisions) {
      final subPaint = Paint()
        ..color = layout.chartTheme.frame.border
        ..strokeWidth = px;
      final midX = plot.center.dx.roundToDouble();
      final midY = plot.center.dy.roundToDouble();
      canvas
        ..drawLine(Offset(plot.left, midY), Offset(plot.right, midY), subPaint)
        ..drawLine(Offset(midX, plot.top), Offset(midX, plot.bottom), subPaint);
      const ticks = 40;
      final tickHalf = 2.5 * layout.chartTheme.metrics.scale;
      for (var i = 1; i < ticks; i++) {
        final gx = plot.left + plot.width * (i / ticks);
        final gy = plot.top + plot.height * (i / ticks);
        canvas
          ..drawLine(
            Offset(gx, midY - tickHalf),
            Offset(gx, midY + tickHalf),
            subPaint,
          )
          ..drawLine(
            Offset(midX - tickHalf, gy),
            Offset(midX + tickHalf, gy),
            subPaint,
          );
      }
    }

    if (layout.xAxis.isVisible && layout.xAxis.border) {
      if (layout.vertical) {
        canvas.drawLine(plot.topLeft, plot.bottomLeft, borderPaint);
      } else {
        final y = layout.xAxis.placement == BuiAxisPlacement.top
            ? plot.top
            : plot.bottom;
        canvas.drawLine(
          Offset(plot.left, y),
          Offset(plot.right, y),
          borderPaint,
        );
      }
    }

    for (final yLbl in layout.yLabels) {
      final ax = layout.yAxes[yLbl.axisIndex];
      if (ax.config.border) {
        if (layout.vertical) {
          final y = ax.right ? plot.top : plot.bottom;
          canvas.drawLine(
            Offset(plot.left, y),
            Offset(plot.right, y),
            borderPaint,
          );
        } else {
          canvas.drawLine(
            Offset(yLbl.edge, plot.top),
            Offset(yLbl.edge, plot.bottom),
            borderPaint,
          );
        }
      }
    }
  }

  (double, double) _seriesDomain(_PlottedSeries s) {
    final ax = layout.yAxes[s.axisIndex];
    final ext =
        BuiExtent.of(
          layout.data.lines[s.index].values,
        ).forScale(ax.config.scale) ??
        const (0.0, 100.0);
    return (
      ax.config.min ?? ax.config.softMin ?? ext.$1,
      ax.config.max ?? ax.config.softMax ?? ext.$2,
    );
  }

  BuiThresholds _effectiveThresholds(_PlottedSeries s) {
    return s.thresholds ??
        layout.thresholds ??
        BuiThresholds.fallback(layout.chartTheme.colors);
  }

  static (Color, Color) _huePair(Color color, double alpha, bool dark) {
    HSLColor spin(HSLColor c, double deg) {
      var h = (c.hue + deg) % 360.0;
      if (h < 0) h += 360.0;
      return c.withHue(h);
    }

    HSLColor lighten(HSLColor c, double delta) =>
        c.withLightness((c.lightness + delta).clamp(0.0, 1.0));
    HSLColor saturate(HSLColor c, double delta) =>
        c.withSaturation((c.saturation + delta).clamp(0.0, 1.0));

    final base = HSLColor.fromColor(color);
    var low = lighten(spin(base, -25.0), -0.05);
    if (dark) low = lighten(low, -0.10);
    final highHsl = lighten(saturate(spin(base, 20.0), 0.20), 0.15);
    return (
      highHsl.toColor().withValues(alpha: alpha),
      low.toColor().withValues(alpha: alpha),
    );
  }

  static Color _withAlpha(Color c, double alpha) =>
      c.a < 1.0 ? c : c.withValues(alpha: alpha);

  Shader? _buildVerticalShader(Color top, Color bottom) {
    final plot = layout.plotRect;
    if (layout.vertical) {
      return ui.Gradient.linear(
        Offset(plot.left, plot.top),
        Offset(plot.right, plot.top),
        <Color>[bottom, top],
      );
    }
    return ui.Gradient.linear(
      Offset(plot.left, plot.top),
      Offset(plot.left, plot.bottom),
      <Color>[top, bottom],
    );
  }

  Shader? _buildStopsShader(
    _PlottedSeries s,
    double alpha, {
    required bool forceThresholds,
  }) {
    final axScale = layout.yAxes[s.axisIndex].scale;
    final range = _seriesDomain(s);
    final effScheme = forceThresholds ? null : (s.scheme ?? layout.scheme);

    final paired = <(double, Color)>[];

    if (effScheme != null) {
      final stops = effScheme.stopsIn(layout.chartTheme.colors);
      if (stops.isEmpty) return null;
      if (stops.length == 1) {
        final single = _withAlpha(stops.first, alpha);
        return _buildVerticalShader(single, single);
      }
      final last = stops.length - 1;
      for (var i = 0; i < stops.length; i++) {
        final val = range.$1 + (range.$2 - range.$1) * (i / last);
        final f = axScale.fraction(val);
        paired.add((
          f.isFinite ? f.clamp(0.0, 1.0) : 0.0,
          _withAlpha(stops[i], alpha),
        ));
      }
      // Skia/Impeller requires non-decreasing colorStops; reversed axes
      // produce descending fractions so sort ascending by stop position.
      paired.sort((a, b) => a.$1.compareTo(b.$1));
    } else {
      final thresh = _effectiveThresholds(s);
      if (thresh.steps.isEmpty) return null;
      // Build stepped discrete gradient stops in unreversed domain order,
      // then mirror and reverse if the axis is inverted so stops stay ascending.
      var prevT = 0.0;
      var prevColor = _withAlpha(thresh.steps.first.$2, alpha);
      for (var i = 1; i < thresh.steps.length; i++) {
        final stepVal = thresh.stepValue(thresh.steps[i].$1, range);
        final rawF = axScale.fraction(stepVal);
        final clampedF = rawF.isFinite ? rawF.clamp(0.0, 1.0) : 0.0;
        final t = axScale.reverse ? (1.0 - clampedF) : clampedF;
        if (t > prevT + 1e-5) {
          paired
            ..add((prevT, prevColor))
            ..add(((t - 1e-5).clamp(prevT, 1.0), prevColor));
          prevT = t;
        }
        prevColor = _withAlpha(thresh.steps[i].$2, alpha);
      }
      paired
        ..add((prevT, prevColor))
        ..add((1.0, prevColor));
      if (axScale.reverse) {
        final mirrored = <(double, Color)>[
          for (var i = paired.length - 1; i >= 0; i--)
            ((1.0 - paired[i].$1).clamp(0.0, 1.0), paired[i].$2),
        ];
        paired
          ..clear()
          ..addAll(mirrored);
      }
    }

    if (paired.isEmpty) return null;
    if (paired.length == 1) {
      return _buildVerticalShader(paired.first.$2, paired.first.$2);
    }

    final colors = <Color>[for (final entry in paired) entry.$2];
    final pos = <double>[for (final entry in paired) entry.$1];

    final plot = layout.plotRect;
    if (layout.vertical) {
      return ui.Gradient.linear(
        Offset(plot.left, plot.top),
        Offset(plot.right, plot.top),
        colors,
        pos,
      );
    }
    // Bottom-to-top domain fractions mapped onto plot.bottom -> plot.top
    return ui.Gradient.linear(
      Offset(plot.left, plot.bottom),
      Offset(plot.left, plot.top),
      colors,
      pos,
    );
  }

  (Color, Shader?) _lineInk(_PlottedSeries s) {
    final style = s.style;
    if (style.thresholdsStyle == BuiTrendThresholdsStyle.series) {
      return (s.color, _buildStopsShader(s, 1.0, forceThresholds: true));
    }
    return switch (style.gradient) {
      BuiTrendGradientMode.scheme => (
        s.color,
        _buildStopsShader(s, 1.0, forceThresholds: false),
      ),
      BuiTrendGradientMode.hue => () {
        final pair = _huePair(s.color, 1.0, layout.chartTheme.isDark);
        return (s.color, _buildVerticalShader(pair.$1, pair.$2));
      }(),
      BuiTrendGradientMode.none ||
      BuiTrendGradientMode.opacity => (s.color, null),
    };
  }

  (Color, Shader?)? _fillInk(_PlottedSeries s, double opacity) {
    final style = s.style;
    if (style.thresholdsStyle == BuiTrendThresholdsStyle.series) {
      if (opacity <= 0.0) return null;
      return (
        _withAlpha(s.color, opacity),
        _buildStopsShader(s, opacity, forceThresholds: true),
      );
    }
    return switch (style.gradient) {
      BuiTrendGradientMode.opacity => (
        s.color.withValues(alpha: opacity),
        _buildVerticalShader(
          s.color.withValues(alpha: opacity),
          s.color.withValues(alpha: 0.0),
        ),
      ),
      BuiTrendGradientMode.hue => () {
        final pair = _huePair(s.color, opacity, layout.chartTheme.isDark);
        return (pair.$1, _buildVerticalShader(pair.$1, pair.$2));
      }(),
      BuiTrendGradientMode.scheme => (
        _withAlpha(s.color, opacity),
        _buildStopsShader(s, opacity, forceThresholds: false),
      ),
      BuiTrendGradientMode.none =>
        opacity > 0.0 ? (_withAlpha(s.color, opacity), null) : null,
    };
  }

  Path _mapPathIfVertical(Path logicalPath) {
    if (!layout.vertical) return logicalPath;
    // Transform `(lx, ly)` -> `(plot.left + logical.bottom - ly, plot.top + lx - logical.left)`
    // x' = -y + (plot.left + logical.bottom)
    // y' =  x + (plot.top - logical.left)
    final tx = layout.plotRect.left + layout.logicalRect.bottom;
    final ty = layout.plotRect.top - layout.logicalRect.left;
    final m = Float64List.fromList(<double>[
      0.0, 1.0, 0.0, 0.0, // col 0: x contributes to y'
      -1.0, 0.0, 0.0, 0.0, // col 1: -y contributes to x'
      0.0, 0.0, 1.0, 0.0,
      tx, ty, 0.0, 1.0,
    ]);
    return logicalPath.transform(m);
  }

  void _strokeStyled(
    Canvas canvas,
    Path logicalPath, {
    required Color color,
    Shader? shader,
    required double width,
    required BuiLineStyle lineStyle,
  }) {
    if (width <= 0.0) return;
    final mapped = _mapPathIfVertical(logicalPath);
    if (shader == null) {
      BuiAxesAndGridPainter.paintStyledPath(
        canvas,
        mapped,
        color: color,
        strokeWidth: width,
        lineStyle: lineStyle,
      );
      return;
    }
    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (lineStyle.isSolid) {
      canvas.drawPath(mapped, paint);
      return;
    }
    final pattern = lineStyle.dotGap != null
        ? <double>[math.max(1.0, width), lineStyle.dotGap!]
        : (lineStyle.dashPattern ?? const <double>[10.0, 10.0]);
    final dashed = Path();
    for (final metric in mapped.computeMetrics()) {
      var dist = 0.0;
      var draw = true;
      var pIdx = 0;
      while (dist < metric.length) {
        final seg = math.max(1.0, pattern[pIdx % pattern.length]);
        final next = math.min(metric.length, dist + seg);
        if (draw) {
          dashed.addPath(metric.extractPath(dist, next), Offset.zero);
        }
        dist = next;
        draw = !draw;
        pIdx++;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  void _fillPath(Canvas canvas, Path logicalPath, (Color, Shader?) fill) {
    final mapped = _mapPathIfVertical(logicalPath);
    final paint = Paint()..style = PaintingStyle.fill;
    if (fill.$2 != null) {
      paint.shader = fill.$2;
    } else {
      paint.color = fill.$1;
    }
    canvas.drawPath(mapped, paint);
  }

  void _paintThresholds(Canvas canvas) {
    final scaleFactor = layout.chartTheme.metrics.scale;
    for (var a = 0; a < layout.yAxes.length; a++) {
      final s = layout.series
          .where(
            (ser) =>
                !ser.hidden &&
                ser.axisIndex == a &&
                ser.style.thresholdsStyle != BuiTrendThresholdsStyle.off,
          )
          .firstOrNull;
      if (s == null) continue;
      final mode = s.style.thresholdsStyle;
      final thresh = _effectiveThresholds(s);
      final range = _seriesDomain(s);

      if (mode.showsArea) {
        final shader = _buildStopsShader(
          s,
          _thresholdAreaAlpha,
          forceThresholds: true,
        );
        final rectPath = Path()..addRect(layout.logicalRect);
        _fillPath(canvas, rectPath, (
          _withAlpha(s.color, _thresholdAreaAlpha),
          shader,
        ));
      }

      final dashed = mode.lineIsDashed;
      if (dashed != null) {
        for (var i = 1; i < thresh.steps.length; i++) {
          final step = thresh.steps[i];
          final y = layout.mapLogicalY(a, thresh.stepValue(step.$1, range));
          final linePath = Path()
            ..moveTo(layout.logicalRect.left, y)
            ..lineTo(layout.logicalRect.right, y);
          _strokeStyled(
            canvas,
            linePath,
            color: _withAlpha(step.$2, _thresholdLineAlpha),
            width: 2.0 * scaleFactor,
            lineStyle: dashed
                ? BuiLineStyle.dashedStyle
                : BuiLineStyle.solidStyle,
          );
        }
      }
    }
  }

  void _paintSeries(Canvas canvas, _PlottedSeries s) {
    final style = s.style;
    final line = layout.data.lines[s.index];
    final scaleFactor = layout.chartTheme.metrics.scale;

    if (style.drawStyle == BuiTrendDrawStyle.points) return;
    if (style.drawStyle == BuiTrendDrawStyle.bars) {
      _paintBars(canvas, s, line);
      return;
    }
    if (style.transform == BuiTrendValueTransform.constant) {
      final constVal = line.values.where((v) => v.isFinite).firstOrNull;
      if (constVal == null) return;
      final y = layout.mapLogicalY(s.axisIndex, constVal);
      final p = Path()
        ..moveTo(layout.logicalRect.left, y)
        ..lineTo(layout.logicalRect.right, y);
      final ink = _lineInk(s);
      _strokeStyled(
        canvas,
        p,
        color: ink.$1,
        shader: ink.$2,
        width: style.lineWidth * scaleFactor,
        lineStyle: style.lineStyle,
      );
      return;
    }

    final belowSeries = s.belowSeriesPos != null
        ? layout.series[s.belowSeriesPos!]
        : null;
    var opacity = style.fillOpacity;
    if (belowSeries != null && opacity == 0.0) {
      opacity = _bandOpacity;
    }
    final fill = _fillInk(s, opacity);
    final stroke = _lineInk(s);
    final strokeW = style.lineWidth * scaleFactor;
    final xs = layout.data.xs;
    final baseline = layout.yAxes[s.axisIndex].scale.baseline;

    double lowerValueAt(int idx) {
      if (belowSeries != null) {
        final bv = layout.data.lines[belowSeries.index].values;
        return idx < bv.length ? bv[idx] : double.nan;
      }
      return idx < line.base.length ? line.base[idx] : baseline;
    }

    _forEachRun(xs, line.values, style, (List<int> indices) {
      final topPts = <Offset>[
        for (final idx in indices)
          Offset(
            layout.mapLogicalX(xs[idx]),
            layout.mapLogicalY(s.axisIndex, line.values[idx]),
          ),
      ];
      if (fill != null && topPts.isNotEmpty) {
        final bottomPts = <Offset>[];
        var bounded = true;
        final lowerAxis = belowSeries?.axisIndex ?? s.axisIndex;
        for (var k = indices.length - 1; k >= 0; k--) {
          final lv = lowerValueAt(indices[k]);
          if (!lv.isFinite) {
            bounded = false;
            break;
          }
          bottomPts.add(
            Offset(
              layout.mapLogicalX(xs[indices[k]]),
              layout.mapLogicalY(lowerAxis, lv),
            ),
          );
        }
        if (bounded && bottomPts.isNotEmpty) {
          final areaPath = Path()..moveTo(topPts.first.dx, topPts.first.dy);
          _traceInterpolation(areaPath, topPts, style.interpolation);
          areaPath.lineTo(bottomPts.first.dx, bottomPts.first.dy);
          _traceInterpolation(
            areaPath,
            bottomPts,
            _reversedInterpolation(style.interpolation),
          );
          areaPath.close();
          _fillPath(canvas, areaPath, fill);
        }
      }
      if (strokeW > 0.0 && topPts.length > 1) {
        final linePath = Path()..moveTo(topPts.first.dx, topPts.first.dy);
        _traceInterpolation(linePath, topPts, style.interpolation);
        _strokeStyled(
          canvas,
          linePath,
          color: stroke.$1,
          shader: stroke.$2,
          width: strokeW,
          lineStyle: style.lineStyle,
        );
      }
    });
  }

  void _paintBars(Canvas canvas, _PlottedSeries s, _TrendLineData line) {
    final style = s.style;
    final scaleFactor = layout.chartTheme.metrics.scale;
    final col = _columnGap();
    final barW = math.max(
      1.0,
      math.min(style.barMaxWidth * scaleFactor, style.barWidthFactor * col),
    );
    final shift = switch (style.barAlignment) {
      BuiTrendBarAlignment.before => -barW,
      BuiTrendBarAlignment.center => -barW * 0.5,
      BuiTrendBarAlignment.after => 0.0,
    };
    final baseline = layout.yAxes[s.axisIndex].scale.baseline;
    final bodyPath = Path();
    var any = false;

    for (var i = 0; i < layout.data.xs.length && i < line.values.length; i++) {
      final x = layout.data.xs[i];
      final v = line.values[i];
      if (!x.isFinite || !v.isFinite) continue;
      final double left;
      final double right;
      if (i < layout.data.ends.length) {
        left = layout.mapLogicalX(x);
        right = layout.mapLogicalX(layout.data.ends[i]);
      } else {
        left = layout.mapLogicalX(x) + shift;
        right = left + barW;
      }
      final baseVal = i < line.base.length ? line.base[i] : baseline;
      final top = layout.mapLogicalY(s.axisIndex, v);
      final bottom = layout.mapLogicalY(s.axisIndex, baseVal);
      bodyPath.addRect(Rect.fromLTRB(left, top, right, bottom));
      any = true;
    }
    if (!any) return;

    final fill = _fillInk(s, style.fillOpacity);
    if (fill != null) {
      _fillPath(canvas, bodyPath, fill);
    }
    if (style.lineWidth > 0.0) {
      final stroke = _lineInk(s);
      _strokeStyled(
        canvas,
        bodyPath,
        color: stroke.$1,
        shader: stroke.$2,
        width: style.lineWidth * scaleFactor,
        lineStyle: BuiLineStyle.solidStyle,
      );
    }
  }

  void _paintPoints(
    Canvas canvas,
    _PlottedSeries s,
    List<(String, Offset)> labelsOut,
  ) {
    final style = s.style;
    final line = layout.data.lines[s.index];
    final xs = layout.data.xs;
    final scaleFactor = layout.chartTheme.metrics.scale;
    final diameter = math.max(style.pointSize, style.lineWidth) * scaleFactor;

    final bool drawAll = switch ((style.drawStyle, style.showPoints)) {
      (BuiTrendDrawStyle.points, _) || (_, BuiPointsMode.always) => true,
      (_, BuiPointsMode.never) ||
      (BuiTrendDrawStyle.bars, BuiPointsMode.auto) => false,
      (BuiTrendDrawStyle.line, BuiPointsMode.auto) => () {
        var shown = 0;
        for (var i = 0; i < xs.length && i < line.values.length; i++) {
          if (xs[i].isFinite && line.values[i].isFinite) shown++;
        }
        return shown <= layout.logicalRect.width / (diameter * 2.0);
      }(),
    };

    final drawIsolated =
        !drawAll &&
        style.showPoints == BuiPointsMode.auto &&
        style.drawStyle == BuiTrendDrawStyle.line &&
        !style.spanNulls.isAlways;

    bool isFiniteAt(int idx) =>
        idx >= 0 && idx < line.values.length && line.values[idx].isFinite;

    double? lastLabelRight;
    final gap = BuiAxisLabelsLayout.textGap * scaleFactor;
    final fontSize =
        BuiAxisLabelsLayout.textSize *
        scaleFactor *
        layout.chartTheme.metrics.textScale;

    for (var i = 0; i < xs.length && i < line.values.length; i++) {
      final x = xs[i];
      final val = line.values[i];
      if (!x.isFinite || !val.isFinite) continue;

      final logicalPt = Offset(
        layout.mapLogicalX(layout.data.centerAt(i)),
        layout.mapLogicalY(s.axisIndex, val),
      );
      final lonely = drawIsolated && !isFiniteAt(i - 1) && !isFiniteAt(i + 1);
      final drawn = drawAll || lonely;
      if (drawn) {
        final screenPt = layout.toScreen(logicalPt);
        canvas.drawCircle(screenPt, diameter * 0.5, Paint()..color = s.color);
      }

      if (style.showValues &&
          (drawn || style.drawStyle == BuiTrendDrawStyle.bars)) {
        final rawVal = i < line.raw.length ? line.raw[i] : val;
        final text = layout.yAxes[s.axisIndex].config.formatValue(rawVal);
        final halfW =
            BuiSceneGeom.textWidth(
              text,
              BuiAxisLabelsLayout.textSize,
              metrics: layout.chartTheme.metrics,
            ) *
            0.5;
        if (lastLabelRight == null ||
            logicalPt.dx - halfW > lastLabelRight + gap) {
          lastLabelRight = logicalPt.dx + halfW;
          final spot = layout.toScreen(logicalPt);
          final offset = diameter * 0.5 + gap;
          final place = layout.vertical
              ? Offset(spot.dx + offset + halfW, spot.dy - fontSize * 0.5)
              : Offset(spot.dx, spot.dy - offset - fontSize);
          labelsOut.add((text, place));
        }
      }
    }
  }

  void _paintCandles(Canvas canvas) {
    final look = layout.candles;
    if (look == null) return;

    _PlottedSeries? findPart(BuiTrendCandlePart part) =>
        layout.series.where((s) => !s.hidden && s.part == part).firstOrNull;

    List<double>? rawOf(_PlottedSeries? s) =>
        s != null ? layout.data.lines[s.index].raw : null;

    final openSeries = findPart(BuiTrendCandlePart.open);
    final closeSeries = findPart(BuiTrendCandlePart.close);
    final priceAnchor = openSeries ?? closeSeries;
    if (priceAnchor == null) return;
    final priceAxis = priceAnchor.axisIndex;

    final opens = rawOf(openSeries);
    final closes = rawOf(closeSeries);
    final highs = rawOf(findPart(BuiTrendCandlePart.high));
    final lows = rawOf(findPart(BuiTrendCandlePart.low));
    final volSeries = look.mode.showsVolume
        ? findPart(BuiTrendCandlePart.volume)
        : null;
    final volumes = rawOf(volSeries);

    double valAt(List<double>? list, int idx) =>
        (list != null && idx >= 0 && idx < list.length)
        ? list[idx]
        : double.nan;

    double openAt(int idx) =>
        opens != null ? valAt(opens, idx) : valAt(closes, math.max(0, idx - 1));

    double closeAt(int idx) => closes != null
        ? valAt(closes, idx)
        : valAt(opens, math.min(layout.data.xs.length - 1, idx + 1));

    final col = _columnGap();
    final width = math.max(1.0, (0.6 * col).roundToDouble());
    final px = layout.chartTheme.metrics.px;
    final stick = (width <= 12.0 ? 1.0 : 2.0) * px;
    final outline = stick;
    final half = (width * 0.5).floorToDouble();

    final bodies = <Path>[Path(), Path(), Path()];
    final volBars = <Path>[Path(), Path(), Path()];
    final hollow = Path();

    for (var i = 0; i < layout.data.xs.length; i++) {
      final x = layout.data.xs[i];
      final o = openAt(i);
      final c = closeAt(i);
      if (!x.isFinite || !o.isFinite || !c.isFinite) continue;

      final t = layout.mapLogicalX(x).roundToDouble();
      final inter = i == 0 ? 0.0 : (c - closeAt(i - 1)).sign;
      final intra = (c - o).abs() <= 1e-12 ? 0.0 : (c - o).sign;
      final direction = look.strategy == BuiCandleColorStrategy.closeClose
          ? inter
          : intra;
      final flatAsUp =
          !(i == 0 && look.strategy == BuiCandleColorStrategy.closeClose);
      final slot = (direction > 0.0 || (direction == 0.0 && flatAsUp))
          ? 0
          : (direction < 0.0 ? 1 : 2);

      if (volSeries != null) {
        final v = valAt(volumes, i);
        if (v.isFinite) {
          final top = layout
              .mapLogicalY(volSeries.axisIndex, v)
              .roundToDouble();
          final zero = layout
              .mapLogicalY(volSeries.axisIndex, 0.0)
              .roundToDouble();
          volBars[slot].addRect(
            Rect.fromLTWH(t - half, top, width, zero - top),
          );
        }
      }

      if (!look.mode.showsPrice) continue;

      final rawH = valAt(highs, i);
      final rawL = valAt(lows, i);
      final high = rawH.isFinite ? rawH : math.max(o, c);
      final low = rawL.isFinite ? rawL : math.min(o, c);

      final highPx = layout.mapLogicalY(priceAxis, high).roundToDouble();
      final lowPx = layout.mapLogicalY(priceAxis, low).roundToDouble();
      bodies[slot].addRect(
        Rect.fromLTWH(
          t - (stick * 0.5).floorToDouble(),
          highPx,
          stick,
          lowPx - highPx,
        ),
      );

      final openPx = layout.mapLogicalY(priceAxis, o).roundToDouble();
      final closePx = layout.mapLogicalY(priceAxis, c).roundToDouble();
      switch (look.style) {
        case BuiCandleStyle.candles:
          final top = math.min(openPx, closePx);
          final bodyH = math.max(1.0, (openPx - closePx).abs());
          bodies[slot].addRect(Rect.fromLTWH(t - half, top, width, bodyH));
          if (look.strategy == BuiCandleColorStrategy.closeClose &&
              intra >= 0.0 &&
              bodyH > outline * 2.0 &&
              width > outline * 2.0) {
            hollow.addRect(
              Rect.fromLTWH(
                t - half + outline,
                top + outline,
                width - outline * 2.0,
                bodyH - outline * 2.0,
              ),
            );
          }
        case BuiCandleStyle.ohlcBars:
          bodies[slot]
            ..addRect(Rect.fromLTWH(t - half, openPx, half, stick))
            ..addRect(Rect.fromLTWH(t, closePx, half, stick));
      }
    }

    final chartColors = layout.chartTheme.colors;
    final slotColors = <Color>[
      look.up ?? chartColors.good,
      look.down ?? chartColors.bad,
      look.flat ?? chartColors.neutral,
    ];
    for (var s = 0; s < 3; s++) {
      _fillPath(canvas, volBars[s], (
        slotColors[s].withValues(alpha: look.volumeAlpha),
        null,
      ));
    }
    for (var s = 0; s < 3; s++) {
      _fillPath(canvas, bodies[s], (slotColors[s], null));
    }
    _fillPath(canvas, hollow, (layout.chartTheme.frame.background, null));
  }

  void _paintMarks(Canvas canvas) {
    final scaleFactor = layout.chartTheme.metrics.scale;
    final markerH = 8.0 * scaleFactor;
    final half = markerH * 0.5 + 1.0 * scaleFactor;
    final markerTop = layout.logicalRect.bottom - markerH;

    for (final note in layout.annotations) {
      final color = note.color ?? _defaultNoteColor;
      final start = layout.mapLogicalX(note.time);
      if (note.end != null) {
        final stop = layout.mapLogicalX(note.end!);
        final band = Path()
          ..addRect(
            Rect.fromLTRB(
              start,
              layout.logicalRect.top,
              stop,
              layout.logicalRect.bottom,
            ),
          );
        _fillPath(canvas, band, (color.withValues(alpha: 0.12), null));
        final bar = Path()
          ..addRect(
            Rect.fromLTRB(start, markerTop, stop, layout.logicalRect.bottom),
          );
        _fillPath(canvas, bar, (color, null));
      } else {
        final line = Path()
          ..moveTo(start, layout.logicalRect.top)
          ..lineTo(start, layout.logicalRect.bottom);
        _strokeStyled(
          canvas,
          line,
          color: color.withValues(alpha: 0.80),
          width: 1.0 * scaleFactor,
          lineStyle: const BuiLineStyle.dash(<double>[4.0, 4.0]),
        );
        final tri = Path()
          ..moveTo(start, markerTop)
          ..lineTo(start + half, layout.logicalRect.bottom)
          ..lineTo(start - half, layout.logicalRect.bottom)
          ..close();
        _fillPath(canvas, tri, (color, null));
      }
    }

    if (layout.yAxes.isEmpty) return;
    for (final ex in layout.exemplars) {
      if (!ex.$1.isFinite || !ex.$2.isFinite) continue;
      final cx = layout.mapLogicalX(ex.$1);
      final cy = layout.mapLogicalY(0, ex.$2);
      final diamond = Path()
        ..moveTo(cx, cy - half)
        ..lineTo(cx + half, cy)
        ..lineTo(cx, cy + half)
        ..lineTo(cx - half, cy)
        ..close();
      _fillPath(canvas, diamond, (layout.exemplarColor, null));
    }
  }

  void _paintHoverHighlight(Canvas canvas) {
    final idx = controller.hoveredPointIndex;
    if (idx == null || idx < 0 || idx >= layout.data.xs.length) return;
    if (!layout.data.xs[idx].isFinite) return;

    final scaleFactor = layout.chartTheme.metrics.scale;
    final at = layout.mapLogicalX(layout.data.centerAt(idx));
    final cursorColor = layout.chartTheme.frame.mutedForeground.withValues(
      alpha: layout.data.ends.isEmpty ? 0.50 : 0.16,
    );

    final Rect logicalBand;
    if (idx < layout.data.ends.length) {
      final left = layout.mapLogicalX(layout.data.xs[idx]);
      final right = layout.mapLogicalX(layout.data.ends[idx]);
      logicalBand = Rect.fromLTRB(
        left,
        layout.logicalRect.top,
        right,
        layout.logicalRect.bottom,
      );
    } else {
      logicalBand = Rect.fromLTWH(
        at,
        layout.logicalRect.top,
        1.0 * layout.chartTheme.metrics.px,
        layout.logicalRect.height,
      );
    }
    canvas.drawRect(
      layout.toScreenRect(logicalBand),
      Paint()..color = cursorColor,
    );

    for (final s in layout.series) {
      if (s.hidden || s.part != null) continue;
      final vals = layout.data.lines[s.index].values;
      if (idx >= vals.length || !vals[idx].isFinite) continue;
      final focused =
          controller.hoveredSeriesIndex == null ||
          controller.hoveredSeriesIndex == s.index;
      final side =
          math.max(4.0, s.style.pointSize) *
          (focused ? 2.0 : 1.5) *
          scaleFactor;
      final center = layout.toScreen(
        Offset(at, layout.mapLogicalY(s.axisIndex, vals[idx])),
      );
      canvas
        ..drawCircle(
          center,
          side * 0.5,
          Paint()..color = s.color.withValues(alpha: _hoverAlpha),
        )
        ..drawCircle(
          center,
          side * 0.5,
          Paint()
            ..color = s.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0 * layout.chartTheme.metrics.px,
        );
    }
  }

  void _paintLabels(Canvas canvas) {
    final metrics = layout.chartTheme.metrics;
    final scale = metrics.scale;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
    final gap = BuiAxisLabelsLayout.textGap * scale;
    final pad = BuiAxisLabelsLayout.padding * scale;
    final muted = layout.chartTheme.frame.mutedForeground;

    if (layout.xAxis.isVisible) {
      final onTop = layout.xAxis.placement == BuiAxisPlacement.top;
      final rowH =
          (BuiAxisLabelsLayout.textHeight + BuiAxisLabelsLayout.textGap) *
          scale;
      var lastY = 0.0;
      for (final row in layout.xRows) {
        if (layout.vertical) {
          for (final tick in row.labels.ticks) {
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              tick.label,
              Offset(row.edge - gap * 2.0, tick.offsetPx - fontSize * 0.55),
              metrics: metrics,
              color: muted,
              fontSize: fontSize,
              align: TextAlign.right,
            );
          }
          continue;
        }
        final y = onTop ? row.edge + rowH - gap - fontSize : row.edge + gap;
        lastY = y;
        for (final tick in row.labels.ticks) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            tick.label,
            Offset(tick.offsetPx, y),
            metrics: metrics,
            color: muted,
            fontSize: fontSize,
            align: TextAlign.center,
            clampHorizontalBounds: (
              pad * 0.5,
              layout.canvasBounds.width - pad * 0.5,
            ),
          );
        }
      }
      if (layout.xAxis.label != null && layout.xAxis.label!.isNotEmpty) {
        if (layout.vertical) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            layout.xAxis.label!,
            Offset(
              pad,
              layout.plotRect.top - BuiAxisLabelsLayout.labelHeight * scale,
            ),
            metrics: metrics,
            color: muted,
            fontSize: fontSize,
            bold: true,
          );
        } else {
          final titleY = onTop
              ? lastY - BuiAxisLabelsLayout.labelHeight * scale
              : lastY + rowH;
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            layout.xAxis.label!,
            Offset(layout.plotRect.center.dx, titleY),
            metrics: metrics,
            color: muted,
            fontSize: fontSize,
            align: TextAlign.center,
            bold: true,
          );
        }
      }
    }

    for (final yLbl in layout.yLabels) {
      final ax = layout.yAxes[yLbl.axisIndex];
      final color = ax.config.colorMode == BuiAxisColorMode.series
          ? ax.color
          : muted;
      if (layout.vertical) {
        final y = yLbl.edge + gap;
        for (final tick in yLbl.labels.ticks) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            tick.label,
            Offset(tick.offsetPx, y),
            metrics: metrics,
            color: color,
            fontSize: fontSize,
            align: TextAlign.center,
          );
        }
        if (ax.config.label != null && ax.config.label!.isNotEmpty) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            ax.config.label!,
            Offset(
              layout.plotRect.center.dx,
              y +
                  (BuiAxisLabelsLayout.textHeight +
                          BuiAxisLabelsLayout.textGap) *
                      scale,
            ),
            metrics: metrics,
            color: muted,
            fontSize: fontSize,
            align: TextAlign.center,
            bold: true,
          );
        }
        continue;
      }

      final xAnchor = ax.right ? yLbl.edge + gap * 2.0 : yLbl.edge - gap * 2.0;
      final align = ax.right ? TextAlign.left : TextAlign.right;
      for (final tick in yLbl.labels.ticks) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          tick.label,
          Offset(xAnchor, tick.offsetPx - fontSize * 0.58),
          metrics: metrics,
          color: color,
          fontSize: fontSize,
          align: align,
        );
      }
      if (ax.config.label != null && ax.config.label!.isNotEmpty) {
        final titleW = BuiSceneGeom.textWidth(
          ax.config.label!,
          BuiAxisLabelsLayout.textSize,
          metrics: metrics,
        );
        final tx = ax.right
            ? math.min(
                yLbl.edge,
                layout.canvasBounds.width - titleW - pad * 0.5,
              )
            : math.max(pad * 0.5, yLbl.edge - titleW);
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          ax.config.label!,
          Offset(tx, pad * 0.5),
          metrics: metrics,
          color: muted,
          fontSize: fontSize,
          bold: true,
        );
      }
    }
  }

  static void _forEachRun(
    List<double> xs,
    List<double> values,
    BuiResolvedTrendStyle style,
    void Function(List<int> indices) each,
  ) {
    final indices = <int>[];
    int? lastIdx;
    var gap = false;
    for (var i = 0; i < xs.length && i < values.length; i++) {
      final x = xs[i];
      final v = values[i];
      if (!x.isFinite) continue;
      if (!v.isFinite) {
        gap = true;
        continue;
      }
      if (lastIdx != null) {
        final dist = x - xs[lastIdx];
        if (dist > style.insertNulls ||
            (gap && !style.spanNulls.bridges(dist))) {
          if (indices.isNotEmpty) each(List<int>.of(indices));
          indices.clear();
        }
      }
      indices.add(i);
      lastIdx = i;
      gap = false;
    }
    if (indices.isNotEmpty) each(indices);
  }

  static BuiTrendInterpolation _reversedInterpolation(
    BuiTrendInterpolation mode,
  ) {
    return switch (mode) {
      BuiTrendInterpolation.stepBefore => BuiTrendInterpolation.stepAfter,
      BuiTrendInterpolation.stepAfter => BuiTrendInterpolation.stepBefore,
      _ => mode,
    };
  }

  static void _traceInterpolation(
    Path path,
    List<Offset> points,
    BuiTrendInterpolation mode,
  ) {
    if (points.length <= 1) return;
    switch (mode) {
      case BuiTrendInterpolation.linear:
        for (var i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }
      case BuiTrendInterpolation.stepAfter:
        for (var i = 0; i + 1 < points.length; i++) {
          path
            ..lineTo(points[i + 1].dx, points[i].dy)
            ..lineTo(points[i + 1].dx, points[i + 1].dy);
        }
      case BuiTrendInterpolation.stepBefore:
        for (var i = 0; i + 1 < points.length; i++) {
          path
            ..lineTo(points[i].dx, points[i + 1].dy)
            ..lineTo(points[i + 1].dx, points[i + 1].dy);
        }
      case BuiTrendInterpolation.smooth:
        _traceMonotoneSmooth(path, points);
    }
  }

  /// Fritsch–Carlson monotone cubic Hermite interpolation (`smooth` in `trend/paint.rs`).
  static void _traceMonotoneSmooth(Path path, List<Offset> points) {
    final count = points.length;
    if (count < 3) {
      for (var i = 1; i < count; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      return;
    }

    (double, double) delta(int k) {
      final a = points[k];
      final b = points[k + 1];
      final dx = b.dx - a.dx;
      final slope = dx == 0.0 ? 0.0 : (b.dy - a.dy) / dx;
      return (dx, slope);
    }

    double tangent(int k) {
      if (k == 0) return delta(0).$2;
      if (k == count - 1) return delta(count - 2).$2;
      final (h0, d0) = delta(k - 1);
      final (h1, d1) = delta(k);
      if (d0 * d1 <= 0.0) return 0.0;
      return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1);
    }

    var prevM = tangent(0);
    for (var k = 0; k < count - 1; k++) {
      final nextM = tangent(k + 1);
      final a = points[k];
      final b = points[k + 1];
      final third = (b.dx - a.dx) / 3.0;
      path.cubicTo(
        a.dx + third,
        a.dy + prevM * third,
        b.dx - third,
        b.dy - nextM * third,
        b.dx,
        b.dy,
      );
      prevM = nextM;
    }
  }

  @override
  bool shouldRepaint(_TrendEnginePainter oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.controller != controller;
}
