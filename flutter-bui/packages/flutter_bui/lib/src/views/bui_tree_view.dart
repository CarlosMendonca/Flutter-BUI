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

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_view_scrollbar.dart';

/// Maximum accepted custom tree row height or indent in logical pixels,
/// matching upstream `BK_TREE_MAX_METRIC` (`1 << 16`) in `kit_views.c`.
const double _kMaxTreeMetric = 65536.0;

/// Identifies which mark of a [BuiTreeView] row is being built by a custom
/// renderer (`BK_ROW_ICON_DISCLOSURE` / `BK_ROW_ICON_ITEM` in `BUI_kit.h`).
enum BuiTreeRowMarkPart {
  /// The expand/collapse disclosure control rendered for items with children
  /// (`BK_ROW_ICON_DISCLOSURE`).
  disclosure,

  /// The leading item icon rendered before the row label (`BK_ROW_ICON_ITEM`).
  item,
}

/// Geometry, state, and ink metadata supplied to [BuiTreeView.rowIconBuilder]
/// and [BuiTreeView.disclosureBuilder] (port of `BKRowIcon` in `BUI_kit.h`).
@immutable
class BuiTreeRowIconContext {
  const BuiTreeRowIconContext({
    required this.item,
    required this.part,
    required this.icon,
    required this.size,
    required this.color,
    required this.selected,
    required this.expanded,
    required this.hovered,
    required this.enabled,
    required this.depth,
  });

  /// The tree item whose row mark is being built.
  final BuiTreeItem item;

  /// Which mark of the row is being rendered ([BuiTreeRowMarkPart.disclosure]
  /// or [BuiTreeRowMarkPart.item]).
  final BuiTreeRowMarkPart part;

  /// The resolved [BuiIconData] that [BuiTreeView] would draw by default, or
  /// `null` when the item has no built-in icon.
  final BuiIconData? icon;

  /// Recommended square mark size in logical pixels (`metrics.iconSize`).
  final double size;

  /// Effective row ink color with disabled and hidden-item dimming applied,
  /// matching the row label ink (`BKRowIcon.color` in `kit_views.c`).
  final Color color;

  /// Whether this row is currently selected.
  final bool selected;

  /// Whether this item is currently expanded.
  final bool expanded;

  /// Whether the pointer is currently hovering over this row.
  final bool hovered;

  /// Whether the enclosing [BuiTreeView] is enabled.
  final bool enabled;

  /// Zero-based hierarchy depth of this row.
  final int depth;
}

/// Signature for building a custom row mark widget (item icon or disclosure
/// indicator) in a [BuiTreeView] (port of `BKRowIconFn` in `BUI_kit.h`).
///
/// Return `null` to fall back to [BuiTreeView]'s default vector rendering for
/// that row.
typedef BuiTreeRowIconBuilder =
    Widget? Function(BuildContext context, BuiTreeRowIconContext details);

/// Hierarchical node in a [BuiTreeView] (Blender Outliner item, `BKTreeItem` in
/// `kit_views.c`).
@immutable
class BuiTreeItem {
  const BuiTreeItem({
    required this.id,
    required this.label,
    this.icon,
    this.iconWidget,
    this.children = const <BuiTreeItem>[],
    this.expanded = true,
    this.flags = const <String, bool>{},
    this.data,
  });

  final String id;
  final String label;

  /// Accepts a [BuiIconData] (`BuiIcons.meshCube`) or Blender string (`'MESH_CUBE'`).
  /// Automatically receives Blender's 8 Outliner category tints via [BuiIconPainter].
  final Object? icon;

  /// Optional custom leading icon widget for this item.
  ///
  /// When non-null (and not overridden by [BuiTreeView.rowIconBuilder]), this
  /// widget is rendered in the item's icon slot using the same row metrics as
  /// [icon] so the label stays aligned. Existing callers passing [icon] remain
  /// unaffected.
  final Widget? iconWidget;

  final List<BuiTreeItem> children;
  final bool expanded;

  /// Boolean state per restriction column key (e.g. `'hide'`, `'select'`,
  /// `'render'`, `'lock'`).
  final Map<String, bool> flags;

  /// Optional arbitrary payload associated with this tree item.
  final Object? data;

  BuiTreeItem copyWith({
    String? id,
    String? label,
    Object? icon,
    Widget? iconWidget,
    List<BuiTreeItem>? children,
    bool? expanded,
    Map<String, bool>? flags,
    Object? data,
  }) {
    return BuiTreeItem(
      id: id ?? this.id,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      iconWidget: iconWidget ?? this.iconWidget,
      children: children ?? this.children,
      expanded: expanded ?? this.expanded,
      flags: flags ?? this.flags,
      data: data ?? this.data,
    );
  }
}

/// Right-hand Outliner restriction toggle column specification (`kit_views.c`).
@immutable
class BuiTreeColumn {
  const BuiTreeColumn({
    required this.key,
    required this.iconOn,
    required this.iconOff,
    this.invertVisual = false,
    this.tooltip,
  });

  /// Flag key stored in [BuiTreeItem.flags] (`'hide'`, `'select'`, `'render'`, `'lock'`).
  final String key;

  /// Active/unrestricted icon (drawn bright at `~85%` alpha).
  final Object iconOn;

  /// Inactive/restricted icon (drawn dimmed at `~45%` alpha).
  final Object iconOff;

  /// When `true` (standard Blender Outliner restriction behavior), `flag == false`
  /// renders [iconOn] bright (e.g. open eye `HIDE_OFF`), and `flag == true`
  /// renders [iconOff] dimmed (e.g. closed eye `HIDE_ON`).
  final bool invertVisual;

  final String? tooltip;

  /// Blender Outliner temporary viewport visibility (`'hide'`: `HIDE_OFF` / `HIDE_ON`).
  static const BuiTreeColumn hide = BuiTreeColumn(
    key: 'hide',
    iconOn: BuiIcons.hideOff,
    iconOff: BuiIcons.hideOn,
    invertVisual: true,
    tooltip: 'Hide in Viewport',
  );

  /// Blender Outliner global viewport visibility (`'viewport'`: `RESTRICT_VIEW_OFF` / `RESTRICT_VIEW_ON`).
  static const BuiTreeColumn viewport = BuiTreeColumn(
    key: 'viewport',
    iconOn: BuiIcons.restrictViewOff,
    iconOff: BuiIcons.restrictViewOn,
    invertVisual: true,
    tooltip: 'Disable in Viewports',
  );

  /// Blender Outliner selection restriction (`'select'`: `RESTRICT_SELECT_OFF` / `RESTRICT_SELECT_ON`).
  static const BuiTreeColumn select = BuiTreeColumn(
    key: 'select',
    iconOn: BuiIcons.restrictSelectOff,
    iconOff: BuiIcons.restrictSelectOn,
    invertVisual: true,
    tooltip: 'Disable Selection',
  );

  /// Blender Outliner render visibility (`'render'`: `RESTRICT_RENDER_OFF` / `RESTRICT_RENDER_ON`).
  static const BuiTreeColumn render = BuiTreeColumn(
    key: 'render',
    iconOn: BuiIcons.restrictRenderOff,
    iconOff: BuiIcons.restrictRenderOn,
    invertVisual: true,
    tooltip: 'Disable in Renders',
  );

  /// Blender Outliner lock toggle (`'lock'`: `UNLOCKED` / `LOCKED`).
  static const BuiTreeColumn lock = BuiTreeColumn(
    key: 'lock',
    iconOn: BuiIcons.unlocked,
    iconOff: BuiIcons.locked,
    invertVisual: true,
    tooltip: 'Lock',
  );
}

class _FlattenedTreeRow {
  const _FlattenedTreeRow({
    required this.item,
    required this.parent,
    required this.depth,
    required this.isExpanded,
  });

  final BuiTreeItem item;
  final BuiTreeItem? parent;
  final int depth;
  final bool isExpanded;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _FlattenedTreeRow &&
          other.item.id == item.id &&
          other.item.label == item.label &&
          other.item.icon == item.icon &&
          other.parent?.id == parent?.id &&
          other.depth == depth &&
          other.isExpanded == isExpanded);

  @override
  int get hashCode => Object.hash(
    item.id,
    item.label,
    item.icon,
    parent?.id,
    depth,
    isExpanded,
  );
}

/// Blender Outliner hierarchical tree view (`bk_cls_tree` in `kit_views.c`).
///
/// Features:
/// - Alternating zebra stripes (`theme.fileRowAlternate`) & configurable
///   vertical hierarchy guide lines under expanded parents (`guides` in
///   `kit_views.c`)
/// - Configurable [rowHeight] (`row_h`) and per-level [indent] (`indent`)
///   metrics that move layout, scrolling, hit-testing, guide lines, keyboard
///   navigation, and restriction sweep columns together
/// - Animated disclosure chevrons (`Shift + Click` recursively expands/collapses
///   all descendants) and optional host-drawn [disclosureBuilder] and
///   [rowIconBuilder] hooks (`BK_tree_set_row_icon` in `BUI_kit.h`)
/// - Outliner category-tinted icons via [BuiIconPainter]
/// - Right-hand restriction toggle columns implementing [BuiSweepToggleTarget]
///   (`sweepGroup: 'tree_col_${col.key}'`) for vertical drag-sweeping
/// - Double-click or `F2` inline rename, `H` hide shortcut, full arrow-key
///   tree traversal, and rich [CustomSemanticsAction] accessibility.
class BuiTreeView extends StatefulWidget {
  const BuiTreeView({
    super.key,
    List<BuiTreeItem>? roots,
    List<BuiTreeItem>? items,
    this.selectedId,
    this.onSelected,
    this.onExpandedChanged,
    void Function(BuiTreeItem item, String columnKey, bool value)?
    onColumnToggle,
    void Function(BuiTreeItem item, String columnKey, bool value)? onToggle,
    this.onRename,
    this.columns = const <BuiTreeColumn>[
      BuiTreeColumn.hide,
      BuiTreeColumn.select,
      BuiTreeColumn.render,
    ],
    this.rows = 8.0,
    this.rowHeight,
    this.indent,
    this.rowIconBuilder,
    this.disclosureBuilder,
    this.enabled = true,
    this.showZebraStripes = true,
    this.showHierarchyLines = true,
    this.semanticLabel,
  }) : assert(
         rowHeight == null || (rowHeight > 0.0 && rowHeight < double.infinity),
         'rowHeight must be null or a finite positive number',
       ),
       assert(
         indent == null || (indent >= 0.0 && indent < double.infinity),
         'indent must be null or a finite non-negative number',
       ),
       roots = roots ?? items ?? const <BuiTreeItem>[],
       onColumnToggle = onColumnToggle ?? onToggle;

  final List<BuiTreeItem> roots;
  List<BuiTreeItem> get items => roots;
  final String? selectedId;
  final ValueChanged<BuiTreeItem>? onSelected;
  final void Function(BuiTreeItem item, bool expanded, bool recursive)?
  onExpandedChanged;
  final void Function(BuiTreeItem item, String columnKey, bool value)?
  onColumnToggle;
  final void Function(BuiTreeItem item, String newLabel)? onRename;
  final List<BuiTreeColumn> columns;
  final double rows;

  /// Optional custom row height in logical pixels (`row_h` in `kit_views.c`).
  ///
  /// Defaults to `metrics.unitDouble` when `null`. Must be finite and strictly
  /// positive; values above `65536.0` are clamped to match upstream
  /// `BK_TREE_MAX_METRIC`.
  final double? rowHeight;

  /// Optional per-level horizontal indentation step in logical pixels
  /// (`indent` in `kit_views.c`).
  ///
  /// Defaults to `metrics.subPanelIndent` (`0.7 * unit`) when `null`. Must be
  /// finite and non-negative; values above `65536.0` are clamped to match
  /// upstream `BK_TREE_MAX_METRIC`.
  final double? indent;

  /// Optional host builder for each visible row's leading item icon
  /// (`BK_ROW_ICON_ITEM` in `BK_tree_set_row_icon`).
  ///
  /// When non-null, called for each visible row with [BuiTreeRowIconContext].
  /// Returning a widget replaces [BuiTreeItem.icon] and [BuiTreeItem.iconWidget]
  /// while preserving the label's horizontal alignment; returning `null` falls
  /// back to [BuiTreeItem.iconWidget] or default [BuiIconPainter] rendering.
  final BuiTreeRowIconBuilder? rowIconBuilder;

  /// Optional host builder for parent rows' expand/collapse disclosure control
  /// (`BK_ROW_ICON_DISCLOSURE` in `BK_tree_set_row_icon`).
  ///
  /// Called only for visible rows that have children when the effective
  /// [indent] is greater than zero. Returning `null` falls back to the default
  /// animated Blender disclosure chevron.
  final BuiTreeRowIconBuilder? disclosureBuilder;

  final bool enabled;
  final bool showZebraStripes;
  final bool showHierarchyLines;
  final String? semanticLabel;

  @override
  State<BuiTreeView> createState() => _BuiTreeViewState();
}

class _BuiTreeViewState extends State<BuiTreeView> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiTreeView');

  double _scrollOffset = 0.0;
  double? _lastViewportHeight;
  int _hoveredRowIndex = -1;
  bool _focused = false;

  String? _internalSelectedId;
  String? _renamingItemId;

  // Local state synced with widget.roots so controlled & uncontrolled usage both work.
  final Map<String, bool> _expandedOverrides = <String, bool>{};
  final Map<(String, String), bool> _flagOverrides = <(String, String), bool>{};

  // Double-click tracking
  String? _lastClickedId;
  DateTime? _lastClickTime;

  String? get _effectiveSelectedId => widget.selectedId ?? _internalSelectedId;

  double _effectiveRowHeight(BuiMetrics metrics) {
    final custom = widget.rowHeight;
    if (custom != null && custom.isFinite && custom > 0.0) {
      return math.min(custom, _kMaxTreeMetric);
    }
    return metrics.unitDouble;
  }

  double _effectiveIndent(BuiMetrics metrics) {
    final custom = widget.indent;
    if (custom != null && custom.isFinite && custom >= 0.0) {
      return math.min(custom, _kMaxTreeMetric);
    }
    return metrics.subPanelIndent;
  }

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(BuiTreeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.roots != oldWidget.roots) {
      _syncOverridesWithRoots(widget.roots);
    }
    if (!widget.enabled) {
      _renamingItemId = null;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _syncOverridesWithRoots(List<BuiTreeItem> nextRoots) {
    final seenIds = <String>{};
    void visit(BuiTreeItem item) {
      seenIds.add(item.id);
      // If caller updated item.flags explicitly, drop stale override when matching.
      for (final entry in item.flags.entries) {
        final key = (item.id, entry.key);
        if (_flagOverrides[key] == entry.value) {
          _flagOverrides.remove(key);
        }
      }
      if (_expandedOverrides[item.id] == item.expanded) {
        _expandedOverrides.remove(item.id);
      }
      for (final child in item.children) {
        visit(child);
      }
    }

    for (final root in nextRoots) {
      visit(root);
    }
    _expandedOverrides.removeWhere((String k, _) => !seenIds.contains(k));
    _flagOverrides.removeWhere(
      ((String, String) k, _) => !seenIds.contains(k.$1),
    );
    if (_renamingItemId != null && !seenIds.contains(_renamingItemId)) {
      _renamingItemId = null;
    }
  }

  bool _isExpanded(BuiTreeItem item) =>
      _expandedOverrides[item.id] ?? item.expanded;

  bool _flagOf(BuiTreeItem item, String colKey) =>
      _flagOverrides[(item.id, colKey)] ?? (item.flags[colKey] ?? false);

  List<_FlattenedTreeRow> _flattenVisibleRows() {
    final out = <_FlattenedTreeRow>[];
    void walk(BuiTreeItem item, BuiTreeItem? parent, int depth) {
      final exp = _isExpanded(item);
      out.add(
        _FlattenedTreeRow(
          item: item,
          parent: parent,
          depth: depth,
          isExpanded: exp,
        ),
      );
      if (exp && item.children.isNotEmpty) {
        for (final child in item.children) {
          walk(child, item, depth + 1);
        }
      }
    }

    for (final root in widget.roots) {
      walk(root, null, 0);
    }
    return out;
  }

  void _setExpanded(
    BuiTreeItem item,
    bool expanded, {
    required bool recursive,
  }) {
    if (!widget.enabled || item.children.isEmpty) return;

    void applyRec(BuiTreeItem target) {
      _expandedOverrides[target.id] = expanded;
      if (recursive) {
        for (final c in target.children) {
          if (c.children.isNotEmpty) applyRec(c);
        }
      }
    }

    setState(() {
      applyRec(item);
    });
    widget.onExpandedChanged?.call(item, expanded, recursive);
  }

  void _applyFlagValue(
    BuiTreeItem item,
    String colKey,
    bool nextValue, {
    bool recordUndo = false,
  }) {
    final prevValue = _flagOf(item, colKey);
    if (prevValue == nextValue) return;

    void apply(bool v) {
      if (mounted) {
        setState(() {
          _flagOverrides[(item.id, colKey)] = v;
        });
      } else {
        _flagOverrides[(item.id, colKey)] = v;
      }
      widget.onColumnToggle?.call(item, colKey, v);
    }

    apply(nextValue);

    if (recordUndo) {
      BuiScope.read(context).undoStack.recordChange<bool>(
        label: 'Toggle $colKey (${item.label})',
        before: prevValue,
        after: nextValue,
        apply: apply,
      );
    }
  }

  void _selectItem(
    BuiTreeItem item,
    List<_FlattenedTreeRow> flatRows,
    BuiMetrics metrics,
    double viewportH,
  ) {
    if (!widget.enabled) return;
    final prevSel = _effectiveSelectedId;
    setState(() => _internalSelectedId = item.id);
    if (prevSel != item.id) {
      widget.onSelected?.call(item);
    }
    _scrollRowIntoViewById(item.id, flatRows, metrics, viewportH);
  }

  void _scrollRowIntoViewById(
    String id,
    List<_FlattenedTreeRow> flatRows,
    BuiMetrics metrics,
    double viewportH,
  ) {
    final rowIdx = flatRows.indexWhere(
      (_FlattenedTreeRow r) => r.item.id == id,
    );
    if (rowIdx < 0) return;
    final rowH = _effectiveRowHeight(metrics);
    final rowTop = rowIdx * rowH;
    final rowBottom = rowTop + rowH;
    var next = _scrollOffset;
    if (rowTop < next) {
      next = rowTop;
    } else if (rowBottom > next + viewportH) {
      next = rowBottom - viewportH;
    }
    final maxScroll = math.max(0.0, flatRows.length * rowH - viewportH);
    next = next.clamp(0.0, maxScroll);
    if (next != _scrollOffset) {
      setState(() => _scrollOffset = next);
    }
  }

  void _beginRename(BuiTreeItem item) {
    if (!widget.enabled || widget.onRename == null) return;
    setState(() => _renamingItemId = item.id);
  }

  void _commitRename(BuiTreeItem item, String rawNewLabel) {
    final trimmed = rawNewLabel.trim();
    setState(() => _renamingItemId = null);
    _focusNode.requestFocus();
    if (!widget.enabled ||
        widget.onRename == null ||
        trimmed.isEmpty ||
        trimmed == item.label) {
      return;
    }
    final oldLabel = item.label;
    final renameCb = widget.onRename!;
    renameCb(item, trimmed);
    BuiScope.read(context).undoStack.recordChange<String>(
      label: 'Rename Outliner Item',
      before: oldLabel,
      after: trimmed,
      apply: (String val) => renameCb(item, val),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || _renamingItemId != null) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final flatRows = _flattenVisibleRows();
    if (flatRows.isEmpty) return KeyEventResult.ignored;

    final metrics = BuiScope.read(context).metrics;
    final rowH = _effectiveRowHeight(metrics);
    final viewportH =
        _lastViewportHeight ?? (widget.rows * rowH).roundToDouble();
    final selId = _effectiveSelectedId;
    final curIdx = selId != null
        ? flatRows.indexWhere((_FlattenedTreeRow r) => r.item.id == selId)
        : -1;

    final key = event.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final ctrlOrMeta =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final alt = HardwareKeyboard.instance.isAltPressed;

    if (key == LogicalKeyboardKey.arrowUp) {
      final nextIdx = curIdx > 0 ? curIdx - 1 : 0;
      _selectItem(flatRows[nextIdx].item, flatRows, metrics, viewportH);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      final nextIdx = curIdx >= 0
          ? math.min(flatRows.length - 1, curIdx + 1)
          : 0;
      _selectItem(flatRows[nextIdx].item, flatRows, metrics, viewportH);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.home) {
      _selectItem(flatRows.first.item, flatRows, metrics, viewportH);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.end) {
      _selectItem(flatRows.last.item, flatRows, metrics, viewportH);
      return KeyEventResult.handled;
    }

    if (curIdx >= 0) {
      final curRow = flatRows[curIdx];
      final curItem = curRow.item;

      if (key == LogicalKeyboardKey.arrowRight) {
        if (curItem.children.isNotEmpty) {
          if (!curRow.isExpanded || shift) {
            _setExpanded(curItem, true, recursive: shift);
          } else {
            // Already expanded: step selection to first child!
            final updatedRows = _flattenVisibleRows();
            _selectItem(
              curItem.children.first,
              updatedRows,
              metrics,
              viewportH,
            );
          }
          return KeyEventResult.handled;
        }
      }

      if (key == LogicalKeyboardKey.arrowLeft) {
        if (curItem.children.isNotEmpty && curRow.isExpanded) {
          _setExpanded(curItem, false, recursive: shift);
          return KeyEventResult.handled;
        }
        if (curRow.parent != null) {
          _selectItem(curRow.parent!, flatRows, metrics, viewportH);
          return KeyEventResult.handled;
        }
      }

      if (key == LogicalKeyboardKey.f2 &&
          event is KeyDownEvent &&
          widget.onRename != null) {
        _scrollRowIntoViewById(curItem.id, flatRows, metrics, viewportH);
        _beginRename(curItem);
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.keyH &&
          event is KeyDownEvent &&
          !ctrlOrMeta &&
          !alt &&
          !shift) {
        final curHide = _flagOf(curItem, 'hide');
        _applyFlagValue(curItem, 'hide', !curHide, recordUndo: true);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  void _handlePointerSignal(
    PointerSignalEvent event,
    List<_FlattenedTreeRow> flatRows,
    BuiMetrics metrics,
    double viewportH,
  ) {
    if (!widget.enabled || event is! PointerScrollEvent) return;
    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;

    if (ctrlHeld && flatRows.isNotEmpty && event.scrollDelta.dy != 0) {
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        final selId = _effectiveSelectedId;
        final curIdx = selId != null
            ? flatRows.indexWhere((_FlattenedTreeRow r) => r.item.id == selId)
            : -1;
        final delta = event.scrollDelta.dy > 0 ? 1 : -1;
        final nextIdx = curIdx >= 0
            ? (curIdx + delta).clamp(0, flatRows.length - 1)
            : 0;
        _selectItem(flatRows[nextIdx].item, flatRows, metrics, viewportH);
      });
      return;
    }

    final rowH = _effectiveRowHeight(metrics);
    final maxScroll = math.max(0.0, flatRows.length * rowH - viewportH);
    if (maxScroll <= 0.0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final next = (_scrollOffset + event.scrollDelta.dy).clamp(0.0, maxScroll);
      if (next != _scrollOffset && mounted) {
        setState(() => _scrollOffset = next);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final animationsEnabled = BuiScope.animationsEnabledOf(context);
    final stitchCorners = BuiStitchScope.cornersOf(context);

    final flatRows = _flattenVisibleRows();
    final rowH = _effectiveRowHeight(metrics);
    final pad = (0.15 * metrics.unit).roundToDouble();
    final indent = _effectiveIndent(metrics);
    final defaultViewportH = (widget.rows * rowH).roundToDouble();
    final hasAnyHierarchy = flatRows.any(
      (_FlattenedTreeRow r) => r.depth > 0 || r.item.children.isNotEmpty,
    );

    return Semantics(
      container: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'Outliner Tree View',
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus:
            widget.enabled && focusMode == BuiFocusMode.fullAccessible,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final boxHeight = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : defaultViewportH + pad * 2.0;
            final viewportH = math.max(0.0, boxHeight - pad * 2.0);
            _lastViewportHeight = viewportH;
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 14.0 * metrics.unit;

            final contentH = flatRows.length * rowH;
            final maxScroll = math.max(0.0, contentH - viewportH);
            final clampedScroll = _scrollOffset.clamp(0.0, maxScroll);
            final hasScrollbar = contentH > viewportH + 0.5;
            final rightGutter = hasScrollbar
                ? BuiViewScrollbar.reservedGutter(metrics)
                : 0.0;

            final colWidth = metrics.unitDouble;
            final colsTotalWidth = widget.columns.length * colWidth;
            final colsStartX = math.max(
              pad,
              width - pad - rightGutter - colsTotalWidth,
            );

            final firstVis = math.max(0, (clampedScroll / rowH).floor());
            final lastVis = math.min(
              flatRows.length - 1,
              ((clampedScroll + viewportH) / rowH).ceil(),
            );

            final customRowIcons = <int, Widget>{};
            for (var r = firstVis; r <= lastVis && flatRows.isNotEmpty; r++) {
              final rowInfo = flatRows[r];
              final item = rowInfo.item;
              Widget? customIcon;
              if (widget.rowIconBuilder != null) {
                final isSelected = item.id == _effectiveSelectedId;
                final isHovered = r == _hoveredRowIndex;
                final baseTextColor = isSelected
                    ? theme.listItem.textSelected
                    : theme.listItem.text;
                final itemDimmed =
                    _flagOf(item, 'hide') || _flagOf(item, 'viewport');
                final opacityMul =
                    (widget.enabled ? 1.0 : 0.5) * (itemDimmed ? 0.52 : 1.0);
                customIcon = widget.rowIconBuilder!(
                  context,
                  BuiTreeRowIconContext(
                    item: item,
                    part: BuiTreeRowMarkPart.item,
                    icon: resolveBuiIcon(item.icon),
                    size: metrics.iconSize,
                    color: baseTextColor.withValues(
                      alpha: baseTextColor.a * opacityMul,
                    ),
                    selected: isSelected,
                    expanded: rowInfo.isExpanded,
                    hovered: isHovered,
                    enabled: widget.enabled,
                    depth: rowInfo.depth,
                  ),
                );
              }
              customIcon ??= item.iconWidget;
              if (customIcon != null) {
                customRowIcons[r] = customIcon;
              }
            }

            return SizedBox(
              width: width,
              height: boxHeight,
              child: Listener(
                onPointerSignal: (PointerSignalEvent ev) =>
                    _handlePointerSignal(ev, flatRows, metrics, viewportH),
                onPointerDown: (PointerDownEvent ev) {
                  if (!widget.enabled ||
                      ev.buttons != kPrimaryMouseButton ||
                      _renamingItemId != null) {
                    return;
                  }
                  if (hasScrollbar &&
                      ev.localPosition.dx >=
                          width - BuiViewScrollbar.hitZoneWidth(metrics)) {
                    return;
                  }
                  // Clicks inside restriction columns are handled by their sweep cells.
                  if (widget.columns.isNotEmpty &&
                      ev.localPosition.dx >= colsStartX &&
                      ev.localPosition.dx < colsStartX + colsTotalWidth) {
                    _focusNode.requestFocus();
                    return;
                  }

                  _focusNode.requestFocus();
                  final yInContent = ev.localPosition.dy - pad + clampedScroll;
                  if (yInContent < 0) return;
                  final rowIdx = (yInContent / rowH).floor();
                  if (rowIdx < 0 || rowIdx >= flatRows.length) return;

                  final rowInfo = flatRows[rowIdx];
                  final chevronLeft = pad + rowInfo.depth * indent;
                  if (indent > 0.0 &&
                      rowInfo.item.children.isNotEmpty &&
                      ev.localPosition.dx >= chevronLeft &&
                      ev.localPosition.dx < chevronLeft + indent) {
                    _setExpanded(
                      rowInfo.item,
                      !rowInfo.isExpanded,
                      recursive: HardwareKeyboard.instance.isShiftPressed,
                    );
                    return;
                  }

                  final now = DateTime.now();
                  final isDoubleClick =
                      _lastClickedId == rowInfo.item.id &&
                      _lastClickTime != null &&
                      now.difference(_lastClickTime!) <=
                          const Duration(milliseconds: 350);
                  _lastClickedId = rowInfo.item.id;
                  _lastClickTime = now;

                  _selectItem(rowInfo.item, flatRows, metrics, viewportH);
                  if (isDoubleClick && widget.onRename != null) {
                    _beginRename(rowInfo.item);
                  }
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
                    final validHot = (hot >= 0 && hot < flatRows.length)
                        ? hot
                        : -1;
                    if (validHot != _hoveredRowIndex) {
                      setState(() => _hoveredRowIndex = validHot);
                    }
                  },
                  onExit: (PointerExitEvent _) {
                    if (_hoveredRowIndex != -1) {
                      setState(() => _hoveredRowIndex = -1);
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: <Widget>[
                      // 1. Recessed box, zebra stripes, row highlights, guide lines, icons & labels
                      Positioned.fill(
                        child: ListenableBuilder(
                          listenable: BuiIconCache.instance,
                          builder: (BuildContext context, _) {
                            final hiddenRowIndices = <int>{
                              for (var i = 0; i < flatRows.length; i++)
                                if (_flagOf(flatRows[i].item, 'hide') ||
                                    _flagOf(flatRows[i].item, 'viewport'))
                                  i,
                            };
                            return CustomPaint(
                              painter: _BuiTreeCanvasPainter(
                                theme: theme,
                                metrics: metrics,
                                flatRows: flatRows,
                                selectedId: _effectiveSelectedId,
                                hoveredRowIndex: _hoveredRowIndex,
                                renamingItemId: _renamingItemId,
                                scrollOffset: clampedScroll,
                                rowHeight: rowH,
                                pad: pad,
                                indent: indent,
                                rightGutter: rightGutter,
                                colsStartX: colsStartX,
                                hasAnyHierarchy: hasAnyHierarchy,
                                customIconRows: customRowIcons.keys.toSet(),
                                showZebraStripes: widget.showZebraStripes,
                                showHierarchyLines: widget.showHierarchyLines,
                                enabled: widget.enabled,
                                corners: stitchCorners,
                                showFocusRing:
                                    _focused &&
                                    focusMode == BuiFocusMode.fullAccessible,
                                hiddenRowIndices: hiddenRowIndices,
                              ),
                            );
                          },
                        ),
                      ),

                      // 2. Animated disclosure chevrons, custom icons, Semantics overlays, & restriction sweep cells
                      for (
                        var r = firstVis;
                        r <= lastVis && flatRows.isNotEmpty;
                        r++
                      )
                        ..._buildRowInteractiveWidgets(
                          context: context,
                          rowIndex: r,
                          rowInfo: flatRows[r],
                          flatRows: flatRows,
                          rowTop: pad + r * rowH - clampedScroll,
                          rowH: rowH,
                          pad: pad,
                          indent: indent,
                          hasAnyHierarchy: hasAnyHierarchy,
                          customIconWidget: customRowIcons[r],
                          colsStartX: colsStartX,
                          colWidth: colWidth,
                          viewportH: viewportH,
                          theme: theme,
                          metrics: metrics,
                          animationsEnabled: animationsEnabled,
                        ),

                      // 3. View2D proximity-expanding scrollbar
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
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildRowInteractiveWidgets({
    required BuildContext context,
    required int rowIndex,
    required _FlattenedTreeRow rowInfo,
    required List<_FlattenedTreeRow> flatRows,
    required double rowTop,
    required double rowH,
    required double pad,
    required double indent,
    required bool hasAnyHierarchy,
    required Widget? customIconWidget,
    required double colsStartX,
    required double colWidth,
    required double viewportH,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required bool animationsEnabled,
  }) {
    final item = rowInfo.item;
    final isSelected = item.id == _effectiveSelectedId;
    final isHovered = rowIndex == _hoveredRowIndex;
    final isRenaming = item.id == _renamingItemId;
    final out = <Widget>[];

    // Disclosure control (host-drawn or animated Blender chevron) when item has children
    if (item.children.isNotEmpty && indent > 0.0) {
      final chevronLeft = pad + rowInfo.depth * indent;
      final textCol = isSelected
          ? theme.listItem.textSelected
          : theme.listItem.text;
      final disclosureColor = widget.enabled
          ? textCol.withValues(alpha: 0.85)
          : textCol.withValues(alpha: 0.4);
      final Widget? customDisclosure = widget.disclosureBuilder?.call(
        context,
        BuiTreeRowIconContext(
          item: item,
          part: BuiTreeRowMarkPart.disclosure,
          icon: rowInfo.isExpanded
              ? BuiIcons.disclosureTriDown
              : BuiIcons.disclosureTriRight,
          size: metrics.iconSize,
          color: disclosureColor,
          selected: isSelected,
          expanded: rowInfo.isExpanded,
          hovered: isHovered,
          enabled: widget.enabled,
          depth: rowInfo.depth,
        ),
      );
      out.add(
        Positioned(
          key: ValueKey<String>('chevron_${item.id}'),
          left: chevronLeft,
          top: rowTop,
          width: indent,
          height: rowH,
          child: IgnorePointer(
            child: customDisclosure != null
                ? Center(child: customDisclosure)
                : TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: rowInfo.isExpanded ? 1.0 : 0.0),
                    duration: animationsEnabled
                        ? const Duration(milliseconds: 140)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext context, double factor, _) {
                      return CustomPaint(
                        painter: _BuiTreeChevronPainter(
                          openFactor: factor,
                          color: disclosureColor,
                          size: metrics.iconSize * 0.88,
                        ),
                      );
                    },
                  ),
          ),
        ),
      );
    }

    // Inline rename field, custom item icon widget, & row Semantics node
    final labelStart = hasAnyHierarchy && indent > 0.0
        ? pad + (rowInfo.depth + 1) * indent
        : pad + metrics.padX * 0.6;
    if (customIconWidget != null) {
      out.add(
        Positioned(
          key: ValueKey<String>('icon_${item.id}'),
          left: labelStart,
          top: rowTop,
          width: metrics.iconSize,
          height: rowH,
          child: IgnorePointer(child: Center(child: customIconWidget)),
        ),
      );
    }
    final hasIconSlot =
        customIconWidget != null || resolveBuiIcon(item.icon) != null;
    final textStart = hasIconSlot
        ? labelStart + metrics.iconSize + metrics.spaceX * 1.25
        : labelStart;
    final mainCellWidth = math.max(0.0, colsStartX - pad);

    if (isRenaming) {
      out.add(
        Positioned(
          key: ValueKey<String>('rename_${item.id}'),
          left: textStart,
          top: rowTop,
          width: math.max(40.0, colsStartX - textStart - 2.0),
          height: rowH,
          child: BuiInlineRenameField(
            initialText: item.label,
            onCommit: (String next) => _commitRename(item, next),
            onCancel: () {
              setState(() => _renamingItemId = null);
              _focusNode.requestFocus();
            },
          ),
        ),
      );
    } else if (mainCellWidth > 0) {
      final customActions = <CustomSemanticsAction, VoidCallback>{
        if (widget.enabled &&
            item.children.isNotEmpty) ...<CustomSemanticsAction, VoidCallback>{
          const CustomSemanticsAction(label: 'Expand/Collapse'): () =>
              _setExpanded(item, !rowInfo.isExpanded, recursive: false),
          const CustomSemanticsAction(label: 'Expand/Collapse All'): () =>
              _setExpanded(item, !rowInfo.isExpanded, recursive: true),
        },
        if (widget.enabled && widget.onRename != null)
          const CustomSemanticsAction(label: 'Rename'): () =>
              _beginRename(item),
        if (widget.enabled)
          for (final BuiTreeColumn col in widget.columns)
            CustomSemanticsAction(
              label: 'Toggle ${col.tooltip ?? col.key}',
            ): () => _applyFlagValue(
              item,
              col.key,
              !_flagOf(item, col.key),
              recordUndo: true,
            ),
      };

      out.add(
        Positioned(
          key: ValueKey<String>('sem_${item.id}'),
          left: pad,
          top: rowTop,
          width: mainCellWidth,
          height: rowH,
          child: Semantics(
            button: true,
            selected: isSelected,
            expanded: item.children.isNotEmpty ? rowInfo.isExpanded : null,
            enabled: widget.enabled,
            label: item.label,
            onTap: widget.enabled
                ? () => _selectItem(item, flatRows, metrics, viewportH)
                : null,
            customSemanticsActions: customActions,
            child: const SizedBox.expand(),
          ),
        ),
      );
    }

    // Restriction toggle column cells implementing BuiSweepToggleTarget
    for (var c = 0; c < widget.columns.length; c++) {
      final col = widget.columns[c];
      final flagVal = _flagOf(item, col.key);
      out.add(
        Positioned(
          key: ValueKey<String>('col_${item.id}_${col.key}'),
          left: colsStartX + c * colWidth,
          top: rowTop,
          width: colWidth,
          height: rowH,
          child: _BuiTreeRestrictionSweepCell(
            item: item,
            column: col,
            flagValue: flagVal,
            rowSelected: isSelected,
            enabled: widget.enabled,
            onApplySweep: (bool nextVal) =>
                _applyFlagValue(item, col.key, nextVal),
          ),
        ),
      );
    }

    return out;
  }
}

class _BuiTreeRestrictionSweepCell extends StatefulWidget {
  const _BuiTreeRestrictionSweepCell({
    required this.item,
    required this.column,
    required this.flagValue,
    required this.rowSelected,
    required this.enabled,
    required this.onApplySweep,
  });

  final BuiTreeItem item;
  final BuiTreeColumn column;
  final bool flagValue;
  final bool rowSelected;
  final bool enabled;
  final ValueChanged<bool> onApplySweep;

  @override
  State<_BuiTreeRestrictionSweepCell> createState() =>
      _BuiTreeRestrictionSweepCellState();
}

class _BuiTreeRestrictionSweepCellState
    extends State<_BuiTreeRestrictionSweepCell>
    implements BuiSweepToggleTarget {
  BuiPointerSweepArena? _arena;
  bool _hovered = false;

  @override
  String get sweepGroup => 'tree_col_${widget.column.key}';

  @override
  Rect? get globalSweepBounds {
    if (!mounted) return null;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  @override
  bool get sweepValue => widget.flagValue;

  @override
  void applySweepValue(bool newValue) {
    if (!widget.enabled) return;
    widget.onApplySweep(newValue);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextArena = BuiScope.read(context).sweepArena;
    if (!identical(_arena, nextArena)) {
      _arena?.unregisterToggleTarget(this);
      _arena = nextArena;
      _arena!.registerToggleTarget(this);
    }
  }

  @override
  void dispose() {
    _arena?.unregisterToggleTarget(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final visualActive = widget.column.invertVisual
        ? !widget.flagValue
        : widget.flagValue;
    final rawIcon = visualActive ? widget.column.iconOn : widget.column.iconOff;
    final resolvedIcon = resolveBuiIcon(rawIcon);

    // kit_views.c line 863: active = 217/255 (~0.85), restricted/dimmed = 115/255 (~0.45)
    var opacity = visualActive ? (217.0 / 255.0) : (115.0 / 255.0);
    if (_hovered && widget.enabled) {
      opacity = math.min(1.0, opacity + 0.15);
    }
    if (!widget.enabled) {
      opacity *= 0.5;
    }

    final baseColor = widget.rowSelected
        ? theme.listItem.textSelected
        : theme.text;

    return Semantics(
      button: true,
      toggled: visualActive,
      enabled: widget.enabled,
      label:
          '${widget.column.tooltip ?? widget.column.key} (${widget.item.label})',
      onTap: widget.enabled
          ? () {
              final scope = BuiScope.read(context);
              final prev = widget.flagValue;
              final next = !prev;
              widget.onApplySweep(next);
              scope.undoStack.recordChange<bool>(
                label: 'Toggle ${widget.column.key} (${widget.item.label})',
                before: prev,
                after: next,
                apply: widget.onApplySweep,
              );
            }
          : null,
      child: MouseRegion(
        onEnter: (PointerEnterEvent _) {
          setState(() => _hovered = true);
          final tip = widget.column.tooltip;
          if (tip != null && tip.isNotEmpty) {
            final bounds = globalSweepBounds;
            if (bounds != null) {
              BuiScope.read(context).scheduleTooltip(
                owner: this,
                anchorGlobalRect: bounds,
                text: tip,
              );
            }
          }
        },
        onExit: (PointerExitEvent _) {
          setState(() => _hovered = false);
          BuiScope.read(context).cancelTooltip(this);
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent event) {
            if (!widget.enabled || event.buttons != kPrimaryMouseButton) return;
            final scope = BuiScope.read(context);
            scope.cancelTooltip(this);
            scope.sweepArena.beginToggleSweep(
              initiator: this,
              newState: !widget.flagValue,
              globalPosition: event.position,
            );
          },
          onPointerMove: (PointerMoveEvent event) {
            if (!widget.enabled) return;
            BuiScope.read(context).sweepArena.updateToggleSweep(event.position);
          },
          onPointerUp: (PointerUpEvent _) {
            if (!widget.enabled) return;
            final scope = BuiScope.read(context);
            scope.sweepArena.endToggleSweep(scope.undoStack);
          },
          onPointerCancel: (PointerCancelEvent _) {
            final scope = BuiScope.read(context);
            scope.sweepArena.endToggleSweep(scope.undoStack, cancel: true);
          },
          child: resolvedIcon == null
              ? const SizedBox.expand()
              : ListenableBuilder(
                  listenable: BuiIconCache.instance,
                  builder: (BuildContext context, _) {
                    return CustomPaint(
                      painter: _BuiRestrictionIconPainter(
                        icon: resolvedIcon,
                        color: baseColor,
                        size: metrics.iconSize * 0.92,
                        opacity: opacity,
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _BuiRestrictionIconPainter extends CustomPainter {
  const _BuiRestrictionIconPainter({
    required this.icon,
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Object icon;
  final Color color;
  final double size;
  final double opacity;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final resolved = resolveBuiIcon(icon);
    if (resolved == null) return;
    BuiIconPainter.paint(
      canvas,
      icon: resolved,
      center: canvasSize.center(Offset.zero),
      size: size,
      themeTextColor: color,
      colorOverride: color,
      opacity: opacity,
    );
  }

  @override
  bool shouldRepaint(_BuiRestrictionIconPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.color != color ||
      oldDelegate.size != size ||
      oldDelegate.opacity != opacity;
}

class _BuiTreeChevronPainter extends CustomPainter {
  const _BuiTreeChevronPainter({
    required this.openFactor,
    required this.color,
    required this.size,
  });

  final double openFactor;
  final Color color;
  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    BuiWidgetPainter.paintPanelChevron(
      canvas,
      canvasSize.center(Offset.zero),
      size,
      color,
      openFactor,
    );
  }

  @override
  bool shouldRepaint(_BuiTreeChevronPainter oldDelegate) =>
      oldDelegate.openFactor != openFactor ||
      oldDelegate.color != color ||
      oldDelegate.size != size;
}

class _BuiTreeCanvasPainter extends CustomPainter {
  _BuiTreeCanvasPainter({
    required this.theme,
    required this.metrics,
    required this.flatRows,
    required this.selectedId,
    required this.hoveredRowIndex,
    required this.renamingItemId,
    required this.scrollOffset,
    required this.rowHeight,
    required this.pad,
    required this.indent,
    required this.rightGutter,
    required this.colsStartX,
    required this.hasAnyHierarchy,
    required this.customIconRows,
    required this.showZebraStripes,
    required this.showHierarchyLines,
    required this.enabled,
    required this.corners,
    required this.showFocusRing,
    required this.hiddenRowIndices,
  }) : super(repaint: BuiIconCache.instance);

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final List<_FlattenedTreeRow> flatRows;
  final String? selectedId;
  final int hoveredRowIndex;
  final String? renamingItemId;
  final double scrollOffset;
  final double rowHeight;
  final double pad;
  final double indent;
  final double rightGutter;
  final double colsStartX;
  final bool hasAnyHierarchy;
  final Set<int> customIconRows;
  final bool showZebraStripes;
  final bool showHierarchyLines;
  final bool enabled;
  final int corners;
  final bool showFocusRing;
  final Set<int> hiddenRowIndices;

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

    final rowH = rowHeight;
    final fullRowWidth = math.max(0.0, size.width - pad * 2.0 - rightGutter);

    final zebraPaint = Paint()..color = theme.fileRowAlternate;
    final guidePaint = Paint()..color = theme.text.withValues(alpha: 0.20);

    final firstVis = math.max(0, (scrollOffset / rowH).floor());
    final lastVis = math.min(
      flatRows.length - 1,
      ((scrollOffset + size.height) / rowH).ceil(),
    );

    for (var r = firstVis; r <= lastVis; r++) {
      final y = pad + r * rowH - scrollOffset;
      if (y + rowH < 0 || y > size.height) continue;

      // 1. Zebra stripe across full inner width on odd rows
      if (showZebraStripes && r.isOdd && theme.fileRowAlternate.a > 0) {
        canvas.drawRect(
          Rect.fromLTWH(clipRect.left, y, clipRect.width, rowH),
          zebraPaint,
        );
      }

      final rowInfo = flatRows[r];
      final item = rowInfo.item;
      final isSelected = item.id == selectedId;
      final isHovered = r == hoveredRowIndex;
      final rowRect = Rect.fromLTWH(pad, y, fullRowWidth, rowH);

      // 2. Selection / hover highlight
      final baseTextColor = BuiRowItemPainter.paintRowHighlight(
        canvas,
        rowRect,
        theme: theme,
        metrics: metrics,
        selected: isSelected,
        hovered: isHovered,
        enabled: enabled,
      );

      // 3. Vertical hierarchy guide lines under expanded parents (`kit_views.c` `guides`)
      if (showHierarchyLines && indent > 0.0 && rowInfo.depth > 0) {
        for (var d = 0; d < rowInfo.depth; d++) {
          final gx = (pad + d * indent + indent * 0.5).roundToDouble();
          canvas.drawRect(Rect.fromLTWH(gx, y, metrics.px, rowH), guidePaint);
        }
      }

      // 4. Category-tinted icon & item label
      final itemDimmed = hiddenRowIndices.contains(r);
      final opacityMul = (enabled ? 1.0 : 0.5) * (itemDimmed ? 0.52 : 1.0);
      var contentLeft = hasAnyHierarchy && indent > 0.0
          ? pad + (rowInfo.depth + 1) * indent
          : pad + metrics.padX * 0.6;

      final hasCustomIcon = customIconRows.contains(r);
      final resolvedIcon = hasCustomIcon ? null : resolveBuiIcon(item.icon);
      if (hasCustomIcon) {
        // Reserve identical slot width so label position matches built-in icons.
        contentLeft += metrics.iconSize + metrics.spaceX * 1.25;
      } else if (resolvedIcon != null) {
        final iconSz = metrics.iconSize;
        BuiIconPainter.paint(
          canvas,
          icon: resolvedIcon,
          center: Offset(contentLeft + iconSz * 0.5, rowRect.center.dy),
          size: iconSz,
          themeTextColor: baseTextColor,
          // Pass null colorOverride so Blender's 8 Outliner category tints apply!
          opacity: opacityMul,
        );
        contentLeft += iconSz + metrics.spaceX * 1.25;
      }

      if (item.id == renamingItemId) continue;

      final labelRight = math.min(rowRect.right, colsStartX - metrics.spaceX);
      if (labelRight > contentLeft) {
        final labelColor = itemDimmed
            ? baseTextColor.withValues(alpha: baseTextColor.a * 0.55)
            : baseTextColor;
        BuiTypography.paintText(
          canvas,
          item.label,
          Rect.fromLTRB(contentLeft, rowRect.top, labelRight, rowRect.bottom),
          metrics: metrics,
          color: labelColor,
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
  bool shouldRepaint(_BuiTreeCanvasPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      !listEquals(oldDelegate.flatRows, flatRows) ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.hoveredRowIndex != hoveredRowIndex ||
      oldDelegate.renamingItemId != renamingItemId ||
      oldDelegate.scrollOffset != scrollOffset ||
      oldDelegate.rowHeight != rowHeight ||
      oldDelegate.pad != pad ||
      oldDelegate.indent != indent ||
      oldDelegate.rightGutter != rightGutter ||
      oldDelegate.colsStartX != colsStartX ||
      oldDelegate.hasAnyHierarchy != hasAnyHierarchy ||
      !setEquals(oldDelegate.customIconRows, customIconRows) ||
      oldDelegate.showZebraStripes != showZebraStripes ||
      oldDelegate.showHierarchyLines != showHierarchyLines ||
      oldDelegate.enabled != enabled ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing ||
      !setEquals(oldDelegate.hiddenRowIndices, hiddenRowIndices);
}
