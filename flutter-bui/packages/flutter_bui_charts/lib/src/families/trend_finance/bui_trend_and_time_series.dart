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

import 'package:flutter/widgets.dart';

import '../../core/core.dart';
import 'bui_trend_engine.dart';
import 'bui_trend_options.dart';

/// Base chart `#2`: `<Trend>` (`BuiTrend`) — lines, areas, bars, steps, and
/// points over an ordered numeric X domain with stacking, dual axes, confidence
/// bands, thresholds, and gradients (`addons/bui-charts/src/trend/mod.rs`).
class BuiTrend<T> extends StatelessWidget {
  /// Creates a numeric-X trend chart supporting lines, areas, bars, and points.
  const BuiTrend({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.series = const <BuiTrendSeriesSpec<Never>>[],
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.thresholds,
    this.scheme,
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
    this.annotations = const <BuiTrendAnnotation>[],
    this.exemplars = const <(double, double)>[],
    this.exemplarColor,
    this.orientation = BuiTrendOrientation.auto,
    this.keyboard = true,
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Trend chart',
  });

  /// Dataset supplying ordered rows or columnar `BuiDataFrame` series.
  final BuiDataset<T> data;

  /// Accessor returning the ordered numeric X value for each row.
  final double Function(T row)? x;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Explicit series definitions overriding auto-detected frame columns.
  final List<BuiTrendSeriesSpec<T>> series;

  /// Horizontal X-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig xAxis;

  /// Default vertical Y-axis configuration shared by primary series.
  final BuiAxisConfig yAxis;

  /// Interactive legend placement and layout mode (`hidden`, `list`, `table`).
  final BuiLegendConfig legend;

  /// Hover crosshair and tooltip configuration (`single`, `multi`, `hidden`).
  final BuiTooltipConfig tooltip;

  /// Stepped threshold bands rendered as lines, shaded areas, or gradient stops.
  final BuiThresholds? thresholds;

  /// Default color ramp applied when [gradient] is `BuiTrendGradientMode.scheme`.
  final BuiChartColorRamp? scheme;

  /// Default geometry (`line`, `bars`, or `points`) for series without overrides.
  final BuiTrendDrawStyle drawStyle;

  /// Line path interpolation (`linear`, `smooth`, `stepBefore`, or `stepAfter`).
  final BuiTrendInterpolation interpolation;

  /// Default stroke width in logical pixels for line and outline marks.
  final double lineWidth;

  /// Default stroke dash pattern (`solid`, `dash`, or `dot`).
  final BuiLineStyle lineStyle;

  /// Area fill opacity beneath lines or inside bars (`0.0 .. 1.0`).
  final double fillOpacity;

  /// Gradient fill/stroke mode (`none`, `opacity`, `hue`, or `scheme`).
  final BuiTrendGradientMode gradient;

  /// Name of a second series to fill a shaded confidence band down to.
  final String fillBelowTo;

  /// Visibility rule for vertex point markers (`auto`, `always`, or `never`).
  final BuiPointsMode showPoints;

  /// Diameter of rendered point markers in logical pixels.
  final double pointSize;

  /// Draws formatted numeric value labels directly on marks when `true`.
  final bool showValues;

  /// Policy for connecting across missing (`null` / `NaN`) Y values.
  final BuiTrendNullSpan spanNulls;

  /// Maximum X-interval gap above which a visual break is inserted.
  final double insertNulls;

  /// Horizontal alignment of bar marks relative to each X coordinate.
  final BuiTrendBarAlignment barAlignment;

  /// Fraction of each X-step slot width occupied by bar marks (`0.0 .. 1.0`).
  final double barWidthFactor;

  /// Maximum width of an individual bar mark in logical pixels.
  final double barMaxWidth;

  /// Series stacking mode (`none`, `normal`, or `percent`).
  final BuiTrendStacking stacking;

  /// Value pre-transform applied before plotting (`none`, `negativeY`, etc.).
  final BuiTrendValueTransform transform;

  /// Visual rendering style for [thresholds] (`off`, `line`, `area`, `series`).
  final BuiTrendThresholdsStyle thresholdsStyle;

  /// Hides series from tooltip, legend, or canvas surfaces.
  final BuiHideFrom hideFrom;

  /// Vertical marker lines and shaded event regions overlaid on the plot.
  final List<BuiTrendAnnotation> annotations;

  /// Highlighted `(x, y)` exemplar coordinates drawn as accent diamonds/dots.
  final List<(double, double)> exemplars;

  /// Color override for [exemplars] markers.
  final Color? exemplarColor;

  /// Chart orientation (`auto`, `horizontal`, or `vertical`).
  final BuiTrendOrientation orientation;

  /// Enables `ArrowLeft`/`ArrowRight` keyboard stepping across data points.
  final bool keyboard;

  /// Callback invoked when the user drags a zoom/selection range.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the trend chart.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final defaults = BuiResolvedTrendStyle(
      drawStyle: drawStyle,
      interpolation: interpolation,
      lineWidth: lineWidth,
      lineStyle: lineStyle,
      fillOpacity: fillOpacity,
      gradient: gradient,
      fillBelowTo: fillBelowTo,
      showPoints: showPoints,
      pointSize: pointSize,
      showValues: showValues,
      spanNulls: spanNulls,
      insertNulls: insertNulls,
      barAlignment: barAlignment,
      barWidthFactor: barWidthFactor,
      barMaxWidth: barMaxWidth,
      stacking: stacking,
      transform: transform,
      thresholdsStyle: thresholdsStyle,
      hideFrom: hideFrom,
    );

    final internalFields = <BuiInternalTrendField<T>>[
      for (final s in series)
        BuiInternalTrendField<T>(
          y: s.y,
          name: s.name,
          color: s.color,
          yAxis: s.yAxis,
          thresholds: s.thresholds,
          scheme: s.scheme,
          style: BuiResolvedTrendStyle.merge(s, defaults),
        ),
    ];

    return BuiTrendEngineWidget<T>(
      data: data,
      x: x,
      xField: xField,
      fields: internalFields,
      defaultStyle: defaults,
      xAxis: xAxis,
      yAxis: yAxis,
      thresholds: thresholds,
      scheme: scheme,
      vertical: orientation == BuiTrendOrientation.vertical,
      annotations: annotations,
      exemplars: exemplars,
      exemplarColor: exemplarColor,
      keyboard: keyboard,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// Derived chart `#8`: `<TimeSeries>` (`BuiTimeSeries`) — values over epoch-ms
/// time with annotations, exemplars, multi-timezone X-axis rows, vertical
/// orientation, and shifted `timeCompare` series (`addons/bui-charts/src/trend/mod.rs`).
class BuiTimeSeries<T> extends StatelessWidget {
  /// Creates a time-indexed chart with annotations, timezones, and `timeCompare`.
  const BuiTimeSeries({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.series = const <BuiTrendSeriesSpec<Never>>[],
    this.xAxis,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.thresholds,
    this.scheme,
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
    this.annotations = const <BuiTrendAnnotation>[],
    this.exemplars = const <(double, double)>[],
    this.exemplarColor,
    this.orientation = BuiTrendOrientation.auto,
    this.timezones = const <int>[],
    this.timeCompare,
    this.keyboard = true,
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Time series chart',
  });

  /// Dataset supplying timestamped rows or columnar `BuiDataFrame` series.
  final BuiDataset<T> data;

  /// Accessor returning epoch-millisecond timestamps for each row.
  final double Function(T row)? x;

  /// Optional timestamp column name when reading a `BuiDataFrame`.
  final String? xField;

  /// Explicit series definitions overriding auto-detected frame columns.
  final List<BuiTrendSeriesSpec<T>> series;

  /// Optional horizontal time X-axis configuration (defaults to `BuiAxisConfig.time()`).
  final BuiAxisConfig? xAxis;

  /// Default vertical Y-axis configuration shared by primary series.
  final BuiAxisConfig yAxis;

  /// Interactive legend placement and layout mode (`hidden`, `list`, `table`).
  final BuiLegendConfig legend;

  /// Hover crosshair and tooltip configuration (`single`, `multi`, `hidden`).
  final BuiTooltipConfig tooltip;

  /// Stepped threshold bands rendered as lines, shaded areas, or gradient stops.
  final BuiThresholds? thresholds;

  /// Default color ramp applied when [gradient] is `BuiTrendGradientMode.scheme`.
  final BuiChartColorRamp? scheme;

  /// Default geometry (`line`, `bars`, or `points`) for series without overrides.
  final BuiTrendDrawStyle drawStyle;

  /// Line path interpolation (`linear`, `smooth`, `stepBefore`, or `stepAfter`).
  final BuiTrendInterpolation interpolation;

  /// Default stroke width in logical pixels for line and outline marks.
  final double lineWidth;

  /// Default stroke dash pattern (`solid`, `dash`, or `dot`).
  final BuiLineStyle lineStyle;

  /// Area fill opacity beneath lines or inside bars (`0.0 .. 1.0`).
  final double fillOpacity;

  /// Gradient fill/stroke mode (`none`, `opacity`, `hue`, or `scheme`).
  final BuiTrendGradientMode gradient;

  /// Name of a second series to fill a shaded confidence band down to.
  final String fillBelowTo;

  /// Visibility rule for vertex point markers (`auto`, `always`, or `never`).
  final BuiPointsMode showPoints;

  /// Diameter of rendered point markers in logical pixels.
  final double pointSize;

  /// Draws formatted numeric value labels directly on marks when `true`.
  final bool showValues;

  /// Policy for connecting across missing (`null` / `NaN`) Y values.
  final BuiTrendNullSpan spanNulls;

  /// Maximum time gap in milliseconds above which a visual break is inserted.
  final double insertNulls;

  /// Horizontal alignment of bar marks relative to each timestamp.
  final BuiTrendBarAlignment barAlignment;

  /// Fraction of each time-step slot width occupied by bar marks (`0.0 .. 1.0`).
  final double barWidthFactor;

  /// Maximum width of an individual bar mark in logical pixels.
  final double barMaxWidth;

  /// Series stacking mode (`none`, `normal`, or `percent`).
  final BuiTrendStacking stacking;

  /// Value pre-transform applied before plotting (`none`, `negativeY`, etc.).
  final BuiTrendValueTransform transform;

  /// Visual rendering style for [thresholds] (`off`, `line`, `area`, `series`).
  final BuiTrendThresholdsStyle thresholdsStyle;

  /// Hides series from tooltip, legend, or canvas surfaces.
  final BuiHideFrom hideFrom;

  /// Vertical marker lines and shaded event regions overlaid on the plot.
  final List<BuiTrendAnnotation> annotations;

  /// Highlighted `(epochMs, y)` exemplar coordinates drawn as accent markers.
  final List<(double, double)> exemplars;

  /// Color override for [exemplars] markers.
  final Color? exemplarColor;

  /// Chart orientation (`auto`, `horizontal`, or `vertical`).
  final BuiTrendOrientation orientation;

  /// UTC offset list (in minutes) rendered as stacked time-axis label rows.
  final List<int> timezones;

  /// Optional millisecond shift drawing a muted comparison baseline underneath.
  final double? timeCompare;

  /// Enables `ArrowLeft`/`ArrowRight` keyboard stepping across timestamps.
  final bool keyboard;

  /// Callback invoked when the user drags a zoom/selection time range.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the time-series chart.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final defaults = BuiResolvedTrendStyle(
      drawStyle: drawStyle,
      interpolation: interpolation,
      lineWidth: lineWidth,
      lineStyle: lineStyle,
      fillOpacity: fillOpacity,
      gradient: gradient,
      fillBelowTo: fillBelowTo,
      showPoints: showPoints,
      pointSize: pointSize,
      showValues: showValues,
      spanNulls: spanNulls,
      insertNulls: insertNulls,
      barAlignment: barAlignment,
      barWidthFactor: barWidthFactor,
      barMaxWidth: barMaxWidth,
      stacking: stacking,
      transform: transform,
      thresholdsStyle: thresholdsStyle,
      hideFrom: hideFrom,
    );

    final internalFields = <BuiInternalTrendField<T>>[
      for (final s in series)
        BuiInternalTrendField<T>(
          y: s.y,
          name: s.name,
          color: s.color,
          yAxis: s.yAxis,
          thresholds: s.thresholds,
          scheme: s.scheme,
          style: BuiResolvedTrendStyle.merge(s, defaults),
        ),
    ];

    final resolvedXAxis = (xAxis ?? BuiAxisConfig.time()).copyWith(
      isTime: true,
      utcOffsetMinutes: timezones.isNotEmpty
          ? timezones.first
          : xAxis?.utcOffsetMinutes,
    );

    return BuiTrendEngineWidget<T>(
      data: data,
      x: x,
      xField: xField,
      fields: internalFields,
      defaultStyle: defaults,
      xAxis: resolvedXAxis,
      yAxis: yAxis,
      thresholds: thresholds,
      scheme: scheme,
      vertical: orientation == BuiTrendOrientation.vertical,
      timezones: timezones,
      annotations: annotations,
      exemplars: exemplars,
      exemplarColor: exemplarColor,
      compareShift: (timeCompare != null && timeCompare != 0.0)
          ? timeCompare
          : null,
      keyboard: keyboard,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}
