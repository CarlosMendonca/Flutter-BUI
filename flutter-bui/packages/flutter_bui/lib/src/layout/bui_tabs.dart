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
import 'bui_weight.dart';

/// Descriptor for a single page tab in [BuiTabs].
@immutable
class BuiTab {
  const BuiTab({required this.label, this.icon, this.content, this.tooltip});

  final String label;
  final Object? icon;
  final Widget? content;
  final String? tooltip;
}

/// Blender top horizontal tabbed container (`bk_cls_tabs` in `kit_widgets.c`).
///
/// Renders a `theme.tabsBg` strip where the active tab (`theme.tab.innerSelected`
/// == `theme.regionBg`) has rounded top corners and square bottom corners so it
/// merges seamlessly into the content area below. Supports `Ctrl+Wheel` tab
/// cycling over the tab bar and Arrow Left/Right navigation in accessible focus mode.
class BuiTabs extends StatefulWidget {
  const BuiTabs({
    super.key,
    required this.tabs,
    this.current = 0,
    this.onChanged,
    this.body,
    this.enabled = true,
  });

  final List<BuiTab> tabs;
  final int current;
  final ValueChanged<int>? onChanged;
  final Widget? body;
  final bool enabled;

  @override
  State<BuiTabs> createState() => _BuiTabsState();
}

class _BuiTabsState extends State<BuiTabs> {
  late int _internalCurrent;
  int _hoveredIndex = -1;
  bool _barFocused = false;
  final FocusNode _barFocusNode = FocusNode(debugLabel: 'BuiTabsBar');
  final Map<int, GlobalKey> _tabKeys = <int, GlobalKey>{};

  int get _activeIndex {
    if (widget.tabs.isEmpty) return 0;
    final raw = widget.onChanged != null ? widget.current : _internalCurrent;
    return raw.clamp(0, widget.tabs.length - 1);
  }

  @override
  void initState() {
    super.initState();
    _internalCurrent = widget.current;
  }

  @override
  void didUpdateWidget(BuiTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current) {
      _internalCurrent = widget.current;
    }
  }

  @override
  void dispose() {
    _barFocusNode.dispose();
    super.dispose();
  }

  void _selectIndex(int index) {
    if (widget.tabs.isEmpty) return;
    final clamped = index.clamp(0, widget.tabs.length - 1);
    if (clamped == _activeIndex) return;
    BuiScope.read(context).cancelTooltip(this);
    if (widget.onChanged == null) {
      setState(() => _internalCurrent = clamped);
    }
    widget.onChanged?.call(clamped);
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || widget.tabs.length < 2) return;
    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;
    if (!ctrlHeld || event.scrollDelta.dy == 0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final delta = event.scrollDelta.dy > 0 ? 1 : -1;
      _selectIndex(_activeIndex + delta);
    });
  }

  KeyEventResult _handleBarKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (widget.tabs.isEmpty) return KeyEventResult.ignored;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _selectIndex(_activeIndex - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _selectIndex(_activeIndex + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _selectIndex(0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _selectIndex(widget.tabs.length - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _scheduleTabTooltip(int index) {
    if (index < 0 || index >= widget.tabs.length) return;
    final tip = widget.tabs[index].tooltip;
    if (tip == null || tip.isEmpty) return;
    final ro = _tabKeys[index]?.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    BuiScope.read(context).scheduleTooltip(
      owner: this,
      anchorGlobalRect: ro.localToGlobal(Offset.zero) & ro.size,
      text: tip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;

    final tabBarHeight = metrics.panelHeaderHeight;
    final activeIdx = _activeIndex;
    final activeContent =
        widget.body ??
        (widget.tabs.isNotEmpty ? widget.tabs[activeIdx].content : null) ??
        const SizedBox.shrink();

    for (final k
        in _tabKeys.keys.where((int k) => k >= widget.tabs.length).toList()) {
      _tabKeys.remove(k);
    }

    final tabButtons = <Widget>[];
    final tabGap = math.max(1.0, (2.0 * metrics.scale).roundToDouble());
    for (var i = 0; i < widget.tabs.length; i++) {
      final tab = widget.tabs[i];
      final resolvedIcon = resolveBuiIcon(tab.icon);
      final textW = BuiTypography.measureWidth(tab.label, metrics: metrics);
      final iconExtra = resolvedIcon != null
          ? metrics.iconSize +
                (tab.label.isNotEmpty ? 0.25 * metrics.unit : 0.0)
          : 0.0;
      final tabW = (textW + iconExtra + 1.5 * metrics.unit).roundToDouble();
      final isSelected = i == activeIdx;
      final isHovered = i == _hoveredIndex;
      final tabKey = _tabKeys.putIfAbsent(i, GlobalKey.new);

      if (i > 0) {
        tabButtons.add(SizedBox(width: tabGap));
      }

      tabButtons.add(
        Semantics(
          key: tabKey,
          button: true,
          selected: isSelected,
          enabled: isInteractive,
          label: tab.label,
          tooltip: tab.tooltip,
          onTap: isInteractive ? () => _selectIndex(i) : null,
          child: MouseRegion(
            cursor: SystemMouseCursors.basic,
            onEnter: isInteractive
                ? (_) {
                    setState(() => _hoveredIndex = i);
                    _scheduleTabTooltip(i);
                  }
                : null,
            onExit: isInteractive
                ? (_) {
                    if (_hoveredIndex == i) {
                      setState(() => _hoveredIndex = -1);
                    }
                    BuiScope.read(context).cancelTooltip(this);
                  }
                : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: isInteractive ? (_) => _selectIndex(i) : null,
              child: ListenableBuilder(
                listenable: BuiIconCache.instance,
                builder: (BuildContext context, _) {
                  return CustomPaint(
                    size: Size(tabW, tabBarHeight),
                    painter: _BuiSingleTabPainter(
                      label: tab.label,
                      icon: resolvedIcon,
                      theme: theme,
                      metrics: metrics,
                      active: isSelected,
                      hovered: isHovered,
                      focused:
                          _barFocused &&
                          isSelected &&
                          focusMode == BuiFocusMode.fullAccessible,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }

    final tabBar = Listener(
      onPointerSignal: isInteractive ? _handlePointerSignal : null,
      child: Focus(
        focusNode: _barFocusNode,
        canRequestFocus:
            isInteractive && focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) => setState(() => _barFocused = f),
        onKeyEvent: isInteractive ? _handleBarKey : null,
        child: Container(
          height: tabBarHeight,
          width: double.infinity,
          color: theme.tabsBg,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: metrics.spaceX),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: tabButtons,
            ),
          ),
        ),
      ),
    );

    final result = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bodyBox = ColoredBox(
          color: theme.tab.innerSelected,
          child: BuiStitchScope(corners: BuiCorners.all, child: activeContent),
        );

        if (constraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              tabBar,
              Expanded(child: bodyBox),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[tabBar, bodyBox],
        );
      },
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: result,
    );
  }
}

class _BuiSingleTabPainter extends CustomPainter {
  const _BuiSingleTabPainter({
    required this.label,
    required this.icon,
    required this.theme,
    required this.metrics,
    required this.active,
    required this.hovered,
    required this.focused,
  });

  final String label;
  final BuiIconData? icon;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool active;
  final bool hovered;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final topInset = math.max(1.0, (2.0 * metrics.scale).roundToDouble());
    final rad = theme.tab.roundness * metrics.unitDouble;
    final state =
        (active ? BuiWidgetState.selected : BuiWidgetState.none) |
        (hovered && !active ? BuiWidgetState.hovered : BuiWidgetState.none);
    final resolved = BuiWidgetPainter.resolveColors(theme.tab, theme, state);

    // Active tab extends flush to the bottom edge (corners: top only) so it
    // merges seamlessly into the body container below!
    final bottomCut = active ? 0.0 : metrics.px;
    final tabRect = Rect.fromLTRB(
      0,
      topInset,
      size.width,
      size.height - bottomCut,
    );
    final rrect = BuiCorners.toRRect(tabRect, BuiCorners.top, rad);
    canvas.drawRRect(rrect, Paint()..color = resolved.inner);

    if (!active && resolved.outline.a > 0) {
      final innerRect = Rect.fromLTRB(
        tabRect.left + metrics.px,
        tabRect.top + metrics.px,
        tabRect.right - metrics.px,
        tabRect.bottom,
      );
      if (innerRect.width > 0 && innerRect.height > 0) {
        final innerRRect = BuiCorners.toRRect(
          innerRect,
          BuiCorners.top,
          math.max(0.0, rad - metrics.px),
        );
        canvas.drawDRRect(rrect, innerRRect, Paint()..color = resolved.outline);
      }
    }

    final contentRect = Rect.fromLTWH(
      0,
      topInset,
      size.width,
      size.height - topInset,
    );
    final iconSize = metrics.iconSize;
    if (icon != null && label.isEmpty) {
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: contentRect.center,
        size: iconSize,
        themeTextColor: resolved.text,
      );
    } else if (icon != null) {
      final textW = BuiTypography.measureWidth(label, metrics: metrics);
      final gap = 0.25 * metrics.unitDouble;
      final totalW = iconSize + gap + textW;
      final startX = math.max(
        metrics.spaceX,
        contentRect.left + (contentRect.width - totalW) * 0.5,
      );
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(startX + iconSize * 0.5, contentRect.center.dy),
        size: iconSize,
        themeTextColor: resolved.text,
      );
      final textBounds = Rect.fromLTRB(
        startX + iconSize + gap,
        contentRect.top,
        contentRect.right - metrics.spaceX,
        contentRect.bottom,
      );
      BuiTypography.paintText(
        canvas,
        label,
        textBounds,
        metrics: metrics,
        color: resolved.text,
      );
    } else {
      BuiTypography.paintText(
        canvas,
        label,
        contentRect.deflate(metrics.spaceX),
        metrics: metrics,
        color: resolved.text,
        align: TextAlign.center,
      );
    }

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        tabRect.deflate(metrics.px),
        corners: BuiCorners.top,
        radius: rad,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiSingleTabPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.icon != icon ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focused != focused;
}
