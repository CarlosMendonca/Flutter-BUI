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

import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

const ListEquality<Object?> _kListEq = ListEquality<Object?>();
const DeepCollectionEquality _kDeepEq = DeepCollectionEquality();

String _requireString(Map<String, Object?> json, String key, String context) {
  final value = json[key];
  if (value is! String) {
    throw FormatException(
      'Expected string for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key, String context) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException(
      'Expected string or null for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value;
}

double _requireDouble(Map<String, Object?> json, String key, String context) {
  final value = json[key];
  if (value is! num) {
    throw FormatException(
      'Expected number for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value.toDouble();
}

double _optionalDouble(
  Map<String, Object?> json,
  String key,
  String context,
  double fallback,
) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is! num) {
    throw FormatException(
      'Expected number for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value.toDouble();
}

int _optionalInt(
  Map<String, Object?> json,
  String key,
  String context,
  int fallback,
) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is! num) {
    throw FormatException(
      'Expected integer for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value.toInt();
}

Map<String, Object?> _requireMap(Object? value, String field, String context) {
  if (value is! Map<Object?, Object?>) {
    throw FormatException(
      'Expected JSON object for "$field" in $context, got ${value.runtimeType}.',
    );
  }
  final out = <String, Object?>{};
  for (final MapEntry<Object?, Object?> entry in value.entries) {
    final k = entry.key;
    if (k is! String) {
      throw FormatException(
        'Expected string keys in "$field" of $context, got ${k.runtimeType}.',
      );
    }
    out[k] = entry.value;
  }
  return out;
}

List<Object?> _optionalList(
  Map<String, Object?> json,
  String key,
  String context,
) {
  final value = json[key];
  if (value == null) {
    return const <Object?>[];
  }
  if (value is! List<Object?>) {
    throw FormatException(
      'Expected JSON array for "$key" in $context, got ${value.runtimeType}.',
    );
  }
  return value;
}

List<String> _optionalStringList(
  Map<String, Object?> json,
  String key,
  String context,
) {
  final raw = _optionalList(json, key, context);
  final out = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    if (item is! String) {
      throw FormatException(
        'Expected string at "$key[$i]" in $context, got ${item.runtimeType}.',
      );
    }
    out.add(item);
  }
  return out;
}

/// Normalized or pixel-space rectangle used throughout the panel layout and
/// camera engine (port of `Rect` in `model/types.rs`).
@immutable
class BuiPanelRect {
  const BuiPanelRect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  factory BuiPanelRect.fromJson(Map<String, Object?> json) {
    return BuiPanelRect(
      x: _optionalDouble(json, 'x', 'BuiPanelRect', 0.0),
      y: _optionalDouble(json, 'y', 'BuiPanelRect', 0.0),
      w: _optionalDouble(json, 'w', 'BuiPanelRect', 0.0),
      h: _optionalDouble(json, 'h', 'BuiPanelRect', 0.0),
    );
  }

  /// Unit normalized rectangle `[0, 1] x [0, 1]`.
  static const BuiPanelRect unit = BuiPanelRect(x: 0.0, y: 0.0, w: 1.0, h: 1.0);

  /// Zero rectangle at the origin.
  static const BuiPanelRect zero = BuiPanelRect(x: 0.0, y: 0.0, w: 0.0, h: 0.0);

  final double x;
  final double y;
  final double w;
  final double h;

  double get right => x + w;
  double get bottom => y + h;
  double get centerX => x + w / 2.0;
  double get centerY => y + h / 2.0;
  (double, double) get center => (centerX, centerY);

  bool contains(double px, double py) =>
      px >= x && px <= right && py >= y && py <= bottom;

  double lo(BuiSplitAxis axis) => axis == BuiSplitAxis.x ? x : y;
  double len(BuiSplitAxis axis) => axis == BuiSplitAxis.x ? w : h;

  BuiPanelRect inset(double delta) => BuiPanelRect(
    x: x + delta,
    y: y + delta,
    w: math.max(0.0, w - delta * 2.0),
    h: math.max(0.0, h - delta * 2.0),
  );

  BuiPanelRect lerp(BuiPanelRect to, double t) => BuiPanelRect(
    x: x + (to.x - x) * t,
    y: y + (to.y - y) * t,
    w: w + (to.w - w) * t,
    h: h + (to.h - h) * t,
  );

  bool approxEquals(BuiPanelRect other, [double eps = 1e-9]) =>
      (x - other.x).abs() < eps &&
      (y - other.y).abs() < eps &&
      (w - other.w).abs() < eps &&
      (h - other.h).abs() < eps;

  BuiPanelRect copyWith({double? x, double? y, double? w, double? h}) =>
      BuiPanelRect(
        x: x ?? this.x,
        y: y ?? this.y,
        w: w ?? this.w,
        h: h ?? this.h,
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'x': x,
    'y': y,
    'w': w,
    'h': h,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelRect &&
          other.x == x &&
          other.y == y &&
          other.w == w &&
          other.h == h);

  @override
  int get hashCode => Object.hash(x, y, w, h);

  @override
  String toString() => 'BuiPanelRect(x: $x, y: $y, w: $w, h: $h)';
}

/// Split orientation axis (`Axis` in `model/types.rs`).
enum BuiSplitAxis {
  /// Horizontal row split (children placed left-to-right).
  x,

  /// Vertical column split (children placed top-to-bottom).
  y;

  BuiSplitAxis get cross => this == x ? y : x;

  String toJson() => name;

  static BuiSplitAxis fromJson(String value) => switch (value.toLowerCase()) {
    'x' => BuiSplitAxis.x,
    'y' => BuiSplitAxis.y,
    _ => throw FormatException('Unknown split axis "$value"'),
  };
}

/// Edge of a panel or container for splitting/docking (`Edge` in `model/types.rs`).
enum BuiPanelEdge {
  left,
  right,
  top,
  bottom;

  BuiSplitAxis get axis => switch (this) {
    BuiPanelEdge.left || BuiPanelEdge.right => BuiSplitAxis.x,
    BuiPanelEdge.top || BuiPanelEdge.bottom => BuiSplitAxis.y,
  };

  bool get isBefore => this == BuiPanelEdge.left || this == BuiPanelEdge.top;

  String toJson() => name;

  static BuiPanelEdge fromJson(String value) => switch (value.toLowerCase()) {
    'left' => BuiPanelEdge.left,
    'right' => BuiPanelEdge.right,
    'top' => BuiPanelEdge.top,
    'bottom' => BuiPanelEdge.bottom,
    _ => throw FormatException('Unknown panel edge "$value"'),
  };
}

/// Layer in which a floating panel lives (`FloatingLayer` in `model/types.rs`).
enum BuiFloatingLayer {
  stage,
  overlay;

  String toJson() => name;

  static BuiFloatingLayer fromJson(String value) =>
      switch (value.toLowerCase()) {
        'stage' => BuiFloatingLayer.stage,
        'overlay' => BuiFloatingLayer.overlay,
        _ => throw FormatException('Unknown floating layer "$value"'),
      };
}

/// Sealed tree node in a [BuiLayoutDocument] (`Node` in `model/types.rs`).
@immutable
sealed class BuiLayoutNode {
  const BuiLayoutNode({required this.id});

  final String id;

  bool get isStage => this is BuiStageNode;

  Map<String, Object?> toJson();

  static BuiLayoutNode fromJson(Map<String, Object?> json) {
    final kind = _optionalString(json, 'kind', 'BuiLayoutNode');
    return switch (kind) {
      'split' => BuiSplitNode.fromJson(json),
      'panel' => BuiPanelNode.fromJson(json),
      'stage' => BuiStageNode.fromJson(json),
      _ => throw FormatException('Unknown layout node kind "$kind"'),
    };
  }
}

/// Split container dividing space along [axis] (`SplitNode` in `model/types.rs`).
@immutable
final class BuiSplitNode extends BuiLayoutNode {
  BuiSplitNode({
    required super.id,
    required this.axis,
    required List<double> weights,
    required List<BuiLayoutNode> children,
  }) : weights = List<double>.unmodifiable(weights),
       children = List<BuiLayoutNode>.unmodifiable(children);

  factory BuiSplitNode.fromJson(Map<String, Object?> json) {
    final rawWeightList = _optionalList(json, 'weights', 'BuiSplitNode');
    final rawWeights = <double>[];
    for (var i = 0; i < rawWeightList.length; i++) {
      final w = rawWeightList[i];
      if (w is! num) {
        throw FormatException(
          'Expected number at "weights[$i]" in BuiSplitNode, got ${w.runtimeType}.',
        );
      }
      rawWeights.add(w.toDouble());
    }
    final rawChildList = _optionalList(json, 'children', 'BuiSplitNode');
    final rawChildren = <BuiLayoutNode>[
      for (var i = 0; i < rawChildList.length; i++)
        BuiLayoutNode.fromJson(
          _requireMap(rawChildList[i], 'children[$i]', 'BuiSplitNode'),
        ),
    ];
    return BuiSplitNode(
      id: _requireString(json, 'id', 'BuiSplitNode'),
      axis: BuiSplitAxis.fromJson(_requireString(json, 'axis', 'BuiSplitNode')),
      weights: rawWeights,
      children: rawChildren,
    );
  }

  final BuiSplitAxis axis;
  final List<double> weights;
  final List<BuiLayoutNode> children;

  /// Normalized weight ratios summing to `1.0`.
  List<double> get ratios {
    if (weights.isEmpty) {
      return const <double>[];
    }
    var total = 0.0;
    for (final w in weights) {
      total += w;
    }
    if (total <= 0.0 || !total.isFinite) {
      final equal = 1.0 / weights.length;
      return List<double>.filled(weights.length, equal);
    }
    return weights.map((double w) => w / total).toList(growable: false);
  }

  BuiSplitNode copyWith({
    String? id,
    BuiSplitAxis? axis,
    List<double>? weights,
    List<BuiLayoutNode>? children,
  }) => BuiSplitNode(
    id: id ?? this.id,
    axis: axis ?? this.axis,
    weights: weights ?? this.weights,
    children: children ?? this.children,
  );

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'split',
    'id': id,
    'axis': axis.toJson(),
    'weights': weights,
    'children': children.map((BuiLayoutNode c) => c.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSplitNode &&
          other.id == id &&
          other.axis == axis &&
          _kListEq.equals(other.weights, weights) &&
          _kListEq.equals(other.children, children));

  @override
  int get hashCode =>
      Object.hash(id, axis, _kListEq.hash(weights), _kListEq.hash(children));

  @override
  String toString() =>
      'BuiSplitNode(id: $id, axis: $axis, weights: $weights, children: ${children.length})';
}

/// Tabbed panel leaf holding one or more view IDs (`PanelNode` in `model/types.rs`).
@immutable
final class BuiPanelNode extends BuiLayoutNode {
  BuiPanelNode({
    required super.id,
    required List<String> views,
    required this.selected,
  }) : views = List<String>.unmodifiable(views);

  factory BuiPanelNode.fromJson(Map<String, Object?> json) {
    final views = _optionalStringList(json, 'views', 'BuiPanelNode');
    return BuiPanelNode(
      id: _requireString(json, 'id', 'BuiPanelNode'),
      views: views,
      selected:
          _optionalString(json, 'selected', 'BuiPanelNode') ??
          (views.isNotEmpty ? views.first : ''),
    );
  }

  final List<String> views;
  final String selected;

  /// Alias for [selected], representing the active tab's view ID.
  String get activeView => selected;

  BuiPanelNode copyWith({String? id, List<String>? views, String? selected}) =>
      BuiPanelNode(
        id: id ?? this.id,
        views: views ?? this.views,
        selected: selected ?? this.selected,
      );

  /// Serializes as a tagged [BuiLayoutNode] (`kind: "panel"`).
  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'panel',
    'id': id,
    'views': views,
    'selected': selected,
  };

  /// Serializes without the `"kind"` discriminator, matching upstream
  /// `FloatingPanel.panel` and `HiddenPanel.panel` in `layout.json`.
  Map<String, Object?> toUntaggedJson() => <String, Object?>{
    'id': id,
    'views': views,
    'selected': selected,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelNode &&
          other.id == id &&
          other.selected == selected &&
          _kListEq.equals(other.views, views));

  @override
  int get hashCode => Object.hash(id, selected, _kListEq.hash(views));

  @override
  String toString() =>
      'BuiPanelNode(id: $id, views: $views, selected: $selected)';
}

/// Central stage area that persists even when empty (`StageNode` in `model/types.rs`).
@immutable
final class BuiStageNode extends BuiLayoutNode {
  const BuiStageNode({required super.id, this.child});

  factory BuiStageNode.fromJson(Map<String, Object?> json) {
    final rawChild = json['child'];
    return BuiStageNode(
      id: _requireString(json, 'id', 'BuiStageNode'),
      child: rawChild == null
          ? null
          : BuiLayoutNode.fromJson(
              _requireMap(rawChild, 'child', 'BuiStageNode'),
            ),
    );
  }

  final BuiLayoutNode? child;

  BuiStageNode copyWith({
    String? id,
    BuiLayoutNode? child,
    bool clearChild = false,
  }) => BuiStageNode(
    id: id ?? this.id,
    child: clearChild ? null : (child ?? this.child),
  );

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'stage',
    'id': id,
    if (child != null) 'child': child!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiStageNode && other.id == id && other.child == child);

  @override
  int get hashCode => Object.hash(id, child);

  @override
  String toString() => 'BuiStageNode(id: $id, child: $child)';
}

/// Floating panel with normalized [rect], z-order [z], and [layer]
/// (`FloatingPanel` in `model/types.rs`).
@immutable
class BuiFloatingPanel {
  const BuiFloatingPanel({
    required this.panel,
    required this.rect,
    required this.z,
    required this.layer,
  });

  factory BuiFloatingPanel.fromJson(Map<String, Object?> json) {
    return BuiFloatingPanel(
      panel: BuiPanelNode.fromJson(
        _requireMap(json['panel'], 'panel', 'BuiFloatingPanel'),
      ),
      rect: BuiPanelRect.fromJson(
        _requireMap(json['rect'], 'rect', 'BuiFloatingPanel'),
      ),
      z: _optionalInt(json, 'z', 'BuiFloatingPanel', 1),
      layer: BuiFloatingLayer.fromJson(
        _requireString(json, 'layer', 'BuiFloatingPanel'),
      ),
    );
  }

  final BuiPanelNode panel;
  final BuiPanelRect rect;
  final int z;
  final BuiFloatingLayer layer;

  BuiFloatingPanel copyWith({
    BuiPanelNode? panel,
    BuiPanelRect? rect,
    int? z,
    BuiFloatingLayer? layer,
  }) => BuiFloatingPanel(
    panel: panel ?? this.panel,
    rect: rect ?? this.rect,
    z: z ?? this.z,
    layer: layer ?? this.layer,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'panel': panel.toUntaggedJson(),
    'rect': rect.toJson(),
    'z': z,
    'layer': layer.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiFloatingPanel &&
          other.panel == panel &&
          other.rect == rect &&
          other.z == z &&
          other.layer == layer);

  @override
  int get hashCode => Object.hash(panel, rect, z, layer);
}

/// Recorded restore destination for a hidden panel (`RestoreTarget` in `model/types.rs`).
@immutable
sealed class BuiRestoreTarget {
  const BuiRestoreTarget();

  Map<String, Object?> toJson();

  static BuiRestoreTarget fromJson(Map<String, Object?> json) {
    final kind = _optionalString(json, 'kind', 'BuiRestoreTarget');
    return switch (kind) {
      'floating' => BuiRestoreFloating(
        rect: BuiPanelRect.fromJson(
          _requireMap(json['rect'], 'rect', 'BuiRestoreFloating'),
        ),
        layer: BuiFloatingLayer.fromJson(
          _requireString(json, 'layer', 'BuiRestoreFloating'),
        ),
      ),
      'docked' => BuiRestoreDocked(
        beside: _requireString(json, 'beside', 'BuiRestoreDocked'),
        edge: BuiPanelEdge.fromJson(
          _requireString(json, 'edge', 'BuiRestoreDocked'),
        ),
        share: _requireDouble(json, 'share', 'BuiRestoreDocked'),
      ),
      'tab' => BuiRestoreTab(
        panel: _requireString(json, 'panel', 'BuiRestoreTab'),
      ),
      _ => throw FormatException('Unknown restore target kind "$kind"'),
    };
  }
}

/// Restores a hidden panel as a floating window at [rect] on [layer].
@immutable
final class BuiRestoreFloating extends BuiRestoreTarget {
  const BuiRestoreFloating({required this.rect, required this.layer});

  final BuiPanelRect rect;
  final BuiFloatingLayer layer;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'floating',
    'rect': rect.toJson(),
    'layer': layer.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiRestoreFloating &&
          other.rect == rect &&
          other.layer == layer);

  @override
  int get hashCode => Object.hash(rect, layer);
}

/// Restores a hidden panel docked beside node [beside] along [edge] with [share].
@immutable
final class BuiRestoreDocked extends BuiRestoreTarget {
  const BuiRestoreDocked({
    required this.beside,
    required this.edge,
    required this.share,
  });

  final String beside;
  final BuiPanelEdge edge;
  final double share;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'docked',
    'beside': beside,
    'edge': edge.toJson(),
    'share': share,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiRestoreDocked &&
          other.beside == beside &&
          other.edge == edge &&
          other.share == share);

  @override
  int get hashCode => Object.hash(beside, edge, share);
}

/// Restores a hidden panel's views as tabs inside the existing panel [panel].
@immutable
final class BuiRestoreTab extends BuiRestoreTarget {
  const BuiRestoreTab({required this.panel});

  final String panel;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'kind': 'tab',
    'panel': panel,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiRestoreTab && other.panel == panel);

  @override
  int get hashCode => panel.hashCode;
}

/// Hidden panel paired with its restore target (`HiddenPanel` in `model/types.rs`).
@immutable
class BuiHiddenPanel {
  const BuiHiddenPanel({required this.panel, required this.restore});

  factory BuiHiddenPanel.fromJson(Map<String, Object?> json) {
    return BuiHiddenPanel(
      panel: BuiPanelNode.fromJson(
        _requireMap(json['panel'], 'panel', 'BuiHiddenPanel'),
      ),
      restore: BuiRestoreTarget.fromJson(
        _requireMap(json['restore'], 'restore', 'BuiHiddenPanel'),
      ),
    );
  }

  final BuiPanelNode panel;
  final BuiRestoreTarget restore;

  BuiHiddenPanel copyWith({BuiPanelNode? panel, BuiRestoreTarget? restore}) =>
      BuiHiddenPanel(
        panel: panel ?? this.panel,
        restore: restore ?? this.restore,
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'panel': panel.toUntaggedJson(),
    'restore': restore.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiHiddenPanel &&
          other.panel == panel &&
          other.restore == restore);

  @override
  int get hashCode => Object.hash(panel, restore);
}

/// Serialized record for a view instance (`ViewRecord` in `model/types.rs`).
@immutable
class BuiViewInstance {
  const BuiViewInstance({required this.type, this.params, this.title});

  factory BuiViewInstance.fromJson(Map<String, Object?> json) {
    return BuiViewInstance(
      type: _requireString(json, 'type', 'BuiViewInstance'),
      params: json['params'],
      title: _optionalString(json, 'title', 'BuiViewInstance'),
    );
  }

  final String type;
  final Object? params;
  final String? title;

  BuiViewInstance copyWith({
    String? type,
    Object? params,
    bool clearParams = false,
    String? title,
    bool clearTitle = false,
  }) => BuiViewInstance(
    type: type ?? this.type,
    params: clearParams ? null : (params ?? this.params),
    title: clearTitle ? null : (title ?? this.title),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    if (params != null) 'params': params,
    if (title != null) 'title': title,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiViewInstance &&
          other.type == type &&
          other.title == title &&
          _kDeepEq.equals(other.params, params));

  @override
  int get hashCode => Object.hash(type, title, _kDeepEq.hash(params));

  @override
  String toString() => 'BuiViewInstance(type: $type, title: $title)';
}

/// Saved named camera framing preset (`Framing` in `model/types.rs`).
@immutable
class BuiFraming {
  BuiFraming({
    required this.id,
    required this.name,
    required List<String> frame,
  }) : frame = List<String>.unmodifiable(frame);

  factory BuiFraming.fromJson(Map<String, Object?> json) {
    return BuiFraming(
      id: _requireString(json, 'id', 'BuiFraming'),
      name: _requireString(json, 'name', 'BuiFraming'),
      frame: _optionalStringList(json, 'frame', 'BuiFraming'),
    );
  }

  final String id;
  final String name;
  final List<String> frame;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'frame': frame,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiFraming &&
          other.id == id &&
          other.name == name &&
          _kListEq.equals(other.frame, frame));

  @override
  int get hashCode => Object.hash(id, name, _kListEq.hash(frame));
}

/// Serialized camera framing & presets state (`NavigationState` in `model/types.rs`).
@immutable
class BuiNavigationState {
  BuiNavigationState({
    List<String> frame = const <String>[],
    List<BuiFraming> framings = const <BuiFraming>[],
  }) : frame = List<String>.unmodifiable(frame),
       framings = List<BuiFraming>.unmodifiable(framings);

  factory BuiNavigationState.fromJson(Map<String, Object?> json) {
    final rawFramings = _optionalList(json, 'framings', 'BuiNavigationState');
    return BuiNavigationState(
      frame: _optionalStringList(json, 'frame', 'BuiNavigationState'),
      framings: <BuiFraming>[
        for (var i = 0; i < rawFramings.length; i++)
          BuiFraming.fromJson(
            _requireMap(rawFramings[i], 'framings[$i]', 'BuiNavigationState'),
          ),
      ],
    );
  }

  final List<String> frame;
  final List<BuiFraming> framings;

  Map<String, Object?> toJson() => <String, Object?>{
    'frame': frame,
    'framings': framings.map((BuiFraming f) => f.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiNavigationState &&
          _kListEq.equals(other.frame, frame) &&
          _kListEq.equals(other.framings, framings));

  @override
  int get hashCode =>
      Object.hash(_kListEq.hash(frame), _kListEq.hash(framings));
}

/// Complete serializable panel workspace document (`LayoutDocument` in `model/types.rs`).
@immutable
class BuiLayoutDocument {
  BuiLayoutDocument({
    this.schema = currentSchema,
    this.version,
    this.root,
    List<BuiFloatingPanel> floating = const <BuiFloatingPanel>[],
    List<BuiHiddenPanel> hidden = const <BuiHiddenPanel>[],
    Map<String, BuiViewInstance> views = const <String, BuiViewInstance>{},
    this.navigation,
  }) : floating = List<BuiFloatingPanel>.unmodifiable(floating),
       hidden = List<BuiHiddenPanel>.unmodifiable(hidden),
       views = Map<String, BuiViewInstance>.unmodifiable(views);

  factory BuiLayoutDocument.empty({String? version}) =>
      BuiLayoutDocument(schema: currentSchema, version: version);

  factory BuiLayoutDocument.fromJson(Map<String, Object?> json) {
    final rawRoot = json['root'];
    final rawFloating = _optionalList(json, 'floating', 'BuiLayoutDocument');
    final rawHidden = _optionalList(json, 'hidden', 'BuiLayoutDocument');
    final rawViewsObj = json['views'];
    final rawViews = rawViewsObj == null
        ? const <String, Object?>{}
        : _requireMap(rawViewsObj, 'views', 'BuiLayoutDocument');
    final rawNav = json['navigation'];

    return BuiLayoutDocument(
      schema: _optionalInt(json, 'schema', 'BuiLayoutDocument', currentSchema),
      version: _optionalString(json, 'version', 'BuiLayoutDocument'),
      root: rawRoot == null
          ? null
          : BuiLayoutNode.fromJson(
              _requireMap(rawRoot, 'root', 'BuiLayoutDocument'),
            ),
      floating: <BuiFloatingPanel>[
        for (var i = 0; i < rawFloating.length; i++)
          BuiFloatingPanel.fromJson(
            _requireMap(rawFloating[i], 'floating[$i]', 'BuiLayoutDocument'),
          ),
      ],
      hidden: <BuiHiddenPanel>[
        for (var i = 0; i < rawHidden.length; i++)
          BuiHiddenPanel.fromJson(
            _requireMap(rawHidden[i], 'hidden[$i]', 'BuiLayoutDocument'),
          ),
      ],
      views: <String, BuiViewInstance>{
        for (final MapEntry<String, Object?> entry in rawViews.entries)
          entry.key: BuiViewInstance.fromJson(
            _requireMap(
              entry.value,
              'views["${entry.key}"]',
              'BuiLayoutDocument',
            ),
          ),
      },
      navigation: rawNav == null
          ? null
          : BuiNavigationState.fromJson(
              _requireMap(rawNav, 'navigation', 'BuiLayoutDocument'),
            ),
    );
  }

  factory BuiLayoutDocument.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Layout document JSON must be an object.');
    }
    return BuiLayoutDocument.fromJson(decoded);
  }

  static const int currentSchema = 1;

  final int schema;
  final String? version;
  final BuiLayoutNode? root;
  final List<BuiFloatingPanel> floating;
  final List<BuiHiddenPanel> hidden;
  final Map<String, BuiViewInstance> views;
  final BuiNavigationState? navigation;

  BuiLayoutDocument copyWith({
    int? schema,
    String? version,
    bool clearVersion = false,
    BuiLayoutNode? root,
    bool clearRoot = false,
    List<BuiFloatingPanel>? floating,
    List<BuiHiddenPanel>? hidden,
    Map<String, BuiViewInstance>? views,
    BuiNavigationState? navigation,
    bool clearNavigation = false,
  }) => BuiLayoutDocument(
    schema: schema ?? this.schema,
    version: clearVersion ? null : (version ?? this.version),
    root: clearRoot ? null : (root ?? this.root),
    floating: floating ?? this.floating,
    hidden: hidden ?? this.hidden,
    views: views ?? this.views,
    navigation: clearNavigation ? null : (navigation ?? this.navigation),
  );

  Map<String, Object?> toJson() {
    final sortedKeys = views.keys.toList()..sort();
    return <String, Object?>{
      'schema': schema,
      if (version != null) 'version': version,
      'root': root?.toJson(),
      'floating': floating.map((BuiFloatingPanel f) => f.toJson()).toList(),
      'hidden': hidden.map((BuiHiddenPanel h) => h.toJson()).toList(),
      'views': <String, Object?>{
        for (final String key in sortedKeys) key: views[key]!.toJson(),
      },
      if (navigation != null) 'navigation': navigation!.toJson(),
    };
  }

  String toJsonString({bool pretty = false}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJson())
      : jsonEncode(toJson());

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiLayoutDocument &&
          other.schema == schema &&
          other.version == version &&
          other.root == root &&
          other.navigation == navigation &&
          _kListEq.equals(other.floating, floating) &&
          _kListEq.equals(other.hidden, hidden) &&
          _kDeepEq.equals(other.views, views));

  @override
  int get hashCode => Object.hash(
    schema,
    version,
    root,
    navigation,
    _kListEq.hash(floating),
    _kListEq.hash(hidden),
    _kDeepEq.hash(views),
  );
}

/// Placement rules controlling where a view or panel may live and whether it
/// may be split (`Allow` in `model/types.rs` extended with `split`).
@immutable
class BuiPanelAllow {
  const BuiPanelAllow({
    this.stage = true,
    this.dock = true,
    this.float = true,
    this.split = true,
  });

  /// Allow placement inside the central [BuiStageNode].
  final bool stage;

  /// Allow docking in side regions outside the stage (upstream `Allow.side`).
  final bool dock;

  /// Allow floating as an overlay or stage-scoped floating window.
  final bool float;

  /// Allow splitting or docking beside another panel along an edge.
  final bool split;

  /// Alias matching upstream `Allow.side`.
  bool get side => dock;

  /// Alias matching upstream `Allow.floating`.
  bool get floating => float;

  BuiPanelAllow copyWith({bool? stage, bool? dock, bool? float, bool? split}) =>
      BuiPanelAllow(
        stage: stage ?? this.stage,
        dock: dock ?? this.dock,
        float: float ?? this.float,
        split: split ?? this.split,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelAllow &&
          other.stage == stage &&
          other.dock == dock &&
          other.float == float &&
          other.split == split);

  @override
  int get hashCode => Object.hash(stage, dock, float, split);
}

/// Desired placement strategy when opening a view (`Placement` in `model/types.rs`).
@immutable
sealed class BuiPanelPlacement {
  const BuiPanelPlacement();

  const factory BuiPanelPlacement.stage() = BuiPlacementStage;
  const factory BuiPanelPlacement.float() = BuiPlacementFloat;
  const factory BuiPanelPlacement.side() = BuiPlacementSide;
  const factory BuiPanelPlacement.tab() = BuiPlacementTab;
  const factory BuiPanelPlacement.beside({
    required String beside,
    required BuiPanelEdge edge,
    double? share,
  }) = BuiPlacementBeside;
  const factory BuiPanelPlacement.into({required String panel, int? index}) =
      BuiPlacementInto;
  const factory BuiPanelPlacement.floatAt({
    required BuiPanelRect rect,
    BuiFloatingLayer? layer,
  }) = BuiPlacementFloatAt;
}

/// Places a newly opened view inside the central [BuiStageNode].
@immutable
final class BuiPlacementStage extends BuiPanelPlacement {
  const BuiPlacementStage();

  @override
  bool operator ==(Object other) => other is BuiPlacementStage;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Opens a view as a floating panel at a cascaded default position.
@immutable
final class BuiPlacementFloat extends BuiPanelPlacement {
  const BuiPlacementFloat();

  @override
  bool operator ==(Object other) => other is BuiPlacementFloat;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Docks a newly opened view in a side region outside the stage.
@immutable
final class BuiPlacementSide extends BuiPanelPlacement {
  const BuiPlacementSide();

  @override
  bool operator ==(Object other) => other is BuiPlacementSide;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Opens a view as a new tab inside the currently focused panel.
@immutable
final class BuiPlacementTab extends BuiPanelPlacement {
  const BuiPlacementTab();

  @override
  bool operator ==(Object other) => other is BuiPlacementTab;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Docks a newly opened view beside node [beside] along [edge] with optional [share].
@immutable
final class BuiPlacementBeside extends BuiPanelPlacement {
  const BuiPlacementBeside({
    required this.beside,
    required this.edge,
    this.share,
  });

  final String beside;
  final BuiPanelEdge edge;
  final double? share;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPlacementBeside &&
          other.beside == beside &&
          other.edge == edge &&
          other.share == share);

  @override
  int get hashCode => Object.hash(beside, edge, share);
}

/// Inserts a newly opened view as a tab inside [panel] at optional [index].
@immutable
final class BuiPlacementInto extends BuiPanelPlacement {
  const BuiPlacementInto({required this.panel, this.index});

  final String panel;
  final int? index;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPlacementInto &&
          other.panel == panel &&
          other.index == index);

  @override
  int get hashCode => Object.hash(panel, index);
}

/// Opens a view as a floating panel at explicit normalized [rect] and optional [layer].
@immutable
final class BuiPlacementFloatAt extends BuiPanelPlacement {
  const BuiPlacementFloatAt({required this.rect, this.layer});

  final BuiPanelRect rect;
  final BuiFloatingLayer? layer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPlacementFloatAt &&
          other.rect == rect &&
          other.layer == layer);

  @override
  int get hashCode => Object.hash(rect, layer);
}

/// Dock target for inserting a panel (`DockTarget` in `model/document.rs`).
@immutable
sealed class BuiDockTarget {
  const BuiDockTarget();

  const factory BuiDockTarget.beside({
    required String beside,
    required BuiPanelEdge edge,
    double? share,
  }) = BuiDockBeside;

  const factory BuiDockTarget.into({required String panel, int? index}) =
      BuiDockInto;
}

/// Docks a panel beside target node [beside] along [edge] with optional [share].
@immutable
final class BuiDockBeside extends BuiDockTarget {
  const BuiDockBeside({required this.beside, required this.edge, this.share});

  final String beside;
  final BuiPanelEdge edge;
  final double? share;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiDockBeside &&
          other.beside == beside &&
          other.edge == edge &&
          other.share == share);

  @override
  int get hashCode => Object.hash(beside, edge, share);
}

/// Merges a panel's views as tabs into target [panel] at optional [index].
@immutable
final class BuiDockInto extends BuiDockTarget {
  const BuiDockInto({required this.panel, this.index});

  final String panel;
  final int? index;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiDockInto && other.panel == panel && other.index == index);

  @override
  int get hashCode => Object.hash(panel, index);
}

/// Tab bar visibility mode for a view type (`TabbarMode` in `model/types.rs`).
enum BuiTabbarMode { always, auto, never, overlay }

/// Content scaling policy when a panel shrinks below `minSize` (`Scaling` in `model/types.rs`).
enum BuiPanelScaling { interactive, inert, off }

/// Who owns pointer/scroll gestures inside a view's body (`GestureOwner` in `model/types.rs`).
enum BuiGestureOwner { content, workspace, exclusive }

/// Behavioral rules for a registered view type (`ViewRules` in `model/types.rs`).
@immutable
class BuiViewRules {
  const BuiViewRules({
    this.placement,
    this.allow = const BuiPanelAllow(),
    this.singleton = false,
    this.closable,
    this.tabbar = BuiTabbarMode.always,
    this.minSize,
    this.scaling = BuiPanelScaling.interactive,
    this.gestures = BuiGestureOwner.content,
  });

  final BuiPanelPlacement? placement;
  final BuiPanelAllow allow;
  final bool singleton;
  final bool? closable;
  final BuiTabbarMode tabbar;
  final (double, double)? minSize;
  final BuiPanelScaling scaling;
  final BuiGestureOwner gestures;

  bool get isClosable => closable ?? true;

  BuiViewRules copyWith({
    BuiPanelPlacement? placement,
    BuiPanelAllow? allow,
    bool? singleton,
    bool? closable,
    BuiTabbarMode? tabbar,
    (double, double)? minSize,
    BuiPanelScaling? scaling,
    BuiGestureOwner? gestures,
  }) => BuiViewRules(
    placement: placement ?? this.placement,
    allow: allow ?? this.allow,
    singleton: singleton ?? this.singleton,
    closable: closable ?? this.closable,
    tabbar: tabbar ?? this.tabbar,
    minSize: minSize ?? this.minSize,
    scaling: scaling ?? this.scaling,
    gestures: gestures ?? this.gestures,
  );
}

/// High-level storage location of a panel inside a document (`Where` in `model/document.rs`).
enum BuiPanelLocationKind { docked, floating, hidden }

/// Resolved location of a panel in a [BuiLayoutDocument].
@immutable
class BuiPanelLocation {
  const BuiPanelLocation({
    required this.panel,
    required this.kind,
    this.floatingPanel,
    this.restoreTarget,
  });

  final BuiPanelNode panel;
  final BuiPanelLocationKind kind;
  final BuiFloatingPanel? floatingPanel;
  final BuiRestoreTarget? restoreTarget;
}

/// Logical workspace region for placement rule checks (`Region` in `workspace.rs`).
enum BuiPanelRegion { stage, side, floating }
