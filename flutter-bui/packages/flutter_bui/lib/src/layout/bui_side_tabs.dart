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
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import 'bui_weight.dart';

/// Descriptor for a single vertical icon tab in [BuiSideTabs] (Blender's
/// Properties Editor navigation column).
@immutable
class BuiSideTab {
  const BuiSideTab({required this.icon, required this.tooltip, this.content});

  final Object icon;
  final String tooltip;
  final Widget? content;
}

/// Blender Properties Editor vertical left icon navigation column
/// (`PROPERTIES_PT_navigation_bar` / `bk_cls_sidetabs` in `kit_widgets.c`).
///
/// - `null` entries in [tabs] render compact group gaps between pill groups.
/// - The active icon tab (`theme.tab.innerSelected` == `theme.regionBg`) rounds
///   its left corners and extends flush to the right edge of the `theme.tabsBg`
///   rail so it connects seamlessly into the right-hand content area.
/// - `Ctrl+Wheel` cycles non-null tabs.
class BuiSideTabs extends StatefulWidget {
  const BuiSideTabs({
    super.key,
    required this.tabs,
    this.current = 0,
    this.onChanged,
    this.body,
    this.enabled = true,
  });

  final List<BuiSideTab?> tabs;
  final int current;
  final ValueChanged<int>? onChanged;
  final Widget? body;
  final bool enabled;

  @override
  State<BuiSideTabs> createState() => _BuiSideTabsState();
}

class _BuiSideTabsState extends State<BuiSideTabs> {
  late int _internalCurrent;
  int _hoveredIndex = -1;
  bool _railFocused = false;
  final FocusNode _railFocusNode = FocusNode(debugLabel: 'BuiSideTabsRail');
  final Map<int, GlobalKey> _tabKeys = <int, GlobalKey>{};

  List<int> get _nonNullIndices => <int>[
    for (var i = 0; i < widget.tabs.length; i++)
      if (widget.tabs[i] != null) i,
  ];

  int get _activeIndex {
    final valid = _nonNullIndices;
    if (valid.isEmpty) return -1;
    final requested = widget.onChanged != null
        ? widget.current
        : _internalCurrent;
    if (requested >= 0 &&
        requested < widget.tabs.length &&
        widget.tabs[requested] != null) {
      return requested;
    }
    // Snap to closest non-null tab index.
    var best = valid.first;
    var bestDist = (best - requested).abs();
    for (final idx in valid) {
      final d = (idx - requested).abs();
      if (d < bestDist) {
        best = idx;
        bestDist = d;
      }
    }
    return best;
  }

  @override
  void initState() {
    super.initState();
    _internalCurrent = widget.current;
  }

  @override
  void didUpdateWidget(BuiSideTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current) {
      _internalCurrent = widget.current;
    }
  }

  @override
  void dispose() {
    _railFocusNode.dispose();
    super.dispose();
  }

  void _selectIndex(int index) {
    if (index < 0 ||
        index >= widget.tabs.length ||
        widget.tabs[index] == null) {
      return;
    }
    if (index == _activeIndex) return;
    BuiScope.read(context).cancelTooltip(this);
    if (widget.onChanged == null) {
      setState(() => _internalCurrent = index);
    }
    widget.onChanged?.call(index);
  }

  void _stepNonNull(int delta) {
    final valid = _nonNullIndices;
    if (valid.length < 2) return;
    final curPos = valid.indexOf(_activeIndex);
    final nextPos = (curPos + delta).clamp(0, valid.length - 1);
    _selectIndex(valid[nextPos]);
  }

  void _handlePointerSignal(
    PointerSignalEvent event, {
    required bool overRail,
  }) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final scope = BuiScope.read(context);
    if (!overRail && scope.hoverRegistry.current != null) {
      return;
    }
    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;
    if (!ctrlHeld) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final step = event.scrollDelta.dy > 0 ? 1 : -1;
      _stepNonNull(step);
    });
  }

  KeyEventResult _handleRailKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      _stepNonNull(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _stepNonNull(1);
      return KeyEventResult.handled;
    }
    final valid = _nonNullIndices;
    if (valid.isNotEmpty && key == LogicalKeyboardKey.home) {
      _selectIndex(valid.first);
      return KeyEventResult.handled;
    }
    if (valid.isNotEmpty && key == LogicalKeyboardKey.end) {
      _selectIndex(valid.last);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _scheduleTabTooltip(int index) {
    final tab = (index >= 0 && index < widget.tabs.length)
        ? widget.tabs[index]
        : null;
    if (tab == null || tab.tooltip.isEmpty) return;
    final ro = _tabKeys[index]?.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;
    BuiScope.read(context).scheduleTooltip(
      owner: this,
      anchorGlobalRect: ro.localToGlobal(Offset.zero) & ro.size,
      text: tab.tooltip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;

    final railWidth = (1.4 * metrics.unit).roundToDouble();
    final tabHeight = (1.4 * metrics.unit).roundToDouble();
    final groupGap = (0.4 * metrics.unit).roundToDouble();

    final activeIdx = _activeIndex;
    final activeTab = activeIdx >= 0 ? widget.tabs[activeIdx] : null;
    final activeContent =
        widget.body ?? activeTab?.content ?? const SizedBox.shrink();

    for (final k
        in _tabKeys.keys.where((int k) => k >= widget.tabs.length).toList()) {
      _tabKeys.remove(k);
    }

    final railItems = <Widget>[SizedBox(height: groupGap * 0.75)];
    var prevWasTab = false;

    for (var i = 0; i < widget.tabs.length; i++) {
      final entry = widget.tabs[i];
      if (entry == null) {
        if (prevWasTab) {
          railItems.add(SizedBox(height: groupGap));
          prevWasTab = false;
        }
        continue;
      }

      final isGroupFirst = !prevWasTab;
      final isGroupLast =
          (i + 1 >= widget.tabs.length) || (widget.tabs[i + 1] == null);
      prevWasTab = true;

      final isSelected = i == activeIdx;
      final isHovered = i == _hoveredIndex;
      final resolvedIcon = resolveBuiIcon(entry.icon);
      final tabKey = _tabKeys.putIfAbsent(i, GlobalKey.new);

      railItems.add(
        Semantics(
          key: tabKey,
          button: true,
          selected: isSelected,
          enabled: isInteractive,
          label: entry.tooltip,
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
                    size: Size(railWidth, tabHeight),
                    painter: _BuiSideTabItemPainter(
                      icon: resolvedIcon,
                      theme: theme,
                      metrics: metrics,
                      active: isSelected,
                      hovered: isHovered,
                      focused:
                          _railFocused &&
                          isSelected &&
                          focusMode == BuiFocusMode.fullAccessible,
                      isGroupFirst: isGroupFirst,
                      isGroupLast: isGroupLast,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }
    railItems.add(SizedBox(height: groupGap * 0.75));

    final rail = Listener(
      onPointerSignal: isInteractive
          ? (PointerSignalEvent ev) => _handlePointerSignal(ev, overRail: true)
          : null,
      child: Focus(
        focusNode: _railFocusNode,
        canRequestFocus:
            isInteractive && focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) => setState(() => _railFocused = f),
        onKeyEvent: isInteractive ? _handleRailKey : null,
        child: Container(
          width: railWidth,
          color: theme.tabsBg,
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(mainAxisSize: MainAxisSize.min, children: railItems),
          ),
        ),
      ),
    );

    final bodyPane = Expanded(
      child: Listener(
        onPointerSignal: isInteractive
            ? (PointerSignalEvent ev) =>
                  _handlePointerSignal(ev, overRail: false)
            : null,
        child: ColoredBox(
          color: theme.regionBg,
          child: BuiStitchScope(corners: BuiCorners.all, child: activeContent),
        ),
      ),
    );

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[rail, bodyPane],
    );

    final sized = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.hasBoundedHeight) {
          return row;
        }
        return IntrinsicHeight(child: row);
      },
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: sized,
    );
  }
}

class _BuiSideTabItemPainter extends CustomPainter {
  const _BuiSideTabItemPainter({
    required this.icon,
    required this.theme,
    required this.metrics,
    required this.active,
    required this.hovered,
    required this.focused,
    required this.isGroupFirst,
    required this.isGroupLast,
  });

  final BuiIconData? icon;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool active;
  final bool hovered;
  final bool focused;
  final bool isGroupFirst;
  final bool isGroupLast;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final px = metrics.px;
    final rad = theme.tab.roundness * metrics.unitDouble;
    final groupCorners =
        (isGroupFirst ? BuiCorners.top : BuiCorners.none) |
        (isGroupLast ? BuiCorners.bottom : BuiCorners.none);

    // 1. Group pill backdrop (`kit_widgets.c` `sidetabs_draw`)
    final pillRect = Rect.fromLTRB(
      px * 2,
      0,
      size.width - px,
      size.height - px,
    );
    if (pillRect.width > 0 && pillRect.height > 0) {
      canvas.drawRRect(
        BuiCorners.toRRect(pillRect, groupCorners, rad),
        Paint()..color = theme.tab.inner,
      );
      if (isGroupLast && theme.emboss.a > 0) {
        canvas.drawRect(
          Rect.fromLTWH(pillRect.left, pillRect.bottom, pillRect.width, px),
          Paint()..color = theme.emboss,
        );
      }
    }

    // 2. Active tab (`theme.regionBg` / `theme.tab.innerSelected`) bridges
    // right-hand edge seamlessly into the content area!
    if (active) {
      final activeRect = Rect.fromLTRB(px * 2, 0, size.width, size.height - px);
      canvas.drawRRect(
        BuiCorners.toRRect(activeRect, BuiCorners.left, rad),
        Paint()..color = theme.regionBg,
      );
    } else if (hovered) {
      final hovColors = BuiWidgetPainter.resolveColors(
        theme.tab,
        theme,
        BuiWidgetState.hovered,
      );
      canvas.drawRRect(
        BuiCorners.toRRect(pillRect, BuiCorners.all, rad),
        Paint()..color = hovColors.inner,
      );
    }

    // 3. Icon centered in the button
    if (icon != null) {
      final center = Offset(size.width * 0.5, (size.height - px) * 0.5);
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: center,
        size: metrics.iconSize,
        themeTextColor: active ? theme.tab.textSelected : theme.text,
        opacity: active || hovered ? 1.0 : 0.85,
      );
    }

    // 4. Accessibility focus ring
    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        pillRect.deflate(px),
        corners: active ? BuiCorners.left : BuiCorners.all,
        radius: rad,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiSideTabItemPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focused != focused ||
      oldDelegate.isGroupFirst != isGroupFirst ||
      oldDelegate.isGroupLast != isGroupLast;
}
