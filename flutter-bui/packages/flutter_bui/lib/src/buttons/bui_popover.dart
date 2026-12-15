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
import '../icons/bui_icon_data.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender popover button (`theme.menu` / `theme.pulldown`) that opens an
/// interactive floating `theme.menuBack` panel built by [childBuilder].
///
/// Supports nested popups and dropdowns inside [childBuilder] via `BuiScope`'s
/// LIFO popup stack.
class BuiPopover extends StatefulWidget {
  const BuiPopover({
    super.key,
    this.text = '',
    this.icon,
    this.width,
    required this.childBuilder,
    this.emboss = true,
    this.enabled = true,
    this.tooltip,
  });

  final String text;
  final Object? icon;
  final double? width;
  final WidgetBuilder childBuilder;
  final bool emboss;
  final bool enabled;
  final String? tooltip;

  @override
  State<BuiPopover> createState() => _BuiPopoverState();
}

class _BuiPopoverState extends State<BuiPopover> {
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _panelKey = GlobalKey();
  late final FocusNode _focusNode;

  BuiScopeController? _registeredScope;
  BuiPopupEntry? _popupEntry;

  bool _hovered = false;
  bool _focused = false;
  bool _isOpen = false;
  Rect _anchorGlobalRect = Rect.zero;

  bool get _isInteractive => widget.enabled;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiPopover(${widget.text})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registeredScope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _isOpen) {
      _closePopover();
    }
  }

  @override
  void dispose() {
    if (_isOpen) {
      if (_popupEntry != null) {
        _registeredScope?.removePopup(_popupEntry!);
        _popupEntry = null;
      }
      _isOpen = false;
    }
    _registeredScope?.cancelTooltip(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  Rect? _computeAnchorRect() {
    if (!mounted) return null;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  Rect? _computePanelRect() {
    final ctx = _panelKey.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  void _openPopover() {
    if (!_isInteractive || _isOpen) return;
    final anchor = _computeAnchorRect();
    if (anchor == null) return;

    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    _anchorGlobalRect = anchor;

    _popupEntry = BuiPopupEntry(
      dismiss: _closePopover,
      containsGlobalPoint: (Offset pt) =>
          _computePanelRect()?.contains(pt) ?? false,
    );
    scope.pushPopup(_popupEntry!);
    setState(() => _isOpen = true);
    _portalController.show();
  }

  void _closePopover() {
    if (!_isOpen) return;
    if (_popupEntry != null) {
      final entry = _popupEntry!;
      _popupEntry = null;
      _registeredScope?.removePopup(entry);
    }
    _isOpen = false;
    if (_portalController.isShowing) {
      _portalController.hide();
    }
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
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (_isOpen) {
        _closePopover();
      } else {
        _openPopover();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handlePointerDown(PointerDownEvent event) {
    BuiScope.read(context).cancelTooltip(this);
    if (event.buttons != kPrimaryMouseButton || !_isInteractive) return;
    if (_isOpen) {
      _closePopover();
    } else {
      _openPopover();
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    setState(() => _hovered = true);
    final tip = widget.tooltip;
    if (tip != null && tip.isNotEmpty && !_isOpen) {
      final rect = _computeAnchorRect();
      if (rect != null) {
        BuiScope.read(
          context,
        ).scheduleTooltip(owner: this, anchorGlobalRect: rect, text: tip);
      }
    }
  }

  void _handleMouseExit(PointerExitEvent event) {
    BuiScope.read(context).cancelTooltip(this);
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  Widget _buildPopoverOverlay(BuildContext overlayContext) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final overlayBox = Overlay.maybeOf(
      overlayContext,
    )?.context.findRenderObject();
    final overlaySize = (overlayBox is RenderBox && overlayBox.hasSize)
        ? overlayBox.size
        : MediaQuery.sizeOf(overlayContext);
    final overlayOrigin = (overlayBox is RenderBox && overlayBox.hasSize)
        ? overlayBox.localToGlobal(Offset.zero)
        : Offset.zero;

    final localAnchor = _anchorGlobalRect.shift(-overlayOrigin);
    final minPanelW = widget.width ?? metrics.popoverMinWidth;
    final maxPanelW = math.max(minPanelW, overlaySize.width - 16.0);

    var left = localAnchor.left;
    if (left + minPanelW > overlaySize.width - 8.0) {
      left = math.max(8.0, overlaySize.width - minPanelW - 8.0);
    }
    final top = math.min(
      localAnchor.bottom + 2.0 * metrics.scale,
      math.max(8.0, overlaySize.height - 48.0),
    );
    final maxPanelH = math.max(64.0, overlaySize.height - top - 8.0);
    final radius = theme.menuBack.roundness * metrics.unit;

    Widget panelBody = Padding(
      padding: EdgeInsets.all(metrics.popoverPadding),
      child: DefaultTextStyle(
        style: BuiTypography.style(
          metrics: metrics,
          color: theme.menuBack.text,
        ),
        child: Builder(builder: widget.childBuilder),
      ),
    );

    if (widget.width != null) {
      panelBody = SizedBox(width: widget.width, child: panelBody);
    } else {
      panelBody = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: minPanelW,
          maxWidth: math.min(maxPanelW, 18.0 * metrics.unitDouble),
          maxHeight: maxPanelH,
        ),
        child: IntrinsicWidth(child: panelBody),
      );
    }

    return IgnorePointer(
      ignoring: scope.isEyedropperActive,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _closePopover(),
            ),
          ),
          Positioned(
            left: left.roundToDouble(),
            top: top.roundToDouble(),
            child: CustomPaint(
              key: _panelKey,
              painter: _BuiPopoverPanelPainter(
                theme: theme,
                metrics: metrics,
                radius: radius,
              ),
              child: panelBody,
            ),
          ),
        ],
      ),
    );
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
      if (_hovered && !_isOpen) stateBits |= BuiWidgetState.hovered;
      if (_isOpen) stateBits |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final isIconOnly = widget.text.isEmpty && resolvedIcon != null;
    final double naturalWidth;
    if (isIconOnly) {
      naturalWidth = (1.65 * metrics.unitDouble).roundToDouble();
    } else {
      final textW = BuiTypography.measureWidth(widget.text, metrics: metrics);
      final iconW = resolvedIcon != null
          ? (metrics.iconSize + metrics.spaceX)
          : 0.0;
      naturalWidth = math.max(
        2.2 * metrics.unitDouble,
        textW + iconW + metrics.padX + metrics.unitDouble * 0.85,
      );
    }
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        !_isOpen &&
        _focused &&
        focusMode == BuiFocusMode.fullAccessible &&
        widget.enabled;
    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: _buildPopoverOverlay,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final effectiveWidth = constraints.hasBoundedWidth
              ? (isIconOnly && constraints.minWidth == 0
                    ? math.min(constraints.maxWidth, naturalWidth)
                    : constraints.maxWidth)
              : naturalWidth;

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
                child: CustomPaint(
                  size: Size(effectiveWidth, visualHeight),
                  painter: _BuiPopoverButtonPainter(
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
              : (widget.tooltip ?? resolvedIcon?.semanticLabel ?? 'Popover');

          return Semantics(
            button: true,
            enabled: widget.enabled,
            expanded: _isOpen,
            label: semanticLabel,
            onTap: _isInteractive
                ? () => (_isOpen ? _closePopover() : _openPopover())
                : null,
            child: button,
          );
        },
      ),
    );
  }
}

class _BuiPopoverButtonPainter extends CustomPainter {
  _BuiPopoverButtonPainter({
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

    final wcol = emboss ? theme.menu : theme.pulldown;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      emboss: emboss,
    );

    final chevronW = metrics.unitDouble * 0.72;
    final chevronCenter = Offset(rect.right - chevronW * 0.5, rect.center.dy);
    BuiWidgetPainter.paintDropdownChevron(
      canvas,
      chevronCenter,
      metrics.iconSize,
      resolved.text.withValues(alpha: resolved.text.a * 0.85),
    );

    if (icon != null && text.isEmpty) {
      final iconX = (rect.left + (rect.width - chevronW) * 0.5).clamp(
        rect.left + metrics.iconSize * 0.5,
        rect.right - chevronW * 0.5,
      );
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(iconX, rect.center.dy),
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
      );
    } else {
      var leftX = rect.left + metrics.padX * 0.75;
      if (icon != null) {
        BuiIconPainter.paint(
          canvas,
          icon: icon!,
          center: Offset(leftX + metrics.iconSize * 0.5, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: resolved.text,
          colorOverride: resolved.text,
        );
        leftX += metrics.iconSize + metrics.spaceX;
      }
      final textBounds = Rect.fromLTRB(
        leftX,
        rect.top,
        rect.right - chevronW,
        rect.bottom,
      );
      if (textBounds.width > 0 && text.isNotEmpty) {
        BuiTypography.paintText(
          canvas,
          text,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.left,
        );
      }
    }

    if (showFocusRing) {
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
  bool shouldRepaint(_BuiPopoverButtonPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.emboss != emboss ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}

class _BuiPopoverPanelPainter extends CustomPainter {
  const _BuiPopoverPanelPainter({
    required this.theme,
    required this.metrics,
    required this.radius,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: radius,
      theme: theme,
      metrics: metrics,
    );
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.none,
      corners: BuiCorners.all,
      emboss: true,
    );
  }

  @override
  bool shouldRepaint(_BuiPopoverPanelPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.radius != radius;
}
