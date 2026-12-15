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
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:meta/meta.dart';

import 'bui_chart_data.dart';
import 'bui_chart_format.dart';
import 'bui_chart_scales.dart';
import 'bui_chart_theme.dart';

/// Axis placement side (`AxisPlacement` in `addons/bui-charts/src/plot/axis.rs`).
enum BuiAxisPlacement { auto, top, right, bottom, left, hidden }

/// Axis tick & label tint mode (`AxisColorMode` in `plot/axis.rs`).
enum BuiAxisColorMode { text, series }

/// Immutable axis configuration ported 1:1 from `AxisConfig` in `plot/axis.rs`.
@immutable
class BuiAxisConfig {
  const BuiAxisConfig({
    this.placement = BuiAxisPlacement.auto,
    this.label,
    this.width,
    this.softMin,
    this.softMax,
    this.min,
    this.max,
    this.scale = const BuiScaleKind.linear(),
    this.grid = true,
    this.border = false,
    this.centeredZero = false,
    this.colorMode = BuiAxisColorMode.text,
    this.decimals,
    this.format,
    this.isTime = false,
    this.utcOffsetMinutes = 0,
    this.reverse = false,
    this.categories,
  });

  factory BuiAxisConfig.time({
    String? label,
    BuiAxisPlacement placement = BuiAxisPlacement.auto,
    int utcOffsetMinutes = 0,
    bool grid = true,
    bool border = false,
    double? min,
    double? max,
    bool reverse = false,
  }) => BuiAxisConfig(
    placement: placement,
    label: label,
    grid: grid,
    border: border,
    min: min,
    max: max,
    isTime: true,
    utcOffsetMinutes: utcOffsetMinutes,
    reverse: reverse,
  );

  factory BuiAxisConfig.categorical(
    List<String> names, {
    String? label,
    BuiAxisPlacement placement = BuiAxisPlacement.auto,
    bool grid = false,
    bool border = false,
    bool reverse = false,
  }) => BuiAxisConfig(
    placement: placement,
    label: label,
    grid: grid,
    border: border,
    min: -0.5,
    max: names.length - 0.5,
    reverse: reverse,
    categories: List<String>.unmodifiable(names),
  );

  final BuiAxisPlacement placement;
  final String? label;
  final double? width;
  final double? softMin;
  final double? softMax;
  final double? min;
  final double? max;
  final BuiScaleKind scale;
  final bool grid;
  final bool border;
  final bool centeredZero;
  final BuiAxisColorMode colorMode;
  final int? decimals;
  final String Function(double value)? format;
  final bool isTime;
  final int utcOffsetMinutes;
  final bool reverse;
  final List<String>? categories;

  bool get isVisible => placement != BuiAxisPlacement.hidden;

  String? categoryAt(double value) {
    final cats = categories;
    if (cats == null) return null;
    final idx = value.round();
    if ((value - idx).abs() < 1e-6 && idx >= 0 && idx < cats.length) {
      return cats[idx];
    }
    return null;
  }

  /// Formats [value] according to categories, custom `format`, `isTime`,
  /// explicit `decimals`, or [step] decimals (`AxisConfig::label_text`).
  String formatValue(double value, {double? step, double span = 0.0}) {
    if (categories != null) {
      return categoryAt(value) ?? '';
    }
    if (format != null) {
      return format!(value);
    }
    if (isTime) {
      return step == null
          ? BuiChartTime.full(value, utcOffsetMinutes)
          : BuiChartTime.tick(value, step, span, utcOffsetMinutes);
    }
    final effDecimals =
        decimals ?? (step != null ? BuiChartFormat.stepDecimals(step) : null);
    if (effDecimals != null) {
      return BuiChartFormat.fixed(value, effDecimals);
    }
    return BuiChartFormat.trimmed(value);
  }

  BuiAxisConfig copyWith({
    BuiAxisPlacement? placement,
    String? label,
    double? width,
    double? softMin,
    double? softMax,
    double? min,
    double? max,
    BuiScaleKind? scale,
    bool? grid,
    bool? border,
    bool? centeredZero,
    BuiAxisColorMode? colorMode,
    int? decimals,
    String Function(double value)? format,
    bool? isTime,
    int? utcOffsetMinutes,
    bool? reverse,
    List<String>? categories,
  }) {
    return BuiAxisConfig(
      placement: placement ?? this.placement,
      label: label ?? this.label,
      width: width ?? this.width,
      softMin: softMin ?? this.softMin,
      softMax: softMax ?? this.softMax,
      min: min ?? this.min,
      max: max ?? this.max,
      scale: scale ?? this.scale,
      grid: grid ?? this.grid,
      border: border ?? this.border,
      centeredZero: centeredZero ?? this.centeredZero,
      colorMode: colorMode ?? this.colorMode,
      decimals: decimals ?? this.decimals,
      format: format ?? this.format,
      isTime: isTime ?? this.isTime,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
      reverse: reverse ?? this.reverse,
      categories: categories ?? this.categories,
    );
  }
}

/// Positioned tick label (`Labels` item in `addons/bui-charts/src/plot/labels.rs`).
@immutable
class BuiPositionedTick {
  const BuiPositionedTick({
    required this.offsetPx,
    required this.value,
    required this.label,
  });

  final double offsetPx;
  final double value;
  final String label;
}

/// Collision-aware axis tick & margin layout ported from `src/plot/labels.rs`.
@immutable
class BuiAxisLabelsLayout {
  const BuiAxisLabelsLayout({required this.ticks, required this.step});

  static const double padding = 8.0;
  static const double textSize = 10.0;
  static const double textGap = 2.0;
  static const double textHeight = textSize + textGap;
  static const double labelHeight = textHeight + textGap * 2.0;
  static const double xTickSpacing = 80.0;
  static const double yTickSpacing = 40.0;
  static const double categoryGap = 24.0;

  /// Computes tick positions & collision-thinned labels along an axis.
  factory BuiAxisLabelsLayout.compute({
    required BuiNumericScale scale,
    required BuiAxisConfig axis,
    required BuiMetrics metrics,
    required double lengthPx,
    required double spacingPx,
    required double Function(double fraction) toLocalPx,
  }) {
    final fontSize = textSize * metrics.scale * metrics.textScale;
    final scaledSpacing = spacingPx * metrics.scale;

    if (axis.categories != null) {
      final names = axis.categories!;
      final (low, high) = scale.range;
      final first = math.max(0, math.min(low, high).ceil());
      final last = math.min(names.length - 1, math.max(low, high).floor());
      final candidates = <BuiPositionedTick>[
        for (var idx = first; idx <= last; idx++)
          BuiPositionedTick(
            offsetPx: toLocalPx(scale.fraction(idx.toDouble())),
            value: idx.toDouble(),
            label: names[idx],
          ),
      ];
      return BuiAxisLabelsLayout(
        ticks: _spaced(
          candidates,
          metrics: metrics,
          fontSize: fontSize,
          minGap: math.min(scaledSpacing, categoryGap * metrics.scale),
          checkTextWidths: spacingPx >= xTickSpacing,
        ),
        step: 1.0,
      );
    }

    final rawTicks = scale.ticks(lengthPx, scaledSpacing);
    final span = scale.max - scale.min;
    return BuiAxisLabelsLayout(
      ticks: <BuiPositionedTick>[
        for (final val in rawTicks.values)
          BuiPositionedTick(
            offsetPx: toLocalPx(scale.fraction(val)),
            value: val,
            label: axis.formatValue(val, step: rawTicks.step, span: span),
          ),
      ],
      step: rawTicks.step,
    );
  }

  final List<BuiPositionedTick> ticks;
  final double? step;

  /// Measures the horizontal gutter width required for a vertical (Left/Right) axis.
  double measureVerticalAxisWidth(BuiAxisConfig axis, BuiMetrics metrics) {
    if (!axis.isVisible) return 0.0;
    if (axis.width != null) return axis.width! * metrics.scale;
    final fontSize = textSize * metrics.scale * metrics.textScale;
    var widest = 0.0;
    for (final t in ticks) {
      final w = BuiTypography.measureWidth(
        t.label,
        metrics: metrics,
        fontSizeOverride: fontSize,
      );
      if (w > widest) widest = w;
    }
    return widest + textGap * 3.0 * metrics.scale;
  }

  /// Computes the vertical gutter height required for a horizontal (Top/Bottom) axis.
  static double horizontalGutterHeight(
    BuiAxisConfig axis,
    BuiMetrics metrics, {
    int extraTimezoneRows = 0,
  }) {
    if (!axis.isVisible) return 0.0;
    final rowH = (textHeight + textGap) * metrics.scale;
    final titleH = (axis.label != null && axis.label!.isNotEmpty)
        ? labelHeight * metrics.scale
        : 0.0;
    return rowH * (1 + extraTimezoneRows) + titleH;
  }

  /// Computes the inner plot [Rect] within [canvasBounds] after reserving
  /// space for X and Y axes.
  static ({
    Rect plotRect,
    BuiAxisLabelsLayout xLabels,
    BuiAxisLabelsLayout yLabels,
  })
  layoutCartesianPlot({
    required Rect canvasBounds,
    required BuiNumericScale xScale,
    required BuiNumericScale yScale,
    required BuiAxisConfig xAxis,
    required BuiAxisConfig yAxis,
    required BuiMetrics metrics,
    double? rightAxisExtraWidth,
    int extraTimezoneRows = 0,
  }) {
    final pad = padding * metrics.scale;
    final xOnTop = xAxis.placement == BuiAxisPlacement.top;
    final yOnRight = yAxis.placement == BuiAxisPlacement.right;

    final xGutter = horizontalGutterHeight(
      xAxis,
      metrics,
      extraTimezoneRows: extraTimezoneRows,
    );
    final topInset =
        pad +
        (xOnTop ? xGutter : 0.0) +
        ((yAxis.isVisible && yAxis.label != null && yAxis.label!.isNotEmpty)
            ? labelHeight * metrics.scale
            : 0.0);
    final bottomInset = pad + (!xOnTop ? xGutter : 0.0);

    final prelimHeight = math.max(
      16.0,
      canvasBounds.height - topInset - bottomInset,
    );
    final yLabels = BuiAxisLabelsLayout.compute(
      scale: yScale,
      axis: yAxis,
      metrics: metrics,
      lengthPx: prelimHeight,
      spacingPx: yTickSpacing,
      toLocalPx: (double f) => topInset + prelimHeight * (1.0 - f),
    );
    final yWidth = yLabels.measureVerticalAxisWidth(yAxis, metrics);
    final leftInset = pad + (!yOnRight ? yWidth : 0.0);
    final rightInset =
        pad + (yOnRight ? yWidth : 0.0) + (rightAxisExtraWidth ?? 0.0);

    final plotW = math.max(16.0, canvasBounds.width - leftInset - rightInset);
    final plotRect = Rect.fromLTWH(
      canvasBounds.left + leftInset,
      canvasBounds.top + topInset,
      plotW,
      prelimHeight,
    );

    final xLabels = BuiAxisLabelsLayout.compute(
      scale: xScale,
      axis: xAxis,
      metrics: metrics,
      lengthPx: plotW,
      spacingPx: xTickSpacing,
      toLocalPx: (double f) => leftInset + plotW * f,
    );

    return (plotRect: plotRect, xLabels: xLabels, yLabels: yLabels);
  }

  static List<BuiPositionedTick> _spaced(
    List<BuiPositionedTick> items, {
    required BuiMetrics metrics,
    required double fontSize,
    required double minGap,
    required bool checkTextWidths,
  }) {
    final out = <BuiPositionedTick>[];
    (double, double)? last;
    final gap2 = textGap * 2.0 * metrics.scale;
    for (final item in items) {
      if (out.length >= BuiNumericScale.maxTicks) break;
      final halfW = checkTextWidths
          ? BuiTypography.measureWidth(
                  item.label,
                  metrics: metrics,
                  fontSizeOverride: fontSize,
                ) *
                0.5
          : 0.0;
      if (last == null ||
          (item.offsetPx - last.$1).abs() >=
              math.max(minGap, last.$2 + halfW + gap2)) {
        out.add(item);
        last = (item.offsetPx, halfW);
      }
    }
    return out;
  }
}

/// Shared canvas painters for Cartesian grids, axes, polar webs, styled
/// polylines, and colorbars (`addons/bui-charts/src/xy_chart/paint.rs`,
/// `trend/paint.rs`, and `derived/scene.rs`).
abstract final class BuiAxesAndGridPainter {
  static const List<FontFeature> _tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
    FontFeature.disable('kern'),
  ];

  /// Paints crisp `1px * metrics.px` Cartesian gridlines & optional axis borders.
  static void paintCartesianGrid(
    Canvas canvas, {
    required Rect canvasBounds,
    required Rect plotRect,
    required BuiAxisConfig xAxis,
    required BuiAxisConfig yAxis,
    required BuiAxisLabelsLayout xLabels,
    required BuiAxisLabelsLayout yLabels,
    required BuiChartTheme chartTheme,
  }) {
    final px = chartTheme.metrics.px;
    final gridPaint = Paint()
      ..color = chartTheme.frame.chartGrid
      ..strokeWidth = px;

    if (xAxis.grid) {
      for (final tick in xLabels.ticks) {
        final x = (canvasBounds.left + tick.offsetPx).roundToDouble();
        if (x >= plotRect.left - 0.5 && x <= plotRect.right + 0.5) {
          canvas.drawLine(
            Offset(x, plotRect.top),
            Offset(x, plotRect.bottom),
            gridPaint,
          );
        }
      }
    }
    if (yAxis.grid) {
      for (final tick in yLabels.ticks) {
        final y = (canvasBounds.top + tick.offsetPx).roundToDouble();
        if (y >= plotRect.top - 0.5 && y <= plotRect.bottom + 0.5) {
          canvas.drawLine(
            Offset(plotRect.left, y),
            Offset(plotRect.right, y),
            gridPaint,
          );
        }
      }
    }

    final borderPaint = Paint()
      ..color = chartTheme.frame.border
      ..strokeWidth = px;

    if (xAxis.isVisible && xAxis.border) {
      final y = xAxis.placement == BuiAxisPlacement.top
          ? plotRect.top
          : plotRect.bottom;
      canvas.drawLine(
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        borderPaint,
      );
    }
    if (yAxis.isVisible && yAxis.border) {
      final x = yAxis.placement == BuiAxisPlacement.right
          ? plotRect.right
          : plotRect.left;
      canvas.drawLine(
        Offset(x, plotRect.top),
        Offset(x, plotRect.bottom),
        borderPaint,
      );
    }
  }

  /// Paints X & Y tick labels and axis titles using `InterVariable` tabular numerals.
  static void paintCartesianAxesLabels(
    Canvas canvas, {
    required Rect canvasBounds,
    required Rect plotRect,
    required BuiAxisConfig xAxis,
    required BuiAxisConfig yAxis,
    required BuiAxisLabelsLayout xLabels,
    required BuiAxisLabelsLayout yLabels,
    required BuiChartTheme chartTheme,
    Color? firstSeriesColor,
  }) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
    final gap = BuiAxisLabelsLayout.textGap * scale;
    final pad = BuiAxisLabelsLayout.padding * scale;
    final baseMuted = chartTheme.frame.mutedForeground;

    final xColor =
        (xAxis.colorMode == BuiAxisColorMode.series && firstSeriesColor != null)
        ? firstSeriesColor
        : baseMuted;
    final yColor =
        (yAxis.colorMode == BuiAxisColorMode.series && firstSeriesColor != null)
        ? firstSeriesColor
        : baseMuted;

    final xOnTop = xAxis.placement == BuiAxisPlacement.top;
    final yOnRight = yAxis.placement == BuiAxisPlacement.right;

    if (xAxis.isVisible) {
      final yTop = xOnTop
          ? plotRect.top - gap - fontSize * 1.25
          : plotRect.bottom + gap;
      for (final tick in xLabels.ticks) {
        final rawX = canvasBounds.left + tick.offsetPx;
        paintChartText(
          canvas,
          tick.label,
          Offset(rawX, yTop),
          metrics: metrics,
          color: xColor,
          fontSize: fontSize,
          align: TextAlign.center,
          clampHorizontalBounds: (
            canvasBounds.left + pad * 0.5,
            canvasBounds.right - pad * 0.5,
          ),
        );
      }
      if (xAxis.label != null && xAxis.label!.isNotEmpty) {
        final titleY = xOnTop
            ? yTop - BuiAxisLabelsLayout.labelHeight * scale
            : yTop +
                  (BuiAxisLabelsLayout.textHeight +
                          BuiAxisLabelsLayout.textGap) *
                      scale;
        paintChartText(
          canvas,
          xAxis.label!,
          Offset(canvasBounds.center.dx, titleY),
          metrics: metrics,
          color: baseMuted,
          fontSize: fontSize,
          align: TextAlign.center,
          bold: true,
        );
      }
    }

    if (yAxis.isVisible) {
      final xAnchor = yOnRight
          ? plotRect.right + gap * 2.0
          : plotRect.left - gap * 2.0;
      final align = yOnRight ? TextAlign.left : TextAlign.right;
      for (final tick in yLabels.ticks) {
        final rawY = canvasBounds.top + tick.offsetPx - fontSize * 0.62;
        paintChartText(
          canvas,
          tick.label,
          Offset(xAnchor, rawY),
          metrics: metrics,
          color: yColor,
          fontSize: fontSize,
          align: align,
        );
      }
      if (yAxis.label != null && yAxis.label!.isNotEmpty) {
        final titleX = yOnRight
            ? canvasBounds.right - pad
            : canvasBounds.left + pad;
        paintChartText(
          canvas,
          yAxis.label!,
          Offset(titleX, canvasBounds.top + pad * 0.5),
          metrics: metrics,
          color: baseMuted,
          fontSize: fontSize,
          align: yOnRight ? TextAlign.right : TextAlign.left,
          bold: true,
        );
      }
    }
  }

  /// Paints polar concentric rings (circles or polygons) and radial spokes.
  static void paintPolarGrid(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required int levels,
    required int spokeCount,
    required BuiChartTheme chartTheme,
    bool polygonRings = false,
    List<String>? spokeLabels,
  }) {
    if (radius <= 0 || levels <= 0) return;
    final metrics = chartTheme.metrics;
    final gridPaint = Paint()
      ..color = chartTheme.frame.chartGrid
      ..style = PaintingStyle.stroke
      ..strokeWidth = metrics.px;

    final effSpokes = math.max(3, spokeCount);
    for (var lvl = 1; lvl <= levels; lvl++) {
      final r = radius * (lvl / levels);
      if (polygonRings) {
        final path = Path();
        for (var s = 0; s < effSpokes; s++) {
          final theta = (math.pi * 2.0 * s) / effSpokes;
          final pt = Offset(
            center.dx + r * math.sin(theta),
            center.dy - r * math.cos(theta),
          );
          if (s == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        canvas.drawPath(path, gridPaint);
      } else {
        canvas.drawCircle(center, r, gridPaint);
      }
    }

    final fontSize =
        BuiAxisLabelsLayout.textSize * metrics.scale * metrics.textScale;
    final labelOffset = 10.0 * metrics.scale;
    for (var s = 0; s < effSpokes; s++) {
      final theta = (math.pi * 2.0 * s) / effSpokes;
      final tip = Offset(
        center.dx + radius * math.sin(theta),
        center.dy - radius * math.cos(theta),
      );
      canvas.drawLine(center, tip, gridPaint);
      if (spokeLabels != null && s < spokeLabels.length) {
        final labelPt = Offset(
          center.dx + (radius + labelOffset) * math.sin(theta),
          center.dy - (radius + labelOffset) * math.cos(theta) - fontSize * 0.5,
        );
        final sinVal = math.sin(theta);
        final align = sinVal.abs() < 0.2
            ? TextAlign.center
            : (sinVal > 0 ? TextAlign.left : TextAlign.right);
        paintChartText(
          canvas,
          spokeLabels[s],
          labelPt,
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: align,
        );
      }
    }
  }

  /// Paints a vertical or horizontal colorbar legend (`Scene::scale_bar`).
  static void paintScaleBar(
    Canvas canvas, {
    required Rect barRect,
    required Color Function(double t) sampler,
    required (double, double) domain,
    required BuiChartTheme chartTheme,
    bool vertical = true,
    int steps = 48,
  }) {
    final effSteps = math.max(2, steps);
    if (vertical) {
      final stepH = barRect.height / effSteps;
      for (var i = 0; i < effSteps; i++) {
        final t = 1.0 - (i + 0.5) / effSteps;
        canvas.drawRect(
          Rect.fromLTWH(
            barRect.left,
            barRect.top + i * stepH,
            barRect.width,
            stepH + 0.5,
          ),
          Paint()..color = sampler(t),
        );
      }
      final fontSize = BuiAxisLabelsLayout.textSize * chartTheme.metrics.scale;
      paintChartText(
        canvas,
        BuiChartFormat.trimmed(domain.$2),
        Offset(
          barRect.right + 4.0 * chartTheme.metrics.scale,
          barRect.top - fontSize * 0.4,
        ),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.mutedForeground,
        fontSize: fontSize,
      );
      paintChartText(
        canvas,
        BuiChartFormat.trimmed(domain.$1),
        Offset(
          barRect.right + 4.0 * chartTheme.metrics.scale,
          barRect.bottom - fontSize * 0.8,
        ),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.mutedForeground,
        fontSize: fontSize,
      );
    } else {
      final stepW = barRect.width / effSteps;
      for (var i = 0; i < effSteps; i++) {
        final t = (i + 0.5) / effSteps;
        canvas.drawRect(
          Rect.fromLTWH(
            barRect.left + i * stepW,
            barRect.top,
            stepW + 0.5,
            barRect.height,
          ),
          Paint()..color = sampler(t),
        );
      }
    }
  }

  /// Paints a [Path] with `Solid`, `Dash`, or `Dot` [BuiLineStyle].
  static void paintStyledPath(
    Canvas canvas,
    Path path, {
    required Color color,
    required double strokeWidth,
    BuiLineStyle lineStyle = const BuiLineStyle.solid(),
  }) {
    if (strokeWidth <= 0.0 || color.a <= 0.0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    if (lineStyle.isSolid) {
      canvas.drawPath(path, paint);
      return;
    }

    if (lineStyle.dotGap != null) {
      final dotStep = math.max(strokeWidth * 2.0, lineStyle.dotGap!);
      final dotPaint = Paint()..color = color;
      for (final metric in path.computeMetrics()) {
        var dist = 0.0;
        while (dist <= metric.length) {
          final tangent = metric.getTangentForOffset(dist);
          if (tangent != null) {
            canvas.drawRect(
              Rect.fromCenter(
                center: tangent.position,
                width: strokeWidth,
                height: strokeWidth,
              ),
              dotPaint,
            );
          }
          dist += dotStep;
        }
      }
      return;
    }

    final pattern = lineStyle.dashPattern ?? const <double>[10.0, 10.0];
    if (pattern.isEmpty) {
      canvas.drawPath(path, paint);
      return;
    }
    final dashedPath = Path();
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      var draw = true;
      var patIdx = 0;
      while (dist < metric.length) {
        final segLen = math.max(1.0, pattern[patIdx % pattern.length]);
        final next = math.min(metric.length, dist + segLen);
        if (draw) {
          dashedPath.addPath(metric.extractPath(dist, next), Offset.zero);
        }
        dist = next;
        draw = !draw;
        patIdx++;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  /// Paints a point marker (`Circle`, `Square`, `Diamond`, `Cross`, `Ring`).
  static void paintPointMarker(
    Canvas canvas,
    Offset center, {
    required double diameter,
    required Color fill,
    Color? strokeColor,
    double strokeWidth = 1.0,
    BuiPointShape shape = BuiPointShape.circle,
  }) {
    final r = diameter * 0.5;
    if (r <= 0.0) return;

    switch (shape) {
      case BuiPointShape.circle:
        if (fill.a > 0) {
          canvas.drawCircle(center, r, Paint()..color = fill);
        }
        if (strokeColor != null && strokeWidth > 0 && strokeColor.a > 0) {
          canvas.drawCircle(
            center,
            r,
            Paint()
              ..color = strokeColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth,
          );
        }
      case BuiPointShape.square:
        final rect = Rect.fromCenter(
          center: center,
          width: diameter,
          height: diameter,
        );
        if (fill.a > 0) {
          canvas.drawRect(rect, Paint()..color = fill);
        }
        if (strokeColor != null && strokeWidth > 0 && strokeColor.a > 0) {
          canvas.drawRect(
            rect,
            Paint()
              ..color = strokeColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth,
          );
        }
      case BuiPointShape.diamond:
        final path = Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r, center.dy)
          ..lineTo(center.dx, center.dy + r)
          ..lineTo(center.dx - r, center.dy)
          ..close();
        if (fill.a > 0) {
          canvas.drawPath(path, Paint()..color = fill);
        }
        if (strokeColor != null && strokeWidth > 0 && strokeColor.a > 0) {
          canvas.drawPath(
            path,
            Paint()
              ..color = strokeColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth,
          );
        }
      case BuiPointShape.cross:
        final p = Paint()
          ..color = strokeColor ?? fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, strokeWidth);
        canvas.drawLine(
          Offset(center.dx - r, center.dy - r),
          Offset(center.dx + r, center.dy + r),
          p,
        );
        canvas.drawLine(
          Offset(center.dx - r, center.dy + r),
          Offset(center.dx + r, center.dy - r),
          p,
        );
      case BuiPointShape.ring:
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = strokeColor ?? fill
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.5, strokeWidth),
        );
    }
  }

  /// Paints single-line tabular-numeral `InterVariable` text anchored at [anchor]
  /// (`anchor.dy` is top of line box, `anchor.dx` is aligned per [align]).
  static void paintChartText(
    Canvas canvas,
    String text,
    Offset anchor, {
    required BuiMetrics metrics,
    required Color color,
    required double fontSize,
    TextAlign align = TextAlign.left,
    bool bold = false,
    (double, double)? clampHorizontalBounds,
  }) {
    if (text.isEmpty || fontSize <= 0.0 || color.a <= 0.0) return;
    final style = BuiTypography.style(
      metrics: metrics,
      color: color,
      bold: bold,
      fontSizeOverride: fontSize,
    ).copyWith(fontFeatures: _tabularFeatures);

    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: ui.TextDirection.ltr,
    )..layout();

    var dx = switch (align) {
      TextAlign.center => anchor.dx - tp.width * 0.5,
      TextAlign.right || TextAlign.end => anchor.dx - tp.width,
      _ => anchor.dx,
    };
    if (clampHorizontalBounds != null) {
      final (minX, maxX) = clampHorizontalBounds;
      if (maxX - minX >= tp.width) {
        dx = dx.clamp(minX, maxX - tp.width);
      }
    }
    tp.paint(canvas, Offset(dx, anchor.dy));
    tp.dispose();
  }
}
