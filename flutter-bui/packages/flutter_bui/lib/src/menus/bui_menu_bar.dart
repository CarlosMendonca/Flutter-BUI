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

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_menu.dart';
import 'bui_menu_item.dart';

/// Top-level Blender header menu bar (`26px` `theme.headerBg` bar with
/// `theme.pulldown` buttons).
///
/// While any menu is open, hovering or dragging across sibling top-level labels
/// immediately switches the open menu without requiring an extra click.
class BuiMenuBar extends StatefulWidget {
  const BuiMenuBar({
    super.key,
    required this.menus,
    this.trailing = const <Widget>[],
  });

  final List<(String label, List<BuiMenuItem> items)> menus;
  final List<Widget> trailing;

  @override
  State<BuiMenuBar> createState() => _BuiMenuBarState();
}

class _BuiMenuBarState extends State<BuiMenuBar> {
  final List<GlobalKey> _itemKeys = <GlobalKey>[];
  BuiMenuController? _menuController;
  int _openIndex = -1;
  int _hoveredIndex = -1;
  int _focusedIndex = -1;
  Offset? _pressDownGlobal;

  @override
  void initState() {
    super.initState();
    _syncKeys();
  }

  @override
  void didUpdateWidget(BuiMenuBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (_openIndex >= widget.menus.length) {
      _menuController?.dismiss();
      _openIndex = -1;
    }
  }

  bool _disposing = false;

  @override
  void dispose() {
    _disposing = true;
    final ctrl = _menuController;
    _menuController = null;
    ctrl?.dismiss();
    super.dispose();
  }

  void _syncKeys() {
    while (_itemKeys.length < widget.menus.length) {
      _itemKeys.add(GlobalKey());
    }
    if (_itemKeys.length > widget.menus.length) {
      _itemKeys.removeRange(widget.menus.length, _itemKeys.length);
    }
  }

  Rect? _rectForIndex(int index) {
    if (index < 0 || index >= _itemKeys.length) return null;
    final ro = _itemKeys[index].currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  List<BuiMenuBarTarget> _buildBarTargets() {
    return <BuiMenuBarTarget>[
      for (var i = 0; i < widget.menus.length; i++)
        BuiMenuBarTarget(
          label: widget.menus[i].$1,
          items: widget.menus[i].$2,
          getGlobalRect: () => _rectForIndex(i),
        ),
    ];
  }

  void _openOrSwitchTo(int index) {
    if (index < 0 || index >= widget.menus.length) return;
    final rect = _rectForIndex(index);
    if (rect == null) return;
    final entry = widget.menus[index];

    final existing = _menuController;
    if (existing != null && existing.isOpen) {
      if (_openIndex == index) return;
      setState(() => _openIndex = index);
      existing.replaceMenu(
        position: rect.bottomLeft,
        items: entry.$2,
        anchorRect: rect,
        activeBarIndex: index,
      );
      return;
    }

    final ctrl = BuiMenu.show(
      context: context,
      position: rect.bottomLeft,
      anchorRect: rect,
      items: entry.$2,
      barTargets: _buildBarTargets(),
      activeBarIndex: index,
      onBarTargetActivated: _openOrSwitchTo,
      onClosed: () {
        if (!_disposing && mounted) {
          setState(() {
            _menuController = null;
            _openIndex = -1;
          });
        } else {
          _menuController = null;
          _openIndex = -1;
        }
      },
    );
    setState(() {
      _menuController = ctrl;
      _openIndex = index;
    });
  }

  void _toggleIndex(int index) {
    if (_openIndex == index && (_menuController?.isOpen ?? false)) {
      _menuController?.dismiss();
    } else {
      _openOrSwitchTo(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final barHeight = metrics.areaHeaderHeight;
    final btnHeight = metrics.unitDouble;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Menu bar',
      child: Container(
        height: barHeight,
        color: theme.headerBg,
        padding: EdgeInsets.symmetric(horizontal: metrics.padX * 0.5),
        child: Row(
          children: <Widget>[
            for (var i = 0; i < widget.menus.length; i++)
              Padding(
                padding: EdgeInsets.only(right: 2.0 * metrics.scale),
                child: _buildPulldownButton(
                  index: i,
                  label: widget.menus[i].$1,
                  height: btnHeight,
                  theme: theme,
                  metrics: metrics,
                  focusMode: focusMode,
                ),
              ),
            const Spacer(),
            for (var i = 0; i < widget.trailing.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: metrics.spaceX),
              widget.trailing[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPulldownButton({
    required int index,
    required String label,
    required double height,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    final isOpen = _openIndex == index && (_menuController?.isOpen ?? false);
    final isHovered = _hoveredIndex == index;
    final isFocused =
        _focusedIndex == index && focusMode == BuiFocusMode.fullAccessible;
    final width =
        (BuiTypography.measureWidth(label, metrics: metrics) +
                metrics.padX * 2.0)
            .ceilToDouble();

    return Semantics(
      button: true,
      expanded: isOpen,
      label: label,
      onTap: () => _toggleIndex(index),
      child: Focus(
        canRequestFocus: focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) {
          setState(() {
            if (f) {
              _focusedIndex = index;
            } else if (_focusedIndex == index) {
              _focusedIndex = -1;
            }
          });
        },
        onKeyEvent: (FocusNode node, KeyEvent event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final key = event.logicalKey;
          if (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.numpadEnter ||
              key == LogicalKeyboardKey.space ||
              key == LogicalKeyboardKey.arrowDown) {
            _toggleIndex(index);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          key: _itemKeys[index],
          cursor: SystemMouseCursors.click,
          onEnter: (_) {
            setState(() => _hoveredIndex = index);
            if ((_menuController?.isOpen ?? false) && _openIndex != index) {
              _openOrSwitchTo(index);
            }
          },
          onExit: (_) {
            if (_hoveredIndex == index) {
              setState(() => _hoveredIndex = -1);
            }
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (PointerDownEvent ev) {
              if (ev.buttons != kPrimaryMouseButton) return;
              _pressDownGlobal = ev.position;
              _toggleIndex(index);
            },
            onPointerMove: (PointerMoveEvent ev) {
              if (_menuController?.isOpen ?? false) {
                _menuController!.updateDragGlobal(ev.position);
              }
            },
            onPointerUp: (PointerUpEvent ev) {
              final down = _pressDownGlobal;
              _pressDownGlobal = null;
              if ((_menuController?.isOpen ?? false) && down != null) {
                final dist = (ev.position - down).distance;
                _menuController!.releaseDragGlobal(
                  ev.position,
                  draggedFar: dist > metrics.dragThreshold,
                );
              }
            },
            child: CustomPaint(
              size: Size(width, height),
              painter: _BuiPulldownItemPainter(
                label: label,
                isOpen: isOpen,
                isHovered: isHovered,
                isFocused: isFocused,
                theme: theme,
                metrics: metrics,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiPulldownItemPainter extends CustomPainter {
  const _BuiPulldownItemPainter({
    required this.label,
    required this.isOpen,
    required this.isHovered,
    required this.isFocused,
    required this.theme,
    required this.metrics,
  });

  final String label;
  final bool isOpen;
  final bool isHovered;
  final bool isFocused;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    var state = BuiWidgetState.none;
    if (isHovered) state |= BuiWidgetState.hovered;
    if (isOpen) state |= BuiWidgetState.selected;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.pulldown,
      theme: theme,
      metrics: metrics,
      state: state,
      emboss: isOpen,
    );

    BuiTypography.paintText(
      canvas,
      label,
      Rect.fromLTWH(
        metrics.padX,
        0,
        size.width - metrics.padX * 2.0,
        size.height,
      ),
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.center,
    );

    if (isFocused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: BuiCorners.all,
        radius: theme.pulldown.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiPulldownItemPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.isOpen != isOpen ||
      oldDelegate.isHovered != isHovered ||
      oldDelegate.isFocused != isFocused ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
