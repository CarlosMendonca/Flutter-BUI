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

/// Fishbone cause-and-effect diagram (`<Ishikawa>`, chart `#21`).
///
/// Ported from `addons/bui-charts/src/derived/diagram.rs` (`ishikawa` / `arrange_fishbone`).
/// Groups rows by [category] in first-appearance order, places the first half
/// of categories above the central spine and the remainder below, attaches
/// horizontal [cause] ribs along each angled bone, and connects the spine arrow
/// to the [effect] head box on the right.
class BuiIshikawa<T> extends StatelessWidget {
  const BuiIshikawa({
    super.key,
    required this.data,
    required this.effect,
    required this.category,
    required this.cause,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel,
  });

  final BuiDataset<T> data;
  final String effect;
  final String Function(T row) category;
  final String Function(T row) cause;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String? semanticLabel;

  static String _truncateToWidth(
    String text,
    double maxWidthPx,
    double unscaledFontSize,
    BuiSceneInk ink,
  ) {
    if (text.isEmpty || maxWidthPx <= 0.0) return '';
    if (BuiSceneGeom.textWidth(text, unscaledFontSize, metrics: ink.metrics) <=
        maxWidthPx) {
      return text;
    }
    final runes = text.runes.toList();
    while (runes.length > 1 &&
        BuiSceneGeom.textWidth(
              '${String.fromCharCodes(runes)}…',
              unscaledFontSize,
              metrics: ink.metrics,
            ) >
            maxWidthPx) {
      runes.removeLast();
    }
    if (runes.length < text.runes.length) {
      return '${String.fromCharCodes(runes)}…';
    }
    return text;
  }

  Widget _buildScene(BuildContext context) {
    final rows = data.rows;
    final resolvedSemanticLabel =
        semanticLabel ??
        (effect.isEmpty ? 'Ishikawa diagram' : 'Ishikawa: $effect');

    if (rows.isEmpty) {
      return BuiSceneView(
        isEmpty: true,
        semanticLabel: resolvedSemanticLabel,
        tooltip: tooltip,
        controller: controller,
        layout: (_) => BuiChartScene(),
      );
    }

    final categories = <String>[];
    final causesByCategory = <List<String>>[];
    final indexMap = <String, int>{};
    for (final row in rows) {
      final cat = category(row);
      final slot = indexMap.putIfAbsent(cat, () {
        categories.add(cat);
        causesByCategory.add(<String>[]);
        return categories.length - 1;
      });
      causesByCategory[slot].add(cause(row));
    }

    return BuiSceneView(
      semanticLabel: resolvedSemanticLabel,
      semanticSummary: '${categories.length} categories, ${rows.length} causes',
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        if (frame.width < 8.0 || frame.height < 8.0) {
          return scene;
        }

        final scale = frame.ink.metrics.scale;
        const textSz = BuiAxisLabelsLayout.textSize;
        final desiredHead =
            BuiSceneGeom.textWidth(
              effect,
              textSz + 1.0,
              metrics: frame.ink.metrics,
            ) +
            20.0 * scale;
        final maxHead = math.max(24.0, frame.width * 0.34);
        final minHead = math.min(80.0 * scale, maxHead);
        final head = desiredHead.clamp(minHead, maxHead);

        final spineY = frame.height * 0.5;
        final startX = math.min(12.0 * scale, frame.width * 0.1);
        final endX = math.max(startX + 12.0, frame.width - head - 8.0 * scale);
        final mutedInk = frame.ink.muted;

        // Central spine + arrowhead.
        scene.shapes.add(
          BuiSceneShape.line(
            <Offset>[Offset(startX, spineY), Offset(endX, spineY)],
            mutedInk,
            2.5,
          ),
        );
        final arrowH = 7.0 * scale;
        final arrowW = 10.0 * scale;
        scene.shapes.add(
          BuiSceneShape.filled(<Offset>[
            Offset(endX, spineY - arrowH),
            Offset(endX + arrowW, spineY),
            Offset(endX, spineY + arrowH),
          ], mutedInk),
        );

        // Effect box at the head of the fish.
        final boxLeft = endX + 12.0 * scale;
        final boxWidth = math.max(12.0, head - 6.0 * scale);
        final boxHeight = textSz * 2.4 * scale;
        final headColor = frame.ink.colors.series(0);
        final effectTip = scene.addNote(
          BuiSceneNote.simple(
            title: effect,
            accent: headColor,
            rows: <(Color?, String, String)>[
              (null, 'Categories', '${categories.length}'),
              (null, 'Causes', '${rows.length}'),
            ],
          ),
        );
        scene.shapes.add(
          BuiSceneShape.filled(
            BuiSceneGeom.rect(
              boxLeft,
              spineY - boxHeight * 0.5,
              boxWidth,
              boxHeight,
            ),
            headColor,
            tip: effectTip,
          ).outlined(frame.ink.background, 1.0),
        );

        final headTextColor = BuiChartColorMath.luminance(headColor) > 0.52
            ? const Color(0xFF1E1E2E)
            : const Color(0xFFFFFFFF);
        final fittedEffect = _truncateToWidth(
          effect,
          boxWidth - 8.0 * scale,
          textSz + 1.0,
          frame.ink,
        );
        if (fittedEffect.isNotEmpty) {
          scene.addLabel(
            fittedEffect,
            Offset(
              boxLeft + boxWidth * 0.5,
              spineY - (textSz + 1.0) * scale * 0.62,
            ),
            align: TextAlign.center,
            size: textSz + 1.0,
            color: headTextColor,
            bold: true,
          );
        }

        final count = categories.length;
        if (count == 0) return scene;
        final upper = (count + 1) ~/ 2;
        final slots = math.max(1, upper);
        final usableSpine = math.max(12.0, endX - startX - 20.0 * scale);
        final gap = usableSpine / slots;
        final reach = math.max(
          math.min(20.0 * scale, spineY * 0.7),
          spineY - 28.0 * scale,
        );

        for (var i = 0; i < count; i++) {
          final above = i < upper;
          final slot = above ? i : (i - upper);
          final footX = startX + 20.0 * scale + gap * (slot + 1) - 10.0 * scale;
          final sign = above ? -1.0 : 1.0;
          final topPt = Offset(footX - reach * 0.55, spineY + sign * reach);
          final color = frame.ink.colors.series(i);
          final causes = causesByCategory[i];

          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: categories[i],
              accent: color,
              rows: <(Color?, String, String)>[
                for (final c in causes) (color, c, ''),
              ],
            ),
          );

          scene.shapes.add(
            BuiSceneShape.line(
              <Offset>[topPt, Offset(footX, spineY)],
              color,
              2.0,
              tip: tip,
            ).loose(6.0 * scale),
          );

          final titleY = above
              ? topPt.dy - (textSz + 4.0) * scale
              : topPt.dy + 4.0 * scale;
          final fittedCategory = _truncateToWidth(
            categories[i],
            math.max(24.0 * scale, gap - 6.0 * scale),
            textSz,
            frame.ink,
          );
          if (fittedCategory.isNotEmpty) {
            scene.addLabel(
              fittedCategory,
              Offset(topPt.dx, titleY),
              align: TextAlign.center,
              size: textSz,
              color: color,
              bold: true,
            );
          }

          final room = math.max(40.0 * scale, gap * 0.9);
          for (var cIdx = 0; cIdx < causes.length; cIdx++) {
            final causeStr = causes[cIdx];
            final t = (cIdx + 1) / (causes.length + 1);
            final along = Offset(
              topPt.dx + (footX - topPt.dx) * (1.0 - t),
              topPt.dy + (spineY - topPt.dy) * (1.0 - t),
            );
            final rawLen =
                BuiSceneGeom.textWidth(
                  causeStr,
                  textSz,
                  metrics: frame.ink.metrics,
                ) +
                8.0 * scale;
            final ribLen = math.min(
              room,
              math.min(rawLen, math.max(12.0, along.dx - 4.0 * scale)),
            );

            scene.shapes.add(
              BuiSceneShape.line(
                <Offset>[Offset(along.dx - ribLen, along.dy), along],
                mutedInk.withValues(alpha: 0.6),
                1.0,
                tip: tip,
              ).loose(5.0 * scale),
            );

            final label = _truncateToWidth(
              causeStr,
              ribLen - 4.0 * scale,
              textSz,
              frame.ink,
            );
            if (label.isNotEmpty) {
              scene.addLabel(
                label,
                Offset(
                  along.dx - 4.0 * scale,
                  along.dy - (textSz + 2.0) * scale,
                ),
                align: TextAlign.right,
                size: textSz,
                color: frame.ink.text,
              );
            }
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
