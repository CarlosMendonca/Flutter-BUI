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
import '../typography/bui_typography.dart';
import 'bui_weight.dart';

/// Blender vertical layout column (`uiLayout::column` / `bk_cls_column` in `kit_widgets.c`).
///
/// When [align] is `true`, children are stacked with `0px` gap and wrapped in
/// [BuiStitchScope] so top/middle/bottom corners stitch into a single block and
/// interior bottom emboss rims are suppressed (`ST_ALIGN_DOWN`).
class BuiColumn extends StatelessWidget {
  const BuiColumn({
    super.key,
    this.children = const <Widget>[],
    this.align = false,
    this.spacing,
    this.padding,
    this.heading,
    this.enabled = true,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.mainAxisSize = MainAxisSize.min,
  });

  final List<Widget> children;
  final bool align;
  final double? spacing;
  final EdgeInsetsGeometry? padding;
  final String? heading;
  final bool enabled;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final theme = BuiScope.themeOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final gap = align ? 0.0 : (spacing ?? metrics.spaceY);
    final count = children.length;
    final hasWeighted = children.any(
      (Widget c) =>
          (c is BuiWeighted && c.weight > 0) ||
          (c is BuiLayoutWeightHint && (c.defaultColumnWeight ?? 0.0) > 0.0) ||
          c is Flexible ||
          c is Spacer,
    );

    Widget buildColumn(bool allowFlex) {
      final items = <Widget>[];
      if (heading != null && heading!.isNotEmpty) {
        items.add(
          SizedBox(
            height: metrics.unitDouble,
            child: CustomPaint(
              painter: _BuiColumnHeadingPainter(
                text: heading!,
                metrics: metrics,
                color: theme.text,
              ),
            ),
          ),
        );
        if (count > 0) {
          items.add(SizedBox(height: metrics.spaceY));
        }
      }

      for (var i = 0; i < count; i++) {
        if (i > 0 && gap > 0) {
          items.add(SizedBox(height: gap));
        }
        final (weight, rawChild) = BuiWeighted.unwrapForLayout(
          children[i],
          defaultWeight: 0.0,
          isRow: false,
        );

        Widget wrapped;
        if (align) {
          wrapped = BuiStitchScope(
            corners: BuiCorners.forVerticalSegment(i, count, parentCorners),
            suppressBottomEmboss: i < count - 1 ? true : parentSuppressEmboss,
            child: rawChild,
          );
        } else if (parentCorners != BuiCorners.all || parentSuppressEmboss) {
          wrapped = BuiStitchScope(corners: BuiCorners.all, child: rawChild);
        } else {
          wrapped = rawChild;
        }

        if (allowFlex && weight > 0.0) {
          wrapped = Expanded(
            flex: math.max(1, (weight * 1000).round()),
            child: wrapped,
          );
        }
        items.add(wrapped);
      }

      return Column(
        mainAxisSize: allowFlex ? MainAxisSize.max : mainAxisSize,
        crossAxisAlignment: crossAxisAlignment,
        children: items,
      );
    }

    Widget result;
    if (hasWeighted) {
      result = LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return buildColumn(constraints.hasBoundedHeight);
        },
      );
    } else {
      result = buildColumn(false);
    }

    if (padding != null) {
      result = Padding(padding: padding!, child: result);
    }

    return BuiDisabledScope.wrap(
      context: context,
      enabled: enabled,
      child: result,
    );
  }
}

class _BuiColumnHeadingPainter extends CustomPainter {
  const _BuiColumnHeadingPainter({
    required this.text,
    required this.metrics,
    required this.color,
  });

  final String text;
  final BuiMetrics metrics;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromLTWH(
      metrics.px,
      0,
      math.max(0.0, size.width - metrics.px * 2),
      size.height,
    );
    BuiTypography.paintText(
      canvas,
      text,
      bounds,
      metrics: metrics,
      color: color,
      shadow: true,
    );
  }

  @override
  bool shouldRepaint(_BuiColumnHeadingPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.metrics != metrics ||
      oldDelegate.color != color;
}
