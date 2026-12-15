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

import 'dart:ui' show Color, lerpDouble;

import 'package:meta/meta.dart';

/// Blender `uiWidgetColors` (`BKWCol` in `kit_intern.h`).
///
/// Represents the 7 RGBA color slots, shading toggle, top/bottom bevel offsets,
/// and corner roundness factor for one Blender widget class.
@immutable
class BuiWidgetColors {
  const BuiWidgetColors({
    required this.outline,
    required this.outlineSelected,
    required this.inner,
    required this.innerSelected,
    required this.item,
    required this.text,
    required this.textSelected,
    required this.shaded,
    required this.shadeTop,
    required this.shadeDown,
    required this.roundness,
  });

  final Color outline;
  final Color outlineSelected;
  final Color inner;
  final Color innerSelected;
  final Color item;
  final Color text;
  final Color textSelected;
  final bool shaded;
  final int shadeTop;
  final int shadeDown;
  final double roundness;

  /// Looks up a color slot by its BUI C key (`outline`, `outline_sel`, `inner`,
  /// `inner_sel`, `item`, `text`, `text_sel`).
  Color? colorOf(String slot) {
    switch (slot) {
      case 'outline':
        return outline;
      case 'outline_sel':
        return outlineSelected;
      case 'inner':
        return inner;
      case 'inner_sel':
        return innerSelected;
      case 'item':
        return item;
      case 'text':
        return text;
      case 'text_sel':
        return textSelected;
      default:
        return null;
    }
  }

  BuiWidgetColors copyWith({
    Color? outline,
    Color? outlineSelected,
    Color? inner,
    Color? innerSelected,
    Color? item,
    Color? text,
    Color? textSelected,
    bool? shaded,
    int? shadeTop,
    int? shadeDown,
    double? roundness,
  }) {
    return BuiWidgetColors(
      outline: outline ?? this.outline,
      outlineSelected: outlineSelected ?? this.outlineSelected,
      inner: inner ?? this.inner,
      innerSelected: innerSelected ?? this.innerSelected,
      item: item ?? this.item,
      text: text ?? this.text,
      textSelected: textSelected ?? this.textSelected,
      shaded: shaded ?? this.shaded,
      shadeTop: shadeTop ?? this.shadeTop,
      shadeDown: shadeDown ?? this.shadeDown,
      roundness: roundness ?? this.roundness,
    );
  }

  static BuiWidgetColors lerp(BuiWidgetColors a, BuiWidgetColors b, double t) {
    if (identical(a, b)) return a;
    return BuiWidgetColors(
      outline: Color.lerp(a.outline, b.outline, t)!,
      outlineSelected: Color.lerp(a.outlineSelected, b.outlineSelected, t)!,
      inner: Color.lerp(a.inner, b.inner, t)!,
      innerSelected: Color.lerp(a.innerSelected, b.innerSelected, t)!,
      item: Color.lerp(a.item, b.item, t)!,
      text: Color.lerp(a.text, b.text, t)!,
      textSelected: Color.lerp(a.textSelected, b.textSelected, t)!,
      shaded: t < 0.5 ? a.shaded : b.shaded,
      shadeTop: (lerpDouble(a.shadeTop, b.shadeTop, t) ?? a.shadeTop).round(),
      shadeDown: (lerpDouble(a.shadeDown, b.shadeDown, t) ?? a.shadeDown)
          .round(),
      roundness: lerpDouble(a.roundness, b.roundness, t) ?? a.roundness,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BuiWidgetColors &&
        other.outline == outline &&
        other.outlineSelected == outlineSelected &&
        other.inner == inner &&
        other.innerSelected == innerSelected &&
        other.item == item &&
        other.text == text &&
        other.textSelected == textSelected &&
        other.shaded == shaded &&
        other.shadeTop == shadeTop &&
        other.shadeDown == shadeDown &&
        other.roundness == roundness;
  }

  @override
  int get hashCode => Object.hash(
    outline,
    outlineSelected,
    inner,
    innerSelected,
    item,
    text,
    textSelected,
    shaded,
    shadeTop,
    shadeDown,
    roundness,
  );
}
