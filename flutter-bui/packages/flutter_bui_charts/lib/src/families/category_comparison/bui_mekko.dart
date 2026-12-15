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
import 'category_legend_layout.dart';

/// Variable-width 100% stacked Marimekko chart (`<Mekko>`, chart `#32`).
///
/// Ported from `addons/bui-charts/src/derived/tiles.rs` (`mekko` / `arrange_mekko`).
/// Column width encodes each category's share of the grand total; block height
/// encodes each segment's share of that column; block area encodes share of the
/// overall market/total. Hiding a segment via the interactive legend rescales
/// both column widths and segment heights dynamically.
class BuiMekko<T> extends StatelessWidget {
  const BuiMekko({
    super.key,
    required this.data,
    required this.segments,
    required this.name,
    required this.value,
    this.showValues = true,
    this.gap = 2.0,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Mekko chart',
  });

  final BuiDataset<T> data;
  final List<String> segments;
  final String Function(T row) name;
  final double Function(T row, int segmentIndex) value;
  final bool showValues;
  final double gap;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  static String _formatShare(double fraction) =>
      '${BuiChartFormat.fixed(fraction * 100.0, 1)}%';

  Widget _buildScene(BuildContext context) {
    final rows = data.rows;
    if (rows.isEmpty || segments.isEmpty) {
      return BuiSceneView(
        isEmpty: true,
        semanticLabel: semanticLabel,
        tooltip: tooltip,
        controller: controller,
        layout: (_) => BuiChartScene(),
      );
    }

    final colNames = <String>[for (final r in rows) name(r)];
    final segCount = segments.length;
    final matrix = <double>[
      for (final r in rows)
        for (var s = 0; s < segCount; s++)
          () {
            final v = value(r, s);
            return (v.isFinite && v > 0.0) ? v : 0.0;
          }(),
    ];

    double cellAt(int col, int seg) => matrix[col * segCount + seg];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          BuiSceneView(
            semanticLabel: semanticLabel,
            semanticSummary: '${colNames.length} columns, $segCount segments',
            groups: segments,
            legend: resolveRightLegendWidth(
              context,
              legend ?? const BuiLegendConfig.list(),
              constraints,
            ),
            tooltip: tooltip,
            controller: controller,
            layout: (BuiSceneFrame frame) {
              final scene = BuiChartScene();
              final scale = frame.ink.metrics.scale;
              const textSz = BuiAxisLabelsLayout.textSize;

              final left = 42.0 * scale;
              final bottom = 34.0 * scale;
              final top = 8.0 * scale;
              final right = 8.0 * scale;
              final plotW = math.max(1.0, frame.width - left - right);
              final plotH = math.max(1.0, frame.height - top - bottom);

              final shown = <int>[
                for (var s = 0; s < segCount; s++)
                  if (!frame.hidden.contains(s)) s,
              ];
              final colTotals = <double>[
                for (var c = 0; c < colNames.length; c++)
                  shown.fold<double>(
                    0.0,
                    (double acc, int s) => acc + cellAt(c, s),
                  ),
              ];
              final grandTotal = colTotals.fold<double>(
                0.0,
                (double a, double b) => a + b,
              );

              // 0% .. 100% horizontal gridlines & labels.
              for (var step = 0; step <= 4; step++) {
                final y = top + plotH * (1.0 - step / 4.0);
                scene.shapes.add(
                  BuiSceneShape.line(
                    <Offset>[Offset(left, y), Offset(left + plotW, y)],
                    frame.ink.rule,
                    1.0,
                  ),
                );
                scene.addLabel(
                  '${step * 25}%',
                  Offset(left - 6.0 * scale, y - textSz * scale * 0.55),
                  align: TextAlign.right,
                  size: textSz,
                  color: frame.ink.muted,
                );
              }

              if (grandTotal <= 0.0) {
                return scene;
              }

              final scaledGap = math.max(0.0, gap) * scale;
              final usableW = math.max(
                1.0,
                plotW - scaledGap * math.max(0, colNames.length - 1),
              );

              var x = left;
              for (var c = 0; c < colNames.length; c++) {
                final colTotal = colTotals[c];
                final span = (colTotal / grandTotal) * usableW;
                var y = top + plotH;

                if (colTotal > 0.0) {
                  for (final s in shown) {
                    final val = cellAt(c, s);
                    if (val <= 0.0) continue;
                    final tall = (val / colTotal) * plotH;
                    y -= tall;

                    final segColor = frame.ink.colors.series(s);
                    final colShare = _formatShare(val / colTotal);
                    final totShare = _formatShare(val / grandTotal);
                    final tip = scene.addNote(
                      BuiSceneNote.simple(
                        title: '${colNames[c]} · ${segments[s]}',
                        accent: segColor,
                        rows: <(Color?, String, String)>[
                          (null, 'Value', BuiChartFormat.trimmed(val)),
                          (null, 'Share of column', colShare),
                          (null, 'Share of total', totShare),
                        ],
                      ),
                    );

                    scene.shapes.add(
                      BuiSceneShape.filled(
                        BuiSceneGeom.rect(x, y, span, tall),
                        segColor,
                        tip: tip,
                      ).outlined(frame.ink.background, 1.0),
                    );

                    if (showValues &&
                        span >
                            BuiSceneGeom.textWidth(
                                  colShare,
                                  textSz,
                                  metrics: frame.ink.metrics,
                                ) +
                                6.0 * scale &&
                        tall > (textSz + 4.0) * scale) {
                      final textColor =
                          BuiChartColorMath.luminance(segColor) > 0.52
                          ? const Color(0xFF1E1E2E)
                          : const Color(0xFFFFFFFF);
                      scene.addLabel(
                        colShare,
                        Offset(
                          x + span * 0.5,
                          y + tall * 0.5 - textSz * scale * 0.58,
                        ),
                        align: TextAlign.center,
                        size: textSz,
                        color: textColor,
                      );
                    }
                  }
                }

                final belowY = top + plotH + 4.0 * scale;
                if (span >
                    BuiSceneGeom.textWidth(
                      colNames[c],
                      textSz,
                      metrics: frame.ink.metrics,
                    )) {
                  scene.addLabel(
                    colNames[c],
                    Offset(x + span * 0.5, belowY),
                    align: TextAlign.center,
                    size: textSz,
                    color: frame.ink.text,
                  );
                }
                final partShare = _formatShare(colTotal / grandTotal);
                if (span >
                    BuiSceneGeom.textWidth(
                      partShare,
                      textSz,
                      metrics: frame.ink.metrics,
                    )) {
                  scene.addLabel(
                    partShare,
                    Offset(x + span * 0.5, belowY + (textSz + 2.0) * scale),
                    align: TextAlign.center,
                    size: textSz,
                    color: frame.ink.muted,
                  );
                }

                x += span + scaledGap;
              }
              return scene;
            },
          ),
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
