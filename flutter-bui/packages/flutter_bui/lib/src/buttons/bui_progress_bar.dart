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

/// Blender progress bar (`theme.progress`).
///
/// Displays `'${(value * 100).round()}%'` when [text] is `null`, or hides text
/// when [text] is `''`. Supports smooth indeterminate animation when
/// `indeterminate == true` (automatically honoring `BuiScope.animationsEnabledOf`).
class BuiProgressBar extends StatefulWidget {
  const BuiProgressBar({
    super.key,
    required this.value,
    this.text,
    this.indeterminate = false,
  });

  /// Normalized progress in `[0.0, 1.0]`.
  final double value;
  final String? text;
  final bool indeterminate;

  @override
  State<BuiProgressBar> createState() => _BuiProgressBarState();
}

class _BuiProgressBarState extends State<BuiProgressBar>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _animationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _syncAnimation(animate: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsEnabled = BuiScope.animationsEnabledOf(context);
    _syncAnimation(animate: widget.indeterminate && _animationsEnabled);
  }

  @override
  void didUpdateWidget(BuiProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation(animate: widget.indeterminate && _animationsEnabled);
  }

  void _syncAnimation({required bool animate}) {
    if (animate) {
      _controller ??=
          AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 1400),
          )..addListener(() {
            if (mounted) setState(() {});
          });
      if (!_controller!.isAnimating) {
        _controller!.repeat();
      }
    } else {
      _controller?.stop();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final clampedVal = widget.value.isFinite
        ? widget.value.clamp(0.0, 1.0)
        : 0.0;
    final displayText =
        widget.text ??
        (widget.indeterminate ? '' : '${(clampedVal * 100.0).round()}%');

    final stateBits = suppressBottomEmboss
        ? BuiWidgetState.suppressBottomEmboss
        : 0;

    final naturalWidth = 8.0 * metrics.unitDouble;
    final visualHeight = metrics.unitDouble;

    return Semantics(
      label: 'Progress',
      value: widget.indeterminate
          ? (displayText.isNotEmpty ? displayText : 'In progress')
          : (displayText.isNotEmpty
                ? displayText
                : '${(clampedVal * 100.0).round()}%'),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final effectiveWidth = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : naturalWidth;

          return CustomPaint(
            size: Size(effectiveWidth, visualHeight),
            painter: _BuiProgressBarPainter(
              factor: clampedVal,
              indeterminate: widget.indeterminate,
              phase: _controller?.value ?? 0.25,
              text: displayText,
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

class _BuiProgressBarPainter extends CustomPainter {
  const _BuiProgressBarPainter({
    required this.factor,
    required this.indeterminate,
    required this.phase,
    required this.text,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
  });

  final double factor;
  final bool indeterminate;
  final double phase;
  final String text;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    BuiResolvedWidgetColors resolved;
    if (!indeterminate) {
      resolved = BuiWidgetPainter.paintSliderWithFill(
        canvas,
        rect,
        factor: factor,
        wcol: theme.progress,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
      );
    } else {
      // Draw empty track via paintSliderWithFill(factor: 0), then draw sliding segment.
      resolved = BuiWidgetPainter.paintSliderWithFill(
        canvas,
        rect,
        factor: 0.0,
        wcol: theme.progress,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
      );

      final px = metrics.px;
      final innerRect = rect.deflate(px);
      if (innerRect.width > 0 && innerRect.height > 0) {
        final rawRad = math.max(
          0.0,
          theme.progress.roundness * metrics.unit - px,
        );
        final innerRRect = BuiCorners.toRRect(innerRect, corners, rawRad);
        final segW = innerRect.width * 0.32;
        final travel = innerRect.width + segW;
        final segLeft = innerRect.left - segW + phase * travel;

        canvas.save();
        canvas.clipRRect(innerRRect);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(segLeft, innerRect.top, segW, innerRect.height),
            Radius.circular(rawRad),
          ),
          Paint()..color = resolved.item,
        );
        canvas.restore();

        if (resolved.outline.a > 0) {
          final outerRRect = BuiCorners.toRRect(
            rect,
            corners,
            theme.progress.roundness * metrics.unit,
          );
          canvas.drawDRRect(
            outerRRect,
            innerRRect,
            Paint()..color = resolved.outline,
          );
        }
      }
    }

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
  bool shouldRepaint(_BuiProgressBarPainter oldDelegate) =>
      oldDelegate.factor != factor ||
      oldDelegate.indeterminate != indeterminate ||
      oldDelegate.phase != phase ||
      oldDelegate.text != text ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners;
}
