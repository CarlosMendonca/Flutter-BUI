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

import '../layout/bui_weight.dart';

/// Flexible or fixed-size Blender layout spacer.
///
/// - When [width] or [height] is specified, renders a fixed `SizedBox`.
/// - Otherwise, when placed inside `BuiRow`, `BuiColumn`, `BuiAreaHeader`, or a
///   Flutter `Flex` (`Row` / `Column`), expands proportionally according to
///   [weight].
class BuiSpacer extends StatelessWidget with BuiLayoutWeightHint {
  const BuiSpacer({super.key, this.weight = 1.0, this.width, this.height});

  final double weight;
  final double? width;
  final double? height;

  @override
  double? get defaultRowWeight => width != null ? 0.0 : weight;

  @override
  double? get defaultColumnWeight => height != null ? 0.0 : weight;

  @override
  Widget? get unwrappedLayoutChild =>
      (width == null && height == null) ? const SizedBox.shrink() : null;

  static bool _hasImmediateFlexRenderParent(BuildContext context) {
    var isDirectFlex = false;
    context.visitAncestorElements((Element ancestor) {
      if (ancestor is RenderObjectElement) {
        isDirectFlex = ancestor.widget is Flex;
        return false;
      }
      return true;
    });
    return isDirectFlex;
  }

  @override
  Widget build(BuildContext context) {
    if (width != null || height != null) {
      return SizedBox(width: width, height: height);
    }
    if (_hasImmediateFlexRenderParent(context)) {
      final flexInt = weight.isFinite && weight > 0
          ? math.max(1, (weight * 1000.0).round())
          : 1000;
      return Expanded(flex: flexInt, child: const SizedBox.shrink());
    }
    return const SizedBox.shrink();
  }
}
