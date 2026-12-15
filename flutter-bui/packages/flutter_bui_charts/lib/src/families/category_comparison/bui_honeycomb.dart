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

/// Hexagonal tile status grid (`<HoneyComb>`, chart `#13`).
///
/// Ported from `addons/bui-charts/src/derived/tiles.rs` (`honey_comb` / `arrange_comb`).
/// Packs `N` pointy-top hexagons into offset rows choosing the column count
/// that maximizes cell radius (unless [columns] is fixed), colors cells by
/// [thresholds] over `[min, max]`, dims non-finite values, and shows tooltips
/// and screen-reader semantics for every cell.
class BuiHoneyComb<T> extends StatelessWidget {
  const BuiHoneyComb({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.thresholds,
    this.min = 0.0,
    this.max = 100.0,
    this.decimals,
    this.unit = '',
    this.columns,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'HoneyComb chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final BuiThresholds? thresholds;
  final double min;
  final double max;
  final int? decimals;
  final String unit;
  final int? columns;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes `(columns, radius)` maximizing cell radius within `[width, height]`,
  /// matching `fit()` in `addons/bui-charts/src/derived/tiles.rs`.
  static (int, double) fitGrid(
    int count,
    double width,
    double height, {
    int? fixedColumns,
  }) {
    final safeW = math.max(1.0, width);
    final safeH = math.max(1.0, height);
    final root3 = math.sqrt(3.0);

    double radiusFor(int cols) {
      final rows = (count + cols - 1) ~/ cols;
      final across = rows > 1 ? cols + 0.5 : cols.toDouble();
      return math.min(safeW / (root3 * across), safeH / (1.5 * rows + 0.5));
    }

    if (fixedColumns != null) {
      final clamped = math.max(1, fixedColumns);
      return (clamped, radiusFor(clamped));
    }

    final maxCols = math.max(1, count);
    var bestCols = 1;
    var bestRadius = 0.0;
    for (var cols = 1; cols <= maxCols; cols++) {
      final r = radiusFor(cols);
      if (r > bestRadius) {
        bestCols = cols;
        bestRadius = r;
      }
    }
    return (bestCols, bestRadius);
  }

  String _formatCellValue(double val) {
    if (!val.isFinite) return '–';
    final number = decimals != null
        ? BuiChartFormat.fixed(val, decimals!)
        : BuiChartFormat.trimmed(val);
    return '$number$unit';
  }

  Widget _buildScene(BuildContext context) {
    final rows = data.rows;
    if (rows.isEmpty) {
      return BuiSceneView(
        isEmpty: true,
        semanticLabel: semanticLabel,
        tooltip: tooltip,
        controller: controller,
        layout: (_) => BuiChartScene(),
      );
    }

    final names = <String>[for (final r in rows) name(r)];
    final values = <double>[for (final r in rows) value(r)];
    final range = (min, max);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary: '${rows.length} cells',
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final count = names.length;
        if (count == 0) return scene;

        final scale = frame.ink.metrics.scale;
        final pad = 8.0 * scale;
        final (cols, radius) = fitGrid(
          count,
          frame.width - pad,
          frame.height - pad,
          fixedColumns: columns,
        );
        final numRows = (count + cols - 1) ~/ cols;
        final step = math.sqrt(3.0) * radius;
        final across = numRows > 1 ? cols + 0.5 : cols.toDouble();
        final origin = Offset(
          (frame.width - step * across) * 0.5 + step * 0.5,
          (frame.height - radius * (1.5 * numRows + 0.5)) * 0.5 + radius,
        );

        final activeThresholds =
            thresholds ?? BuiThresholds.fallback(frame.ink.colors);

        for (var i = 0; i < count; i++) {
          final r = i ~/ cols;
          final c = i % cols;
          final center = Offset(
            origin.dx + step * (c + (r.isOdd ? 0.5 : 0.0)),
            origin.dy + 1.5 * radius * r,
          );
          final val = values[i];
          final Color cellColor;
          if (val.isFinite) {
            cellColor =
                activeThresholds.colorFor(val, range) ??
                frame.ink.colors.neutral;
          } else {
            cellColor = frame.ink.colors.neutral.withValues(alpha: 0.4);
          }

          final shown = _formatCellValue(val);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: names[i],
              accent: cellColor,
              rows: <(Color?, String, String)>[(null, 'Value', shown)],
            ),
          );

          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.hexagon(center, math.max(1.0, radius * 0.96)),
              cellColor,
              tip: tip,
            ).outlined(frame.ink.background, 1.0),
          );

          final unscaledRadius = radius / scale;
          final big = (unscaledRadius * 0.34).clamp(9.0, 26.0);
          final small = (unscaledRadius * 0.20).clamp(8.0, 14.0);
          if (unscaledRadius > 22.0 &&
              BuiSceneGeom.textWidth(shown, big, metrics: frame.ink.metrics) <
                  step * 0.9) {
            final fg = (!val.isFinite)
                ? frame.ink.text
                : (BuiChartColorMath.luminance(cellColor) > 0.52
                      ? const Color(0xFF1E1E2E)
                      : const Color(0xFFFFFFFF));
            scene.addLabel(
              shown,
              Offset(center.dx, center.dy - big * scale * 0.65),
              align: TextAlign.center,
              size: big,
              color: fg,
              bold: true,
            );

            var label = names[i];
            final runes = label.runes.toList();
            while (runes.length > 1 &&
                BuiSceneGeom.textWidth(
                      String.fromCharCodes(runes),
                      small,
                      metrics: frame.ink.metrics,
                    ) >
                    step * 0.85) {
              runes.removeLast();
            }
            if (runes.length < names[i].runes.length) {
              label = '${String.fromCharCodes(runes)}…';
            }
            scene.addLabel(
              label,
              Offset(center.dx, center.dy + big * scale * 0.32),
              align: TextAlign.center,
              size: small,
              color: fg.withValues(alpha: 0.86),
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
      return _buildScene(context);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildScene(context),
    );
  }
}
