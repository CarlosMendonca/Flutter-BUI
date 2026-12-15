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
import 'package:flutter_bui/flutter_bui.dart';

import '../controller/bui_panel_view_type.dart';
import '../controller/bui_panel_workspace_controller.dart';
import '../controller/bui_workspace_events.dart';
import '../model/bui_layout_builder.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panels_keymap.dart';
import 'bui_panel_workspace.dart';

const String _kDeclaredViewTypePrefix = 'bui-declared:';

String _declaredTypeFor(String viewId) => '$_kDeclaredViewTypePrefix$viewId';

/// Sealed declarative layout node used with [BuiPanelWorkspace.declarative],
/// mirroring upstream `<Row>`, `<Column>`, `<Stage>`, and `<Panel>` markup
/// (`ui/layout.rs`).
@immutable
sealed class BuiPanelLayoutElement {
  const BuiPanelLayoutElement();
}

/// Horizontal split (`<Row>` in `ui/layout.rs`).
@immutable
final class BuiPanelRow extends BuiPanelLayoutElement {
  BuiPanelRow({
    this.id,
    List<double>? weights,
    required List<BuiPanelLayoutElement> children,
  }) : weights = weights == null ? null : List<double>.unmodifiable(weights),
       children = List<BuiPanelLayoutElement>.unmodifiable(children);

  final String? id;
  final List<double>? weights;
  final List<BuiPanelLayoutElement> children;
}

/// Vertical split (`<Column>` in `ui/layout.rs`).
@immutable
final class BuiPanelColumn extends BuiPanelLayoutElement {
  BuiPanelColumn({
    this.id,
    List<double>? weights,
    required List<BuiPanelLayoutElement> children,
  }) : weights = weights == null ? null : List<double>.unmodifiable(weights),
       children = List<BuiPanelLayoutElement>.unmodifiable(children);

  final String? id;
  final List<double>? weights;
  final List<BuiPanelLayoutElement> children;
}

/// Central stage area (`<Stage>` in `ui/layout.rs`).
@immutable
final class BuiPanelStage extends BuiPanelLayoutElement {
  const BuiPanelStage({this.id, this.child});

  final String? id;
  final BuiPanelLayoutElement? child;
}

/// Tabbed panel container (`<Panel>` in `ui/layout.rs`).
///
/// Named [BuiPanelPane] so apps importing both `flutter_bui` (which defines the
/// collapsible `BuiPanel` inspector section) and `flutter_bui_panels` never
/// encounter a symbol collision.
@immutable
final class BuiPanelPane extends BuiPanelLayoutElement {
  BuiPanelPane({this.id, this.selectedIndex, required List<BuiPanelView> views})
    : views = List<BuiPanelView>.unmodifiable(views);

  final String? id;
  final int? selectedIndex;
  final List<BuiPanelView> views;
}

/// Declarative floating panel (`<Float>` in `ui/layout.rs`).
@immutable
class BuiPanelFloat {
  const BuiPanelFloat({required this.rect, required this.panel, this.layer});

  /// Normalized floating rect (`0.0..1.0` of viewport or stage).
  final BuiPanelRect rect;
  final BuiFloatingLayer? layer;
  final BuiPanelPane panel;
}

/// Declarative view tab (`<View>` in `ui/layout.rs`).
@immutable
class BuiPanelView {
  const BuiPanelView({
    required this.id,
    this.title,
    this.icon,
    this.badge,
    this.rules = const BuiViewRules(),
    this.child,
    this.builder,
    this.accessoryBuilder,
    this.menuBuilder,
    this.canClose,
  }) : assert(
         child != null || builder != null,
         'BuiPanelView requires either child or builder.',
       );

  final String id;
  final String? title;
  final BuiIconData? icon;
  final BuiPanelBadge? badge;
  final BuiViewRules rules;
  final Widget? child;
  final BuiPanelViewBuilder? builder;
  final BuiPanelAccessoryBuilder? accessoryBuilder;
  final BuiPanelViewMenuBuilder? menuBuilder;
  final BuiPanelCloseGuard? canClose;
}

class _CompiledDeclaration {
  _CompiledDeclaration({required this.document, required this.views});

  final BuiLayoutDocument document;
  final List<BuiPanelView> views;
}

_CompiledDeclaration _compileDeclaration(
  List<BuiPanelLayoutElement> roots,
  List<BuiPanelFloat> floats,
) {
  final collectedViews = <BuiPanelView>[];

  BuiPanelSpec compilePanel(BuiPanelPane panel, String fallbackId) {
    final specs = <BuiViewSpec>[];
    for (final BuiPanelView v in panel.views) {
      collectedViews.add(v);
      specs.add(
        BuiViewSpec(
          type: _declaredTypeFor(v.id),
          id: v.id,
          title: v.title ?? v.id,
        ),
      );
    }
    return BuiPanelSpec(
      id: panel.id ?? fallbackId,
      views: specs,
      selected: panel.selectedIndex,
    );
  }

  BuiLayoutSpec compileNode(BuiPanelLayoutElement element, String path) {
    return switch (element) {
      BuiPanelRow(:final id, :final weights, :final children) => BuiSplitSpec(
        id: id ?? 'row$path',
        axis: BuiSplitAxis.x,
        weights: weights,
        children: <BuiLayoutSpec>[
          for (var i = 0; i < children.length; i++)
            compileNode(children[i], '$path-$i'),
        ],
      ),
      BuiPanelColumn(:final id, :final weights, :final children) =>
        BuiSplitSpec(
          id: id ?? 'col$path',
          axis: BuiSplitAxis.y,
          weights: weights,
          children: <BuiLayoutSpec>[
            for (var i = 0; i < children.length; i++)
              compileNode(children[i], '$path-$i'),
          ],
        ),
      BuiPanelStage(:final id, :final child) => BuiStageSpec(
        id: id ?? 'stage',
        child: child == null ? null : compileNode(child, '$path-0'),
      ),
      BuiPanelPane() => compilePanel(element, 'panel$path'),
    };
  }

  BuiLayoutSpec? rootSpec;
  if (roots.length == 1) {
    rootSpec = compileNode(roots.first, '-0');
  } else if (roots.length > 1) {
    rootSpec = BuiSplitSpec(
      id: 'root-row',
      axis: BuiSplitAxis.x,
      children: <BuiLayoutSpec>[
        for (var i = 0; i < roots.length; i++) compileNode(roots[i], '-$i'),
      ],
    );
  }

  final floatSpecs = <BuiFloatSpec>[
    for (var i = 0; i < floats.length; i++)
      BuiFloatSpec(
        panel: compilePanel(floats[i].panel, 'float-$i'),
        rect: floats[i].rect,
        layer: floats[i].layer,
      ),
  ];

  final doc = BuiLayoutBuilder.createDocument(
    root: rootSpec,
    floating: floatSpecs,
  );
  return _CompiledDeclaration(document: doc, views: collectedViews);
}

/// Stateful host backing [BuiPanelWorkspace.declarative] (`ui/root.rs`).
class BuiDeclarativePanelWorkspace extends StatefulWidget {
  const BuiDeclarativePanelWorkspace({
    super.key,
    this.controller,
    this.options,
    this.keymap,
    required this.children,
    this.floating = const <BuiPanelFloat>[],
    this.backdrop,
    this.stageEmpty,
    this.empty,
    this.chrome,
    this.showHiddenPanelsTray = true,
    this.showUndoToast = true,
    this.enableKeyboardShortcuts = true,
    this.autofocus = false,
  });

  final BuiPanelWorkspaceController? controller;
  final BuiWorkspaceOptions? options;
  final BuiPanelsKeymap? keymap;
  final List<BuiPanelLayoutElement> children;
  final List<BuiPanelFloat> floating;
  final Widget? backdrop;
  final Widget? stageEmpty;
  final Widget? empty;
  final Widget? chrome;
  final bool showHiddenPanelsTray;
  final bool showUndoToast;
  final bool enableKeyboardShortcuts;
  final bool autofocus;

  @override
  State<BuiDeclarativePanelWorkspace> createState() =>
      _BuiDeclarativePanelWorkspaceState();
}

class _BuiDeclarativePanelWorkspaceState
    extends State<BuiDeclarativePanelWorkspace> {
  BuiPanelWorkspaceController? _ownedController;
  late BuiPanelWorkspaceController _controller;
  final Map<String, BuiPanelView> _latestViews = <String, BuiPanelView>{};

  @override
  void initState() {
    super.initState();
    _mountController();
  }

  void _mountController() {
    final compiled = _compileDeclaration(widget.children, widget.floating);
    _latestViews
      ..clear()
      ..addEntries(
        compiled.views.map(
          (BuiPanelView v) => MapEntry<String, BuiPanelView>(v.id, v),
        ),
      );
    final types = _buildViewTypes(compiled.views);

    if (widget.controller != null) {
      _controller = widget.controller!;
      for (final BuiPanelViewType t in types.values) {
        _controller.registerViewType(t, notify: false);
      }
      if (_controller.rawDocument.root == null &&
          _controller.rawDocument.floating.isEmpty) {
        _controller.setDocument(compiled.document, notify: false);
      }
    } else {
      final base = widget.options ?? BuiWorkspaceOptions();
      final resolvedOptions = BuiWorkspaceOptions(
        floatingLayer: base.floatingLayer,
        navigationMode: base.navigationMode,
        reducedMotion: base.reducedMotion,
        keymap: widget.keymap ?? base.keymap,
        gestureKeys: base.gestureKeys,
        panelMenuMode: base.panelMenuMode,
        panelMenuCustomizer: base.panelMenuCustomizer,
        undoToastDuration: base.undoToastDuration,
        defaultLayout: base.defaultLayout ?? compiled.document,
        initialDocument: base.initialDocument ?? compiled.document,
        persistence: base.persistence,
        persistVersion: base.persistVersion,
        persistDebounce: base.persistDebounce,
        gap: base.gap,
        tabbarHeight: base.tabbarHeight,
        panelMinWidth: base.panelMinWidth,
        detailSize: base.detailSize,
        detailOutlineDepth: base.detailOutlineDepth,
        isMac: base.isMac,
      );
      _ownedController = BuiPanelWorkspaceController(
        types: types,
        options: resolvedOptions,
      );
      _controller = _ownedController!;
    }
    _syncDeclaredViewMetadata(compiled.views, notify: false);
  }

  Map<String, BuiPanelViewType> _buildViewTypes(List<BuiPanelView> views) {
    return <String, BuiPanelViewType>{
      for (final BuiPanelView view in views)
        _declaredTypeFor(view.id): BuiPanelViewType(
          type: _declaredTypeFor(view.id),
          title: view.title ?? view.id,
          icon: view.icon,
          rules: view.rules,
          accessoryBuilder: view.accessoryBuilder,
          menuBuilder: view.menuBuilder,
          builder: (BuildContext context, BuiPanelViewHandle handle) {
            final current = _latestViews[view.id] ?? view;
            if (current.builder != null) {
              return current.builder!(context, handle);
            }
            return current.child ?? const SizedBox.shrink();
          },
        ),
    };
  }

  void _syncDeclaredViewMetadata(
    List<BuiPanelView> views, {
    bool notify = true,
  }) {
    for (final BuiPanelView v in views) {
      if (v.title != null && _controller.titleOf(v.id) != v.title) {
        _controller.setTitle(v.id, v.title!, notify: notify);
      }
      if (v.badge != null || _controller.badgeOf(v.id) != null) {
        _controller.setBadge(v.id, v.badge, notify: notify);
      }
      _controller.setPrimaryCloseGuard(v.id, v.canClose);
    }
  }

  @override
  void didUpdateWidget(BuiDeclarativePanelWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _ownedController?.dispose();
      _ownedController = null;
      _mountController();
      return;
    }
    final compiled = _compileDeclaration(widget.children, widget.floating);
    _latestViews
      ..clear()
      ..addEntries(
        compiled.views.map(
          (BuiPanelView v) => MapEntry<String, BuiPanelView>(v.id, v),
        ),
      );
    final types = _buildViewTypes(compiled.views);
    for (final BuiPanelViewType t in types.values) {
      _controller.registerViewType(t, notify: false);
    }
    _syncDeclaredViewMetadata(compiled.views, notify: false);
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BuiPanelWorkspace(
      controller: _controller,
      keymap: widget.keymap,
      backdrop: widget.backdrop,
      stageEmpty: widget.stageEmpty,
      empty: widget.empty,
      chrome: widget.chrome,
      showHiddenPanelsTray: widget.showHiddenPanelsTray,
      showUndoToast: widget.showUndoToast,
      enableKeyboardShortcuts: widget.enableKeyboardShortcuts,
      autofocus: widget.autofocus,
    );
  }
}
