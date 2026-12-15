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

import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../layout/bui_weight.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Standard Blender operator push button (`theme.tool`).
///
/// Fires [onPressed] on primary pointer release inside bounds, respects
/// [BuiStitchScope] corner masks and emboss suppression, and supports flat
/// `emboss: false`, latched `depress: true`, and `activeDefault: true` ring
/// styling.
class BuiButton extends StatefulWidget {
  const BuiButton({
    super.key,
    this.text = '',
    this.onPressed,
    this.icon,
    this.emboss = true,
    this.depress = false,
    this.activeDefault = false,
    this.enabled = true,
    this.tooltip,
  });

  final String text;
  final VoidCallback? onPressed;
  final Object? icon;
  final bool emboss;
  final bool depress;
  final bool activeDefault;
  final bool enabled;
  final String? tooltip;

  @override
  State<BuiButton> createState() => _BuiButtonState();
}

class _BuiButtonState extends State<BuiButton>
    with BuiHoverTooltipMixin<BuiButton> {
  late final FocusNode _focusNode;
  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;
  int? _activePointer;
  bool _pressedInside = false;

  bool _ancestorEnabled = true;

  bool get _isInteractive =>
      widget.enabled && _ancestorEnabled && widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiButton(${widget.text})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registeredScope = BuiScope.read(context);
    _ancestorEnabled = BuiDisabledScope.isEnabled(context);
  }

  @override
  void didUpdateWidget(BuiButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isInteractive && (_activePointer != null || _pressedInside)) {
      _activePointer = null;
      _pressedInside = false;
    }
  }

  @override
  void dispose() {
    _registeredScope?.cancelTooltip(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      widget.onPressed?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handlePointerDown(PointerDownEvent event) {
    BuiScope.read(context).cancelTooltip(this);
    if (event.buttons != kPrimaryMouseButton || !_isInteractive) return;
    setState(() {
      _activePointer = event.pointer;
      _pressedInside = true;
    });
  }

  void _handlePointerMove(PointerMoveEvent event, Size size) {
    if (event.pointer != _activePointer) return;
    final inside = (Offset.zero & size).contains(event.localPosition);
    if (inside != _pressedInside) {
      setState(() => _pressedInside = inside);
    }
  }

  void _handlePointerUp(PointerUpEvent event, Size size) {
    if (event.pointer != _activePointer) return;
    final wasInside = (Offset.zero & size).contains(event.localPosition);
    setState(() {
      _activePointer = null;
      _pressedInside = false;
    });
    if (wasInside && _isInteractive) {
      widget.onPressed?.call();
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) return;
    setState(() {
      _activePointer = null;
      _pressedInside = false;
    });
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    setState(() => _hovered = true);
    scheduleWidgetTooltip(widget.tooltip);
  }

  void _handleMouseExit(PointerExitEvent event) {
    cancelWidgetTooltip();
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final resolvedIcon = resolveBuiIcon(widget.icon);

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered) stateBits |= BuiWidgetState.hovered;
      if (widget.depress || _pressedInside) {
        stateBits |= BuiWidgetState.selected;
      }
      if (widget.activeDefault) {
        stateBits |= BuiWidgetState.activeDefault;
      }
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final isIconOnly = widget.text.isEmpty && resolvedIcon != null;
    final double naturalWidth;
    if (isIconOnly) {
      naturalWidth = metrics.unitDouble;
    } else {
      final textW = BuiTypography.measureWidth(widget.text, metrics: metrics);
      final iconW = resolvedIcon != null
          ? (metrics.iconSize + metrics.spaceX)
          : 0.0;
      naturalWidth = math.max(
        metrics.unitDouble * 1.5,
        textW + iconW + 2.0 * metrics.padX,
      );
    }
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        _focused && focusMode == BuiFocusMode.fullAccessible && widget.enabled;
    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? (isIconOnly && constraints.minWidth == 0
                  ? math.min(constraints.maxWidth, naturalWidth)
                  : constraints.maxWidth)
            : naturalWidth;
        final boxSize = Size(effectiveWidth, visualHeight);

        final button = Focus(
          focusNode: _focusNode,
          canRequestFocus: canTraverse,
          skipTraversal: !canTraverse,
          child: MouseRegion(
            cursor: _isInteractive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: _handleMouseEnter,
            onExit: _handleMouseExit,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _handlePointerDown,
              onPointerMove: (PointerMoveEvent e) =>
                  _handlePointerMove(e, boxSize),
              onPointerUp: (PointerUpEvent e) => _handlePointerUp(e, boxSize),
              onPointerCancel: _handlePointerCancel,
              child: CustomPaint(
                size: boxSize,
                painter: _BuiButtonPainter(
                  text: widget.text,
                  icon: resolvedIcon,
                  emboss: widget.emboss,
                  theme: theme,
                  metrics: metrics,
                  state: stateBits,
                  corners: corners,
                  showFocusRing: showFocusRing,
                ),
              ),
            ),
          ),
        );

        final semanticLabel = widget.text.isNotEmpty
            ? widget.text
            : (widget.tooltip ?? resolvedIcon?.semanticLabel ?? 'Button');

        return Semantics(
          button: true,
          enabled: widget.enabled,
          label: semanticLabel,
          onTap: _isInteractive ? widget.onPressed : null,
          child: button,
        );
      },
    );
  }
}

class _BuiButtonPainter extends CustomPainter {
  _BuiButtonPainter({
    required this.text,
    required this.icon,
    required this.emboss,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final String text;
  final BuiIconData? icon;
  final bool emboss;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.tool,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      emboss: emboss,
    );

    final isHoveredOrSel =
        (state & (BuiWidgetState.hovered | BuiWidgetState.selected)) != 0;
    final iconOpacity = (!emboss && !isHoveredOrSel) ? 0.8 : 1.0;

    if (icon != null && text.isEmpty) {
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
        opacity: iconOpacity,
      );
    } else if (icon != null && text.isNotEmpty) {
      final textW = BuiTypography.measureWidth(text, metrics: metrics);
      final groupW = metrics.iconSize + metrics.spaceX + textW;
      final startX = math.max(
        rect.left + metrics.padX * 0.6,
        rect.center.dx - groupW * 0.5,
      );
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(startX + metrics.iconSize * 0.5, rect.center.dy),
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
        opacity: iconOpacity,
      );
      final textBounds = Rect.fromLTRB(
        startX + metrics.iconSize + metrics.spaceX,
        rect.top,
        rect.right - metrics.padX * 0.5,
        rect.bottom,
      );
      if (textBounds.width > 0) {
        BuiTypography.paintText(
          canvas,
          text,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.left,
        );
      }
    } else if (text.isNotEmpty) {
      final textBounds = Rect.fromLTRB(
        rect.left + metrics.padX,
        rect.top,
        rect.right - metrics.padX,
        rect.bottom,
      );
      if (textBounds.width > 0) {
        BuiTypography.paintText(
          canvas,
          text,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.center,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.tool.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiButtonPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.emboss != emboss ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
