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

import 'package:meta/meta.dart';

import 'bui_layout_document.dart';
import 'bui_layout_tree.dart';
import 'bui_layout_types.dart';

/// Error kinds thrown when compiling an invalid [BuiLayoutSpec]
/// (`LayoutError` in `model/builder.rs`).
enum BuiLayoutErrorKind { duplicateView, multipleStages, nestedStage }

/// Exception raised by [BuiLayoutBuilder.createDocument] on structural errors.
@immutable
class BuiLayoutError implements Exception {
  const BuiLayoutError(this.kind, [this.viewId]);

  final BuiLayoutErrorKind kind;
  final String? viewId;

  @override
  String toString() => switch (kind) {
    BuiLayoutErrorKind.duplicateView =>
      'BuiPanels: duplicate view id "$viewId"',
    BuiLayoutErrorKind.multipleStages =>
      'BuiPanels: a layout may contain at most one stage',
    BuiLayoutErrorKind.nestedStage =>
      'BuiPanels: a stage cannot contain a nested stage',
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiLayoutError && other.kind == kind && other.viewId == viewId);

  @override
  int get hashCode => Object.hash(kind, viewId);
}

/// Declarative blueprint node for constructing a [BuiLayoutDocument]
/// (`LayoutSpec` in `model/builder.rs`).
@immutable
sealed class BuiLayoutSpec {
  const BuiLayoutSpec();
}

/// Declarative blueprint for a single view instance inside a [BuiPanelSpec].
@immutable
final class BuiViewSpec extends BuiLayoutSpec {
  const BuiViewSpec({required this.type, this.id, this.params, this.title});

  final String type;
  final String? id;
  final Object? params;
  final String? title;

  BuiViewSpec withId(String id) =>
      BuiViewSpec(type: type, id: id, params: params, title: title);

  BuiViewSpec withParams(Object? params) =>
      BuiViewSpec(type: type, id: id, params: params, title: title);

  BuiViewSpec withTitle(String title) =>
      BuiViewSpec(type: type, id: id, params: params, title: title);
}

/// Declarative blueprint for a tabbed [BuiPanelNode] containing one or more [views].
@immutable
final class BuiPanelSpec extends BuiLayoutSpec {
  BuiPanelSpec({required List<BuiViewSpec> views, this.id, this.selected})
    : views = List<BuiViewSpec>.unmodifiable(views);

  final String? id;
  final List<BuiViewSpec> views;
  final int? selected;

  BuiPanelSpec withId(String id) =>
      BuiPanelSpec(id: id, views: views, selected: selected);

  BuiPanelSpec withSelected(int index) =>
      BuiPanelSpec(id: id, views: views, selected: index);
}

/// Declarative blueprint for a [BuiSplitNode] dividing [children] along [axis].
@immutable
final class BuiSplitSpec extends BuiLayoutSpec {
  BuiSplitSpec({
    required this.axis,
    required List<BuiLayoutSpec> children,
    this.id,
    List<double>? weights,
  }) : children = List<BuiLayoutSpec>.unmodifiable(children),
       weights = weights == null ? null : List<double>.unmodifiable(weights);

  final String? id;
  final BuiSplitAxis axis;
  final List<BuiLayoutSpec> children;
  final List<double>? weights;

  BuiSplitSpec withId(String id) =>
      BuiSplitSpec(id: id, axis: axis, children: children, weights: weights);
}

/// Declarative blueprint for a central [BuiStageNode] wrapping an optional [child].
@immutable
final class BuiStageSpec extends BuiLayoutSpec {
  const BuiStageSpec({this.id, this.child});

  final String? id;
  final BuiLayoutSpec? child;
}

/// Declarative blueprint for a floating [panel] positioned at normalized [rect].
@immutable
class BuiFloatSpec {
  const BuiFloatSpec({required this.panel, required this.rect, this.layer});

  final BuiPanelSpec panel;
  final BuiPanelRect rect;
  final BuiFloatingLayer? layer;
}

class _SpecCompiler {
  final Map<String, BuiViewInstance> views = <String, BuiViewInstance>{};
  final Set<String> explicitIds = <String>{};
  final Map<String, int> counters = <String, int>{};
  int stages = 0;

  void collect(BuiLayoutSpec spec) {
    switch (spec) {
      case BuiViewSpec():
        collectView(spec);
      case BuiPanelSpec(:final views):
        for (final BuiViewSpec v in views) {
          collectView(v);
        }
      case BuiSplitSpec(:final children):
        for (final BuiLayoutSpec c in children) {
          collect(c);
        }
      case BuiStageSpec(:final child):
        if (child != null) {
          collect(child);
        }
    }
  }

  void collectView(BuiViewSpec v) {
    if (v.id != null) {
      explicitIds.add(v.id!);
    }
  }

  String nextId(String type) {
    while (true) {
      final n = (counters[type] ?? 0) + 1;
      counters[type] = n;
      final candidate = '$type-$n';
      if (!explicitIds.contains(candidate) && !views.containsKey(candidate)) {
        return candidate;
      }
    }
  }

  String addView(BuiViewSpec spec) {
    final id = spec.id ?? nextId(spec.type);
    if (views.containsKey(id)) {
      throw BuiLayoutError(BuiLayoutErrorKind.duplicateView, id);
    }
    views[id] = BuiViewInstance(
      type: spec.type,
      params: spec.params,
      title: spec.title,
    );
    return id;
  }

  BuiPanelNode compilePanel(
    String? panelId,
    List<BuiViewSpec> specs,
    int selectedIndex,
  ) {
    final ids = specs.map(addView).toList();
    final selected = ids.isEmpty
        ? ''
        : ids[math.min(math.max(selectedIndex, 0), ids.length - 1)];
    return BuiPanelNode(
      id: panelId ?? generatePanelUid('panel'),
      views: ids,
      selected: selected,
    );
  }

  BuiLayoutNode build(BuiLayoutSpec spec, {bool insideStage = false}) {
    switch (spec) {
      case BuiViewSpec():
        return compilePanel(null, <BuiViewSpec>[spec], 0);
      case BuiPanelSpec(:final id, :final views, :final selected):
        return compilePanel(id, views, selected ?? 0);
      case BuiStageSpec(:final id, :final child):
        if (insideStage) {
          throw const BuiLayoutError(BuiLayoutErrorKind.nestedStage);
        }
        stages += 1;
        if (stages > 1) {
          throw const BuiLayoutError(BuiLayoutErrorKind.multipleStages);
        }
        final builtChild = child == null
            ? null
            : build(child, insideStage: true);
        if (builtChild != null && builtChild.isStage) {
          throw const BuiLayoutError(BuiLayoutErrorKind.nestedStage);
        }
        return BuiStageNode(id: id ?? 'stage', child: builtChild);
      case BuiSplitSpec(
        :final id,
        :final axis,
        :final children,
        :final weights,
      ):
        final builtChildren = children
            .map((BuiLayoutSpec c) => build(c, insideStage: insideStage))
            .toList();
        final resolvedWeights =
            weights != null && weights.length == builtChildren.length
            ? weights
            : List<double>.filled(builtChildren.length, 1.0);
        return BuiSplitNode(
          id: id ?? generatePanelUid('split'),
          axis: axis,
          weights: resolvedWeights,
          children: builtChildren,
        );
    }
  }
}

/// Declarative DSL helpers for creating [BuiLayoutDocument] trees
/// (`create_document` and `layout::*` in `model/builder.rs`).
abstract final class BuiLayoutBuilder {
  static BuiViewSpec view(
    String type, {
    String? id,
    Object? params,
    String? title,
  }) => BuiViewSpec(type: type, id: id, params: params, title: title);

  static BuiPanelSpec panel({
    required List<BuiViewSpec> views,
    String? id,
    int? selected,
  }) => BuiPanelSpec(id: id, views: views, selected: selected);

  static BuiSplitSpec split({
    required BuiSplitAxis axis,
    required List<BuiLayoutSpec> children,
    String? id,
    List<double>? weights,
  }) => BuiSplitSpec(id: id, axis: axis, children: children, weights: weights);

  static BuiSplitSpec row({
    required List<BuiLayoutSpec> children,
    String? id,
    List<double>? weights,
  }) =>
      split(axis: BuiSplitAxis.x, children: children, id: id, weights: weights);

  static BuiSplitSpec column({
    required List<BuiLayoutSpec> children,
    String? id,
    List<double>? weights,
  }) =>
      split(axis: BuiSplitAxis.y, children: children, id: id, weights: weights);

  static BuiStageSpec stage({String? id, BuiLayoutSpec? child}) =>
      BuiStageSpec(id: id, child: child);

  static BuiFloatSpec float({
    required BuiPanelSpec panel,
    required BuiPanelRect rect,
    BuiFloatingLayer? layer,
  }) => BuiFloatSpec(panel: panel, rect: rect, layer: layer);

  /// Compiles a [BuiLayoutDocument] with deterministic view IDs and normalized
  /// split weights.
  static BuiLayoutDocument createDocument({
    BuiLayoutSpec? root,
    List<BuiFloatSpec> floating = const <BuiFloatSpec>[],
    String? version,
  }) {
    final compiler = _SpecCompiler();
    if (root != null) {
      compiler.collect(root);
    }
    for (final BuiFloatSpec f in floating) {
      for (final BuiViewSpec v in f.panel.views) {
        compiler.collectView(v);
      }
    }
    final tree = root == null
        ? null
        : normalizeLayoutNode(compiler.build(root));
    final floats = <BuiFloatingPanel>[];
    for (var i = 0; i < floating.length; i++) {
      final f = floating[i];
      floats.add(
        BuiFloatingPanel(
          panel: compiler.compilePanel(
            f.panel.id,
            f.panel.views,
            f.panel.selected ?? 0,
          ),
          rect: clampFloatRect(f.rect),
          z: i + 1,
          layer: f.layer ?? BuiFloatingLayer.overlay,
        ),
      );
    }
    return BuiLayoutDocument(
      schema: BuiLayoutDocument.currentSchema,
      version: version,
      root: tree,
      floating: floats,
      views: compiler.views,
    );
  }
}
