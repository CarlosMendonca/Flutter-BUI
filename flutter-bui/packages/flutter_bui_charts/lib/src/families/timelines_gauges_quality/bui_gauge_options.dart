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

import 'package:flutter/painting.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:meta/meta.dart';

import '../../core/core.dart';

/// Bar rendering style for [BuiBarGauge] (`BarDisplay` in `bar_gauge/options.rs`).
enum BuiBarDisplay {
  /// Smooth gradient across active threshold steps or color scheme stops.
  gradient,

  /// Retro segmented LCD cells lit up to the bar's value.
  lcd,

  /// Translucent fill with a solid leading edge cap.
  basic,
}

/// Value text tinting mode for [BuiBarGauge] (`ValueMode` in `bar_gauge/options.rs`).
enum BuiBarValueMode {
  /// Tints the value text with the bar's resolved color.
  color,

  /// Uses the theme's standard foreground text color.
  text,

  /// Hides the value label.
  hidden,
}

/// Name label placement for horizontal [BuiBarGauge] rows (`NamePlacement`).
enum BuiBarNamePlacement {
  /// Places the name above tall rows (`height > 40`) and to the left of compact rows.
  auto,

  /// Places the name above the bar track.
  top,

  /// Places the name to the left of the bar track.
  left,

  /// Hides the name label.
  hidden,
}

/// Controls which labels render inside [BuiBarGauge], [BuiStat], and [BuiGauge] (`TextMode`).
enum BuiGaugeTextMode {
  /// Automatically shows values and, when multiple or named items exist, names.
  auto,

  /// Shows both the value and item name.
  valueAndName,

  /// Shows only the formatted value.
  value,

  /// Shows only the item name.
  name,

  /// Hides all text labels.
  none;

  /// Whether item names should be shown given [count] visible items and [named].
  bool showsName(int count, {required bool named}) {
    return switch (this) {
      BuiGaugeTextMode.auto => count != 1 || named,
      BuiGaugeTextMode.valueAndName || BuiGaugeTextMode.name => true,
      BuiGaugeTextMode.value || BuiGaugeTextMode.none => false,
    };
  }

  /// Whether formatted values should be shown.
  bool get showsValue =>
      this != BuiGaugeTextMode.name && this != BuiGaugeTextMode.none;
}

/// Layout orientation for [BuiBarGauge], [BuiStat], and [BuiGauge] (`BarOrientation`).
enum BuiBarOrientation {
  /// Automatically picks grid/columns or rows from available aspect ratio.
  auto,

  /// Horizontal stacked rows.
  horizontal,

  /// Vertical side-by-side columns.
  vertical,
}

/// Slot sizing constraints for [BuiBarGauge] and [BuiGauge] (`Sizing` in `bar_gauge/options.rs`).
@immutable
class BuiGaugeSizing {
  /// Automatic responsive sizing (`minWidth: 8`, `minHeight: 16`, `maxHeight: 300`).
  const BuiGaugeSizing.auto()
    : minWidth = 8.0,
      minHeight = 16.0,
      maxHeight = 300.0,
      isManual = false;

  /// Explicit logical pixel constraints (`Sizing::Manual`).
  const BuiGaugeSizing.manual({
    this.minWidth = 8.0,
    this.minHeight = 16.0,
    this.maxHeight = 300.0,
  }) : isManual = true;

  final double minWidth;
  final double minHeight;
  final double maxHeight;
  final bool isManual;

  /// Returns scaled `(minWidth, minHeight, maxHeight)` in logical pixels.
  (double, double, double) limits(double scale) =>
      (minWidth * scale, minHeight * scale, maxHeight * scale);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiGaugeSizing &&
          other.minWidth == minWidth &&
          other.minHeight == minHeight &&
          other.maxHeight == maxHeight &&
          other.isManual == isManual);

  @override
  int get hashCode => Object.hash(minWidth, minHeight, maxHeight, isManual);
}

/// Row/column reduction rule (`Reduce` in `bar_gauge/options.rs`).
@immutable
class BuiGaugeReduce {
  /// Reduces each series/column to a single scalar with [calc].
  const BuiGaugeReduce.calc(BuiCalc this.calc) : limit = null;

  /// Emits one item per input row/cell without reducing, optionally capped at [limit].
  const BuiGaugeReduce.all({this.limit}) : calc = null;

  /// Default reducer (`Calc::Last`).
  static const BuiGaugeReduce last = BuiGaugeReduce.calc(BuiCalc.last);

  final BuiCalc? calc;
  final int? limit;

  bool get isAll => calc == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiGaugeReduce && other.calc == calc && other.limit == limit);

  @override
  int get hashCode => Object.hash(calc, limit);
}

enum _GaugeColorMode { thresholds, palette, scheme, fixed }

/// Color mapping rule shared across timelines, gauges, and stat panels
/// (`GaugeColor` in `addons/bui-charts/src/bar_gauge/options.rs`).
@immutable
class BuiGaugeColor {
  /// Colors values by the highest active threshold step reached (`GaugeColor::Thresholds`).
  const BuiGaugeColor.thresholds()
    : _mode = _GaugeColorMode.thresholds,
      scheme = null,
      ramp = null,
      fixedColor = null;

  /// Assigns categorical palette colors by item/lane index (`GaugeColor::Palette`).
  const BuiGaugeColor.palette()
    : _mode = _GaugeColorMode.palette,
      scheme = null,
      ramp = null,
      fixedColor = null;

  /// Samples a built-in continuous theme color scheme (`GaugeColor::Scheme`).
  const BuiGaugeColor.scheme(BuiChartScheme this.scheme)
    : _mode = _GaugeColorMode.scheme,
      ramp = null,
      fixedColor = null;

  /// Samples a custom [BuiChartColorRamp] over `[min, max]`.
  const BuiGaugeColor.ramp(BuiChartColorRamp this.ramp)
    : _mode = _GaugeColorMode.scheme,
      scheme = null,
      fixedColor = null;

  /// Uses a single fixed [Color] (`GaugeColor::Fixed`).
  const BuiGaugeColor.fixed(Color this.fixedColor)
    : _mode = _GaugeColorMode.fixed,
      scheme = null,
      ramp = null;

  final _GaugeColorMode _mode;
  final BuiChartScheme? scheme;
  final BuiChartColorRamp? ramp;
  final Color? fixedColor;

  bool get isThresholds => _mode == _GaugeColorMode.thresholds;
  bool get isPalette => _mode == _GaugeColorMode.palette;
  bool get isScheme => _mode == _GaugeColorMode.scheme;
  bool get isFixed => _mode == _GaugeColorMode.fixed;

  /// Effective [BuiChartColorRamp] when [isScheme] is `true`.
  BuiChartColorRamp? get effectiveRamp {
    if (ramp != null) return ramp;
    if (scheme != null) return BuiChartColorRamp.builtin(scheme!);
    return null;
  }

  /// Resolves the color for [value] at [index] within [range] (`GaugeColor::at`).
  Color resolveAt({
    required double value,
    required int index,
    required BuiThresholds steps,
    required (double, double) range,
    required BuiChartColors colors,
  }) {
    switch (_mode) {
      case _GaugeColorMode.thresholds:
        return steps.colorFor(value, range) ?? colors.fallback;
      case _GaugeColorMode.palette:
        return colors.series(index);
      case _GaugeColorMode.scheme:
        final activeRamp = effectiveRamp;
        if (activeRamp == null) return colors.fallback;
        final t = BuiThresholds.percentInRange(
          value,
          range.$1,
          range.$2,
        ).clamp(0.0, 1.0);
        return activeRamp.sample(colors, t) ?? colors.fallback;
      case _GaugeColorMode.fixed:
        return fixedColor ?? colors.fallback;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiGaugeColor &&
          other._mode == _mode &&
          other.scheme == scheme &&
          other.ramp == ramp &&
          other.fixedColor == fixedColor);

  @override
  int get hashCode => Object.hash(_mode, scheme, ramp, fixedColor);
}

/// Internal reduced item shared by [BuiBarGauge], [BuiStat], and [BuiGauge]
/// (`single_stat::Item` in `addons/bui-charts/src/single_stat/model.rs`).
@internal
@immutable
class BuiSingleStatItem {
  const BuiSingleStatItem({
    required this.name,
    required this.value,
    required this.text,
    this.change,
    this.xs = const <double>[],
    this.ys = const <double>[],
  });

  final String name;
  final double value;
  final String text;
  final double? change;
  final List<double> xs;
  final List<double> ys;

  bool get hasSparkline => ys.length > 1 && xs.length == ys.length;
}

/// Extracted collection of [BuiSingleStatItem]s and their finite value extent.
@internal
@immutable
class BuiSingleStatValues {
  const BuiSingleStatValues({required this.items, required this.extent});

  final List<BuiSingleStatItem> items;
  final (double, double) extent;
}

/// Shared math, text fitting, grid layout, and sparkline helpers ported 1:1
/// from `addons/bui-charts/src/single_stat/` and `src/text.rs`.
@internal
abstract final class BuiSingleStatEngine {
  /// Formats [value] according to explicit [format], [decimals], or `trimmed` (`Text::of`).
  static String formatScalar(
    double value, {
    String Function(double value)? format,
    int? decimals,
  }) {
    if (format != null) return format(value);
    if (decimals != null) return BuiChartFormat.fixed(value, decimals);
    return BuiChartFormat.trimmed(value);
  }

  /// First-to-last finite percent change (`single_stat::percent_change`).
  static double? computePercentChange(List<double> column) {
    double? first;
    double? last;
    for (final v in column) {
      if (v.isFinite) {
        first ??= v;
        last = v;
      }
    }
    if (first == null || last == null || first == 0.0) return null;
    final change = ((last - first) / first) * 100.0;
    return change.isFinite ? change : null;
  }

  /// Formats [change] to 3 significant figures with `%` suffix (`single_stat::percent_text`).
  static String formatPercentChange(double change) {
    if (!change.isFinite) return '0%';
    final magnitude = change.abs();
    final digits = magnitude == 0.0
        ? 0
        : math.max(0, 2 - (math.log(magnitude) / math.ln10).floor());
    var text = change.toStringAsFixed(digits.clamp(0, 10));
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      if (text.endsWith('.')) {
        text = text.substring(0, text.length - 1);
      }
    }
    if (text == '-0') text = '0';
    return '$text%';
  }

  /// Extracts [BuiSingleStatValues] from any [BuiDataset] (`Source::each` & `Values::refresh`).
  static BuiSingleStatValues extract<T>({
    required BuiDataset<T> data,
    String Function(T row)? name,
    double Function(T row)? value,
    double Function(T row)? x,
    String? xField,
    List<String>? fields,
    required BuiGaugeReduce reduce,
    String Function(double value)? format,
    int? decimals,
    required bool needSparkline,
    required bool needPercentChange,
  }) {
    final rows = data.rows;
    final schema = data.frameSchema;
    if (rows.isEmpty && (schema == null || schema.rows.isEmpty)) {
      return const BuiSingleStatValues(
        items: <BuiSingleStatItem>[],
        extent: (0.0, 1.0),
      );
    }
    final skipIndex = (schema != null && xField != null)
        ? schema.indexOfField(xField)
        : null;

    final xs = <double>[];
    if (x != null) {
      for (final r in rows) {
        xs.add(x(r));
      }
    } else if (schema != null && skipIndex != null) {
      for (final r in schema.rows) {
        xs.add(skipIndex < r.length ? r[skipIndex] : double.nan);
      }
    } else {
      for (var i = 0; i < rows.length; i++) {
        xs.add(i.toDouble());
      }
    }

    var low = double.infinity;
    var high = double.negativeInfinity;
    final items = <BuiSingleStatItem>[];

    void pushItem(String itemName, double scalar, List<double>? col) {
      if (col != null) {
        for (final n in col) {
          if (n.isFinite) {
            if (n < low) low = n;
            if (n > high) high = n;
          }
        }
      } else if (scalar.isFinite) {
        if (scalar < low) low = scalar;
        if (scalar > high) high = scalar;
      }

      final keepSeries = needSparkline && col != null && col.length > 1;
      items.add(
        BuiSingleStatItem(
          name: itemName,
          value: scalar,
          text: formatScalar(scalar, format: format, decimals: decimals),
          change: (needPercentChange && col != null)
              ? computePercentChange(col)
              : null,
          xs: keepSeries ? xs : const <double>[],
          ys: keepSeries ? List<double>.unmodifiable(col) : const <double>[],
        ),
      );
    }

    if (value != null) {
      if (reduce.isAll) {
        final cap = reduce.limit ?? rows.length;
        final count = math.min(rows.length, cap);
        for (var i = 0; i < count; i++) {
          final r = rows[i];
          pushItem(name != null ? name(r) : '', value(r), null);
        }
      } else {
        final col = <double>[for (final r in rows) value(r)];
        final reduced = reduce.calc!.apply(col) ?? double.nan;
        final label = (name != null && rows.isNotEmpty) ? name(rows.last) : '';
        pushItem(label, reduced, col);
      }
    } else if (schema != null) {
      final selectedFields = <int>[
        for (var f = 0; f < schema.names.length; f++)
          if (f != skipIndex &&
              (fields == null || fields.contains(schema.names[f])))
            f,
      ];
      if (!reduce.isAll) {
        for (final f in selectedFields) {
          final col = <double>[
            for (final r in schema.rows) f < r.length ? r[f] : double.nan,
          ];
          final reduced = reduce.calc!.apply(col) ?? double.nan;
          pushItem(schema.names[f], reduced, col);
        }
      } else {
        final cap =
            reduce.limit ?? (schema.rows.length * selectedFields.length);
        var emitted = 0;
        for (final r in schema.rows) {
          for (final f in selectedFields) {
            if (emitted >= cap) break;
            final v = f < r.length ? r[f] : double.nan;
            pushItem(schema.names[f], v, null);
            emitted++;
          }
          if (emitted >= cap) break;
        }
      }
    }

    final extent = low <= high ? (low, high) : (0.0, 1.0);
    return BuiSingleStatValues(items: items, extent: extent);
  }

  /// Fits largest font size in logical pixels for [text] inside `[maxWidth, maxHeight]`
  /// with [lineHeight] em (`text::fit` in `addons/bui-charts/src/text.rs`).
  static double fitFontSize(
    String text, {
    required double maxWidth,
    required double maxHeight,
    required double lineHeight,
    required BuiMetrics metrics,
  }) {
    if (maxWidth <= 0.0 || maxHeight <= 0.0) return 0.0;
    const probeSize = 14.0;
    final measured = text.isEmpty
        ? probeSize * 0.6
        : BuiTypography.measureWidth(
            text,
            metrics: metrics,
            fontSizeOverride: probeSize,
          );
    final byWidth = (maxWidth / (measured + 2.0)) * probeSize;
    final byHeight = maxHeight / math.max(0.5, lineHeight);
    return math.max(0.0, math.min(byWidth, byHeight));
  }

  /// Computes Grafana-style responsive cell rectangles (`single_stat/grid.rs`).
  static List<Rect> layoutCells({
    required Rect bounds,
    required int count,
    required BuiBarOrientation orientation,
    required double spacing,
    (double, double) minimum = const (0.0, 0.0),
  }) {
    final width = bounds.width;
    final height = bounds.height;
    if (count <= 0 || width <= 0.0 || height <= 0.0) return const <Rect>[];

    Rect cellAt(double x, double y, double w, double h) => Rect.fromLTWH(
      bounds.left + x,
      bounds.top + y,
      math.max(0.0, w),
      math.max(0.0, h),
    );

    final n = count.toDouble();
    switch (orientation) {
      case BuiBarOrientation.auto:
        double childSize(double w, double h, double cnt) {
          final parts = math.sqrt((cnt * w) / h).ceilToDouble();
          if (((parts * h) / w).floorToDouble() * parts < cnt) {
            return h / ((parts * h) / w).ceilToDouble();
          }
          return w / parts;
        }

        final sq = math.max(
          childSize(width, height, n),
          childSize(height, width, n),
        );
        final rawCols = math.max(1, (width / math.max(1.0, sq)).floor());
        final rows = (count + rawCols - 1) ~/ rawCols;
        final cols = (count + rows - 1) ~/ rows;
        final lastRowCount = (cols - (cols * rows - count)).toDouble();

        double share(double total, double parts) =>
            total / parts - spacing + spacing / parts;

        final cellW = share(width, cols.toDouble());
        final cellH = share(height, rows.toDouble());
        final lastW = share(width, math.max(1.0, lastRowCount));

        return <Rect>[
          for (var idx = 0; idx < count; idx++)
            () {
              final r = idx ~/ cols;
              final c = idx % cols;
              final itemW = (r == rows - 1) ? lastW : cellW;
              return cellAt(
                c * (itemW + spacing),
                r * (cellH + spacing),
                itemW,
                cellH,
              );
            }(),
        ];

      case BuiBarOrientation.horizontal:
        final itemH = math.max(minimum.$2, (height + spacing) / n - spacing);
        return <Rect>[
          for (var idx = 0; idx < count; idx++)
            cellAt(0.0, idx * (itemH + spacing), width, itemH),
        ];

      case BuiBarOrientation.vertical:
        final itemW = math.max(minimum.$1, width / n - spacing + spacing / n);
        return <Rect>[
          for (var idx = 0; idx < count; idx++)
            cellAt(idx * (itemW + spacing), 0.0, itemW, height),
        ];
    }
  }

  /// Paints an embedded sparkline (`single_stat/sparkline.rs`).
  static void paintSparkline(
    Canvas canvas, {
    required Rect bounds,
    required List<double> xs,
    required List<double> ys,
    required Color lineColor,
    Color? solidFill,
    (Color, Color)? verticalGradientFill,
    bool smooth = false,
    double strokeWidth = 1.2,
  }) {
    if (bounds.width <= 1.0 || bounds.height <= 1.0) return;
    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    final len = math.min(xs.length, ys.length);
    for (var i = 0; i < len; i++) {
      final xv = xs[i];
      final yv = ys[i];
      if (xv.isFinite && yv.isFinite) {
        if (xv < minX) minX = xv;
        if (xv > maxX) maxX = xv;
        if (yv < minY) minY = yv;
        if (yv > maxY) maxY = yv;
      }
    }
    if (!minX.isFinite || !minY.isFinite) return;

    double loY = minY;
    double hiY = maxY;
    if (hiY <= loY) {
      if (loY == 0.0) {
        loY = 0.0;
        hiY = 1.0;
      } else {
        loY -= loY.abs() * 0.1;
        hiY += hiY.abs() * 0.1;
      }
    }
    final spanX = maxX > minX ? (maxX - minX) : 1.0;
    final spanY = hiY > loY ? (hiY - loY) : 1.0;

    final points = <Offset>[];
    for (var i = 0; i < len; i++) {
      final xv = xs[i];
      final yv = ys[i];
      if (xv.isFinite && yv.isFinite) {
        points.add(
          Offset(
            bounds.left + bounds.width * ((xv - minX) / spanX),
            bounds.bottom - bounds.height * ((yv - loY) / spanY),
          ),
        );
      }
    }
    if (points.length < 2) return;

    final strokePath = _buildSparklinePath(points, smooth: smooth);

    if (solidFill != null || verticalGradientFill != null) {
      final areaPath = Path.from(strokePath)
        ..lineTo(points.last.dx, bounds.bottom)
        ..lineTo(points.first.dx, bounds.bottom)
        ..close();

      final fillPaint = Paint()..style = PaintingStyle.fill;
      if (verticalGradientFill != null) {
        fillPaint.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[verticalGradientFill.$1, verticalGradientFill.$2],
        ).createShader(bounds);
      } else {
        fillPaint.color = solidFill!;
      }
      canvas
        ..save()
        ..clipRect(bounds)
        ..drawPath(areaPath, fillPaint)
        ..restore();
    }

    canvas
      ..save()
      ..clipRect(bounds.inflate(strokeWidth))
      ..drawPath(
        strokePath,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      )
      ..restore();
  }

  static Path _buildSparklinePath(List<Offset> pts, {required bool smooth}) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (!smooth || pts.length < 3) {
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      return path;
    }
    // Catmull-Rom cubic segments with tau = 0.25 (tension 0.5).
    const tau = 0.25;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i > 0 ? pts[i - 1] : pts[i];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) * tau / 1.5,
        p1.dy + (p2.dy - p0.dy) * tau / 1.5,
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) * tau / 1.5,
        p2.dy - (p3.dy - p1.dy) * tau / 1.5,
      );
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  /// Shifts HSL saturation by [deltaPercent] (`-100..100`).
  static Color saturate(Color color, double deltaPercent) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation((hsl.saturation + deltaPercent / 100.0).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: color.a);
  }

  /// Shifts HSL lightness by [deltaPercent] (`-100..100`).
  static Color shiftLightness(Color color, double deltaPercent) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + deltaPercent / 100.0).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: color.a);
  }
}
