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
import 'bui_science_math.dart';
import 'science_xy_canvas.dart';

double _niceStep125(double raw) {
  if (!raw.isFinite || raw <= 0.0) return 1.0;
  final power = math
      .pow(10.0, (math.log(raw) / math.ln10).floorToDouble())
      .toDouble();
  final scaled = raw / power;
  if (scaled <= 1.0) return 1.0 * power;
  if (scaled <= 2.0) return 2.0 * power;
  if (scaled <= 5.0) return 5.0 * power;
  return 10.0 * power;
}

/// Smith chart coordinate grid mode (`SmithGrid` in `src/derived/vector.rs`).
enum BuiSmithGrid { impedance, admittance, both }

void _appendSmithGrid(ScienceSketch sketch, List<double> steps, double sign) {
  sketch
    ..addEllipse(const (0.0, 0.0), const (1.0, 1.0), 192)
    ..addTrace(const <(double, double)>[(-1.0, 0.0), (1.0, 0.0)]);

  for (final r in steps) {
    if (!r.isFinite || r < 0.0) continue;
    final radius = 1.0 / (1.0 + r);
    sketch.addEllipse((sign * r / (1.0 + r), 0.0), (radius, radius), 144);
  }

  for (final rawX in steps) {
    if (!rawX.isFinite || rawX.abs() <= 1e-9) continue;
    for (final x in <double>[rawX.abs(), -rawX.abs()]) {
      final invAbs = 1.0 / x.abs();
      final invSigned = 1.0 / x;
      sketch.addClipped(
        Iterable<(double, double)>.generate(361, (int step) {
          final t = (math.pi * 2.0 * step) / 360.0;
          return (
            sign * (1.0 + invAbs * math.cos(t)),
            sign * (invSigned + invAbs * math.sin(t)),
          );
        }),
        ((double, double) pt) =>
            math.sqrt(pt.$1 * pt.$1 + pt.$2 * pt.$2) <= 1.0 + 1e-6,
      );
    }
  }
}

/// Chart `#70` (`quiver`): 2D vector field arrow plot with automatic cell-based
/// scaling and optional 1:1 equal-aspect coordinates.
class BuiQuiver<T> extends StatelessWidget {
  const BuiQuiver({
    super.key,
    required this.data,
    required this.x,
    required this.y,
    required this.u,
    required this.v,
    this.scale,
    this.equalAspect = true,
    this.color,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Quiver',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final double Function(T row) y;
  final double Function(T row) u;
  final double Function(T row) v;
  final double? scale;
  final bool equalAspect;
  final Color? color;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    final vectors = <(double, double, double, double)>[];
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    var longest = 0.0;

    for (final item in rows) {
      final px = x(item);
      final py = y(item);
      final pu = u(item);
      final pv = v(item);
      if (!px.isFinite || !py.isFinite || !pu.isFinite || !pv.isFinite) {
        continue;
      }
      vectors.add((px, py, pu, pv));
      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
      final mag = math.sqrt(pu * pu + pv * pv);
      if (mag > longest) longest = mag;
    }

    if (vectors.isEmpty) {
      return const BuiChartEmptyState();
    }

    final reachX = math.max(0.0, maxX - minX);
    final reachY = math.max(0.0, maxY - minY);
    final spacing = math.sqrt((reachX * reachY) / math.max(1, vectors.length));
    final factor =
        scale ??
        ((longest > 0.0 && spacing > 0.0) ? (spacing * 0.9 / longest) : 1.0);

    final arrowSketch = ScienceSketch();
    final tailXs = <double>[];
    final tailYs = <double>[];
    final mags = <double>[];

    for (final vec in vectors) {
      final (px, py, pu, pv) = vec;
      final to = (px + pu * factor, py + pv * factor);
      final scaledLen = math.sqrt(
        (pu * factor) * (pu * factor) + (pv * factor) * (pv * factor),
      );
      final maxHead = spacing > 0.0 ? spacing * 0.3 : scaledLen * 0.3;
      arrowSketch.addArrow((px, py), to, math.min(scaledLen * 0.3, maxHead));
      tailXs.add(px);
      tailYs.add(py);
      mags.add(math.sqrt(pu * pu + pv * pv));
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${vectors.length} vectors, peak magnitude ${BuiChartFormat.trimmed(longest)}',
      xAxis: xAxis,
      yAxis: yAxis,
      equalAspect: equalAspect ? 1.0 : null,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      seriesBuilder: (BuiChartTheme theme) {
        final tint = color ?? theme.colors.series(0);
        return <ScienceXySeries>[
          ScienceXySeries(
            name: 'Vectors',
            xs: arrowSketch.xs,
            ys: arrowSketch.ys,
            color: tint,
            show: BuiXyShowMode.lines,
            lineWidth: 1.5,
            hideFrom: const BuiHideFrom(tooltip: true),
          ),
          ScienceXySeries(
            name: 'Points',
            xs: tailXs,
            ys: tailYs,
            color: tint,
            pointSize: 3.0,
            fillOpacity: 0.75,
            hideFrom: BuiHideFrom.quietLegend,
            tooltipRowsBuilder: (int idx, double px, double py, _) {
              final (_, _, pu, pv) = vectors[idx];
              return (
                'Vector ${idx + 1}',
                <BuiTooltipRow>[
                  BuiTooltipRow(
                    label: xAxis.label ?? 'x',
                    value: BuiChartFormat.trimmed(px),
                  ),
                  BuiTooltipRow(
                    label: yAxis.label ?? 'y',
                    value: BuiChartFormat.trimmed(py),
                  ),
                  BuiTooltipRow(
                    label: '(u, v)',
                    value:
                        '(${BuiChartFormat.fixed(pu, 2)}, ${BuiChartFormat.fixed(pv, 2)})',
                  ),
                  BuiTooltipRow(
                    label: 'Magnitude',
                    value: BuiChartFormat.trimmed(mags[idx]),
                  ),
                ],
              );
            },
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildFromRows(data.rows);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildFromRows(data.rows),
    );
  }
}

/// Chart `#71` (`hodograph`): Wind-shear vector tip locus plotted over
/// concentric equal-speed rings around calm `(0, 0)`.
class BuiHodograph<T> extends StatelessWidget {
  const BuiHodograph({
    super.key,
    required this.data,
    required this.u,
    required this.v,
    this.height,
    this.ringStep,
    this.unit = 'kt',
    this.scheme = const BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed),
    this.color,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Hodograph',
  });

  final BuiDataset<T> data;
  final double Function(T row) u;
  final double Function(T row) v;
  final double Function(T row)? height;
  final double? ringStep;
  final String unit;
  final BuiChartColorRamp scheme;
  final Color? color;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final us = <double>[];
    final vs = <double>[];
    final heights = <double>[];
    var fastest = 0.0;

    for (var i = 0; i < rows.length; i++) {
      final east = u(rows[i]);
      final north = v(rows[i]);
      final lvl = height != null ? height!(rows[i]) : i.toDouble();
      us.add(east);
      vs.add(north);
      heights.add(lvl);
      if (east.isFinite && north.isFinite) {
        final spd = math.sqrt(east * east + north * north);
        if (spd > fastest) fastest = spd;
      }
    }

    final step = (ringStep != null && ringStep! > 0.0)
        ? ringStep!
        : _niceStep125(fastest / 4.0);
    final rings = math.max(1, (fastest / step).ceil());
    final reach = math.max(1.0, step * rings);

    final ringSketch = ScienceSketch();
    for (var r = 1; r <= rings; r++) {
      final rad = step * r;
      ringSketch.addEllipse(const (0.0, 0.0), (rad, rad), 96);
    }
    ringSketch
      ..addTrace(<(double, double)>[(-reach, 0.0), (reach, 0.0)])
      ..addTrace(<(double, double)>[(0.0, -reach), (0.0, reach)]);

    final useHeightTint = height != null || color == null;
    var minH = double.infinity;
    var maxH = double.negativeInfinity;
    for (final h in heights) {
      if (h.isFinite) {
        if (h < minH) minH = h;
        if (h > maxH) maxH = h;
      }
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${rows.length} wind levels, max speed ${BuiChartFormat.trimmed(fastest)} $unit',
      xAxis: BuiAxisConfig(
        label: 'u ($unit)',
        min: -reach * 1.05,
        max: reach * 1.05,
      ),
      yAxis: BuiAxisConfig(
        label: 'v ($unit)',
        min: -reach * 1.05,
        max: reach * 1.05,
      ),
      equalAspect: 1.0,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      paintOverlay: (Canvas canvas, BuiCartesianPlotLayout layout) {
        final fontSize =
            9.0 *
            layout.chartTheme.metrics.scale *
            layout.chartTheme.metrics.textScale;
        for (var r = 1; r <= rings; r++) {
          final rad = step * r;
          final pt = layout.mapDomain(rad, 0.0);
          if (layout.plotRect.contains(pt)) {
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              BuiChartFormat.trimmed(rad),
              Offset(pt.dx + 2.0, pt.dy + 2.0),
              metrics: layout.chartTheme.metrics,
              color: layout.chartTheme.frame.mutedForeground,
              fontSize: fontSize,
            );
          }
        }
      },
      seriesBuilder: (BuiChartTheme theme) {
        final lineColor = color ?? theme.colors.series(0);
        return <ScienceXySeries>[
          ScienceXySeries(
            name: 'Speed rings',
            xs: ringSketch.xs,
            ys: ringSketch.ys,
            color: theme.colors.neutral.withValues(alpha: 0.5),
            show: BuiXyShowMode.lines,
            lineWidth: 1.0,
            hideFrom: BuiHideFrom.hiddenMark,
          ),
          ScienceXySeries(
            name: 'Wind',
            xs: us,
            ys: vs,
            color: lineColor,
            show: BuiXyShowMode.lines,
            lineWidth: 2.0,
            hideFrom: const BuiHideFrom(tooltip: true),
          ),
          ScienceXySeries(
            name: height != null && minH <= maxH
                ? 'Height (${BuiChartFormat.trimmed(minH)}–${BuiChartFormat.trimmed(maxH)})'
                : 'Levels',
            xs: us,
            ys: vs,
            color: useHeightTint
                ? scheme.sample(theme.colors, 0.75)
                : lineColor,
            tintValues: useHeightTint ? heights : null,
            tintRamp: useHeightTint ? scheme : null,
            pointSize: 7.0,
            fillOpacity: 0.95,
            pointStrokeWidth: 1.0,
            hideFrom: legend.isVisible
                ? BuiHideFrom.none
                : BuiHideFrom.quietLegend,
            tooltipRowsBuilder: (int idx, double px, double py, _) {
              final spd = math.sqrt(px * px + py * py);
              return (
                'Level ${idx + 1}',
                <BuiTooltipRow>[
                  BuiTooltipRow(
                    label: 'u',
                    value: '${BuiChartFormat.fixed(px, 1)} $unit',
                  ),
                  BuiTooltipRow(
                    label: 'v',
                    value: '${BuiChartFormat.fixed(py, 1)} $unit',
                  ),
                  BuiTooltipRow(
                    label: 'Speed',
                    value: '${BuiChartFormat.fixed(spd, 1)} $unit',
                  ),
                  if (height != null)
                    BuiTooltipRow(
                      label: 'Height',
                      value: BuiChartFormat.trimmed(heights[idx]),
                    ),
                ],
              );
            },
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildFromRows(data.rows);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildFromRows(data.rows),
    );
  }
}

/// Chart `#72` (`smith-chart`): RF complex reflection-coefficient chart mapping
/// normalized impedance `z = (R + jX) / Z₀` into the unit disc `|Γ| ≤ 1`.
class BuiSmithChart<T> extends StatelessWidget {
  const BuiSmithChart({
    super.key,
    required this.data,
    required this.resistance,
    required this.reactance,
    this.impedance = 50.0,
    this.grid = const <double>[0.2, 0.5, 1.0, 2.0, 5.0],
    this.overlay = BuiSmithGrid.impedance,
    this.color,
    this.pointSize = 5.0,
    this.showLines = true,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Smith Chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) resistance;
  final double Function(T row) reactance;
  final double impedance;
  final List<double> grid;
  final BuiSmithGrid overlay;
  final Color? color;
  final double pointSize;
  final bool showLines;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final z0 = impedance > 0.0 ? impedance : 50.0;
    final impSketch = ScienceSketch();
    final admSketch = ScienceSketch();

    if (overlay != BuiSmithGrid.admittance) {
      _appendSmithGrid(impSketch, grid, 1.0);
    }
    if (overlay != BuiSmithGrid.impedance) {
      _appendSmithGrid(admSketch, grid, -1.0);
    }

    final reList = <double>[];
    final imList = <double>[];
    final rRaw = <double>[];
    final xRaw = <double>[];
    final gammaMag = <double>[];

    for (final item in rows) {
      final r = resistance(item);
      final x = reactance(item);
      if (!r.isFinite || !x.isFinite) continue;
      final (re, im) = BuiScienceMath.smithReflection(r / z0, x / z0);
      reList.add(re);
      imList.add(im);
      rRaw.add(r);
      xRaw.add(x);
      gammaMag.add(math.sqrt(re * re + im * im));
    }

    if (reList.isEmpty) {
      return const BuiChartEmptyState();
    }

    const hiddenUnitAxis = BuiAxisConfig(
      min: -1.05,
      max: 1.05,
      placement: BuiAxisPlacement.hidden,
      grid: false,
    );

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${reList.length} impedance points referenced to ${BuiChartFormat.trimmed(z0)} Ω',
      xAxis: hiddenUnitAxis,
      yAxis: hiddenUnitAxis,
      equalAspect: 1.0,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      paintOverlay: (Canvas canvas, BuiCartesianPlotLayout layout) {
        if (overlay == BuiSmithGrid.admittance) return;
        final fontSize =
            8.5 *
            layout.chartTheme.metrics.scale *
            layout.chartTheme.metrics.textScale;
        for (final r in grid) {
          if (!r.isFinite || r <= 0.0 || r > 10.0) continue;
          final (gx, _) = BuiScienceMath.smithReflection(r, 0.0);
          final pt = layout.mapDomain(gx, 0.0);
          if (layout.plotRect.contains(pt)) {
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              BuiChartFormat.trimmed(r),
              Offset(pt.dx + 2.0, pt.dy + 2.0),
              metrics: layout.chartTheme.metrics,
              color: layout.chartTheme.frame.mutedForeground.withValues(
                alpha: 0.75,
              ),
              fontSize: fontSize,
            );
          }
        }
      },
      seriesBuilder: (BuiChartTheme theme) {
        final tint = color ?? theme.colors.series(0);
        return <ScienceXySeries>[
          if (impSketch.xs.isNotEmpty)
            ScienceXySeries(
              name: 'Impedance grid',
              xs: impSketch.xs,
              ys: impSketch.ys,
              color: theme.colors.neutral.withValues(alpha: 0.45),
              show: BuiXyShowMode.lines,
              lineWidth: 1.0,
              hideFrom: BuiHideFrom.hiddenMark,
            ),
          if (admSketch.xs.isNotEmpty)
            ScienceXySeries(
              name: 'Admittance grid',
              xs: admSketch.xs,
              ys: admSketch.ys,
              color: theme.colors.series(1).withValues(alpha: 0.4),
              show: BuiXyShowMode.lines,
              lineWidth: 1.0,
              lineStyle: const BuiLineStyle.dash(<double>[4.0, 3.0]),
              hideFrom: BuiHideFrom.hiddenMark,
            ),
          ScienceXySeries(
            name: 'Impedance',
            xs: reList,
            ys: imList,
            color: tint,
            show: showLines
                ? BuiXyShowMode.pointsAndLines
                : BuiXyShowMode.points,
            pointSize: pointSize,
            lineWidth: 2.0,
            fillOpacity: 0.9,
            tooltipRowsBuilder: (int idx, double re, double im, _) {
              final mag = gammaMag[idx];
              final vswr = mag < 0.999 ? (1.0 + mag) / (1.0 - mag) : double.nan;
              return (
                'Point ${idx + 1}',
                <BuiTooltipRow>[
                  BuiTooltipRow(
                    label: 'Z',
                    value:
                        '${BuiChartFormat.fixed(rRaw[idx], 1)} ${xRaw[idx] >= 0 ? "+" : "−"} j${BuiChartFormat.fixed(xRaw[idx].abs(), 1)} Ω',
                  ),
                  BuiTooltipRow(
                    label: 'Re Γ',
                    value: BuiChartFormat.fixed(re, 3),
                  ),
                  BuiTooltipRow(
                    label: 'Im Γ',
                    value: BuiChartFormat.fixed(im, 3),
                  ),
                  BuiTooltipRow(
                    label: '|Γ|',
                    value: BuiChartFormat.fixed(mag, 3),
                  ),
                  if (vswr.isFinite)
                    BuiTooltipRow(
                      label: 'VSWR',
                      value: '${BuiChartFormat.fixed(vswr, 2)}:1',
                    ),
                ],
              );
            },
          ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildFromRows(data.rows);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildFromRows(data.rows),
    );
  }
}
