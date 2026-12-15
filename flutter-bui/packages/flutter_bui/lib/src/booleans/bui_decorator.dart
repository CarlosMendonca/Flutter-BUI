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

import '../core/bui_hover_registry.dart';
import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../layout/bui_weight.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';

/// Compact `1u × 1u` Blender property keyframe decorator (`•` small dot when
/// `false` ↔ `◆` keyframe diamond when `true`).
///
/// Participates in vertical drag-toggle sweeps (`sweepGroup: 'decorator'`) so
/// dragging down the right-hand margin of a property panel keyframes multiple
/// properties in a single gesture.
class BuiDecorator extends StatefulWidget with BuiLayoutWeightHint {
  const BuiDecorator({
    super.key,
    required this.value,
    this.onChanged,
    this.defaultValue = false,
    this.enabled = true,
    this.tooltip,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool defaultValue;
  final bool enabled;
  final String? tooltip;

  @override
  double? get defaultRowWeight => 0.0;

  @override
  State<BuiDecorator> createState() => _BuiDecoratorState();
}

class _BuiDecoratorState extends State<BuiDecorator>
    with BuiHoverTooltipMixin<BuiDecorator>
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
      debugLabel: 'BuiDecorator',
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
  void didUpdateWidget(BuiDecorator oldWidget) {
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

  void _emitWithUndo(bool next, {String actionLabel = 'Keyframe'}) {
    if (!_isInteractive || next == widget.value) return;
    final before = widget.value;
    final cb = widget.onChanged!;
    BuiScope.read(context).undoStack.recordChange<bool>(
      label: actionLabel,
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
  String get sweepGroup => 'decorator';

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
    if (norm == 'true' || norm == '1') {
      _emitWithUndo(true);
      return true;
    }
    if (norm == 'false' || norm == '0') {
      _emitWithUndo(false);
      return true;
    }
    return false;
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
    _emitWithUndo(widget.defaultValue, actionLabel: 'Reset Keyframe');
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
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);

    final unit = metrics.unitDouble;
    final showFocusRing =
        _focused && focusMode == BuiFocusMode.fullAccessible && widget.enabled;
    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    final control = Focus(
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
          child: CustomPaint(
            size: Size.square(unit),
            painter: _BuiDecoratorPainter(
              active: widget.value,
              hovered: _hovered,
              enabled: widget.enabled,
              theme: theme,
              metrics: metrics,
              showFocusRing: showFocusRing,
            ),
          ),
        ),
      ),
    );

    return Semantics(
      toggled: widget.value,
      button: true,
      enabled: widget.enabled,
      label: widget.tooltip ?? 'Animate property',
      onTap: _isInteractive ? () => _emitWithUndo(!widget.value) : null,
      child: control,
    );
  }
}

class _BuiDecoratorPainter extends CustomPainter {
  _BuiDecoratorPainter({
    required this.active,
    required this.hovered,
    required this.enabled,
    required this.theme,
    required this.metrics,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final bool active;
  final bool hovered;
  final bool enabled;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    if (hovered && enabled) {
      BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.toggle,
        theme: theme,
        metrics: metrics,
        state: BuiWidgetState.hovered,
        corners: BuiCorners.all,
        emboss: false,
      );
    }

    final baseAlpha = !enabled
        ? 0.35
        : (active ? (hovered ? 1.0 : 0.92) : (hovered ? 0.80 : 0.50));
    final iconData = active ? BuiIcons.decorateKeyframe : BuiIcons.decorate;
    final pic = BuiIconCache.instance.getPicture(iconData);

    if (pic != null) {
      BuiIconPainter.paint(
        canvas,
        icon: iconData,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: theme.text,
        colorOverride: hovered ? theme.textHi : theme.text,
        opacity: baseAlpha,
      );
    } else {
      // Crisp vector fallback when running headless without asset pack loaded.
      final fg = (hovered ? theme.textHi : theme.text).withValues(
        alpha: baseAlpha.clamp(0.0, 1.0),
      );
      final c = rect.center;
      if (active) {
        final r = 4.2 * metrics.scale;
        final diamond = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r, c.dy)
          ..close();
        canvas.drawPath(diamond, Paint()..color = fg);
      } else {
        canvas.drawCircle(c, 2.0 * metrics.scale, Paint()..color = fg);
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: BuiCorners.all,
        radius: theme.toggle.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiDecoratorPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.showFocusRing != showFocusRing;
}
