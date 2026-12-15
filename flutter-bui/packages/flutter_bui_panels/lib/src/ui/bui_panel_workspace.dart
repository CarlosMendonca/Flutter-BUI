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

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../controller/bui_panel_workspace_controller.dart';
import '../controller/bui_workspace_events.dart';
import '../model/bui_layout_resize.dart';
import '../model/bui_layout_tree.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panel_navigation.dart';
import '../nav/bui_panels_keymap.dart';
import 'bui_panel_chrome.dart';
import 'bui_panel_declarative.dart';
import 'bui_panel_drag.dart';
import 'bui_panel_menu.dart';
import 'bui_panel_overlays.dart';
import 'bui_panel_theme.dart';

const Duration _kDoubleClickWindow = Duration(milliseconds: 350);
const double _kDoubleClickSlop = 12.0;

class _CameraDragSession {
  _CameraDragSession({
    required this.pointerId,
    required this.mode,
    required this.startLocal,
    required this.startCamera,
  }) : lastLocal = startLocal;

  final int pointerId;
  final BuiNavDragMode mode;
  final Offset startLocal;
  final BuiPanelRect startCamera;
  Offset lastLocal;
  String? marqueeCandidateId;
}

class _DividerSpec {
  const _DividerSpec({
    required this.splitId,
    required this.index,
    required this.axis,
    required this.rect,
    required this.boundary,
    required this.splitWorldRect,
  });

  final String splitId;
  final int index;
  final BuiSplitAxis axis;
  final BuiPanelRect rect;
  final double boundary;
  final BuiPanelRect splitWorldRect;
}

/// Interactive Blender 5.x Dark & Light dockable panel workspace widget
/// (`render.rs`, `drag.rs`, `menu.rs`, `nav.rs`).
///
/// Renders docked split trees, a central stage, tabbed panels with badges and
/// close guards, draggable split dividers with Shift-snap & double-click
/// equalize, full drag-and-drop (tab reorder, tab join, panel edge split,
/// tear-off floating, and re-docking), 8-way resizable floating windows,
/// hidden-panel restore tray, undo-closed-tab toast, panel context menus,
/// keyboard shortcuts, and Overview / Free Camera viewport navigation.
class BuiPanelWorkspace extends StatefulWidget {
  const BuiPanelWorkspace({
    super.key,
    required this.controller,
    this.keymap,
    this.backdrop,
    this.stageEmpty,
    this.empty,
    this.chrome,
    this.showHiddenPanelsTray = true,
    this.showUndoToast = true,
    this.enableKeyboardShortcuts = true,
    this.autofocus = false,
  });

  /// Declarative markup constructor mirroring upstream `<Workspace><Row><Panel><View>`
  /// ergonomics (`ui/root.rs` & `ui/layout.rs`).
  static Widget declarative({
    Key? key,
    BuiPanelWorkspaceController? controller,
    BuiWorkspaceOptions? options,
    BuiPanelsKeymap? keymap,
    required List<BuiPanelLayoutElement> children,
    List<BuiPanelFloat> floating = const <BuiPanelFloat>[],
    Widget? backdrop,
    Widget? stageEmpty,
    Widget? empty,
    Widget? chrome,
    bool showHiddenPanelsTray = true,
    bool showUndoToast = true,
    bool enableKeyboardShortcuts = true,
    bool autofocus = false,
  }) {
    return BuiDeclarativePanelWorkspace(
      key: key,
      controller: controller,
      options: options,
      keymap: keymap,
      children: children,
      floating: floating,
      backdrop: backdrop,
      stageEmpty: stageEmpty,
      empty: empty,
      chrome: chrome,
      showHiddenPanelsTray: showHiddenPanelsTray,
      showUndoToast: showUndoToast,
      enableKeyboardShortcuts: enableKeyboardShortcuts,
      autofocus: autofocus,
    );
  }

  final BuiPanelWorkspaceController controller;

  /// Optional keymap override applied to [controller] when provided.
  final BuiPanelsKeymap? keymap;

  /// Optional widget rendered behind the stage backdrop.
  final Widget? backdrop;

  /// Optional widget shown inside an empty [BuiStageNode].
  final Widget? stageEmpty;

  /// Optional widget shown when the workspace has no open docked or floating panels.
  final Widget? empty;

  /// Optional HUD/chrome widget overlaid above the workspace.
  final Widget? chrome;

  /// Whether to show the built-in hidden-panels restore tray when panels are hidden.
  final bool showHiddenPanelsTray;

  /// Whether to show the built-in undo toast after closing a tab.
  final bool showUndoToast;

  /// Whether to handle keyboard shortcuts via [BuiPanelsKeymap].
  final bool enableKeyboardShortcuts;

  /// Whether the workspace focus node requests focus on mount.
  final bool autofocus;

  @override
  State<BuiPanelWorkspace> createState() => _BuiPanelWorkspaceState();
}

class _BuiPanelWorkspaceState extends State<BuiPanelWorkspace>
    with SingleTickerProviderStateMixin {
  final GlobalKey _stackKey = GlobalKey(debugLabel: 'BuiPanelWorkspaceStack');
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiPanelWorkspaceFocus');
  final Map<String, GlobalKey> _tabKeys = <String, GlobalKey>{};
  final Map<String, BuiPanelRect> _panelScreenRects = <String, BuiPanelRect>{};

  late Ticker _ticker;
  Duration? _lastTickElapsed;

  Size _viewport = Size.zero;
  Size? _pendingViewportSync;
  BuiLayoutEntries _renderEntries = BuiLayoutEntries();
  bool _scopeAnimationsEnabled = true;
  double _metricsScale = 1.0;

  BuiPanelDragSession? _dragSession;
  BuiDividerDragSession? _dividerSession;
  BuiFloatResizeSession? _resizeSession;
  _CameraDragSession? _cameraDrag;
  BuiPanelMenuPopupState? _openMenu;

  String? _hoveredDividerKey;
  double _lastPanZoomScale = 1.0;

  // Double-click tracking via cancellable timers (works identically in real
  // desktop apps and FakeAsync widget tests).
  Timer? _tabClickTimer;
  String? _lastTabClickPanelId;
  Offset? _lastTabClickPos;

  Timer? _dividerClickTimer;
  String? _lastDividerClickKey;

  int? _consumedPointerId;
  Duration? _consumedPointerTime;

  bool _isPointerDownConsumed(PointerDownEvent? event) =>
      event != null &&
      _consumedPointerId == event.pointer &&
      _consumedPointerTime == event.timeStamp;

  void _consumePointerDown(PointerDownEvent? event) {
    if (event != null) {
      _consumedPointerId = event.pointer;
      _consumedPointerTime = event.timeStamp;
    }
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.keymap != null) {
      widget.controller.setKeymap(widget.keymap!, notify: false);
    }
    widget.controller.addListener(_onControllerChanged);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopeAnimationsEnabled = BuiScope.animationsEnabledOf(context);
    _metricsScale = BuiScope.metricsOf(context).scale;
    final animationsEnabled = _effectiveAnimationsEnabled();
    widget.controller.navigation.reducedMotion = !animationsEnabled;
    if (!animationsEnabled) {
      widget.controller.navigation.camera.finish();
      _stopTicker();
    }
  }

  @override
  void didUpdateWidget(BuiPanelWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      if (widget.keymap != null) {
        widget.controller.setKeymap(widget.keymap!, notify: false);
      }
      widget.controller.addListener(_onControllerChanged);
      _cancelActiveInteractions();
    } else if (widget.keymap != null && widget.keymap != oldWidget.keymap) {
      widget.controller.setKeymap(widget.keymap!, notify: false);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _tabClickTimer?.cancel();
    _dividerClickTimer?.cancel();
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clearTabClickTracking() {
    _tabClickTimer?.cancel();
    _tabClickTimer = null;
    _lastTabClickPanelId = null;
    _lastTabClickPos = null;
  }

  void _clearDividerClickTracking() {
    _dividerClickTimer?.cancel();
    _dividerClickTimer = null;
    _lastDividerClickKey = null;
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    final animationsEnabled = _effectiveAnimationsEnabled();
    widget.controller.navigation.reducedMotion = !animationsEnabled;
    if (!animationsEnabled) {
      widget.controller.navigation.camera.finish();
      _stopTicker();
    } else if (widget.controller.navigation.camera.isMoving) {
      _ensureTickerRunning();
    }
    setState(() {});
  }

  bool _effectiveAnimationsEnabled() {
    if (widget.controller.options.reducedMotion) {
      return false;
    }
    return _scopeAnimationsEnabled;
  }

  void _ensureTickerRunning() {
    if (!_ticker.isActive) {
      _lastTickElapsed = null;
      _ticker.start();
    }
  }

  void _stopTicker() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTickElapsed = null;
  }

  void _onTick(Duration elapsed) {
    if (!mounted) {
      _stopTicker();
      return;
    }
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    final dtSeconds = prev == null
        ? 0.016
        : (elapsed - prev).inMicroseconds / 1000000.0;
    final moving = widget.controller.navigation.stepSpring(dtSeconds);
    if (!moving) {
      _stopTicker();
    }
    setState(() {});
  }

  void _cancelActiveInteractions() {
    _dragSession = null;
    _dividerSession = null;
    _resizeSession = null;
    _cameraDrag = null;
    _openMenu = null;
    widget.controller.navigation.cancelGesture();
  }

  Offset _globalToLocal(Offset globalPosition) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return globalPosition;
    }
    return box.globalToLocal(globalPosition);
  }

  Map<String, BuiPanelRect> _measureTabRects() {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) {
      return const <String, BuiPanelRect>{};
    }
    final rects = <String, BuiPanelRect>{};
    for (final MapEntry<String, GlobalKey> entry in _tabKeys.entries) {
      final ctx = entry.value.currentContext;
      final ro = ctx?.findRenderObject();
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        final topLeft = stackBox.globalToLocal(ro.localToGlobal(Offset.zero));
        rects[entry.key] = BuiPanelRect(
          x: topLeft.dx,
          y: topLeft.dy,
          w: ro.size.width,
          h: ro.size.height,
        );
      }
    }
    return rects;
  }

  void _scheduleViewportSync(Size size) {
    if (size.width <= 0.0 || size.height <= 0.0) {
      return;
    }
    final current = widget.controller.viewportSize;
    if ((current.$1 - size.width).abs() < 0.5 &&
        (current.$2 - size.height).abs() < 0.5) {
      return;
    }
    if (_pendingViewportSync == size) {
      return;
    }
    _pendingViewportSync = size;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingViewportSync = null;
      if (mounted) {
        widget.controller.updateViewport(size.width, size.height);
      }
    });
  }

  BuiLayoutEntries _computeEntriesForSize(Size size) {
    final ctrl = widget.controller;
    final current = ctrl.viewportSize;
    if ((current.$1 - size.width).abs() < 0.5 &&
        (current.$2 - size.height).abs() < 0.5) {
      return ctrl.entries;
    }
    final pad = ctrl.options.gap / 2.0;
    final metrics = BuiPixelMetrics(
      width: math.max(1.0, size.width - pad * 2.0),
      height: math.max(1.0, size.height - pad * 2.0),
      gap: ctrl.options.gap,
      tabbarHeight: ctrl.options.tabbarHeight,
      panelMinWidth: ctrl.options.panelMinWidth,
    );
    return computeLayoutRects(ctrl.rawDocument.root, metrics: metrics);
  }

  // ---------------------------------------------------------------------------
  // Context Menu
  // ---------------------------------------------------------------------------

  void _openPanelMenu(
    String panelId,
    Offset globalPosition, {
    PointerDownEvent? event,
  }) {
    if (_isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    final entries = widget.controller.buildPanelMenuEntries(panelId);
    if (entries.isEmpty) {
      return;
    }
    final local = _globalToLocal(globalPosition);
    setState(() {
      _openMenu = BuiPanelMenuPopupState(
        panelId: panelId,
        entries: entries,
        anchor: local,
      );
    });
  }

  void _handleCloseView(String viewId, {PointerDownEvent? event}) {
    if (_isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    widget.controller.closeView(viewId);
  }

  void _handleToggleDock(String panelId, {PointerDownEvent? event}) {
    if (_isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    widget.controller.toggleDock(panelId);
  }

  void _handlePanelPointerDown(
    String panelId,
    PointerDownEvent event, {
    required bool isFloating,
  }) {
    if (_isPointerDownConsumed(event)) {
      return;
    }
    if (isFloating) {
      widget.controller.raiseFloat(panelId);
    }
    widget.controller.focusPanel(panelId);
  }

  void _dismissPanelMenu() {
    if (_openMenu != null) {
      setState(() => _openMenu = null);
    }
  }

  // ---------------------------------------------------------------------------
  // Tab / Panel Drag & Double-Click Frame
  // ---------------------------------------------------------------------------

  void _handleTabPointerDown(
    BuiPanelNode panel,
    String? viewId,
    PointerDownEvent event,
  ) {
    if (event.buttons != kPrimaryMouseButton || _isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    _dismissPanelMenu();
    if (widget.controller.floatingPanels.any(
      (BuiFloatingPanel f) => f.panel.id == panel.id,
    )) {
      widget.controller.raiseFloat(panel.id);
    }
    final local = _globalToLocal(event.position);

    final isDoubleClick =
        _tabClickTimer != null &&
        _lastTabClickPanelId == panel.id &&
        _lastTabClickPos != null &&
        (local - _lastTabClickPos!).distance <= _kDoubleClickSlop;

    if (isDoubleClick) {
      _clearTabClickTracking();
      widget.controller.toggleMaximize(panel.id);
      return;
    }

    _tabClickTimer?.cancel();
    _lastTabClickPanelId = panel.id;
    _lastTabClickPos = local;
    _tabClickTimer = Timer(_kDoubleClickWindow, _clearTabClickTracking);

    final panelRect =
        _panelScreenRects[panel.id] ??
        BuiPanelRect(
          x: local.dx - 100.0,
          y: local.dy - 14.0,
          w: 320.0,
          h: 240.0,
        );
    final barHeight = widget.controller.options.tabbarHeight * _metricsScale;
    BuiFloatingLayer? floatLayer;
    for (final BuiFloatingPanel f in widget.controller.floatingPanels) {
      if (f.panel.id == panel.id) {
        floatLayer = f.layer;
        break;
      }
    }

    _dragSession = BuiPanelDragSession(
      pointerId: event.pointer,
      sourcePanel: panel,
      movingViewId: viewId,
      fromFloatingLayer: floatLayer,
      startLocal: local,
      sourceScreenRect: panelRect,
      tabBarRect: BuiPanelRect(
        x: panelRect.x,
        y: panelRect.y,
        w: panelRect.w,
        h: barHeight,
      ),
      tabRects: _measureTabRects(),
    );
  }

  void _updateTabSort(BuiPanelDragSession session, Offset local) {
    final draggedId = session.movingViewId;
    if (draggedId == null) {
      return;
    }
    session.isTabSorting = true;
    session.tabDragDeltaX = local.dx - session.startLocal.dx;

    final items = <(String, double, double)>[];
    for (final String id in session.sourcePanel.views) {
      final r = session.tabRects[id];
      if (r != null) {
        items.add((id, r.x, r.w));
      }
    }
    if (items.length < 2) {
      return;
    }
    var x = items.first.$2;
    var insertIndex = 0;
    for (final String id in session.sortOrder) {
      final found = items.where(((String, double, double) it) => it.$1 == id);
      if (found.isEmpty) {
        continue;
      }
      final w = found.first.$3;
      if (id != draggedId && local.dx > x + w * 0.5) {
        insertIndex += 1;
      }
      x += w;
    }
    session.sortOrder
      ..remove(draggedId)
      ..insert(insertIndex.clamp(0, session.sortOrder.length), draggedId);
  }

  // ---------------------------------------------------------------------------
  // Split Dividers
  // ---------------------------------------------------------------------------

  void _handleDividerPointerDown(_DividerSpec divider, PointerDownEvent event) {
    if (event.buttons != kPrimaryMouseButton || _isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    _dismissPanelMenu();
    final key = '${divider.splitId}:${divider.index}';
    final isDoubleClick =
        _dividerClickTimer != null && _lastDividerClickKey == key;

    if (isDoubleClick) {
      _clearDividerClickTracking();
      widget.controller.equalizeSplit(divider.splitId);
      return;
    }
    _dividerClickTimer?.cancel();
    _lastDividerClickKey = key;
    _dividerClickTimer = Timer(_kDoubleClickWindow, _clearDividerClickTracking);

    final drag = widget.controller.beginDividerDrag(
      divider.splitId,
      divider.index,
    );
    if (drag == null) {
      return;
    }
    final local = _globalToLocal(event.position);
    final world = widget.controller.navigation.screenToWorld(
      local.dx,
      local.dy,
      viewport: (_viewport.width, _viewport.height),
      gap: widget.controller.options.gap,
    );
    final grabWorld = divider.axis == BuiSplitAxis.x ? world.$1 : world.$2;

    setState(() {
      _dividerSession = BuiDividerDragSession(
        pointerId: event.pointer,
        splitId: divider.splitId,
        index: divider.index,
        drag: drag,
        grabWorld: grabWorld,
        splitWorldRect: divider.splitWorldRect,
      );
    });
  }

  void _handleDividerKeyNudge(_DividerSpec divider, bool increase, bool shift) {
    final drag = widget.controller.beginDividerDrag(
      divider.splitId,
      divider.index,
    );
    if (drag == null) {
      return;
    }
    final span = divider.splitWorldRect.len(divider.axis);
    final step = (shift ? 0.10 : 0.02) * span;
    final nextRoot = drag.to(drag.start + (increase ? step : -step));
    widget.controller.applyLayoutRoot(nextRoot);
  }

  // ---------------------------------------------------------------------------
  // Floating Panel 8-Way Resize
  // ---------------------------------------------------------------------------

  void _handleFloatResizeStart(
    String panelId,
    BuiResizeDirection direction,
    PointerDownEvent event,
  ) {
    if (_isPointerDownConsumed(event)) {
      return;
    }
    _consumePointerDown(event);
    _dismissPanelMenu();
    BuiFloatingPanel? floating;
    for (final BuiFloatingPanel f in widget.controller.floatingPanels) {
      if (f.panel.id == panelId) {
        floating = f;
        break;
      }
    }
    if (floating == null) {
      return;
    }
    widget.controller.raiseFloat(panelId);
    final startScreen = computeFloatingScreenRect(
      rect: floating.rect,
      layer: floating.layer,
      controller: widget.controller,
      entries: _renderEntries,
      viewport: (_viewport.width, _viewport.height),
    );
    setState(() {
      _resizeSession = BuiFloatResizeSession(
        pointerId: event.pointer,
        panelId: panelId,
        direction: direction,
        startScreenRect: startScreen,
        startLocal: _globalToLocal(event.position),
        layer: floating!.layer,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Workspace-Level Pointer Capture (Drag, Divider, Resize, Free Camera)
  // ---------------------------------------------------------------------------

  void _handleWorkspacePointerDown(PointerDownEvent event) {
    if (widget.enableKeyboardShortcuts && !_focusNode.hasFocus) {
      final scope = BuiScope.read(context);
      if (scope.activeInlineEditorCount == 0) {
        _focusNode.requestFocus();
      }
    }

    if (widget.controller.navigationMode != BuiNavigationMode.free) {
      return;
    }
    if (_isPointerDownConsumed(event) ||
        _dragSession != null ||
        _dividerSession != null ||
        _resizeSession != null) {
      return;
    }
    final local = _globalToLocal(event.position);
    final hw = HardwareKeyboard.instance;
    final isMiddle = event.buttons == kMiddleMouseButton;
    final isSpaceDrag =
        event.buttons == kPrimaryMouseButton &&
        hw.logicalKeysPressed.contains(LogicalKeyboardKey.space);
    final isMarquee =
        event.buttons == kPrimaryMouseButton &&
        hw.isShiftPressed &&
        (hw.isControlPressed || hw.isMetaPressed);

    // Also allow plain left-drag on empty workspace backdrop in free mode.
    final hitAnyPanel = _panelScreenRects.values.any(
      (BuiPanelRect r) => r.contains(local.dx, local.dy),
    );
    final isCanvasPan = event.buttons == kPrimaryMouseButton && !hitAnyPanel;

    if (isMarquee) {
      _cameraDrag = _CameraDragSession(
        pointerId: event.pointer,
        mode: BuiNavDragMode.rect,
        startLocal: local,
        startCamera: widget.controller.cameraRect,
      );
    } else if (isMiddle || isSpaceDrag || isCanvasPan) {
      _cameraDrag = _CameraDragSession(
        pointerId: event.pointer,
        mode: BuiNavDragMode.pan,
        startLocal: local,
        startCamera: widget.controller.cameraRect,
      );
    }
  }

  void _handleWorkspacePointerMove(PointerMoveEvent event) {
    final local = _globalToLocal(event.position);

    // 1. Free-camera drag (pan or marquee)
    final cam = _cameraDrag;
    if (cam != null && cam.pointerId == event.pointer) {
      final dx = local.dx - cam.lastLocal.dx;
      final dy = local.dy - cam.lastLocal.dy;
      cam.lastLocal = local;
      if (cam.mode == BuiNavDragMode.pan) {
        widget.controller.panCamera(dx, dy);
      } else if (cam.mode == BuiNavDragMode.rect) {
        cam.marqueeCandidateId = widget.controller.navigation.updateMarquee(
          (cam.startLocal.dx, cam.startLocal.dy),
          (local.dx, local.dy),
          viewport: (_viewport.width, _viewport.height),
          startCamera: cam.startCamera,
          gap: widget.controller.options.gap,
        );
        setState(() {});
      }
      return;
    }

    // 2. Split divider drag (with Shift-snap to quarters & thirds)
    final div = _dividerSession;
    if (div != null && div.pointerId == event.pointer) {
      _clearDividerClickTracking();
      final world = widget.controller.navigation.screenToWorld(
        local.dx,
        local.dy,
        viewport: (_viewport.width, _viewport.height),
        gap: widget.controller.options.gap,
      );
      final coord = div.drag.axis == BuiSplitAxis.x ? world.$1 : world.$2;
      var target = div.drag.start + (coord - div.grabWorld);
      if (HardwareKeyboard.instance.isShiftPressed) {
        final from = div.splitWorldRect.lo(div.drag.axis);
        final len = div.splitWorldRect.len(div.drag.axis);
        if (len > 1e-6) {
          var bestFraction = kBuiDividerSnaps.first;
          var bestDist = double.infinity;
          for (final double f in kBuiDividerSnaps) {
            final snapCoord = from + f * len;
            final dist = (snapCoord - target).abs();
            if (dist < bestDist) {
              bestDist = dist;
              bestFraction = f;
            }
          }
          target = from + bestFraction * len;
          div.snappedFraction = bestFraction;
        }
      } else {
        div.snappedFraction = null;
      }
      final nextRoot = div.drag.to(target);
      widget.controller.applyLayoutRoot(nextRoot);
      setState(() {});
      return;
    }

    // 3. Floating panel 8-way resize
    final res = _resizeSession;
    if (res != null && res.pointerId == event.pointer) {
      final dx = local.dx - res.startLocal.dx;
      final dy = local.dy - res.startLocal.dy;
      const minW = kBuiMinFloatWidth;
      final minH =
          widget.controller.options.tabbarHeight + kBuiMinFloatBodyHeight;
      var x = res.startScreenRect.x;
      var y = res.startScreenRect.y;
      var w = res.startScreenRect.w;
      var h = res.startScreenRect.h;

      if (res.direction.east) {
        w = math.max(minW, res.startScreenRect.w + dx);
      }
      if (res.direction.south) {
        h = math.max(minH, res.startScreenRect.h + dy);
      }
      if (res.direction.west) {
        w = math.max(minW, res.startScreenRect.w - dx);
        x = res.startScreenRect.x + res.startScreenRect.w - w;
      }
      if (res.direction.north) {
        h = math.max(minH, res.startScreenRect.h - dy);
        y = res.startScreenRect.y + res.startScreenRect.h - h;
      }
      final normalized = screenRectToNormalizedFloat(
        screenRect: BuiPanelRect(x: x, y: y, w: w, h: h),
        layer: res.layer,
        controller: widget.controller,
        entries: _renderEntries,
        viewport: (_viewport.width, _viewport.height),
      );
      widget.controller.updateFloatingRect(res.panelId, normalized);
      return;
    }

    // 4. Tab / panel drag-and-drop
    final drag = _dragSession;
    if (drag != null && drag.pointerId == event.pointer) {
      drag.currentLocal = local;
      if (!drag.active) {
        final distance = (local - drag.startLocal).distance;
        if (distance < kBuiPanelDragThreshold) {
          return;
        }
        _clearTabClickTracking();
        if (drag.isMultiTabDetach) {
          final insideBand = drag.tabBarRect
              .inset(-kBuiTabDetachSlop)
              .contains(local.dx, local.dy);
          if (insideBand) {
            _updateTabSort(drag, local);
            setState(() {});
            return;
          }
          drag.isTabSorting = false;
          drag.tabDragDeltaX = 0.0;
        }
        drag.active = true;
      }
      drag.target = resolvePanelDropTarget(
        session: drag,
        pointer: local,
        controller: widget.controller,
        entries: _renderEntries,
        viewport: (_viewport.width, _viewport.height),
        panelScreenRects: _panelScreenRects,
        tabScreenRects: _measureTabRects(),
      );
      setState(() {});
    }
  }

  void _handleWorkspacePointerUp(PointerUpEvent event) {
    final cam = _cameraDrag;
    if (cam != null && cam.pointerId == event.pointer) {
      _cameraDrag = null;
      if (cam.mode == BuiNavDragMode.rect) {
        final target = cam.marqueeCandidateId;
        widget.controller.navigation.cancelGesture();
        if (target != null) {
          widget.controller.frameGroup(target);
        }
        setState(() {});
      }
      return;
    }

    final div = _dividerSession;
    if (div != null && div.pointerId == event.pointer) {
      setState(() => _dividerSession = null);
      return;
    }

    final res = _resizeSession;
    if (res != null && res.pointerId == event.pointer) {
      setState(() => _resizeSession = null);
      return;
    }

    final drag = _dragSession;
    if (drag != null && drag.pointerId == event.pointer) {
      _dragSession = null;
      if (drag.isTabSorting) {
        widget.controller.reorderTabs(drag.sourcePanel.id, drag.sortOrder);
        if (drag.movingViewId != null) {
          widget.controller.focusView(drag.movingViewId!);
        }
      } else if (!drag.active) {
        if (drag.movingViewId != null) {
          widget.controller.focusView(drag.movingViewId!);
        } else {
          widget.controller.focusPanel(drag.sourcePanel.id);
        }
      } else if (drag.target != null) {
        commitPanelDropTarget(
          session: drag,
          target: drag.target!,
          controller: widget.controller,
          entries: _renderEntries,
          viewport: (_viewport.width, _viewport.height),
        );
      }
      setState(() {});
    }
  }

  void _handleWorkspacePointerCancel(PointerCancelEvent event) {
    var changed = false;
    if (_dragSession?.pointerId == event.pointer) {
      _dragSession = null;
      changed = true;
    }
    if (_dividerSession?.pointerId == event.pointer) {
      _dividerSession = null;
      changed = true;
    }
    if (_resizeSession?.pointerId == event.pointer) {
      _resizeSession = null;
      changed = true;
    }
    if (_cameraDrag?.pointerId == event.pointer) {
      _cameraDrag = null;
      widget.controller.navigation.cancelGesture();
      changed = true;
    }
    if (changed) {
      setState(() {});
    }
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (widget.controller.navigationMode != BuiNavigationMode.free) {
      return;
    }
    final local = _globalToLocal(event.position);
    if (event is PointerScrollEvent) {
      final hw = HardwareKeyboard.instance;
      if (hw.isControlPressed || hw.isMetaPressed) {
        final dy = event.scrollDelta.dy;
        if (dy != 0.0) {
          final factor = math.exp(dy * 0.0025).clamp(0.75, 1.35);
          widget.controller.zoomCamera(factor, local.dx, local.dy);
        }
      }
    } else if (event is PointerScaleEvent) {
      if (event.scale != 1.0 && event.scale > 0.0) {
        widget.controller.zoomCamera(1.0 / event.scale, local.dx, local.dy);
      }
    }
  }

  void _handlePanZoomStart(PointerPanZoomStartEvent event) {
    _lastPanZoomScale = 1.0;
  }

  void _handlePanZoomUpdate(PointerPanZoomUpdateEvent event) {
    if (widget.controller.navigationMode != BuiNavigationMode.free) {
      return;
    }
    final local = _globalToLocal(event.position);
    final ratio = _lastPanZoomScale > 0.0
        ? event.scale / _lastPanZoomScale
        : 1.0;
    _lastPanZoomScale = event.scale;
    if ((ratio - 1.0).abs() > 1e-4) {
      widget.controller.zoomCamera(
        1.0 / ratio,
        local.dx,
        local.dy,
        panX: event.panDelta.dx,
        panY: event.panDelta.dy,
      );
    } else if (event.panDelta != Offset.zero) {
      widget.controller.panCamera(event.panDelta.dx, event.panDelta.dy);
    }
  }

  // ---------------------------------------------------------------------------
  // Keyboard Shortcuts
  // ---------------------------------------------------------------------------

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      if (_openMenu != null) {
        _dismissPanelMenu();
        return KeyEventResult.handled;
      }
      if (widget.controller.isShortcutsVisible) {
        widget.controller.executeCommand(BuiPanelCommand.shortcutsToggle);
        return KeyEventResult.handled;
      }
      if (_dragSession != null ||
          _dividerSession != null ||
          _resizeSession != null ||
          _cameraDrag != null) {
        setState(_cancelActiveInteractions);
        return KeyEventResult.handled;
      }
    }

    if (!widget.enableKeyboardShortcuts) {
      return KeyEventResult.ignored;
    }
    final scope = BuiScope.read(context);
    if (scope.activeInlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }

    final keyName = _logicalKeyToPanelKey(key, event.character);
    if (keyName == null) {
      return KeyEventResult.ignored;
    }
    final hw = HardwareKeyboard.instance;
    final stroke = BuiPanelKeystroke(
      key: keyName,
      modifiers: BuiKeyModifiers(
        control: hw.isControlPressed,
        alt: hw.isAltPressed,
        shift: hw.isShiftPressed,
        meta: hw.isMetaPressed,
      ),
    );
    return widget.controller.handleKeystroke(stroke)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  String? _logicalKeyToPanelKey(LogicalKeyboardKey key, String? character) {
    if (key == LogicalKeyboardKey.arrowLeft) return 'ArrowLeft';
    if (key == LogicalKeyboardKey.arrowRight) return 'ArrowRight';
    if (key == LogicalKeyboardKey.arrowUp) return 'ArrowUp';
    if (key == LogicalKeyboardKey.arrowDown) return 'ArrowDown';
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      return 'Enter';
    }
    if (key == LogicalKeyboardKey.escape) return 'Escape';
    if (key == LogicalKeyboardKey.tab) return 'Tab';
    if (key == LogicalKeyboardKey.space) return 'Space';
    if (key == LogicalKeyboardKey.f6) return 'F6';
    if (key == LogicalKeyboardKey.slash) return '/';
    if (key == LogicalKeyboardKey.digit0) return '0';
    if (key == LogicalKeyboardKey.keyW) return 'W';
    if (key == LogicalKeyboardKey.keyT) return 'T';
    if (character != null && character.length == 1) {
      return character;
    }
    final label = key.keyLabel;
    return label.isEmpty ? null : label;
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final fullAccessible = focusMode == BuiFocusMode.fullAccessible;
    final ctrl = widget.controller;
    final doc = ctrl.rawDocument;
    final nav = ctrl.navigation;
    final gap = ctrl.options.gap;
    final pad = gap / 2.0;

    return BuiPanelWorkspaceScope(
      controller: ctrl,
      child: Semantics(
        container: true,
        label: 'Dockable panel workspace',
        child: Focus(
          focusNode: _focusNode,
          autofocus: widget.autofocus,
          onKeyEvent: _handleKeyEvent,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _handleWorkspacePointerDown,
            onPointerMove: _handleWorkspacePointerMove,
            onPointerUp: _handleWorkspacePointerUp,
            onPointerCancel: _handleWorkspacePointerCancel,
            onPointerSignal: _handlePointerSignal,
            onPointerPanZoomStart: _handlePanZoomStart,
            onPointerPanZoomUpdate: _handlePanZoomUpdate,
            child: Container(
              key: BuiPanelKeys.workspaceRoot,
              color: palette.background,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final size = Size(
                    constraints.hasBoundedWidth ? constraints.maxWidth : 1280.0,
                    constraints.hasBoundedHeight
                        ? constraints.maxHeight
                        : 800.0,
                  );
                  _viewport = size;
                  _scheduleViewportSync(size);
                  final entries = _computeEntriesForSize(size);
                  _renderEntries = entries;
                  final vp = (size.width, size.height);
                  final isEmpty = doc.root == null && doc.floating.isEmpty;

                  _panelScreenRects.clear();
                  final layers = <Widget>[];

                  // 1. Stage backdrop & empty stage slot
                  final stage = findStageNode(doc.root);
                  if (stage != null) {
                    final stageWorld = entries.rect(stage.id);
                    if (stageWorld != null) {
                      final stageRect = nav.panelScreenRect(
                        stageWorld,
                        viewport: vp,
                        gap: gap,
                      );
                      layers.add(
                        Positioned(
                          left: stageRect.x,
                          top: stageRect.y,
                          width: math.max(0.0, stageRect.w),
                          height: math.max(0.0, stageRect.h),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              palette.panelRadius,
                            ),
                            child: Container(
                              key: BuiPanelKeys.stage(stage.id),
                              color: palette.stage,
                              child: Stack(
                                fit: StackFit.expand,
                                children: <Widget>[
                                  if (widget.backdrop != null) widget.backdrop!,
                                  if (stage.child == null &&
                                      widget.stageEmpty != null)
                                    Center(child: widget.stageEmpty!),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                  }

                  // 2. Empty workspace slot
                  if (isEmpty && widget.empty != null) {
                    layers.add(
                      Positioned.fill(child: Center(child: widget.empty!)),
                    );
                  }

                  // 3. Docked panels
                  final dockedPanels = panelsOf(doc.root);
                  for (final BuiPanelNode panel in dockedPanels) {
                    final world = entries.rect(panel.id);
                    if (world == null) {
                      continue;
                    }
                    final screen = nav.panelScreenRect(
                      world,
                      viewport: vp,
                      gap: gap,
                    );
                    _panelScreenRects[panel.id] = screen;
                    if (screen.w <= 2.0 ||
                        screen.h <= 2.0 ||
                        screen.right < 0.0 ||
                        screen.bottom < 0.0 ||
                        screen.x > size.width ||
                        screen.y > size.height) {
                      continue;
                    }
                    final isDraggedWhole =
                        _dragSession != null &&
                        _dragSession!.active &&
                        !_dragSession!.isMultiTabDetach &&
                        _dragSession!.sourcePanel.id == panel.id;
                    layers.add(
                      Positioned(
                        left: screen.x,
                        top: screen.y,
                        width: screen.w,
                        height: screen.h,
                        child: BuiPanelFrame(
                          panel: panel,
                          rect: screen,
                          controller: ctrl,
                          palette: palette,
                          isFocused: ctrl.focusedPanelId == panel.id,
                          isFloating: false,
                          isLifted: false,
                          opacity: isDraggedWhole ? 0.35 : 1.0,
                          tabKeys: _tabKeys,
                          dragSession: _dragSession,
                          onPanelPointerDown: (PointerDownEvent ev) =>
                              _handlePanelPointerDown(
                                panel.id,
                                ev,
                                isFloating: false,
                              ),
                          onTabPointerDown: _handleTabPointerDown,
                          onOpenMenu: _openPanelMenu,
                          onCloseView: _handleCloseView,
                          onToggleDock: ({PointerDownEvent? event}) =>
                              _handleToggleDock(panel.id, event: event),
                        ),
                      ),
                    );
                  }

                  // 4. Interactive split dividers
                  if (!(_dragSession?.active ?? false)) {
                    final dividers = _collectDividers(
                      entries: entries,
                      nav: nav,
                      viewport: vp,
                      gap: gap,
                      pad: pad,
                    );
                    for (final _DividerSpec d in dividers) {
                      layers.add(
                        _buildDividerLayer(
                          d,
                          palette: palette,
                          fullAccessible: fullAccessible,
                        ),
                      );
                    }
                  }

                  // 5. Floating panels (stage layer first, then overlay layer, sorted by z)
                  final floats = List<BuiFloatingPanel>.of(doc.floating)
                    ..sort((BuiFloatingPanel a, BuiFloatingPanel b) {
                      final layerCmp =
                          (a.layer == BuiFloatingLayer.overlay ? 1 : 0)
                              .compareTo(
                                b.layer == BuiFloatingLayer.overlay ? 1 : 0,
                              );
                      return layerCmp != 0 ? layerCmp : a.z.compareTo(b.z);
                    });
                  for (final BuiFloatingPanel f in floats) {
                    final screen = computeFloatingScreenRect(
                      rect: f.rect,
                      layer: f.layer,
                      controller: ctrl,
                      entries: entries,
                      viewport: vp,
                    );
                    _panelScreenRects[f.panel.id] = screen;
                    final isDraggedWhole =
                        _dragSession != null &&
                        _dragSession!.active &&
                        !_dragSession!.isMultiTabDetach &&
                        _dragSession!.sourcePanel.id == f.panel.id;
                    layers.add(
                      Positioned(
                        left: screen.x,
                        top: screen.y,
                        width: math.max(kBuiMinFloatWidth, screen.w),
                        height: math.max(
                          ctrl.options.tabbarHeight + kBuiMinFloatBodyHeight,
                          screen.h,
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Positioned.fill(
                              child: BuiPanelFrame(
                                panel: f.panel,
                                rect: screen,
                                controller: ctrl,
                                palette: palette,
                                isFocused: ctrl.focusedPanelId == f.panel.id,
                                isFloating: true,
                                isLifted: false,
                                opacity: isDraggedWhole ? 0.35 : 1.0,
                                tabKeys: _tabKeys,
                                dragSession: _dragSession,
                                onPanelPointerDown: (PointerDownEvent ev) =>
                                    _handlePanelPointerDown(
                                      f.panel.id,
                                      ev,
                                      isFloating: true,
                                    ),
                                onTabPointerDown: _handleTabPointerDown,
                                onOpenMenu: _openPanelMenu,
                                onCloseView: _handleCloseView,
                                onToggleDock: ({PointerDownEvent? event}) =>
                                    _handleToggleDock(f.panel.id, event: event),
                              ),
                            ),
                            if (!isDraggedWhole)
                              Positioned.fill(
                                child: BuiFloatingResizeHandles(
                                  panelId: f.panel.id,
                                  onResizeStart: _handleFloatResizeStart,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }

                  // 6. Drag-and-drop preview & ghost card
                  if (_dragSession != null && _dragSession!.active) {
                    layers.add(
                      Positioned.fill(
                        child: BuiPanelDropPreviewOverlay(
                          session: _dragSession!,
                          controller: ctrl,
                          palette: palette,
                          viewport: size,
                        ),
                      ),
                    );
                  }

                  // 7. Free-camera marquee & snap-preview overlay
                  if (nav.marquee != null || nav.snapPreview != null) {
                    layers.add(
                      Positioned.fill(
                        child: BuiFreeNavGestureOverlay(
                          marquee: nav.marquee,
                          snapPreview: nav.snapPreview,
                          palette: palette,
                        ),
                      ),
                    );
                  }

                  // 8. Hidden panels restore tray
                  if (widget.showHiddenPanelsTray &&
                      ctrl.hiddenPanels.isNotEmpty) {
                    layers.add(
                      Positioned.fill(
                        child: BuiHiddenPanelsTray(
                          controller: ctrl,
                          palette: palette,
                        ),
                      ),
                    );
                  }

                  // 9. Undo closed tab toast
                  if (widget.showUndoToast && ctrl.undoToast != null) {
                    layers.add(
                      Positioned.fill(
                        child: BuiPanelUndoToast(
                          toast: ctrl.undoToast!,
                          palette: palette,
                          shortcutHint: ctrl.keymap.formatBinding(
                            BuiPanelCommand.viewReopen,
                            isMac: ctrl.options.isMac,
                          ),
                          onUndo: () => ctrl.undoClose(),
                          onDismiss: ctrl.dismissUndoToast,
                        ),
                      ),
                    );
                  }

                  // 10. Optional custom chrome slot
                  if (widget.chrome != null) {
                    layers.add(Positioned.fill(child: widget.chrome!));
                  }

                  // 11. Keyboard shortcuts modal overlay
                  if (ctrl.isShortcutsVisible) {
                    layers.add(
                      Positioned.fill(
                        child: BuiPanelShortcutsOverlay(
                          controller: ctrl,
                          palette: palette,
                          onDismiss: () => ctrl.executeCommand(
                            BuiPanelCommand.shortcutsToggle,
                          ),
                        ),
                      ),
                    );
                  }

                  // 12. Panel context menu overlay
                  if (_openMenu != null) {
                    layers.add(
                      Positioned.fill(
                        child: BuiPanelMenuOverlay(
                          popup: _openMenu!,
                          viewport: size,
                          palette: palette,
                          onDismiss: _dismissPanelMenu,
                        ),
                      ),
                    );
                  }

                  return ClipRect(
                    child: Stack(
                      key: _stackKey,
                      fit: StackFit.expand,
                      children: layers,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_DividerSpec> _collectDividers({
    required BuiLayoutEntries entries,
    required BuiPanelNavigationEngine nav,
    required (double, double) viewport,
    required double gap,
    required double pad,
  }) {
    final out = <_DividerSpec>[];
    final hitSize = math.max(8.0, gap + 4.0);
    for (final BuiLayoutEntry entry in entries.values) {
      if (entry.isRange) {
        continue;
      }
      final kind = entry.kind;
      if (kind is! BuiSplitEntryKind || kind.children.length < 2) {
        continue;
      }
      final r = nav.worldToScreen(entry.rect, viewport: viewport, gap: gap);
      final total = sumDoubles(kind.weights);
      if (total <= 0.0) {
        continue;
      }
      var accum = 0.0;
      for (var i = 0; i < kind.children.length - 1; i++) {
        accum += kind.weights[i];
        final boundary = accum / total;
        final rect = kind.axis == BuiSplitAxis.x
            ? BuiPanelRect(
                x: r.x + r.w * boundary - hitSize / 2.0,
                y: r.y + pad,
                w: hitSize,
                h: math.max(0.0, r.h - gap),
              )
            : BuiPanelRect(
                x: r.x + pad,
                y: r.y + r.h * boundary - hitSize / 2.0,
                w: math.max(0.0, r.w - gap),
                h: hitSize,
              );
        if (rect.right > 0.0 &&
            rect.bottom > 0.0 &&
            rect.x < viewport.$1 &&
            rect.y < viewport.$2) {
          out.add(
            _DividerSpec(
              splitId: entry.id,
              index: i,
              axis: kind.axis,
              rect: rect,
              boundary: boundary,
              splitWorldRect: entry.rect,
            ),
          );
        }
      }
    }
    return out;
  }

  Widget _buildDividerLayer(
    _DividerSpec divider, {
    required BuiPanelPalette palette,
    required bool fullAccessible,
  }) {
    final keyStr = '${divider.splitId}:${divider.index}';
    final isActive =
        _dividerSession != null &&
        _dividerSession!.splitId == divider.splitId &&
        _dividerSession!.index == divider.index;
    final isHovered = _hoveredDividerKey == keyStr;
    final isX = divider.axis == BuiSplitAxis.x;
    final snapFraction = isActive ? _dividerSession!.snappedFraction : null;

    return Positioned(
      left: divider.rect.x,
      top: divider.rect.y,
      width: math.max(0.0, divider.rect.w),
      height: math.max(0.0, divider.rect.h),
      child: Semantics(
        label: isX ? 'Vertical split divider' : 'Horizontal split divider',
        value: '${(divider.boundary * 100).round()}%',
        child: Focus(
          canRequestFocus: fullAccessible,
          onKeyEvent: (FocusNode node, KeyEvent ev) {
            if (ev is! KeyDownEvent && ev is! KeyRepeatEvent) {
              return KeyEventResult.ignored;
            }
            final k = ev.logicalKey;
            final dec = isX
                ? LogicalKeyboardKey.arrowLeft
                : LogicalKeyboardKey.arrowUp;
            final inc = isX
                ? LogicalKeyboardKey.arrowRight
                : LogicalKeyboardKey.arrowDown;
            if (k == dec) {
              _handleDividerKeyNudge(
                divider,
                false,
                HardwareKeyboard.instance.isShiftPressed,
              );
              return KeyEventResult.handled;
            }
            if (k == inc) {
              _handleDividerKeyNudge(
                divider,
                true,
                HardwareKeyboard.instance.isShiftPressed,
              );
              return KeyEventResult.handled;
            }
            if (k == LogicalKeyboardKey.enter ||
                k == LogicalKeyboardKey.space) {
              widget.controller.equalizeSplit(divider.splitId);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: isX
                ? SystemMouseCursors.resizeColumn
                : SystemMouseCursors.resizeRow,
            onEnter: (_) => setState(() => _hoveredDividerKey = keyStr),
            onExit: (_) {
              if (_hoveredDividerKey == keyStr) {
                setState(() => _hoveredDividerKey = null);
              }
            },
            child: Listener(
              key: BuiPanelKeys.divider(divider.splitId, divider.index),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (PointerDownEvent ev) =>
                  _handleDividerPointerDown(divider, ev),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: <Widget>[
                  if (isActive || isHovered)
                    Center(
                      child: Container(
                        width: isX ? 3.0 : double.infinity,
                        height: isX ? double.infinity : 3.0,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(
                            alpha: isActive ? 1.0 : 0.78,
                          ),
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                  if (snapFraction != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.0,
                        vertical: 2.0,
                      ),
                      decoration: BoxDecoration(
                        color: palette.toastBackground,
                        borderRadius: BorderRadius.circular(4.0),
                        border: Border.all(color: palette.accent),
                      ),
                      child: Text(
                        '${(snapFraction * 100).round()}%',
                        style: TextStyle(
                          color: palette.toastText,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
