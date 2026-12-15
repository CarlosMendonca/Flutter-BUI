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

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_weight.dart';

/// Blender's `sqrt(t)` ease-out curve (`interface_anim.cc`) used for `0.30s`
/// panel expand/collapse animations.
class BuiSqrtCurve extends Curve {
  const BuiSqrtCurve();

  @override
  double transformInternal(double t) => math.sqrt(t);
}

/// Optional parent container managing a vertical stack of [BuiPanel]s for
/// Blender's **`Ctrl+Click` solo-expand** (collapsing all sibling panels except
/// the Ctrl-clicked one) and **drag-grip reordering** ([onReorder]).
class BuiPanelGroup extends StatefulWidget {
  const BuiPanelGroup({
    super.key,
    required this.children,
    this.spacing,
    this.padding,
    this.onReorder,
    this.enabled = true,
  });

  final List<Widget> children;
  final double? spacing;
  final EdgeInsetsGeometry? padding;
  final void Function(int oldIndex, int newIndex)? onReorder;
  final bool enabled;

  @override
  State<BuiPanelGroup> createState() => _BuiPanelGroupState();
}

class _BuiPanelGroupState extends State<BuiPanelGroup> {
  final Map<int, _BuiPanelState> _panelsByIndex = <int, _BuiPanelState>{};
  final Map<int, GlobalKey> _slotKeys = <int, GlobalKey>{};
  int? _draggingIndex;

  void _registerPanel(int index, _BuiPanelState panelState) {
    _panelsByIndex[index] = panelState;
  }

  void _unregisterPanel(int index, _BuiPanelState panelState) {
    if (identical(_panelsByIndex[index], panelState)) {
      _panelsByIndex.remove(index);
    }
  }

  void _soloExpand(int targetIndex) {
    for (final entry in _panelsByIndex.entries.toList()) {
      entry.value._setCollapsedFromGroup(entry.key != targetIndex);
    }
  }

  void _movePanel(int oldIndex, int newIndex) {
    final cb = widget.onReorder;
    if (cb == null) return;
    final count = widget.children.length;
    if (oldIndex < 0 ||
        oldIndex >= count ||
        newIndex < 0 ||
        newIndex >= count ||
        oldIndex == newIndex) {
      return;
    }
    cb(oldIndex, newIndex);
  }

  void _beginGripDrag(int index) {
    if (widget.onReorder == null) return;
    setState(() => _draggingIndex = index);
  }

  void _updateGripDrag(Offset globalPosition) {
    final current = _draggingIndex;
    if (current == null || widget.onReorder == null) return;

    final count = widget.children.length;
    var target = current;
    for (var i = 0; i < count; i++) {
      if (i == current) continue;
      final ro = _slotKeys[i]?.currentContext?.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) continue;
      final topLeft = ro.localToGlobal(Offset.zero);
      final midY = topLeft.dy + ro.size.height * 0.5;
      if (i < current && globalPosition.dy < midY) {
        target = math.min(target, i);
      } else if (i > current && globalPosition.dy > midY) {
        target = math.max(target, i);
      }
    }

    if (target != current) {
      setState(() => _draggingIndex = target);
      widget.onReorder!(current, target);
    }
  }

  void _endGripDrag() {
    if (_draggingIndex != null) {
      setState(() => _draggingIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final gap = widget.spacing ?? (metrics.spaceY * 2.0);
    final count = widget.children.length;

    for (final k in _slotKeys.keys.where((int k) => k >= count).toList()) {
      _slotKeys.remove(k);
    }

    final items = <Widget>[];
    for (var i = 0; i < count; i++) {
      if (i > 0 && gap > 0) {
        items.add(SizedBox(height: gap));
      }
      final slotKey = _slotKeys.putIfAbsent(i, GlobalKey.new);
      final isDragging = _draggingIndex == i;
      Widget slot = KeyedSubtree(
        key: slotKey,
        child: _BuiPanelGroupItemScope(
          group: this,
          index: i,
          count: count,
          canReorder: widget.onReorder != null,
          child: widget.children[i],
        ),
      );
      if (isDragging) {
        slot = Opacity(opacity: 0.85, child: slot);
      }
      items.add(slot);
    }

    Widget col = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    );

    if (widget.padding != null) {
      col = Padding(padding: widget.padding!, child: col);
    }

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: col,
    );
  }
}

class _BuiPanelGroupItemScope extends InheritedWidget {
  const _BuiPanelGroupItemScope({
    required this.group,
    required this.index,
    required this.count,
    required this.canReorder,
    required super.child,
  });

  final _BuiPanelGroupState? group;
  final int index;
  final int count;
  final bool canReorder;

  static _BuiPanelGroupItemScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BuiPanelGroupItemScope>();

  @override
  bool updateShouldNotify(_BuiPanelGroupItemScope oldWidget) =>
      oldWidget.group != group ||
      oldWidget.index != index ||
      oldWidget.count != count ||
      oldWidget.canReorder != canReorder;
}

class _BuiPanelDepthScope extends InheritedWidget {
  const _BuiPanelDepthScope({required super.child});

  static bool isInsidePanel(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BuiPanelDepthScope>() != null;

  @override
  bool updateShouldNotify(_BuiPanelDepthScope oldWidget) => false;
}

/// Collapsible Blender region panel (`interface_panel.cc` / `bk_cls_panel` in
/// `kit_widgets.c`).
///
/// Supports both controlled (`collapsed` + `onToggle`) and stateful uncontrolled
/// (`defaultCollapsed` or `collapsed` without `onToggle`) modes, nested
/// sub-panel styling, `0.30s` `sqrt(t)` expand/collapse animation, pointer
/// drag-sweep toggling across stacked panel headers, `Ctrl+Click` solo-expand,
/// and drag-grip reordering inside [BuiPanelGroup].
class BuiPanel extends StatefulWidget {
  const BuiPanel({
    super.key,
    required this.title,
    this.children = const <Widget>[],
    this.collapsed,
    this.defaultCollapsed = false,
    this.icon,
    this.headerWidgets = const <Widget>[],
    this.category,
    this.isSubPanel = false,
    this.showGrip,
    this.onToggle,
    this.enabled = true,
  });

  final String title;
  final List<Widget> children;

  /// Controlled collapsed state when paired with [onToggle], or initial
  /// collapsed state if [onToggle] is omitted.
  final bool? collapsed;

  /// Initial collapsed state when [collapsed] is omitted.
  final bool defaultCollapsed;

  /// Optional leading icon rendered before [title].
  final Object? icon;

  /// Optional interactive controls placed in the panel header (e.g. a master checkbox).
  final List<Widget> headerWidgets;

  /// Category tab name when placed inside a [BuiSidebar] (`Item`, `Tool`, `View`, etc.).
  final String? category;

  /// Explicitly forces sub-panel appearance; also auto-detected when nested
  /// inside an ancestor [BuiPanel].
  final bool isSubPanel;

  /// Whether to render the right-hand `2×4` drag-grip dots (defaults to `true`
  /// on top-level panels and `false` on sub-panels).
  final bool? showGrip;

  /// Called with the next `collapsed` boolean when toggled.
  final ValueChanged<bool>? onToggle;

  final bool enabled;

  @override
  State<BuiPanel> createState() => _BuiPanelState();
}

class _BuiPanelState extends State<BuiPanel>
    with SingleTickerProviderStateMixin
    implements BuiSweepToggleTarget {
  static const Duration _kAnimDuration = Duration(milliseconds: 300);

  late bool _uncontrolledCollapsed;
  late final AnimationController _controller;
  late final CurvedAnimation _openAnimation;

  final GlobalKey _headerKey = GlobalKey();
  final GlobalKey _headerWidgetsKey = GlobalKey();
  final FocusNode _headerFocusNode = FocusNode(debugLabel: 'BuiPanelHeader');

  BuiPointerSweepArena? _registeredArena;
  _BuiPanelGroupState? _registeredGroup;
  int? _registeredGroupIndex;

  bool _headerHovered = false;
  bool _gripHovered = false;
  bool _headerFocused = false;
  bool _activeGripDrag = false;
  bool _activeHeaderSweep = false;

  bool get _isControlled => widget.collapsed != null && widget.onToggle != null;

  bool get _effectiveCollapsed =>
      _isControlled ? widget.collapsed! : _uncontrolledCollapsed;

  @override
  void initState() {
    super.initState();
    _uncontrolledCollapsed = widget.collapsed ?? widget.defaultCollapsed;
    final initialOpen = _effectiveCollapsed ? 0.0 : 1.0;
    _controller = AnimationController(
      vsync: this,
      duration: _kAnimDuration,
      value: initialOpen,
    );
    _openAnimation = CurvedAnimation(
      parent: _controller,
      curve: const BuiSqrtCurve(),
      reverseCurve: const BuiSqrtCurve().flipped,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextArena = BuiScope.read(context).sweepArena;
    if (!identical(_registeredArena, nextArena)) {
      _registeredArena?.unregisterToggleTarget(this);
      _registeredArena = nextArena;
      nextArena.registerToggleTarget(this);
    }

    final groupScope = _BuiPanelGroupItemScope.maybeOf(context);
    final nextGroup = groupScope?.group;
    final nextIndex = groupScope?.index;
    if (!identical(_registeredGroup, nextGroup) ||
        _registeredGroupIndex != nextIndex) {
      if (_registeredGroup != null && _registeredGroupIndex != null) {
        _registeredGroup!._unregisterPanel(_registeredGroupIndex!, this);
      }
      _registeredGroup = nextGroup;
      _registeredGroupIndex = nextIndex;
      if (nextGroup != null && nextIndex != null) {
        nextGroup._registerPanel(nextIndex, this);
      }
    }

    // Keep animation controller synced if animations were disabled mid-flight.
    if (!BuiScope.animationsEnabledOf(context) && _controller.isAnimating) {
      _controller.value = _effectiveCollapsed ? 0.0 : 1.0;
    }
  }

  @override
  void didUpdateWidget(BuiPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.collapsed != null && widget.collapsed != oldWidget.collapsed) {
      _uncontrolledCollapsed = widget.collapsed!;
      _driveOpenAnimation(!widget.collapsed!);
    }
  }

  @override
  void dispose() {
    if (_registeredGroup != null && _registeredGroupIndex != null) {
      _registeredGroup!._unregisterPanel(_registeredGroupIndex!, this);
    }
    _registeredArena?.unregisterToggleTarget(this);
    _headerFocusNode.dispose();
    _openAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _driveOpenAnimation(bool open) {
    final target = open ? 1.0 : 0.0;
    final animate = mounted && BuiScope.animationsEnabledOf(context);
    if (!animate) {
      _controller.value = target;
      return;
    }
    if (open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _requestCollapsedChange(bool nextCollapsed) {
    if (nextCollapsed == _effectiveCollapsed) return;
    if (_isControlled) {
      widget.onToggle!(nextCollapsed);
    } else {
      setState(() {
        _uncontrolledCollapsed = nextCollapsed;
      });
      _driveOpenAnimation(!nextCollapsed);
      widget.onToggle?.call(nextCollapsed);
    }
  }

  void _setCollapsedFromGroup(bool nextCollapsed) {
    _requestCollapsedChange(nextCollapsed);
  }

  void _toggleFromUser() {
    _requestCollapsedChange(!_effectiveCollapsed);
  }

  void _soloExpand() {
    final group = _registeredGroup;
    final idx = _registeredGroupIndex;
    if (group != null && idx != null) {
      group._soloExpand(idx);
    } else {
      _requestCollapsedChange(false);
    }
  }

  // ---------------------------------------------------------------------------
  // BuiSweepToggleTarget (`sweepGroup: 'panel_header'`)
  // ---------------------------------------------------------------------------

  @override
  String get sweepGroup => 'panel_header';

  @override
  Rect? get globalSweepBounds {
    final ro = _headerKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  /// Sweep state uses `open` (`!collapsed`) so sweeping across stacked headers
  /// matches the initiator's open/closed action.
  @override
  bool get sweepValue => !_effectiveCollapsed;

  @override
  void applySweepValue(bool newOpenValue) {
    if (!mounted || !widget.enabled || !BuiDisabledScope.readEnabled(context)) {
      return;
    }
    _requestCollapsedChange(!newOpenValue);
  }

  // ---------------------------------------------------------------------------
  // Hit-testing & Pointer / Keyboard Handlers
  // ---------------------------------------------------------------------------

  bool _isPointInsideHeaderWidgets(Offset globalPos) {
    if (widget.headerWidgets.isEmpty) return false;
    final ro = _headerWidgetsKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return false;
    final rect = ro.localToGlobal(Offset.zero) & ro.size;
    return rect.contains(globalPos);
  }

  bool _isLocalPointOnGrip(
    Offset localPos,
    double width,
    BuiMetrics metrics,
    bool showGrip,
  ) {
    if (!showGrip) return false;
    final gripW = (1.15 * metrics.unit).roundToDouble();
    return localPos.dx >= width - gripW;
  }

  void _handleHeaderPointerDown(
    PointerDownEvent event, {
    required double headerWidth,
    required BuiMetrics metrics,
    required bool showGrip,
    required bool canReorder,
  }) {
    if (event.buttons != kPrimaryMouseButton) return;
    if (_isPointInsideHeaderWidgets(event.position)) return;

    final onGrip = _isLocalPointOnGrip(
      event.localPosition,
      headerWidth,
      metrics,
      showGrip,
    );
    if (onGrip &&
        canReorder &&
        _registeredGroup != null &&
        _registeredGroupIndex != null) {
      _activeGripDrag = true;
      _registeredGroup!._beginGripDrag(_registeredGroupIndex!);
      return;
    }

    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;
    if (ctrlHeld && _registeredGroup != null && _registeredGroupIndex != null) {
      _soloExpand();
      return;
    }

    final arena = BuiScope.read(context).sweepArena;
    _activeHeaderSweep = true;
    arena.beginToggleSweep(
      initiator: this,
      newState: _effectiveCollapsed, // Toggle to open if currently collapsed.
      globalPosition: event.position,
    );
  }

  void _handleHeaderPointerMove(PointerMoveEvent event) {
    if (_activeGripDrag) {
      _registeredGroup?._updateGripDrag(event.position);
      return;
    }
    if (_activeHeaderSweep) {
      BuiScope.read(context).sweepArena.updateToggleSweep(event.position);
    }
  }

  void _handleHeaderPointerUp(PointerUpEvent event) {
    if (_activeGripDrag) {
      _activeGripDrag = false;
      _registeredGroup?._endGripDrag();
      return;
    }
    if (_activeHeaderSweep) {
      _activeHeaderSweep = false;
      final scope = BuiScope.read(context);
      scope.sweepArena.endToggleSweep(scope.undoStack);
    }
  }

  void _handleHeaderPointerCancel(PointerCancelEvent event) {
    if (_activeGripDrag) {
      _activeGripDrag = false;
      _registeredGroup?._endGripDrag();
      return;
    }
    if (_activeHeaderSweep) {
      _activeHeaderSweep = false;
      final scope = BuiScope.read(context);
      scope.sweepArena.endToggleSweep(scope.undoStack, cancel: true);
    }
  }

  KeyEventResult _handleHeaderKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final hw = HardwareKeyboard.instance;
    final ctrl = hw.isControlPressed || hw.isMetaPressed;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        (key == LogicalKeyboardKey.keyA && !ctrl)) {
      if (ctrl) {
        _soloExpand();
      } else {
        _toggleFromUser();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildBody(BuiMetrics metrics) {
    if (widget.children.isEmpty) {
      return const SizedBox.shrink();
    }
    final inset = metrics.panelBodyInset;
    final gap = metrics.spaceY;
    final subMargin = (0.1 * metrics.unit).roundToDouble();

    // Group runs of regular content (inset by panelBodyInset on all sides)
    // vs nested sub-panels (full-width minus 0.1 * unit margin, matching
    // ED_region_panels_layout_ex in kit_widgets.c).
    final segments = <Widget>[];
    final currentRun = <Widget>[];

    void flushRun() {
      if (currentRun.isEmpty) return;
      final runItems = <Widget>[];
      for (var i = 0; i < currentRun.length; i++) {
        if (i > 0 && gap > 0) {
          runItems.add(SizedBox(height: gap));
        }
        runItems.add(currentRun[i]);
      }
      segments.add(
        Padding(
          padding: EdgeInsets.all(inset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: runItems,
          ),
        ),
      );
      currentRun.clear();
    }

    for (final child in widget.children) {
      if (child is BuiPanel) {
        flushRun();
        segments.add(
          Padding(
            padding: EdgeInsets.only(
              left: subMargin,
              right: subMargin,
              bottom: subMargin,
            ),
            child: child,
          ),
        );
      } else {
        currentRun.add(child);
      }
    }
    flushRun();

    return _BuiPanelDepthScope(
      child: _BuiPanelGroupItemScope(
        group: null,
        index: 0,
        count: 0,
        canReorder: false,
        child: BuiStitchScope(
          corners: BuiCorners.all,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: segments,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final effectiveSubPanel =
        widget.isSubPanel || _BuiPanelDepthScope.isInsidePanel(context);
    final effectiveShowGrip = widget.showGrip ?? !effectiveSubPanel;
    final isCollapsed = _effectiveCollapsed;

    final groupScope = effectiveSubPanel
        ? null
        : _BuiPanelGroupItemScope.maybeOf(context);
    final canReorder =
        groupScope != null && groupScope.canReorder && groupScope.group != null;
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;

    final headerHeight = metrics.panelHeaderHeight;
    final indent = effectiveSubPanel ? metrics.subPanelIndent : 0.0;
    final resolvedIcon = resolveBuiIcon(widget.icon);

    final customActions = <CustomSemanticsAction, VoidCallback>{
      const CustomSemanticsAction(label: 'Solo expand panel'): _soloExpand,
      if (canReorder && groupScope.index > 0)
        const CustomSemanticsAction(label: 'Move panel up'): () => groupScope
            .group!
            ._movePanel(groupScope.index, groupScope.index - 1),
      if (canReorder && groupScope.index < groupScope.count - 1)
        const CustomSemanticsAction(label: 'Move panel down'): () => groupScope
            .group!
            ._movePanel(groupScope.index, groupScope.index + 1),
    };

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _openAnimation,
          BuiIconCache.instance,
        ]),
        builder: (BuildContext context, Widget? cachedBody) {
          final openFactor = BuiScope.animationsEnabledOf(context)
              ? _openAnimation.value.clamp(0.0, 1.0)
              : (isCollapsed ? 0.0 : 1.0);

          final headerContent = LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final maxW = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 240.0 * metrics.scale;
              final chevronSlotW = 1.1 * metrics.unit;
              final gripReserve = effectiveShowGrip
                  ? (1.15 * metrics.unit)
                  : metrics.padX;

              return Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: isInteractive
                    ? (PointerDownEvent ev) => _handleHeaderPointerDown(
                        ev,
                        headerWidth: maxW,
                        metrics: metrics,
                        showGrip: effectiveShowGrip,
                        canReorder: canReorder,
                      )
                    : null,
                onPointerMove: isInteractive ? _handleHeaderPointerMove : null,
                onPointerUp: isInteractive ? _handleHeaderPointerUp : null,
                onPointerCancel: isInteractive
                    ? _handleHeaderPointerCancel
                    : null,
                child: MouseRegion(
                  cursor: _gripHovered && canReorder
                      ? SystemMouseCursors.move
                      : SystemMouseCursors.basic,
                  onEnter: (_) => setState(() => _headerHovered = true),
                  onHover: (PointerHoverEvent ev) {
                    final overGrip = _isLocalPointOnGrip(
                      ev.localPosition,
                      maxW,
                      metrics,
                      effectiveShowGrip,
                    );
                    if (overGrip != _gripHovered) {
                      setState(() => _gripHovered = overGrip);
                    }
                  },
                  onExit: (_) => setState(() {
                    _headerHovered = false;
                    _gripHovered = false;
                  }),
                  child: SizedBox(
                    key: _headerKey,
                    height: headerHeight,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _BuiPanelHeaderContentPainter(
                        title: widget.title,
                        icon: resolvedIcon,
                        theme: theme,
                        metrics: metrics,
                        openFactor: openFactor,
                        isSubPanel: effectiveSubPanel,
                        showGrip: effectiveShowGrip,
                        hovered: _headerHovered,
                        focused:
                            _headerFocused &&
                            focusMode == BuiFocusMode.fullAccessible,
                        indent: indent,
                        headerWidgetsKey: widget.headerWidgets.isEmpty
                            ? null
                            : _headerWidgetsKey,
                        gripReserve: gripReserve,
                      ),
                      child: widget.headerWidgets.isEmpty
                          ? null
                          : Padding(
                              padding: EdgeInsets.only(
                                left: indent + chevronSlotW,
                                right: gripReserve,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  key: _headerWidgetsKey,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    for (
                                      var i = 0;
                                      i < widget.headerWidgets.length;
                                      i++
                                    ) ...<Widget>[
                                      if (i > 0)
                                        SizedBox(width: metrics.spaceX),
                                      widget.headerWidgets[i],
                                    ],
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              );
            },
          );

          final semanticHeader = Semantics(
            container: true,
            header: true,
            label: widget.title,
            expanded: !isCollapsed,
            enabled: isInteractive,
            onTap: isInteractive ? _toggleFromUser : null,
            customSemanticsActions: isInteractive
                ? customActions
                : const <CustomSemanticsAction, VoidCallback>{},
            child: Focus(
              focusNode: _headerFocusNode,
              canRequestFocus:
                  isInteractive && focusMode == BuiFocusMode.fullAccessible,
              onFocusChange: (bool f) => setState(() => _headerFocused = f),
              onKeyEvent: isInteractive ? _handleHeaderKey : null,
              child: headerContent,
            ),
          );

          return CustomPaint(
            painter: _BuiPanelCardPainter(
              theme: theme,
              metrics: metrics,
              openFactor: openFactor,
              headerHeight: headerHeight,
              isSubPanel: effectiveSubPanel,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                semanticHeader,
                if (openFactor > 0.0 && cachedBody != null)
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: openFactor,
                      child: ExcludeSemantics(
                        excluding: isCollapsed,
                        child: IgnorePointer(
                          ignoring: isCollapsed,
                          child: cachedBody,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: widget.children.isEmpty ? null : _buildBody(metrics),
      ),
    );
  }
}

class _BuiPanelCardPainter extends CustomPainter {
  const _BuiPanelCardPainter({
    required this.theme,
    required this.metrics,
    required this.openFactor,
    required this.headerHeight,
    required this.isSubPanel,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double openFactor;
  final double headerHeight;
  final bool isSubPanel;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final radius = theme.panelRoundness * metrics.unitDouble;
    final hh = math.min(headerHeight, size.height);
    final isOpen = openFactor > 0.005 && size.height > hh + 0.5;

    if (isSubPanel) {
      if (isOpen) {
        final bodyRect = Rect.fromLTWH(0, hh, size.width, size.height - hh);
        final bodyRRect = BuiCorners.toRRect(
          bodyRect,
          BuiCorners.bottom,
          radius * 0.5,
        );
        canvas.drawRRect(bodyRRect, Paint()..color = theme.panelSubBack);
      }
      return;
    }

    // Top-level panel header backdrop
    final headerRect = Rect.fromLTWH(0, 0, size.width, hh);
    final headerCorners = isOpen ? BuiCorners.top : BuiCorners.all;
    canvas.drawRRect(
      BuiCorners.toRRect(headerRect, headerCorners, radius),
      Paint()..color = theme.panelHeader,
    );

    // Top-level panel body backdrop
    if (isOpen) {
      final bodyRect = Rect.fromLTWH(0, hh, size.width, size.height - hh);
      canvas.drawRRect(
        BuiCorners.toRRect(bodyRect, BuiCorners.bottom, radius),
        Paint()..color = theme.panelBack,
      );
    }

    // Panel card outline
    if (theme.panelOutline.a > 0) {
      final cardRect = Rect.fromLTWH(
        0,
        0,
        size.width,
        isOpen ? size.height : hh,
      );
      final px = metrics.px;
      final outerRRect = BuiCorners.toRRect(cardRect, BuiCorners.all, radius);
      final innerRect = cardRect.deflate(px);
      if (innerRect.width > 0 && innerRect.height > 0) {
        final innerRRect = BuiCorners.toRRect(
          innerRect,
          BuiCorners.all,
          math.max(0.0, radius - px),
        );
        canvas.drawDRRect(
          outerRRect,
          innerRRect,
          Paint()..color = theme.panelOutline,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BuiPanelCardPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.openFactor != openFactor ||
      oldDelegate.headerHeight != headerHeight ||
      oldDelegate.isSubPanel != isSubPanel;
}

class _BuiPanelHeaderContentPainter extends CustomPainter {
  const _BuiPanelHeaderContentPainter({
    required this.title,
    required this.icon,
    required this.theme,
    required this.metrics,
    required this.openFactor,
    required this.isSubPanel,
    required this.showGrip,
    required this.hovered,
    required this.focused,
    required this.indent,
    required this.headerWidgetsKey,
    required this.gripReserve,
  });

  final String title;
  final BuiIconData? icon;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double openFactor;
  final bool isSubPanel;
  final bool showGrip;
  final bool hovered;
  final bool focused;
  final double indent;
  final GlobalKey? headerWidgetsKey;
  final double gripReserve;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final unit = metrics.unitDouble;
    final hh = size.height;

    // 1. Disclosure chevron
    final chevronCenter = Offset(indent + 0.55 * unit, hh * 0.5);
    final chevronAlpha = hovered ? 1.0 : 0.8;
    BuiWidgetPainter.paintPanelChevron(
      canvas,
      chevronCenter,
      metrics.iconSize,
      theme.text.withValues(alpha: theme.text.a * chevronAlpha),
      openFactor,
    );

    // 2. Compute x offset after optional headerWidgets
    var tx = indent + 1.1 * unit;
    final hwRo = headerWidgetsKey?.currentContext?.findRenderObject();
    if (hwRo is RenderBox && hwRo.hasSize && hwRo.size.width > 0) {
      tx += hwRo.size.width + 0.35 * unit;
    }

    // 3. Optional panel icon
    if (icon != null) {
      final iconSize = metrics.iconSize;
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(tx + iconSize * 0.5, hh * 0.5),
        size: iconSize,
        themeTextColor: theme.text,
      );
      tx += iconSize + 0.25 * unit;
    }

    // 4. Panel title (`softPanelShadow: true` on top-level panels, 1px shadow on sub-panels)
    final maxTitleRight = math.max(tx, size.width - gripReserve);
    final titleBounds = Rect.fromLTRB(tx, 0, maxTitleRight, hh);
    BuiTypography.paintText(
      canvas,
      title,
      titleBounds,
      metrics: metrics,
      color: hovered ? theme.textHi : theme.text,
      softPanelShadow: !isSubPanel,
      shadow: isSubPanel,
    );

    // 5. Right-hand 2x4 grip dots
    if (showGrip && size.width > 3.0 * unit) {
      var gripAlpha = hovered ? 0.85 : 0.55;
      if (size.width < 5.0 * unit) {
        gripAlpha *= ((size.width - unit) / (4.0 * unit)).clamp(0.0, 1.0);
      }
      final gripCenter = Offset(size.width - 0.55 * unit, hh * 0.5);
      BuiWidgetPainter.paintGripDots(
        canvas,
        gripCenter,
        metrics.scale,
        theme.text.withValues(alpha: theme.text.a * gripAlpha),
      );
    }

    // 6. Accessibility focus ring
    if (focused) {
      final rad = isSubPanel
          ? theme.regular.roundness * unit
          : theme.panelRoundness * unit;
      BuiWidgetPainter.paintFocusRing(
        canvas,
        Offset.zero & size,
        corners: openFactor > 0.01 && !isSubPanel
            ? BuiCorners.top
            : BuiCorners.all,
        radius: rad,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiPanelHeaderContentPainter oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.icon != icon ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.openFactor != openFactor ||
      oldDelegate.isSubPanel != isSubPanel ||
      oldDelegate.showGrip != showGrip ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focused != focused ||
      oldDelegate.indent != indent ||
      oldDelegate.gripReserve != gripReserve;
}
