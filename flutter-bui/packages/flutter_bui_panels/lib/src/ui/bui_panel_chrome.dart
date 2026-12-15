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
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../controller/bui_panel_view_type.dart';
import '../controller/bui_panel_workspace_controller.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panel_navigation.dart';
import 'bui_panel_drag.dart';
import 'bui_panel_theme.dart';

/// Inherited scope exposing the nearest [BuiPanelWorkspaceController] to
/// descendant view widgets.
class BuiPanelWorkspaceScope extends InheritedWidget {
  const BuiPanelWorkspaceScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final BuiPanelWorkspaceController controller;

  static BuiPanelWorkspaceController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<BuiPanelWorkspaceScope>()
      ?.controller;

  static BuiPanelWorkspaceController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(
      controller != null,
      'No BuiPanelWorkspaceScope found in context. Wrap in BuiPanelWorkspace.',
    );
    return controller!;
  }

  @override
  bool updateShouldNotify(BuiPanelWorkspaceScope oldWidget) =>
      !identical(oldWidget.controller, controller);
}

/// Inherited scope exposing the enclosing panel's [BuiPanelViewHandle] to
/// content widgets rendered inside a panel view.
class BuiPanelViewScope extends InheritedWidget {
  const BuiPanelViewScope({
    super.key,
    required this.handle,
    required super.child,
  });

  final BuiPanelViewHandle handle;

  static BuiPanelViewHandle? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BuiPanelViewScope>()?.handle;

  static BuiPanelViewHandle of(BuildContext context) {
    final handle = maybeOf(context);
    assert(
      handle != null,
      'No BuiPanelViewScope found in context. Must be called inside a panel view.',
    );
    return handle!;
  }

  @override
  bool updateShouldNotify(BuiPanelViewScope oldWidget) =>
      oldWidget.handle.viewId != handle.viewId;
}

/// Effective tab-bar presentation mode (`BarMode` in `features.rs`).
enum BuiEffectiveBarMode { normal, overlay, hidden }

/// Computes how [panel]'s tab bar should be rendered.
BuiEffectiveBarMode computeEffectiveBarMode({
  required BuiPanelNode panel,
  required BuiPanelWorkspaceController controller,
  required bool isLifted,
}) {
  final modes = panel.views
      .map((String v) => controller.rulesOf(v).tabbar)
      .toList(growable: false);
  if (modes.isNotEmpty &&
      modes.every((BuiTabbarMode m) => m == BuiTabbarMode.never)) {
    return BuiEffectiveBarMode.hidden;
  }
  if (panel.views.length == 1) {
    return switch (modes.first) {
      BuiTabbarMode.auto when isLifted => BuiEffectiveBarMode.normal,
      BuiTabbarMode.auto => BuiEffectiveBarMode.hidden,
      BuiTabbarMode.overlay => BuiEffectiveBarMode.overlay,
      BuiTabbarMode.always => BuiEffectiveBarMode.normal,
      BuiTabbarMode.never => BuiEffectiveBarMode.hidden,
    };
  }
  return BuiEffectiveBarMode.normal;
}

/// Callback invoked when the user presses on a tab or tab bar.
typedef BuiTabPointerDownCallback =
    void Function(BuiPanelNode panel, String? viewId, PointerDownEvent event);

/// Callback invoked when opening a panel's context menu.
typedef BuiOpenPanelMenuCallback =
    void Function(
      String panelId,
      Offset globalPosition, {
      PointerDownEvent? event,
    });

/// Callback invoked when closing a view from tab chrome.
typedef BuiCloseViewCallback =
    void Function(String viewId, {PointerDownEvent? event});

/// Callback invoked when toggling floating/docked state from tab chrome.
typedef BuiToggleDockCallback = void Function({PointerDownEvent? event});

/// Callback invoked when starting an 8-way floating panel resize drag.
typedef BuiFloatResizeStartCallback =
    void Function(
      String panelId,
      BuiResizeDirection direction,
      PointerDownEvent event,
    );

/// Blender-styled docked or floating panel frame (`render_panel` in `render.rs`).
class BuiPanelFrame extends StatelessWidget {
  const BuiPanelFrame({
    super.key,
    required this.panel,
    required this.rect,
    required this.controller,
    required this.palette,
    required this.isFocused,
    required this.isFloating,
    required this.isLifted,
    required this.tabKeys,
    required this.dragSession,
    required this.onPanelPointerDown,
    required this.onTabPointerDown,
    required this.onOpenMenu,
    required this.onCloseView,
    required this.onToggleDock,
    this.opacity = 1.0,
  });

  final BuiPanelNode panel;
  final BuiPanelRect rect;
  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;
  final bool isFocused;
  final bool isFloating;
  final bool isLifted;
  final Map<String, GlobalKey> tabKeys;
  final BuiPanelDragSession? dragSession;
  final ValueChanged<PointerDownEvent> onPanelPointerDown;
  final BuiTabPointerDownCallback onTabPointerDown;
  final BuiOpenPanelMenuCallback onOpenMenu;
  final BuiCloseViewCallback onCloseView;
  final BuiToggleDockCallback onToggleDock;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final barMode = computeEffectiveBarMode(
      panel: panel,
      controller: controller,
      isLifted: isLifted,
    );
    final barHeight = barMode == BuiEffectiveBarMode.normal
        ? controller.options.tabbarHeight * metrics.scale
        : 0.0;
    final compact = rect.w < 150.0 || rect.h < barHeight + 24.0;
    final frameOnly =
        !isLifted &&
        (rect.w < 112.0 ||
            rect.h < 52.0 + (panel.views.length > 1 ? barHeight : 0.0));
    final selectedViewId = panel.selected;
    final selectedTitle = controller.titleOf(selectedViewId);

    if (frameOnly) {
      return _buildCompactTile(context, selectedViewId, selectedTitle);
    }

    final borderColor = isFocused ? palette.borderFocused : palette.border;
    final radius = BorderRadius.circular(palette.panelRadius);

    return Opacity(
      opacity: opacity,
      child: Semantics(
        container: true,
        label: isFloating
            ? 'Floating panel $selectedTitle'
            : 'Panel $selectedTitle',
        focused: isFocused,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: onPanelPointerDown,
          child: DecoratedBox(
            key: BuiPanelKeys.panel(panel.id),
            decoration: BoxDecoration(
              color: palette.panel,
              borderRadius: radius,
              border: Border.all(
                color: borderColor,
                width: isFocused ? 1.5 : 1.0,
              ),
              boxShadow: (isFloating || isLifted)
                  ? <BoxShadow>[
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: isLifted ? 24.0 : 16.0,
                        offset: Offset(0.0, isLifted ? 10.0 : 6.0),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Positioned(
                    top: barHeight,
                    left: 0.0,
                    right: 0.0,
                    bottom: 0.0,
                    child: KeyedSubtree(
                      key: BuiPanelKeys.panelBody(panel.id),
                      child: _buildScaledBody(
                        context,
                        selectedViewId,
                        Size(
                          math.max(0.0, rect.w),
                          math.max(0.0, rect.h - barHeight),
                        ),
                      ),
                    ),
                  ),
                  if (barMode != BuiEffectiveBarMode.hidden)
                    Positioned(
                      top: 0.0,
                      left: 0.0,
                      right: 0.0,
                      height: controller.options.tabbarHeight * metrics.scale,
                      child: BuiPanelTabBar(
                        panel: panel,
                        controller: controller,
                        palette: palette,
                        isFocused: isFocused,
                        isFloating: isFloating,
                        isOverlay: barMode == BuiEffectiveBarMode.overlay,
                        compact: compact,
                        tabKeys: tabKeys,
                        dragSession: dragSession,
                        onTabPointerDown: onTabPointerDown,
                        onOpenMenu: onOpenMenu,
                        onCloseView: onCloseView,
                        onToggleDock: onToggleDock,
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

  Widget _buildCompactTile(BuildContext context, String viewId, String title) {
    final icon = controller.iconOf(viewId);
    final iconSize = math.min(rect.w - 12.0, rect.h - 12.0).clamp(12.0, 28.0);
    return Opacity(
      opacity: opacity,
      child: Semantics(
        button: true,
        label: 'Compact panel $title',
        child: Listener(
          onPointerDown: (PointerDownEvent event) {
            onPanelPointerDown(event);
            onTabPointerDown(panel, null, event);
          },
          child: Container(
            key: BuiPanelKeys.panel(panel.id),
            decoration: BoxDecoration(
              color: palette.panel,
              borderRadius: BorderRadius.circular(palette.panelRadius),
              border: Border.all(
                color: isFocused ? palette.borderFocused : palette.border,
              ),
            ),
            child: Center(
              child: icon != null
                  ? BuiIcon(icon, size: iconSize, color: palette.textMuted)
                  : Text(
                      title.isEmpty ? '?' : title[0].toUpperCase(),
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: iconSize * 0.75,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScaledBody(BuildContext context, String viewId, Size bodySize) {
    final content = _buildViewContent(context, viewId);
    final rules = controller.rulesOf(viewId);
    if (rules.scaling == BuiPanelScaling.off) {
      controller.recordViewScale(viewId, 1.0);
      return content;
    }
    final minSize =
        rules.minSize ??
        (controller.navigationMode == BuiNavigationMode.free
            ? (420.0, 260.0)
            : null);
    if (minSize == null) {
      controller.recordViewScale(viewId, 1.0);
      return content;
    }
    final scale = math
        .min(
          1.0,
          math.min(
            bodySize.width / math.max(1.0, minSize.$1),
            bodySize.height / math.max(1.0, minSize.$2),
          ),
        )
        .clamp(0.1, 1.0);
    controller.recordViewScale(viewId, scale);
    if (scale >= 0.999) {
      return content;
    }
    final scaled = OverflowBox(
      alignment: Alignment.topLeft,
      minWidth: minSize.$1,
      maxWidth: math.max(minSize.$1, bodySize.width / scale),
      minHeight: minSize.$2,
      maxHeight: math.max(minSize.$2, bodySize.height / scale),
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topLeft,
        child: content,
      ),
    );
    if (rules.scaling == BuiPanelScaling.inert) {
      return IgnorePointer(child: scaled);
    }
    return scaled;
  }

  Widget _buildViewContent(BuildContext context, String viewId) {
    final viewType = controller.viewTypeOf(viewId);
    if (viewType == null) {
      final rawType = controller.rawDocument.views[viewId]?.type ?? viewId;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Unavailable',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'No view type named "$rawType" is registered.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textMuted, fontSize: 12.0),
              ),
            ],
          ),
        ),
      );
    }
    final handle = controller.handleFor(viewId);
    return BuiPanelViewScope(
      handle: handle,
      child: Builder(
        builder: (BuildContext innerContext) =>
            viewType.builder(innerContext, handle),
      ),
    );
  }
}

/// Blender-styled panel tab bar (`render_tabbar` in `render.rs`).
class BuiPanelTabBar extends StatelessWidget {
  const BuiPanelTabBar({
    super.key,
    required this.panel,
    required this.controller,
    required this.palette,
    required this.isFocused,
    required this.isFloating,
    required this.isOverlay,
    required this.compact,
    required this.tabKeys,
    required this.dragSession,
    required this.onTabPointerDown,
    required this.onOpenMenu,
    required this.onCloseView,
    required this.onToggleDock,
  });

  final BuiPanelNode panel;
  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;
  final bool isFocused;
  final bool isFloating;
  final bool isOverlay;
  final bool compact;
  final Map<String, GlobalKey> tabKeys;
  final BuiPanelDragSession? dragSession;
  final BuiTabPointerDownCallback onTabPointerDown;
  final BuiOpenPanelMenuCallback onOpenMenu;
  final BuiCloseViewCallback onCloseView;
  final BuiToggleDockCallback onToggleDock;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final isSortingThisPanel =
        dragSession != null &&
        dragSession!.isTabSorting &&
        dragSession!.sourcePanel.id == panel.id;
    final orderedViews = isSortingThisPanel
        ? dragSession!.sortOrder
        : panel.views;
    final selectedType = controller.viewTypeOf(panel.selected);
    final accessory = (!compact && selectedType?.accessoryBuilder != null)
        ? selectedType!.accessoryBuilder!(
            context,
            controller.handleFor(panel.selected),
          )
        : null;
    final canDockFloat =
        isFloating && controller.isAllowed(panel.views, BuiPanelRegion.side);
    final showMenuButton =
        controller.options.panelMenuMode != BuiPanelMenuMode.off ||
        selectedType?.menuBuilder != null;

    return Listener(
      key: BuiPanelKeys.tabBar(panel.id),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (PointerDownEvent event) {
        if (event.buttons == kSecondaryMouseButton) {
          onOpenMenu(panel.id, event.position, event: event);
          return;
        }
        onTabPointerDown(panel, null, event);
      },
      child: Container(
        decoration: isOverlay
            ? null
            : BoxDecoration(
                color: palette.tabbar,
                border: Border(
                  bottom: BorderSide(color: palette.border, width: 1.0),
                ),
              ),
        padding: EdgeInsets.only(
          left: 4.0 * scale,
          right: 4.0 * scale,
          top: 3.0 * scale,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext ctx, BoxConstraints constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: 0.0,
                        maxHeight: constraints.maxHeight,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final String viewId in orderedViews)
                            _BuiPanelTabItem(
                              key: tabKeys.putIfAbsent(
                                viewId,
                                () => GlobalKey(debugLabel: 'tab-$viewId'),
                              ),
                              panel: panel,
                              viewId: viewId,
                              controller: controller,
                              palette: palette,
                              isSelected: panel.selected == viewId,
                              isPanelFocused: isFocused,
                              isOverlay: isOverlay,
                              compact: compact,
                              fullAccessible:
                                  focusMode == BuiFocusMode.fullAccessible,
                              isDraggingThisTab:
                                  isSortingThisPanel &&
                                  dragSession!.movingViewId == viewId,
                              dragDeltaX:
                                  (isSortingThisPanel &&
                                      dragSession!.movingViewId == viewId)
                                  ? dragSession!.tabDragDeltaX
                                  : 0.0,
                              onPointerDown: (PointerDownEvent ev) {
                                if (ev.buttons == kSecondaryMouseButton) {
                                  onOpenMenu(panel.id, ev.position, event: ev);
                                } else if (ev.buttons == kMiddleMouseButton) {
                                  if (controller.rulesOf(viewId).isClosable) {
                                    onCloseView(viewId, event: ev);
                                  }
                                } else {
                                  onTabPointerDown(panel, viewId, ev);
                                }
                              },
                              onKeyboardSelect: () =>
                                  controller.focusView(viewId),
                              onClose: (PointerDownEvent? ev) =>
                                  onCloseView(viewId, event: ev),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (accessory != null)
              Padding(
                padding: EdgeInsets.only(right: 2.0 * scale, bottom: 2.0),
                child: Center(child: accessory),
              ),
            if (canDockFloat && !compact)
              _BuiTabBarIconButton(
                key: BuiPanelKeys.floatDockButton(panel.id),
                icon: BuiIcons.areaDock,
                semanticLabel: 'Dock floating panel',
                palette: palette,
                scale: scale,
                fullAccessible: focusMode == BuiFocusMode.fullAccessible,
                onPressed: (PointerDownEvent? ev) => onToggleDock(event: ev),
              ),
            if (showMenuButton)
              _BuiTabBarIconButton(
                key: BuiPanelKeys.menuButton(panel.id),
                icon: BuiIcons.threeDots,
                semanticLabel: 'Panel options menu',
                palette: palette,
                scale: scale,
                fullAccessible: focusMode == BuiFocusMode.fullAccessible,
                onPressedWithGlobalPosition:
                    (Offset pos, PointerDownEvent? ev) =>
                        onOpenMenu(panel.id, pos, event: ev),
              ),
          ],
        ),
      ),
    );
  }
}

class _BuiPanelTabItem extends StatefulWidget {
  const _BuiPanelTabItem({
    super.key,
    required this.panel,
    required this.viewId,
    required this.controller,
    required this.palette,
    required this.isSelected,
    required this.isPanelFocused,
    required this.isOverlay,
    required this.compact,
    required this.fullAccessible,
    required this.isDraggingThisTab,
    required this.dragDeltaX,
    required this.onPointerDown,
    required this.onKeyboardSelect,
    required this.onClose,
  });

  final BuiPanelNode panel;
  final String viewId;
  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;
  final bool isSelected;
  final bool isPanelFocused;
  final bool isOverlay;
  final bool compact;
  final bool fullAccessible;
  final bool isDraggingThisTab;
  final double dragDeltaX;
  final ValueChanged<PointerDownEvent> onPointerDown;
  final VoidCallback onKeyboardSelect;
  final ValueChanged<PointerDownEvent?> onClose;

  @override
  State<_BuiPanelTabItem> createState() => _BuiPanelTabItemState();
}

class _BuiPanelTabItemState extends State<_BuiPanelTabItem> {
  bool _hovered = false;
  bool _closeHovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scale = BuiScope.metricsOf(context).scale;
    final p = widget.palette;
    final viewId = widget.viewId;
    final title = widget.controller.titleOf(viewId);
    final icon = widget.controller.iconOf(viewId);
    final badge = widget.controller.badgeOf(viewId);
    final closable = widget.controller.rulesOf(viewId).isClosable;
    final isCloseGuarded = closable && !widget.controller.canCloseView(viewId);
    final showClose =
        closable &&
        !widget.compact &&
        (widget.isSelected || _hovered || isCloseGuarded);

    final bgColor = widget.isSelected
        ? p.tabActive
        : (_hovered ? p.tabHover : const Color(0x00000000));
    final fgColor = widget.isSelected || _hovered ? p.text : p.textMuted;

    final tabWidget = Semantics(
      button: true,
      selected: widget.isSelected,
      label: isCloseGuarded ? '$title tab, unsaved changes' : '$title tab',
      child: Focus(
        canRequestFocus: widget.fullAccessible,
        onFocusChange: (bool f) => setState(() => _focused = f),
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.enter ||
              ev.logicalKey == LogicalKeyboardKey.space) {
            widget.onKeyboardSelect();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: widget.isDraggingThisTab
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Listener(
            key: BuiPanelKeys.tab(viewId),
            behavior: HitTestBehavior.opaque,
            onPointerDown: widget.onPointerDown,
            child: Opacity(
              opacity: widget.isOverlay ? 0.0 : 1.0,
              child: Container(
                constraints: BoxConstraints(
                  minWidth: (widget.compact ? 32.0 : 68.0) * scale,
                  maxWidth: 210.0 * scale,
                ),
                margin: EdgeInsets.only(right: 2.0 * scale),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(p.tabRadius),
                    topRight: Radius.circular(p.tabRadius),
                  ),
                  border: (_focused && widget.fullAccessible)
                      ? Border.all(color: p.accent, width: 1.5)
                      : (widget.isSelected
                            ? Border.all(color: p.border, width: 0.75)
                            : null),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(p.tabRadius),
                    topRight: Radius.circular(p.tabRadius),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      if (widget.isSelected && widget.isPanelFocused)
                        Positioned(
                          top: 0.0,
                          left: 0.0,
                          right: 0.0,
                          height: 2.0,
                          child: ColoredBox(color: p.accent),
                        ),
                      Padding(
                        padding: EdgeInsets.only(
                          left: (widget.compact ? 6.0 : 9.0) * scale,
                          right: (widget.compact ? 6.0 : 5.0) * scale,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (icon != null)
                              Padding(
                                padding: EdgeInsets.only(
                                  right: widget.compact ? 0.0 : 5.0 * scale,
                                ),
                                child: BuiIcon(
                                  icon,
                                  size: 13.0 * scale,
                                  color: fgColor,
                                ),
                              ),
                            if (!widget.compact)
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: fgColor,
                                    fontSize: 12.0 * scale,
                                    fontWeight: widget.isSelected
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            if (badge != null && !widget.compact)
                              Padding(
                                padding: EdgeInsets.only(left: 5.0 * scale),
                                child: _buildBadge(badge, p, scale),
                              ),
                            if (isCloseGuarded && !widget.compact)
                              Padding(
                                padding: EdgeInsets.only(left: 5.0 * scale),
                                child: Semantics(
                                  label: 'Modified close-guarded indicator',
                                  child: Container(
                                    key: BuiPanelKeys.tabDirty(viewId),
                                    width: 7.0 * scale,
                                    height: 7.0 * scale,
                                    decoration: BoxDecoration(
                                      color: p.dirtyIndicator,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                            if (showClose)
                              Padding(
                                padding: EdgeInsets.only(left: 4.0 * scale),
                                child: Semantics(
                                  button: true,
                                  label: 'Close $title',
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    onEnter: (_) =>
                                        setState(() => _closeHovered = true),
                                    onExit: (_) =>
                                        setState(() => _closeHovered = false),
                                    child: Listener(
                                      key: BuiPanelKeys.tabClose(viewId),
                                      behavior: HitTestBehavior.opaque,
                                      onPointerDown: (PointerDownEvent ev) {
                                        if (ev.buttons == kPrimaryMouseButton) {
                                          widget.onClose(ev);
                                        }
                                      },
                                      child: Container(
                                        width: 18.0 * scale,
                                        height: 18.0 * scale,
                                        decoration: BoxDecoration(
                                          color: _closeHovered
                                              ? p.tabHover
                                              : const Color(0x00000000),
                                          borderRadius: BorderRadius.circular(
                                            4.0 * scale,
                                          ),
                                        ),
                                        child: Center(
                                          child: BuiIcon(
                                            BuiIcons.x,
                                            size: 11.0 * scale,
                                            color: _closeHovered
                                                ? p.textHi
                                                : p.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.dragDeltaX != 0.0) {
      return Transform.translate(
        offset: Offset(widget.dragDeltaX, 0.0),
        child: tabWidget,
      );
    }
    return tabWidget;
  }

  Widget _buildBadge(BuiPanelBadge badge, BuiPanelPalette p, double scale) {
    return switch (badge) {
      BuiPanelDotBadge() => Container(
        key: BuiPanelKeys.tabBadge(widget.viewId),
        width: 7.0 * scale,
        height: 7.0 * scale,
        decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
      ),
      BuiPanelTextBadge(:final label) => Container(
        key: BuiPanelKeys.tabBadge(widget.viewId),
        padding: EdgeInsets.symmetric(
          horizontal: 5.0 * scale,
          vertical: 1.0 * scale,
        ),
        decoration: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(8.0 * scale),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: p.accentContrast,
            fontSize: 10.0 * scale,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      ),
    };
  }
}

class _BuiTabBarIconButton extends StatefulWidget {
  const _BuiTabBarIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.palette,
    required this.scale,
    required this.fullAccessible,
    this.onPressed,
    this.onPressedWithGlobalPosition,
  });

  final BuiIconData icon;
  final String semanticLabel;
  final BuiPanelPalette palette;
  final double scale;
  final bool fullAccessible;
  final ValueChanged<PointerDownEvent?>? onPressed;
  final void Function(Offset, PointerDownEvent?)? onPressedWithGlobalPosition;

  @override
  State<_BuiTabBarIconButton> createState() => _BuiTabBarIconButtonState();
}

class _BuiTabBarIconButtonState extends State<_BuiTabBarIconButton> {
  bool _hovered = false;
  bool _focused = false;

  void _trigger([PointerDownEvent? ev]) {
    if (widget.onPressedWithGlobalPosition != null) {
      final ro = context.findRenderObject() as RenderBox?;
      final global =
          ev?.position ??
          (ro != null
              ? ro.localToGlobal(Offset(ro.size.width, ro.size.height))
              : Offset.zero);
      widget.onPressedWithGlobalPosition!(global, ev);
    } else {
      widget.onPressed?.call(ev);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final s = widget.scale;
    return Center(
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        child: Focus(
          canRequestFocus: widget.fullAccessible,
          onFocusChange: (bool f) => setState(() => _focused = f),
          onKeyEvent: (FocusNode node, KeyEvent ev) {
            if (ev is KeyDownEvent &&
                (ev.logicalKey == LogicalKeyboardKey.enter ||
                    ev.logicalKey == LogicalKeyboardKey.space)) {
              _trigger();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (PointerDownEvent ev) {
                if (ev.buttons == kPrimaryMouseButton) {
                  _trigger(ev);
                }
              },
              child: Container(
                width: 22.0 * s,
                height: 22.0 * s,
                margin: EdgeInsets.only(bottom: 2.0 * s, left: 2.0 * s),
                decoration: BoxDecoration(
                  color: _hovered ? p.tabHover : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(4.0 * s),
                  border: (_focused && widget.fullAccessible)
                      ? Border.all(color: p.accent, width: 1.5)
                      : null,
                ),
                child: Center(
                  child: BuiIcon(
                    widget.icon,
                    size: 13.0 * s,
                    color: _hovered ? p.textHi : p.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 8-way edge and corner resize handles around a floating panel
/// (`render_handles` in `render.rs`).
class BuiFloatingResizeHandles extends StatelessWidget {
  const BuiFloatingResizeHandles({
    super.key,
    required this.panelId,
    required this.onResizeStart,
  });

  final String panelId;
  final BuiFloatResizeStartCallback onResizeStart;

  @override
  Widget build(BuildContext context) {
    const edgeThickness = 8.0;
    const cornerSize = 14.0;
    const cornerInset = 8.0;

    Widget handle(
      BuiResizeDirection dir, {
      double? left,
      double? right,
      double? top,
      double? bottom,
      double? width,
      double? height,
    }) {
      return Positioned(
        left: left,
        right: right,
        top: top,
        bottom: bottom,
        width: width,
        height: height,
        child: Semantics(
          label: dir.semanticLabel,
          child: MouseRegion(
            cursor: dir.cursor,
            child: Listener(
              key: BuiPanelKeys.resizeHandle(panelId, dir.code),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (PointerDownEvent ev) {
                if (ev.buttons == kPrimaryMouseButton) {
                  onResizeStart(panelId, dir, ev);
                }
              },
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        handle(
          BuiResizeDirection.n,
          top: -4.0,
          left: cornerInset,
          right: cornerInset,
          height: edgeThickness,
        ),
        handle(
          BuiResizeDirection.s,
          bottom: -4.0,
          left: cornerInset,
          right: cornerInset,
          height: edgeThickness,
        ),
        handle(
          BuiResizeDirection.e,
          right: -4.0,
          top: cornerInset,
          bottom: cornerInset,
          width: edgeThickness,
        ),
        handle(
          BuiResizeDirection.w,
          left: -4.0,
          top: cornerInset,
          bottom: cornerInset,
          width: edgeThickness,
        ),
        handle(
          BuiResizeDirection.nw,
          left: -5.0,
          top: -5.0,
          width: cornerSize,
          height: cornerSize,
        ),
        handle(
          BuiResizeDirection.ne,
          right: -5.0,
          top: -5.0,
          width: cornerSize,
          height: cornerSize,
        ),
        handle(
          BuiResizeDirection.sw,
          left: -5.0,
          bottom: -5.0,
          width: cornerSize,
          height: cornerSize,
        ),
        handle(
          BuiResizeDirection.se,
          right: -5.0,
          bottom: -5.0,
          width: cornerSize,
          height: cornerSize,
        ),
      ],
    );
  }
}
