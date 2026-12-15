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
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../search/bui_string_search.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_view_scrollbar.dart';

/// Blender `UIList` (`template_list` / `kit_views.c` `bk_cls_list`).
///
/// Renders a recessed `theme.box` list of `theme.listItem` rows with:
/// - Leading Blender icons (with automatic Outliner category tints) & trailing labels
/// - View2D proximity-expanding right scrollbar (`5px` idle -> `9px` hover)
/// - Double-click or `F2` inline `EditableText` rename (`Enter` commits, `Esc` cancels)
/// - Expandable bottom filter/sort bar (`+` / filter toggle, live fuzzy search,
///   `SORTALPHA` A–Z sort, and invert sort order)
/// - Centered `2×4` grip-dot vertical drag handle dynamically resizing visible [rows]
/// - Full keyboard (`Up`, `Down`, `Home`, `End`, `F2`) & screen-reader [Semantics].
class BuiListView extends StatefulWidget {
  const BuiListView({
    super.key,
    required this.items,
    this.selectedIndex = -1,
    this.onSelected,
    this.onRename,
    this.icons,
    this.trailingLabels,
    this.rows = 5.0,
    this.filterable = true,
    this.sortable = true,
    this.resizable = true,
    this.enabled = true,
    this.semanticLabel,
  });

  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final void Function(int index, String newName)? onRename;
  final List<Object?>? icons;
  final List<String?>? trailingLabels;
  final double rows;
  final bool filterable;
  final bool sortable;
  final bool resizable;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<BuiListView> createState() => _BuiListViewState();
}

class _BuiListViewState extends State<BuiListView> {
  final FocusNode _listFocusNode = FocusNode(debugLabel: 'BuiListView');
  final TextEditingController _filterController = TextEditingController();
  late final FocusNode _filterFocusNode;

  double _scrollOffset = 0.0;
  double? _customRows;
  double _resizeStartRows = 5.0;
  double _resizeStartGlobalY = 0.0;
  bool _resizingGrip = false;
  bool _gripHovered = false;

  int _hoveredVisibleRow = -1;
  bool _listFocused = false;

  // Inline rename state (tracks original item index in widget.items)
  int? _renamingItemIndex;

  // Filter & sort bar state
  bool _filterExpanded = false;
  bool _filterToggleHovered = false;
  bool _filterFieldFocused = false;
  bool _sortAlpha = false;
  bool _invertSort = false;
  bool _sortAlphaHovered = false;
  bool _invertSortHovered = false;

  // Double-click detection on rows
  int? _lastClickedItemIndex;
  DateTime? _lastClickTime;

  BuiScopeController? _filterInlineScope;

  double get _effectiveRows => (_customRows ?? widget.rows).clamp(1.5, 30.0);

  @override
  void initState() {
    super.initState();
    _listFocusNode.addListener(_onListFocusChanged);
    _filterFocusNode = FocusNode(
      debugLabel: 'BuiListViewFilter',
      onKeyEvent: _handleFilterKeyEvent,
    )..addListener(_onFilterFocusChanged);
    _filterController.addListener(_onFilterTextChanged);
  }

  @override
  void didUpdateWidget(BuiListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rows != oldWidget.rows && !_resizingGrip) {
      _customRows = null;
    }
    if (_renamingItemIndex != null &&
        (_renamingItemIndex! < 0 ||
            _renamingItemIndex! >= widget.items.length ||
            !widget.enabled)) {
      _renamingItemIndex = null;
    }
  }

  @override
  void dispose() {
    if (_filterFieldFocused) {
      _filterInlineScope?.endInlineEdit();
    }
    _filterController.removeListener(_onFilterTextChanged);
    _filterController.dispose();
    _filterFocusNode.removeListener(_onFilterFocusChanged);
    _filterFocusNode.dispose();
    _listFocusNode.removeListener(_onListFocusChanged);
    _listFocusNode.dispose();
    super.dispose();
  }

  void _onListFocusChanged() {
    if (mounted) {
      setState(() => _listFocused = _listFocusNode.hasFocus);
    }
  }

  void _onFilterFocusChanged() {
    final hasFocus = _filterFocusNode.hasFocus;
    if (hasFocus == _filterFieldFocused) return;
    _filterFieldFocused = hasFocus;
    final scope = BuiScope.read(context);
    if (hasFocus) {
      _filterInlineScope = scope;
      scope.beginInlineEdit();
    } else {
      _filterInlineScope?.endInlineEdit();
      _filterInlineScope = null;
    }
    if (mounted) setState(() {});
  }

  void _onFilterTextChanged() {
    if (mounted) {
      setState(() {
        _scrollOffset = 0.0;
      });
    }
  }

  KeyEventResult _handleFilterKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (_filterController.text.isNotEmpty) {
        _filterController.clear();
      } else {
        _filterFocusNode.unfocus();
        _listFocusNode.requestFocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Computes visible item indices after applying live filter, A–Z sort, and invert.
  List<int> _computeVisibleIndices() {
    final total = widget.items.length;
    if (total == 0) return const <int>[];

    final query = (_filterExpanded && widget.filterable)
        ? _filterController.text.trim()
        : '';
    List<int> indices;

    if (query.isEmpty) {
      indices = List<int>.generate(total, (int i) => i);
    } else {
      final searcher = BuiStringSearch<int>(
        heuristic: BuiSearchWordsHeuristic.all,
      );
      for (var i = 0; i < total; i++) {
        searcher.add(widget.items[i], i);
      }
      final fuzzyMatches = searcher.query(query);
      final seen = Set<int>.of(fuzzyMatches);
      final lowerQuery = query.toLowerCase();
      final combined = List<int>.of(fuzzyMatches);
      for (var i = 0; i < total; i++) {
        if (!seen.contains(i) &&
            widget.items[i].toLowerCase().contains(lowerQuery)) {
          combined.add(i);
        }
      }
      // Preserve natural order unless sorting is enabled, or keep relevance when not sorted:
      // In Blender UIList, filtering keeps original list order unless sortAlpha is active.
      combined.sort();
      indices = combined;
    }

    if (widget.sortable && _sortAlpha) {
      indices = List<int>.of(indices)
        ..sort((int a, int b) {
          final cmp = widget.items[a].toLowerCase().compareTo(
            widget.items[b].toLowerCase(),
          );
          return cmp != 0 ? cmp : a.compareTo(b);
        });
    }

    if ((widget.sortable || widget.filterable) && _invertSort) {
      indices = indices.reversed.toList(growable: false);
    }

    return indices;
  }

  void _selectOriginalIndex(
    int origIndex,
    List<int> visibleIndices,
    BuiMetrics metrics,
  ) {
    if (!widget.enabled || origIndex < 0 || origIndex >= widget.items.length) {
      return;
    }
    if (origIndex != widget.selectedIndex) {
      widget.onSelected?.call(origIndex);
    }
    _scrollItemIntoView(origIndex, visibleIndices, metrics);
  }

  void _scrollItemIntoView(
    int origIndex,
    List<int> visibleIndices,
    BuiMetrics metrics,
  ) {
    final visRow = visibleIndices.indexOf(origIndex);
    if (visRow < 0) return;
    final rowH = metrics.unitDouble;
    final viewportH = _effectiveRows * rowH;
    final rowTop = visRow * rowH;
    final rowBottom = rowTop + rowH;
    var nextScroll = _scrollOffset;
    if (rowTop < nextScroll) {
      nextScroll = rowTop;
    } else if (rowBottom > nextScroll + viewportH) {
      nextScroll = rowBottom - viewportH;
    }
    final maxScroll = math.max(0.0, visibleIndices.length * rowH - viewportH);
    nextScroll = nextScroll.clamp(0.0, maxScroll);
    if (nextScroll != _scrollOffset) {
      setState(() => _scrollOffset = nextScroll);
    }
  }

  void _beginRename(int origIndex) {
    if (!widget.enabled ||
        widget.onRename == null ||
        origIndex < 0 ||
        origIndex >= widget.items.length) {
      return;
    }
    setState(() => _renamingItemIndex = origIndex);
  }

  void _commitRename(int origIndex, String rawNewName) {
    final trimmed = rawNewName.trim();
    setState(() => _renamingItemIndex = null);
    _listFocusNode.requestFocus();
    if (!widget.enabled ||
        widget.onRename == null ||
        trimmed.isEmpty ||
        origIndex < 0 ||
        origIndex >= widget.items.length) {
      return;
    }
    final oldName = widget.items[origIndex];
    if (trimmed == oldName) return;

    final renameCb = widget.onRename!;
    renameCb(origIndex, trimmed);
    BuiScope.read(context).undoStack.recordChange<String>(
      label: 'Rename List Item',
      before: oldName,
      after: trimmed,
      apply: (String val) => renameCb(origIndex, val),
    );
  }

  KeyEventResult _handleListKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || _renamingItemIndex != null) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final metrics = BuiScope.read(context).metrics;
    final visible = _computeVisibleIndices();
    if (visible.isEmpty) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final currentVisIdx = visible.indexOf(widget.selectedIndex);

    if (key == LogicalKeyboardKey.arrowUp) {
      final nextVis = currentVisIdx > 0 ? currentVisIdx - 1 : 0;
      _selectOriginalIndex(visible[nextVis], visible, metrics);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      final nextVis = currentVisIdx >= 0
          ? math.min(visible.length - 1, currentVisIdx + 1)
          : 0;
      _selectOriginalIndex(visible[nextVis], visible, metrics);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      _selectOriginalIndex(visible.first, visible, metrics);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      _selectOriginalIndex(visible.last, visible, metrics);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.f2 &&
        event is KeyDownEvent &&
        widget.selectedIndex >= 0 &&
        widget.onRename != null) {
      _scrollItemIntoView(widget.selectedIndex, visible, metrics);
      _beginRename(widget.selectedIndex);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _handlePointerSignal(
    PointerSignalEvent event,
    List<int> visible,
    BuiMetrics metrics,
  ) {
    if (!widget.enabled || event is! PointerScrollEvent) return;
    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;

    if (ctrlHeld && visible.isNotEmpty && event.scrollDelta.dy != 0) {
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        final curVis = visible.indexOf(widget.selectedIndex);
        final delta = event.scrollDelta.dy > 0 ? 1 : -1;
        final nextVis = curVis >= 0
            ? (curVis + delta).clamp(0, visible.length - 1)
            : 0;
        _selectOriginalIndex(visible[nextVis], visible, metrics);
      });
      return;
    }

    final rowH = metrics.unitDouble;
    final viewportH = _effectiveRows * rowH;
    final maxScroll = math.max(0.0, visible.length * rowH - viewportH);
    if (maxScroll <= 0.0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final next = (_scrollOffset + event.scrollDelta.dy).clamp(0.0, maxScroll);
      if (next != _scrollOffset && mounted) {
        setState(() => _scrollOffset = next);
      }
    });
  }

  void _handleRowTapDown(
    Offset localPos,
    List<int> visible,
    BuiMetrics metrics,
    double pad,
  ) {
    if (!widget.enabled || _renamingItemIndex != null) return;
    _listFocusNode.requestFocus();

    final rowH = metrics.unitDouble;
    final yInContent = localPos.dy - pad + _scrollOffset;
    if (yInContent < 0) return;
    final visRow = (yInContent / rowH).floor();
    if (visRow < 0 || visRow >= visible.length) return;

    final origIdx = visible[visRow];
    final now = DateTime.now();
    final isDoubleClick =
        _lastClickedItemIndex == origIdx &&
        _lastClickTime != null &&
        now.difference(_lastClickTime!) <= const Duration(milliseconds: 350);

    _lastClickedItemIndex = origIdx;
    _lastClickTime = now;

    _selectOriginalIndex(origIdx, visible, metrics);
    if (isDoubleClick && widget.onRename != null) {
      _beginRename(origIdx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final stitchCorners = BuiStitchScope.cornersOf(context);

    final visibleIndices = _computeVisibleIndices();
    final rowH = metrics.unitDouble;
    final pad = (0.15 * metrics.unit).roundToDouble();
    final viewportH = (_effectiveRows * rowH).roundToDouble();
    final boxHeight = viewportH + pad * 2.0;
    final contentH = visibleIndices.length * rowH;
    final maxScroll = math.max(0.0, contentH - viewportH);
    final clampedScroll = _scrollOffset.clamp(0.0, maxScroll);
    final hasScrollbar = contentH > viewportH + 0.5;
    final rightGutter = hasScrollbar
        ? BuiViewScrollbar.reservedGutter(metrics)
        : 0.0;

    final showBottomStrip =
        widget.filterable || widget.sortable || widget.resizable;

    return Semantics(
      container: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'UI List',
      child: Focus(
        focusNode: _listFocusNode,
        canRequestFocus:
            widget.enabled && focusMode == BuiFocusMode.fullAccessible,
        onKeyEvent: _handleListKeyEvent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: boxHeight,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final width = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : 10.0 * metrics.unit;
                  final rowWidth = math.max(
                    0.0,
                    width - pad * 2.0 - rightGutter,
                  );

                  final renameVisRow = _renamingItemIndex != null
                      ? visibleIndices.indexOf(_renamingItemIndex!)
                      : -1;

                  return Listener(
                    onPointerSignal: (PointerSignalEvent ev) =>
                        _handlePointerSignal(ev, visibleIndices, metrics),
                    onPointerDown: (PointerDownEvent ev) {
                      if (ev.buttons != kPrimaryMouseButton) return;
                      if (hasScrollbar &&
                          ev.localPosition.dx >=
                              width - BuiViewScrollbar.hitZoneWidth(metrics)) {
                        return;
                      }
                      _handleRowTapDown(
                        ev.localPosition,
                        visibleIndices,
                        metrics,
                        pad,
                      );
                    },
                    child: MouseRegion(
                      onHover: (PointerHoverEvent ev) {
                        if (!widget.enabled) return;
                        final y = ev.localPosition.dy - pad + clampedScroll;
                        final hot =
                            (y >= 0 &&
                                ev.localPosition.dy >= pad &&
                                ev.localPosition.dy <= boxHeight - pad)
                            ? (y / rowH).floor()
                            : -1;
                        final validHot =
                            (hot >= 0 && hot < visibleIndices.length)
                            ? hot
                            : -1;
                        if (validHot != _hoveredVisibleRow) {
                          setState(() => _hoveredVisibleRow = validHot);
                        }
                      },
                      onExit: (PointerExitEvent _) {
                        if (_hoveredVisibleRow != -1) {
                          setState(() => _hoveredVisibleRow = -1);
                        }
                      },
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: <Widget>[
                          Positioned.fill(
                            child: ListenableBuilder(
                              listenable: BuiIconCache.instance,
                              builder: (BuildContext context, _) {
                                return CustomPaint(
                                  painter: _BuiListBoxPainter(
                                    theme: theme,
                                    metrics: metrics,
                                    items: widget.items,
                                    icons: widget.icons,
                                    trailingLabels: widget.trailingLabels,
                                    visibleIndices: visibleIndices,
                                    selectedIndex: widget.selectedIndex,
                                    hoveredVisRow: _hoveredVisibleRow,
                                    renamingItemIndex: _renamingItemIndex,
                                    scrollOffset: clampedScroll,
                                    pad: pad,
                                    rightGutter: rightGutter,
                                    enabled: widget.enabled,
                                    corners: stitchCorners,
                                    showFocusRing:
                                        _listFocused &&
                                        focusMode ==
                                            BuiFocusMode.fullAccessible,
                                  ),
                                );
                              },
                            ),
                          ),
                          // Per-row Semantics overlays for screen-reader accessibility
                          ..._buildRowSemantics(
                            visibleIndices: visibleIndices,
                            clampedScroll: clampedScroll,
                            viewportH: viewportH,
                            pad: pad,
                            rowWidth: rowWidth,
                            rowH: rowH,
                            metrics: metrics,
                          ),
                          if (renameVisRow >= 0)
                            Positioned(
                              left: pad,
                              top: pad + renameVisRow * rowH - clampedScroll,
                              width: rowWidth,
                              height: rowH,
                              child: BuiInlineRenameField(
                                initialText: widget.items[_renamingItemIndex!],
                                onCommit: (String next) =>
                                    _commitRename(_renamingItemIndex!, next),
                                onCancel: () {
                                  setState(() => _renamingItemIndex = null);
                                  _listFocusNode.requestFocus();
                                },
                              ),
                            ),
                          BuiViewScrollbar(
                            scrollOffset: clampedScroll,
                            viewportExtent: viewportH,
                            contentExtent: contentH,
                            topInset: pad,
                            bottomInset: pad,
                            onScrollChanged: (double next) {
                              setState(() => _scrollOffset = next);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_filterExpanded && (widget.filterable || widget.sortable))
              Padding(
                padding: EdgeInsets.only(top: metrics.spaceY),
                child: _buildFilterToolbar(theme, metrics),
              ),
            if (showBottomStrip) _buildBottomGripBar(theme, metrics),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildRowSemantics({
    required List<int> visibleIndices,
    required double clampedScroll,
    required double viewportH,
    required double pad,
    required double rowWidth,
    required double rowH,
    required BuiMetrics metrics,
  }) {
    if (visibleIndices.isEmpty || rowWidth <= 0) return const <Widget>[];
    final firstVis = math.max(0, (clampedScroll / rowH).floor());
    final lastVis = math.min(
      visibleIndices.length - 1,
      ((clampedScroll + viewportH) / rowH).ceil(),
    );
    final nodes = <Widget>[];
    for (var vis = firstVis; vis <= lastVis; vis++) {
      final origIdx = visibleIndices[vis];
      if (origIdx == _renamingItemIndex) continue;
      final top = pad + vis * rowH - clampedScroll;
      final label = widget.items[origIdx];
      final trailing =
          (widget.trailingLabels != null &&
              origIdx < widget.trailingLabels!.length)
          ? widget.trailingLabels![origIdx]
          : null;
      final fullLabel = (trailing != null && trailing.isNotEmpty)
          ? '$label, $trailing'
          : label;
      final actions = <CustomSemanticsAction, VoidCallback>{
        if (widget.enabled && widget.onRename != null)
          const CustomSemanticsAction(label: 'Rename'): () =>
              _beginRename(origIdx),
      };

      nodes.add(
        Positioned(
          left: pad,
          top: top,
          width: rowWidth,
          height: rowH,
          child: Semantics(
            button: true,
            selected: origIdx == widget.selectedIndex,
            enabled: widget.enabled,
            label: fullLabel,
            onTap: widget.enabled
                ? () => _selectOriginalIndex(origIdx, visibleIndices, metrics)
                : null,
            customSemanticsActions: actions,
            child: const SizedBox.expand(),
          ),
        ),
      );
    }
    return nodes;
  }

  Widget _buildFilterToolbar(BuiThemeData theme, BuiMetrics metrics) {
    final h = metrics.unitDouble;
    final textStyle = BuiTypography.style(
      metrics: metrics,
      color: _filterFieldFocused
          ? theme.textfield.textSelected
          : theme.textfield.text,
    );
    final sortBtnCount =
        (widget.sortable ? 1 : 0) +
        ((widget.sortable || widget.filterable) ? 1 : 0);

    return SizedBox(
      height: h,
      child: Row(
        children: <Widget>[
          if (widget.filterable)
            Expanded(
              child: CustomPaint(
                painter: _BuiFilterSearchBoxPainter(
                  theme: theme,
                  metrics: metrics,
                  focused: _filterFieldFocused,
                  enabled: widget.enabled,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(width: metrics.padX * 0.6),
                    BuiIcon(
                      BuiIcons.viewzoom,
                      size: metrics.iconSize * 0.9,
                      color: theme.textfield.text.withValues(alpha: 0.7),
                    ),
                    SizedBox(width: metrics.spaceX),
                    Expanded(
                      child: EditableText(
                        controller: _filterController,
                        focusNode: _filterFocusNode,
                        readOnly: !widget.enabled,
                        style: textStyle,
                        cursorColor: theme.cursor,
                        backgroundCursorColor: theme.textfield.innerSelected,
                        selectionColor: theme.selection,
                        maxLines: 1,
                      ),
                    ),
                    if (_filterController.text.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.enabled ? _filterController.clear : null,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: metrics.spaceX,
                          ),
                          child: BuiIcon(
                            BuiIcons.x,
                            size: metrics.iconSize * 0.85,
                            color: theme.textfield.text.withValues(alpha: 0.75),
                            semanticLabel: 'Clear filter',
                          ),
                        ),
                      )
                    else
                      SizedBox(width: metrics.padX * 0.5),
                  ],
                ),
              ),
            ),
          if (widget.filterable && sortBtnCount > 0)
            SizedBox(width: metrics.spaceX),
          if (widget.sortable)
            _buildMiniToggleButton(
              theme: theme,
              metrics: metrics,
              icon: BuiIcons.sortalpha,
              active: _sortAlpha,
              hovered: _sortAlphaHovered,
              corners: BuiCorners.forHorizontalSegment(0, sortBtnCount),
              semanticLabel: 'Sort by Name',
              onHoverChanged: (bool v) => setState(() => _sortAlphaHovered = v),
              onTap: () => setState(() => _sortAlpha = !_sortAlpha),
            ),
          if (widget.sortable || widget.filterable)
            _buildMiniToggleButton(
              theme: theme,
              metrics: metrics,
              icon: _invertSort ? BuiIcons.sortDesc : BuiIcons.sortAsc,
              active: _invertSort,
              hovered: _invertSortHovered,
              corners: BuiCorners.forHorizontalSegment(
                widget.sortable ? 1 : 0,
                sortBtnCount,
              ),
              semanticLabel: 'Invert Sort Order',
              onHoverChanged: (bool v) =>
                  setState(() => _invertSortHovered = v),
              onTap: () => setState(() => _invertSort = !_invertSort),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniToggleButton({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required Object icon,
    required bool active,
    required bool hovered,
    required int corners,
    required String semanticLabel,
    required ValueChanged<bool> onHoverChanged,
    required VoidCallback onTap,
  }) {
    final size = metrics.unitDouble;
    return Semantics(
      button: true,
      toggled: active,
      enabled: widget.enabled,
      label: semanticLabel,
      onTap: widget.enabled ? onTap : null,
      child: MouseRegion(
        onEnter: (_) => onHoverChanged(true),
        onExit: (_) => onHoverChanged(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? onTap : null,
          child: SizedBox(
            width: size,
            height: size,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _BuiMiniTogglePainter(
                    theme: theme,
                    metrics: metrics,
                    icon: icon,
                    active: active,
                    hovered: hovered,
                    enabled: widget.enabled,
                    corners: corners,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomGripBar(BuiThemeData theme, BuiMetrics metrics) {
    final stripH = (0.75 * metrics.unit).roundToDouble();
    final canToggleFilter = widget.filterable || widget.sortable;

    return SizedBox(
      height: stripH,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (canToggleFilter)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: metrics.unitDouble,
              child: Semantics(
                button: true,
                toggled: _filterExpanded,
                enabled: widget.enabled,
                label: 'Show filtering options',
                onTap: widget.enabled
                    ? () => setState(() => _filterExpanded = !_filterExpanded)
                    : null,
                child: MouseRegion(
                  onEnter: (_) => setState(() => _filterToggleHovered = true),
                  onExit: (_) => setState(() => _filterToggleHovered = false),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.enabled
                        ? () {
                            setState(() => _filterExpanded = !_filterExpanded);
                            if (_filterExpanded && widget.filterable) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) _filterFocusNode.requestFocus();
                              });
                            }
                          }
                        : null,
                    child: Center(
                      child: BuiIcon(
                        _filterExpanded ? BuiIcons.downarrowHlt : BuiIcons.add,
                        size: metrics.iconSize * 0.72,
                        color: (_filterToggleHovered || _filterExpanded)
                            ? theme.textHi
                            : theme.text.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (widget.resizable)
            Center(
              child: Semantics(
                label: 'Resize list height',
                child: MouseRegion(
                  cursor: widget.enabled
                      ? SystemMouseCursors.resizeUpDown
                      : MouseCursor.defer,
                  onEnter: (_) => setState(() => _gripHovered = true),
                  onExit: (_) => setState(() => _gripHovered = false),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: widget.enabled
                        ? (DragStartDetails details) {
                            setState(() {
                              _resizingGrip = true;
                              _resizeStartRows = _effectiveRows;
                              _resizeStartGlobalY = details.globalPosition.dy;
                            });
                          }
                        : null,
                    onVerticalDragUpdate: widget.enabled
                        ? (DragUpdateDetails details) {
                            final dy =
                                details.globalPosition.dy - _resizeStartGlobalY;
                            final nextRows =
                                (_resizeStartRows + dy / metrics.unitDouble)
                                    .clamp(1.5, 30.0);
                            setState(() => _customRows = nextRows);
                          }
                        : null,
                    onVerticalDragEnd: widget.enabled
                        ? (DragEndDetails _) {
                            setState(() => _resizingGrip = false);
                          }
                        : null,
                    onVerticalDragCancel: widget.enabled
                        ? () => setState(() => _resizingGrip = false)
                        : null,
                    child: SizedBox(
                      width: metrics.unitDouble * 2.2,
                      height: stripH,
                      child: CustomPaint(
                        painter: _BuiGripBarPainter(
                          theme: theme,
                          metrics: metrics,
                          highlighted: _gripHovered || _resizingGrip,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BuiListBoxPainter extends CustomPainter {
  const _BuiListBoxPainter({
    required this.theme,
    required this.metrics,
    required this.items,
    required this.icons,
    required this.trailingLabels,
    required this.visibleIndices,
    required this.selectedIndex,
    required this.hoveredVisRow,
    required this.renamingItemIndex,
    required this.scrollOffset,
    required this.pad,
    required this.rightGutter,
    required this.enabled,
    required this.corners,
    required this.showFocusRing,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final List<String> items;
  final List<Object?>? icons;
  final List<String?>? trailingLabels;
  final List<int> visibleIndices;
  final int selectedIndex;
  final int hoveredVisRow;
  final int? renamingItemIndex;
  final double scrollOffset;
  final double pad;
  final double rightGutter;
  final bool enabled;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final boxRect = Offset.zero & size;
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      boxRect,
      wcol: theme.box,
      theme: theme,
      metrics: metrics,
      state: enabled ? BuiWidgetState.none : BuiWidgetState.disabled,
      corners: corners,
    );

    final clipRect = boxRect.deflate(metrics.px);
    if (clipRect.width <= 0 || clipRect.height <= 0) return;

    canvas.save();
    canvas.clipRect(clipRect);

    final rowH = metrics.unitDouble;
    final rowWidth = math.max(0.0, size.width - pad * 2.0 - rightGutter);
    final iconSz = metrics.iconSize;
    final textPad = metrics.padX * 0.75;

    final firstVis = math.max(0, (scrollOffset / rowH).floor());
    final lastVis = math.min(
      visibleIndices.length - 1,
      ((scrollOffset + size.height) / rowH).ceil(),
    );

    for (var vis = firstVis; vis <= lastVis; vis++) {
      final origIdx = visibleIndices[vis];
      final y = pad + vis * rowH - scrollOffset;
      if (y + rowH < 0 || y > size.height) continue;

      final rowRect = Rect.fromLTWH(pad, y, rowWidth, rowH);
      final isSelected = origIdx == selectedIndex;
      final isHovered = vis == hoveredVisRow;

      final textColor = BuiRowItemPainter.paintRowHighlight(
        canvas,
        rowRect,
        theme: theme,
        metrics: metrics,
        selected: isSelected,
        hovered: isHovered,
        enabled: enabled,
      );

      if (origIdx == renamingItemIndex) continue;

      var contentLeft = rowRect.left + textPad;
      final rawIcon = (icons != null && origIdx < icons!.length)
          ? icons![origIdx]
          : null;
      final resolvedIcon = resolveBuiIcon(rawIcon);
      if (resolvedIcon != null) {
        BuiIconPainter.paint(
          canvas,
          icon: resolvedIcon,
          center: Offset(contentLeft + iconSz * 0.5, rowRect.center.dy),
          size: iconSz,
          themeTextColor: textColor,
          opacity: enabled ? 1.0 : 0.5,
        );
        contentLeft += iconSz + metrics.spaceX * 1.25;
      }

      var contentRight = rowRect.right - textPad;
      final trailing =
          (trailingLabels != null && origIdx < trailingLabels!.length)
          ? trailingLabels![origIdx]
          : null;
      if (trailing != null && trailing.isNotEmpty) {
        final trailingW = BuiTypography.measureWidth(
          trailing,
          metrics: metrics,
        );
        final availTrailingW = math.min(
          trailingW + 2.0,
          (contentRight - contentLeft) * 0.45,
        );
        if (availTrailingW > 4.0) {
          final trailingRect = Rect.fromLTRB(
            contentRight - availTrailingW,
            rowRect.top,
            contentRight,
            rowRect.bottom,
          );
          BuiTypography.paintText(
            canvas,
            trailing,
            trailingRect,
            metrics: metrics,
            color: textColor.withValues(alpha: textColor.a * 0.62),
            align: TextAlign.right,
          );
          contentRight -= availTrailingW + metrics.spaceX * 1.5;
        }
      }

      if (contentRight > contentLeft) {
        BuiTypography.paintText(
          canvas,
          items[origIdx],
          Rect.fromLTRB(contentLeft, rowRect.top, contentRight, rowRect.bottom),
          metrics: metrics,
          color: textColor,
        );
      }
    }

    canvas.restore();

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        boxRect,
        corners: corners,
        radius: theme.box.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiListBoxPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.items != items ||
      oldDelegate.icons != icons ||
      oldDelegate.trailingLabels != trailingLabels ||
      oldDelegate.visibleIndices != visibleIndices ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.hoveredVisRow != hoveredVisRow ||
      oldDelegate.renamingItemIndex != renamingItemIndex ||
      oldDelegate.scrollOffset != scrollOffset ||
      oldDelegate.enabled != enabled ||
      oldDelegate.showFocusRing != showFocusRing;
}

class _BuiFilterSearchBoxPainter extends CustomPainter {
  const _BuiFilterSearchBoxPainter({
    required this.theme,
    required this.metrics,
    required this.focused,
    required this.enabled,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool focused;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    var st = focused ? BuiWidgetState.selected : BuiWidgetState.none;
    if (!enabled) st |= BuiWidgetState.disabled;
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: st,
      corners: BuiCorners.all,
    );
  }

  @override
  bool shouldRepaint(_BuiFilterSearchBoxPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.focused != focused ||
      oldDelegate.enabled != enabled;
}

class _BuiMiniTogglePainter extends CustomPainter {
  const _BuiMiniTogglePainter({
    required this.theme,
    required this.metrics,
    required this.icon,
    required this.active,
    required this.hovered,
    required this.enabled,
    required this.corners,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final Object icon;
  final bool active;
  final bool hovered;
  final bool enabled;
  final int corners;

  @override
  void paint(Canvas canvas, Size size) {
    var st = BuiWidgetState.none;
    if (active) st |= BuiWidgetState.selected;
    if (hovered) st |= BuiWidgetState.hovered;
    if (!enabled) st |= BuiWidgetState.disabled;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.toggle,
      theme: theme,
      metrics: metrics,
      state: st,
      corners: corners,
    );

    final iconData = resolveBuiIcon(icon);
    if (iconData != null) {
      BuiIconPainter.paint(
        canvas,
        icon: iconData,
        center: size.center(Offset.zero),
        size: metrics.iconSize * 0.9,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiMiniTogglePainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.icon != icon ||
      oldDelegate.active != active ||
      oldDelegate.hovered != hovered ||
      oldDelegate.enabled != enabled ||
      oldDelegate.corners != corners;
}

class _BuiGripBarPainter extends CustomPainter {
  const _BuiGripBarPainter({
    required this.theme,
    required this.metrics,
    required this.highlighted,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool highlighted;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintGripDots(
      canvas,
      size.center(Offset.zero),
      metrics.scale,
      highlighted ? theme.textHi : theme.text,
      horizontal: true,
    );
  }

  @override
  bool shouldRepaint(_BuiGripBarPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.highlighted != highlighted;
}
