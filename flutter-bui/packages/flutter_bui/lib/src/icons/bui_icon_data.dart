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

import 'dart:ui' show Color;

import 'package:meta/meta.dart';

/// Base icon ID for Blender SVG icons (`BK_SVG_BASE` in `kit_draw.c`).
const int kBuiSvgIconBase = 4096;

/// Procedural vector icon opcode (`BK_ICON_*` in `kit_icons_data.h`).
enum BuiIconOpcode { line, poly, disc, ring, rect, frame, box }

/// One vector drawing operation for a procedural BUI icon (`BKIconOp`).
@immutable
class BuiProceduralIconOp {
  const BuiProceduralIconOp({
    required this.op,
    required this.colorMode,
    required this.k,
    required this.rgba,
    required this.args,
    this.points = const <double>[],
  });

  final BuiIconOpcode op;
  final int colorMode; // 0: pen, 1: pen * k alpha, 2: explicit rgba
  final double k;
  final int rgba; // 0xAARRGGBB
  final List<double> args; // 6 unit-box floats
  final List<double> points; // flattened [x0, y0, x1, y1, ...]
}

/// Metadata and binary `.vec` slice (or procedural op list) for one named
/// Blender / BUI icon.
///
/// Icons can be referenced either via typed `BuiIcons.*` constants or by
/// uppercase Blender string name (`BuiIcons.byName('MESH_CUBE')`), matching
/// upstream BUI's `icon: "MESH_CUBE"` API.
@immutable
class BuiIconData {
  const BuiIconData({
    required this.id,
    required this.name,
    required this.kind,
    this.packOffset = -1,
    this.packLength = 0,
    this.explicitTint,
    this.proceduralOps = const <BuiProceduralIconOp>[],
  });

  /// Numeric icon ID (`4096 + idx` for SVG icons, `1..120` for procedural).
  final int id;

  /// Canonical uppercase Blender icon name (e.g. `'MESH_CUBE'`, `'VIEWZOOM'`).
  final String name;

  /// Blender coloring category:
  /// - `-1`: multi-color (`DEF_ICON_COLOR`) — keeps original SVG colors
  /// - `0`: monochrome — uses widget/theme text color
  /// - `1..8`: monochrome tinted with Blender's 8 outliner category colors
  final int kind;

  /// 8-byte aligned byte offset inside `assets/icons/bui_icons.bin`, or `-1`
  /// when rendered procedurally via [proceduralOps].
  final int packOffset;

  /// Byte length inside `assets/icons/bui_icons.bin`.
  final int packLength;

  /// Optional explicit tint override for procedural icons (`BKIconDef.tint`).
  final Color? explicitTint;

  /// Procedural vector operations when [packOffset] < 0.
  final List<BuiProceduralIconOp> proceduralOps;

  bool get isSvg => packOffset >= 0 && packLength > 0;
  bool get isMultiColor => kind < 0;

  /// Blender's 8 outliner/category icon colors (`svg_tints[1..8]` in `kit_draw.c`).
  static const List<Color?> categoryTints = <Color?>[
    null,
    Color(0xFFCCCCCC), // 1: icon_scene
    Color(0xFFFFFFFF), // 2: icon_collection
    Color(0xFFE19658), // 3: icon_object
    Color(0xFF00D4A3), // 4: icon_object_data
    Color(0xFF74A2FF), // 5: icon_modifier
    Color(0xFFCC6670), // 6: icon_shading
    Color(0xFFCCAD63), // 7: icon_folder
    Color(0xFFCC3048), // 8: fund
  ];

  /// Default category tint color (`null` when `kind <= 0` unless [explicitTint] is set).
  Color? get defaultTint {
    if (kind > 0 && kind < categoryTints.length) {
      return categoryTints[kind];
    }
    return explicitTint;
  }

  /// Human-readable label for screen readers when an `IconButton` has no text.
  String get semanticLabel =>
      name.toLowerCase().split('_').where((s) => s.isNotEmpty).join(' ');

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is BuiIconData && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'BuiIconData($name, id: $id)';
}
