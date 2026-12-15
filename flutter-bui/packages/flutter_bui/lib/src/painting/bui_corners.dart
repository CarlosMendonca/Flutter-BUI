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

/// 4-corner rounding bitmask matching Blender's `CNR_*` constants (`kit_intern.h`).
abstract final class BuiCorners {
  static const int none = 0;
  static const int topLeft = 1; // CNR_TL
  static const int topRight = 2; // CNR_TR
  static const int bottomRight = 4; // CNR_BR
  static const int bottomLeft = 8; // CNR_BL

  static const int top = topLeft | topRight; // 3
  static const int bottom = bottomLeft | bottomRight; // 12
  static const int left = topLeft | bottomLeft; // 9
  static const int right = topRight | bottomRight; // 6
  static const int all = topLeft | topRight | bottomRight | bottomLeft; // 15

  /// Exact port of `round_box_edges` (`kit_draw.c` lines 165–183):
  /// Clamps `rad` per axis based on how many corners are rounded along each edge
  /// so half-stitched end-cap pills keep full `rad <= width` / `rad <= height`
  /// rounding without self-intersection.
  static double clampRadius(Rect rect, int corners, double rad) {
    if (rad <= 0.0 || corners == none) return 0.0;
    var r = rad;
    final hnum =
        ((corners & (topLeft | topRight)) == (topLeft | topRight) ||
            (corners & (bottomLeft | bottomRight)) ==
                (bottomLeft | bottomRight))
        ? 1
        : 2;
    final vnum =
        ((corners & (topLeft | bottomLeft)) == (topLeft | bottomLeft) ||
            (corners & (topRight | bottomRight)) == (topRight | bottomRight))
        ? 1
        : 2;
    if (hnum > 0 && r * 2.0 > rect.width * hnum) {
      r = rect.width * hnum * 0.5;
    }
    if (vnum > 0 && r * 2.0 > rect.height * vnum) {
      r = rect.height * vnum * 0.5;
    }
    return math.max(0.0, r);
  }

  /// Builds a Flutter [RRect] applying [corners] and [clampRadius].
  static RRect toRRect(Rect rect, int corners, double rad) {
    final cRad = clampRadius(rect, corners, rad);
    if (cRad <= 0.0 || corners == none) {
      return RRect.fromRectXY(rect, 0, 0);
    }
    final radius = Radius.circular(cRad);
    return RRect.fromRectAndCorners(
      rect,
      topLeft: (corners & topLeft) != 0 ? radius : Radius.zero,
      topRight: (corners & topRight) != 0 ? radius : Radius.zero,
      bottomRight: (corners & bottomRight) != 0 ? radius : Radius.zero,
      bottomLeft: (corners & bottomLeft) != 0 ? radius : Radius.zero,
    );
  }

  /// Corner mask for item `index` of `count` in a horizontal `Row(align: true)`.
  static int forHorizontalSegment(
    int index,
    int count, [
    int parentMask = all,
  ]) {
    if (count <= 1) return parentMask;
    if (index == 0) return parentMask & left;
    if (index == count - 1) return parentMask & right;
    return none;
  }

  /// Corner mask for item `index` of `count` in a vertical `Column(align: true)`.
  static int forVerticalSegment(int index, int count, [int parentMask = all]) {
    if (count <= 1) return parentMask;
    if (index == 0) return parentMask & top;
    if (index == count - 1) return parentMask & bottom;
    return none;
  }

  /// Cumulative integer rounding (`x0 = acc.round()`, `x1 = (acc + w).round()`)
  /// so stitched widgets in `Row(align: true)` / `Column(align: true)` share
  /// exact integer pixel boundaries with zero subpixel hairline seams.
  static List<(double offset, double extent)> snapAlignedSpans(
    List<double> rawExtents,
  ) {
    final result = <(double, double)>[];
    var acc = 0.0;
    for (final w in rawExtents) {
      final p0 = acc.roundToDouble();
      acc += w;
      final p1 = acc.roundToDouble();
      result.add((p0, math.max(0.0, p1 - p0)));
    }
    return result;
  }
}

/// Propagates 4-corner stitching mask and `ST_ALIGN_DOWN` emboss suppression
/// from `BuiRow(align: true)` / `BuiColumn(align: true)` / `BuiGrid(align: true)`
/// down to leaf Blender controls.
class BuiStitchScope extends InheritedWidget {
  const BuiStitchScope({
    super.key,
    required this.corners,
    this.suppressBottomEmboss = false,
    required super.child,
  });

  final int corners;
  final bool suppressBottomEmboss;

  static BuiStitchScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BuiStitchScope>();

  static int cornersOf(BuildContext context, [int fallback = BuiCorners.all]) =>
      maybeOf(context)?.corners ?? fallback;

  static bool suppressBottomEmbossOf(BuildContext context) =>
      maybeOf(context)?.suppressBottomEmboss ?? false;

  @override
  bool updateShouldNotify(BuiStitchScope oldWidget) =>
      oldWidget.corners != corners ||
      oldWidget.suppressBottomEmboss != suppressBottomEmboss;
}
