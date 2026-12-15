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

/// All 16 Blender `space_node` node class header color categories
/// (`userdef_default_theme.c` & `NODE_CLASS_COLORS` in `nodes.py`).
enum BuiNodeClass {
  input(Color(0xFF83314A)),
  output(Color(0xFF3E232A)),
  shader(Color(0xFF2B652B)),
  texture(Color(0xFF79461D)),
  color(Color(0xFF6E6E23)),
  vector(Color(0xFF3C3C83)),
  converter(Color(0xFF246283)),
  script(Color(0xFF203C3C)),
  filter(Color(0xFF412B51)),
  matte(Color(0xFF5A3838)),
  distort(Color(0xFF3E5A5B)),
  pattern(Color(0xFF4F4F4F)),
  layout(Color(0xFF6C696F)),
  geometry(Color(0xFF1D725E)),
  attribute(Color(0xFF1D2546)),
  group(Color(0xFF3B5959));

  const BuiNodeClass(this.headerColor);

  /// Header color from Blender's default `space_node` theme.
  final Color headerColor;

  /// Resolves a [BuiNodeClass] from a lowercase/case-insensitive string kind
  /// (falling back to [BuiNodeClass.converter]).
  static BuiNodeClass fromName(String kind) {
    final normalized = kind.trim().toLowerCase();
    for (final cls in values) {
      if (cls.name == normalized) return cls;
    }
    return BuiNodeClass.converter;
  }
}

/// Blender `eNodeSocketDisplayShape` socket glyph shapes (`DNA_node_types.h`).
enum BuiSocketShape {
  /// Standard single-value circular socket (`SOCK_DISPLAY_SHAPE_CIRCLE`).
  circle,

  /// Field-capable diamond socket (`SOCK_DISPLAY_SHAPE_DIAMOND`).
  diamond,

  /// Field socket currently evaluating a single constant value (`SOCK_DISPLAY_SHAPE_DIAMOND_DOT`).
  diamondDot,

  /// Grid / list / bundle square socket (`SOCK_DISPLAY_SHAPE_SQUARE`).
  square,
}

/// All Blender 4.x / 5.x `std_node_socket_colors` socket data types
/// (`node_socket.cc` & `kit_nodes.c`).
enum BuiSocketType {
  custom(Color(0xFF3D3D3D), BuiSocketShape.circle),
  value(Color(0xFFA1A1A1), BuiSocketShape.circle),
  float(Color(0xFFA1A1A1), BuiSocketShape.circle),
  int(Color(0xFF598C5C), BuiSocketShape.circle),
  boolean(Color(0xFFCCA6D6), BuiSocketShape.circle),
  vector(Color(0xFF6363C7), BuiSocketShape.circle),
  intVector(Color(0xFF5C789C), BuiSocketShape.circle),
  rotation(Color(0xFFA663C7), BuiSocketShape.circle),
  matrix(Color(0xFFB83385), BuiSocketShape.circle),
  string(Color(0xFF70B2FF), BuiSocketShape.circle),
  rgba(Color(0xFFC7C729), BuiSocketShape.circle),
  shader(Color(0xFF63C763), BuiSocketShape.circle),
  object(Color(0xFFED9E5C), BuiSocketShape.circle),
  image(Color(0xFF633863), BuiSocketShape.circle),
  geometry(Color(0xFF00D6A3), BuiSocketShape.circle),
  collection(Color(0xFFF5F5F5), BuiSocketShape.circle),
  texture(Color(0xFF9E4FA3), BuiSocketShape.circle),
  material(Color(0xFFEB7582), BuiSocketShape.circle),
  menu(Color(0xFF666666), BuiSocketShape.circle),
  bundle(Color(0xFF4D8080), BuiSocketShape.square),
  closure(Color(0xFF7D7D3A), BuiSocketShape.diamond),
  font(Color(0xFF635742), BuiSocketShape.circle),
  sound(Color(0xFF635742), BuiSocketShape.circle),
  virtual(Color(0xFF737373), BuiSocketShape.circle);

  const BuiSocketType(this.color, this.defaultShape);

  final Color color;
  final BuiSocketShape defaultShape;

  /// Alias for [defaultShape].
  BuiSocketShape get shape => defaultShape;

  /// Resolves a [BuiSocketType] from a BUI / Blender socket type name.
  static BuiSocketType fromName(String raw) {
    final normalized = raw.trim().toLowerCase();
    switch (normalized) {
      case 'bool':
      case 'boolean':
        return BuiSocketType.boolean;
      case 'color':
      case 'rgba':
        return BuiSocketType.rgba;
      case 'int_vector':
      case 'intvector':
        return BuiSocketType.intVector;
      default:
        for (final t in values) {
          if (t.name.toLowerCase() == normalized) return t;
        }
        return BuiSocketType.float;
    }
  }

  /// Whether Blender allows implicit conversion / linking from `this` output
  /// socket type into [target] input socket type.
  bool isCompatibleWith(BuiSocketType target) {
    if (this == target ||
        this == BuiSocketType.custom ||
        target == BuiSocketType.custom ||
        this == BuiSocketType.virtual ||
        target == BuiSocketType.virtual ||
        target == BuiSocketType.bundle) {
      return true;
    }
    const valueFamily = <BuiSocketType>{
      BuiSocketType.value,
      BuiSocketType.float,
      BuiSocketType.int,
      BuiSocketType.boolean,
      BuiSocketType.vector,
      BuiSocketType.intVector,
      BuiSocketType.rotation,
      BuiSocketType.rgba,
    };
    if (valueFamily.contains(this) && valueFamily.contains(target)) {
      return true;
    }
    return false;
  }
}

/// Input or output socket on a [BuiGraphNode] (`bNodeSocket` / `Sock` in `kit_nodes.c`).
@immutable
class BuiNodeSocket {
  const BuiNodeSocket({
    required this.id,
    required this.name,
    this.type = BuiSocketType.float,
    this._shape,
    this.isOutput = false,
    this.defaultValue,
  });

  final String id;
  final String name;
  final BuiSocketType type;
  final BuiSocketShape? _shape;
  final bool isOutput;

  /// Display glyph shape (defaults to `type.defaultShape` when omitted).
  BuiSocketShape get shape => _shape ?? type.defaultShape;

  /// Optional inline value (`double`, `int`, `bool`, `String`, or `Color`)
  /// rendered as an interactive mini-control on unlinked input sockets.
  final Object? defaultValue;

  BuiNodeSocket copyWith({
    String? id,
    String? name,
    BuiSocketType? type,
    BuiSocketShape? shape,
    bool? isOutput,
    Object? defaultValue = _kUnsetDefault,
  }) {
    return BuiNodeSocket(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      shape: shape ?? _shape,
      isOutput: isOutput ?? this.isOutput,
      defaultValue: identical(defaultValue, _kUnsetDefault)
          ? this.defaultValue
          : defaultValue,
    );
  }
}

const Object _kUnsetDefault = Object();

/// One node card on a [BuiNodeEditor] canvas (`bNode` / `GNode` in `kit_nodes.c`).
@immutable
class BuiGraphNode {
  const BuiGraphNode({
    required this.id,
    required this.title,
    this.nodeClass = BuiNodeClass.converter,
    this.position = Offset.zero,
    this.width = 160.0,
    this.collapsed = false,
    this.selected = false,
    this.muted = false,
    this.inputs = const <BuiNodeSocket>[],
    this.outputs = const <BuiNodeSocket>[],
    this.customBody,
    this.customBodyHeight = 44.0,
    this.headerColorOverride,
  });

  final String id;
  final String title;
  final BuiNodeClass nodeClass;

  /// Top-left position in graph coordinates (`1.0x` Blender units, `y` down).
  final Offset position;

  /// Node card width in graph units (`160.0` default).
  final double width;

  final bool collapsed;
  final bool selected;
  final bool muted;
  final List<BuiNodeSocket> inputs;
  final List<BuiNodeSocket> outputs;

  /// Optional custom Flutter widget embedded between output and input sockets.
  final Widget? customBody;

  /// Reserved height in graph units when [customBody] is non-null.
  final double customBodyHeight;

  /// Optional explicit header color overriding `nodeClass.headerColor`.
  final Color? headerColorOverride;

  Color get headerColor => headerColorOverride ?? nodeClass.headerColor;

  BuiGraphNode copyWith({
    String? id,
    String? title,
    BuiNodeClass? nodeClass,
    Offset? position,
    double? width,
    bool? collapsed,
    bool? selected,
    bool? muted,
    List<BuiNodeSocket>? inputs,
    List<BuiNodeSocket>? outputs,
    Widget? customBody,
    double? customBodyHeight,
    Color? headerColorOverride,
  }) {
    return BuiGraphNode(
      id: id ?? this.id,
      title: title ?? this.title,
      nodeClass: nodeClass ?? this.nodeClass,
      position: position ?? this.position,
      width: width ?? this.width,
      collapsed: collapsed ?? this.collapsed,
      selected: selected ?? this.selected,
      muted: muted ?? this.muted,
      inputs: inputs ?? this.inputs,
      outputs: outputs ?? this.outputs,
      customBody: customBody ?? this.customBody,
      customBodyHeight: customBodyHeight ?? this.customBodyHeight,
      headerColorOverride: headerColorOverride ?? this.headerColorOverride,
    );
  }
}

/// Directed connection (`bNodeLink`) from an output socket on [fromNodeId]
/// to an input socket on [toNodeId].
@immutable
class BuiNodeLink {
  const BuiNodeLink({
    required this.fromNodeId,
    required this.fromSocketId,
    required this.toNodeId,
    required this.toSocketId,
  });

  final String fromNodeId;
  final String fromSocketId;
  final String toNodeId;
  final String toSocketId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiNodeLink &&
          other.fromNodeId == fromNodeId &&
          other.fromSocketId == fromSocketId &&
          other.toNodeId == toNodeId &&
          other.toSocketId == toSocketId);

  @override
  int get hashCode =>
      Object.hash(fromNodeId, fromSocketId, toNodeId, toSocketId);

  @override
  String toString() =>
      'BuiNodeLink($fromNodeId.$fromSocketId -> $toNodeId.$toSocketId)';
}
