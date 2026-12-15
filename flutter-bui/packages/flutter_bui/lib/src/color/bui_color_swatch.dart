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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_color_math.dart';
import 'bui_color_picker.dart';

/// Blender color swatch button (`BK_color_button` in `kit_color.c`).
///
/// Renders a split preview (left half opaque RGB, right half alpha over
/// checkerboard when `alpha && color.a < 1.0`), supports hover-first
/// `Ctrl+C` / `Ctrl+V` / `Backspace` via [BuiHoveredValueTarget], and opens a
/// floating [BuiColorPicker] popover on click.
class BuiColorSwatch extends StatefulWidget {
  const BuiColorSwatch({
    super.key,
    this.label = '',
    required this.color,
    this.onChanged,
    this.alpha = true,
    this.pickerMode = BuiColorPickerMode.circle,
    this.enabled = true,
    this.tooltip,
    this.defaultColor = const Color(0xFFFFFFFF),
  });

  /// Convenience factory accepting a float `[r, g, b]` or `[r, g, b, a]` list.
  factory BuiColorSwatch.rgba({
    Key? key,
    String label = '',
    required List<double> rgba,
    ValueChanged<Color>? onChanged,
    ValueChanged<List<double>>? onRgbaChanged,
    bool alpha = true,
    BuiColorPickerMode pickerMode = BuiColorPickerMode.circle,
    bool enabled = true,
    String? tooltip,
    List<double>? defaultRgba,
  }) {
    final c = BuiColorMath.fromRgbaList(rgba);
    final def = defaultRgba != null
        ? BuiColorMath.fromRgbaList(defaultRgba)
        : const Color(0xFFFFFFFF);
    return BuiColorSwatch(
      key: key,
      label: label,
      color: c,
      alpha: alpha,
      pickerMode: pickerMode,
      enabled: enabled,
      tooltip: tooltip,
      defaultColor: def,
      onChanged: (onChanged == null && onRgbaChanged == null)
          ? null
          : (Color next) {
              onChanged?.call(next);
              onRgbaChanged?.call(BuiColorMath.toRgbaList(next));
            },
    );
  }

  final String label;
  final Color color;
  final ValueChanged<Color>? onChanged;
  final bool alpha;
  final BuiColorPickerMode pickerMode;
  final bool enabled;
  final String? tooltip;
  final Color defaultColor;

  @override
  State<BuiColorSwatch> createState() => _BuiColorSwatchState();
}

class _BuiColorSwatchState extends State<BuiColorSwatch>
    implements BuiHoveredValueTarget {
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _swatchKey = GlobalKey();
  final GlobalKey _popoverCardKey = GlobalKey();

  BuiPopupEntry? _popupEntry;
  bool _hovered = false;
  bool _focused = false;
  Color? _liveColor;

  Color get _effectiveColor => _liveColor ?? widget.color;

  BuiScopeController? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiColorSwatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.color != oldWidget.color) {
      _liveColor = null;
    }
    if (!widget.enabled && _portalController.isShowing) {
      _closePopover();
    }
  }

  @override
  void dispose() {
    final entry = _popupEntry;
    _popupEntry = null;
    if (entry != null) {
      _scope?.removePopup(entry);
    }
    if (_hovered) {
      _scope?.hoverRegistry.exit(this);
    }
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() =>
      BuiColorMath.formatHex(_effectiveColor, includeAlpha: widget.alpha);

  @override
  String? onHoverCopyVector() =>
      BuiColorMath.formatRgbaTuple(_effectiveColor, includeAlpha: widget.alpha);

  @override
  bool onHoverPaste(String text) {
    if (!widget.enabled || widget.onChanged == null) return false;
    final parsed = BuiColorMath.parseColor(
      text,
      includeAlpha: widget.alpha,
      fallbackAlpha: _effectiveColor.a,
    );
    if (parsed == null) return false;
    _applyWithUndo(parsed, 'Paste Color');
    return true;
  }

  @override
  bool onHoverPasteVector(String text) => onHoverPaste(text);

  @override
  bool get canResetToDefault =>
      widget.enabled &&
      widget.onChanged != null &&
      _effectiveColor != widget.defaultColor;

  @override
  bool onHoverResetToDefault() {
    if (!widget.enabled || widget.onChanged == null) return false;
    final target = widget.alpha
        ? widget.defaultColor
        : widget.defaultColor.withValues(alpha: 1.0);
    if (_effectiveColor == target) return false;
    _applyWithUndo(target, 'Reset Color');
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) => false;

  void _applyWithUndo(Color next, String label) {
    final before = _effectiveColor;
    if (before == next) return;
    BuiScope.read(context).undoStack.recordChange<Color>(
      label: label,
      before: before,
      after: next,
      apply: (Color c) {
        if (mounted) {
          setState(() => _liveColor = c);
        }
        widget.onChanged?.call(c);
      },
    );
    setState(() => _liveColor = next);
    widget.onChanged?.call(next);
  }

  // ---------------------------------------------------------------------------
  // Popover Management (`OverlayPortal` + `scope.pushPopup`)
  // ---------------------------------------------------------------------------

  Rect? _swatchGlobalRect() {
    final ro = _swatchKey.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  bool _popoverContainsGlobal(Offset globalPt) {
    if (BuiScope.read(context).isEyedropperActive) {
      return true;
    }
    final cardRo = _popoverCardKey.currentContext?.findRenderObject();
    if (cardRo is RenderBox && cardRo.hasSize) {
      final cardRect = cardRo.localToGlobal(Offset.zero) & cardRo.size;
      if (cardRect.contains(globalPt)) return true;
    }
    final swatchRect = _swatchGlobalRect();
    if (swatchRect != null && swatchRect.contains(globalPt)) {
      return true;
    }
    return false;
  }

  void _togglePopover() {
    if (!widget.enabled) return;
    if (_portalController.isShowing) {
      _closePopover();
    } else {
      _openPopover();
    }
  }

  void _openPopover() {
    if (_portalController.isShowing || !widget.enabled) return;
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    final entry = BuiPopupEntry(
      dismiss: _closePopover,
      containsGlobalPoint: _popoverContainsGlobal,
    );
    _popupEntry = entry;
    scope.pushPopup(entry);
    setState(() {
      _liveColor = widget.color;
      _portalController.show();
    });
  }

  void _closePopover() {
    final entry = _popupEntry;
    _popupEntry = null;
    if (entry != null) {
      BuiScope.read(context).removePopup(entry);
    }
    if (_portalController.isShowing && mounted) {
      setState(() {
        _portalController.hide();
      });
    }
  }

  Widget _buildPopoverOverlay(BuildContext overlayContext) {
    final scope = BuiScope.of(context);
    final theme = scope.theme;
    final metrics = scope.metrics;
    final isEyedropper = scope.isEyedropperActive;

    return LayoutBuilder(
      builder: (BuildContext ctx, BoxConstraints constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 1920.0;
        final maxH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 1080.0;
        final overlayRo = ctx.findRenderObject() as RenderBox?;

        final swatchGlobal =
            _swatchGlobalRect() ?? const Rect.fromLTWH(40, 40, 48, 20);
        final swatchLocalTopLeft = overlayRo != null && overlayRo.hasSize
            ? overlayRo.globalToLocal(swatchGlobal.topLeft)
            : swatchGlobal.topLeft;
        final swatchLocalRect = swatchLocalTopLeft & swatchGlobal.size;

        final pad = metrics.popoverPadding;
        final cardW =
            math.max(metrics.popoverMinWidth, 10.5 * metrics.unit) + pad * 2.0;
        final estCardH = (290.0 * metrics.scale).roundToDouble();

        final left = swatchLocalRect.left
            .clamp(4.0, math.max(4.0, maxW - cardW - 4.0))
            .roundToDouble();
        double top = swatchLocalRect.bottom + 4.0 * metrics.scale;
        if (top + estCardH > maxH - 4.0 &&
            swatchLocalRect.top - estCardH - 4.0 * metrics.scale >= 4.0) {
          top = swatchLocalRect.top - estCardH - 4.0 * metrics.scale;
        } else {
          top = math.min(top, math.max(4.0, maxH - estCardH - 4.0));
        }

        return IgnorePointer(
          ignoring: isEyedropper,
          child: Opacity(
            opacity: isEyedropper ? 0.0 : 1.0,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Outside-click catcher
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (PointerDownEvent ev) {
                      if (!BuiScope.read(context).isEyedropperActive) {
                        _closePopover();
                      }
                    },
                  ),
                ),
                Positioned(
                  left: left,
                  top: top.roundToDouble(),
                  child: Focus(
                    autofocus: true,
                    onKeyEvent: (FocusNode node, KeyEvent ev) {
                      if (ev is KeyDownEvent &&
                          ev.logicalKey == LogicalKeyboardKey.escape) {
                        if (BuiScope.read(context).isEyedropperActive) {
                          return KeyEventResult.ignored;
                        }
                        if (BuiScope.read(context).activeInlineEditorCount >
                            0) {
                          return KeyEventResult.ignored;
                        }
                        _closePopover();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: Listener(
                      key: _popoverCardKey,
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (_) {},
                      child: CustomPaint(
                        painter: _BuiPopoverFramePainter(
                          theme: theme,
                          metrics: metrics,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(pad),
                          child: BuiColorPicker(
                            color: _effectiveColor,
                            alpha: widget.alpha,
                            mode: widget.pickerMode,
                            enabled: widget.enabled && widget.onChanged != null,
                            onChanged: (Color next) {
                              setState(() => _liveColor = next);
                              widget.onChanged?.call(next);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final curColor = _effectiveColor;
    final hexStr = BuiColorMath.formatHex(curColor, includeAlpha: widget.alpha);
    final semanticLabel = widget.label.isNotEmpty
        ? widget.label
        : (widget.tooltip ?? 'Color');

    Widget swatchControl = OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: _buildPopoverOverlay,
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        expanded: _portalController.isShowing,
        label: semanticLabel,
        value: hexStr,
        onTap: widget.enabled ? _togglePopover : null,
        child: Focus(
          canRequestFocus:
              widget.enabled && focusMode == BuiFocusMode.fullAccessible,
          onFocusChange: (bool f) => setState(() => _focused = f),
          onKeyEvent: (FocusNode node, KeyEvent ev) {
            if (!widget.enabled || ev is! KeyDownEvent) {
              return KeyEventResult.ignored;
            }
            if (ev.logicalKey == LogicalKeyboardKey.enter ||
                ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
                ev.logicalKey == LogicalKeyboardKey.space) {
              _togglePopover();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            key: _swatchKey,
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) {
              setState(() => _hovered = true);
              final scope = BuiScope.read(context);
              scope.hoverRegistry.enter(this);
              if (widget.tooltip != null &&
                  widget.tooltip!.isNotEmpty &&
                  !_portalController.isShowing) {
                final r = _swatchGlobalRect();
                if (r != null) {
                  scope.scheduleTooltip(
                    owner: this,
                    anchorGlobalRect: r,
                    text: widget.tooltip!,
                  );
                }
              }
            },
            onExit: (_) {
              setState(() => _hovered = false);
              final scope = BuiScope.read(context);
              scope.hoverRegistry.exit(this);
              scope.cancelTooltip(this);
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.enabled ? _togglePopover : null,
              onSecondaryTapUp: (TapUpDetails d) {
                BuiScope.read(context).showValueContextMenu(
                  context: context,
                  globalPosition: d.globalPosition,
                  target: this,
                );
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 2.4 * metrics.unit,
                  minHeight: metrics.unitDouble,
                  maxHeight: metrics.unitDouble,
                ),
                child: CustomPaint(
                  size: Size(2.4 * metrics.unit, metrics.unitDouble),
                  painter: _BuiColorSwatchPainter(
                    color: curColor,
                    alpha: widget.alpha,
                    enabled: widget.enabled,
                    hovered: _hovered,
                    isOpen: _portalController.isShowing,
                    focused:
                        _focused && focusMode == BuiFocusMode.fullAccessible,
                    corners: corners,
                    suppressBottomEmboss: suppressEmboss,
                    theme: theme,
                    metrics: metrics,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.label.isNotEmpty) {
      swatchControl = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(right: metrics.spaceX * 1.5),
            child: Text(
              widget.label,
              style: BuiTypography.style(
                metrics: metrics,
                color: widget.enabled
                    ? theme.text
                    : theme.text.withValues(alpha: 0.5),
              ),
            ),
          ),
          Flexible(child: swatchControl),
        ],
      );
    }

    return swatchControl;
  }
}

class _BuiColorSwatchPainter extends CustomPainter {
  const _BuiColorSwatchPainter({
    required this.color,
    required this.alpha,
    required this.enabled,
    required this.hovered,
    required this.isOpen,
    required this.focused,
    required this.corners,
    required this.suppressBottomEmboss,
    required this.theme,
    required this.metrics,
  });

  final Color color;
  final bool alpha;
  final bool enabled;
  final bool hovered;
  final bool isOpen;
  final bool focused;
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

    final wcol = theme.regular;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final px = metrics.px;
    final rawRad = wcol.roundness * metrics.unit;
    final innerRect = rect.deflate(px);
    final innerRad = math.max(0.0, rawRad - px);
    if (innerRect.width > 0 && innerRect.height > 0) {
      final innerRRect = BuiCorners.toRRect(innerRect, corners, innerRad);
      final effectiveAlpha = enabled ? 1.0 : 0.5;
      final opaqueRgb = Color.from(
        alpha: effectiveAlpha,
        red: color.r.clamp(0.0, 1.0),
        green: color.g.clamp(0.0, 1.0),
        blue: color.b.clamp(0.0, 1.0),
      );

      canvas.save();
      canvas.clipRRect(innerRRect);

      if (alpha && color.a < 0.999) {
        final midX = innerRect.center.dx.roundToDouble();
        final leftHalf = Rect.fromLTRB(
          innerRect.left,
          innerRect.top,
          midX,
          innerRect.bottom,
        );
        final rightHalf = Rect.fromLTRB(
          midX,
          innerRect.top,
          innerRect.right,
          innerRect.bottom,
        );
        canvas.drawRect(leftHalf, Paint()..color = opaqueRgb);
        BuiWidgetPainter.paintCheckerboard(canvas, rightHalf, metrics.scale);
        canvas.drawRect(
          rightHalf,
          Paint()
            ..color = Color.from(
              alpha: (color.a * effectiveAlpha).clamp(0.0, 1.0),
              red: color.r.clamp(0.0, 1.0),
              green: color.g.clamp(0.0, 1.0),
              blue: color.b.clamp(0.0, 1.0),
            ),
        );
      } else {
        canvas.drawRect(innerRect, Paint()..color = opaqueRgb);
      }

      canvas.restore();

      // Re-stroke ring outline cleanly on top of color fill.
      if (resolved.outline.a > 0) {
        final outerRRect = BuiCorners.toRRect(rect, corners, rawRad);
        canvas.drawDRRect(
          outerRRect,
          innerRRect,
          Paint()..color = resolved.outline,
        );
      }
    }

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: rawRad,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiColorSwatchPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.alpha != alpha ||
      oldDelegate.enabled != enabled ||
      oldDelegate.hovered != hovered ||
      oldDelegate.isOpen != isOpen ||
      oldDelegate.focused != focused ||
      oldDelegate.corners != corners ||
      oldDelegate.suppressBottomEmboss != suppressBottomEmboss ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiPopoverFramePainter extends CustomPainter {
  const _BuiPopoverFramePainter({required this.theme, required this.metrics});

  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rad = theme.menuBack.roundness * metrics.unit;
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: rad,
      theme: theme,
      metrics: metrics,
    );
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
    );
  }

  @override
  bool shouldRepaint(_BuiPopoverFramePainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}
