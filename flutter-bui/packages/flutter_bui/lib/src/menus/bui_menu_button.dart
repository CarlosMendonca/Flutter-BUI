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

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_menu.dart';
import 'bui_menu_item.dart';

/// Button that opens a floating [BuiMenu] anchored directly below (or above) it,
/// supporting both click-open and single-gesture press-drag-release selection.
class BuiMenuButton extends StatefulWidget {
  const BuiMenuButton({
    super.key,
    this.text = '',
    required this.items,
    this.icon,
    this.emboss = true,
    this.enabled = true,
    this.tooltip,
    this.menuTitle,
    this.showChevron = true,
    this.pulldown = false,
  });

  final String text;
  final List<BuiMenuItem> items;
  final Object? icon;
  final bool emboss;
  final bool enabled;
  final String? tooltip;
  final String? menuTitle;
  final bool showChevron;

  /// When `true`, uses `theme.pulldown` header styling instead of `theme.menu`.
  final bool pulldown;

  @override
  State<BuiMenuButton> createState() => _BuiMenuButtonState();
}

class _BuiMenuButtonState extends State<BuiMenuButton> {
  BuiMenuController? _menuController;
  bool _hovered = false;
  bool _focused = false;
  Offset? _pressDownGlobal;

  bool get _isOpen => _menuController?.isOpen ?? false;

  bool _disposing = false;

  @override
  void dispose() {
    _disposing = true;
    final ctrl = _menuController;
    _menuController = null;
    ctrl?.dismiss();
    super.dispose();
  }

  Rect? _buttonGlobalRect() {
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  void _openMenu() {
    if (!widget.enabled || widget.items.isEmpty) return;
    final rect = _buttonGlobalRect();
    if (rect == null) return;

    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    final ctrl = BuiMenu.show(
      context: context,
      position: rect.bottomLeft,
      anchorRect: rect,
      items: widget.items,
      title: widget.menuTitle,
      minWidth: math.max(scope.metrics.menuMinWidth, rect.width),
      onClosed: () {
        if (!_disposing && mounted) {
          setState(() => _menuController = null);
        } else {
          _menuController = null;
        }
      },
    );
    setState(() => _menuController = ctrl);
  }

  void _toggleMenu() {
    if (_isOpen) {
      _menuController?.dismiss();
    } else {
      _openMenu();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowDown) {
      _toggleMenu();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final iconData = resolveBuiIcon(widget.icon);
    final hasText = widget.text.isNotEmpty;
    final hasIcon = iconData != null;
    final showChevron = widget.showChevron && (hasText || !hasIcon);

    final double intrinsicW;
    if (!hasText && hasIcon && !showChevron) {
      intrinsicW = metrics.unitDouble;
    } else {
      var w = metrics.padX * 2.0;
      if (hasIcon) {
        w += metrics.iconSize + (hasText ? 5.0 * metrics.scale : 0.0);
      }
      if (hasText) {
        w += BuiTypography.measureWidth(widget.text, metrics: metrics);
      }
      if (showChevron) {
        w += metrics.iconSize * 0.9;
      }
      intrinsicW = math.max(metrics.unitDouble, w.roundToDouble());
    }

    final semanticLabel = hasText
        ? widget.text
        : (widget.tooltip ?? iconData?.semanticLabel ?? 'Menu');

    return Semantics(
      button: true,
      enabled: widget.enabled,
      expanded: _isOpen,
      label: semanticLabel,
      onTap: widget.enabled ? _toggleMenu : null,
      child: Focus(
        canRequestFocus:
            widget.enabled && focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) => setState(() => _focused = f),
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _hovered = true);
            if (widget.enabled &&
                widget.tooltip != null &&
                widget.tooltip!.isNotEmpty &&
                !_isOpen) {
              final rect = _buttonGlobalRect();
              if (rect != null) {
                BuiScope.read(context).scheduleTooltip(
                  owner: this,
                  anchorGlobalRect: rect,
                  text: widget.tooltip!,
                );
              }
            }
          },
          onExit: (_) {
            setState(() => _hovered = false);
            BuiScope.read(context).cancelTooltip(this);
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (PointerDownEvent ev) {
              if (!widget.enabled || ev.buttons != kPrimaryMouseButton) return;
              _pressDownGlobal = ev.position;
              if (_isOpen) {
                _menuController?.dismiss();
              } else {
                _openMenu();
              }
            },
            onPointerMove: (PointerMoveEvent ev) {
              if (_isOpen) {
                _menuController?.updateDragGlobal(ev.position);
              }
            },
            onPointerUp: (PointerUpEvent ev) {
              final down = _pressDownGlobal;
              _pressDownGlobal = null;
              if (_isOpen && down != null) {
                final dist = (ev.position - down).distance;
                _menuController?.releaseDragGlobal(
                  ev.position,
                  draggedFar: dist > metrics.dragThreshold,
                );
              }
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: intrinsicW,
                minHeight: metrics.unitDouble,
                maxHeight: metrics.unitDouble,
              ),
              child: ListenableBuilder(
                listenable: BuiIconCache.instance,
                builder: (BuildContext context, _) {
                  return CustomPaint(
                    size: Size(intrinsicW, metrics.unitDouble),
                    painter: _BuiMenuButtonPainter(
                      text: widget.text,
                      icon: iconData,
                      emboss: widget.emboss,
                      enabled: widget.enabled,
                      hovered: _hovered,
                      isOpen: _isOpen,
                      focused:
                          _focused && focusMode == BuiFocusMode.fullAccessible,
                      pulldown: widget.pulldown,
                      showChevron: showChevron,
                      corners: corners,
                      suppressBottomEmboss: suppressEmboss,
                      theme: theme,
                      metrics: metrics,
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
}

class _BuiMenuButtonPainter extends CustomPainter {
  const _BuiMenuButtonPainter({
    required this.text,
    required this.icon,
    required this.emboss,
    required this.enabled,
    required this.hovered,
    required this.isOpen,
    required this.focused,
    required this.pulldown,
    required this.showChevron,
    required this.corners,
    required this.suppressBottomEmboss,
    required this.theme,
    required this.metrics,
  });

  final String text;
  final Object? icon;
  final bool emboss;
  final bool enabled;
  final bool hovered;
  final bool isOpen;
  final bool focused;
  final bool pulldown;
  final bool showChevron;
  final int corners;
  final bool suppressBottomEmboss;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    var state = BuiWidgetState.none;
    if (!enabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (hovered) state |= BuiWidgetState.hovered;
      if (isOpen) state |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      state |= BuiWidgetState.suppressBottomEmboss;
    }

    final wcol = pulldown ? theme.pulldown : theme.menu;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      emboss: emboss || isOpen,
    );

    final iconData = resolveBuiIcon(icon);
    final hasText = text.isNotEmpty;

    if (!hasText && iconData != null && !showChevron) {
      BuiIconPainter.paint(
        canvas,
        icon: iconData,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        opacity: enabled ? 1.0 : 0.5,
      );
    } else {
      var left = rect.left + metrics.padX;
      var right = rect.right - metrics.padX;
      if (showChevron) {
        final chevSize = metrics.iconSize * 0.9;
        BuiWidgetPainter.paintDropdownChevron(
          canvas,
          Offset(rect.right - chevSize * 0.65, rect.center.dy),
          chevSize,
          resolved.text.withValues(alpha: resolved.text.a * 0.85),
        );
        right = rect.right - chevSize * 1.1;
      }
      if (iconData != null) {
        BuiIconPainter.paint(
          canvas,
          icon: iconData,
          center: Offset(left + metrics.iconSize * 0.5, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: resolved.text,
          opacity: enabled ? 1.0 : 0.5,
        );
        left += metrics.iconSize + 5.0 * metrics.scale;
      }
      if (hasText && right > left) {
        BuiTypography.paintText(
          canvas,
          text,
          Rect.fromLTWH(left, rect.top, right - left, rect.height),
          metrics: metrics,
          color: resolved.text,
        );
      }
    }

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: wcol.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiMenuButtonPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.emboss != emboss ||
      oldDelegate.enabled != enabled ||
      oldDelegate.hovered != hovered ||
      oldDelegate.isOpen != isOpen ||
      oldDelegate.focused != focused ||
      oldDelegate.pulldown != pulldown ||
      oldDelegate.showChevron != showChevron ||
      oldDelegate.corners != corners ||
      oldDelegate.suppressBottomEmboss != suppressBottomEmboss ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
