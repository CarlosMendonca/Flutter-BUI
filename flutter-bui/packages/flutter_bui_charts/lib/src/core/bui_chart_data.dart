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

import 'dart:ui' show Color;

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import 'bui_chart_axes_and_grid.dart';
import 'bui_chart_format.dart';
import 'bui_chart_palettes.dart';

/// Named numeric table matching `Frame<N>` in `addons/bui-charts/src/data.rs`.
@immutable
class BuiDataFrame {
  const BuiDataFrame({
    required this.names,
    this.rows = const <List<double>>[],
    this.sizeFieldIndex,
    this.colorFieldSpec,
  });

  /// Constructs a [BuiDataFrame] from named column vectors, padding shorter
  /// columns with `double.nan` (`Frame::from_columns`).
  factory BuiDataFrame.fromColumns(List<(String, List<double>)> columns) {
    if (columns.isEmpty) {
      return const BuiDataFrame(names: <String>[]);
    }
    var maxLen = 0;
    for (final col in columns) {
      if (col.$2.length > maxLen) maxLen = col.$2.length;
    }
    final rows = <List<double>>[
      for (var r = 0; r < maxLen; r++)
        <double>[
          for (final col in columns) r < col.$2.length ? col.$2[r] : double.nan,
        ],
    ];
    return BuiDataFrame(
      names: <String>[for (final col in columns) col.$1],
      rows: rows,
    );
  }

  final List<String> names;
  final List<List<double>> rows;
  final int? sizeFieldIndex;
  final (int, BuiChartColorRamp)? colorFieldSpec;

  int? indexOfField(String field) {
    final idx = names.indexOf(field);
    return idx >= 0 ? idx : null;
  }

  BuiDataFrame withRows(List<List<double>> nextRows) => BuiDataFrame(
    names: names,
    rows: nextRows,
    sizeFieldIndex: sizeFieldIndex,
    colorFieldSpec: colorFieldSpec,
  );

  BuiDataFrame withSizeField(String field) => BuiDataFrame(
    names: names,
    rows: rows,
    sizeFieldIndex: indexOfField(field),
    colorFieldSpec: colorFieldSpec,
  );

  BuiDataFrame withColorField(String field, BuiChartColorRamp scheme) {
    final idx = indexOfField(field);
    return BuiDataFrame(
      names: names,
      rows: rows,
      sizeFieldIndex: sizeFieldIndex,
      colorFieldSpec: idx == null ? null : (idx, scheme),
    );
  }

  /// Returns a row-value closure for [field] (`Frame::get`).
  double Function(List<double> row) accessor(String field) {
    final idx = indexOfField(field);
    return (List<double> row) =>
        (idx != null && idx < row.length) ? row[idx] : double.nan;
  }

  /// Strips words shared by the start/end of all [seriesNames] and returns
  /// `(commonAxisLabel, trimmedSeriesNames)` (`addons/bui-charts/src/names.rs`).
  static (String?, List<String>) trimSharedAffixes(List<String> seriesNames) {
    if (seriesNames.isEmpty) return (null, const <String>[]);
    if (seriesNames.length == 1) return (seriesNames.first, seriesNames);
    final tokenized = <List<String>>[
      for (final s in seriesNames) s.trim().split(RegExp(r'\s+')),
    ];
    final minWords = tokenized
        .map((List<String> w) => w.length)
        .reduce((int a, int b) => a < b ? a : b);
    var prefix = 0;
    while (prefix < minWords - 1) {
      final candidate = tokenized.first[prefix];
      if (tokenized.every((List<String> w) => w[prefix] == candidate)) {
        prefix++;
      } else {
        break;
      }
    }
    var suffix = 0;
    while (prefix + suffix < minWords - 1) {
      final candidate = tokenized.first[tokenized.first.length - 1 - suffix];
      if (tokenized.every(
        (List<String> w) => w[w.length - 1 - suffix] == candidate,
      )) {
        suffix++;
      } else {
        break;
      }
    }
    if (prefix == 0 && suffix == 0) {
      return (null, seriesNames);
    }
    final shared = <String>[
      ...tokenized.first.take(prefix),
      ...tokenized.first.skip(tokenized.first.length - suffix),
    ].join(' ');
    final trimmed = <String>[
      for (final words in tokenized)
        words.sublist(prefix, words.length - suffix).join(' '),
    ];
    return (shared.isEmpty ? null : shared, trimmed);
  }
}

/// Zero-reshape typed data source (`Dataset<T>` in `addons/bui-charts/src/data.rs`),
/// supporting immutable `List<T>`, reactive `ValueListenable<List<T>>` signals,
/// and `BuiDataFrame` / `ValueListenable<BuiDataFrame>`.
abstract class BuiDataset<T> {
  const BuiDataset();

  /// Wraps a fixed `List<T>`.
  factory BuiDataset.list(List<T> rows) = _ListDataset<T>;

  /// Wraps a reactive `ValueListenable<List<T>>` (`ValueNotifier`, etc.).
  factory BuiDataset.listenable(ValueListenable<List<T>> listenable) =
      _ListenableDataset<T>;

  /// Wraps a columnar/row [BuiDataFrame] (`T == List<double>`).
  static BuiDataset<List<double>> frame(BuiDataFrame frame) =>
      _FrameDataset(frame);

  /// Wraps a reactive `ValueListenable<BuiDataFrame>`.
  static BuiDataset<List<double>> listenableFrame(
    ValueListenable<BuiDataFrame> listenable,
  ) => _ListenableFrameDataset(listenable);

  List<T> get rows;
  BuiDataFrame? get frameSchema => null;
  Listenable? get listenable => null;
}

class _ListDataset<T> extends BuiDataset<T> {
  const _ListDataset(this.rows);

  @override
  final List<T> rows;
}

class _ListenableDataset<T> extends BuiDataset<T> {
  const _ListenableDataset(this._notifier);

  final ValueListenable<List<T>> _notifier;

  @override
  List<T> get rows => _notifier.value;

  @override
  Listenable get listenable => _notifier;
}

class _FrameDataset extends BuiDataset<List<double>> {
  const _FrameDataset(this._frame);

  final BuiDataFrame _frame;

  @override
  List<List<double>> get rows => _frame.rows;

  @override
  BuiDataFrame get frameSchema => _frame;
}

class _ListenableFrameDataset extends BuiDataset<List<double>> {
  const _ListenableFrameDataset(this._notifier);

  final ValueListenable<BuiDataFrame> _notifier;

  @override
  List<List<double>> get rows => _notifier.value.rows;

  @override
  BuiDataFrame get frameSchema => _notifier.value;

  @override
  Listenable get listenable => _notifier;
}

/// Controls where a series is hidden (`HideFrom` in `plot/line.rs`).
@immutable
class BuiHideFrom {
  const BuiHideFrom({
    this.legend = false,
    this.tooltip = false,
    this.viz = false,
  });

  static const BuiHideFrom none = BuiHideFrom();
  static const BuiHideFrom hiddenMark = BuiHideFrom(
    legend: true,
    tooltip: true,
  );
  static const BuiHideFrom quietLegend = BuiHideFrom(legend: true);

  final bool legend;
  final bool tooltip;
  final bool viz;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiHideFrom &&
          other.legend == legend &&
          other.tooltip == tooltip &&
          other.viz == viz);

  @override
  int get hashCode => Object.hash(legend, tooltip, viz);
}

/// Stroke dash style (`LineStyle` in `addons/bui-charts/src/plot/line.rs`).
@immutable
class BuiLineStyle {
  const BuiLineStyle.solid() : dashPattern = null, dotGap = null;

  const BuiLineStyle.dash([this.dashPattern = const <double>[10.0, 10.0]])
    : dotGap = null;

  const BuiLineStyle.dot([double this.dotGap = 10.0]) : dashPattern = null;

  static const BuiLineStyle solidStyle = BuiLineStyle.solid();
  static const BuiLineStyle dashedStyle = BuiLineStyle.dash();
  static const BuiLineStyle dottedStyle = BuiLineStyle.dot();

  final List<double>? dashPattern;
  final double? dotGap;

  bool get isSolid => dashPattern == null && dotGap == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiLineStyle &&
          const ListEquality<double>().equals(other.dashPattern, dashPattern) &&
          other.dotGap == dotGap);

  @override
  int get hashCode => Object.hash(
    dashPattern == null ? null : Object.hashAll(dashPattern!),
    dotGap,
  );
}

/// Point marker shape (`PointShape` in `xy_chart/style.rs` + diamonds/crosses).
enum BuiPointShape { circle, square, diamond, cross, ring }

/// XY series show mode (`Show` in `xy_chart/style.rs`).
enum BuiXyShowMode { points, lines, pointsAndLines }

/// Per-series or per-point color specification (`Color<T>` in `xy_chart/series.rs`).
@immutable
class BuiSeriesColor<T> {
  const BuiSeriesColor.fixed(Color this.fixedColor)
    : valueAccessor = null,
      ramp = null;

  const BuiSeriesColor.byValue(
    double Function(T row) this.valueAccessor,
    BuiChartColorRamp this.ramp,
  ) : fixedColor = null;

  final Color? fixedColor;
  final double Function(T row)? valueAccessor;
  final BuiChartColorRamp? ramp;
}

/// Shared `<Series>` descriptor for `<XYChart>` (`XYSeries<T>`).
@immutable
class BuiXySeriesSpec<T> {
  const BuiXySeriesSpec({
    required this.x,
    required this.y,
    this.name,
    this.size,
    this.color,
    this.show,
    this.pointSize,
    this.sizeRange,
    this.pointShape,
    this.pointStrokeWidth,
    this.fillOpacity,
    this.lineWidth,
    this.lineStyle,
    this.hideFrom,
  });

  final double Function(T row) x;
  final double Function(T row) y;
  final String? name;
  final double Function(T row)? size;
  final BuiSeriesColor<T>? color;
  final BuiXyShowMode? show;
  final double? pointSize;
  final (double, double)? sizeRange;
  final BuiPointShape? pointShape;
  final double? pointStrokeWidth;
  final double? fillOpacity;
  final double? lineWidth;
  final BuiLineStyle? lineStyle;
  final BuiHideFrom? hideFrom;
}

/// Draw style for `<Trend>` / `<TimeSeries>` (`DrawStyle` in `trend/options.rs`).
enum BuiTrendDrawStyle { line, bars, points }

/// Line interpolation mode (`Interpolation` in `trend/options.rs`).
enum BuiTrendInterpolation { linear, smooth, stepBefore, stepAfter }

/// Area/stroke gradient mode (`GradientMode` in `trend/options.rs`).
enum BuiTrendGradientMode { none, opacity, hue, scheme }

/// Point visibility mode (`PointsMode` in `trend/options.rs`).
enum BuiPointsMode { auto, always, never }

/// Shared `<TrendSeries>` descriptor usable across `<Trend>`, `<TimeSeries>`,
/// `<Candlestick>`, `<Horizon>`, `<Oscilloscope>`, and `<RadiationPattern>`.
@immutable
class BuiTrendSeriesSpec<T> {
  const BuiTrendSeriesSpec({
    required this.y,
    this.name,
    this.color,
    this.yAxis,
    this.thresholds,
    this.scheme,
    this.drawStyle,
    this.interpolation,
    this.lineWidth,
    this.lineStyle,
    this.fillOpacity,
    this.gradient,
    this.fillBelowTo,
    this.showPoints,
    this.pointSize,
    this.showValues,
    this.hideFrom,
  });

  final double Function(T row) y;
  final String? name;
  final Color? color;
  final BuiAxisConfig? yAxis;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
  final BuiTrendDrawStyle? drawStyle;
  final BuiTrendInterpolation? interpolation;
  final double? lineWidth;
  final BuiLineStyle? lineStyle;
  final double? fillOpacity;
  final BuiTrendGradientMode? gradient;
  final String? fillBelowTo;
  final BuiPointsMode? showPoints;
  final double? pointSize;
  final bool? showValues;
  final BuiHideFrom? hideFrom;
}

/// Shared `<HistogramSeries>` descriptor (`src/histogram/mod.rs`).
@immutable
class BuiHistogramSeriesSpec<T> {
  const BuiHistogramSeriesSpec({
    required this.value,
    this.name,
    this.color,
    this.fillOpacity,
    this.lineWidth,
    this.gradient,
    this.hideFrom,
  });

  final double Function(T row) value;
  final String? name;
  final Color? color;
  final double? fillOpacity;
  final double? lineWidth;
  final BuiTrendGradientMode? gradient;
  final BuiHideFrom? hideFrom;
}

/// Shared `<StatusRow>` / `<StateRow>` descriptor (`state_timeline` & `status_history`).
@immutable
class BuiStatusRowSpec<T> {
  const BuiStatusRowSpec({
    required this.value,
    this.name,
    this.mappings,
    this.thresholds,
    this.fixedColor,
    this.fillOpacity,
    this.lineWidth,
    this.hideFrom,
  });

  final BuiStateValue Function(T row) value;
  final String? name;
  final BuiValueMappings? mappings;
  final BuiThresholds? thresholds;
  final Color? fixedColor;
  final double? fillOpacity;
  final double? lineWidth;
  final BuiHideFrom? hideFrom;
}

/// Shared `<Stage>` descriptor for `<Alluvial>` (`src/derived/flow.rs`).
@immutable
class BuiAlluvialStageSpec<T> {
  const BuiAlluvialStageSpec({required this.name, required this.value});

  final String name;
  final String Function(T row) value;
}

/// Shared `<Oxide>` descriptor for `<Harker>` (`src/derived/science.rs`).
@immutable
class BuiHarkerOxideSpec<T> {
  const BuiHarkerOxideSpec({required this.name, required this.value});

  final String name;
  final double Function(T row) value;
}
