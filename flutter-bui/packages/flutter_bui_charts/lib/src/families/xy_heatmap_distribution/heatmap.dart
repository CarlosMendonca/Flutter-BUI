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
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';

/// Binning target count or fixed width (`Buckets` in `src/heatmap/options.rs`).
@immutable
class BuiHeatmapBuckets {
  const BuiHeatmapBuckets.auto() : count = null, size = null;

  const BuiHeatmapBuckets.count(int this.count) : size = null;

  const BuiHeatmapBuckets.size(double this.size) : count = null;

  final int? count;
  final double? size;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiHeatmapBuckets &&
          other.count == count &&
          other.size == size);

  @override
  int get hashCode => Object.hash(count, size);
}

/// Vertical bucket scale kind (`BucketScale` in `src/heatmap/options.rs`).
enum BuiHeatmapBucketScale { linear, log2, log10 }

/// 2D sample binning parameters (`Calculation` in `src/heatmap/options.rs`).
@immutable
class BuiHeatmapCalculation {
  const BuiHeatmapCalculation({
    this.xBuckets = const BuiHeatmapBuckets.auto(),
    this.yBuckets = const BuiHeatmapBuckets.auto(),
    this.yScale = BuiHeatmapBucketScale.linear,
  });

  final BuiHeatmapBuckets xBuckets;
  final BuiHeatmapBuckets yBuckets;
  final BuiHeatmapBucketScale yScale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiHeatmapCalculation &&
          other.xBuckets == xBuckets &&
          other.yBuckets == yBuckets &&
          other.yScale == yScale);

  @override
  int get hashCode => Object.hash(xBuckets, yBuckets, yScale);
}

/// Prometheus/histogram bucket boundary convention (`BucketLayout` in `options.rs`).
enum BuiHeatmapBucketLayout { auto, le, ge }

/// Heatmap hover tooltip configuration (`HeatmapTooltip` in `options.rs`).
@immutable
class BuiHeatmapTooltip {
  const BuiHeatmapTooltip({
    this.visible = true,
    this.yHistogram = false,
    this.colorScale = false,
    this.maxWidth,
    this.maxHeight,
  });

  const BuiHeatmapTooltip.single({
    this.yHistogram = false,
    this.colorScale = false,
    this.maxWidth,
    this.maxHeight,
  }) : visible = true;

  const BuiHeatmapTooltip.hidden()
    : visible = false,
      yHistogram = false,
      colorScale = false,
      maxWidth = null,
      maxHeight = null;

  final bool visible;
  final bool yHistogram;
  final bool colorScale;
  final double? maxWidth;
  final double? maxHeight;
}

/// Heatmap colorbar legend configuration (`HeatmapLegend` in `options.rs`).
@immutable
class BuiHeatmapLegend {
  const BuiHeatmapLegend({
    this.visible = true,
    this.placement = BuiLegendPlacement.bottom,
    this.width,
  });

  const BuiHeatmapLegend.shown({
    this.placement = BuiLegendPlacement.bottom,
    this.width,
  }) : visible = true;

  const BuiHeatmapLegend.right({this.width})
    : visible = true,
      placement = BuiLegendPlacement.right;

  const BuiHeatmapLegend.hidden()
    : visible = false,
      placement = BuiLegendPlacement.bottom,
      width = null;

  final bool visible;
  final BuiLegendPlacement placement;
  final double? width;
}

class _HeatmapGrid {
  _HeatmapGrid({
    required this.xEdges,
    required this.yEdges,
    required this.labels,
    required this.layout,
    required this.values,
    required this.logBase,
  });

  static const List<double> _nice = <double>[1.0, 2.0, 2.5, 5.0];
  static const int _defaultXBuckets = 20;
  static const int _defaultYBuckets = 10;

  final List<double> xEdges;
  final List<double> yEdges;
  final List<String> labels;
  final BuiHeatmapBucketLayout? layout;
  final List<double> values;
  final double? logBase;

  int get columns => math.max(0, xEdges.length - 1);
  int get rows => math.max(0, yEdges.length - 1);
  bool get isEmpty => columns == 0 || rows == 0;

  double valueAt(int column, int row) {
    final idx = column * rows + row;
    if (idx < 0 || idx >= values.length) return double.nan;
    return values[idx];
  }

  List<double> columnSlice(int column) {
    final r = rows;
    final start = column * r;
    final end = (column + 1) * r;
    if (start < 0 || end > values.length) return const <double>[];
    return values.sublist(start, end);
  }

  (double, double)? rangeWhere(bool Function(double value) isHidden) {
    double? lo;
    double? hi;
    for (final v in values) {
      if (!v.isFinite || isHidden(v)) continue;
      lo = lo == null ? v : math.min(lo, v);
      hi = hi == null ? v : math.max(hi, v);
    }
    if (lo == null || hi == null) return null;
    return (lo, hi);
  }

  static double _niceIncr(double approx, bool isTime) {
    if (isTime) {
      for (var i = BuiChartTime.steps.length - 1; i >= 0; i--) {
        if (BuiChartTime.steps[i] <= approx) return BuiChartTime.steps[i];
      }
      return BuiChartTime.steps.first;
    }
    if (!approx.isFinite || approx <= 0.0) return 1.0;
    final mag = math
        .pow(10.0, (math.log(approx) / math.ln10).floorToDouble())
        .toDouble();
    var best = mag * _nice.first / 10.0;
    for (final scale in <double>[mag / 10.0, mag, mag * 10.0]) {
      for (final n in _nice) {
        final incr = n * scale;
        if (incr <= approx * (1.0 + 1e-12)) {
          best = math.max(best, incr);
        }
      }
    }
    return best;
  }

  static double _increment(
    BuiHeatmapBuckets buckets,
    int defaultCount,
    double low,
    double high,
    bool isTime,
  ) {
    if (buckets.size != null && buckets.size!.isFinite && buckets.size! > 0.0) {
      return buckets.size!;
    }
    final count = buckets.count != null
        ? math.max(2, buckets.count!)
        : math.max(2, defaultCount);
    return _niceIncr((high - low) / (count - 1), isTime);
  }

  static double _roundDown(double value, double incr) =>
      (value / incr).floorToDouble() * incr;

  static List<double> _buildEdges(List<double> starts, List<double>? ends) {
    final sorted = List<double>.of(starts)..sort();
    final dedup = <double>[];
    for (final v in sorted) {
      if (dedup.isEmpty ||
          (v - dedup.last).abs() > 1e-12 * math.max(1.0, v.abs())) {
        dedup.add(v);
      }
    }
    if (dedup.isEmpty) return const <double>[];
    var minStep = double.infinity;
    for (var i = 0; i < dedup.length - 1; i++) {
      final diff = dedup[i + 1] - dedup[i];
      if (diff > 0.0 && diff < minStep) minStep = diff;
    }
    final step = minStep.isFinite ? minStep : 1.0;
    final last = dedup.last;
    double? maxEnd;
    if (ends != null) {
      for (final e in ends) {
        if (e.isFinite) {
          maxEnd = maxEnd == null ? e : math.max(maxEnd, e);
        }
      }
    }
    final finalEdge = (maxEnd != null && maxEnd > last)
        ? maxEnd
        : (last + step);
    return <double>[...dedup, finalEdge];
  }

  static int? _edgeIndex(List<double> edges, double value) {
    if (edges.length < 2 || !value.isFinite) return null;
    var lo = 0;
    var hi = edges.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (edges[mid] <= value) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    final idx = lo - 1;
    if (idx < 0 || idx + 1 >= edges.length) return null;
    return idx;
  }

  factory _HeatmapGrid.fromSamples({
    required List<double> xs,
    required List<double> ys,
    required BuiHeatmapCalculation calc,
    required bool xTime,
  }) {
    final base = switch (calc.yScale) {
      BuiHeatmapBucketScale.linear => null,
      BuiHeatmapBucketScale.log2 => 2.0,
      BuiHeatmapBucketScale.log10 => 10.0,
    };
    bool usable(double x, double y) =>
        x.isFinite && y.isFinite && (base == null || y > 0.0);

    double? minX;
    double? maxX;
    double? minY;
    double? maxY;
    final count = math.min(xs.length, ys.length);
    for (var i = 0; i < count; i++) {
      final x = xs[i];
      final y = ys[i];
      if (!usable(x, y)) continue;
      minX = minX == null ? x : math.min(minX, x);
      maxX = maxX == null ? x : math.max(maxX, x);
      minY = minY == null ? y : math.min(minY, y);
      maxY = maxY == null ? y : math.max(maxY, y);
    }
    if (minX == null || maxX == null || minY == null || maxY == null) {
      return _HeatmapGrid(
        xEdges: const <double>[],
        yEdges: const <double>[],
        labels: const <String>[],
        layout: null,
        values: const <double>[],
        logBase: null,
      );
    }

    final xIncr = _increment(
      calc.xBuckets,
      _defaultXBuckets,
      minX,
      maxX,
      xTime,
    );
    final yIncr = base != null
        ? ((calc.yBuckets.size != null && calc.yBuckets.size! > 0.0)
              ? 1.0 / calc.yBuckets.size!
              : 1.0)
        : _increment(calc.yBuckets, _defaultYBuckets, minY, maxY, false);

    double toBin(double v) => base == null
        ? _roundDown(v, yIncr)
        : _roundDown(math.log(v) / math.log(base), yIncr);

    final firstX = _roundDown(minX, xIncr);
    final lastX = _roundDown(maxX, xIncr);
    final firstY = toBin(minY);
    final lastY = toBin(maxY);

    final cols = math.max(1, ((lastX - firstX) / xIncr).round() + 1);
    final rws = math.max(1, ((lastY - firstY) / yIncr).round() + 1);
    final vals = List<double>.filled(cols * rws, 0.0);

    for (var i = 0; i < count; i++) {
      final x = xs[i];
      final y = ys[i];
      if (!usable(x, y)) continue;
      final col = (((_roundDown(x, xIncr) - firstX) / xIncr).round()).clamp(
        0,
        cols - 1,
      );
      final row = (((toBin(y) - firstY) / yIncr).round()).clamp(0, rws - 1);
      vals[col * rws + row] += 1.0;
    }

    final xEdges = List<double>.generate(
      cols + 1,
      (int idx) => firstX + idx * xIncr,
    );
    final yEdges = List<double>.generate(rws + 1, (int idx) {
      final edge = firstY + idx * yIncr;
      return base == null ? edge : math.pow(base, edge).toDouble();
    });

    return _HeatmapGrid(
      xEdges: xEdges,
      yEdges: yEdges,
      labels: const <String>[],
      layout: null,
      values: vals,
      logBase: base,
    );
  }

  factory _HeatmapGrid.fromCells({
    required List<double> xs,
    required List<double> ys,
    required List<double> cellValues,
    List<double>? xEnds,
    List<double>? yEnds,
  }) {
    final finiteXs = <double>[
      for (final x in xs)
        if (x.isFinite) x,
    ];
    final finiteYs = <double>[
      for (final y in ys)
        if (y.isFinite) y,
    ];
    if (finiteXs.isEmpty || finiteYs.isEmpty) {
      return _HeatmapGrid(
        xEdges: const <double>[],
        yEdges: const <double>[],
        labels: const <String>[],
        layout: null,
        values: const <double>[],
        logBase: null,
      );
    }
    final xEdges = _buildEdges(finiteXs, xEnds);
    final yEdges = _buildEdges(finiteYs, yEnds);
    final cols = math.max(0, xEdges.length - 1);
    final rws = math.max(0, yEdges.length - 1);
    final vals = List<double>.filled(cols * rws, double.nan);
    final n = math.min(xs.length, math.min(ys.length, cellValues.length));
    for (var i = 0; i < n; i++) {
      final col = _edgeIndex(xEdges, xs[i]);
      final row = _edgeIndex(yEdges, ys[i]);
      if (col != null && row != null) {
        vals[col * rws + row] = cellValues[i];
      }
    }
    return _HeatmapGrid(
      xEdges: xEdges,
      yEdges: yEdges,
      labels: const <String>[],
      layout: null,
      values: vals,
      logBase: null,
    );
  }

  factory _HeatmapGrid.fromBuckets({
    required List<double> xs,
    required List<String> names,
    required double Function(int rowIdx, int fieldIdx) read,
    required BuiHeatmapBucketLayout layout,
    required bool numeric,
  }) {
    final finiteXs = <double>[
      for (final x in xs)
        if (x.isFinite) x,
    ];
    if (finiteXs.isEmpty || names.isEmpty) {
      return _HeatmapGrid(
        xEdges: const <double>[],
        yEdges: const <double>[],
        labels: const <String>[],
        layout: null,
        values: const <double>[],
        logBase: null,
      );
    }
    final xEdges = _buildEdges(finiteXs, null);
    List<double>? parsedBounds;
    if (numeric) {
      final candidate = <double>[];
      var allOk = true;
      for (final name in names) {
        final trimmed = name.trim();
        if (trimmed == '+Inf' || trimmed == 'Inf' || trimmed == 'inf') {
          candidate.add(double.infinity);
        } else {
          final parsed = double.tryParse(trimmed);
          if (parsed == null) {
            allOk = false;
            break;
          }
          candidate.add(parsed);
        }
      }
      if (allOk) parsedBounds = candidate;
    }

    final yEdges = <double>[];
    final labels = <String>[];
    BuiHeatmapBucketLayout? outLayout;
    if (parsedBounds != null) {
      final finite = <double>[
        for (final b in parsedBounds)
          if (b.isFinite) b,
      ];
      final step = finite.length >= 2
          ? (finite[finite.length - 1] - finite[finite.length - 2])
          : 1.0;
      double clean(double b) =>
          b.isFinite ? b : ((finite.isNotEmpty ? finite.last : 0.0) + step);
      if (layout == BuiHeatmapBucketLayout.ge) {
        for (final b in parsedBounds) {
          yEdges.add(clean(b));
        }
        yEdges.add(clean(parsedBounds.last) + step);
      } else {
        final first = clean(parsedBounds.first);
        yEdges.add(first > 0.0 ? math.max(0.0, first - step) : first - step);
        for (final b in parsedBounds) {
          yEdges.add(clean(b));
        }
      }
    } else {
      for (var idx = 0; idx <= names.length; idx++) {
        yEdges.add(idx.toDouble());
      }
      labels.addAll(names);
      outLayout = layout;
    }

    final cols = math.max(0, xEdges.length - 1);
    final rws = names.length;
    final vals = List<double>.filled(cols * rws, double.nan);
    for (var r = 0; r < xs.length; r++) {
      final col = _edgeIndex(xEdges, xs[r]);
      if (col != null) {
        for (var f = 0; f < rws; f++) {
          vals[col * rws + f] = read(r, f);
        }
      }
    }

    return _HeatmapGrid(
      xEdges: xEdges,
      yEdges: yEdges,
      labels: labels,
      layout: outLayout,
      values: vals,
      logBase: null,
    );
  }
}

@immutable
class _HeatmapHoverData {
  const _HeatmapHoverData({
    required this.column,
    required this.row,
    required this.localAnchor,
    required this.viewportSize,
    required this.xText,
    required this.yText,
    required this.valueText,
    required this.cellColor,
    required this.histogram,
    required this.colorPosition,
  });

  final int column;
  final int row;
  final Offset localAnchor;
  final Size viewportSize;
  final String xText;
  final String yText;
  final String valueText;
  final Color cellColor;
  final List<(double, bool)> histogram;
  final double? colorPosition;
}

/// Native 100% Dart/Flutter port of `<Heatmap>` (`addons/bui-charts/src/heatmap/`).
///
/// Supports raw `(x, y)` sample binning (linear, `log2`, `log10`), pre-counted
/// Prometheus/histogram `BuiDataFrame` bucket columns (`le` / `ge` / `auto`),
/// explicit `(x, y, value, xEnd, yEnd)` cell grids, all 38 `BuiHeatmapScheme`
/// palettes + theme schemes + exponential opacity ramps, in-cell contrasting
/// value labels, exemplar dot overlays, rich column-histogram & scale-marker
/// tooltips, horizontal/right colorbars, XY marquee zoom, and `Semantics`.
class BuiHeatmap<T> extends StatefulWidget {
  /// Creates a 2D heatmap grid supporting explicit cells, bucket frames, and 2D binning.
  const BuiHeatmap({
    super.key,
    required this.data,
    this.x,
    this.y,
    this.value,
    this.xEnd,
    this.yEnd,
    this.calculate,
    this.xField,
    this.bucketLayout = BuiHeatmapBucketLayout.auto,
    this.bucketScale,
    this.color = const BuiHeatmapColor.scheme(BuiHeatmapScheme.oranges),
    this.colorMin,
    this.colorMax,
    this.cellGap = 1.0,
    this.cellRadius = 0.0,
    this.showValue = BuiVisibilityMode.never,
    this.cellFormat,
    this.cellDecimals,
    this.hideLe,
    this.hideGe,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.tooltip = const BuiHeatmapTooltip.single(),
    this.legend = const BuiHeatmapLegend.shown(),
    this.exemplars = const <(double, double)>[],
    this.exemplarColor = const Color(0xFF00FFB3),
    this.selection = BuiSelectionMode.x,
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Heatmap',
  });

  static const double _defaultHideBelow = 1e-9;

  /// Dataset supplying explicit `(x, y, value)` cells, raw samples, or bucketed frames.
  final BuiDataset<T> data;

  /// Accessor returning the cell X start (or sample X coordinate).
  final double Function(T row)? x;

  /// Accessor returning the cell Y start (or sample Y coordinate).
  final double Function(T row)? y;

  /// Accessor returning the numeric intensity value for each cell.
  final double Function(T row)? value;

  /// Optional accessor returning the exclusive upper X edge of variable-width cells.
  final double Function(T row)? xEnd;

  /// Optional accessor returning the exclusive upper Y edge of variable-height cells.
  final double Function(T row)? yEnd;

  /// Optional 2D binning configuration to aggregate raw `(x, y)` points into cells.
  final BuiHeatmapCalculation? calculate;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Interpretation of Prometheus/histogram bucket bounds (`auto`, `le`, `ge`, `mid`).
  final BuiHeatmapBucketLayout bucketLayout;

  /// Scale override (`linear`, `log`, etc.) applied to bucketed Y edges.
  final BuiScaleKind? bucketScale;

  /// Palette configuration (`BuiHeatmapColor.scheme`, `.theme`, or `.opacity`).
  final BuiHeatmapColor color;

  /// Optional explicit lower bound clamping the color scale domain.
  final double? colorMin;

  /// Optional explicit upper bound clamping the color scale domain.
  final double? colorMax;

  /// Gap in logical pixels between adjacent heatmap cells.
  final double cellGap;

  /// Corner radius in logical pixels applied to each cell rectangle.
  final double cellRadius;

  /// Visibility rule for contrasting in-cell text values (`never`, `auto`, `always`).
  final BuiVisibilityMode showValue;

  /// Custom formatter applied to in-cell text labels and tooltip cell readouts.
  final String Function(double value)? cellFormat;

  /// Fixed decimal places used by the default cell value formatter.
  final int? cellDecimals;

  /// Hides cells whose value is less than or equal to this threshold.
  final double? hideLe;

  /// Hides cells whose value is greater than or equal to this threshold.
  final double? hideGe;

  /// Horizontal X-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig xAxis;

  /// Vertical Y-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig yAxis;

  /// Heatmap hover tooltip configuration (including optional column histogram).
  final BuiHeatmapTooltip tooltip;

  /// Colorbar legend placement and visibility configuration.
  final BuiHeatmapLegend legend;

  /// Highlighted `(x, y)` exemplar coordinates drawn over the cell grid.
  final List<(double, double)> exemplars;

  /// Fill color used for [exemplars] overlay dots.
  final Color exemplarColor;

  /// Axes enabled for marquee drag-zoom selection (`x`, `xy`, or `none`).
  final BuiSelectionMode selection;

  /// Callback invoked when the user drags a zoom/selection range.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the heatmap.
  final String semanticLabel;

  @override
  State<BuiHeatmap<T>> createState() => _BuiHeatmapState<T>();
}

class _BuiHeatmapState<T> extends State<BuiHeatmap<T>> {
  BuiChartInteractionController? _ownedController;
  _HeatmapHoverData? _hoverData;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: widget.selection,
      ));

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiHeatmap<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        oldWidget.selection != widget.selection) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: widget.selection,
      );
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  _HeatmapGrid? _buildGrid(List<T> rows) {
    if (rows.isEmpty) return null;
    final schema = widget.data.frameSchema;

    int? resolveFieldIndex(String? name, int fallback) {
      if (schema == null) return null;
      final idx = name != null ? schema.names.indexOf(name) : fallback;
      return (idx >= 0 && idx < schema.names.length) ? idx : null;
    }

    double readFrameCell(T row, int idx) {
      if (row is List<double>) {
        return idx < row.length ? row[idx] : double.nan;
      }
      return double.nan;
    }

    double Function(T row)? xFn = widget.x;
    if (xFn == null) {
      final idx = resolveFieldIndex(widget.xField, 0);
      if (idx != null) {
        xFn = (T r) => readFrameCell(r, idx);
      }
    }
    if (xFn == null) return null;

    if (widget.calculate != null) {
      double Function(T row)? yFn = widget.y;
      if (yFn == null) {
        final idx = resolveFieldIndex(null, 1);
        if (idx != null) {
          yFn = (T r) => readFrameCell(r, idx);
        }
      }
      if (yFn == null) return null;
      final xs = List<double>.generate(rows.length, (int i) => xFn!(rows[i]));
      final ys = List<double>.generate(rows.length, (int i) => yFn!(rows[i]));
      return _HeatmapGrid.fromSamples(
        xs: xs,
        ys: ys,
        calc: widget.calculate!,
        xTime: widget.xAxis.isTime,
      );
    }

    if (widget.value != null && widget.y != null) {
      final xs = List<double>.generate(rows.length, (int i) => xFn!(rows[i]));
      final ys = List<double>.generate(
        rows.length,
        (int i) => widget.y!(rows[i]),
      );
      final vals = List<double>.generate(
        rows.length,
        (int i) => widget.value!(rows[i]),
      );
      final xEnds = widget.xEnd != null
          ? List<double>.generate(rows.length, (int i) => widget.xEnd!(rows[i]))
          : null;
      final yEnds = widget.yEnd != null
          ? List<double>.generate(rows.length, (int i) => widget.yEnd!(rows[i]))
          : null;
      return _HeatmapGrid.fromCells(
        xs: xs,
        ys: ys,
        cellValues: vals,
        xEnds: xEnds,
        yEnds: yEnds,
      );
    }

    if (schema != null) {
      final skipIdx = resolveFieldIndex(widget.xField, 0) ?? 0;
      final fields = <int>[
        for (var i = 0; i < schema.names.length; i++)
          if (i != skipIdx) i,
      ];
      final names = <String>[for (final f in fields) schema.names[f]];
      final xs = List<double>.generate(rows.length, (int i) => xFn!(rows[i]));
      return _HeatmapGrid.fromBuckets(
        xs: xs,
        names: names,
        read: (int r, int f) => readFrameCell(rows[r], fields[f]),
        layout: widget.bucketLayout,
        numeric: widget.bucketScale != null,
      );
    }

    return null;
  }

  String _formatCell(double v) {
    if (widget.cellFormat != null) return widget.cellFormat!(v);
    if (widget.cellDecimals != null) {
      return BuiChartFormat.fixed(v, widget.cellDecimals!);
    }
    return BuiChartFormat.trimmed(v);
  }

  static int? _locateEdge(List<double> edges, double value) {
    if (edges.length < 2 || !value.isFinite) return null;
    final low = math.min(edges.first, edges.last);
    final high = math.max(edges.first, edges.last);
    if (value < low || value > high) return null;
    var lo = 0;
    var hi = edges.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (edges[mid] <= value) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    final idx = lo - 1;
    if (idx < 0) return null;
    return math.min(idx, edges.length - 2);
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final rows = widget.data.rows;
    final grid = _buildGrid(rows);
    if (grid == null || grid.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final palette = widget.color.buildLut(
      chartColors: chartTheme.colors,
      dark: chartTheme.isDark,
    );

    final rawHideLe = widget.hideLe ?? BuiHeatmap._defaultHideBelow;
    final effHideLe = rawHideLe.isFinite ? rawHideLe : null;
    final effHideGe = (widget.hideGe != null && widget.hideGe!.isFinite)
        ? widget.hideGe
        : null;

    bool isCellHidden(double value) =>
        !value.isFinite ||
        (effHideLe != null && value <= effHideLe) ||
        (effHideGe != null && value >= effHideGe);

    final autoRange = grid.rangeWhere(isCellHidden) ?? const (0.0, 1.0);
    final colorRange = (
      widget.colorMin ?? autoRange.$1,
      widget.colorMax ?? autoRange.$2,
    );

    Color? toneFor(double value) {
      if (palette.isEmpty) return null;
      final span = colorRange.$2 - colorRange.$1;
      final t = span > 0.0
          ? ((value - colorRange.$1) / span).clamp(0.0, 1.0)
          : 1.0;
      final idx = (t * (palette.length - 1)).round().clamp(
        0,
        palette.length - 1,
      );
      return palette[idx];
    }

    double? normPosition(double value) {
      if (!value.isFinite) return null;
      final span = colorRange.$2 - colorRange.$1;
      if (span <= 0.0) return null;
      return ((value - colorRange.$1) / span).clamp(0.0, 1.0);
    }

    var effYAxis = widget.bucketScale != null
        ? widget.yAxis.copyWith(scale: widget.bucketScale)
        : widget.yAxis;
    if (grid.layout == null && grid.logBase != null) {
      effYAxis = effYAxis.copyWith(
        scale: BuiScaleKind.log(base: grid.logBase!),
      );
    } else if (grid.layout != null) {
      effYAxis = effYAxis.copyWith(scale: const BuiScaleKind.linear());
    }

    // Heatmap omits background gridlines behind filled cells (`heatmap/paint.rs`).
    final effXAxis = widget.xAxis.copyWith(grid: false);
    effYAxis = effYAxis.copyWith(grid: false);

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final zoomX = _controller.zoomX;
        final zoomY = _controller.zoomY;

        final xExtent = zoomX ?? (grid.xEdges.first, grid.xEdges.last);
        final yExtent = zoomY ?? (grid.yEdges.first, grid.yEdges.last);

        final xScale = BuiNumericScale.exact(
          kind: effXAxis.scale,
          extent: xExtent,
          hardMin: zoomX?.$1 ?? effXAxis.min,
          hardMax: zoomX?.$2 ?? effXAxis.max,
          softMin: effXAxis.softMin,
          softMax: effXAxis.softMax,
          isTime: effXAxis.isTime,
          utcOffsetMinutes: effXAxis.utcOffsetMinutes,
          reverse: effXAxis.reverse,
        );
        final yScale = BuiNumericScale.exact(
          kind: effYAxis.scale,
          extent: yExtent,
          hardMin: zoomY?.$1 ?? effYAxis.min,
          hardMax: zoomY?.$2 ?? effYAxis.max,
          softMin: effYAxis.softMin,
          softMax: effYAxis.softMax,
          reverse: effYAxis.reverse,
        );

        final activeMarker = _hoverData?.colorPosition;
        final lowLabel = _formatCell(colorRange.$1);
        final highLabel = _formatCell(colorRange.$2);

        final legendBar = widget.legend.visible
            ? _HeatmapColorBar(
                palette: palette,
                lowLabel: lowLabel,
                highLabel: highLabel,
                markerPosition: activeMarker,
                onRight: widget.legend.placement == BuiLegendPlacement.right,
                width: widget.legend.width,
                chartTheme: chartTheme,
              )
            : null;

        final canvasPane = Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final w = math.max(
                1.0,
                constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0,
              );
              final h = math.max(
                1.0,
                constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0,
              );
              final canvasSize = Size(w, h);
              final canvasBounds = Offset.zero & canvasSize;

              final arranged = _arrangeHeatmapPlot(
                canvasBounds: canvasBounds,
                grid: grid,
                xScale: xScale,
                yScale: yScale,
                xAxis: effXAxis,
                yAxis: effYAxis,
                metrics: chartTheme.metrics,
              );

              final plotRect = arranged.plotRect;
              final selectionRect = _controller.activeSelectionRect(plotRect);

              void updateHoverAt(Offset localPos) {
                if (_controller.isDragging) return;
                if (!plotRect.contains(localPos)) {
                  if (_hoverData != null) {
                    setState(() => _hoverData = null);
                  }
                  return;
                }
                final fx = plotRect.width > 0
                    ? ((localPos.dx - plotRect.left) / plotRect.width).clamp(
                        0.0,
                        1.0,
                      )
                    : 0.0;
                final fy = plotRect.height > 0
                    ? ((plotRect.bottom - localPos.dy) / plotRect.height).clamp(
                        0.0,
                        1.0,
                      )
                    : 0.0;
                final domX = xScale.invert(fx);
                final domY = yScale.invert(fy);
                final col = _locateEdge(grid.xEdges, domX);
                final row = _locateEdge(grid.yEdges, domY);
                if (col == null || row == null) {
                  if (_hoverData != null) {
                    setState(() => _hoverData = null);
                  }
                  return;
                }
                final val = grid.valueAt(col, row);
                if (isCellHidden(val)) {
                  if (_hoverData != null) {
                    setState(() => _hoverData = null);
                  }
                  return;
                }

                final colVals = grid.columnSlice(col);
                var peak = 0.0;
                for (final v in colVals) {
                  if (v.isFinite && v > peak) peak = v;
                }
                final hist = <(double, bool)>[
                  for (var r = 0; r < colVals.length; r++)
                    (
                      (peak > 0.0 && colVals[r].isFinite)
                          ? (colVals[r] / peak).clamp(0.0, 1.0)
                          : 0.0,
                      r == row,
                    ),
                ];

                final xSpan = xScale.max - xScale.min;
                final ySpan = yScale.max - yScale.min;
                final String xText;
                if (effXAxis.categories != null) {
                  final midX = (grid.xEdges[col] + grid.xEdges[col + 1]) * 0.5;
                  xText = effXAxis.formatValue(midX, span: xSpan);
                } else {
                  xText =
                      '${effXAxis.formatValue(grid.xEdges[col], span: xSpan)} – '
                      '${effXAxis.formatValue(grid.xEdges[col + 1], span: xSpan)}';
                }

                final String yText;
                if (row < grid.labels.length) {
                  yText = grid.labels[row];
                } else if (effYAxis.categories != null) {
                  final midY = (grid.yEdges[row] + grid.yEdges[row + 1]) * 0.5;
                  yText = effYAxis.formatValue(midY, span: ySpan);
                } else {
                  yText =
                      '${effYAxis.formatValue(grid.yEdges[row], span: ySpan)} – '
                      '${effYAxis.formatValue(grid.yEdges[row + 1], span: ySpan)}';
                }

                final next = _HeatmapHoverData(
                  column: col,
                  row: row,
                  localAnchor: localPos,
                  viewportSize: canvasSize,
                  xText: xText,
                  yText: yText,
                  valueText: _formatCell(val),
                  cellColor: toneFor(val) ?? chartTheme.frame.mutedForeground,
                  histogram: hist,
                  colorPosition: normPosition(val),
                );
                if (_hoverData?.column != next.column ||
                    _hoverData?.row != next.row ||
                    _hoverData?.localAnchor != next.localAnchor) {
                  setState(() => _hoverData = next);
                }
              }

              Widget surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  CustomPaint(
                    size: canvasSize,
                    painter: _HeatmapCanvasPainter(
                      canvasBounds: canvasBounds,
                      plotRect: plotRect,
                      grid: grid,
                      xScale: xScale,
                      yScale: yScale,
                      xAxis: effXAxis,
                      yAxis: effYAxis,
                      xLabels: arranged.xLabels,
                      yLabels: arranged.yLabels,
                      chartTheme: chartTheme,
                      isCellHidden: isCellHidden,
                      toneFor: toneFor,
                      formatCell: _formatCell,
                      cellGap: widget.cellGap.clamp(0.0, 25.0),
                      cellRadius: math.max(0.0, widget.cellRadius),
                      showValue: widget.showValue,
                      exemplars: widget.exemplars,
                      exemplarColor: widget.exemplarColor,
                      hoveredCell: _hoverData != null
                          ? (_hoverData!.column, _hoverData!.row)
                          : null,
                      selectionRect: selectionRect,
                    ),
                  ),
                  if (_hoverData != null && widget.tooltip.visible)
                    _HeatmapTooltipOverlay(
                      data: _hoverData!,
                      config: widget.tooltip,
                      palette: palette,
                      chartTheme: chartTheme,
                    ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) =>
                    updateHoverAt(e.localPosition),
                onExit: (_) {
                  if (_hoverData != null) {
                    setState(() => _hoverData = null);
                  }
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent e) {
                    if (e.buttons == kPrimaryMouseButton &&
                        plotRect.contains(e.localPosition)) {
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
                    if (signal is PointerScrollEvent) {
                      _controller.handleCartesianWheelZoom(
                        event: signal,
                        plotRect: plotRect,
                        xScale: xScale,
                        yScale: yScale,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (DragStartDetails d) {
                      if (!plotRect.contains(d.localPosition)) return;
                      final pan =
                          HardwareKeyboard.instance.isShiftPressed &&
                          _controller.isZoomed;
                      _controller.beginDrag(d.localPosition, pan: pan);
                    },
                    onPanUpdate: (DragUpdateDetails d) =>
                        _controller.updateDrag(
                          d.localPosition,
                          plotRect: plotRect,
                          xScale: xScale,
                          yScale: yScale,
                        ),
                    onPanEnd: (_) => _controller.endCartesianDrag(
                      plotRect: plotRect,
                      xScale: xScale,
                      yScale: yScale,
                      onSelect: widget.onSelect,
                    ),
                    child: surface,
                  ),
                ),
              );

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue:
                    '${grid.columns} columns by ${grid.rows} rows, range $lowLabel to $highLabel',
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                child: surface,
              );
            },
          ),
        );

        if (legendBar == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane],
          );
        }
        if (widget.legend.placement == BuiLegendPlacement.right) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane, legendBar],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[canvasPane, legendBar],
        );
      },
    );
  }

  static ({
    Rect plotRect,
    BuiAxisLabelsLayout xLabels,
    BuiAxisLabelsLayout yLabels,
  })
  _arrangeHeatmapPlot({
    required Rect canvasBounds,
    required _HeatmapGrid grid,
    required BuiNumericScale xScale,
    required BuiNumericScale yScale,
    required BuiAxisConfig xAxis,
    required BuiAxisConfig yAxis,
    required BuiMetrics metrics,
  }) {
    if (grid.layout == null) {
      return BuiAxisLabelsLayout.layoutCartesianPlot(
        canvasBounds: canvasBounds,
        xScale: xScale,
        yScale: yScale,
        xAxis: xAxis,
        yAxis: yAxis,
        metrics: metrics,
      );
    }

    final pad = BuiAxisLabelsLayout.padding * metrics.scale;
    final xOnTop = xAxis.placement == BuiAxisPlacement.top;
    final yOnRight = yAxis.placement == BuiAxisPlacement.right;
    final xGutter = BuiAxisLabelsLayout.horizontalGutterHeight(xAxis, metrics);
    final topInset =
        pad +
        (xOnTop ? xGutter : 0.0) +
        ((yAxis.isVisible && yAxis.label != null && yAxis.label!.isNotEmpty)
            ? BuiAxisLabelsLayout.labelHeight * metrics.scale
            : 0.0);
    final bottomInset = pad + (!xOnTop ? xGutter : 0.0);
    final prelimHeight = math.max(
      16.0,
      canvasBounds.height - topInset - bottomInset,
    );

    final offset = switch (grid.layout!) {
      BuiHeatmapBucketLayout.le => 1.0,
      BuiHeatmapBucketLayout.ge => 0.0,
      BuiHeatmapBucketLayout.auto => 0.5,
    };
    final minGap = BuiAxisLabelsLayout.textHeight * metrics.scale;
    final positionedY = <BuiPositionedTick>[];
    double? lastY;
    for (var idx = 0; idx < grid.labels.length; idx++) {
      final f = yScale.fraction(idx + offset);
      if (!f.isFinite || f < -0.01 || f > 1.01) continue;
      final py = topInset + prelimHeight * (1.0 - f);
      if (lastY == null || (py - lastY).abs() >= minGap) {
        positionedY.add(
          BuiPositionedTick(
            offsetPx: py,
            value: idx + offset,
            label: grid.labels[idx],
          ),
        );
        lastY = py;
      }
    }
    final yLabels = BuiAxisLabelsLayout(ticks: positionedY, step: 1.0);
    final yWidth = yLabels.measureVerticalAxisWidth(yAxis, metrics);
    final leftInset = pad + (!yOnRight ? yWidth : 0.0);
    final rightInset = pad + (yOnRight ? yWidth : 0.0);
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
      spacingPx: BuiAxisLabelsLayout.xTickSpacing,
      toLocalPx: (double f) => leftInset + plotW * f,
    );
    return (plotRect: plotRect, xLabels: xLabels, yLabels: yLabels);
  }
}

class _HeatmapCanvasPainter extends CustomPainter {
  const _HeatmapCanvasPainter({
    required this.canvasBounds,
    required this.plotRect,
    required this.grid,
    required this.xScale,
    required this.yScale,
    required this.xAxis,
    required this.yAxis,
    required this.xLabels,
    required this.yLabels,
    required this.chartTheme,
    required this.isCellHidden,
    required this.toneFor,
    required this.formatCell,
    required this.cellGap,
    required this.cellRadius,
    required this.showValue,
    required this.exemplars,
    required this.exemplarColor,
    required this.hoveredCell,
    required this.selectionRect,
  });

  final Rect canvasBounds;
  final Rect plotRect;
  final _HeatmapGrid grid;
  final BuiNumericScale xScale;
  final BuiNumericScale yScale;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiAxisLabelsLayout xLabels;
  final BuiAxisLabelsLayout yLabels;
  final BuiChartTheme chartTheme;
  final bool Function(double value) isCellHidden;
  final Color? Function(double value) toneFor;
  final String Function(double value) formatCell;
  final double cellGap;
  final double cellRadius;
  final BuiVisibilityMode showValue;
  final List<(double, double)> exemplars;
  final Color exemplarColor;
  final (int, int)? hoveredCell;
  final Rect? selectionRect;

  double _mapX(double v) => plotRect.left + plotRect.width * xScale.fraction(v);
  double _mapY(double v) =>
      plotRect.bottom - plotRect.height * yScale.fraction(v);

  Rect _cellRect(int col, int row, double halfGap) {
    final x0 = _mapX(grid.xEdges[col]);
    final x1 = _mapX(grid.xEdges[col + 1]);
    final y0 = _mapY(grid.yEdges[row]);
    final y1 = _mapY(grid.yEdges[row + 1]);

    (double, double) shrink(double a, double b) {
      final lo = math.min(a, b);
      final hi = math.max(a, b);
      return (hi - lo > halfGap * 2.0)
          ? (lo + halfGap, hi - halfGap)
          : (lo, hi);
    }

    final xr = shrink(x0, x1);
    final yr = shrink(y1, y0);
    return Rect.fromLTRB(xr.$1, yr.$1, xr.$2, yr.$2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final halfGap = (cellGap * scale) * 0.5;
    final radius = cellRadius * scale;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;

    final pendingText = <(String, Offset, Color)>[];

    canvas
      ..save()
      ..clipRect(plotRect);

    final cellPaint = Paint()..style = PaintingStyle.fill;
    for (var col = 0; col < grid.columns; col++) {
      for (var row = 0; row < grid.rows; row++) {
        final val = grid.valueAt(col, row);
        if (isCellHidden(val)) continue;
        final color = toneFor(val);
        if (color == null) continue;
        final rect = _cellRect(col, row, halfGap);
        if (rect.width <= 0.0 || rect.height <= 0.0) continue;
        if (!rect.overlaps(plotRect)) continue;

        cellPaint.color = color;
        if (radius > 0.0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(radius)),
            cellPaint,
          );
        } else {
          canvas.drawRect(rect, cellPaint);
        }

        if (showValue != BuiVisibilityMode.never) {
          final label = formatCell(val);
          final textW = BuiTypography.measureWidth(
            label,
            metrics: metrics,
            fontSizeOverride: fontSize,
          );
          final fits =
              rect.width >= textW + 4.0 * scale &&
              rect.height >= fontSize + 2.0 * scale;
          if (fits || showValue == BuiVisibilityMode.always) {
            final hsl = HSLColor.fromColor(color);
            final ink = (hsl.lightness > 0.55 || color.a < 0.5)
                ? (color.a < 0.5
                      ? chartTheme.frame.foreground
                      : const Color(0xFF111111))
                : const Color(0xFFFFFFFF);
            pendingText.add((
              label,
              Offset(rect.center.dx, rect.center.dy - fontSize * 0.6),
              ink,
            ));
          }
        }
      }
    }

    if (exemplars.isNotEmpty) {
      final exPaint = Paint()..color = exemplarColor;
      final r = 3.0 * scale;
      for (final ex in exemplars) {
        final pt = Offset(_mapX(ex.$1), _mapY(ex.$2));
        if (pt.dx.isFinite && pt.dy.isFinite) {
          canvas.drawCircle(pt, r, exPaint);
        }
      }
    }

    if (hoveredCell != null &&
        hoveredCell!.$1 < grid.columns &&
        hoveredCell!.$2 < grid.rows) {
      final rect = _cellRect(hoveredCell!.$1, hoveredCell!.$2, halfGap);
      final hoverPaint = Paint()
        ..color = chartTheme.frame.foreground
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px;
      if (radius > 0.0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius)),
          hoverPaint,
        );
      } else {
        canvas.drawRect(rect, hoverPaint);
      }
    }

    if (selectionRect != null) {
      canvas.drawRect(
        selectionRect!,
        Paint()..color = chartTheme.frame.primary.withValues(alpha: 0.18),
      );
      canvas.drawRect(
        selectionRect!,
        Paint()
          ..color = chartTheme.frame.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = metrics.px,
      );
    }

    canvas.restore();

    for (final item in pendingText) {
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        item.$1,
        item.$2,
        metrics: metrics,
        color: item.$3,
        fontSize: fontSize,
        align: TextAlign.center,
      );
    }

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
  bool shouldRepaint(_HeatmapCanvasPainter oldDelegate) =>
      oldDelegate.canvasBounds != canvasBounds ||
      oldDelegate.plotRect != plotRect ||
      oldDelegate.grid != grid ||
      oldDelegate.xScale != xScale ||
      oldDelegate.yScale != yScale ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.yAxis != yAxis ||
      oldDelegate.xLabels != xLabels ||
      oldDelegate.yLabels != yLabels ||
      oldDelegate.chartTheme != chartTheme ||
      oldDelegate.isCellHidden != isCellHidden ||
      oldDelegate.toneFor != toneFor ||
      oldDelegate.formatCell != formatCell ||
      oldDelegate.cellGap != cellGap ||
      oldDelegate.cellRadius != cellRadius ||
      oldDelegate.showValue != showValue ||
      !listEquals(oldDelegate.exemplars, exemplars) ||
      oldDelegate.exemplarColor != exemplarColor ||
      oldDelegate.hoveredCell != hoveredCell ||
      oldDelegate.selectionRect != selectionRect;
}

class _HeatmapTooltipOverlay extends StatelessWidget {
  const _HeatmapTooltipOverlay({
    required this.data,
    required this.config,
    required this.palette,
    required this.chartTheme,
  });

  final _HeatmapHoverData data;
  final BuiHeatmapTooltip config;
  final List<Color> palette;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final offset = 12.0 * scale;
    final at = data.localAnchor;
    final area = data.viewportSize;
    final placeLeft = at.dx > area.width * 0.5;
    final placeAbove = at.dy > area.height * 0.5;

    final fontSize = 11.0 * scale * metrics.textScale;
    final textStyle =
        BuiTypography.style(
          metrics: metrics,
          color: chartTheme.frame.popoverForeground,
          fontSizeOverride: fontSize,
        ).copyWith(
          fontFeatures: const <FontFeature>[
            FontFeature.tabularFigures(),
            FontFeature.disable('kern'),
          ],
        );
    final mutedStyle = textStyle.copyWith(color: chartTheme.frame.popoverMuted);
    final boldStyle = textStyle.copyWith(fontWeight: FontWeight.w600);

    return Positioned(
      left: placeLeft ? null : at.dx + offset,
      right: placeLeft ? math.max(4.0, area.width - at.dx + offset) : null,
      top: placeAbove ? null : at.dy + offset,
      bottom: placeAbove ? math.max(4.0, area.height - at.dy + offset) : null,
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (config.maxWidth ?? 260.0) * scale,
            maxHeight: (config.maxHeight ?? 320.0) * scale,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chartTheme.frame.popover,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: metrics.px,
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 8.0,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 8.0 * scale,
                vertical: 6.0 * scale,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    data.xText,
                    style: boldStyle.copyWith(
                      color: chartTheme.frame.popoverMuted,
                    ),
                  ),
                  if (config.yHistogram &&
                      data.histogram.isNotEmpty) ...<Widget>[
                    SizedBox(height: 6.0 * scale),
                    SizedBox(
                      width: 180.0 * scale,
                      height: 44.0 * scale,
                      child: CustomPaint(
                        painter: _MiniColumnHistogramPainter(
                          bars: data.histogram,
                          accent: chartTheme.frame.primary,
                          muted: chartTheme.frame.popoverMuted.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 4.0 * scale),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text('Bucket', style: mutedStyle),
                      SizedBox(width: 12.0 * scale),
                      Flexible(child: Text(data.yText, style: boldStyle)),
                    ],
                  ),
                  SizedBox(height: 2.0 * scale),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 10.0 * scale,
                            height: 10.0 * scale,
                            decoration: BoxDecoration(
                              color: data.cellColor,
                              borderRadius: BorderRadius.circular(2.0 * scale),
                            ),
                          ),
                          SizedBox(width: 6.0 * scale),
                          Text('Value', style: mutedStyle),
                        ],
                      ),
                      SizedBox(width: 12.0 * scale),
                      Text(data.valueText, style: boldStyle),
                    ],
                  ),
                  if (config.colorScale && palette.isNotEmpty) ...<Widget>[
                    SizedBox(height: 6.0 * scale),
                    SizedBox(
                      width: 180.0 * scale,
                      height: 10.0 * scale,
                      child: CustomPaint(
                        painter: _PaletteStripPainter(
                          palette: palette,
                          markerAt: data.colorPosition,
                          markerColor: chartTheme.frame.popoverForeground,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniColumnHistogramPainter extends CustomPainter {
  const _MiniColumnHistogramPainter({
    required this.bars,
    required this.accent,
    required this.muted,
  });

  final List<(double, bool)> bars;
  final Color accent;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 0) return;
    final gap = bars.length > 40 ? 0.0 : 1.0;
    final barW = math.max(
      1.0,
      (size.width - gap * (bars.length - 1)) / bars.length,
    );
    for (var i = 0; i < bars.length; i++) {
      final (frac, isCurrent) = bars[i];
      final barH = math.max(1.0, frac * size.height);
      final x = i * (barW + gap);
      canvas.drawRect(
        Rect.fromLTWH(x, size.height - barH, barW, barH),
        Paint()..color = isCurrent ? accent : muted,
      );
    }
  }

  @override
  bool shouldRepaint(_MiniColumnHistogramPainter oldDelegate) =>
      oldDelegate.bars != bars || oldDelegate.accent != accent;
}

class _HeatmapColorBar extends StatelessWidget {
  const _HeatmapColorBar({
    required this.palette,
    required this.lowLabel,
    required this.highLabel,
    required this.markerPosition,
    required this.onRight,
    required this.width,
    required this.chartTheme,
  });

  final List<Color> palette;
  final String lowLabel;
  final String highLabel;
  final double? markerPosition;
  final bool onRight;
  final double? width;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final textStyle =
        BuiTypography.style(
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSizeOverride: 10.5 * scale * metrics.textScale,
        ).copyWith(
          fontFeatures: const <FontFeature>[
            FontFeature.tabularFigures(),
            FontFeature.disable('kern'),
          ],
        );

    final Widget strip = SizedBox(
      width: onRight ? 80.0 * scale : 220.0 * scale,
      height: 10.0 * scale,
      child: CustomPaint(
        painter: _PaletteStripPainter(
          palette: palette,
          markerAt: markerPosition,
          markerColor: chartTheme.frame.foreground,
        ),
      ),
    );

    Widget content;
    if (onRight) {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(lowLabel, style: textStyle),
          SizedBox(height: 6.0 * scale),
          strip,
          SizedBox(height: 6.0 * scale),
          Text(highLabel, style: textStyle),
        ],
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(lowLabel, style: textStyle),
          SizedBox(width: 8.0 * scale),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 80.0 * scale,
                maxWidth: 320.0 * scale,
              ),
              child: SizedBox(
                height: 10.0 * scale,
                child: CustomPaint(
                  painter: _PaletteStripPainter(
                    palette: palette,
                    markerAt: markerPosition,
                    markerColor: chartTheme.frame.foreground,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 8.0 * scale),
          Text(highLabel, style: textStyle),
        ],
      );
    }

    final padded = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 4.0 * scale,
      ),
      child: content,
    );

    if (onRight && width != null && width! > 0.0) {
      return SizedBox(width: width! * scale, child: padded);
    }
    return padded;
  }
}

class _PaletteStripPainter extends CustomPainter {
  const _PaletteStripPainter({
    required this.palette,
    required this.markerAt,
    required this.markerColor,
  });

  final List<Color> palette;
  final double? markerAt;
  final Color markerColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (palette.isEmpty || size.width <= 0 || size.height <= 0) return;
    const barTop = 1.0;
    final barH = math.max(2.0, size.height - 2.0);
    final stepW = size.width / palette.length;
    for (var i = 0; i < palette.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * stepW, barTop, stepW + 0.5, barH),
        Paint()..color = palette[i],
      );
    }
    if (markerAt != null && markerAt!.isFinite) {
      final mx = (markerAt!.clamp(0.0, 1.0) * size.width).clamp(
        1.0,
        size.width - 1.0,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(mx, size.height * 0.5),
          width: 2.0,
          height: size.height + 2.0,
        ),
        Paint()..color = markerColor,
      );
    }
  }

  @override
  bool shouldRepaint(_PaletteStripPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.markerAt != markerAt ||
      oldDelegate.markerColor != markerColor;
}
