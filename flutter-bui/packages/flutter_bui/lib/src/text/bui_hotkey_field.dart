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
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender keymap shortcut capture button (`theme.regular`).
///
/// Clicking enters `'Press a key'` capture mode:
/// - Lone modifier presses (`Shift`, `Control`, `Alt`, `Meta`) are ignored.
/// - Combinations format as `'Ctrl Shift A'`.
/// - `'Backspace'` clears the shortcut to `''`.
/// - `'Escape'` cancels capture without modifying [value].
class BuiHotkeyField extends StatefulWidget {
  const BuiHotkeyField({
    super.key,
    this.label = '',
    this.value = '',
    this.enabled = true,
    this.onChanged,
    this.tooltip,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final String? tooltip;

  @override
  State<BuiHotkeyField> createState() => _BuiHotkeyFieldState();
}

class _BuiHotkeyFieldState extends State<BuiHotkeyField>
    with BuiHoverTooltipMixin<BuiHotkeyField>
    implements BuiHoveredValueTarget {
  late final FocusNode _focusNode;

  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;
  bool _capturing = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiHotkeyField(${widget.label})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = BuiScope.read(context);
    if (!identical(_registeredScope, scope)) {
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
    }
  }

  @override
  void didUpdateWidget(BuiHotkeyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _capturing) {
      _stopCapture();
    }
  }

  @override
  void dispose() {
    if (_capturing) {
      _registeredScope?.endInlineEdit();
      _capturing = false;
    }
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _emitWithUndo(String next) {
    if (!_isInteractive || next == widget.value) return;
    final before = widget.value;
    final cb = widget.onChanged!;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<String>(
      label: widget.label.isNotEmpty
          ? 'Set Shortcut ${widget.label}'
          : 'Set Shortcut',
      before: before,
      after: next,
      apply: cb,
    );
    cb(next);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => widget.value;

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final clean = text.trim();
    _emitWithUndo(clean);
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
    _emitWithUndo('');
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) => false;

  // ---------------------------------------------------------------------------
  // Capture Logic
  // ---------------------------------------------------------------------------

  void _startCapture() {
    if (!_isInteractive || _capturing) return;
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    scope.beginInlineEdit();
    setState(() => _capturing = true);
    _focusNode.requestFocus();
  }

  void _stopCapture() {
    if (!_capturing) return;
    _capturing = false;
    BuiScope.read(context).endInlineEdit();
    if (mounted) {
      setState(() {});
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
    if (!hasFocus && _capturing) {
      _stopCapture();
    }
  }

  static bool _isModifierKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.shift ||
        key == LogicalKeyboardKey.shiftLeft ||
        key == LogicalKeyboardKey.shiftRight ||
        key == LogicalKeyboardKey.control ||
        key == LogicalKeyboardKey.controlLeft ||
        key == LogicalKeyboardKey.controlRight ||
        key == LogicalKeyboardKey.alt ||
        key == LogicalKeyboardKey.altLeft ||
        key == LogicalKeyboardKey.altRight ||
        key == LogicalKeyboardKey.meta ||
        key == LogicalKeyboardKey.metaLeft ||
        key == LogicalKeyboardKey.metaRight ||
        key == LogicalKeyboardKey.superKey ||
        key == LogicalKeyboardKey.capsLock ||
        key == LogicalKeyboardKey.fn;
  }

  static String _formatKeyCombination(LogicalKeyboardKey key) {
    final hw = HardwareKeyboard.instance;
    final parts = <String>[];
    if (hw.isControlPressed) parts.add('Ctrl');
    if (hw.isMetaPressed) parts.add('Cmd');
    if (hw.isAltPressed) parts.add('Alt');
    if (hw.isShiftPressed) parts.add('Shift');

    String keyName;
    if (key == LogicalKeyboardKey.space) {
      keyName = 'Spacebar';
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      keyName = 'Return';
    } else if (key == LogicalKeyboardKey.backspace) {
      keyName = 'Backspace';
    } else if (key == LogicalKeyboardKey.delete) {
      keyName = 'Delete';
    } else if (key == LogicalKeyboardKey.tab) {
      keyName = 'Tab';
    } else if (key == LogicalKeyboardKey.pageUp) {
      keyName = 'Page Up';
    } else if (key == LogicalKeyboardKey.pageDown) {
      keyName = 'Page Down';
    } else if (key == LogicalKeyboardKey.arrowUp) {
      keyName = 'Up Arrow';
    } else if (key == LogicalKeyboardKey.arrowDown) {
      keyName = 'Down Arrow';
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      keyName = 'Left Arrow';
    } else if (key == LogicalKeyboardKey.arrowRight) {
      keyName = 'Right Arrow';
    } else {
      final rawLabel = key.keyLabel.trim();
      if (rawLabel.length == 1) {
        keyName = rawLabel.toUpperCase();
      } else if (rawLabel.isNotEmpty) {
        keyName = rawLabel;
      } else {
        keyName = (key.debugName ?? 'Key').replaceAll('_', ' ');
      }
    }

    parts.add(keyName);
    return parts.join(' ');
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (!_capturing) {
      if (_isInteractive &&
          (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.numpadEnter ||
              key == LogicalKeyboardKey.space)) {
        _startCapture();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.escape) {
      _stopCapture();
      return KeyEventResult.handled;
    }

    if (_isModifierKey(key)) {
      return KeyEventResult.handled;
    }

    final hw = HardwareKeyboard.instance;
    final hasAnyMod =
        hw.isControlPressed ||
        hw.isMetaPressed ||
        hw.isAltPressed ||
        hw.isShiftPressed;

    if (!hasAnyMod && key == LogicalKeyboardKey.backspace) {
      _stopCapture();
      _emitWithUndo('');
      return KeyEventResult.handled;
    }

    final formatted = _formatKeyCombination(key);
    _stopCapture();
    _emitWithUndo(formatted);
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------------------
  // Pointer & Hover
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event) {
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    if (event.buttons == kSecondaryMouseButton) {
      if (_isInteractive && !_capturing) {
        scope.showValueContextMenu(
          context: context,
          globalPosition: event.position,
          target: this,
        );
      }
      return;
    }

    if (event.buttons == kPrimaryMouseButton && _isInteractive) {
      if (_capturing) {
        _stopCapture();
      } else {
        _startCapture();
      }
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    setState(() => _hovered = true);
    if (!_capturing) {
      scheduleWidgetTooltip(widget.tooltip, scope: scope);
    }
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
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered && !_capturing) {
        stateBits |= BuiWidgetState.hovered;
      }
      if (_capturing) {
        stateBits |= BuiWidgetState.selected;
      }
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final statusText = _capturing
        ? 'Press a key'
        : (widget.value.isNotEmpty ? widget.value : 'None');
    final displayText = widget.label.isNotEmpty
        ? '${widget.label}: $statusText'
        : statusText;
    final isDimmed = !_capturing && widget.value.isEmpty;

    final measuredW = BuiTypography.measureWidth(displayText, metrics: metrics);
    final naturalWidth = math.max(
      measuredW + 2.0 * metrics.padX,
      6.0 * metrics.unitDouble,
    );
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        !_capturing &&
        _focused &&
        focusMode == BuiFocusMode.fullAccessible &&
        widget.enabled;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : naturalWidth;

        final canTraverse =
            _isInteractive &&
            (focusMode == BuiFocusMode.fullAccessible || _capturing);

        final control = Focus(
          focusNode: _focusNode,
          canRequestFocus: _isInteractive,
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
                size: Size(effectiveWidth, visualHeight),
                painter: _BuiHotkeyPainter(
                  displayText: displayText,
                  isDimmed: isDimmed,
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

        return Semantics(
          button: true,
          enabled: widget.enabled,
          label: widget.label.isNotEmpty ? widget.label : 'Shortcut',
          value: statusText,
          onTap: _isInteractive ? _startCapture : null,
          child: control,
        );
      },
    );
  }
}

class _BuiHotkeyPainter extends CustomPainter {
  const _BuiHotkeyPainter({
    required this.displayText,
    required this.isDimmed,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  });

  final String displayText;
  final bool isDimmed;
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
      wcol: theme.regular,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final textBounds = Rect.fromLTRB(
      rect.left + metrics.padX,
      rect.top,
      rect.right - metrics.padX,
      rect.bottom,
    );
    if (textBounds.width > 0) {
      final color = isDimmed
          ? resolved.text.withValues(alpha: resolved.text.a * 0.55)
          : resolved.text;
      BuiTypography.paintText(
        canvas,
        displayText,
        textBounds,
        metrics: metrics,
        color: color,
        align: TextAlign.center,
      );
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.regular.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiHotkeyPainter oldDelegate) =>
      oldDelegate.displayText != displayText ||
      oldDelegate.isDimmed != isDimmed ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
