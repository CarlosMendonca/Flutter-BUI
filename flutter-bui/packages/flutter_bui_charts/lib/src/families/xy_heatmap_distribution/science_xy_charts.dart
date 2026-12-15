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
import 'xy_chart.dart';

/// Physical 8-stop blackbody colour ramp (`O B A F G K M` stellar temperatures)
/// ported 1:1 from `blackbody()` in `addons/bui-charts/src/derived/science.rs`.
const BuiChartColorRamp kBuiStellarBlackbodyRamp =
    BuiChartColorRamp.gradient(<Color>[
      Color(0xFFFF3800),
      Color(0xFFFF8912),
      Color(0xFFFFB46B),
      Color(0xFFFFD6A5),
      Color(0xFFFFF4EA),
      Color(0xFFE3E9FF),
      Color(0xFFCAD7FF),
      Color(0xFF9BB0FF),
    ]);

/// Native 100% Dart/Flutter port of `<HrDiagram>` (`src/derived/science.rs`).
///
/// Plots stellar luminosity (`L/L☉`, logarithmic Y) against effective surface
/// temperature (`K`, reversed logarithmic X so hot O/B stars sit on the left),
/// coloured by blackbody temperature and optionally sized by stellar radius.
class BuiHrDiagram<T> extends StatelessWidget {
  const BuiHrDiagram({
    super.key,
    required this.data,
    required this.temperature,
    required this.luminosity,
    this.radius,
    this.pointSize = 6.0,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'H-R Diagram',
  });

  final BuiDataset<T> data;
  final double Function(T row) temperature;
  final double Function(T row) luminosity;
  final double Function(T row)? radius;
  final double pointSize;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return BuiXyChart<T>(
      data: data,
      sizeRange: const (3.0, 30.0),
      pointStrokeWidth: 0.0,
      fillOpacity: 0.85,
      xAxis: const BuiAxisConfig(
        scale: BuiScaleKind.log(base: 10.0),
        reverse: true,
        label: 'Temperature (K)',
      ),
      yAxis: const BuiAxisConfig(
        scale: BuiScaleKind.log(base: 10.0),
        label: 'Luminosity (L☉)',
      ),
      legend: const BuiLegendConfig.hidden(),
      tooltip: tooltip,
      controller: controller,
      semanticLabel: semanticLabel,
      series: <BuiXySeriesSpec<T>>[
        BuiXySeriesSpec<T>(
          name: 'Stars',
          x: temperature,
          y: luminosity,
          size: radius,
          pointSize: pointSize,
          color: BuiSeriesColor<T>.byValue((T item) {
            final k = temperature(item);
            return k > 0.0 ? math.log(k) / math.ln10 : double.nan;
          }, kBuiStellarBlackbodyRamp),
        ),
      ],
    );
  }
}

/// Native 100% Dart/Flutter port of `<Ramachandran>` (`src/derived/science.rs`).
///
/// Plots protein backbone dihedral angles `(φ, ψ)` on `[-180°, 180°]` with
/// subtle favoured/allowed steric contour regions for right-handed α-helix,
/// β-sheet / polyproline II, and left-handed α-helix conformations.
class BuiRamachandran<T> extends StatelessWidget {
  const BuiRamachandran({
    super.key,
    required this.data,
    required this.phi,
    required this.psi,
    this.color,
    this.pointSize = 4.0,
    this.showContours = true,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Ramachandran',
  });

  final BuiDataset<T> data;
  final double Function(T row) phi;
  final double Function(T row) psi;
  final Color? color;
  final double pointSize;
  final bool showContours;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  static String _formatDegrees(double v) => '${v.toStringAsFixed(0)}°';

  static const List<List<(double, double)>> _allowedRegions =
      <List<(double, double)>>[
        // Allowed right-handed α-helix / 3₁₀-helix envelope
        <(double, double)>[
          (-160, -85),
          (-35, -85),
          (-25, -20),
          (-45, 25),
          (-145, 20),
        ],
        // Allowed β-sheet & polyproline-II upper-left envelope
        <(double, double)>[(-178, 65), (-42, 65), (-42, 178), (-178, 178)],
        // Allowed left-handed α-helix envelope
        <(double, double)>[(30, 5), (98, 5), (98, 85), (30, 85)],
      ];

  static const List<List<(double, double)>> _favouredRegions =
      <List<(double, double)>>[
        // Core right-handed α-helix around (-63°, -43°)
        <(double, double)>[(-105, -68), (-45, -68), (-42, -22), (-100, -22)],
        // Core β-sheet / PPII around (-120°, 130°) & (-75°, 145°)
        <(double, double)>[(-162, 92), (-55, 92), (-55, 170), (-162, 170)],
        // Core left-handed α-helix around (60°, 45°)
        <(double, double)>[(45, 22), (80, 22), (80, 68), (45, 68)],
      ];

  static void _paintStericContours(
    Canvas canvas,
    BuiCartesianPlotLayout layout,
  ) {
    final theme = layout.chartTheme;
    final scale = theme.metrics.scale;
    final baseTint = theme.colors.series(0);

    void drawRegions(
      List<List<(double, double)>> polygons, {
      required double fillAlpha,
      required double strokeAlpha,
    }) {
      final fillPaint = Paint()
        ..color = baseTint.withValues(alpha: fillAlpha)
        ..style = PaintingStyle.fill;
      final strokePaint = Paint()
        ..color = baseTint.withValues(alpha: strokeAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = theme.metrics.px;

      for (final poly in polygons) {
        final path = Path();
        for (var i = 0; i < poly.length; i++) {
          final pt = layout.mapDomain(poly[i].$1, poly[i].$2);
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        canvas
          ..drawPath(path, fillPaint)
          ..drawPath(path, strokePaint);
      }
    }

    drawRegions(_allowedRegions, fillAlpha: 0.05, strokeAlpha: 0.14);
    drawRegions(_favouredRegions, fillAlpha: 0.09, strokeAlpha: 0.22);

    // Zero-degree dihedral reference crosshairs (φ = 0°, ψ = 0°).
    final zeroPt = layout.mapDomain(0.0, 0.0);
    final zeroPath = Path()
      ..moveTo(zeroPt.dx, layout.plotRect.top)
      ..lineTo(zeroPt.dx, layout.plotRect.bottom)
      ..moveTo(layout.plotRect.left, zeroPt.dy)
      ..lineTo(layout.plotRect.right, zeroPt.dy);
    BuiAxesAndGridPainter.paintStyledPath(
      canvas,
      zeroPath,
      color: theme.frame.border,
      strokeWidth: theme.metrics.px,
      lineStyle: BuiLineStyle.dash(<double>[4.0 * scale, 4.0 * scale]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BuiXyChart<T>(
      data: data,
      xAxis: const BuiAxisConfig(
        min: -180.0,
        max: 180.0,
        label: 'φ',
        format: _formatDegrees,
      ),
      yAxis: const BuiAxisConfig(
        min: -180.0,
        max: 180.0,
        label: 'ψ',
        format: _formatDegrees,
      ),
      legend: const BuiLegendConfig.hidden(),
      tooltip: tooltip,
      controller: controller,
      paintBackground: showContours ? _paintStericContours : null,
      semanticLabel: semanticLabel,
      series: <BuiXySeriesSpec<T>>[
        BuiXySeriesSpec<T>(
          name: 'Residues',
          x: phi,
          y: psi,
          pointSize: pointSize,
          color: color != null ? BuiSeriesColor<T>.fixed(color!) : null,
        ),
      ],
    );
  }
}

/// Native 100% Dart/Flutter port of `<Harker>` (`src/derived/science.rs`).
///
/// Renders a multi-column geochemical small-multiples grid plotting each
/// [BuiHarkerOxideSpec] (`Al₂O₃`, `FeO`, `MgO`, `CaO`, `Na₂O`, `K₂O`, etc.)
/// against `SiO₂ wt%`, with optional OLS linear regression trendlines.
class BuiHarker<T> extends StatefulWidget {
  const BuiHarker({
    super.key,
    required this.data,
    required this.silica,
    required this.oxides,
    this.columns = 3,
    this.color,
    this.pointSize = 5.0,
    this.showTrendline = true,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Harker',
  });

  final BuiDataset<T> data;
  final double Function(T row) silica;
  final List<BuiHarkerOxideSpec<T>> oxides;
  final int columns;
  final Color? color;
  final double pointSize;
  final bool showTrendline;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  /// Computes ordinary-least-squares `(slope, intercept, minX, maxX)` over finite pairs.
  static (double, double, double, double)? computeOlsTrend(
    List<double> xs,
    List<double> ys,
  ) {
    final count = math.min(xs.length, ys.length);
    var n = 0;
    var sumX = 0.0;
    var sumY = 0.0;
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    for (var i = 0; i < count; i++) {
      final x = xs[i];
      final y = ys[i];
      if (!x.isFinite || !y.isFinite) continue;
      n++;
      sumX += x;
      sumY += y;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
    }
    if (n < 2 || maxX <= minX) return null;
    final meanX = sumX / n;
    final meanY = sumY / n;
    var num = 0.0;
    var den = 0.0;
    for (var i = 0; i < count; i++) {
      final x = xs[i];
      final y = ys[i];
      if (!x.isFinite || !y.isFinite) continue;
      final dx = x - meanX;
      num += dx * (y - meanY);
      den += dx * dx;
    }
    if (den <= 1e-12) return null;
    final slope = num / den;
    final intercept = meanY - slope * meanX;
    return (slope, intercept, minX, maxX);
  }

  @override
  State<BuiHarker<T>> createState() => _BuiHarkerState<T>();
}

class _BuiHarkerState<T> extends State<BuiHarker<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiHarker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.rows;
    if (rows.isEmpty || widget.oxides.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;
    final tint = widget.color ?? chartTheme.colors.series(0);
    final perRow = math.max(1, widget.columns);

    final silicas = List<double>.generate(
      rows.length,
      (int i) => widget.silica(rows[i]),
    );

    final gridRows = <Widget>[];
    for (var start = 0; start < widget.oxides.length; start += perRow) {
      final end = math.min(widget.oxides.length, start + perRow);
      final cells = <Widget>[];

      for (var idx = start; idx < end; idx++) {
        final oxide = widget.oxides[idx];
        final ys = List<double>.generate(
          rows.length,
          (int i) => oxide.value(rows[i]),
        );
        final ols = widget.showTrendline
            ? BuiHarker.computeOlsTrend(silicas, ys)
            : null;

        cells.add(
          Expanded(
            child: BuiXyChart<T>(
              data: widget.data,
              xAxis: const BuiAxisConfig(label: 'SiO₂ wt%'),
              yAxis: BuiAxisConfig(label: '${oxide.name} wt%'),
              legend: const BuiLegendConfig.hidden(),
              tooltip: widget.tooltip,
              semanticLabel: '${oxide.name} vs SiO₂',
              paintOverlay: ols == null
                  ? null
                  : (Canvas canvas, BuiCartesianPlotLayout layout) {
                      final (slope, intercept, minX, maxX) = ols;
                      final p0 = layout.mapDomain(
                        minX,
                        slope * minX + intercept,
                      );
                      final p1 = layout.mapDomain(
                        maxX,
                        slope * maxX + intercept,
                      );
                      final trendPath = Path()
                        ..moveTo(p0.dx, p0.dy)
                        ..lineTo(p1.dx, p1.dy);
                      BuiAxesAndGridPainter.paintStyledPath(
                        canvas,
                        trendPath,
                        color: tint.withValues(alpha: 0.55),
                        strokeWidth: 1.25 * layout.chartTheme.metrics.scale,
                        lineStyle: BuiLineStyle.dash(<double>[
                          5.0 * layout.chartTheme.metrics.scale,
                          4.0 * layout.chartTheme.metrics.scale,
                        ]),
                      );
                    },
              series: <BuiXySeriesSpec<T>>[
                BuiXySeriesSpec<T>(
                  name: oxide.name,
                  x: widget.silica,
                  y: oxide.value,
                  pointSize: widget.pointSize,
                  color: BuiSeriesColor<T>.fixed(tint),
                ),
              ],
            ),
          ),
        );
        if (idx + 1 < perRow + start) {
          cells.add(SizedBox(width: 8.0 * scale));
        }
      }

      for (var padIdx = end - start; padIdx < perRow; padIdx++) {
        cells.add(const Expanded(child: SizedBox.shrink()));
        if (padIdx + 1 < perRow) {
          cells.add(SizedBox(width: 8.0 * scale));
        }
      }

      if (gridRows.isNotEmpty) {
        gridRows.add(SizedBox(height: 8.0 * scale));
      }
      gridRows.add(
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }

    return BuiChartSemantics.wrapChart(
      context: context,
      chartLabel: widget.semanticLabel,
      summaryValue: '${widget.oxides.length} oxide panels against SiO₂ wt%',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: gridRows,
      ),
    );
  }
}
