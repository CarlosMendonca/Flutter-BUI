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

import 'package:flutter/widgets.dart';

import '../../core/core.dart';

@immutable
class _ResolvedXySeries<T> {
  const _ResolvedXySeries({
    required this.index,
    required this.name,
    required this.x,
    required this.y,
    this.size,
    this.color,
    required this.show,
    required this.pointSize,
    required this.sizeRange,
    required this.pointShape,
    required this.pointStrokeWidth,
    required this.fillOpacity,
    required this.lineWidth,
    required this.lineStyle,
    required this.hideFrom,
    this.xFieldName,
    this.yFieldName,
    this.sizeFieldName,
    this.colorFieldName,
  });

  final int index;
  final String name;
  final double Function(T row) x;
  final double Function(T row) y;
  final double Function(T row)? size;
  final BuiSeriesColor<T>? color;
  final BuiXyShowMode show;
  final double pointSize;
  final (double, double) sizeRange;
  final BuiPointShape pointShape;
  final double pointStrokeWidth;
  final double fillOpacity;
  final double lineWidth;
  final BuiLineStyle lineStyle;
  final BuiHideFrom hideFrom;
  final String? xFieldName;
  final String? yFieldName;
  final String? sizeFieldName;
  final String? colorFieldName;

  bool get showsPoints => show != BuiXyShowMode.lines;
  bool get showsLines => show != BuiXyShowMode.points;
}

class _SeriesColumns {
  _SeriesColumns({
    required this.xs,
    required this.ys,
    required this.sizes,
    required this.tints,
    required this.diameters,
    required this.pointSize,
    required this.lut,
    required this.tones,
    required this.fallback,
    required this.xExtent,
    required this.yExtent,
  });

  final List<double> xs;
  final List<double> ys;
  final List<double> sizes;
  final List<double> tints;
  final List<double> diameters;
  final double pointSize;
  final List<Color> lut;
  final List<int> tones;
  final Color fallback;
  final BuiExtent xExtent;
  final BuiExtent yExtent;

  double diameterAt(int index) =>
      index < diameters.length ? diameters[index] : pointSize;

  Color fillAt(int index, Color baseColor) {
    if (index < tones.length) {
      final tone = tones[index];
      if (tone >= 0 && tone < lut.length) {
        return lut[tone];
      }
      return fallback;
    }
    return baseColor;
  }
}

/// Native 100% Dart/Flutter port of `<XYChart>` (`addons/bui-charts/src/xy_chart/`).
///
/// Plots numeric `x` against numeric `y` as scatter points, bubbles (area-scaled
/// `size` across all series), connected paths (`show: BuiXyShowMode.lines` /
/// `pointsAndLines`), per-point color ramps or thresholds, logarithmic & symlog
/// scales, auto-mapped `BuiDataFrame` roles, interactive list/table legends,
/// spatial hover tooltips, XY marquee box-zoom, wheel zoom, and `Semantics`.
class BuiXyChart<T> extends StatefulWidget {
  /// Creates a scatter, bubble, or connected-line XY plot from [data].
  const BuiXyChart({
    super.key,
    required this.data,
    this.series = const <Never>[],
    this.show,
    this.pointSize,
    this.sizeRange,
    this.pointShape,
    this.pointStrokeWidth,
    this.fillOpacity,
    this.lineWidth,
    this.lineStyle,
    this.hideFrom,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.equalAspectRatio,
    this.controller,
    this.onSelect,
    this.paintBackground,
    this.paintOverlay,
    this.semanticLabel = 'XY Chart',
  });

  /// Dataset supplying rows or columnar `BuiDataFrame` coordinates.
  final BuiDataset<T> data;

  /// Explicit XY series specifications overriding auto-detected frame columns.
  final List<BuiXySeriesSpec<T>> series;

  /// Default mark visibility (`points`, `lines`, or `pointsAndLines`).
  final BuiXyShowMode? show;

  /// Default marker diameter in logical pixels when no `size` channel is mapped.
  final double? pointSize;

  /// Minimum and maximum bubble diameters `(minPx, maxPx)` for size-encoded series.
  final (double, double)? sizeRange;

  /// Default marker glyph shape (`circle`, `square`, `diamond`, etc.).
  final BuiPointShape? pointShape;

  /// Default outline stroke width in logical pixels around point markers.
  final double? pointStrokeWidth;

  /// Default interior fill opacity (`0.0 .. 1.0`) for point and bubble markers.
  final double? fillOpacity;

  /// Default stroke width in logical pixels for connecting path segments.
  final double? lineWidth;

  /// Default stroke dash pattern (`solid`, `dash`, or `dot`) for paths.
  final BuiLineStyle? lineStyle;

  /// Default visibility exclusion flags for tooltip, legend, or canvas surfaces.
  final BuiHideFrom? hideFrom;

  /// Horizontal X-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig xAxis;

  /// Vertical Y-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig yAxis;

  /// Interactive legend placement and layout mode (`hidden`, `list`, `table`).
  final BuiLegendConfig legend;

  /// Hover tooltip configuration (`single`, `multi`, or `hidden`).
  final BuiTooltipConfig tooltip;

  /// Optional locked data-unit `y/x` aspect ratio (e.g. `1.0` for isometric plots).
  final double? equalAspectRatio;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Callback invoked when the user completes an XY marquee zoom selection.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional custom painter hook invoked inside the clipped plot behind series marks.
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintBackground;

  /// Optional custom painter hook invoked inside the clipped plot above series marks.
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintOverlay;

  /// Screen-reader label announced for the XY chart.
  final String semanticLabel;

  @override
  State<BuiXyChart<T>> createState() => _BuiXyChartState<T>();
}

class _BuiXyChartState<T> extends State<BuiXyChart<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        lockedAspect: widget.equalAspectRatio != null,
      ));

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiXyChart<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        (oldWidget.equalAspectRatio != null) !=
            (widget.equalAspectRatio != null)) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        lockedAspect: widget.equalAspectRatio != null,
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

  _ResolvedXySeries<T> _resolveSpec(
    int index,
    BuiXySeriesSpec<T> spec, {
    String? xFieldName,
    String? yFieldName,
    String? sizeFieldName,
    String? colorFieldName,
  }) {
    return _ResolvedXySeries<T>(
      index: index,
      name: spec.name ?? 'Series ${index + 1}',
      x: spec.x,
      y: spec.y,
      size: spec.size,
      color: spec.color,
      show: spec.show ?? widget.show ?? BuiXyShowMode.points,
      pointSize: spec.pointSize ?? widget.pointSize ?? 5.0,
      sizeRange: spec.sizeRange ?? widget.sizeRange ?? const (5.0, 100.0),
      pointShape: spec.pointShape ?? widget.pointShape ?? BuiPointShape.circle,
      pointStrokeWidth: spec.pointStrokeWidth ?? widget.pointStrokeWidth ?? 1.0,
      fillOpacity: spec.fillOpacity ?? widget.fillOpacity ?? 0.5,
      lineWidth: spec.lineWidth ?? widget.lineWidth ?? 2.0,
      lineStyle:
          spec.lineStyle ?? widget.lineStyle ?? const BuiLineStyle.solid(),
      hideFrom: spec.hideFrom ?? widget.hideFrom ?? BuiHideFrom.none,
      xFieldName: xFieldName,
      yFieldName: yFieldName,
      sizeFieldName: sizeFieldName,
      colorFieldName: colorFieldName,
    );
  }

  (List<_ResolvedXySeries<T>>, String?, String?) _buildSeriesList() {
    if (widget.series.isNotEmpty) {
      return (
        <_ResolvedXySeries<T>>[
          for (var i = 0; i < widget.series.length; i++)
            _resolveSpec(i, widget.series[i]),
        ],
        null,
        null,
      );
    }

    final schema = widget.data.frameSchema;
    if (schema == null || schema.names.length < 2) {
      return (const <Never>[], null, null);
    }

    final sizeIdx = schema.sizeFieldIndex;
    final colorSpec = schema.colorFieldSpec;
    final yIndices = <int>[
      for (var f = 1; f < schema.names.length; f++)
        if (f != sizeIdx && f != colorSpec?.$1) f,
    ];
    if (yIndices.isEmpty) {
      return (const <Never>[], null, null);
    }

    final rawYNames = <String>[for (final idx in yIndices) schema.names[idx]];
    final (commonY, trimmedNames) = BuiDataFrame.trimSharedAffixes(rawYNames);
    final xName = schema.names.first;
    final sizeName =
        (sizeIdx != null && sizeIdx >= 0 && sizeIdx < schema.names.length)
        ? schema.names[sizeIdx]
        : null;
    final colorName =
        (colorSpec != null &&
            colorSpec.$1 >= 0 &&
            colorSpec.$1 < schema.names.length)
        ? schema.names[colorSpec.$1]
        : null;

    double readField(T row, int fieldIdx) {
      if (row is List<double>) {
        return fieldIdx < row.length ? row[fieldIdx] : double.nan;
      }
      return double.nan;
    }

    final autoSeries = <_ResolvedXySeries<T>>[];
    for (var s = 0; s < yIndices.length; s++) {
      final yIdx = yIndices[s];
      final spec = BuiXySeriesSpec<T>(
        name: trimmedNames[s],
        x: (T r) => readField(r, 0),
        y: (T r) => readField(r, yIdx),
        size: sizeIdx != null ? (T r) => readField(r, sizeIdx) : null,
        color: colorSpec != null
            ? BuiSeriesColor<T>.byValue(
                (T r) => readField(r, colorSpec.$1),
                colorSpec.$2,
              )
            : null,
      );
      autoSeries.add(
        _resolveSpec(
          s,
          spec,
          xFieldName: xName,
          yFieldName: schema.names[yIdx],
          sizeFieldName: sizeName,
          colorFieldName: colorName,
        ),
      );
    }
    return (autoSeries, xName, commonY);
  }

  List<_SeriesColumns> _extractColumns(
    List<T> rows,
    List<_ResolvedXySeries<T>> resolvedSeries,
    BuiChartColors chartColors,
  ) {
    final rawXs = <List<double>>[];
    final rawYs = <List<double>>[];
    final rawSizes = <List<double>>[];
    final rawTints = <List<double>>[];

    (double, double)? globalSizeRange;
    (double, double)? globalTintRange;

    (double, double)? mergeFinite((double, double)? acc, double v) {
      if (!v.isFinite) return acc;
      if (acc == null) return (v, v);
      return (math.min(acc.$1, v), math.max(acc.$2, v));
    }

    for (final s in resolvedSeries) {
      if (s.hideFrom.viz) {
        rawXs.add(const <double>[]);
        rawYs.add(const <double>[]);
        rawSizes.add(const <double>[]);
        rawTints.add(const <double>[]);
        continue;
      }
      final xs = List<double>.generate(rows.length, (int i) => s.x(rows[i]));
      final ys = List<double>.generate(rows.length, (int i) => s.y(rows[i]));
      final sizes = s.size != null
          ? List<double>.generate(rows.length, (int i) => s.size!(rows[i]))
          : const <double>[];
      final tintFn = s.color?.valueAccessor;
      final tints = tintFn != null
          ? List<double>.generate(rows.length, (int i) => tintFn(rows[i]))
          : const <double>[];

      for (final v in sizes) {
        globalSizeRange = mergeFinite(globalSizeRange, v);
      }
      for (final v in tints) {
        globalTintRange = mergeFinite(globalTintRange, v);
      }

      rawXs.add(xs);
      rawYs.add(ys);
      rawSizes.add(sizes);
      rawTints.add(tints);
    }

    final columns = <_SeriesColumns>[];
    for (var i = 0; i < resolvedSeries.length; i++) {
      final s = resolvedSeries[i];
      final xs = rawXs[i];
      final ys = rawYs[i];
      final sizes = rawSizes[i];
      final tints = rawTints[i];

      final diameters = <double>[];
      if (sizes.isNotEmpty &&
          globalSizeRange != null &&
          globalSizeRange.$2 > globalSizeRange.$1) {
        final smallest = s.sizeRange.$1 * s.sizeRange.$1;
        final largest = s.sizeRange.$2 * s.sizeRange.$2;
        final span = globalSizeRange.$2 - globalSizeRange.$1;
        for (final val in sizes) {
          final t = val.isFinite ? ((val - globalSizeRange.$1) / span) : 0.0;
          diameters.add(
            math.sqrt(math.max(0.0, smallest + t * (largest - smallest))),
          );
        }
      } else if (sizes.isNotEmpty && globalSizeRange != null) {
        final mid = (s.sizeRange.$1 + s.sizeRange.$2) * 0.5;
        for (var k = 0; k < sizes.length; k++) {
          diameters.add(mid);
        }
      }

      var lut = const <Color>[];
      final tones = <int>[];
      final ramp = s.color?.ramp;
      if (ramp != null && tints.isNotEmpty) {
        lut = ramp.buildPalette(chartColors);
        final extent = globalTintRange ?? const (0.0, 1.0);
        for (final val in tints) {
          tones.add(ramp.tone(val, extent, lut.length));
        }
      }

      columns.add(
        _SeriesColumns(
          xs: xs,
          ys: ys,
          sizes: sizes,
          tints: tints,
          diameters: diameters,
          pointSize: s.pointSize,
          lut: lut,
          tones: tones,
          fallback: chartColors.fallback,
          xExtent: BuiExtent.of(xs),
          yExtent: BuiExtent.of(ys),
        ),
      );
    }
    return columns;
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final rows = widget.data.rows;
    final (resolvedSeries, autoXLabel, autoYLabel) = _buildSeriesList();

    final plottedIndices = <int>[
      for (var i = 0; i < resolvedSeries.length; i++)
        if (!resolvedSeries[i].hideFrom.viz) i,
    ];

    if (rows.isEmpty || plottedIndices.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final columns = _extractColumns(rows, resolvedSeries, chartTheme.colors);
    final effXAxis = (widget.xAxis.label == null && autoXLabel != null)
        ? widget.xAxis.copyWith(label: autoXLabel)
        : widget.xAxis;
    final effYAxis = (widget.yAxis.label == null && autoYLabel != null)
        ? widget.yAxis.copyWith(label: autoYLabel)
        : widget.yAxis;
    final effLegend = (widget.legend.isOnRight && widget.legend.width == null)
        ? BuiLegendConfig(
            mode: widget.legend.mode,
            placement: widget.legend.placement,
            calcs: widget.legend.calcs,
            sortBy: widget.legend.sortBy,
            sortDesc: widget.legend.sortDesc,
            width: widget.legend.mode == BuiLegendMode.table ? 200.0 : 136.0,
            limit: widget.legend.limit,
            wrap: widget.legend.wrap,
          )
        : widget.legend;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        var mergedX = const BuiExtent();
        var mergedY = const BuiExtent();
        Color? firstVisibleSeriesColor;

        for (final idx in plottedIndices) {
          if (_controller.isSeriesHidden(idx)) continue;
          final s = resolvedSeries[idx];
          final baseColor =
              s.color?.fixedColor ?? chartTheme.colors.series(idx);
          firstVisibleSeriesColor ??= baseColor;
          mergedX = mergedX.merge(columns[idx].xExtent);
          mergedY = mergedY.merge(columns[idx].yExtent);
        }

        // Flatten navigable points for keyboard accessibility stepping.
        final flatPoints = <(int, int)>[];
        for (final idx in plottedIndices) {
          if (_controller.isSeriesHidden(idx)) continue;
          final s = resolvedSeries[idx];
          if (s.hideFrom.tooltip) continue;
          final col = columns[idx];
          final limit = math.min(col.xs.length, col.ys.length);
          for (var p = 0; p < limit; p++) {
            if (col.xs[p].isFinite && col.ys[p].isFinite) {
              flatPoints.add((idx, p));
              if (flatPoints.length >= 256) break;
            }
          }
          if (flatPoints.length >= 256) break;
        }

        BuiTooltipPayload? buildTooltipForHit(
          int seriesIdx,
          int pointIdx,
          BuiCartesianPlotLayout layout,
        ) {
          final s = resolvedSeries[seriesIdx];
          if (s.hideFrom.tooltip || _controller.isSeriesHidden(seriesIdx)) {
            return null;
          }
          final col = columns[seriesIdx];
          if (pointIdx < 0 ||
              pointIdx >= col.xs.length ||
              pointIdx >= col.ys.length) {
            return null;
          }
          final xVal = col.xs[pointIdx];
          final yVal = col.ys[pointIdx];
          if (!xVal.isFinite || !yVal.isFinite) return null;

          final at = layout.mapDomain(xVal, yVal);
          final baseColor =
              s.color?.fixedColor ?? layout.chartTheme.colors.series(seriesIdx);
          final accent = col.fillAt(pointIdx, baseColor);

          final xLabel = s.xFieldName ?? effXAxis.label ?? 'x';
          final yLabel = s.yFieldName ?? effYAxis.label ?? 'y';
          final tipRows = <BuiTooltipRow>[
            BuiTooltipRow(
              label: xLabel,
              value: effXAxis.formatValue(
                xVal,
                span: layout.xScale.max - layout.xScale.min,
              ),
              numericValue: xVal,
            ),
            BuiTooltipRow(
              label: yLabel,
              value: effYAxis.formatValue(
                yVal,
                span: layout.yScale.max - layout.yScale.min,
              ),
              numericValue: yVal,
            ),
            if (pointIdx < col.sizes.length && col.sizes[pointIdx].isFinite)
              BuiTooltipRow(
                label: s.sizeFieldName ?? 'size',
                value: BuiChartFormat.trimmed(col.sizes[pointIdx]),
                numericValue: col.sizes[pointIdx],
              ),
            if (pointIdx < col.tints.length && col.tints[pointIdx].isFinite)
              BuiTooltipRow(
                label: s.colorFieldName ?? 'color',
                value: BuiChartFormat.trimmed(col.tints[pointIdx]),
                numericValue: col.tints[pointIdx],
              ),
          ];

          return BuiTooltipPayload(
            localAnchor: at,
            viewportSize: layout.canvasBounds.size,
            title: s.name,
            accentColor: accent,
            rows: tipRows,
          );
        }

        return BuiCartesianChartScaffold(
          controller: _controller,
          xAxis: effXAxis,
          yAxis: effYAxis,
          xExtent: mergedX.forScale(effXAxis.scale),
          yExtent: mergedY.forScale(effYAxis.scale),
          selectionMode: BuiSelectionMode.xy,
          lockedAspect: widget.equalAspectRatio != null,
          onSelect: widget.onSelect,
          legendConfig: effLegend,
          seriesCount: resolvedSeries.length,
          legendEntriesBuilder: (BuiChartTheme theme, Set<int> hidden) =>
              <BuiLegendSeriesEntry>[
                for (final idx in plottedIndices)
                  if (!resolvedSeries[idx].hideFrom.legend)
                    BuiLegendSeriesEntry(
                      index: idx,
                      name: resolvedSeries[idx].name,
                      color:
                          resolvedSeries[idx].color?.fixedColor ??
                          theme.colors.series(idx),
                      hidden: hidden.contains(idx),
                      values: columns[idx].ys,
                      formatValue: (double v) => effYAxis.formatValue(v),
                    ),
              ],
          tooltipConfig: widget.tooltip,
          firstSeriesColor: firstVisibleSeriesColor,
          semanticLabel: widget.semanticLabel,
          semanticSummary:
              '${plottedIndices.length} series, ${rows.length} rows',
          pointCount: flatPoints.length,
          onActivatePointIndex:
              (
                int flatIdx,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                if (flatIdx < 0 || flatIdx >= flatPoints.length) return;
                final (sIdx, pIdx) = flatPoints[flatIdx];
                final tip = buildTooltipForHit(sIdx, pIdx, layout);
                if (tip != null) {
                  ctrl.setHover(
                    localPosition: tip.localAnchor,
                    seriesIndex: sIdx,
                    pointIndex: flatIdx,
                    tooltip: tip,
                  );
                }
              },
          paintPlot:
              (
                Canvas canvas,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                final scale = layout.chartTheme.metrics.scale;
                widget.paintBackground?.call(canvas, layout);

                for (final idx in plottedIndices) {
                  if (ctrl.isSeriesHidden(idx)) continue;
                  final s = resolvedSeries[idx];
                  final col = columns[idx];
                  final seriesColor =
                      s.color?.fixedColor ??
                      layout.chartTheme.colors.series(idx);
                  final count = math.min(col.xs.length, col.ys.length);

                  if (s.showsPoints) {
                    final stroke = s.pointStrokeWidth * scale;
                    final opacity = s.fillOpacity.clamp(0.0, 1.0);
                    for (var p = 0; p < count; p++) {
                      final xv = col.xs[p];
                      final yv = col.ys[p];
                      if (!xv.isFinite || !yv.isFinite) continue;
                      final pos = layout.mapDomain(xv, yv);
                      if (!pos.dx.isFinite || !pos.dy.isFinite) continue;
                      final diam = col.diameterAt(p) * scale;
                      final margin = (diam + stroke) * 0.5;
                      if (pos.dx < layout.plotRect.left - margin ||
                          pos.dx > layout.plotRect.right + margin ||
                          pos.dy < layout.plotRect.top - margin ||
                          pos.dy > layout.plotRect.bottom + margin) {
                        continue;
                      }
                      final ptColor = col.fillAt(p, seriesColor);
                      final fill = ptColor.a < 1.0
                          ? ptColor
                          : ptColor.withValues(alpha: opacity);
                      final border = stroke > 0.0
                          ? ptColor.withValues(alpha: 1.0)
                          : null;
                      BuiAxesAndGridPainter.paintPointMarker(
                        canvas,
                        pos,
                        diameter: diam + stroke,
                        fill: fill,
                        strokeColor: border,
                        strokeWidth: stroke,
                        shape: s.pointShape,
                      );
                    }
                  }

                  if (s.showsLines && s.lineWidth > 0.0) {
                    final path = Path();
                    var open = false;
                    var anySegment = false;
                    for (var p = 0; p < count; p++) {
                      final xv = col.xs[p];
                      final yv = col.ys[p];
                      if (!xv.isFinite || !yv.isFinite) {
                        open = false;
                        continue;
                      }
                      final pos = layout.mapDomain(xv, yv);
                      if (!pos.dx.isFinite || !pos.dy.isFinite) {
                        open = false;
                        continue;
                      }
                      if (open) {
                        path.lineTo(pos.dx, pos.dy);
                        anySegment = true;
                      } else {
                        path.moveTo(pos.dx, pos.dy);
                        open = true;
                      }
                    }
                    if (anySegment) {
                      BuiAxesAndGridPainter.paintStyledPath(
                        canvas,
                        path,
                        color: seriesColor,
                        strokeWidth: s.lineWidth * scale,
                        lineStyle: s.lineStyle,
                      );
                    }
                  }
                }

                widget.paintOverlay?.call(canvas, layout);

                // Hover highlight halo matching `paint_hover` in `src/xy_chart/paint.rs`.
                final hSeries = ctrl.hoveredSeriesIndex;
                final hAnchor = ctrl.tooltipPayload?.localAnchor;
                if (hSeries != null &&
                    hAnchor != null &&
                    hSeries >= 0 &&
                    hSeries < resolvedSeries.length &&
                    !ctrl.isSeriesHidden(hSeries)) {
                  final s = resolvedSeries[hSeries];
                  final hoverSide =
                      (s.pointSize + s.pointStrokeWidth + 4.0) * scale;
                  BuiAxesAndGridPainter.paintPointMarker(
                    canvas,
                    hAnchor,
                    diameter: hoverSide,
                    fill: layout.chartTheme.colors.hover.withValues(alpha: 0.4),
                    strokeWidth: 0.0,
                    shape: s.pointShape,
                  );
                }
              },
          resolveHover: !widget.tooltip.isVisible
              ? null
              : (
                  Offset localPos,
                  BuiCartesianPlotLayout layout,
                  BuiChartInteractionController ctrl,
                ) {
                  final scale = layout.chartTheme.metrics.scale;
                  int? bestSeries;
                  int? bestIndex;
                  var bestDist = double.infinity;

                  for (final idx in plottedIndices) {
                    if (ctrl.isSeriesHidden(idx)) continue;
                    final s = resolvedSeries[idx];
                    if (s.hideFrom.tooltip) continue;
                    final col = columns[idx];
                    final count = math.min(col.xs.length, col.ys.length);
                    for (var p = 0; p < count; p++) {
                      final xv = col.xs[p];
                      final yv = col.ys[p];
                      if (!xv.isFinite || !yv.isFinite) continue;
                      final pos = layout.mapDomain(xv, yv);
                      if (!layout.plotRect.inflate(6.0).contains(pos)) {
                        continue;
                      }
                      final radius = math.max(
                        10.0 * scale,
                        (col.diameterAt(p) + s.pointStrokeWidth) * 0.5 * scale +
                            3.0 * scale,
                      );
                      final dist = (pos - localPos).distance;
                      if (dist <= radius && dist < bestDist) {
                        bestDist = dist;
                        bestSeries = idx;
                        bestIndex = p;
                      }
                    }
                  }

                  if (bestSeries == null || bestIndex == null) {
                    return null;
                  }
                  final payload = buildTooltipForHit(
                    bestSeries,
                    bestIndex,
                    layout,
                  );
                  if (payload != null) {
                    ctrl.setHover(
                      localPosition: localPos,
                      seriesIndex: bestSeries,
                      pointIndex: bestIndex,
                      tooltip: payload,
                    );
                  }
                  return payload;
                },
        );
      },
    );
  }
}
