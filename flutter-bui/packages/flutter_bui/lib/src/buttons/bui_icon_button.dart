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
import '../layout/bui_weight.dart';
import 'bui_button.dart';

/// Compact `1u × 1u` Blender icon-only button (`emboss: false` by default).
///
/// Automatically derives its `Semantics` label from `tooltip ?? resolvedIcon.semanticLabel`.
class BuiIconButton extends StatelessWidget with BuiLayoutWeightHint {
  const BuiIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.emboss = false,
    this.depress = false,
    this.enabled = true,
    this.tooltip,
  });

  final Object icon;
  final VoidCallback? onPressed;
  final bool emboss;
  final bool depress;
  final bool enabled;
  final String? tooltip;

  @override
  double? get defaultRowWeight => 0.0;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final resolved = resolveBuiIcon(icon);
    final unit = metrics.unitDouble;

    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip ?? resolved?.semanticLabel ?? 'Icon button',
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: SizedBox(
        width: unit,
        height: unit,
        child: BuiButton(
          icon: icon,
          onPressed: onPressed,
          emboss: emboss,
          depress: depress,
          enabled: enabled,
          tooltip: tooltip,
        ),
      ),
    );
  }
}
