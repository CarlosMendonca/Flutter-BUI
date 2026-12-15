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

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Accessible hit-region mark exposed to OS screen readers (`TalkBack`,
/// `VoiceOver`, `Orca`) inside a chart canvas.
@immutable
class BuiSemanticMark {
  const BuiSemanticMark({
    required this.bounds,
    required this.label,
    this.value,
    this.selected = false,
    this.onTap,
    this.customActions = const <CustomSemanticsAction, VoidCallback>{},
  });

  final Rect bounds;
  final String label;
  final String? value;
  final bool selected;
  final VoidCallback? onTap;
  final Map<CustomSemanticsAction, VoidCallback> customActions;
}

/// Shared `Semantics` & `BuiFocusMode.fullAccessible` helpers for charts.
abstract final class BuiChartSemantics {
  /// Wraps a chart canvas in a semantic container with summary metadata,
  /// keyboard focus ring support, custom reset-zoom action, and optional
  /// per-mark screen-reader nodes.
  static Widget wrapChart({
    required BuildContext context,
    required String chartLabel,
    String? summaryValue,
    String? hint,
    FocusNode? focusNode,
    KeyEventResult Function(FocusNode node, KeyEvent event)? onKeyEvent,
    VoidCallback? onResetZoom,
    List<BuiSemanticMark> marks = const <BuiSemanticMark>[],
    required Widget child,
  }) {
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final fullAccessible = focusMode == BuiFocusMode.fullAccessible;
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final customActions = <CustomSemanticsAction, VoidCallback>{
      const CustomSemanticsAction(label: 'Reset chart zoom'): ?onResetZoom,
    };

    final Widget withMarks = marks.isEmpty
        ? child
        : Stack(
            fit: StackFit.passthrough,
            children: <Widget>[
              child,
              for (final mark in marks)
                if (mark.bounds.width > 0 && mark.bounds.height > 0)
                  Positioned.fromRect(
                    rect: mark.bounds,
                    child: Semantics(
                      container: true,
                      label: mark.label,
                      value: mark.value,
                      selected: mark.selected,
                      button: mark.onTap != null,
                      onTap: mark.onTap,
                      customSemanticsActions: mark.customActions.isEmpty
                          ? null
                          : mark.customActions,
                      child: const SizedBox.expand(),
                    ),
                  ),
            ],
          );

    final Widget focusWrapped =
        (focusNode != null || onKeyEvent != null || fullAccessible)
        ? Focus(
            focusNode: focusNode,
            canRequestFocus: fullAccessible || onKeyEvent != null,
            onKeyEvent: onKeyEvent,
            child: Builder(
              builder: (BuildContext innerContext) {
                final hasFocus = Focus.maybeOf(innerContext)?.hasFocus ?? false;
                if (!fullAccessible || !hasFocus) return withMarks;
                return CustomPaint(
                  foregroundPainter: _ChartFocusRingPainter(
                    theme: theme,
                    metrics: metrics,
                  ),
                  child: withMarks,
                );
              },
            ),
          )
        : withMarks;

    return Semantics(
      container: true,
      label: chartLabel,
      value: summaryValue,
      hint: hint,
      customSemanticsActions: customActions.isEmpty ? null : customActions,
      child: focusWrapped,
    );
  }
}

class _ChartFocusRingPainter extends CustomPainter {
  const _ChartFocusRingPainter({required this.theme, required this.metrics});

  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(metrics.px * 1.5);
    if (rect.width <= 0 || rect.height <= 0) return;
    BuiWidgetPainter.paintFocusRing(
      canvas,
      rect,
      corners: BuiCorners.all,
      radius: 4.0 * metrics.scale,
      theme: theme,
      metrics: metrics,
    );
  }

  @override
  bool shouldRepaint(_ChartFocusRingPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}
