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

import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import 'bui_column.dart';
import 'bui_weight.dart';

/// Blender recessed box container (`uiLayout::box` / `bk_cls_box` in `kit_widgets.c`).
///
/// Paints `theme.box` via [BuiWidgetPainter.paintWidgetBase] with default inner
/// padding `EdgeInsets.all(metrics.boxPadding)` (`6px` at `1.0x`). Participates
/// in outer [BuiStitchScope] corner stitching while resetting inner corners for
/// its own children.
class BuiBox extends StatelessWidget {
  const BuiBox({
    super.key,
    this.children = const <Widget>[],
    this.child,
    this.align = false,
    this.spacing,
    this.padding,
    this.enabled = true,
    this.backgroundColor,
  });

  final List<Widget> children;
  final Widget? child;
  final bool align;
  final double? spacing;
  final EdgeInsetsGeometry? padding;
  final bool enabled;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final theme = BuiScope.themeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final effectivePadding = padding ?? EdgeInsets.all(metrics.boxPadding);
    final Widget paddedContent;
    if (child != null && children.isEmpty) {
      paddedContent = Padding(padding: effectivePadding, child: child!);
    } else {
      final effectiveChildren = <Widget>[?child, ...children];
      paddedContent = BuiColumn(
        align: align,
        spacing: spacing,
        padding: effectivePadding,
        children: effectiveChildren,
      );
    }

    final innerContent = BuiStitchScope(
      corners: BuiCorners.all,
      child: paddedContent,
    );

    final boxWidget = CustomPaint(
      painter: _BuiBoxPainter(
        theme: theme,
        metrics: metrics,
        corners: corners,
        suppressBottomEmboss: suppressBottomEmboss,
        backgroundColor: backgroundColor,
      ),
      child: innerContent,
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: enabled,
      child: boxWidget,
    );
  }
}

class _BuiBoxPainter extends CustomPainter {
  const _BuiBoxPainter({
    required this.theme,
    required this.metrics,
    required this.corners,
    required this.suppressBottomEmboss,
    required this.backgroundColor,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int corners;
  final bool suppressBottomEmboss;
  final Color? backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final state = suppressBottomEmboss
        ? BuiWidgetState.suppressBottomEmboss
        : BuiWidgetState.none;
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.box,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      innerOverride: backgroundColor,
    );
  }

  @override
  bool shouldRepaint(_BuiBoxPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.corners != corners ||
      oldDelegate.suppressBottomEmboss != suppressBottomEmboss ||
      oldDelegate.backgroundColor != backgroundColor;
}
