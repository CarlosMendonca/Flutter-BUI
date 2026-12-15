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

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../layout/bui_weight.dart';

/// Blender spacing / divider element (`factor * unit` extent), optionally
/// drawing a subtle `1px` `theme.panelOutline` rule when `line == true`.
class BuiSeparator extends StatelessWidget with BuiLayoutWeightHint {
  const BuiSeparator({
    super.key,
    this.factor = 0.5,
    this.line = false,
    this.vertical = false,
  });

  final double factor;
  final bool line;

  /// When `true`, renders a vertical divider bar inside horizontal rows/headers;
  /// when `false` (default), renders vertical spacing / a horizontal divider rule.
  final bool vertical;

  @override
  double? get defaultRowWeight => vertical ? 0.0 : null;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final extent = math.max(
      line ? metrics.px * 2.0 : 0.0,
      (factor.isFinite ? math.max(0.0, factor) : 0.5) * metrics.unitDouble,
    );

    if (!line) {
      return vertical
          ? SizedBox(width: extent, height: metrics.unitDouble)
          : SizedBox(width: double.infinity, height: extent);
    }

    final lineColor = theme.panelOutline.a > 0
        ? theme.panelOutline
        : theme.text.withValues(alpha: 0.16);

    if (vertical) {
      return SizedBox(
        width: extent,
        height: metrics.unitDouble,
        child: CustomPaint(
          painter: _BuiSeparatorLinePainter(
            color: lineColor,
            metrics: metrics,
            vertical: true,
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: extent,
      child: CustomPaint(
        painter: _BuiSeparatorLinePainter(
          color: lineColor,
          metrics: metrics,
          vertical: false,
        ),
      ),
    );
  }
}

class _BuiSeparatorLinePainter extends CustomPainter {
  const _BuiSeparatorLinePainter({
    required this.color,
    required this.metrics,
    required this.vertical,
  });

  final Color color;
  final BuiMetrics metrics;
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = metrics.px;

    if (vertical) {
      final cx = (size.width * 0.5).roundToDouble() + metrics.px * 0.5;
      final inset = math.min(size.height * 0.15, 3.0 * metrics.scale);
      canvas.drawLine(
        Offset(cx, inset),
        Offset(cx, math.max(inset, size.height - inset)),
        paint,
      );
    } else {
      final cy = (size.height * 0.5).roundToDouble() + metrics.px * 0.5;
      canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
    }
  }

  @override
  bool shouldRepaint(_BuiSeparatorLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.metrics != metrics ||
      oldDelegate.vertical != vertical;
}
