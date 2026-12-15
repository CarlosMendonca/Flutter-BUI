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
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// HTML/BUI scalar gauge meter (`theme.progress`) that colors its fill bar
/// green (optimal), amber (suboptimal), or red (critical) according to [low],
/// [high], and [optimum] thresholds.
class BuiMeter extends StatelessWidget {
  const BuiMeter({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.low,
    this.high,
    this.optimum,
    this.text,
  });

  final double value;
  final double min;
  final double max;
  final double? low;
  final double? high;
  final double? optimum;
  final String? text;

  static const Color optimalColor = Color(0xFF2E8B57);
  static const Color suboptimalColor = Color(0xFFD69E2E);
  static const Color criticalColor = Color(0xFFD83B01);

  /// Evaluates the HTML5 / BUI `meter_region`:
  /// - `0`: optimal (green)
  /// - `1`: suboptimal (amber)
  /// - `2`: critical (red)
  int get meterRegion {
    final lo = min;
    final hi = math.max(min, max);
    final effLow = low != null ? low!.clamp(lo, hi) : lo;
    final effHigh = high != null ? high!.clamp(effLow, hi) : hi;
    final effOpt = optimum != null ? optimum!.clamp(lo, hi) : (lo + hi) * 0.5;
    final v = value.isFinite ? value.clamp(lo, hi) : lo;

    if (effOpt < effLow) {
      return v <= effLow ? 0 : (v <= effHigh ? 1 : 2);
    }
    if (effOpt > effHigh) {
      return v >= effHigh ? 0 : (v >= effLow ? 1 : 2);
    }
    return (v >= effLow && v <= effHigh) ? 0 : 1;
  }

  Color get fillColor {
    switch (meterRegion) {
      case 0:
        return optimalColor;
      case 1:
        return suboptimalColor;
      default:
        return criticalColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final lo = min;
    final hi = math.max(min, max);
    final span = hi - lo;
    final factor = (span > 0 && value.isFinite)
        ? ((value - lo) / span).clamp(0.0, 1.0)
        : 0.0;

    final stateBits = suppressBottomEmboss
        ? BuiWidgetState.suppressBottomEmboss
        : 0;
    final naturalWidth = 8.0 * metrics.unitDouble;
    final visualHeight = metrics.unitDouble;
    final displayLabel = text ?? '';

    return Semantics(
      label: 'Meter',
      value: displayLabel.isNotEmpty
          ? displayLabel
          : '${(factor * 100.0).round()}%',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final effectiveWidth = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : naturalWidth;

          return CustomPaint(
            size: Size(effectiveWidth, visualHeight),
            painter: _BuiMeterPainter(
              factor: factor,
              barColor: fillColor,
              text: displayLabel,
              theme: theme,
              metrics: metrics,
              state: stateBits,
              corners: corners,
            ),
          );
        },
      ),
    );
  }
}

class _BuiMeterPainter extends CustomPainter {
  const _BuiMeterPainter({
    required this.factor,
    required this.barColor,
    required this.text,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
  });

  final double factor;
  final Color barColor;
  final String text;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    final resolved = BuiWidgetPainter.paintSliderWithFill(
      canvas,
      rect,
      factor: factor,
      wcol: theme.progress,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      fillOverride: barColor,
    );

    if (text.isNotEmpty) {
      final textBounds = Rect.fromLTRB(
        rect.left + metrics.padX,
        rect.top,
        rect.right - metrics.padX,
        rect.bottom,
      );
      if (textBounds.width > 0) {
        BuiTypography.paintText(
          canvas,
          text,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.center,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BuiMeterPainter oldDelegate) =>
      oldDelegate.factor != factor ||
      oldDelegate.barColor != barColor ||
      oldDelegate.text != text ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners;
}
