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

import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../model/bui_layout_document.dart';
import '../model/bui_layout_persistence.dart';
import '../model/bui_layout_resize.dart';
import '../model/bui_layout_spatial.dart';
import '../model/bui_layout_tree.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panel_navigation.dart';
import '../nav/bui_panels_keymap.dart';
import 'bui_panel_view_type.dart';
import 'bui_workspace_events.dart';

const int _kMaxClosedTabs = 20;
const (double, double) _kDefaultFloatSize = (560.0, 400.0);
const DeepCollectionEquality _kDeepEq = DeepCollectionEquality();

class _ViewHandleImpl implements BuiPanelViewHandle {
  _ViewHandleImpl(this._controller, this.viewId);

  final BuiPanelWorkspaceController _controller;

  @override
  final String viewId;

  @override
  String get type => _controller.document.views[viewId]?.type ?? '';

  @override
  Object? get params => _controller.document.views[viewId]?.params;

  @override
  String get title => _controller.titleOf(viewId);

  @override
  BuiIconData? get icon => _controller.iconOf(viewId);

  @override
  BuiPanelBadge? get badge => _controller.badgeOf(viewId);

  @override
  double get scale => _controller.scaleOf(viewId);

  @override
  BuiPanelTitlebarMetrics get titlebar => _controller.titlebarOf(viewId);

  @override
  void setTitle(String title) => _controller.setTitle(viewId, title);

  @override
  void setIcon(BuiIconData? icon) => _controller.setIcon(viewId, icon);

  @override
  void setParams(Map<String, Object?> patch) =>
      _controller.setParams(viewId, patch);

  @override
  void setBadge(BuiPanelBadge? badge) => _controller.setBadge(viewId, badge);

  @override
  void focus() => _controller.focusView(viewId);

  @override
  bool close({bool force = false}) =>
      _controller.closeView(viewId, force: force);

  @override
  void hide() => _controller.hidePanel(viewId);

  @override
  VoidCallback addCloseGuard(BuiPanelCloseGuard guard) =>
      _controller.addCloseGuard(viewId, guard);

  @override
  void guardClose(BuiPanelCloseGuard? guard) =>
      _controller.setPrimaryCloseGuard(viewId, guard);

  @override
  void clearCloseGuards() => _controller.clearCloseGuards(viewId);
}

/// Central reactive controller for a `flutter_bui_panels` workspace
/// (`Workspace` in `workspace.rs`).
class BuiPanelWorkspaceController extends ChangeNotifier {
  BuiPanelWorkspaceController({
    Map<String, BuiPanelViewType> types = const <String, BuiPanelViewType>{},
    BuiWorkspaceOptions? options,
  }) : _options = options ?? BuiWorkspaceOptions(),
       _types = Map<String, BuiPanelViewType>.of(types),
       _navigation = BuiPanelNavigationEngine(
         mode: (options ?? BuiWorkspaceOptions()).navigationMode,
         reducedMotion: (options ?? BuiWorkspaceOptions()).reducedMotion,
       ) {
    _keymap = _options.keymap;
    _gestureKeys = _options.gestureKeys;

    final initial =
        _options.initialDocument ??
        _options.defaultLayout ??
        BuiLayoutDocument.empty(version: _options.persistVersion);
    _document = sanitizeLayoutDocument(initial);
    _syncState();
    _navigation.restoreState(_document.navigation, _document.root);
    _navigation.camera.finish();

    final firstPanels = panelsOf(_document.root);
    final initialFocus = firstPanels.isNotEmpty
        ? firstPanels.first.selected
        : (_document.floating.isNotEmpty
              ? _document.floating.first.panel.selected
              : null);
    if (initialFocus != null && initialFocus.isNotEmpty) {
      _setFocusInternal(initialFocus, emitEvent: false);
    }
  }

  final BuiWorkspaceOptions _options;
  final Map<String, BuiPanelViewType> _types;
  final BuiPanelNavigationEngine _navigation;
  late BuiPanelsKeymap _keymap;
  late BuiGestureKeys _gestureKeys;

  BuiLayoutDocument _document = BuiLayoutDocument.empty();
  BuiLayoutEntries _entries = BuiLayoutEntries();
  int _docGeneration = 0;

  String? _focusedPanelId;
  String? _focusedViewId;
  String? _lastStagePanelId;

  final Map<String, BuiIconData> _iconOverrides = <String, BuiIconData>{};
  final Map<String, BuiPanelBadge> _badges = <String, BuiPanelBadge>{};
  final Map<String, double> _scales = <String, double>{};
  final Map<String, double> _insetWidths = <String, double>{};
  final Map<String, List<BuiPanelCloseGuard>> _guards =
      <String, List<BuiPanelCloseGuard>>{};
  final Map<String, BuiPanelCloseGuard> _primaryGuards =
      <String, BuiPanelCloseGuard>{};
  final Map<String, _ViewHandleImpl> _handles = <String, _ViewHandleImpl>{};
  final Map<String, BuiPanelRect> _rememberedFloats = <String, BuiPanelRect>{};

  final List<BuiClosedTabRecord> _closedTabs = <BuiClosedTabRecord>[];
  BuiUndoToastState? _undoToast;
  Timer? _undoToastTimer;
  Timer? _persistTimer;
  int _persistGen = 0;
  int _openCounter = 0;
  bool _shortcutsVisible = false;
  bool _disposed = false;

  (double, double) _viewport = (1280.0, 800.0);

  final StreamController<BuiWorkspaceEvent> _eventController =
      StreamController<BuiWorkspaceEvent>.broadcast();

  // ---------------------------------------------------------------------------
  // Public getters
  // ---------------------------------------------------------------------------

  /// Immutable configuration options passed to this workspace controller.
  BuiWorkspaceOptions get options => _options;

  /// Underlying spatial navigation and free-camera engine.
  BuiPanelNavigationEngine get navigation => _navigation;

  /// Active camera navigation mode (`off`, `docked`, or `free`).
  BuiNavigationMode get navigationMode => _navigation.mode;

  /// Active keyboard shortcut bindings for workspace commands.
  BuiPanelsKeymap get keymap => _keymap;

  /// Active free-camera pointer gesture modifier keys.
  BuiGestureKeys get gestureKeys => _gestureKeys;

  /// Computed layout geometry entries for the current document and viewport.
  BuiLayoutEntries get entries => _entries;

  /// Broadcast stream of workspace lifecycle, focus, and navigation events.
  Stream<BuiWorkspaceEvent> get events => _eventController.stream;

  /// Current layout document including serialized navigation state.
  BuiLayoutDocument get document =>
      _document.copyWith(navigation: _navigation.serializeState());

  /// Raw internal document without re-embedding navigation snapshot.
  BuiLayoutDocument get rawDocument => _document;

  /// ID of the currently focused view, or `null` if no view is focused.
  String? get focusedViewId => _focusedViewId;

  /// ID of the panel containing [focusedViewId], or `null` if none is focused.
  String? get focusedPanelId => _focusedPanelId;

  /// ID of the currently framed layout node, or `null` in overview mode.
  String? get framedNodeId => _navigation.framed;

  /// Current normalized camera viewport rectangle in world coordinates.
  BuiPanelRect get cameraRect => _navigation.cameraRect;

  /// Whether the keyboard shortcuts overlay sheet is currently shown.
  bool get isShortcutsVisible => _shortcutsVisible;

  /// Last reported workspace viewport size `(width, height)` in logical pixels.
  (double, double) get viewportSize => _viewport;

  /// Currently open floating panels in z-order.
  List<BuiFloatingPanel> get floatingPanels => _document.floating;

  /// Panels currently tucked away in the hidden panels tray.
  List<BuiHiddenPanel> get hiddenPanels => _document.hidden;

  /// Whether at least one recently closed tab can be reopened via [undoClose].
  bool get canUndoClose => _closedTabs.isNotEmpty;

  /// Unmodifiable stack of recently closed tabs available for reopening.
  List<BuiClosedTabRecord> get closedTabs =>
      List<BuiClosedTabRecord>.unmodifiable(_closedTabs);

  /// Active undo-close toast payload, or `null` when no toast is visible.
  BuiUndoToastState? get undoToast => _undoToast;

  /// Unmodifiable map of registered view type names to their definitions.
  Map<String, BuiPanelViewType> get registeredTypes =>
      Map<String, BuiPanelViewType>.unmodifiable(_types);

  /// Live metadata snapshots for all views currently present in the document.
  List<BuiPanelViewInfo> get views => <BuiPanelViewInfo>[
    for (final String id in allViewIds(_document))
      if (infoOf(id) case final BuiPanelViewInfo info) info,
  ];

  /// Pixel layout metrics derived from [viewportSize] and [options].
  BuiPixelMetrics get pixelMetrics {
    final pad = _options.gap / 2.0;
    return BuiPixelMetrics(
      width: math.max(1.0, _viewport.$1 - pad * 2.0),
      height: math.max(1.0, _viewport.$2 - pad * 2.0),
      gap: _options.gap,
      tabbarHeight: _options.tabbarHeight,
      panelMinWidth: _options.panelMinWidth,
    );
  }

  // ---------------------------------------------------------------------------
  // View type registry & handles
  // ---------------------------------------------------------------------------

  /// Registers or replaces [viewType] in this controller's type registry.
  ///
  /// Pass `notify: false` when synchronizing declarative view types during
  /// widget lifecycle callbacks (`initState` / `didUpdateWidget`).
  void registerViewType(BuiPanelViewType viewType, {bool notify = true}) {
    _types[viewType.type] = viewType;
    if (notify) {
      notifyListeners();
    }
  }

  /// Removes the view type registered under [type], if present.
  void unregisterViewType(String type) {
    if (_types.remove(type) != null) {
      notifyListeners();
    }
  }

  /// Returns the registered [BuiPanelViewType] for live [viewId], or `null`.
  BuiPanelViewType? viewTypeOf(String viewId) {
    final record = _document.views[viewId];
    if (record == null) {
      return null;
    }
    return _types[record.type];
  }

  /// Looks up a registered [BuiPanelViewType] by its [type] name.
  BuiPanelViewType? viewTypeByName(String type) => _types[type];

  /// Returns the effective [BuiViewRules] for [viewId] (or default rules).
  BuiViewRules rulesOf(String viewId) =>
      viewTypeOf(viewId)?.rules ?? const BuiViewRules();

  /// Returns the stable [BuiPanelViewHandle] passed to [viewId]'s builder.
  BuiPanelViewHandle handleFor(String viewId) =>
      _handles.putIfAbsent(viewId, () => _ViewHandleImpl(this, viewId));

  // ---------------------------------------------------------------------------
  // View metadata & placement inspection
  // ---------------------------------------------------------------------------

  /// Resolves the display title for [viewId] from overrides, its view type, or its type ID.
  String titleOf(String viewId) {
    final record = _document.views[viewId];
    if (record == null) {
      return '';
    }
    if (record.title != null) {
      return record.title!;
    }
    final type = _types[record.type];
    return type != null ? type.resolveTitle(record.params) : record.type;
  }

  /// Returns the effective icon for [viewId] (per-view override or view type icon).
  BuiIconData? iconOf(String viewId) =>
      _iconOverrides[viewId] ?? viewTypeOf(viewId)?.icon;

  /// Returns the current tab badge for [viewId], or `null` if none is set.
  BuiPanelBadge? badgeOf(String viewId) => _badges[viewId];

  /// Returns the last recorded content downscale factor for [viewId].
  double scaleOf(String viewId) => _scales[viewId] ?? 1.0;

  /// Records the measured content scale factor for [viewId] (used by panel chrome).
  void recordViewScale(String viewId, double scale) {
    _scales[viewId] = (scale * 1000.0).round() / 1000.0;
  }

  /// Records the measured overlay titlebar control width for [viewId].
  void recordTitlebarInset(String viewId, double width) {
    _insetWidths[viewId] = width;
  }

  /// Returns overlay titlebar inset metrics for [viewId] when using [BuiTabbarMode.overlay].
  BuiPanelTitlebarMetrics titlebarOf(String viewId) {
    final panel = panelOfView(_document, viewId);
    if (panel == null ||
        panel.views.length != 1 ||
        rulesOf(viewId).tabbar != BuiTabbarMode.overlay) {
      return BuiPanelTitlebarMetrics.zero;
    }
    final measured = _insetWidths[viewId] ?? 24.0;
    return BuiPanelTitlebarMetrics(
      height: _options.tabbarHeight,
      insetEnd: measured + 24.0,
    );
  }

  /// Returns the logical [BuiPanelRegion] (`stage`, `side`, or `floating`) of [panelId].
  BuiPanelRegion regionOf(String panelId, [BuiLayoutDocument? doc]) {
    final d = doc ?? _document;
    if (d.floating.any((BuiFloatingPanel f) => f.panel.id == panelId)) {
      return BuiPanelRegion.floating;
    }
    final stage = findStageNode(d.root);
    if (stage != null && findLayoutNode(stage, panelId) != null) {
      return BuiPanelRegion.stage;
    }
    return BuiPanelRegion.side;
  }

  /// Returns the current [BuiPanelViewPlacement] of [viewId].
  BuiPanelViewPlacement placementOf(String viewId) {
    final panel = panelOfView(_document, viewId);
    if (panel == null) {
      return BuiPanelViewPlacement.docked;
    }
    if (_document.hidden.any((BuiHiddenPanel h) => h.panel.id == panel.id)) {
      return BuiPanelViewPlacement.hidden;
    }
    return switch (regionOf(panel.id)) {
      BuiPanelRegion.floating => BuiPanelViewPlacement.floating,
      BuiPanelRegion.stage => BuiPanelViewPlacement.stage,
      BuiPanelRegion.side => BuiPanelViewPlacement.docked,
    };
  }

  /// Builds a live [BuiPanelViewInfo] snapshot for [viewId], or `null` if absent.
  BuiPanelViewInfo? infoOf(String viewId) {
    final record = _document.views[viewId];
    if (record == null) {
      return null;
    }
    final panel = panelOfView(_document, viewId);
    return BuiPanelViewInfo(
      id: viewId,
      type: record.type,
      params: record.params,
      title: titleOf(viewId),
      panelId: panel?.id,
      placement: placementOf(viewId),
      selected: panel != null && panel.selected == viewId,
    );
  }

  /// Checks whether all [viewIds] are permitted in [region] (and optionally to
  /// split if [isSplit] is `true`) according to [BuiPanelAllow].
  bool isAllowed(
    Iterable<String> viewIds,
    BuiPanelRegion region, {
    bool isSplit = false,
  }) {
    for (final String id in viewIds) {
      final allow = rulesOf(id).allow;
      if (isSplit && !allow.split) {
        return false;
      }
      final ok = switch (region) {
        BuiPanelRegion.stage => allow.stage,
        BuiPanelRegion.side => allow.dock,
        BuiPanelRegion.floating =>
          allow.float && _options.floatingLayer != null,
      };
      if (!ok) {
        return false;
      }
    }
    return true;
  }

  /// Resolves [panelOrViewId] to either a matching panel or the panel owning a view.
  BuiPanelNode? resolvePanel(String panelOrViewId) {
    final loc = locatePanel(_document, panelOrViewId);
    if (loc != null) {
      return loc.panel;
    }
    return panelOfView(_document, panelOrViewId);
  }

  // ---------------------------------------------------------------------------
  // Document lifecycle, viewport & persistence
  // ---------------------------------------------------------------------------

  /// Updates the cached logical viewport dimensions and recomputes layout metrics.
  void updateViewport(double width, double height) {
    if (width <= 0.0 || height <= 0.0) {
      return;
    }
    if ((_viewport.$1 - width).abs() < 0.5 &&
        (_viewport.$2 - height).abs() < 0.5) {
      return;
    }
    _viewport = (width, height);
    _syncState();
    notifyListeners();
  }

  /// Replaces the active keyboard shortcut [keymap].
  ///
  /// Pass `notify: false` when applying an initial or updated keymap during
  /// widget lifecycle hooks (`initState` / `didUpdateWidget`).
  void setKeymap(BuiPanelsKeymap keymap, {bool notify = true}) {
    if (_keymap == keymap) {
      return;
    }
    _keymap = keymap;
    if (notify) {
      notifyListeners();
    }
  }

  /// Replaces the modifier key bindings used for free-camera gestures.
  void setGestureKeys(BuiGestureKeys gestureKeys) {
    if (_gestureKeys == gestureKeys) {
      return;
    }
    _gestureKeys = gestureKeys;
    notifyListeners();
  }

  /// Replaces the active layout document with [next] after sanitizing it.
  ///
  /// Pass `notify: false` when seeding an initial document during widget setup.
  void setDocument(BuiLayoutDocument next, {bool notify = true}) {
    final prepared = sanitizeLayoutDocument(next);
    final nav = prepared.navigation;
    _commit(prepared, notify: notify);
    _navigation.restoreState(nav, _document.root);
    if (notify) {
      notifyListeners();
    }
  }

  /// Loads a persisted layout document if configured via [BuiWorkspaceOptions.persistence].
  Future<bool> loadPersisted({BuiLayoutPersistence? persistence}) async {
    final backend = persistence ?? _options.persistence;
    if (backend == null) {
      return false;
    }
    final loaded = await backend.load(expectedVersion: _options.persistVersion);
    if (loaded == null || _disposed) {
      return false;
    }
    setDocument(loaded);
    return true;
  }

  /// Immediately writes the current document to persistence.
  Future<void> savePersisted({BuiLayoutPersistence? persistence}) async {
    final backend = persistence ?? _options.persistence;
    if (backend == null) {
      return;
    }
    final toSave = document.copyWith(
      version: _options.persistVersion ?? _document.version,
    );
    await backend.save(toSave);
  }

  /// Resets the workspace back to [BuiWorkspaceOptions.defaultLayout] and clears persistence.
  Future<void> reset() async {
    final backend = _options.persistence;
    if (backend != null) {
      await backend.clear();
    }
    if (_disposed) {
      return;
    }
    final next =
        _options.defaultLayout ??
        BuiLayoutDocument.empty(version: _options.persistVersion);
    setDocument(next);
  }

  // ---------------------------------------------------------------------------
  // View & panel mutations
  // ---------------------------------------------------------------------------

  /// Opens a new view of registered [type], or reveals an existing one per
  /// [BuiOpenViewOptions.reuse].
  BuiPanelViewInfo? openView(
    String type, {
    BuiOpenViewOptions options = const BuiOpenViewOptions(),
  }) {
    final def = _types[type];
    if (def == null) {
      return null;
    }
    final reuse = switch (options.reuse) {
      BuiViewReuse.auto =>
        def.rules.singleton ? BuiViewReuse.type : BuiViewReuse.none,
      final BuiViewReuse explicit => explicit,
    };

    final existing = _findExistingView(type, options.params, reuse);
    if (existing != null) {
      _revealView(existing, focus: options.focus);
      return infoOf(existing);
    }

    if (options.id != null && _document.views.containsKey(options.id)) {
      _revealView(options.id!, focus: options.focus);
      return infoOf(options.id!);
    }

    final viewId = options.id ?? generatePanelUid(type);
    final nextViews = Map<String, BuiViewInstance>.of(_document.views)
      ..[viewId] = BuiViewInstance(
        type: type,
        params: options.params,
        title: options.title,
      );
    final withRecord = _document.copyWith(views: nextViews);
    final panel = BuiPanelNode(
      id: generatePanelUid('panel'),
      views: <String>[viewId],
      selected: viewId,
    );
    final placement = options.placement ?? _defaultPlacement(type);
    final next = _placePanel(withRecord, panel, placement);
    _commit(next);

    if (options.focus) {
      final owning = panelOfView(_document, viewId);
      if (owning != null &&
          _document.floating.any(
            (BuiFloatingPanel f) => f.panel.id == owning.id,
          )) {
        final raised = raiseFloatingPanel(_document, owning.id);
        if (raised != _document) {
          _commit(raised, silent: true);
        }
      }
      focusView(viewId);
      _ensureViewVisible(viewId);
    }
    return infoOf(viewId);
  }

  String? _findExistingView(String type, Object? params, BuiViewReuse reuse) {
    if (reuse == BuiViewReuse.none || reuse == BuiViewReuse.auto) {
      return null;
    }
    for (final String id in allViewIds(_document)) {
      final record = _document.views[id];
      if (record == null || record.type != type) {
        continue;
      }
      if (reuse == BuiViewReuse.type) {
        return id;
      }
      if (reuse == BuiViewReuse.params &&
          _kDeepEq.equals(record.params, params)) {
        return id;
      }
    }
    return null;
  }

  void _revealView(String viewId, {required bool focus}) {
    final panel = panelOfView(_document, viewId);
    if (panel == null) {
      return;
    }
    if (_document.hidden.any((BuiHiddenPanel h) => h.panel.id == panel.id)) {
      restorePanel(panel.id);
    }
    var next = selectViewInDocument(_document, viewId);
    if (_document.floating.any(
      (BuiFloatingPanel f) => f.panel.id == panel.id,
    )) {
      next = raiseFloatingPanel(next, panel.id);
    }
    if (next != _document) {
      _commit(next);
    }
    if (focus) {
      focusView(viewId);
    }
    _ensureViewVisible(viewId);
  }

  BuiPanelPlacement _defaultPlacement(String type) {
    final explicit = _types[type]?.rules.placement;
    if (explicit != null) {
      return explicit;
    }
    if (findStageNode(_document.root) != null) {
      return const BuiPlacementStage();
    }
    if (_focusedPanelId != null) {
      return const BuiPlacementTab();
    }
    return const BuiPlacementSide();
  }

  BuiPanelRect _cascadeFloatRect(BuiFloatingLayer layer) {
    final container = _floatContainer(layer);
    final w = math.min(_kDefaultFloatSize.$1, container.w * 0.6);
    final h = math.min(_kDefaultFloatSize.$2, container.h * 0.6);
    final step = (_openCounter % 6) * 28.0;
    _openCounter += 1;
    return clampFloatRect(
      BuiPanelRect(
        x:
            (container.w * 0.5 - w / 2.0 + step - 70.0) /
            math.max(1.0, container.w),
        y:
            (container.h * 0.45 - h / 2.0 + step - 50.0) /
            math.max(1.0, container.h),
        w: w / math.max(1.0, container.w),
        h: h / math.max(1.0, container.h),
      ),
    );
  }

  BuiPanelRect _floatContainer(BuiFloatingLayer layer) {
    if (layer == BuiFloatingLayer.overlay) {
      return BuiPanelRect(x: 0.0, y: 0.0, w: _viewport.$1, h: _viewport.$2);
    }
    final stage = findStageNode(_document.root);
    final stageWorld = stage == null
        ? BuiPanelRect.unit
        : (_entries.rect(stage.id) ?? BuiPanelRect.unit);
    return _navigation.worldToScreen(
      stageWorld,
      viewport: _viewport,
      gap: _options.gap,
    );
  }

  bool _allowedInDoc(
    BuiLayoutDocument doc,
    List<String> viewIds,
    BuiPanelRegion region, {
    bool isSplit = false,
  }) {
    for (final String id in viewIds) {
      final record = doc.views[id];
      final rules = record == null
          ? const BuiViewRules()
          : (_types[record.type]?.rules ?? const BuiViewRules());
      final allow = rules.allow;
      if (isSplit && !allow.split) {
        return false;
      }
      final ok = switch (region) {
        BuiPanelRegion.stage => allow.stage,
        BuiPanelRegion.side => allow.dock,
        BuiPanelRegion.floating =>
          allow.float && _options.floatingLayer != null,
      };
      if (!ok) {
        return false;
      }
    }
    return true;
  }

  BuiLayoutDocument _placePanel(
    BuiLayoutDocument d,
    BuiPanelNode panel,
    BuiPanelPlacement placement,
  ) {
    final views = panel.views;
    final stage = findStageNode(d.root);
    final fl = _options.floatingLayer;
    final focused =
        _focusedPanelId != null && locatePanel(d, _focusedPanelId!) != null
        ? _focusedPanelId
        : null;

    final attempts = <BuiPanelPlacement>[
      placement,
      if (placement is! BuiPlacementSide) const BuiPlacementSide(),
    ];

    for (final BuiPanelPlacement p in attempts) {
      switch (p) {
        case BuiPlacementFloat():
        case BuiPlacementFloatAt():
          if (fl == null || !_allowedInDoc(d, views, BuiPanelRegion.floating)) {
            continue;
          }
          final (layer, rect) = switch (p) {
            BuiPlacementFloatAt(:final rect, :final layer) => (
              layer ?? fl,
              rect,
            ),
            _ => (fl, _cascadeFloatRect(fl)),
          };
          return floatPanelInDocument(d, panel, rect, layer);

        case BuiPlacementBeside(:final beside, :final edge, :final share):
          final targetFound = findLayoutNode(d.root, beside) != null;
          final region =
              (targetFound &&
                  stage != null &&
                  beside != stage.id &&
                  findLayoutNode(stage, beside) != null)
              ? BuiPanelRegion.stage
              : BuiPanelRegion.side;
          if (!_allowedInDoc(d, views, region, isSplit: true)) {
            continue;
          }
          final resolvedBeside = targetFound ? beside : (d.root?.id ?? '');
          return insertPanelInDocument(
            d,
            panel,
            BuiDockBeside(beside: resolvedBeside, edge: edge, share: share),
          );

        case BuiPlacementInto(panel: final String into, :final index):
          final loc = locatePanel(d, into);
          final nodeIsStage = findLayoutNode(d.root, into) is BuiStageNode;
          final region = nodeIsStage
              ? BuiPanelRegion.stage
              : (loc != null ? regionOf(into, d) : BuiPanelRegion.side);
          if (!_allowedInDoc(d, views, region) ||
              (loc == null && !nodeIsStage)) {
            continue;
          }
          return insertPanelInDocument(
            d,
            panel,
            BuiDockInto(panel: into, index: index),
          );

        case BuiPlacementStage():
          if (stage == null) {
            if (focused != null &&
                _allowedInDoc(d, views, regionOf(focused, d))) {
              return insertPanelInDocument(
                d,
                panel,
                BuiDockInto(panel: focused),
              );
            }
            continue;
          }
          if (!_allowedInDoc(d, views, BuiPanelRegion.stage)) {
            continue;
          }
          if (stage.child == null) {
            return insertPanelInDocument(
              d,
              panel,
              BuiDockInto(panel: stage.id),
            );
          }
          final inStage = panelsOf(stage.child);
          String target;
          if (focused != null &&
              inStage.any((BuiPanelNode p) => p.id == focused)) {
            target = focused;
          } else if (_lastStagePanelId != null &&
              inStage.any((BuiPanelNode p) => p.id == _lastStagePanelId)) {
            target = _lastStagePanelId!;
          } else {
            target = inStage.first.id;
          }
          return insertPanelInDocument(d, panel, BuiDockInto(panel: target));

        case BuiPlacementTab():
          if (focused != null &&
              _allowedInDoc(d, views, regionOf(focused, d))) {
            return insertPanelInDocument(d, panel, BuiDockInto(panel: focused));
          }
          if (stage != null && _allowedInDoc(d, views, BuiPanelRegion.stage)) {
            return _placePanel(d, panel, const BuiPlacementStage());
          }

        case BuiPlacementSide():
          final root = d.root;
          if (root == null) {
            if (_allowedInDoc(d, views, BuiPanelRegion.side)) {
              return d.copyWith(root: panel);
            }
            continue;
          }
          if (!_allowedInDoc(d, views, BuiPanelRegion.side)) {
            break;
          }
          if (stage != null && stage.id != root.id) {
            return insertPanelInDocument(
              d,
              panel,
              BuiDockBeside(
                beside: stage.id,
                edge: BuiPanelEdge.right,
                share: 0.25,
              ),
            );
          }
          return insertPanelInDocument(
            d,
            panel,
            BuiDockBeside(
              beside: root.id,
              edge: BuiPanelEdge.right,
              share: stage != null ? 0.25 : 0.35,
            ),
          );
      }
    }

    if (fl != null &&
        d.root != null &&
        _allowedInDoc(d, views, BuiPanelRegion.floating)) {
      return floatPanelInDocument(d, panel, _cascadeFloatRect(fl), fl);
    }
    if (d.root != null) {
      return insertPanelInDocument(
        d,
        panel,
        BuiDockBeside(beside: d.root!.id, edge: BuiPanelEdge.right),
      );
    }
    return d.copyWith(root: panel);
  }

  /// Registers a close guard on [viewId] and returns a disposer callback.
  VoidCallback addCloseGuard(String viewId, BuiPanelCloseGuard guard) {
    final list = _guards.putIfAbsent(viewId, () => <BuiPanelCloseGuard>[]);
    list.add(guard);
    return () {
      _guards[viewId]?.remove(guard);
    };
  }

  /// Sets or clears the primary close guard on [viewId].
  void setPrimaryCloseGuard(String viewId, BuiPanelCloseGuard? guard) {
    if (guard == null) {
      _primaryGuards.remove(viewId);
    } else {
      _primaryGuards[viewId] = guard;
    }
  }

  /// Removes all close guards on [viewId].
  void clearCloseGuards(String viewId) {
    _guards.remove(viewId);
    _primaryGuards.remove(viewId);
  }

  /// Whether [viewId] is allowed to close under its rules and close guards.
  bool canCloseView(String viewId) {
    if (!_document.views.containsKey(viewId)) {
      return false;
    }
    if (!rulesOf(viewId).isClosable) {
      return false;
    }
    final primary = _primaryGuards[viewId];
    if (primary != null && !primary()) {
      return false;
    }
    final guards = _guards[viewId];
    if (guards != null) {
      for (final BuiPanelCloseGuard guard in List<BuiPanelCloseGuard>.of(
        guards,
      )) {
        if (!guard()) {
          return false;
        }
      }
    }
    return true;
  }

  /// Closes [viewId], enforcing `closable` rules and close guards unless [force]
  /// is `true`. Records into the undo stack when [recordUndo] is `true`.
  bool closeView(String viewId, {bool force = false, bool recordUndo = true}) {
    if (!_document.views.containsKey(viewId)) {
      return false;
    }
    if (!force && !canCloseView(viewId)) {
      return false;
    }
    final title = titleOf(viewId);
    final instance = _document.views[viewId];
    final owningPanel = panelOfView(_document, viewId);
    final tabIndex = owningPanel?.views.indexOf(viewId);
    final before = _document;

    final next = closeViewInDocument(_document, viewId);
    _commit(next);

    if (recordUndo) {
      if (_closedTabs.isNotEmpty) {
        _closedTabs[_closedTabs.length - 1] = _closedTabs.last.withoutExact();
      }
      _closedTabs.add(
        BuiClosedTabRecord(
          viewId: viewId,
          title: title,
          instance: instance,
          panelId: owningPanel?.id,
          tabIndex: tabIndex,
          exactGeneration: _docGeneration,
          exactSnapshot: before,
        ),
      );
      if (_closedTabs.length > _kMaxClosedTabs) {
        _closedTabs.removeAt(0);
      }
      _showUndoToast(BuiUndoToastState(viewId: viewId, title: title));
    }
    return true;
  }

  /// Closes every other tab in [panelId] except [keepViewId] (defaults to the
  /// panel's currently selected view).
  void closeOtherViews(
    String panelId, {
    String? keepViewId,
    bool force = false,
  }) {
    final panel = locatePanel(_document, panelId)?.panel;
    if (panel == null || panel.views.length <= 1) {
      return;
    }
    final keep = keepViewId ?? panel.selected;
    for (final String v in List<String>.of(panel.views)) {
      if (v != keep) {
        closeView(v, force: force);
      }
    }
  }

  /// Reopens the most recently closed tab from the undo stack (`reopen_closed`).
  BuiPanelViewInfo? undoClose() {
    if (_closedTabs.isEmpty) {
      return null;
    }
    final record = _closedTabs.removeLast();
    dismissUndoToast();

    if (_document.views.containsKey(record.viewId)) {
      _revealView(record.viewId, focus: true);
      return infoOf(record.viewId);
    }

    if (record.exactSnapshot != null &&
        record.exactGeneration == _docGeneration) {
      _commit(record.exactSnapshot!);
    } else if (record.instance != null) {
      final instance = record.instance!;
      BuiPanelPlacement? placement;
      if (record.panelId != null &&
          locatePanel(_document, record.panelId!) != null) {
        placement = BuiPlacementInto(
          panel: record.panelId!,
          index: record.tabIndex,
        );
      }
      if (_types.containsKey(instance.type)) {
        openView(
          instance.type,
          options: BuiOpenViewOptions(
            id: record.viewId,
            params: instance.params,
            title: instance.title,
            placement: placement,
          ),
        );
      } else {
        // Fallback when view type is not registered in `_types` (e.g. static layouts).
        final nextViews = Map<String, BuiViewInstance>.of(_document.views)
          ..[record.viewId] = instance;
        final withRecord = _document.copyWith(views: nextViews);
        final panel = BuiPanelNode(
          id: generatePanelUid('panel'),
          views: <String>[record.viewId],
          selected: record.viewId,
        );
        final next = _placePanel(
          withRecord,
          panel,
          placement ?? const BuiPlacementSide(),
        );
        _commit(next);
      }
    }

    if (_document.views.containsKey(record.viewId)) {
      _revealView(record.viewId, focus: true);
      return infoOf(record.viewId);
    }
    return null;
  }

  /// Alias for [undoClose] matching upstream `reopen_closed`.
  BuiPanelViewInfo? reopenClosed() => undoClose();

  void _showUndoToast(BuiUndoToastState toast) {
    _undoToastTimer?.cancel();
    if (_options.undoToastDuration <= Duration.zero) {
      _undoToast = null;
      return;
    }
    _undoToast = toast;
    _undoToastTimer = Timer(_options.undoToastDuration, () {
      if (!_disposed && _undoToast == toast) {
        _undoToast = null;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  /// Dismisses the active undo-close toast without reopening the tab.
  void dismissUndoToast() {
    _undoToastTimer?.cancel();
    _undoToastTimer = null;
    if (_undoToast != null) {
      _undoToast = null;
      notifyListeners();
    }
  }

  /// Selects [viewId] within its panel without changing focus.
  void selectView(String viewId) {
    final next = selectViewInDocument(_document, viewId);
    if (next != _document) {
      _commit(next);
    }
  }

  /// Selects, reveals, and focuses [viewId] (or a panel's selected view if
  /// [id] is a panel ID).
  void focusView(String id) {
    final loc = locatePanel(_document, id);
    final viewId = loc != null ? loc.panel.selected : id;
    if (!_document.views.containsKey(viewId)) {
      return;
    }
    final next = selectViewInDocument(_document, viewId);
    if (next != _document) {
      _commit(next);
    }
    _setFocusInternal(viewId, emitEvent: true);
    final panel = panelOfView(_document, viewId);
    if (panel != null &&
        _document.floating.any(
          (BuiFloatingPanel f) => f.panel.id == panel.id,
        )) {
      final raised = raiseFloatingPanel(_document, panel.id);
      if (raised != _document) {
        _commit(raised, silent: true);
      }
    }
    _ensureViewVisible(viewId);
  }

  /// Focuses [panelId]'s active tab.
  void focusPanel(String panelId) => focusView(panelId);

  /// Reorders tabs within [panelId].
  bool reorderTabs(String panelId, List<String> newOrder) {
    final next = reorderPanelTabs(_document, panelId, newOrder);
    if (next == _document) {
      return false;
    }
    _commit(next);
    return true;
  }

  /// Moves [viewId] into [targetPanelId] at optional [index], enforcing
  /// [BuiPanelAllow] placement rules for the target region.
  bool moveViewToPanel(String viewId, String targetPanelId, {int? index}) {
    if (!_document.views.containsKey(viewId)) {
      return false;
    }
    final targetLoc = locatePanel(_document, targetPanelId);
    final isStage =
        findLayoutNode(_document.root, targetPanelId) is BuiStageNode;
    if (targetLoc == null && !isStage) {
      return false;
    }
    final region = isStage ? BuiPanelRegion.stage : regionOf(targetPanelId);
    if (!isAllowed(<String>[viewId], region)) {
      return false;
    }
    return dockPanel(viewId, BuiDockInto(panel: targetPanelId, index: index));
  }

  /// Splits [viewId] out into a new panel beside [targetNodeId] (defaults to
  /// its current panel) along [edge], enforcing `allow.split` and target region
  /// rules.
  bool splitView(
    String viewId, {
    required BuiPanelEdge edge,
    double? share,
    String? targetNodeId,
  }) {
    final owner = panelOfView(_document, viewId);
    if (owner == null) {
      return false;
    }
    final targetId = targetNodeId ?? owner.id;
    if (targetId == owner.id && owner.views.length <= 1) {
      return false;
    }
    final stage = findStageNode(_document.root);
    final region =
        (stage != null &&
            targetId != stage.id &&
            findLayoutNode(stage, targetId) != null)
        ? BuiPanelRegion.stage
        : BuiPanelRegion.side;
    if (!isAllowed(<String>[viewId], region, isSplit: true)) {
      return false;
    }
    return dockPanel(
      viewId,
      BuiDockBeside(beside: targetId, edge: edge, share: share),
    );
  }

  /// Docks [panelOrViewId] at [target], enforcing [BuiPanelAllow] rules.
  bool dockPanel(String panelOrViewId, BuiDockTarget target) {
    var panel = resolvePanel(panelOrViewId);
    if (panel == null) {
      return false;
    }
    final isPanelId = locatePanel(_document, panelOrViewId) != null;
    final movingViews = (!isPanelId && panel.views.length > 1)
        ? <String>[panelOrViewId]
        : panel.views;

    // Validate placement rules against target region & split constraint.
    switch (target) {
      case BuiDockInto(panel: final String into):
        final isStage = findLayoutNode(_document.root, into) is BuiStageNode;
        final region = isStage ? BuiPanelRegion.stage : regionOf(into);
        if (!isAllowed(movingViews, region)) {
          return false;
        }
      case BuiDockBeside(:final beside):
        final stage = findStageNode(_document.root);
        final region =
            (stage != null &&
                beside != stage.id &&
                findLayoutNode(stage, beside) != null)
            ? BuiPanelRegion.stage
            : BuiPanelRegion.side;
        if (!isAllowed(movingViews, region, isSplit: true)) {
          return false;
        }
    }

    BuiLayoutDocument d;
    if (!isPanelId && panel.views.length > 1) {
      d = detachViewFromDocument(_document, panelOrViewId);
      panel = BuiPanelNode(
        id: generatePanelUid('panel'),
        views: <String>[panelOrViewId],
        selected: panelOrViewId,
      );
    } else {
      d = removePanelFromDocument(_document, panel.id);
    }

    BuiLayoutDocument next;
    if (target is BuiDockInto &&
        findLayoutNode(d.root, target.panel) == null &&
        locatePanel(d, target.panel) == null) {
      next = _placePanel(d, panel, const BuiPlacementSide());
    } else if (d.root != null) {
      next = insertPanelInDocument(d, panel, target);
    } else {
      next = d.copyWith(root: panel);
    }
    _commit(next);
    return true;
  }

  /// Applies a spatial drag-and-drop [target] for [panelOrViewId], enforcing
  /// [BuiPanelAllow] rules.
  bool applyDropTarget(String panelOrViewId, BuiDockTargetSpec target) {
    var panel = resolvePanel(panelOrViewId);
    if (panel == null) {
      return false;
    }
    final isPanelId = locatePanel(_document, panelOrViewId) != null;
    final movingViews = (!isPanelId && panel.views.length > 1)
        ? <String>[panelOrViewId]
        : panel.views;
    final stage = findStageNode(_document.root);
    final region =
        (stage != null &&
            target.id != stage.id &&
            findLayoutNode(stage, target.id) != null)
        ? BuiPanelRegion.stage
        : BuiPanelRegion.side;
    if (!isAllowed(movingViews, region, isSplit: true)) {
      return false;
    }

    BuiLayoutDocument d;
    if (!isPanelId && panel.views.length > 1) {
      d = detachViewFromDocument(_document, panelOrViewId);
      panel = BuiPanelNode(
        id: generatePanelUid('panel'),
        views: <String>[panelOrViewId],
        selected: panelOrViewId,
      );
    } else {
      d = removePanelFromDocument(_document, panel.id);
    }
    final nextRoot = applyDockTarget(
      root: d.root,
      target: target,
      incoming: panel,
      splitId: generatePanelUid('split'),
    );
    _commit(d.copyWith(root: nextRoot));
    return true;
  }

  /// Floats [panelOrViewId] at optional normalized [rect] and [layer].
  bool floatPanel(
    String panelOrViewId, {
    BuiPanelRect? rect,
    BuiFloatingLayer? layer,
  }) {
    final resolvedLayer = layer ?? _options.floatingLayer;
    if (resolvedLayer == null) {
      return false;
    }
    final loc = locatePanel(_document, panelOrViewId);
    var d = _document;
    BuiPanelNode panel;
    if (loc != null) {
      panel = loc.panel;
    } else {
      final owner = panelOfView(_document, panelOrViewId);
      if (owner == null) {
        return false;
      }
      if (owner.views.length > 1) {
        d = detachViewFromDocument(_document, panelOrViewId);
        panel = BuiPanelNode(
          id: generatePanelUid('panel'),
          views: <String>[panelOrViewId],
          selected: panelOrViewId,
        );
      } else {
        panel = owner;
      }
    }
    if (!isAllowed(panel.views, BuiPanelRegion.floating)) {
      return false;
    }
    final existingLoc = locatePanel(d, panel.id);
    if (existingLoc != null &&
        existingLoc.kind == BuiPanelLocationKind.floating &&
        rect == null) {
      return false;
    }
    final targetRect =
        rect ?? _rememberedFloats[panel.id] ?? _cascadeFloatRect(resolvedLayer);
    if (existingLoc != null) {
      d = removePanelFromDocument(d, panel.id);
    }
    _commit(floatPanelInDocument(d, panel, targetRect, resolvedLayer));
    return true;
  }

  /// Toggles [panelOrViewId] between floating and docked states.
  bool toggleDock(String panelOrViewId) {
    final panel = resolvePanel(panelOrViewId);
    if (panel == null) {
      return false;
    }
    if (_document.hidden.any((BuiHiddenPanel h) => h.panel.id == panel.id)) {
      return false;
    }
    final stage = findStageNode(_document.root);
    BuiFloatingPanel? floating;
    for (final BuiFloatingPanel f in _document.floating) {
      if (f.panel.id == panel.id) {
        floating = f;
        break;
      }
    }
    final without = removePanelFromDocument(_document, panel.id);
    if (floating != null) {
      if (!isAllowed(panel.views, BuiPanelRegion.side)) {
        return false;
      }
      _rememberedFloats[panel.id] = floating.rect;
      BuiLayoutDocument next;
      if (stage != null && findLayoutNode(without.root, stage.id) != null) {
        next = insertPanelInDocument(
          without,
          panel,
          BuiDockBeside(beside: stage.id, edge: BuiPanelEdge.right),
        );
      } else {
        next = _placePanel(without, panel, const BuiPlacementSide());
      }
      _commit(next);
      if (stage != null) {
        _navigation.includeNodes(<String>[stage.id, panel.id], _document.root);
      }
      focusView(panel.selected);
      return true;
    }

    final layer = _options.floatingLayer;
    if (layer == null || !isAllowed(panel.views, BuiPanelRegion.floating)) {
      return false;
    }
    final rect = _rememberedFloats[panel.id] ?? _cascadeFloatRect(layer);
    _commit(floatPanelInDocument(without, panel, rect, layer));
    if (stage != null) {
      _navigation.includeNodes(<String>[stage.id], _document.root);
    }
    focusView(panel.selected);
    return true;
  }

  /// Updates the normalized bounds of floating panel [panelId].
  bool updateFloatingRect(String panelId, BuiPanelRect rect) {
    final index = _document.floating.indexWhere(
      (BuiFloatingPanel f) => f.panel.id == panelId,
    );
    if (index < 0) {
      return false;
    }
    final clamped = clampFloatRect(rect);
    final updated = List<BuiFloatingPanel>.of(_document.floating);
    updated[index] = updated[index].copyWith(rect: clamped);
    _commit(_document.copyWith(floating: updated));
    return true;
  }

  /// Brings floating panel [panelId] to the front of the z-stack.
  void raiseFloat(String panelId) {
    final raised = raiseFloatingPanel(_document, panelId);
    if (raised != _document) {
      _commit(raised, silent: true);
    }
  }

  /// Hides [panelOrViewId] (a whole panel, or detaches a single tab from a
  /// multi-tab panel with a [BuiRestoreTab] target).
  bool hidePanel(String panelOrViewId) {
    final isPanel = locatePanel(_document, panelOrViewId) != null;
    if (!isPanel) {
      final owner = panelOfView(_document, panelOrViewId);
      if (owner != null &&
          owner.views.length > 1 &&
          !_document.hidden.any((BuiHiddenPanel h) => h.panel.id == owner.id)) {
        final alone = BuiPanelNode(
          id: generatePanelUid('panel'),
          views: <String>[panelOrViewId],
          selected: panelOrViewId,
        );
        final detached = detachViewFromDocument(_document, panelOrViewId);
        _commit(
          detached.copyWith(
            hidden: <BuiHiddenPanel>[
              ...detached.hidden,
              BuiHiddenPanel(
                panel: alone,
                restore: BuiRestoreTab(panel: owner.id),
              ),
            ],
          ),
        );
        return true;
      }
    }
    final panel = resolvePanel(panelOrViewId);
    if (panel == null ||
        _document.hidden.any((BuiHiddenPanel h) => h.panel.id == panel.id)) {
      return false;
    }
    _commit(hidePanelInDocument(_document, panel.id));
    return true;
  }

  /// Restores hidden [panelId] back into the workspace.
  bool restorePanel(String panelId) {
    BuiHiddenPanel? hidden;
    for (final BuiHiddenPanel h in _document.hidden) {
      if (h.panel.id == panelId) {
        hidden = h;
        break;
      }
    }
    if (hidden == null) {
      return false;
    }
    final fallbackLayer = _options.floatingLayer ?? BuiFloatingLayer.overlay;
    final next = restorePanelInDocument(
      _document,
      panelId,
      fallbackLayer: fallbackLayer,
    );
    _commit(next);
    focusView(hidden.panel.selected);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Split divider resizing
  // ---------------------------------------------------------------------------

  /// Starts a minimum-aware divider drag on [splitId] at divider [index].
  BuiBoundaryDrag? beginDividerDrag(String splitId, int index) {
    final root = _document.root;
    if (root == null) {
      return null;
    }
    return startBoundaryDrag(
      root: root,
      metrics: pixelMetrics,
      splitId: splitId,
      index: index,
    );
  }

  /// Applies an updated root tree (e.g. from [BuiBoundaryDrag.to]).
  void applyLayoutRoot(BuiLayoutNode root) {
    if (_document.root == root) {
      return;
    }
    _commit(_document.copyWith(root: root));
  }

  /// Evens out all child weights of [splitId] (double-clicking a divider).
  bool equalizeSplit(String splitId) {
    final node = findLayoutNode(_document.root, splitId);
    if (node is! BuiSplitNode || node.children.isEmpty) {
      return false;
    }
    final equal = 1.0 / node.children.length;
    final updated = node.copyWith(
      weights: List<double>.filled(node.children.length, equal),
    );
    final nextRoot = replaceLayoutNode(_document.root, splitId, updated);
    if (nextRoot == null) {
      return false;
    }
    _commit(_document.copyWith(root: nextRoot));
    return true;
  }

  // ---------------------------------------------------------------------------
  // View property updates
  // ---------------------------------------------------------------------------

  /// Updates the display [title] override for [viewId].
  void setTitle(String viewId, String title, {bool notify = true}) {
    final record = _document.views[viewId];
    if (record == null || record.title == title) {
      return;
    }
    final nextViews = Map<String, BuiViewInstance>.of(_document.views)
      ..[viewId] = record.copyWith(title: title);
    _document = _document.copyWith(views: nextViews);
    _docGeneration += 1;
    _emitChange();
    if (notify) {
      notifyListeners();
    }
  }

  /// Sets or clears (`null`) a per-view icon override for [viewId].
  void setIcon(String viewId, BuiIconData? icon) {
    if (icon == null) {
      if (_iconOverrides.remove(viewId) != null) {
        notifyListeners();
      }
    } else if (_iconOverrides[viewId] != icon) {
      _iconOverrides[viewId] = icon;
      notifyListeners();
    }
  }

  /// Shallow-merges [patch] into the `params` map of [viewId].
  void setParams(String viewId, Map<String, Object?> patch) {
    final record = _document.views[viewId];
    if (record == null) {
      return;
    }
    final existing = record.params;
    final merged = <String, Object?>{
      if (existing is Map<String, Object?>) ...existing,
      ...patch,
    };
    final nextViews = Map<String, BuiViewInstance>.of(_document.views)
      ..[viewId] = record.copyWith(params: merged);
    _document = _document.copyWith(views: nextViews);
    _docGeneration += 1;
    _emitChange();
    notifyListeners();
  }

  /// Sets or clears (`null`) the tab [badge] displayed for [viewId].
  void setBadge(String viewId, BuiPanelBadge? badge, {bool notify = true}) {
    if (badge == null) {
      if (_badges.remove(viewId) != null && notify) {
        notifyListeners();
      }
    } else if (_badges[viewId] != badge) {
      _badges[viewId] = badge;
      if (notify) {
        notifyListeners();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation, framing, camera & keyboard commands
  // ---------------------------------------------------------------------------

  /// Switches the camera navigation engine to [mode].
  void setNavigationMode(BuiNavigationMode mode) {
    final prevFramed = _navigation.framed;
    _navigation.setMode(mode, _document.root);
    if (prevFramed != _navigation.framed) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Animates or snaps the camera to frame [target].
  void frame(BuiFrameTarget target) {
    if (_navigation.frame(
      target,
      root: _document.root,
      floating: _document.floating,
    )) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Frames the panel with ID [panelId].
  void framePanel(String panelId) => frame(BuiFrameIds(<String>[panelId]));

  /// Frames the split or group node with ID [nodeId].
  void frameGroup(String nodeId) => frame(BuiFrameIds(<String>[nodeId]));

  /// Frames the central stage node, if present.
  void frameStage() => frame(const BuiFrameStage());

  /// Zooms the camera out to show the entire docked layout.
  void overview() {
    if (_navigation.overview(_document.root)) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Toggles between overview mode and the previously framed node.
  void toggleOverview() {
    if (_navigation.toggleOverview(_document.root)) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Toggles maximized framing for the panel resolved from [panelOrViewId].
  bool toggleMaximize(String panelOrViewId) {
    final resolved = resolvePanel(panelOrViewId)?.id ?? panelOrViewId;
    final before = _navigation.framed;
    final toggled = _navigation.toggleMaximize(
      resolved,
      root: _document.root,
      floating: _document.floating,
    );
    if (before != _navigation.framed) {
      _emitNavigate();
    }
    if (toggled) {
      notifyListeners();
    }
    return toggled;
  }

  /// Steps framing one level up the split hierarchy toward overview.
  void stepOut() {
    if (_navigation.stepOut(_document.root)) {
      _emitNavigate();
      notifyListeners();
    }
  }

  /// Steps framing one level deeper toward the layout node at `(worldX, worldY)`.
  void stepIn(double worldX, double worldY) {
    if (_navigation.stepIn(_document.root, (worldX, worldY))) {
      _emitNavigate();
      notifyListeners();
    }
  }

  /// Restores the previous entry in the camera framing history stack.
  void navigateBack() {
    if (_navigation.goBack(_document.root)) {
      _emitNavigate();
      notifyListeners();
    }
  }

  /// Advances to the next entry in the camera framing history stack.
  void navigateForward() {
    if (_navigation.goForward(_document.root)) {
      _emitNavigate();
      notifyListeners();
    }
  }

  /// Geometric 2D directional focus navigation (`left`, `right`, `up`, `down`).
  String? navigateDirection(double dx, double dy) {
    final beforeFramed = _navigation.framed;
    final targetId = _navigation.navigateDirection(
      dx,
      dy,
      root: _document.root,
      fallbackFromId: _focusedPanelId,
    );
    if (targetId == null) {
      return null;
    }
    if (beforeFramed != _navigation.framed) {
      _emitNavigate();
    }
    // Move focus to the target panel (or first panel inside a target group).
    final targetNode = findLayoutNode(_document.root, targetId);
    final panels = panelsOf(targetNode);
    if (panels.isNotEmpty) {
      _setFocusInternal(panels.first.selected, emitEvent: true);
    } else if (_navigation.entries.contains(targetId)) {
      final leaves = _navigation.entries.leafIds(targetId);
      if (leaves.isNotEmpty) {
        final leafPanel = locatePanel(_document, leaves.first)?.panel;
        if (leafPanel != null) {
          _setFocusInternal(leafPanel.selected, emitEvent: true);
        }
      }
    }
    notifyListeners();
    return targetId;
  }

  /// Moves focus and camera framing to the nearest panel to the left.
  String? navigateLeft() => navigateDirection(-1.0, 0.0);

  /// Moves focus and camera framing to the nearest panel to the right.
  String? navigateRight() => navigateDirection(1.0, 0.0);

  /// Moves focus and camera framing to the nearest panel above.
  String? navigateUp() => navigateDirection(0.0, -1.0);

  /// Moves focus and camera framing to the nearest panel below.
  String? navigateDown() => navigateDirection(0.0, 1.0);

  /// Saves the current framed node(s) as a named [BuiFraming] preset.
  BuiFraming? saveFraming(String name) {
    final framing = _navigation.saveFraming(name, _document.root);
    if (framing != null) {
      _emitChange();
      notifyListeners();
    }
    return framing;
  }

  /// Restores the saved camera framing preset identified by [id].
  void goFraming(String id) {
    if (_navigation.goFraming(id, _document.root)) {
      _emitNavigate();
      notifyListeners();
    }
  }

  /// Deletes the saved camera framing preset identified by [id].
  void removeFraming(String id) {
    if (_navigation.removeFraming(id)) {
      _emitChange();
      notifyListeners();
    }
  }

  // Free camera delegates

  /// Pans the free camera by `(dx, dy)` logical pixels.
  bool panCamera(double dx, double dy) {
    final changed = _navigation.panBy(
      dx,
      dy,
      viewport: _viewport,
      gap: _options.gap,
    );
    if (changed) {
      notifyListeners();
    }
    return changed;
  }

  /// Zooms the free camera by [factor] anchored at viewport coordinates `(x, y)`.
  bool zoomCamera(
    double factor,
    double x,
    double y, {
    double panX = 0.0,
    double panY = 0.0,
    bool banded = false,
  }) {
    final changed = _navigation.zoomAt(
      factor,
      x,
      y,
      viewport: _viewport,
      panX: panX,
      panY: panY,
      banded: banded,
      gap: _options.gap,
    );
    if (changed) {
      notifyListeners();
    }
    return changed;
  }

  /// Feeds a trackpad/touch swipe delta `(dx, dy)` at timestamp [nowMs] into the free camera.
  bool swipeCamera(double dx, double dy, {required double nowMs}) {
    final changed = _navigation.swipeMove(
      dx,
      dy,
      viewport: _viewport,
      nowMs: nowMs,
      gap: _options.gap,
    );
    if (changed) {
      notifyListeners();
    }
    return changed;
  }

  /// Ends an active swipe gesture at [nowMs] and settles momentum onto the best-fit node.
  void endSwipeCamera({required double nowMs, bool idle = false}) {
    if (_navigation.swipeEnd(root: _document.root, nowMs: nowMs, idle: idle)) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Finishes an active free-camera pan/zoom/marquee gesture and snaps to the resolved target.
  void finishCameraGesture() {
    if (_navigation.finishGesture(_document.root)) {
      _emitNavigate();
    }
    notifyListeners();
  }

  /// Cancels an in-progress free-camera gesture without changing the framed target.
  void cancelCameraGesture() {
    _navigation.cancelGesture();
    notifyListeners();
  }

  /// Advances the camera spring simulation by [dtSeconds]; returns `true` while still moving.
  bool stepCamera(double dtSeconds) {
    final moving = _navigation.stepSpring(dtSeconds);
    notifyListeners();
    return moving;
  }

  /// Dispatches [keystroke] through the active [keymap]. Returns `true` if handled.
  bool handleKeystroke(
    BuiPanelKeystroke keystroke, {
    bool? isMac,
    bool inContent = false,
  }) {
    final mac = isMac ?? _options.isMac;
    final skipStepOut = _navigation.framed == null || inContent;
    final commands = _keymap.matchingCommands(keystroke, isMac: mac);
    for (final BuiPanelCommand cmd in commands) {
      if (cmd == BuiPanelCommand.navigationStepOut && skipStepOut) {
        continue;
      }
      executeCommand(cmd);
      return true;
    }
    return false;
  }

  /// Executes a workspace [command] (`Workspace::run` in `workspace.rs`).
  void executeCommand(BuiPanelCommand command) {
    final panelId = _focusedPanelId;
    final panel = panelId == null
        ? null
        : locatePanel(_document, panelId)?.panel;
    switch (command) {
      case BuiPanelCommand.frameToggle:
        if (panelId != null) {
          toggleMaximize(panelId);
        }
      case BuiPanelCommand.navigationBack:
        navigateBack();
      case BuiPanelCommand.navigationForward:
        navigateForward();
      case BuiPanelCommand.navigationOverview:
        toggleOverview();
      case BuiPanelCommand.navigationStepOut:
        stepOut();
      case BuiPanelCommand.navigationLeft:
        navigateLeft();
      case BuiPanelCommand.navigationRight:
        navigateRight();
      case BuiPanelCommand.navigationUp:
        navigateUp();
      case BuiPanelCommand.navigationDown:
        navigateDown();
      case BuiPanelCommand.shortcutsToggle:
        _shortcutsVisible = !_shortcutsVisible;
        notifyListeners();
      case BuiPanelCommand.panelNext || BuiPanelCommand.panelPrevious:
        final order = <BuiPanelNode>[
          ...panelsOf(_document.root),
          for (final BuiFloatingPanel f in _document.floating) f.panel,
        ];
        if (order.isEmpty) {
          return;
        }
        final currentIndex = panelId == null
            ? 0
            : order.indexWhere((BuiPanelNode p) => p.id == panelId);
        final start = currentIndex < 0 ? 0 : currentIndex;
        final step = command == BuiPanelCommand.panelNext ? 1 : -1;
        final next = order[(start + step) % order.length];
        focusView(next.selected);
      case BuiPanelCommand.tabNext || BuiPanelCommand.tabPrevious:
        if (panel == null || panel.views.isEmpty) {
          return;
        }
        final currentIndex = panel.views.indexOf(panel.selected);
        final start = currentIndex < 0 ? 0 : currentIndex;
        final step = command == BuiPanelCommand.tabNext ? 1 : -1;
        final nextView = panel.views[(start + step) % panel.views.length];
        focusView(nextView);
      case BuiPanelCommand.viewClose:
        final fv = _focusedViewId;
        if (fv != null) {
          closeView(fv);
        }
      case BuiPanelCommand.viewReopen:
        undoClose();
      case BuiPanelCommand.panelFloat:
        if (panelId != null) {
          floatPanel(panelId);
        }
      case BuiPanelCommand.panelHide:
        if (panelId != null) {
          hidePanel(panelId);
        }
    }
  }

  /// Builds the full panel context menu entries for [panelId]
  /// (`panel_menu_entries` in `workspace.rs`).
  List<BuiPanelMenuEntry> buildPanelMenuEntries(String panelId) {
    final panel = locatePanel(_document, panelId)?.panel;
    if (panel == null) {
      return const <BuiPanelMenuEntry>[];
    }
    final info = infoOf(panel.selected);
    final viewMenuBuilder = viewTypeOf(panel.selected)?.menuBuilder;
    final custom = (viewMenuBuilder != null && info != null)
        ? viewMenuBuilder(info)
        : const <BuiPanelMenuEntry>[];

    if (_options.panelMenuMode == BuiPanelMenuMode.off) {
      return tidyPanelMenuEntries(custom);
    }

    final builtIns = _buildBuiltInMenu(panel);
    final combined = custom.isEmpty
        ? builtIns
        : <BuiPanelMenuEntry>[
            ...custom,
            const BuiPanelMenuSeparator(),
            ...builtIns,
          ];

    final customizer = _options.panelMenuCustomizer;
    if (customizer != null && info != null) {
      final region = switch (regionOf(panel.id)) {
        BuiPanelRegion.stage => BuiPanelMenuRegion.stage,
        BuiPanelRegion.side => BuiPanelMenuRegion.side,
        BuiPanelRegion.floating => BuiPanelMenuRegion.floating,
      };
      return tidyPanelMenuEntries(
        customizer(
          tidyPanelMenuEntries(combined),
          BuiPanelMenuContext(panelId: panel.id, view: info, region: region),
        ),
      );
    }
    return tidyPanelMenuEntries(combined);
  }

  List<BuiPanelMenuEntry> _buildBuiltInMenu(BuiPanelNode panel) {
    final region = regionOf(panel.id);
    String? hint(BuiPanelCommand cmd) =>
        _keymap.formatBinding(cmd, isMac: _options.isMac);
    final items = <BuiPanelMenuEntry>[];

    if (_navigation.isEnabled && region != BuiPanelRegion.floating) {
      items.add(
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.maximize,
          label: _navigation.framed == panel.id ? 'Restore size' : 'Maximize',
          shortcut: hint(BuiPanelCommand.frameToggle),
          onSelected: () => toggleMaximize(panel.id),
        ),
      );
    }

    if (region == BuiPanelRegion.floating) {
      final stageLayer = _options.floatingLayer == BuiFloatingLayer.stage;
      final stage = findStageNode(_document.root);
      final canStage =
          stage != null && isAllowed(panel.views, BuiPanelRegion.stage);
      items.add(
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.dock,
          label: stageLayer ? 'Dock beside stage' : 'Dock',
          onSelected: () {
            if (stageLayer) {
              toggleDock(panel.id);
            } else if (canStage) {
              dockPanel(panel.id, BuiDockInto(panel: stage.id));
            } else {
              dockPanel(
                panel.id,
                BuiDockBeside(
                  beside: _document.root?.id ?? '',
                  edge: BuiPanelEdge.right,
                  share: 0.3,
                ),
              );
            }
          },
        ),
      );
    } else if (_options.floatingLayer != null &&
        isAllowed(panel.views, BuiPanelRegion.floating)) {
      final stageLayer = _options.floatingLayer == BuiFloatingLayer.stage;
      items.add(
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.float,
          label: 'Float',
          onSelected: () {
            if (stageLayer) {
              toggleDock(panel.id);
            } else {
              floatPanel(panel.id);
            }
          },
        ),
      );
    }

    final viewId = panel.selected;
    final moves = <BuiPanelMenuEntry>[];
    final otherPanels = <BuiPanelNode>[
      ...panelsOf(_document.root),
      for (final BuiFloatingPanel f in _document.floating) f.panel,
    ];
    for (final BuiPanelNode target in otherPanels) {
      if (target.id == panel.id) {
        continue;
      }
      if (!isAllowed(<String>[viewId], regionOf(target.id))) {
        continue;
      }
      final label = target.views.length > 1
          ? '${titleOf(target.selected)} +${target.views.length - 1}'
          : titleOf(target.selected);
      moves.add(
        BuiPanelMenuItem(
          id: 'move:${target.id}',
          label: label,
          onSelected: () {
            moveViewToPanel(viewId, target.id);
            focusView(viewId);
          },
        ),
      );
    }
    if (panel.views.length > 1 &&
        region != BuiPanelRegion.floating &&
        isAllowed(<String>[viewId], region, isSplit: true)) {
      moves
        ..add(
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.splitRight,
            label: 'New split right',
            onSelected: () => splitView(viewId, edge: BuiPanelEdge.right),
          ),
        )
        ..add(
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.splitBelow,
            label: 'New split below',
            onSelected: () => splitView(viewId, edge: BuiPanelEdge.bottom),
          ),
        );
    }
    if (moves.isNotEmpty) {
      items.add(
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.move,
          label: 'Move ${titleOf(viewId)} to',
          submenu: moves,
        ),
      );
    }

    items.add(
      BuiPanelMenuItem(
        id: BuiBuiltinMenuIds.hide,
        label: 'Hide',
        onSelected: () => hidePanel(panel.id),
      ),
    );

    final closableViews = panel.views
        .where((String v) => rulesOf(v).isClosable)
        .toList();
    if (closableViews.isNotEmpty) {
      items.add(const BuiPanelMenuSeparator());
      if (rulesOf(panel.selected).isClosable) {
        items.add(
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.close,
            label: 'Close ${titleOf(panel.selected)}',
            shortcut: hint(BuiPanelCommand.viewClose),
            onSelected: () => closeView(panel.selected),
          ),
        );
      }
      if (panel.views.length > 1) {
        items.add(
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.closeOthers,
            label: 'Close other tabs',
            onSelected: () => closeOtherViews(panel.id),
          ),
        );
      }
    }
    return items;
  }

  // ---------------------------------------------------------------------------
  // Internal synchronization & event emission
  // ---------------------------------------------------------------------------

  void _syncState() {
    _entries = computeLayoutRects(_document.root, metrics: pixelMetrics);
    final live = allViewIds(_document).toSet();
    _badges.removeWhere((String id, _) => !live.contains(id));
    _iconOverrides.removeWhere((String id, _) => !live.contains(id));
    _guards.removeWhere((String id, _) => !live.contains(id));
    _primaryGuards.removeWhere((String id, _) => !live.contains(id));
    _handles.removeWhere((String id, _) => !live.contains(id));
    _scales.removeWhere((String id, _) => !live.contains(id));
    _insetWidths.removeWhere((String id, _) => !live.contains(id));
    _navigation.syncLayout(_document.root, metrics: pixelMetrics);
  }

  void _commit(
    BuiLayoutDocument next, {
    bool silent = false,
    bool notify = true,
  }) {
    if (next == _document) {
      return;
    }
    _docGeneration += 1;
    final previous = _document;
    _document = next;

    final beforeIds = allViewIds(previous);
    final afterIds = allViewIds(_document);
    final beforeSet = beforeIds.toSet();
    final afterSet = afterIds.toSet();
    final opened = afterIds
        .where((String id) => !beforeSet.contains(id))
        .toList();
    final closed = beforeIds
        .where((String id) => !afterSet.contains(id))
        .toList();

    _syncState();

    for (final String id in opened) {
      final info = infoOf(id);
      if (info != null) {
        _emit(BuiWorkspaceOpenEvent(info));
      }
    }
    for (final String id in closed) {
      final record = previous.views[id];
      if (record != null) {
        _emit(
          BuiWorkspaceCloseEvent(
            BuiPanelViewInfo(
              id: id,
              type: record.type,
              params: record.params,
              title: record.title ?? record.type,
              placement: BuiPanelViewPlacement.docked,
              selected: false,
            ),
          ),
        );
      }
    }

    final fv = _focusedViewId;
    if (fv != null) {
      if (!afterSet.contains(fv)) {
        String? fallback;
        if (_lastStagePanelId != null) {
          final stagePanel = locatePanel(_document, _lastStagePanelId!)?.panel;
          if (stagePanel != null) {
            fallback = stagePanel.selected;
          }
        }
        if (fallback == null) {
          final docked = panelsOf(_document.root);
          if (docked.isNotEmpty) {
            fallback = docked.first.selected;
          } else if (_document.floating.isNotEmpty) {
            fallback = _document.floating.first.panel.selected;
          }
        }
        _setFocusInternal(fallback, emitEvent: true, notify: notify);
      } else {
        final owning = panelOfView(_document, fv);
        if (owning != null) {
          _focusedPanelId = owning.id;
        }
      }
    }

    if (!silent) {
      _emitChange();
    }
    if (notify) {
      notifyListeners();
    }
  }

  void _setFocusInternal(
    String? viewId, {
    required bool emitEvent,
    bool notify = true,
  }) {
    final panelId = viewId == null ? null : panelOfView(_document, viewId)?.id;
    if (_focusedViewId == viewId && _focusedPanelId == panelId) {
      return;
    }
    _focusedViewId = viewId;
    _focusedPanelId = panelId;
    if (panelId != null && regionOf(panelId) == BuiPanelRegion.stage) {
      _lastStagePanelId = panelId;
    }
    if (emitEvent) {
      _emit(BuiWorkspaceFocusEvent(viewId));
    }
    if (notify) {
      notifyListeners();
    }
  }

  void _ensureViewVisible(String viewId) {
    final panel = panelOfView(_document, viewId);
    if (panel == null) {
      return;
    }
    if (_navigation.ensureVisible(panel.id, _document)) {
      _emitNavigate();
    }
  }

  void _emit(BuiWorkspaceEvent event) {
    if (!_disposed && !_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  void _emitNavigate() {
    _emit(BuiWorkspaceNavigateEvent(_navigation.framed));
    _emitChange();
  }

  void _emitChange() {
    _emit(BuiWorkspaceChangeEvent(document));
    _schedulePersist();
  }

  void _schedulePersist() {
    final backend = _options.persistence;
    if (backend == null) {
      return;
    }
    _persistGen += 1;
    final generation = _persistGen;
    _persistTimer?.cancel();
    _persistTimer = Timer(_options.persistDebounce, () {
      if (!_disposed && _persistGen == generation) {
        unawaited(savePersisted(persistence: backend));
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _undoToastTimer?.cancel();
    _persistTimer?.cancel();
    unawaited(_eventController.close());
    super.dispose();
  }
}
