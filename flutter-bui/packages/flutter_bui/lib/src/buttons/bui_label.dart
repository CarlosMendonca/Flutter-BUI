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

import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../typography/bui_typography.dart';

/// Static Blender UI label rendering optional [icon] + `InterVariable` text.
///
/// Setting [dim] to `true` scales text and icon alpha by `0.55`.
class BuiLabel extends StatelessWidget {
  const BuiLabel({
    super.key,
    required this.text,
    this.icon,
    this.align = TextAlign.left,
    this.color,
    this.bold = false,
    this.dim = false,
  });

  final String text;
  final Object? icon;
  final TextAlign align;
  final Color? color;
  final bool bold;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final resolvedIcon = resolveBuiIcon(icon);

    final baseColor = color ?? theme.text;
    final effectiveColor = dim
        ? baseColor.withValues(alpha: (baseColor.a * 0.55).clamp(0.0, 1.0))
        : baseColor;

    final isMultiline = text.contains('\n');
    final textWidget = Text(
      text,
      textAlign: align,
      maxLines: isMultiline ? null : 1,
      overflow: isMultiline ? TextOverflow.visible : TextOverflow.ellipsis,
      style: BuiTypography.style(
        metrics: metrics,
        color: effectiveColor,
        bold: bold,
      ),
    );

    AlignmentGeometry rowAlign;
    MainAxisAlignment mainAxis;
    switch (align) {
      case TextAlign.center:
        rowAlign = Alignment.center;
        mainAxis = MainAxisAlignment.center;
      case TextAlign.right:
      case TextAlign.end:
        rowAlign = Alignment.centerRight;
        mainAxis = MainAxisAlignment.end;
      case TextAlign.left:
      case TextAlign.start:
      case TextAlign.justify:
        rowAlign = Alignment.centerLeft;
        mainAxis = MainAxisAlignment.start;
    }

    if (resolvedIcon == null) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: metrics.unitDouble),
        child: Align(alignment: rowAlign, widthFactor: 1.0, child: textWidget),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: metrics.unitDouble),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: mainAxis,
        children: <Widget>[
          BuiIcon(
            resolvedIcon,
            size: metrics.iconSize,
            color: color,
            opacity: dim ? 0.55 : 1.0,
          ),
          if (text.isNotEmpty) ...<Widget>[
            SizedBox(width: metrics.spaceX),
            Flexible(child: textWidget),
          ],
        ],
      ),
    );
  }
}
