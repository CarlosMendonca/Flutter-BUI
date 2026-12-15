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

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../file_browser/bui_file_models.dart' show BuiFileEntry;
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Column specification for [BuiDataTable] (`blenderui-table` / Blender
/// Spreadsheet Editor parity).
class BuiTableColumn {
  const BuiTableColumn({
    required this.title,
    this.id,
    this.width = 120.0,
    this.minWidth = 48.0,
    this.pinned = false,
    this.numeric = false,
    this.sortable = true,
    this.resizable = true,
    this.cellText,
    this.cellBuilder,
    this.sortKeyExtractor,
    this.numericSortExtractor,
  });

  final String? id;
  final String title;
  final double width;
  final double minWidth;

  /// Freezes this column on the left side alongside the row-number gutter.
  final bool pinned;

  /// Right-aligns text and enables unboxed `Float64List` + `Int32List` fast sort.
  final bool numeric;

  final bool sortable;
  final bool resizable;

  /// Zero-widget-allocation text extractor rendered directly on `Canvas`.
  final String Function(int rowIndex)? cellText;

  /// Optional custom cell widget builder (instantiated *only* for visible rows).
  final Widget Function(BuildContext context, int rowIndex)? cellBuilder;

  /// Optional sort key extractor for custom types.
  final Comparable<Object> Function(int rowIndex)? sortKeyExtractor;

  /// Optional zero-boxing numeric key extractor for 1M+ row `Float64List` sort.
  final double Function(int rowIndex)? numericSortExtractor;
}

/// 1,000,000+ row Blender Spreadsheet Editor table (`blenderui-table` parity).
///
/// Features:
/// - Renders *only* visible rows (`firstVisible .. lastVisible`) in
///   `O(visibleRows)` per frame so **1,000,000+ rows** scroll smoothly at 120 Hz.
/// - Clickable column headers for ascending/descending indirect `Int32List`
///   index sorting (with unboxed `Float64List` iterative quicksort for numeric
///   columns).
/// - Draggable column resize dividers and left-pinned columns + row-number
///   gutter.
/// - Alternating `theme.fileRowAlternate` row stripes, View2D vertical &
///   horizontal scrollbars, multi-row range selection, and `Ctrl+C` TSV copy.
class BuiDataTable extends StatefulWidget {
  const BuiDataTable({
    super.key,
    required this.rowCount,
    required this.columns,
    this.rowHeight = 22.0,
    this.headerHeight = 24.0,
    this.showRowNumbers = true,
    this.selectable = true,
    this.selectedRows,
    this.onSelectionChanged,
    this.onRowActivated,
    this.filterQuery = '',
    this.semanticLabel,
  });

  final int rowCount;
  final List<BuiTableColumn> columns;
  final double rowHeight;
  final double headerHeight;
  final bool showRowNumbers;
  final bool selectable;
  final Set<int>? selectedRows;
  final ValueChanged<Set<int>>? onSelectionChanged;
  final ValueChanged<int>? onRowActivated;
  final String filterQuery;
  final String? semanticLabel;

  @override
  State<BuiDataTable> createState() => _BuiDataTableState();
}

class _BuiDataTableState extends State<BuiDataTable> {
  late List<double> _colWidths;

  int? _sortColIndex;
  bool _sortAscending = true;

  // Cached indirect row permutation (`null` when identity `0 .. rowCount - 1`).
  Int32List? _permutation;
  int _cachedPermRowCount = -1;
  int? _cachedPermSortCol;
  bool _cachedPermSortAsc = true;
  String _cachedPermFilter = '';

  double _verticalOffset = 0.0;
  double _horizontalOffset = 0.0;
  double _viewportWidth = 0.0;
  double _viewportHeight = 0.0;

  final Set<int> _internalSelection = <int>{};
  int _activeDisplayRow = -1;
  int _anchorDisplayRow = -1;
  DateTime? _lastClickTime;
  int? _lastClickedSourceRow;

  // Scrollbar interaction state
  bool _vScrollHover = false;
  bool _vScrollDrag = false;
  double _vDragStartMouse = 0.0;
  double _vDragStartOffset = 0.0;

  bool _hScrollHover = false;
  bool _hScrollDrag = false;
  double _hDragStartMouse = 0.0;
  double _hDragStartOffset = 0.0;

  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiDataTable');

  Set<int> get _effectiveSelection => widget.selectedRows ?? _internalSelection;

  @override
  void initState() {
    super.initState();
    _colWidths = <double>[
      for (final c in widget.columns) math.max(c.minWidth, c.width),
    ];
    _ensurePermutationUpToDate();
  }

  @override
  void didUpdateWidget(BuiDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.columns.length != _colWidths.length) {
      final nextWidths = <double>[];
      for (var i = 0; i < widget.columns.length; i++) {
        final col = widget.columns[i];
        nextWidths.add(
          i < _colWidths.length
              ? math.max(col.minWidth, _colWidths[i])
              : math.max(col.minWidth, col.width),
        );
      }
      _colWidths = nextWidths;
      if (_sortColIndex != null && _sortColIndex! >= widget.columns.length) {
        _sortColIndex = null;
      }
    }
    _ensurePermutationUpToDate();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  int get _displayRowCount => _permutation != null
      ? _permutation!.length
      : math.max(0, widget.rowCount);

  int _sourceRowAt(int displayRow) {
    final perm = _permutation;
    return perm != null ? perm[displayRow] : displayRow;
  }

  void _ensurePermutationUpToDate() {
    final cleanFilter = widget.filterQuery.trim().toLowerCase();
    if (_cachedPermRowCount == widget.rowCount &&
        _cachedPermSortCol == _sortColIndex &&
        _cachedPermSortAsc == _sortAscending &&
        _cachedPermFilter == cleanFilter) {
      return;
    }

    _cachedPermRowCount = widget.rowCount;
    _cachedPermSortCol = _sortColIndex;
    _cachedPermSortAsc = _sortAscending;
    _cachedPermFilter = cleanFilter;

    final n = math.max(0, widget.rowCount);
    if (n == 0) {
      _permutation = Int32List(0);
      return;
    }

    // Identity fast-path: zero allocations for 1,000,000+ unsorted/unfiltered rows!
    if (_sortColIndex == null && cleanFilter.isEmpty) {
      _permutation = null;
      return;
    }

    Int32List indices;
    if (cleanFilter.isEmpty) {
      indices = Int32List(n);
      for (var i = 0; i < n; i++) {
        indices[i] = i;
      }
    } else {
      final matched = <int>[];
      final cols = widget.columns;
      for (var r = 0; r < n; r++) {
        var rowMatches = false;
        for (var c = 0; c < cols.length; c++) {
          final txt = cols[c].cellText?.call(r);
          if (txt != null && txt.toLowerCase().contains(cleanFilter)) {
            rowMatches = true;
            break;
          }
        }
        if (rowMatches) {
          matched.add(r);
        }
      }
      indices = Int32List.fromList(matched);
    }

    final sortColIdx = _sortColIndex;
    if (sortColIdx != null &&
        sortColIdx >= 0 &&
        sortColIdx < widget.columns.length &&
        indices.length > 1) {
      final col = widget.columns[sortColIdx];
      if (col.numeric || col.numericSortExtractor != null) {
        _sortIndicesNumeric(indices, col, _sortAscending);
      } else {
        _sortIndicesComparable(indices, col, _sortAscending);
      }
    }

    _permutation = indices;
  }

  /// Unboxed `Float64List` + `Int32List` iterative 3-way/median-of-three
  /// quicksort — sorts 1,000,000 numeric rows in flat typed memory with zero
  /// heap-boxed `double` allocations.
  static void _sortIndicesNumeric(
    Int32List indices,
    BuiTableColumn col,
    bool ascending,
  ) {
    final len = indices.length;
    final keys = Float64List(len);
    final numFn = col.numericSortExtractor;
    final cmpFn = col.sortKeyExtractor;
    final txtFn = col.cellText;

    for (var i = 0; i < len; i++) {
      final row = indices[i];
      double v;
      if (numFn != null) {
        v = numFn(row);
      } else if (cmpFn != null) {
        final k = cmpFn(row);
        v = k is num ? k.toDouble() : 0.0;
      } else if (txtFn != null) {
        v = double.tryParse(txtFn(row).trim()) ?? double.nan;
      } else {
        v = row.toDouble();
      }
      if (v.isNaN) {
        v = double.infinity;
      }
      keys[i] = ascending ? v : -v;
    }

    // Iterative quicksort with insertion-sort cutoff
    final stackLo = Int32List(64);
    final stackHi = Int32List(64);
    var sp = 0;
    stackLo[sp] = 0;
    stackHi[sp] = len - 1;
    sp++;

    while (sp > 0) {
      sp--;
      var lo = stackLo[sp];
      var hi = stackHi[sp];

      while (hi - lo > 16) {
        final mid = (lo + hi) >> 1;
        // Median-of-three pivot
        if (keys[mid] < keys[lo]) {
          _swapNum(indices, keys, lo, mid);
        }
        if (keys[hi] < keys[lo]) {
          _swapNum(indices, keys, lo, hi);
        }
        if (keys[mid] < keys[hi]) {
          _swapNum(indices, keys, mid, hi);
        }
        final pivotKey = keys[hi];
        final pivotRow = indices[hi];

        var i = lo;
        var j = hi;
        while (i <= j) {
          while (keys[i] < pivotKey ||
              (keys[i] == pivotKey && indices[i] < pivotRow)) {
            i++;
          }
          while (keys[j] > pivotKey ||
              (keys[j] == pivotKey && indices[j] > pivotRow)) {
            j--;
          }
          if (i <= j) {
            _swapNum(indices, keys, i, j);
            i++;
            j--;
          }
        }

        if (j - lo < hi - i) {
          if (i < hi) {
            stackLo[sp] = i;
            stackHi[sp] = hi;
            sp++;
          }
          hi = j;
        } else {
          if (lo < j) {
            stackLo[sp] = lo;
            stackHi[sp] = j;
            sp++;
          }
          lo = i;
        }
      }

      // Insertion sort small partition `lo .. hi`
      for (var i = lo + 1; i <= hi; i++) {
        final kVal = keys[i];
        final rVal = indices[i];
        var j = i - 1;
        while (j >= lo &&
            (keys[j] > kVal || (keys[j] == kVal && indices[j] > rVal))) {
          keys[j + 1] = keys[j];
          indices[j + 1] = indices[j];
          j--;
        }
        keys[j + 1] = kVal;
        indices[j + 1] = rVal;
      }
    }
  }

  static void _swapNum(Int32List indices, Float64List keys, int a, int b) {
    final tk = keys[a];
    keys[a] = keys[b];
    keys[b] = tk;
    final ti = indices[a];
    indices[a] = indices[b];
    indices[b] = ti;
  }

  static void _sortIndicesComparable(
    Int32List indices,
    BuiTableColumn col,
    bool ascending,
  ) {
    final list = indices.toList(growable: false);
    final keyFn = col.sortKeyExtractor;
    final txtFn = col.cellText;
    final sign = ascending ? 1 : -1;

    if (keyFn != null) {
      list.sort((int a, int b) {
        final cmp = keyFn(a).compareTo(keyFn(b));
        return cmp != 0 ? cmp * sign : a.compareTo(b);
      });
    } else if (txtFn != null) {
      list.sort((int a, int b) {
        final cmp = BuiFileEntry.compareNatural(txtFn(a), txtFn(b));
        return cmp != 0 ? cmp * sign : a.compareTo(b);
      });
    }
    for (var i = 0; i < list.length; i++) {
      indices[i] = list[i];
    }
  }

  void _toggleColumnSort(int colIndex) {
    if (!widget.columns[colIndex].sortable) return;
    setState(() {
      if (_sortColIndex != colIndex) {
        _sortColIndex = colIndex;
        _sortAscending = true;
      } else if (_sortAscending) {
        _sortAscending = false;
      } else {
        _sortColIndex = null;
        _sortAscending = true;
      }
      _ensurePermutationUpToDate();
    });
  }

  void _updateSelection(Set<int> nextSelection) {
    if (widget.selectedRows == null) {
      _internalSelection
        ..clear()
        ..addAll(nextSelection);
    }
    widget.onSelectionChanged?.call(Set<int>.unmodifiable(nextSelection));
  }

  void _handleRowClick(
    int displayRow, {
    required bool shift,
    required bool ctrl,
  }) {
    if (!widget.selectable) return;
    if (displayRow < 0 || displayRow >= _displayRowCount) return;
    final sourceRow = _sourceRowAt(displayRow);

    final now = DateTime.now();
    final isDoubleClick =
        _lastClickedSourceRow == sourceRow &&
        _lastClickTime != null &&
        now.difference(_lastClickTime!) < const Duration(milliseconds: 350);
    _lastClickedSourceRow = sourceRow;
    _lastClickTime = now;

    if (isDoubleClick) {
      widget.onRowActivated?.call(sourceRow);
    }

    final nextSel = Set<int>.of(_effectiveSelection);
    if (shift && _anchorDisplayRow >= 0) {
      final lo = math.min(_anchorDisplayRow, displayRow);
      final hi = math.max(_anchorDisplayRow, displayRow);
      if (!ctrl) nextSel.clear();
      // Cap single Shift+Click range expansion to 100,000 rows for safety.
      final cappedHi = math.min(hi, lo + 100000);
      for (var r = lo; r <= cappedHi; r++) {
        nextSel.add(_sourceRowAt(r));
      }
    } else if (ctrl) {
      if (!nextSel.remove(sourceRow)) {
        nextSel.add(sourceRow);
      }
      _anchorDisplayRow = displayRow;
    } else {
      nextSel
        ..clear()
        ..add(sourceRow);
      _anchorDisplayRow = displayRow;
    }

    setState(() {
      _activeDisplayRow = displayRow;
      _updateSelection(nextSel);
    });
    _focusNode.requestFocus();
  }

  Future<void> _copySelectionAsTsv() async {
    final sel = _effectiveSelection;
    if (sel.isEmpty) return;

    // Preserve current visual order for up to 10,000 selected rows.
    final orderedSourceRows = <int>[];
    if (sel.length <= 2000 && _displayRowCount <= 50000) {
      for (var d = 0; d < _displayRowCount; d++) {
        final s = _sourceRowAt(d);
        if (sel.contains(s)) {
          orderedSourceRows.add(s);
        }
      }
    } else {
      final sorted = sel.take(10000).toList()..sort();
      orderedSourceRows.addAll(sorted);
    }

    final sb = StringBuffer();
    // Header line
    for (var c = 0; c < widget.columns.length; c++) {
      if (c > 0) sb.write('\t');
      sb.write(_sanitizeTsvCell(widget.columns[c].title));
    }
    sb.writeln();

    for (final row in orderedSourceRows) {
      for (var c = 0; c < widget.columns.length; c++) {
        if (c > 0) sb.write('\t');
        final cellVal = widget.columns[c].cellText?.call(row) ?? '';
        sb.write(_sanitizeTsvCell(cellVal));
      }
      sb.writeln();
    }

    await Clipboard.setData(ClipboardData(text: sb.toString()));
  }

  static String _sanitizeTsvCell(String raw) =>
      raw.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');

  double _rowGutterWidth(BuiMetrics metrics) {
    if (!widget.showRowNumbers) return 0.0;
    final maxIdx = math.max(0, widget.rowCount - 1);
    final digits = math.max(3, maxIdx.toString().length);
    return ((digits * 7.2 + 16.0) * metrics.scale).roundToDouble();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (BuiScope.read(context).activeInlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }

    final hw = HardwareKeyboard.instance;
    final ctrl = hw.isControlPressed || hw.isMetaPressed;
    final shift = hw.isShiftPressed;
    final alt = hw.isAltPressed;
    final key = event.logicalKey;

    if (ctrl && !alt && key == LogicalKeyboardKey.keyC) {
      unawaited(_copySelectionAsTsv());
      return KeyEventResult.handled;
    }

    if (alt && key == LogicalKeyboardKey.keyA && widget.selectable) {
      setState(() {
        _updateSelection(<int>{});
      });
      return KeyEventResult.handled;
    }

    final metrics = BuiScope.read(context).metrics;
    final rowH = (widget.rowHeight * metrics.scale).roundToDouble();
    final maxV = math.max(0.0, _displayRowCount * rowH - _viewportHeight);
    final visibleCount = math.max(1, (_viewportHeight / rowH).floor());

    void moveActiveRow(int nextDisplayRow) {
      if (_displayRowCount <= 0) return;
      final clamped = nextDisplayRow.clamp(0, _displayRowCount - 1);
      _handleRowClick(clamped, shift: shift, ctrl: false);
      final rowTop = clamped * rowH;
      final rowBot = rowTop + rowH;
      if (rowTop < _verticalOffset) {
        setState(() => _verticalOffset = rowTop.clamp(0.0, maxV));
      } else if (rowBot > _verticalOffset + _viewportHeight) {
        setState(
          () => _verticalOffset = (rowBot - _viewportHeight).clamp(0.0, maxV),
        );
      }
    }

    switch (key) {
      case LogicalKeyboardKey.arrowDown:
        moveActiveRow(_activeDisplayRow < 0 ? 0 : _activeDisplayRow + 1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        moveActiveRow(_activeDisplayRow <= 0 ? 0 : _activeDisplayRow - 1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.pageDown:
        moveActiveRow(
          (_activeDisplayRow < 0 ? 0 : _activeDisplayRow) + visibleCount,
        );
        return KeyEventResult.handled;
      case LogicalKeyboardKey.pageUp:
        moveActiveRow(
          (_activeDisplayRow < 0 ? 0 : _activeDisplayRow) - visibleCount,
        );
        return KeyEventResult.handled;
      case LogicalKeyboardKey.home:
        moveActiveRow(0);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.end:
        moveActiveRow(_displayRowCount - 1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
        if (_activeDisplayRow >= 0 && _activeDisplayRow < _displayRowCount) {
          widget.onRowActivated?.call(_sourceRowAt(_activeDisplayRow));
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    _ensurePermutationUpToDate();
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.read(context).metrics;

    final rowH = math.max(
      14.0,
      (widget.rowHeight * metrics.scale).roundToDouble(),
    );
    final headerH = math.max(
      18.0,
      (widget.headerHeight * metrics.scale).roundToDouble(),
    );
    final gutterW = _rowGutterWidth(metrics);

    // Partition columns into left-pinned vs horizontally scrollable
    final pinnedIndices = <int>[];
    final scrollIndices = <int>[];
    for (var i = 0; i < widget.columns.length; i++) {
      if (widget.columns[i].pinned) {
        pinnedIndices.add(i);
      } else {
        scrollIndices.add(i);
      }
    }

    var pinnedColsWidth = 0.0;
    for (final idx in pinnedIndices) {
      pinnedColsWidth += (_colWidths[idx] * metrics.scale).roundToDouble();
    }
    final frozenLeftWidth = gutterW + pinnedColsWidth;

    var scrollableColsWidth = 0.0;
    for (final idx in scrollIndices) {
      scrollableColsWidth += (_colWidths[idx] * metrics.scale).roundToDouble();
    }

    return Semantics(
      container: true,
      label:
          widget.semanticLabel ??
          'Spreadsheet Data Table ($_displayRowCount rows)',
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: ColoredBox(
          color: theme.fileBack,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final totalW = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 640.0;
              final totalH = constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 360.0;
              final bodyH = math.max(0.0, totalH - headerH - metrics.px);
              final rightPaneW = math.max(0.0, totalW - frozenLeftWidth);

              _viewportWidth = rightPaneW;
              _viewportHeight = bodyH;

              final maxV = math.max(
                0.0,
                _displayRowCount * rowH - _viewportHeight,
              );
              final maxH = math.max(0.0, scrollableColsWidth - _viewportWidth);

              if (_verticalOffset > maxV) _verticalOffset = maxV;
              if (_horizontalOffset > maxH) _horizontalOffset = maxH;

              final firstVis = _displayRowCount == 0
                  ? 0
                  : (_verticalOffset / rowH).floor().clamp(
                      0,
                      _displayRowCount - 1,
                    );
              final lastVis = _displayRowCount == 0
                  ? -1
                  : ((_verticalOffset + bodyH) / rowH).ceil().clamp(
                      0,
                      _displayRowCount - 1,
                    );

              // Build custom widget overlays ONLY for visible cells with `cellBuilder != null`.
              final customCellWidgets = <Widget>[];
              final hasAnyCustomBuilder = widget.columns.any(
                (BuiTableColumn c) => c.cellBuilder != null,
              );
              if (hasAnyCustomBuilder && lastVis >= firstVis) {
                for (var visRow = firstVis; visRow <= lastVis; visRow++) {
                  final sourceRow = _sourceRowAt(visRow);
                  final y = visRow * rowH - _verticalOffset;

                  var pinX = gutterW;
                  for (final colIdx in pinnedIndices) {
                    final cw = (_colWidths[colIdx] * metrics.scale)
                        .roundToDouble();
                    final builder = widget.columns[colIdx].cellBuilder;
                    if (builder != null) {
                      customCellWidgets.add(
                        Positioned(
                          key: ValueKey<String>('p_${visRow}_$colIdx'),
                          left: pinX,
                          top: y,
                          width: cw,
                          height: rowH,
                          child: IgnorePointer(
                            ignoring: false,
                            child: builder(context, sourceRow),
                          ),
                        ),
                      );
                    }
                    pinX += cw;
                  }

                  var scrX = frozenLeftWidth - _horizontalOffset;
                  for (final colIdx in scrollIndices) {
                    final cw = (_colWidths[colIdx] * metrics.scale)
                        .roundToDouble();
                    final builder = widget.columns[colIdx].cellBuilder;
                    if (builder != null &&
                        scrX + cw > frozenLeftWidth &&
                        scrX < totalW) {
                      customCellWidgets.add(
                        Positioned(
                          key: ValueKey<String>('s_${visRow}_$colIdx'),
                          left: scrX,
                          top: y,
                          width: cw,
                          height: rowH,
                          child: builder(context, sourceRow),
                        ),
                      );
                    }
                    scrX += cw;
                  }
                }
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. Pinned + Scrollable Column Header Bar
                  SizedBox(
                    height: headerH,
                    child: _buildHeaderRow(
                      theme: theme,
                      metrics: metrics,
                      gutterW: gutterW,
                      pinnedIndices: pinnedIndices,
                      scrollIndices: scrollIndices,
                      frozenLeftWidth: frozenLeftWidth,
                      totalW: totalW,
                    ),
                  ),
                  Container(height: metrics.px, color: theme.panelOutline),
                  // 2. Virtualized 1M+ Row Spreadsheet Viewport
                  Expanded(
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerSignal: (PointerSignalEvent event) {
                        if (event is PointerScrollEvent) {
                          GestureBinding.instance.pointerSignalResolver
                              .register(event, (PointerSignalEvent resolved) {
                                final s = resolved as PointerScrollEvent;
                                final shiftHeld =
                                    HardwareKeyboard.instance.isShiftPressed;
                                setState(() {
                                  if (shiftHeld &&
                                      s.scrollDelta.dx == 0 &&
                                      s.scrollDelta.dy != 0) {
                                    _horizontalOffset =
                                        (_horizontalOffset + s.scrollDelta.dy)
                                            .clamp(0.0, maxH);
                                  } else {
                                    _verticalOffset =
                                        (_verticalOffset + s.scrollDelta.dy)
                                            .clamp(0.0, maxV);
                                    _horizontalOffset =
                                        (_horizontalOffset + s.scrollDelta.dx)
                                            .clamp(0.0, maxH);
                                  }
                                });
                              });
                        }
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (TapUpDetails details) {
                          final tappedVisRow =
                              ((_verticalOffset + details.localPosition.dy) /
                                      rowH)
                                  .floor();
                          if (tappedVisRow >= 0 &&
                              tappedVisRow < _displayRowCount) {
                            final hw = HardwareKeyboard.instance;
                            _handleRowClick(
                              tappedVisRow,
                              shift: hw.isShiftPressed,
                              ctrl: hw.isControlPressed || hw.isMetaPressed,
                            );
                          } else {
                            _focusNode.requestFocus();
                          }
                        },
                        onPanUpdate: (DragUpdateDetails d) {
                          setState(() {
                            _verticalOffset = (_verticalOffset - d.delta.dy)
                                .clamp(0.0, maxV);
                            _horizontalOffset = (_horizontalOffset - d.delta.dx)
                                .clamp(0.0, maxH);
                          });
                        },
                        child: ClipRect(
                          child: Stack(
                            clipBehavior: Clip.hardEdge,
                            children: <Widget>[
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _SpreadsheetBodyPainter(
                                    displayRowCount: _displayRowCount,
                                    firstVisible: firstVis,
                                    lastVisible: lastVis,
                                    sourceRowAt: _sourceRowAt,
                                    permutation: _permutation,
                                    columns: widget.columns,
                                    colWidths: List<double>.of(_colWidths),
                                    pinnedIndices: pinnedIndices,
                                    scrollIndices: scrollIndices,
                                    gutterWidth: gutterW,
                                    frozenLeftWidth: frozenLeftWidth,
                                    rowHeight: rowH,
                                    verticalOffset: _verticalOffset,
                                    horizontalOffset: _horizontalOffset,
                                    selectedRows: Set<int>.of(
                                      _effectiveSelection,
                                    ),
                                    activeDisplayRow: _activeDisplayRow,
                                    theme: theme,
                                    metrics: metrics,
                                  ),
                                ),
                              ),
                              ...customCellWidgets,
                              if (maxV > 0.5)
                                Positioned(
                                  top: 2.0,
                                  bottom: maxH > 0.5 ? 11.0 : 2.0,
                                  right: 2.0,
                                  width: (7.0 * metrics.scale).roundToDouble(),
                                  child: _buildVerticalScrollbar(
                                    theme: theme,
                                    metrics: metrics,
                                    trackHeight: math.max(
                                      8.0,
                                      bodyH - (maxH > 0.5 ? 13.0 : 4.0),
                                    ),
                                    maxV: maxV,
                                  ),
                                ),
                              if (maxH > 0.5)
                                Positioned(
                                  left: frozenLeftWidth + 2.0,
                                  right: maxV > 0.5 ? 11.0 : 2.0,
                                  bottom: 2.0,
                                  height: (7.0 * metrics.scale).roundToDouble(),
                                  child: _buildHorizontalScrollbar(
                                    theme: theme,
                                    metrics: metrics,
                                    trackWidth: math.max(
                                      8.0,
                                      rightPaneW - (maxV > 0.5 ? 13.0 : 4.0),
                                    ),
                                    scrollableWidth: scrollableColsWidth,
                                    maxH: maxH,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required double gutterW,
    required List<int> pinnedIndices,
    required List<int> scrollIndices,
    required double frozenLeftWidth,
    required double totalW,
  }) {
    Widget buildColHeader(int colIdx) {
      final col = widget.columns[colIdx];
      final w = (_colWidths[colIdx] * metrics.scale).roundToDouble();
      final isSorted = _sortColIndex == colIdx;

      return SizedBox(
        width: w,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Semantics(
              button: col.sortable,
              selected: isSorted,
              label: 'Column ${col.title}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: col.sortable ? () => _toggleColumnSort(colIdx) : null,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: metrics.padX),
                  child: Row(
                    mainAxisAlignment: col.numeric
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          col.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: isSorted ? theme.textHi : theme.text,
                            bold: true,
                          ),
                        ),
                      ),
                      if (isSorted) ...<Widget>[
                        SizedBox(width: metrics.spaceX * 0.8),
                        BuiIcon(
                          _sortAscending ? BuiIcons.triaUp : BuiIcons.triaDown,
                          size: metrics.iconSize * 0.72,
                          color: theme.textHi,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 6.0 * metrics.scale,
              child: col.resizable
                  ? MouseRegion(
                      cursor: SystemMouseCursors.resizeColumn,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragUpdate: (DragUpdateDetails d) {
                          setState(() {
                            _colWidths[colIdx] = math.max(
                              col.minWidth,
                              _colWidths[colIdx] + d.delta.dx / metrics.scale,
                            );
                          });
                        },
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: metrics.px,
                            color: theme.panelOutline,
                          ),
                        ),
                      ),
                    )
                  : Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: metrics.px,
                        color: theme.panelOutline,
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return ColoredBox(
      color: theme.fileHeader,
      child: Row(
        children: <Widget>[
          // Frozen left header (gutter + pinned columns)
          SizedBox(
            width: frozenLeftWidth,
            child: Row(
              children: <Widget>[
                if (gutterW > 0)
                  Container(
                    width: gutterW,
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.symmetric(
                      horizontal: metrics.padX * 0.75,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: theme.panelOutline,
                          width: metrics.px,
                        ),
                      ),
                    ),
                    child: Text(
                      '#',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.text.withValues(alpha: 0.6),
                        bold: true,
                      ),
                    ),
                  ),
                for (final colIdx in pinnedIndices) buildColHeader(colIdx),
              ],
            ),
          ),
          // Horizontally scrolled header columns
          Expanded(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: 0.0,
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(-_horizontalOffset, 0.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (final colIdx in scrollIndices)
                        buildColHeader(colIdx),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalScrollbar({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required double trackHeight,
    required double maxV,
  }) {
    final contentH = _viewportHeight + maxV;
    final minThumb = math.min(24.0 * metrics.scale, trackHeight * 0.5);
    final thumbH = math.max(
      minThumb,
      trackHeight * (_viewportHeight / contentH),
    );
    final availTrack = math.max(1.0, trackHeight - thumbH);
    final thumbTop = availTrack * (_verticalOffset / maxV).clamp(0.0, 1.0);

    return Semantics(
      slider: true,
      label: 'Table Vertical Scrollbar',
      child: MouseRegion(
        onEnter: (_) => setState(() => _vScrollHover = true),
        onExit: (_) => setState(() => _vScrollHover = false),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent ev) {
            final y = ev.localPosition.dy;
            if (y < thumbTop || y > thumbTop + thumbH) {
              final frac = ((y - thumbH * 0.5) / availTrack).clamp(0.0, 1.0);
              setState(() => _verticalOffset = frac * maxV);
            }
            setState(() {
              _vScrollDrag = true;
              _vDragStartMouse = y;
              _vDragStartOffset = _verticalOffset;
            });
          },
          onPointerMove: (PointerMoveEvent ev) {
            if (!_vScrollDrag) return;
            final dy = ev.localPosition.dy - _vDragStartMouse;
            setState(() {
              _verticalOffset = (_vDragStartOffset + (dy / availTrack) * maxV)
                  .clamp(0.0, maxV);
            });
          },
          onPointerUp: (_) => setState(() => _vScrollDrag = false),
          onPointerCancel: (_) => setState(() => _vScrollDrag = false),
          child: CustomPaint(
            painter: _TableScrollbarPainter(
              axis: Axis.vertical,
              thumbStart: thumbTop,
              thumbLength: thumbH,
              active: _vScrollHover || _vScrollDrag,
              theme: theme,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalScrollbar({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required double trackWidth,
    required double scrollableWidth,
    required double maxH,
  }) {
    final minThumb = math.min(24.0 * metrics.scale, trackWidth * 0.5);
    final thumbW = math.max(
      minThumb,
      trackWidth * (_viewportWidth / math.max(1.0, scrollableWidth)),
    );
    final availTrack = math.max(1.0, trackWidth - thumbW);
    final thumbLeft = availTrack * (_horizontalOffset / maxH).clamp(0.0, 1.0);

    return Semantics(
      slider: true,
      label: 'Table Horizontal Scrollbar',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hScrollHover = true),
        onExit: (_) => setState(() => _hScrollHover = false),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent ev) {
            final x = ev.localPosition.dx;
            if (x < thumbLeft || x > thumbLeft + thumbW) {
              final frac = ((x - thumbW * 0.5) / availTrack).clamp(0.0, 1.0);
              setState(() => _horizontalOffset = frac * maxH);
            }
            setState(() {
              _hScrollDrag = true;
              _hDragStartMouse = x;
              _hDragStartOffset = _horizontalOffset;
            });
          },
          onPointerMove: (PointerMoveEvent ev) {
            if (!_hScrollDrag) return;
            final dx = ev.localPosition.dx - _hDragStartMouse;
            setState(() {
              _horizontalOffset = (_hDragStartOffset + (dx / availTrack) * maxH)
                  .clamp(0.0, maxH);
            });
          },
          onPointerUp: (_) => setState(() => _hScrollDrag = false),
          onPointerCancel: (_) => setState(() => _hScrollDrag = false),
          child: CustomPaint(
            painter: _TableScrollbarPainter(
              axis: Axis.horizontal,
              thumbStart: thumbLeft,
              thumbLength: thumbW,
              active: _hScrollHover || _hScrollDrag,
              theme: theme,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpreadsheetBodyPainter extends CustomPainter {
  const _SpreadsheetBodyPainter({
    required this.displayRowCount,
    required this.firstVisible,
    required this.lastVisible,
    required this.sourceRowAt,
    required this.permutation,
    required this.columns,
    required this.colWidths,
    required this.pinnedIndices,
    required this.scrollIndices,
    required this.gutterWidth,
    required this.frozenLeftWidth,
    required this.rowHeight,
    required this.verticalOffset,
    required this.horizontalOffset,
    required this.selectedRows,
    required this.activeDisplayRow,
    required this.theme,
    required this.metrics,
  });

  final int displayRowCount;
  final int firstVisible;
  final int lastVisible;
  final int Function(int displayRow) sourceRowAt;
  final Int32List? permutation;
  final List<BuiTableColumn> columns;
  final List<double> colWidths;
  final List<int> pinnedIndices;
  final List<int> scrollIndices;
  final double gutterWidth;
  final double frozenLeftWidth;
  final double rowHeight;
  final double verticalOffset;
  final double horizontalOffset;
  final Set<int> selectedRows;
  final int activeDisplayRow;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final altPaint = Paint()..color = theme.fileRowAlternate;
    final selPaint = Paint()..color = theme.listItem.innerSelected;
    final gridPaint = Paint()
      ..color = theme.panelOutline.withValues(alpha: 0.45)
      ..strokeWidth = metrics.px;
    final gutterBgPaint = Paint()..color = theme.fileHeader;

    // 1. Paint scrollable right pane first (clipped to `frozenLeftWidth .. width`)
    if (size.width > frozenLeftWidth) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(frozenLeftWidth, 0, size.width, size.height),
      );

      for (var visRow = firstVisible; visRow <= lastVisible; visRow++) {
        final sourceRow = sourceRowAt(visRow);
        final y = visRow * rowHeight - verticalOffset;
        final rowRect = Rect.fromLTWH(
          frozenLeftWidth,
          y,
          size.width - frozenLeftWidth,
          rowHeight,
        );

        final isSelected = selectedRows.contains(sourceRow);
        if (isSelected) {
          canvas.drawRect(rowRect, selPaint);
        } else if (visRow.isOdd) {
          canvas.drawRect(rowRect, altPaint);
        }

        final textColor = isSelected ? theme.textHi : theme.fileText;
        var colLeft = frozenLeftWidth - horizontalOffset;
        for (final colIdx in scrollIndices) {
          final cw = (colWidths[colIdx] * metrics.scale).roundToDouble();
          if (colLeft + cw >= frozenLeftWidth && colLeft <= size.width) {
            final col = columns[colIdx];
            if (col.cellBuilder == null && col.cellText != null) {
              final text = col.cellText!(sourceRow);
              BuiTypography.paintText(
                canvas,
                text,
                Rect.fromLTWH(
                  colLeft + metrics.padX,
                  y,
                  math.max(0.0, cw - metrics.padX * 2),
                  rowHeight,
                ),
                metrics: metrics,
                color: textColor,
                align: col.numeric ? TextAlign.right : TextAlign.left,
              );
            }
          }
          colLeft += cw;
        }
      }

      // Vertical column gridlines in scrollable pane
      var gridX = frozenLeftWidth - horizontalOffset;
      for (final colIdx in scrollIndices) {
        gridX += (colWidths[colIdx] * metrics.scale).roundToDouble();
        if (gridX >= frozenLeftWidth && gridX <= size.width) {
          canvas.drawLine(
            Offset(gridX, 0),
            Offset(gridX, size.height),
            gridPaint,
          );
        }
      }
      canvas.restore();
    }

    // 2. Paint frozen left pane (row-number gutter + pinned columns)
    if (frozenLeftWidth > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, frozenLeftWidth, size.height));
      canvas.drawRect(
        Rect.fromLTWH(0, 0, frozenLeftWidth, size.height),
        Paint()..color = theme.fileBack,
      );
      if (gutterWidth > 0) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, gutterWidth, size.height),
          gutterBgPaint,
        );
      }

      for (var visRow = firstVisible; visRow <= lastVisible; visRow++) {
        final sourceRow = sourceRowAt(visRow);
        final y = visRow * rowHeight - verticalOffset;
        final isSelected = selectedRows.contains(sourceRow);

        if (pinnedIndices.isNotEmpty) {
          final pinRect = Rect.fromLTWH(
            gutterWidth,
            y,
            frozenLeftWidth - gutterWidth,
            rowHeight,
          );
          if (isSelected) {
            canvas.drawRect(pinRect, selPaint);
          } else if (visRow.isOdd) {
            canvas.drawRect(pinRect, altPaint);
          }
        }

        if (gutterWidth > 0) {
          if (isSelected) {
            canvas.drawRect(
              Rect.fromLTWH(0, y, gutterWidth, rowHeight),
              Paint()
                ..color = theme.listItem.innerSelected.withValues(alpha: 0.45),
            );
          }
          BuiTypography.paintText(
            canvas,
            '$sourceRow',
            Rect.fromLTWH(
              metrics.padX * 0.5,
              y,
              math.max(0.0, gutterWidth - metrics.padX * 1.25),
              rowHeight,
            ),
            metrics: metrics,
            color: isSelected
                ? theme.textHi
                : theme.fileText.withValues(alpha: 0.58),
            align: TextAlign.right,
          );
        }

        final textColor = isSelected ? theme.textHi : theme.fileText;
        var pinX = gutterWidth;
        for (final colIdx in pinnedIndices) {
          final cw = (colWidths[colIdx] * metrics.scale).roundToDouble();
          final col = columns[colIdx];
          if (col.cellBuilder == null && col.cellText != null) {
            BuiTypography.paintText(
              canvas,
              col.cellText!(sourceRow),
              Rect.fromLTWH(
                pinX + metrics.padX,
                y,
                math.max(0.0, cw - metrics.padX * 2),
                rowHeight,
              ),
              metrics: metrics,
              color: textColor,
              align: col.numeric ? TextAlign.right : TextAlign.left,
            );
          }
          pinX += cw;
        }
      }

      if (gutterWidth > 0) {
        canvas.drawLine(
          Offset(gutterWidth, 0),
          Offset(gutterWidth, size.height),
          gridPaint,
        );
      }
      var pinGridX = gutterWidth;
      for (final colIdx in pinnedIndices) {
        pinGridX += (colWidths[colIdx] * metrics.scale).roundToDouble();
        canvas.drawLine(
          Offset(pinGridX, 0),
          Offset(pinGridX, size.height),
          gridPaint,
        );
      }
      canvas.restore();

      // Pinned divider crisp border
      canvas.drawLine(
        Offset(frozenLeftWidth, 0),
        Offset(frozenLeftWidth, size.height),
        Paint()
          ..color = theme.panelOutline
          ..strokeWidth = metrics.px,
      );
    }

    // Active keyboard focus outline on `_activeDisplayRow`
    if (activeDisplayRow >= firstVisible && activeDisplayRow <= lastVisible) {
      final y = activeDisplayRow * rowHeight - verticalOffset;
      canvas.drawRect(
        Rect.fromLTWH(
          metrics.px * 0.5,
          y + metrics.px * 0.5,
          size.width - metrics.px,
          rowHeight - metrics.px,
        ),
        Paint()
          ..color = theme.radio.innerSelected.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = metrics.px,
      );
    }
  }

  @override
  bool shouldRepaint(_SpreadsheetBodyPainter oldDelegate) =>
      oldDelegate.displayRowCount != displayRowCount ||
      oldDelegate.firstVisible != firstVisible ||
      oldDelegate.lastVisible != lastVisible ||
      !identical(oldDelegate.permutation, permutation) ||
      !listEquals(oldDelegate.columns, columns) ||
      !listEquals(oldDelegate.colWidths, colWidths) ||
      !listEquals(oldDelegate.pinnedIndices, pinnedIndices) ||
      !listEquals(oldDelegate.scrollIndices, scrollIndices) ||
      oldDelegate.gutterWidth != gutterWidth ||
      oldDelegate.frozenLeftWidth != frozenLeftWidth ||
      oldDelegate.rowHeight != rowHeight ||
      oldDelegate.verticalOffset != verticalOffset ||
      oldDelegate.horizontalOffset != horizontalOffset ||
      !setEquals(oldDelegate.selectedRows, selectedRows) ||
      oldDelegate.activeDisplayRow != activeDisplayRow ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _TableScrollbarPainter extends CustomPainter {
  const _TableScrollbarPainter({
    required this.axis,
    required this.thumbStart,
    required this.thumbLength,
    required this.active,
    required this.theme,
  });

  final Axis axis;
  final double thumbStart;
  final double thumbLength;
  final bool active;
  final BuiThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rad = Radius.circular(
      (axis == Axis.vertical ? size.width : size.height) * 0.5,
    );
    if (active && theme.scroll.inner.a > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, rad),
        Paint()..color = theme.scroll.inner,
      );
    }
    final thumbRect = axis == Axis.vertical
        ? Rect.fromLTWH(0, thumbStart, size.width, thumbLength)
        : Rect.fromLTWH(thumbStart, 0, thumbLength, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, rad),
      Paint()..color = active ? theme.scroll.innerSelected : theme.scroll.item,
    );
  }

  @override
  bool shouldRepaint(_TableScrollbarPainter oldDelegate) =>
      oldDelegate.thumbStart != thumbStart ||
      oldDelegate.thumbLength != thumbLength ||
      oldDelegate.active != active ||
      oldDelegate.theme != theme;
}
