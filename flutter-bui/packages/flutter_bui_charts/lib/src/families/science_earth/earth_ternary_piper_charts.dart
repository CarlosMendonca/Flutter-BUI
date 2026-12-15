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

const double _kSin60 = 0.8660254037844386;

List<String> _resolveCornerNames(List<String>? corners, List<String> fallback) {
  return <String>[
    for (var i = 0; i < 3; i++)
      (corners != null && i < corners.length && corners[i].isNotEmpty)
          ? corners[i]
          : fallback[i],
  ];
}

BuiLegendConfig? _normalizeRightLegend(BuiLegendConfig? legend) {
  if (legend == null || !legend.isOnRight || legend.width != null) {
    return legend;
  }
  return BuiLegendConfig(
    mode: legend.mode,
    placement: legend.placement,
    calcs: legend.calcs,
    sortBy: legend.sortBy,
    sortDesc: legend.sortDesc,
    width: 136.0,
    limit: legend.limit,
    wrap: legend.wrap,
  );
}

String _formatShare(double value, double total) {
  if (total > 0.0 && value.isFinite && total.isFinite) {
    return '${BuiChartFormat.fixed((value / total) * 100.0, 1)}%';
  }
  return '–';
}

/// Equilateral barycentric triangle geometry (`Triangle` in `src/derived/ternary.rs`).
@immutable
class BuiBarycentricTriangle {
  /// Creates an equilateral barycentric triangle anchored at bottom-left
  /// [origin] with edge length [side].
  const BuiBarycentricTriangle({required this.origin, required this.side});

  /// Fits the largest centered equilateral triangle inside [area].
  factory BuiBarycentricTriangle.fit(BuiSceneArea area) {
    final side = math.min(area.width, area.height / _kSin60);
    return BuiBarycentricTriangle(
      origin: Offset(
        area.left + (area.width - side) * 0.5,
        area.bottom - (area.height - side * _kSin60) * 0.5,
      ),
      side: side,
    );
  }

  /// Bottom-left corner (`A` vertex) in 2D scene coordinates.
  final Offset origin;

  /// Length of each equilateral side in logical pixels.
  final double side;

  /// Projects `(a, b, c)` into 2D scene coordinates (`A` bottom-left,
  /// `B` bottom-right, `C` top).
  Offset at(double a, double b, double c) {
    final total = a + b + c;
    final bHat = (total > 0.0 && total.isFinite) ? (b / total) : 0.0;
    final cHat = (total > 0.0 && total.isFinite) ? (c / total) : 0.0;
    return Offset(
      origin.dx + (0.5 * cHat + bHat) * side,
      origin.dy - (cHat * _kSin60) * side,
    );
  }

  /// The three triangle vertices `[A, B, C]` in scene coordinates.
  List<Offset> get corners => <Offset>[
    at(1.0, 0.0, 0.0),
    at(0.0, 1.0, 0.0),
    at(0.0, 0.0, 1.0),
  ];

  /// Draws the triangle outline, [divisions] interior gridlines, percentage
  /// ticks, and corner [names] into [scene] using [ink].
  void draw(
    BuiChartScene scene, {
    required int divisions,
    required List<String> names,
    required BuiSceneInk ink,
  }) {
    final steps = math.max(1, divisions);
    const smallSize = BuiAxisLabelsLayout.textSize - 2.0;

    for (var step = 1; step < steps; step++) {
      final t = step / steps;
      for (final edge in <(Offset, Offset)>[
        (at(t, 1.0 - t, 0.0), at(t, 0.0, 1.0 - t)),
        (at(1.0 - t, t, 0.0), at(0.0, t, 1.0 - t)),
        (at(1.0 - t, 0.0, t), at(0.0, 1.0 - t, t)),
      ]) {
        scene.shapes.add(
          BuiSceneShape.line(<Offset>[edge.$1, edge.$2], ink.rule, 1.0),
        );
      }

      final shareLabel = '${(t * 100.0).round()}';
      final along = at(1.0 - t, t, 0.0);
      scene.addLabel(
        shareLabel,
        Offset(along.dx, along.dy + 3.0),
        align: TextAlign.center,
        size: smallSize,
        color: ink.muted,
      );
      final right = at(0.0, 1.0 - t, t);
      scene.addLabel(
        shareLabel,
        Offset(right.dx + 4.0, right.dy - smallSize * 0.5),
        size: smallSize,
        color: ink.muted,
      );
      final left = at(1.0 - t, 0.0, t);
      scene.addLabel(
        shareLabel,
        Offset(left.dx - 4.0, left.dy - smallSize * 0.5),
        align: TextAlign.right,
        size: smallSize,
        color: ink.muted,
      );
    }

    final verts = corners;
    scene.shapes.add(
      BuiSceneShape.line(
        <Offset>[verts[0], verts[1], verts[2], verts[0]],
        ink.muted,
        1.5,
      ),
    );
    scene
      ..addLabel(
        names[0],
        Offset(
          verts[0].dx - 4.0,
          verts[0].dy + BuiAxisLabelsLayout.textSize + 2.0,
        ),
        color: ink.text,
        bold: true,
      )
      ..addLabel(
        names[1],
        Offset(
          verts[1].dx + 4.0,
          verts[1].dy + BuiAxisLabelsLayout.textSize + 2.0,
        ),
        align: TextAlign.right,
        color: ink.text,
        bold: true,
      )
      ..addLabel(
        names[2],
        Offset(verts[2].dx, verts[2].dy - BuiAxisLabelsLayout.textSize - 6.0),
        align: TextAlign.center,
        color: ink.text,
        bold: true,
      );
  }
}

/// Chart `#75` (`ternary`): Equilateral barycentric scatter plot of
/// three-part compositions normalized to `a + b + c = 1`.
class BuiTernary<T> extends StatelessWidget {
  const BuiTernary({
    super.key,
    required this.data,
    required this.a,
    required this.b,
    required this.c,
    this.name,
    this.group,
    this.corners = const <String>['A', 'B', 'C'],
    this.divisions = 10,
    this.pointSize = 5.0,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheelAndDrag,
    this.controller,
    this.semanticLabel = 'Ternary',
  });

  final BuiDataset<T> data;
  final double Function(T row) a;
  final double Function(T row) b;
  final double Function(T row) c;
  final String Function(T row)? name;
  final String Function(T row)? group;
  final List<String> corners;
  final int divisions;
  final double pointSize;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final cornerNames = _resolveCornerNames(corners, const <String>[
      'A',
      'B',
      'C',
    ]);
    final groupNames = <String>[];
    final members = <int>[];
    final parts = <(double, double, double)>[];
    final labels = <String>[];

    for (var i = 0; i < rows.length; i++) {
      final item = rows[i];
      parts.add((a(item), b(item), c(item)));
      labels.add(name != null ? name!(item) : 'Point ${i + 1}');
      if (group == null) {
        members.add(0);
      } else {
        final g = group!(item);
        var gIdx = groupNames.indexOf(g);
        if (gIdx < 0) {
          gIdx = groupNames.length;
          groupNames.add(g);
        }
        members.add(gIdx);
      }
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${rows.length} compositions across (${cornerNames.join(", ")})',
      groups: groupNames,
      legend: _normalizeRightLegend(legend),
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, const (
          40.0,
          28.0,
          40.0,
          24.0,
        ));
        final triangle = BuiBarycentricTriangle.fit(area)
          ..draw(
            scene,
            divisions: divisions,
            names: cornerNames,
            ink: frame.ink,
          );

        for (var i = 0; i < parts.length; i++) {
          final grp = members[i];
          if (group != null && frame.hidden.contains(grp)) continue;
          final (pa, pb, pc) = parts[i];
          final total = pa + pb + pc;
          if (!total.isFinite) continue;
          final color = frame.ink.colors.series(grp);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: labels[i],
              accent: color,
              rows: <(Color?, String, String)>[
                (null, cornerNames[0], _formatShare(pa, total)),
                (null, cornerNames[1], _formatShare(pb, total)),
                (null, cornerNames[2], _formatShare(pc, total)),
              ],
            ),
          );
          final pos = triangle.at(pa, pb, pc);
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.ellipse(pos, (pointSize, pointSize), 16),
              color.withValues(alpha: 0.7),
              tip: tip,
            ).outlined(color, 1.0),
          );
        }
        return scene;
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

/// Chart `#76` (`ternary-contour`): Subdivided barycentric response-surface mesh
/// shaded by [BuiHeatmapScheme] with marching-triangles contour isolines and a
/// vertical colorbar.
class BuiTernaryContour extends StatelessWidget {
  const BuiTernaryContour({
    super.key,
    required this.field,
    this.corners = const <String>['A', 'B', 'C'],
    this.resolution = 30,
    this.levels = 8,
    this.scheme = BuiHeatmapScheme.viridis,
    this.mesh = false,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.off,
    this.controller,
    this.semanticLabel = 'Ternary Contour',
  });

  final double Function(double a, double b, double c) field;
  final List<String> corners;
  final int resolution;
  final int levels;
  final BuiHeatmapScheme scheme;
  final bool mesh;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cornerNames = _resolveCornerNames(corners, const <String>[
      'A',
      'B',
      'C',
    ]);
    final steps = resolution.clamp(2, 200);
    final stride = steps + 1;
    final values = List<double>.filled(stride * stride, double.nan);
    var low = double.infinity;
    var high = double.negativeInfinity;

    for (var i = 0; i <= steps; i++) {
      for (var j = 0; j <= steps - i; j++) {
        final bShare = j / steps;
        final cShare = i / steps;
        final aShare = math.max(0.0, 1.0 - bShare - cShare);
        final v = field(aShare, bShare, cShare);
        values[i * stride + j] = v;
        if (v.isFinite) {
          if (v < low) low = v;
          if (v > high) high = v;
        }
      }
    }

    final range = (low <= high) ? (low, high) : const (0.0, 1.0);
    final span = math.max(1e-12, range.$2 - range.$1);
    final levelCount = math.max(0, levels);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '$steps-step ternary surface (${BuiChartFormat.trimmed(range.$1)}..${BuiChartFormat.trimmed(range.$2)})',
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final isDark = frame.chartTheme.isDark;
        final area = BuiSceneArea.inset(frame.width, frame.height, const (
          40.0,
          28.0,
          80.0,
          24.0,
        ));
        final triangle = BuiBarycentricTriangle.fit(area);

        (Offset, double) vertexAt(int r, int c) {
          final bShare = c / steps;
          final cShare = r / steps;
          return (
            triangle.at(1.0 - bShare - cShare, bShare, cShare),
            values[r * stride + c],
          );
        }

        final cells =
            <((Offset, double), (Offset, double), (Offset, double))>[];
        for (var i = 0; i < steps; i++) {
          for (var j = 0; j < steps - i; j++) {
            cells.add((vertexAt(i, j), vertexAt(i, j + 1), vertexAt(i + 1, j)));
            if (j + 1 < steps - i) {
              cells.add((
                vertexAt(i, j + 1),
                vertexAt(i + 1, j + 1),
                vertexAt(i + 1, j),
              ));
            }
          }
        }

        for (final cell in cells) {
          final meanVal = (cell.$1.$2 + cell.$2.$2 + cell.$3.$2) / 3.0;
          if (!meanVal.isFinite) continue;
          final t = ((meanVal - range.$1) / span).clamp(0.0, 1.0);
          final cellColor = scheme.sample(t, dark: isDark);
          final tip = scene.addNote(
            BuiSceneNote(
              title: BuiChartFormat.trimmed(meanVal),
              accent: cellColor,
            ),
          );
          final baseShape = BuiSceneShape.filled(
            <Offset>[cell.$1.$1, cell.$2.$1, cell.$3.$1],
            cellColor,
            tip: tip,
          );
          scene.shapes.add(
            mesh
                ? baseShape.outlined(
                    frame.ink.background.withValues(alpha: 0.4),
                    0.5,
                  )
                : baseShape.outlined(cellColor, 0.5),
          );
        }

        for (var lvl = 1; lvl <= levelCount; lvl++) {
          final isoVal = range.$1 + span * (lvl / (levelCount + 1));
          for (final cell in cells) {
            final hits = <Offset>[];
            final h0 = BuiScienceMath.ternaryIsoCrossing(
              isoVal,
              cell.$1,
              cell.$2,
            );
            if (h0 != null) hits.add(h0);
            final h1 = BuiScienceMath.ternaryIsoCrossing(
              isoVal,
              cell.$2,
              cell.$3,
            );
            if (h1 != null) hits.add(h1);
            final h2 = BuiScienceMath.ternaryIsoCrossing(
              isoVal,
              cell.$3,
              cell.$1,
            );
            if (h2 != null) hits.add(h2);
            if (hits.length == 2) {
              scene.shapes.add(
                BuiSceneShape.line(
                  hits,
                  frame.ink.text.withValues(alpha: 0.55),
                  1.0,
                ),
              );
            }
          }
        }

        triangle.draw(scene, divisions: 10, names: cornerNames, ink: frame.ink);

        final barLeft = math.max(0.0, frame.width - 56.0);
        if (frame.height > 68.0) {
          scene.addScaleBar(
            (double t) => scheme.sample(t, dark: isDark),
            range,
            BuiSceneArea(
              left: barLeft,
              top: 32.0,
              right: barLeft + 12.0,
              bottom: frame.height - 32.0,
            ),
            frame.ink,
          );
        }
        return scene;
      },
    );
  }
}

/// Chart `#77` (`piper`): Trilinear hydrogeochemical Piper diagram combining a
/// left cation triangle (`Ca²⁺`, `Mg²⁺`, `Na⁺+K⁺`), a right anion triangle
/// (`HCO₃⁻`, `SO₄²⁻`, `Cl⁻`), and an upper hydrochemical facies diamond.
class BuiPiper<T> extends StatelessWidget {
  const BuiPiper({
    super.key,
    required this.data,
    required this.calcium,
    required this.magnesium,
    required this.sodium,
    required this.bicarbonate,
    required this.sulfate,
    required this.chloride,
    this.name,
    this.group,
    this.pointSize = 5.0,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheelAndDrag,
    this.controller,
    this.semanticLabel = 'Piper',
  });

  final BuiDataset<T> data;
  final double Function(T row) calcium;
  final double Function(T row) magnesium;
  final double Function(T row) sodium;
  final double Function(T row) bicarbonate;
  final double Function(T row) sulfate;
  final double Function(T row) chloride;
  final String Function(T row)? name;
  final String Function(T row)? group;
  final double pointSize;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final groupNames = <String>[];
    final members = <int>[];
    final samples = <List<double>>[];
    final labels = <String>[];

    for (var i = 0; i < rows.length; i++) {
      final item = rows[i];
      samples.add(<double>[
        calcium(item),
        magnesium(item),
        sodium(item),
        bicarbonate(item),
        sulfate(item),
        chloride(item),
      ]);
      labels.add(name != null ? name!(item) : 'Sample ${i + 1}');
      if (group == null) {
        members.add(0);
      } else {
        final g = group!(item);
        var gIdx = groupNames.indexOf(g);
        if (gIdx < 0) {
          gIdx = groupNames.length;
          groupNames.add(g);
        }
        members.add(gIdx);
      }
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${rows.length} water samples in Piper trilinear diagram',
      groups: groupNames,
      legend: _normalizeRightLegend(legend),
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        const gap = 0.22;
        final area = BuiSceneArea.inset(frame.width, frame.height, const (
          44.0,
          24.0,
          44.0,
          24.0,
        ));
        const heightUnits = gap * _kSin60 + 2.0 * _kSin60;
        final side = math.min(
          area.width / (2.0 + gap),
          area.height / heightUnits,
        );
        final left = area.left + (area.width - side * (2.0 + gap)) * 0.5;
        final base = area.bottom - (area.height - side * heightUnits) * 0.5;

        final cations = BuiBarycentricTriangle(
          origin: Offset(left, base),
          side: side,
        );
        final anions = BuiBarycentricTriangle(
          origin: Offset(left + side * (1.0 + gap), base),
          side: side,
        );
        final diamondBottom = Offset(
          left + side * (1.0 + gap * 0.5),
          base - side * gap * _kSin60,
        );

        Offset diamondAt(double sodiumFrac, double strongAcidFrac) {
          return Offset(
            diamondBottom.dx + (sodiumFrac - strongAcidFrac) * 0.5 * side,
            diamondBottom.dy - (sodiumFrac + strongAcidFrac) * _kSin60 * side,
          );
        }

        cations.draw(
          scene,
          divisions: 5,
          names: const <String>['Ca²⁺', 'Na⁺+K⁺', 'Mg²⁺'],
          ink: frame.ink,
        );
        anions.draw(
          scene,
          divisions: 5,
          names: const <String>['HCO₃⁻', 'Cl⁻', 'SO₄²⁻'],
          ink: frame.ink,
        );

        for (var step = 1; step < 5; step++) {
          final t = step / 5.0;
          scene.shapes
            ..add(
              BuiSceneShape.line(
                <Offset>[diamondAt(t, 0.0), diamondAt(t, 1.0)],
                frame.ink.rule,
                1.0,
              ),
            )
            ..add(
              BuiSceneShape.line(
                <Offset>[diamondAt(0.0, t), diamondAt(1.0, t)],
                frame.ink.rule,
                1.0,
              ),
            );
        }

        scene.shapes.add(
          BuiSceneShape.line(
            <Offset>[
              diamondAt(0.0, 0.0),
              diamondAt(1.0, 0.0),
              diamondAt(1.0, 1.0),
              diamondAt(0.0, 1.0),
              diamondAt(0.0, 0.0),
            ],
            frame.ink.muted,
            1.5,
          ),
        );

        final leftDiamondLbl = diamondAt(0.5, 1.0);
        final rightDiamondLbl = diamondAt(1.0, 0.5);
        scene
          ..addLabel(
            'SO₄²⁻+Cl⁻',
            Offset(
              leftDiamondLbl.dx - 10.0,
              leftDiamondLbl.dy - BuiAxisLabelsLayout.textSize,
            ),
            align: TextAlign.right,
            color: frame.ink.text,
          )
          ..addLabel(
            'Na⁺+K⁺',
            Offset(
              rightDiamondLbl.dx + 10.0,
              rightDiamondLbl.dy - BuiAxisLabelsLayout.textSize,
            ),
            color: frame.ink.text,
          );

        for (var i = 0; i < samples.length; i++) {
          final grp = members[i];
          if (group != null && frame.hidden.contains(grp)) continue;
          final s = samples[i];
          final (ca, mg, na, hco3, so4, cl) = (
            s[0],
            s[1],
            s[2],
            s[3],
            s[4],
            s[5],
          );
          final posCharge = ca + mg + na;
          final negCharge = hco3 + so4 + cl;
          if (!(posCharge > 0.0 &&
              negCharge > 0.0 &&
              posCharge.isFinite &&
              negCharge.isFinite)) {
            continue;
          }
          final color = frame.ink.colors.series(grp);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: labels[i],
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Ca²⁺', _formatShare(ca, posCharge)),
                (null, 'Mg²⁺', _formatShare(mg, posCharge)),
                (null, 'Na⁺+K⁺', _formatShare(na, posCharge)),
                (null, 'HCO₃⁻', _formatShare(hco3, negCharge)),
                (null, 'SO₄²⁻', _formatShare(so4, negCharge)),
                (null, 'Cl⁻', _formatShare(cl, negCharge)),
              ],
            ),
          );

          for (final pos in <Offset>[
            cations.at(ca, na, mg),
            anions.at(hco3, cl, so4),
            diamondAt(na / posCharge, (so4 + cl) / negCharge),
          ]) {
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.ellipse(pos, (pointSize, pointSize), 16),
                color.withValues(alpha: 0.75),
                tip: tip,
              ).outlined(color, 1.0),
            );
          }
        }
        return scene;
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
