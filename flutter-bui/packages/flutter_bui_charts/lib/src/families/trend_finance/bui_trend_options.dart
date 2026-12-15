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

import 'package:meta/meta.dart';

import '../../core/core.dart';

/// Gap-bridging policy for non-finite (`NaN`) samples in `<Trend>` and `<TimeSeries>`
/// (`NullSpan` in `addons/bui-charts/src/trend/options.rs`).
@immutable
class BuiTrendNullSpan {
  const BuiTrendNullSpan._(this._kind, [this.limit = 0.0]);

  /// Breaks the line at every missing value (`NullSpan::Never`).
  const BuiTrendNullSpan.never() : this._(0);

  /// Connects across all missing values (`NullSpan::Always`).
  const BuiTrendNullSpan.always() : this._(1);

  /// Connects across missing values only when `dx <= limit` (`NullSpan::Within`).
  const BuiTrendNullSpan.within(double limit) : this._(2, limit);

  final int _kind;
  final double limit;

  bool get isAlways => _kind == 1;

  bool bridges(double gap) {
    return switch (_kind) {
      0 => false,
      1 => true,
      _ => gap <= limit,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiTrendNullSpan &&
          other._kind == _kind &&
          other.limit == limit);

  @override
  int get hashCode => Object.hash(_kind, limit);
}

/// Horizontal alignment of bars around their X coordinate (`BarAlignment`).
enum BuiTrendBarAlignment { before, center, after }

/// Series stacking configuration (`Stacking` in `trend/options.rs`).
@immutable
class BuiTrendStacking {
  const BuiTrendStacking._({this.group, this.percent = false});

  /// Unstacked independent series (`Stacking::None`).
  const BuiTrendStacking.none() : this._();

  /// Additive stacking within [group] (`Stacking::NORMAL`).
  const BuiTrendStacking.normal([String group = 'A'])
    : this._(group: group, percent: false);

  /// 100% normalized share stacking within [group] (`Stacking::PERCENT`).
  const BuiTrendStacking.percent([String group = 'A'])
    : this._(group: group, percent: true);

  static const BuiTrendStacking normalDefault = BuiTrendStacking.normal();
  static const BuiTrendStacking percentDefault = BuiTrendStacking.percent();

  final String? group;
  final bool percent;

  bool get isEnabled => group != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiTrendStacking &&
          other.group == group &&
          other.percent == percent);

  @override
  int get hashCode => Object.hash(group, percent);
}

/// Per-series value transform (`ValueTransform` in `trend/options.rs`).
enum BuiTrendValueTransform { none, constant, negativeY }

/// Threshold visualization style on `<Trend>` / `<TimeSeries>` (`ThresholdsStyle`).
enum BuiTrendThresholdsStyle {
  off,
  line,
  dashed,
  area,
  lineAndArea,
  dashedAndArea,
  series;

  bool get showsArea =>
      this == BuiTrendThresholdsStyle.area ||
      this == BuiTrendThresholdsStyle.lineAndArea ||
      this == BuiTrendThresholdsStyle.dashedAndArea;

  bool? get lineIsDashed => switch (this) {
    BuiTrendThresholdsStyle.line ||
    BuiTrendThresholdsStyle.lineAndArea => false,
    BuiTrendThresholdsStyle.dashed ||
    BuiTrendThresholdsStyle.dashedAndArea => true,
    _ => null,
  };
}

/// Plot orientation for `<Trend>`, `<TimeSeries>`, and `<Candlestick>` (`VizOrientation`).
enum BuiTrendOrientation { auto, horizontal, vertical }

/// Point or region event annotation on `<Trend>`, `<TimeSeries>`, or `<Candlestick>`
/// (`Annotation` in `addons/bui-charts/src/trend/marks.rs`).
@immutable
class BuiTrendAnnotation {
  const BuiTrendAnnotation._({
    required this.time,
    this.end,
    required this.title,
    this.text = '',
    this.color,
  });

  /// Vertical event marker at [time].
  const BuiTrendAnnotation.at(
    double time,
    String title, {
    String text = '',
    Color? color,
  }) : this._(time: time, title: title, text: text, color: color);

  /// Highlighted span region from [from] to [to].
  const BuiTrendAnnotation.region(
    double from,
    double to,
    String title, {
    String text = '',
    Color? color,
  }) : this._(time: from, end: to, title: title, text: text, color: color);

  final double time;
  final double? end;
  final String title;
  final String text;
  final Color? color;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiTrendAnnotation &&
          other.time == time &&
          other.end == end &&
          other.title == title &&
          other.text == text &&
          other.color == color);

  @override
  int get hashCode => Object.hash(time, end, title, text, color);
}

/// Extended `<TrendSeries>` specification supporting all per-series overrides
/// (`spanNulls`, `insertNulls`, `barAlignment`, `barWidthFactor`, `barMaxWidth`,
/// `stacking`, `transform`, `thresholdsStyle`) while remaining a drop-in
/// subtype of [BuiTrendSeriesSpec].
@immutable
class BuiTrendFieldSpec<T> extends BuiTrendSeriesSpec<T> {
  const BuiTrendFieldSpec({
    required super.y,
    super.name,
    super.color,
    super.yAxis,
    super.thresholds,
    super.scheme,
    super.drawStyle,
    super.interpolation,
    super.lineWidth,
    super.lineStyle,
    super.fillOpacity,
    super.gradient,
    super.fillBelowTo,
    super.showPoints,
    super.pointSize,
    super.showValues,
    super.hideFrom,
    this.spanNulls,
    this.insertNulls,
    this.barAlignment,
    this.barWidthFactor,
    this.barMaxWidth,
    this.stacking,
    this.transform,
    this.thresholdsStyle,
  });

  final BuiTrendNullSpan? spanNulls;
  final double? insertNulls;
  final BuiTrendBarAlignment? barAlignment;
  final double? barWidthFactor;
  final double? barMaxWidth;
  final BuiTrendStacking? stacking;
  final BuiTrendValueTransform? transform;
  final BuiTrendThresholdsStyle? thresholdsStyle;
}

/// Display mode for `<Candlestick>` and `<HeikinAshi>` (`CandleMode` in `candlestick/options.rs`).
enum BuiCandleMode {
  candles,
  candlesVolume,
  volume;

  bool get showsPrice => this != BuiCandleMode.volume;
  bool get showsVolume => this != BuiCandleMode.candles;
}

/// Price glyph style for `<Candlestick>` and `<HeikinAshi>` (`CandleStyle`).
enum BuiCandleStyle { candles, ohlcBars }

/// Candle directional coloring strategy (`ColorStrategy` in `candlestick/options.rs`).
enum BuiCandleColorStrategy { openClose, closeClose }
