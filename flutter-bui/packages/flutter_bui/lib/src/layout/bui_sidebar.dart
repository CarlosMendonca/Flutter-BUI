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
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_panel.dart';
import 'bui_scroll_view.dart';
import 'bui_weight.dart';

/// Descriptor for a category tab in [BuiSidebar] (Blender's `N`-panel).
@immutable
class BuiSidebarTab {
  const BuiSidebarTab({
    required this.label,
    this.content,
    this.panels = const <Widget>[],
    this.tooltip,
  });

  final String label;
  final Widget? content;
  final List<Widget> panels;
  final String? tooltip;
}

/// Blender 3D Viewport `N`-panel sidebar (`panel_category_tabs_draw_all` /
/// `bk_cls_sidebar` in `kit_regions.c`).
///
/// Features:
/// - Collapsible content drawer + vertical `90°`-rotated category tab strip
///   (`Item`, `Tool`, `View`, etc.).
/// - Clicking the currently active category tab toggles [closed] (collapsing the
///   drawer while keeping the vertical category tab strip visible!).
/// - `Ctrl+Wheel` cycles categories.
/// - Pressing `N` when hovered or focused toggles [closed] (unless an inline
///   text editor owns keyboard input).
class BuiSidebar extends StatefulWidget {
  const BuiSidebar({
    super.key,
    this.tabs = const <BuiSidebarTab>[],
    this.panels = const <Widget>[],
    this.current = 0,
    this.onChanged,
    this.closed,
    this.defaultClosed = false,
    this.onClosedChanged,
    this.drawerWidth = 240.0,
    this.body,
    this.enabled = true,
  });

  /// Explicit category tabs (`Item`, `Tool`, `View`, ...). If empty, categories
  /// are grouped automatically from [panels]' `BuiPanel.category`.
  final List<BuiSidebarTab> tabs;

  /// Optional list of [BuiPanel]s automatically grouped by `category` when
  /// [tabs] is omitted.
  final List<Widget> panels;

  final int current;
  final ValueChanged<int>? onChanged;

  /// Controlled closed state when paired with [onClosedChanged], or initial
  /// closed state if [onClosedChanged] is omitted.
  final bool? closed;

  /// Initial closed state when [closed] is omitted.
  final bool defaultClosed;

  final ValueChanged<bool>? onClosedChanged;

  /// Logical width of the open drawer (scaled by `metrics.scale`).
  final double drawerWidth;

  /// Optional body override for the active category.
  final Widget? body;

  final bool enabled;

  @override
  State<BuiSidebar> createState() => _BuiSidebarState();
}

class _BuiSidebarState extends State<BuiSidebar> {
  late int _internalCurrent;
  late bool _internalClosed;

  int _hoveredTab = -1;
  bool _pointerInside = false;
  bool _stripFocused = false;
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiSidebar');

  bool get _isClosedControlled =>
      widget.closed != null && widget.onClosedChanged != null;

  bool get _effectiveClosed =>
      _isClosedControlled ? widget.closed! : _internalClosed;

  List<BuiSidebarTab> _resolveTabs() {
    if (widget.tabs.isNotEmpty) return widget.tabs;
    if (widget.panels.isEmpty) return const <BuiSidebarTab>[];

    final grouped = <String, List<Widget>>{};
    for (final w in widget.panels) {
      final cat =
          (w is BuiPanel && w.category != null && w.category!.isNotEmpty)
          ? w.category!
          : 'Misc';
      grouped.putIfAbsent(cat, () => <Widget>[]).add(w);
    }
    return <BuiSidebarTab>[
      for (final e in grouped.entries)
        BuiSidebarTab(label: e.key, panels: e.value),
    ];
  }

  int _activeIndex(int tabCount) {
    if (tabCount <= 0) return 0;
    final raw = widget.onChanged != null ? widget.current : _internalCurrent;
    return raw.clamp(0, tabCount - 1);
  }

  @override
  void initState() {
    super.initState();
    _internalCurrent = widget.current;
    _internalClosed = widget.closed ?? widget.defaultClosed;
    HardwareKeyboard.instance.addHandler(_handleGlobalKey);
  }

  @override
  void didUpdateWidget(BuiSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current) {
      _internalCurrent = widget.current;
    }
    if (widget.closed != null && widget.closed != oldWidget.closed) {
      _internalClosed = widget.closed!;
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKey);
    _focusNode.dispose();
    super.dispose();
  }

  void _setClosed(bool nextClosed) {
    if (nextClosed == _effectiveClosed) return;
    if (_isClosedControlled) {
      widget.onClosedChanged!(nextClosed);
    } else {
      setState(() => _internalClosed = nextClosed);
      widget.onClosedChanged?.call(nextClosed);
    }
  }

  void _selectCategory(int index, int tabCount) {
    if (tabCount <= 0) return;
    final clamped = index.clamp(0, tabCount - 1);
    if (widget.onChanged == null) {
      setState(() => _internalCurrent = clamped);
    }
    widget.onChanged?.call(clamped);
  }

  void _onTabPressed(int index, int tabCount) {
    final activeIdx = _activeIndex(tabCount);
    if (!_effectiveClosed && index == activeIdx) {
      // Clicking the active category tab collapses the drawer!
      _setClosed(true);
      return;
    }
    if (_effectiveClosed) {
      _setClosed(false);
    }
    if (index != activeIdx) {
      _selectCategory(index, tabCount);
    }
  }

  bool _handleGlobalKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) return false;
    if (!_pointerInside && !_focusNode.hasFocus) return false;
    if (!widget.enabled || !BuiDisabledScope.readEnabled(context)) return false;

    final scope = BuiScope.read(context);
    if (scope.activeInlineEditorCount > 0 || scope.hasOpenPopups) {
      return false;
    }

    final hw = HardwareKeyboard.instance;
    if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) {
      return false;
    }

    if (event.logicalKey == LogicalKeyboardKey.keyN) {
      _setClosed(!_effectiveClosed);
      return true;
    }
    return false;
  }

  KeyEventResult _handleFocusKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final tabs = _resolveTabs();
    if (tabs.isEmpty) return KeyEventResult.ignored;
    final activeIdx = _activeIndex(tabs.length);

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      _selectCategory(activeIdx - 1, tabs.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _selectCategory(activeIdx + 1, tabs.length);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      _setClosed(!_effectiveClosed);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handlePointerSignal(
    PointerSignalEvent event, {
    required bool overTabStrip,
    required int tabCount,
  }) {
    if (event is! PointerScrollEvent ||
        tabCount < 2 ||
        event.scrollDelta.dy == 0) {
      return;
    }
    final scope = BuiScope.read(context);
    if (!overTabStrip && scope.hoverRegistry.current != null) {
      return;
    }
    final hw = HardwareKeyboard.instance;
    if (!hw.isControlPressed && !hw.isMetaPressed) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final active = _activeIndex(tabCount);
      final step = event.scrollDelta.dy > 0 ? 1 : -1;
      final next = (active + step + tabCount) % tabCount;
      _selectCategory(next, tabCount);
    });
  }

  Widget _buildActiveDrawerContent(
    BuiSidebarTab? activeTab,
    BuiMetrics metrics,
  ) {
    if (widget.body != null) {
      return widget.body!;
    }
    if (activeTab == null) {
      return const SizedBox.shrink();
    }
    if (activeTab.content != null) {
      return activeTab.content!;
    }
    if (activeTab.panels.isNotEmpty) {
      final marginX = (0.4 * metrics.unit).roundToDouble();
      final marginY = (0.2 * metrics.unit).roundToDouble();
      return BuiScrollView(
        padding: EdgeInsets.symmetric(horizontal: marginX, vertical: marginY),
        child: BuiPanelGroup(spacing: marginY, children: activeTab.panels),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;

    final tabs = _resolveTabs();
    final tabCount = tabs.length;
    final activeIdx = _activeIndex(tabCount);
    final isClosed = _effectiveClosed;
    final activeTab = tabCount > 0 ? tabs[activeIdx] : null;

    final stripWidth = metrics.unitDouble;
    final padText = (6.0 * metrics.scale).roundToDouble() + 2.0 * metrics.px;
    final betweenPad = (4.0 * metrics.scale).roundToDouble();

    final tabItems = <Widget>[SizedBox(height: betweenPad)];
    for (var i = 0; i < tabCount; i++) {
      final tab = tabs[i];
      final textW = BuiTypography.measureWidth(tab.label, metrics: metrics);
      final tabH = (textW + 2.0 * padText).roundToDouble();
      final isTabActive = !isClosed && i == activeIdx;
      final isHovered = i == _hoveredTab;

      if (i > 0) {
        tabItems.add(SizedBox(height: betweenPad));
      }

      tabItems.add(
        Semantics(
          button: true,
          selected: isTabActive,
          expanded: !isClosed && i == activeIdx,
          enabled: isInteractive,
          label: tab.label,
          tooltip: tab.tooltip,
          onTap: isInteractive ? () => _onTabPressed(i, tabCount) : null,
          child: MouseRegion(
            cursor: SystemMouseCursors.basic,
            onEnter: isInteractive
                ? (_) => setState(() => _hoveredTab = i)
                : null,
            onExit: isInteractive
                ? (_) {
                    if (_hoveredTab == i) {
                      setState(() => _hoveredTab = -1);
                    }
                  }
                : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: isInteractive
                  ? (_) => _onTabPressed(i, tabCount)
                  : null,
              child: CustomPaint(
                size: Size(stripWidth, tabH),
                painter: _BuiSidebarCategoryTabPainter(
                  label: tab.label,
                  theme: theme,
                  metrics: metrics,
                  active: isTabActive,
                  hovered: isHovered,
                  focused:
                      _stripFocused &&
                      i == activeIdx &&
                      focusMode == BuiFocusMode.fullAccessible,
                  sidebarClosed: isClosed,
                  padText: padText,
                ),
              ),
            ),
          ),
        ),
      );
    }
    tabItems.add(SizedBox(height: betweenPad));

    final categoryStrip = Listener(
      onPointerSignal: isInteractive
          ? (PointerSignalEvent ev) =>
                _handlePointerSignal(ev, overTabStrip: true, tabCount: tabCount)
          : null,
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus:
            isInteractive && focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) => setState(() => _stripFocused = f),
        onKeyEvent: isInteractive ? _handleFocusKey : null,
        child: Container(
          width: stripWidth,
          color: theme.tabsBg,
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(mainAxisSize: MainAxisSize.min, children: tabItems),
          ),
        ),
      ),
    );

    final effectiveDrawerWidth = (widget.drawerWidth * metrics.scale)
        .roundToDouble();

    final rowChildren = <Widget>[
      if (!isClosed)
        Flexible(
          fit: FlexFit.loose,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: effectiveDrawerWidth),
            child: SizedBox(
              width: effectiveDrawerWidth,
              child: Listener(
                onPointerSignal: isInteractive
                    ? (PointerSignalEvent ev) => _handlePointerSignal(
                        ev,
                        overTabStrip: false,
                        tabCount: tabCount,
                      )
                    : null,
                child: ColoredBox(
                  color: theme.regionBg,
                  child: BuiStitchScope(
                    corners: BuiCorners.all,
                    child: _buildActiveDrawerContent(activeTab, metrics),
                  ),
                ),
              ),
            ),
          ),
        ),
      if (tabCount > 0) categoryStrip,
    ];

    final content = MouseRegion(
      onEnter: (_) => _pointerInside = true,
      onExit: (_) => _pointerInside = false,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final r = Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowChildren,
          );
          if (constraints.hasBoundedHeight) {
            return r;
          }
          return IntrinsicHeight(child: r);
        },
      ),
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: content,
    );
  }
}

class _BuiSidebarCategoryTabPainter extends CustomPainter {
  const _BuiSidebarCategoryTabPainter({
    required this.label,
    required this.theme,
    required this.metrics,
    required this.active,
    required this.hovered,
    required this.focused,
    required this.sidebarClosed,
    required this.padText,
  });

  final String label;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool active;
  final bool hovered;
  final bool focused;
  final bool sidebarClosed;
  final double padText;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final px = metrics.px;
    final rad = theme.tab.roundness * metrics.unitDouble;
    final rightInset = math.max(2.0, (3.0 * metrics.scale).roundToDouble());
    final tabRect = Rect.fromLTRB(0, 0, size.width - rightInset, size.height);
    if (tabRect.width <= 0) return;

    final state =
        (active ? BuiWidgetState.selected : BuiWidgetState.none) |
        (hovered && !active ? BuiWidgetState.hovered : BuiWidgetState.none);
    final resolved = BuiWidgetPainter.resolveColors(theme.tab, theme, state);
    final corners = sidebarClosed ? BuiCorners.all : BuiCorners.right;

    final outerRRect = BuiCorners.toRRect(tabRect, corners, rad);
    canvas.drawRRect(outerRRect, Paint()..color = resolved.inner);

    if (resolved.outline.a > 0) {
      final innerRect = Rect.fromLTRB(
        sidebarClosed ? tabRect.left + px : tabRect.left,
        tabRect.top + px,
        tabRect.right - px,
        tabRect.bottom - px,
      );
      if (innerRect.width > 0 && innerRect.height > 0) {
        final innerRRect = BuiCorners.toRRect(
          innerRect,
          corners,
          math.max(0.0, rad - px),
        );
        canvas.drawDRRect(
          outerRRect,
          innerRRect,
          Paint()..color = resolved.outline,
        );
      }
    }

    // Disguise left seam when open & active so tab merges into the regionBg drawer!
    if (active && !sidebarClosed) {
      canvas.drawRect(
        Rect.fromLTWH(0, px, px * 2, math.max(0.0, size.height - px * 2)),
        Paint()..color = resolved.inner,
      );
    }

    // Rotate 90° clockwise (`math.pi / 2`) so category text reads top-to-bottom
    // just like Blender's `panel_category_tabs_draw_all`.
    canvas.save();
    canvas.translate(tabRect.width * 0.5, size.height * 0.5);
    canvas.rotate(math.pi * 0.5);
    final rotatedBounds = Rect.fromCenter(
      center: Offset.zero,
      width: math.max(0.0, size.height - padText),
      height: tabRect.width,
    );
    BuiTypography.paintText(
      canvas,
      label,
      rotatedBounds,
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.center,
      shadow: true,
    );
    canvas.restore();

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        tabRect.deflate(px),
        corners: corners,
        radius: rad,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiSidebarCategoryTabPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.focused != focused ||
      oldDelegate.sidebarClosed != sidebarClosed ||
      oldDelegate.padText != padText;
}
