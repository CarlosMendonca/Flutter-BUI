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

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Joined segmented Blender enum selector (`theme.radio`) supporting horizontal
/// or vertical stitching, cumulative integer pixel snapping, icon-only strips,
/// single-select (`value` / `onChanged`), and multi-select (`selectedValues` /
/// `onMultiChanged`).
class BuiEnumRow extends StatefulWidget {
  const BuiEnumRow({
    super.key,
    this.label = '',
    required this.items,
    this.value = 0,
    this.selectedValues,
    this.onChanged,
    this.onMultiChanged,
    this.icons,
    this.vertical = false,
    this.iconOnly = false,
    this.multiSelect = false,
    this.defaultValue = 0,
    this.enabled = true,
    this.tooltip,
  });

  final String label;
  final List<String> items;
  final int value;
  final Set<int>? selectedValues;
  final ValueChanged<int>? onChanged;
  final ValueChanged<Set<int>>? onMultiChanged;
  final List<Object?>? icons;
  final bool vertical;
  final bool iconOnly;
  final bool multiSelect;
  final int defaultValue;
  final bool enabled;
  final String? tooltip;

  @override
  State<BuiEnumRow> createState() => _BuiEnumRowState();
}

class _BuiEnumRowState extends State<BuiEnumRow>
    with BuiHoverTooltipMixin<BuiEnumRow>
    implements BuiHoveredValueTarget {
  BuiScopeController? _registeredScope;
  int _hoveredSegment = -1;

  bool get _hasCallback => widget.multiSelect
      ? widget.onMultiChanged != null
      : widget.onChanged != null;

  bool get _isInteractive =>
      widget.enabled && _hasCallback && widget.items.isNotEmpty;

  Set<int> get _effectiveSelectedSet => widget.selectedValues ?? const <int>{};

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
  void dispose() {
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    super.dispose();
  }

  bool _isSegmentSelected(int index) {
    if (widget.multiSelect) {
      return _effectiveSelectedSet.contains(index);
    }
    return index == widget.value;
  }

  void _activateSegment(int index, {Object? coalesceKey}) {
    if (!_isInteractive || index < 0 || index >= widget.items.length) return;
    final scope = BuiScope.read(context);

    if (widget.multiSelect) {
      final cb = widget.onMultiChanged;
      if (cb == null) return;
      final before = Set<int>.of(_effectiveSelectedSet);
      final after = Set<int>.of(before);
      if (after.contains(index)) {
        after.remove(index);
      } else {
        after.add(index);
      }
      if (setEquals(before, after)) return;
      scope.undoStack.recordChange<Set<int>>(
        label: widget.label.isNotEmpty
            ? 'Toggle ${widget.label} (${widget.items[index]})'
            : 'Toggle ${widget.items[index]}',
        before: before,
        after: after,
        apply: (Set<int> s) => cb(Set<int>.of(s)),
        coalesceKey: coalesceKey,
      );
      cb(after);
      return;
    }

    final cb = widget.onChanged;
    if (cb == null || index == widget.value) return;
    final before = widget.value;
    scope.undoStack.recordChange<int>(
      label: widget.label.isNotEmpty
          ? 'Select ${widget.label}'
          : 'Select ${widget.items[index]}',
      before: before,
      after: index,
      apply: cb,
      coalesceKey: coalesceKey,
    );
    cb(index);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() {
    if (widget.items.isEmpty) return null;
    if (widget.multiSelect) {
      final labels = _effectiveSelectedSet
          .where((int i) => i >= 0 && i < widget.items.length)
          .map((int i) => widget.items[i])
          .toList(growable: false);
      return labels.join(', ');
    }
    final idx = widget.value.clamp(0, widget.items.length - 1);
    return widget.items[idx];
  }

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final trimmed = text.trim();
    if (widget.multiSelect) {
      final parts = trimmed
          .split(',')
          .map((String s) => s.trim().toLowerCase())
          .where((String s) => s.isNotEmpty)
          .toSet();
      final matched = <int>{};
      for (var i = 0; i < widget.items.length; i++) {
        if (parts.contains(widget.items[i].toLowerCase())) {
          matched.add(i);
        }
      }
      if (matched.isEmpty && trimmed.isNotEmpty) return false;
      final cb = widget.onMultiChanged!;
      final before = Set<int>.of(_effectiveSelectedSet);
      if (!setEquals(before, matched)) {
        BuiScope.read(context).undoStack.recordChange<Set<int>>(
          label: 'Paste Enum Selection',
          before: before,
          after: matched,
          apply: (Set<int> s) => cb(Set<int>.of(s)),
        );
        cb(matched);
      }
      return true;
    }

    var idx = widget.items.indexWhere((String s) => s == trimmed);
    if (idx < 0) {
      final lower = trimmed.toLowerCase();
      idx = widget.items.indexWhere((String s) => s.toLowerCase() == lower);
    }
    if (idx < 0) return false;
    _activateSegment(idx);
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
    if (widget.multiSelect) {
      final cb = widget.onMultiChanged!;
      final before = Set<int>.of(_effectiveSelectedSet);
      if (before.isNotEmpty) {
        const empty = <int>{};
        BuiScope.read(context).undoStack.recordChange<Set<int>>(
          label: 'Reset Selection',
          before: before,
          after: empty,
          apply: (Set<int> s) => cb(Set<int>.of(s)),
        );
        cb(<int>{});
      }
      return true;
    }
    final target = widget.defaultValue.clamp(0, widget.items.length - 1);
    _activateSegment(target);
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) {
    if (!_isInteractive || widget.multiSelect || steps == 0) return false;
    final cur = widget.value.clamp(0, widget.items.length - 1);
    final next = (cur - steps).clamp(0, widget.items.length - 1);
    _activateSegment(next, coalesceKey: this);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Hover & Build Helpers
  // ---------------------------------------------------------------------------

  void _handleGroupEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    scheduleWidgetTooltip(widget.tooltip, scope: scope);
  }

  void _handleGroupExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    cancelWidgetTooltip(scope);
    if (_hoveredSegment != -1) {
      setState(() => _hoveredSegment = -1);
    }
  }

  Widget _buildSegment({
    required int index,
    required double width,
    required double height,
    required int corners,
    required bool suppressBottomEmboss,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    final selected = _isSegmentSelected(index);
    final hovered = _hoveredSegment == index;
    final text = widget.items[index];
    final icon = (widget.icons != null && index < widget.icons!.length)
        ? resolveBuiIcon(widget.icons![index])
        : null;

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (hovered) stateBits |= BuiWidgetState.hovered;
      if (selected) stateBits |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    return Semantics(
      inMutuallyExclusiveGroup: !widget.multiSelect,
      selected: selected,
      toggled: widget.multiSelect ? selected : null,
      button: true,
      enabled: widget.enabled,
      label: text.isNotEmpty ? text : icon?.semanticLabel,
      onTap: _isInteractive ? () => _activateSegment(index) : null,
      child: _BuiEnumSegmentInteractive(
        width: width,
        height: height,
        text: widget.iconOnly ? '' : text,
        icon: icon,
        iconOnly: widget.iconOnly,
        theme: theme,
        metrics: metrics,
        state: stateBits,
        corners: corners,
        enabled: widget.enabled,
        canTraverse: canTraverse,
        onHoverChanged: (bool isHov) {
          if (isHov && _hoveredSegment != index) {
            setState(() => _hoveredSegment = index);
          } else if (!isHov && _hoveredSegment == index) {
            setState(() => _hoveredSegment = -1);
          }
        },
        onActivate: _isInteractive ? () => _activateSegment(index) : null,
        onSecondaryTap: _isInteractive
            ? (Offset globalPos) => BuiScope.read(context).showValueContextMenu(
                context: context,
                globalPosition: globalPos,
                target: this,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    if (count == 0) return const SizedBox.shrink();

    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(
      context,
    );

    final labelColor = widget.enabled
        ? theme.text
        : theme.text.withValues(alpha: theme.text.a * 0.5);
    final unitH = metrics.unitDouble;

    // Measure natural widths of each segment
    final naturalSegWidths = List<double>.generate(count, (int i) {
      if (widget.iconOnly) return unitH;
      final icon = (widget.icons != null && i < widget.icons!.length)
          ? resolveBuiIcon(widget.icons![i])
          : null;
      final textW = BuiTypography.measureWidth(
        widget.items[i],
        metrics: metrics,
      );
      final iconW = icon != null ? (metrics.iconSize + metrics.spaceX) : 0.0;
      return math.max(unitH * 1.4, textW + iconW + 2.0 * metrics.padX);
    }, growable: false);

    Widget strip;
    if (widget.vertical) {
      final maxSegW = naturalSegWidths.fold<double>(unitH, math.max);
      final heightSpans = BuiCorners.snapAlignedSpans(
        List<double>.filled(count, unitH),
      );
      strip = LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final segW = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : maxSegW;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (widget.label.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: metrics.spaceY),
                  child: Text(
                    '${widget.label}:',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: labelColor,
                    ),
                  ),
                ),
              for (var i = 0; i < count; i++)
                _buildSegment(
                  index: i,
                  width: segW,
                  height: heightSpans[i].$2,
                  corners: BuiCorners.forVerticalSegment(
                    i,
                    count,
                    parentCorners,
                  ),
                  suppressBottomEmboss:
                      i < count - 1 || parentSuppressBottomEmboss,
                  theme: theme,
                  metrics: metrics,
                  focusMode: focusMode,
                ),
            ],
          );
        },
      );
    } else {
      strip = LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final hasLabel = widget.label.isNotEmpty;
          final rawLabelW = hasLabel
              ? BuiTypography.measureWidth(widget.label, metrics: metrics) +
                    metrics.columnSpace
              : 0.0;
          final labelW = constraints.hasBoundedWidth
              ? math.min(constraints.maxWidth, rawLabelW)
              : rawLabelW;
          final naturalTotal = naturalSegWidths.fold<double>(
            0.0,
            (double a, double b) => a + b,
          );

          List<double> rawExtents;
          if (constraints.hasBoundedWidth && !widget.iconOnly) {
            final avail = math.max(
              0.0,
              (constraints.maxWidth - labelW).floorToDouble(),
            );
            rawExtents = List<double>.filled(count, avail / count);
          } else if (constraints.hasBoundedWidth &&
              widget.iconOnly &&
              constraints.minWidth > 0) {
            final avail = math.max(
              0.0,
              (constraints.maxWidth - labelW).floorToDouble(),
            );
            rawExtents = List<double>.filled(count, avail / count);
          } else {
            final availBound = constraints.hasBoundedWidth
                ? math.max(0.0, (constraints.maxWidth - labelW).floorToDouble())
                : double.infinity;
            final scaleFactor =
                (constraints.hasBoundedWidth &&
                    naturalTotal > availBound &&
                    naturalTotal > 0)
                ? availBound / naturalTotal
                : 1.0;
            rawExtents = naturalSegWidths
                .map((double w) => w * scaleFactor)
                .toList(growable: false);
          }

          final snapped = BuiCorners.snapAlignedSpans(rawExtents);

          return Row(
            mainAxisSize: (constraints.hasBoundedWidth && !widget.iconOnly)
                ? MainAxisSize.max
                : MainAxisSize.min,
            children: <Widget>[
              if (hasLabel)
                SizedBox(
                  width: labelW,
                  height: unitH,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(right: metrics.columnSpace),
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: labelColor,
                        ),
                      ),
                    ),
                  ),
                ),
              for (var i = 0; i < count; i++)
                _buildSegment(
                  index: i,
                  width: snapped[i].$2,
                  height: unitH,
                  corners: BuiCorners.forHorizontalSegment(
                    i,
                    count,
                    parentCorners,
                  ),
                  suppressBottomEmboss: parentSuppressBottomEmboss,
                  theme: theme,
                  metrics: metrics,
                  focusMode: focusMode,
                ),
            ],
          );
        },
      );
    }

    return MouseRegion(
      onEnter: _handleGroupEnter,
      onExit: _handleGroupExit,
      child: strip,
    );
  }
}

class _BuiEnumSegmentInteractive extends StatefulWidget {
  const _BuiEnumSegmentInteractive({
    required this.width,
    required this.height,
    required this.text,
    required this.icon,
    required this.iconOnly,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.enabled,
    required this.canTraverse,
    required this.onHoverChanged,
    required this.onActivate,
    required this.onSecondaryTap,
  });

  final double width;
  final double height;
  final String text;
  final BuiIconData? icon;
  final bool iconOnly;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool enabled;
  final bool canTraverse;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback? onActivate;
  final ValueChanged<Offset>? onSecondaryTap;

  @override
  State<_BuiEnumSegmentInteractive> createState() =>
      _BuiEnumSegmentInteractiveState();
}

class _BuiEnumSegmentInteractiveState
    extends State<_BuiEnumSegmentInteractive> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode =
        FocusNode(
          onKeyEvent: (FocusNode node, KeyEvent event) {
            if (widget.onActivate == null || event is! KeyDownEvent) {
              return KeyEventResult.ignored;
            }
            if (event.logicalKey == LogicalKeyboardKey.space ||
                event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter) {
              widget.onActivate!();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
        )..addListener(() {
          if (mounted && _focused != _focusNode.hasPrimaryFocus) {
            setState(() => _focused = _focusNode.hasPrimaryFocus);
          }
        });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      canRequestFocus: widget.canTraverse,
      skipTraversal: !widget.canTraverse,
      child: MouseRegion(
        cursor: widget.onActivate != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => widget.onHoverChanged(true),
        onExit: (_) => widget.onHoverChanged(false),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent event) {
            if (event.buttons == kSecondaryMouseButton) {
              widget.onSecondaryTap?.call(event.position);
            } else if (event.buttons == kPrimaryMouseButton) {
              widget.onActivate?.call();
            }
          },
          child: CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _BuiEnumSegmentPainter(
              text: widget.text,
              icon: widget.icon,
              iconOnly: widget.iconOnly,
              theme: widget.theme,
              metrics: widget.metrics,
              state: widget.state,
              corners: widget.corners,
              showFocusRing: _focused && widget.canTraverse,
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiEnumSegmentPainter extends CustomPainter {
  _BuiEnumSegmentPainter({
    required this.text,
    required this.icon,
    required this.iconOnly,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final String text;
  final BuiIconData? icon;
  final bool iconOnly;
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
      wcol: theme.radio,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    if (iconOnly || text.isEmpty) {
      if (icon != null) {
        BuiIconPainter.paint(
          canvas,
          icon: icon!,
          center: rect.center,
          size: metrics.iconSize,
          themeTextColor: resolved.text,
          colorOverride: resolved.text,
        );
      }
    } else if (icon != null) {
      final textW = BuiTypography.measureWidth(text, metrics: metrics);
      final groupW = metrics.iconSize + metrics.spaceX + textW;
      final startX = math.max(
        rect.left + metrics.padX * 0.4,
        rect.center.dx - groupW * 0.5,
      );
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(startX + metrics.iconSize * 0.5, rect.center.dy),
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
      );
      final textBounds = Rect.fromLTRB(
        startX + metrics.iconSize + metrics.spaceX,
        rect.top,
        rect.right - metrics.padX * 0.4,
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
    } else {
      final textBounds = Rect.fromLTRB(
        rect.left + metrics.padX * 0.5,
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
          align: TextAlign.center,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.radio.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiEnumSegmentPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.iconOnly != iconOnly ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
