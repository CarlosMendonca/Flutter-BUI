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
import '../painting/bui_corners.dart';
import '../theme/bui_theme_data.dart';

/// Blender image/value histogram scope (`BK_histogram` in `kit_color.c`).
///
/// Supports `channels == 1` (luma white) and `channels == 3` (interleaved RGB
/// `[r0, g0, b0, r1, g1, b1, ...]` rendered with additive `BlendMode.plus`
/// overlap), `4×4` scope grid lines, `0.35` alpha area fill, and `0.90` alpha
/// anti-aliased polyline.
class BuiHistogram extends StatelessWidget {
  const BuiHistogram({
    super.key,
    required this.bins,
    this.channels = 1,
    this.heightUnits = 5.0,
  });

  final List<double> bins;
  final int channels;
  final double heightUnits;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final effChannels = channels >= 3 ? 3 : 1;
    final sampleCount = bins.length ~/ effChannels;
    final height = math.max(
      2.0 * metrics.unit,
      (heightUnits * metrics.unit).roundToDouble(),
    );

    return Semantics(
      label: effChannels == 3
          ? 'RGB Histogram ($sampleCount bins)'
          : 'Luma Histogram ($sampleCount bins)',
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 6.0 * metrics.unit,
          minHeight: height,
          maxHeight: height,
        ),
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _BuiHistogramPainter(
            bins: bins,
            channels: effChannels,
            theme: theme,
            metrics: metrics,
          ),
        ),
      ),
    );
  }
}

class _BuiHistogramPainter extends CustomPainter {
  const _BuiHistogramPainter({
    required this.bins,
    required this.channels,
    required this.theme,
    required this.metrics,
  });

  final List<double> bins;
  final int channels;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  static const Color _lumaColor = Color(0xFFE6E6E6);
  static const List<Color> _rgbColors = <Color>[
    Color(0xFFF25959),
    Color(0xFF66D966),
    Color(0xFF738CFF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rad = theme.box.roundness * metrics.unit;
    final rrect = BuiCorners.toRRect(rect, BuiCorners.all, rad);

    // Recessed scope backdrop (`theme.curve.inner` / dark scope background).
    canvas.drawRRect(rrect, Paint()..color = theme.curve.inner);

    canvas.save();
    canvas.clipRRect(rrect.deflate(metrics.px));

    // 4x4 scope grid lines
    final gridPaint = Paint()
      ..color = theme.curve.outlineSelected.withValues(alpha: 0.14)
      ..strokeWidth = metrics.px;
    for (var k = 1; k < 4; k++) {
      final x = (size.width * k / 4.0).roundToDouble();
      final y = (size.height * k / 4.0).roundToDouble();
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final binCount = bins.length ~/ channels;
    if (binCount >= 2) {
      // Auto-scale raw count histograms (> 1.0) while preserving normalized [0, 1] bins.
      var maxVal = 1.0;
      for (final b in bins) {
        if (b.isFinite && b > maxVal) {
          maxVal = b;
        }
      }

      if (channels == 3) {
        canvas.saveLayer(rect, Paint());
      }

      final blend = channels == 3 ? BlendMode.plus : BlendMode.srcOver;

      for (var ch = 0; ch < channels; ch++) {
        final baseCol = channels == 3 ? _rgbColors[ch] : _lumaColor;
        final areaPath = Path()..moveTo(0, size.height);
        final linePath = Path();

        for (var i = 0; i < binCount; i++) {
          final raw = bins[i * channels + ch];
          final v = raw.isFinite ? (raw / maxVal).clamp(0.0, 1.0) : 0.0;
          final x = size.width * i / (binCount - 1);
          final y = size.height * (1.0 - v);
          areaPath.lineTo(x, y);
          if (i == 0) {
            linePath.moveTo(x, y);
          } else {
            linePath.lineTo(x, y);
          }
        }
        areaPath
          ..lineTo(size.width, size.height)
          ..close();

        canvas.drawPath(
          areaPath,
          Paint()
            ..color = baseCol.withValues(alpha: 0.35)
            ..blendMode = blend,
        );
        canvas.drawPath(
          linePath,
          Paint()
            ..color = baseCol.withValues(alpha: 0.90)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, 1.25 * metrics.scale)
            ..strokeJoin = StrokeJoin.round
            ..isAntiAlias = true
            ..blendMode = blend,
        );
      }

      if (channels == 3) {
        canvas.restore();
      }
    }

    canvas.restore();

    // Recessed frame outline
    canvas.drawRRect(
      rrect.deflate(metrics.px * 0.5),
      Paint()
        ..color = theme.box.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );
  }

  @override
  bool shouldRepaint(_BuiHistogramPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.channels != channels ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
