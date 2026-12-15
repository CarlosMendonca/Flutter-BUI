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

import '../core/bui_hover_registry.dart';
import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Latching Blender toggle button (`theme.toggle`) supporting optional off/on
/// icons (`icon` / `iconOn`), flat outliner mode (`emboss: false`), corner
/// stitching via `BuiStitchScope`, and `2px`-interpolated drag-toggle sweeps
/// (`sweepGroup: 'toggle'`).
class BuiToggle extends StatefulWidget {
  const BuiToggle({
    super.key,
    this.label = '',
    required this.value,
    this.onChanged,
    this.icon,
    this.iconOn,
    this.emboss = true,
    this.defaultValue = false,
    this.enabled = true,
    this.tooltip,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Object? icon;
  final Object? iconOn;
  final bool emboss;
  final bool defaultValue;
  final bool enabled;
  final String? tooltip;

  @override
  State<BuiToggle> createState() => _BuiToggleState();
}

class _BuiToggleState extends State<BuiToggle>
    with BuiHoverTooltipMixin<BuiToggle>
    implements BuiSweepToggleTarget, BuiHoveredValueTarget {
  late final FocusNode _focusNode;
  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiToggle(${widget.label})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = BuiScope.read(context);
    if (!identical(_registeredScope, scope)) {
      _registeredScope?.sweepArena.unregisterToggleTarget(this);
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
      if (_isInteractive) {
        scope.sweepArena.registerToggleTarget(this);
      }
    }
  }

  @override
  void didUpdateWidget(BuiToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scope = _registeredScope;
    if (scope != null) {
      if (_isInteractive) {
        scope.sweepArena.registerToggleTarget(this);
      } else {
        scope.sweepArena.unregisterToggleTarget(this);
      }
    }
  }

  @override
  void dispose() {
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _registeredScope?.sweepArena.unregisterToggleTarget(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _emitWithUndo(bool next, {String actionLabel = 'Toggle'}) {
    if (!_isInteractive || next == widget.value) return;
    final before = widget.value;
    final cb = widget.onChanged!;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<bool>(
      label: widget.label.isNotEmpty
          ? '$actionLabel ${widget.label}'
          : actionLabel,
      before: before,
      after: next,
      apply: cb,
    );
    cb(next);
  }

  // ---------------------------------------------------------------------------
  // BuiSweepToggleTarget
  // ---------------------------------------------------------------------------

  @override
  String get sweepGroup => 'toggle';

  @override
  Rect? get globalSweepBounds => _isInteractive ? computeGlobalRect() : null;

  @override
  bool get sweepValue => widget.value;

  @override
  void applySweepValue(bool newValue) {
    if (!_isInteractive || newValue == widget.value) return;
    widget.onChanged?.call(newValue);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => widget.value ? 'true' : 'false';

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final norm = text.trim().toLowerCase();
    bool? parsed;
    if (norm == 'true' || norm == '1' || norm == 'yes' || norm == 'on') {
      parsed = true;
    } else if (norm == 'false' ||
        norm == '0' ||
        norm == 'no' ||
        norm == 'off') {
      parsed = false;
    }
    if (parsed == null) return false;
    _emitWithUndo(parsed, actionLabel: 'Paste');
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool get canResetToDefault => _isInteractive;

  @override
  bool onHoverResetToDefault() {
    if (!_isInteractive) return false;
    _emitWithUndo(widget.defaultValue, actionLabel: 'Reset');
    return true;
  }

  @override
  bool onHoverNegate() {
    if (!_isInteractive) return false;
    _emitWithUndo(!widget.value);
    return true;
  }

  @override
  bool onHoverWheelStep(int steps) {
    if (!_isInteractive || steps == 0) return false;
    _emitWithUndo(steps > 0);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Focus & Pointer
  // ---------------------------------------------------------------------------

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
    if (event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _emitWithUndo(!widget.value);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handlePointerDown(PointerDownEvent event) {
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    if (event.buttons == kSecondaryMouseButton) {
      if (_isInteractive) {
        scope.showValueContextMenu(
          context: context,
          globalPosition: event.position,
          target: this,
        );
      }
      return;
    }

    if (event.buttons == kPrimaryMouseButton && _isInteractive) {
      scope.sweepArena.beginToggleSweep(
        initiator: this,
        newState: !widget.value,
        globalPosition: event.position,
      );
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    setState(() => _hovered = true);
    scheduleWidgetTooltip(widget.tooltip, scope: scope);
  }

  void _handleMouseExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    cancelWidgetTooltip(scope);
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final activeIcon = resolveBuiIcon(
      (widget.value && widget.iconOn != null) ? widget.iconOn : widget.icon,
    );

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered) stateBits |= BuiWidgetState.hovered;
      if (widget.value) stateBits |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final double naturalWidth;
    if (widget.label.isEmpty && activeIcon != null) {
      naturalWidth = metrics.unitDouble;
    } else {
      final textW = BuiTypography.measureWidth(widget.label, metrics: metrics);
      final iconExtra = activeIcon != null
          ? (metrics.iconSize + metrics.spaceX)
          : 0.0;
      naturalWidth = math.max(
        metrics.unitDouble,
        textW + iconExtra + 2.0 * metrics.padX,
      );
    }
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        _focused && focusMode == BuiFocusMode.fullAccessible && widget.enabled;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isIconOnly = widget.label.isEmpty && activeIcon != null;
        final effectiveWidth = constraints.hasBoundedWidth
            ? (isIconOnly && constraints.minWidth == 0
                  ? math.min(constraints.maxWidth, naturalWidth)
                  : constraints.maxWidth)
            : naturalWidth;

        Widget control = CustomPaint(
          size: Size(effectiveWidth, visualHeight),
          painter: _BuiTogglePainter(
            label: widget.label,
            icon: activeIcon,
            emboss: widget.emboss,
            toggledOn: widget.value,
            hovered: _hovered,
            theme: theme,
            metrics: metrics,
            state: stateBits,
            corners: corners,
            showFocusRing: showFocusRing,
          ),
        );

        control = MouseRegion(
          cursor: _isInteractive
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: _handleMouseEnter,
          onExit: _handleMouseExit,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _handlePointerDown,
            child: control,
          ),
        );

        if (scope.touchConfig.longPressContextMenu && _isInteractive) {
          control = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (LongPressStartDetails details) {
              scope.showValueContextMenu(
                context: context,
                globalPosition: details.globalPosition,
                target: this,
              );
            },
            child: control,
          );
        }

        final canTraverse =
            _isInteractive && focusMode == BuiFocusMode.fullAccessible;
        control = Focus(
          focusNode: _focusNode,
          canRequestFocus: canTraverse,
          skipTraversal: !canTraverse,
          child: control,
        );

        final semanticLabel = widget.label.isNotEmpty
            ? widget.label
            : (widget.tooltip ?? activeIcon?.semanticLabel ?? 'Toggle');

        return Semantics(
          toggled: widget.value,
          button: true,
          enabled: widget.enabled,
          label: semanticLabel,
          onTap: _isInteractive ? () => _emitWithUndo(!widget.value) : null,
          child: control,
        );
      },
    );
  }
}

class _BuiTogglePainter extends CustomPainter {
  _BuiTogglePainter({
    required this.label,
    required this.icon,
    required this.emboss,
    required this.toggledOn,
    required this.hovered,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final String label;
  final BuiIconData? icon;
  final bool emboss;
  final bool toggledOn;
  final bool hovered;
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
      wcol: theme.toggle,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      emboss: emboss,
    );

    final iconAlpha = (!emboss && !toggledOn && !hovered) ? 0.65 : 1.0;

    if (icon != null && label.isEmpty) {
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
        opacity: iconAlpha,
      );
    } else if (icon != null && label.isNotEmpty) {
      final textW = BuiTypography.measureWidth(label, metrics: metrics);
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
        opacity: iconAlpha,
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
          label,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.left,
        );
      }
    } else if (label.isNotEmpty) {
      final textBounds = Rect.fromLTRB(
        rect.left + metrics.padX,
        rect.top,
        rect.right - metrics.padX,
        rect.bottom,
      );
      if (textBounds.width > 0) {
        BuiTypography.paintText(
          canvas,
          label,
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
        radius: theme.toggle.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiTogglePainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.icon != icon ||
      oldDelegate.emboss != emboss ||
      oldDelegate.toggledOn != toggledOn ||
      oldDelegate.hovered != hovered ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
