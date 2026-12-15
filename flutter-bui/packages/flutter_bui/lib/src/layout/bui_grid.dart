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

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import 'bui_weight.dart';

/// Blender row-major multi-column grid (`uiLayout::grid_flow` / `bk_cls_grid`
/// in `kit_widgets.c`).
///
/// When [align] is `true`, cells are stitched across both axes (`topLeft`,
/// `topRight`, `bottomLeft`, `bottomRight`, interior `0`) with integer-snapped
/// column boundaries and bottom emboss suppressed on non-final rows.
class BuiGrid extends StatelessWidget {
  const BuiGrid({
    super.key,
    this.children = const <Widget>[],
    this.columns = 2,
    this.align = false,
    this.evenColumns = true,
    this.rowSpacing,
    this.columnSpacing,
    this.padding,
    this.enabled = true,
  });

  final List<Widget> children;
  final int columns;
  final bool align;
  final bool evenColumns;
  final double? rowSpacing;
  final double? columnSpacing;
  final EdgeInsetsGeometry? padding;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final cols = math.max(1, columns);
    final colGap = align ? 0.0 : (columnSpacing ?? metrics.spaceX);
    final rowGap = align ? 0.0 : (rowSpacing ?? metrics.spaceY);
    final n = children.length;

    Widget content;
    if (n == 0) {
      content = const SizedBox.shrink();
    } else {
      final wrappedChildren = <Widget>[];
      for (var idx = 0; idx < n; idx++) {
        final r = idx ~/ cols;
        final c = idx % cols;
        final itemsInRow = math.min(cols, n - r * cols);
        final isLastInRow = c == itemsInRow - 1;
        final hasCellBelow = (idx + cols) < n;

        Widget cell = children[idx];
        if (align) {
          var mask = BuiCorners.none;
          if (r == 0 && c == 0) {
            mask |= BuiCorners.topLeft;
          }
          if (r == 0 && isLastInRow) {
            mask |= BuiCorners.topRight;
          }
          if (!hasCellBelow && c == 0) {
            mask |= BuiCorners.bottomLeft;
          }
          if (!hasCellBelow && isLastInRow) {
            mask |= BuiCorners.bottomRight;
          }
          cell = BuiStitchScope(
            corners: mask & parentCorners,
            suppressBottomEmboss: hasCellBelow ? true : parentSuppressEmboss,
            child: cell,
          );
        } else if (parentCorners != BuiCorners.all || parentSuppressEmboss) {
          cell = BuiStitchScope(corners: BuiCorners.all, child: cell);
        }
        wrappedChildren.add(cell);
      }

      content = _BuiGridLayout(
        columns: cols,
        evenColumns: evenColumns,
        snapAligned: align,
        columnSpacing: colGap,
        rowSpacing: rowGap,
        children: wrappedChildren,
      );
    }

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return BuiDisabledScope.wrap(
      context: context,
      enabled: enabled,
      child: content,
    );
  }
}

class _BuiGridParentData extends ContainerBoxParentData<RenderBox> {}

class _BuiGridLayout extends MultiChildRenderObjectWidget {
  const _BuiGridLayout({
    required this.columns,
    required this.evenColumns,
    required this.snapAligned,
    required this.columnSpacing,
    required this.rowSpacing,
    required super.children,
  });

  final int columns;
  final bool evenColumns;
  final bool snapAligned;
  final double columnSpacing;
  final double rowSpacing;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderBuiGrid(
      columns: columns,
      evenColumns: evenColumns,
      snapAligned: snapAligned,
      columnSpacing: columnSpacing,
      rowSpacing: rowSpacing,
    );
  }

  @override
  void updateRenderObject(BuildContext context, _RenderBuiGrid renderObject) {
    renderObject
      ..columns = columns
      ..evenColumns = evenColumns
      ..snapAligned = snapAligned
      ..columnSpacing = columnSpacing
      ..rowSpacing = rowSpacing;
  }
}

class _RenderBuiGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BuiGridParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BuiGridParentData> {
  _RenderBuiGrid({
    required this._columns,
    required this._evenColumns,
    required this._snapAligned,
    required this._columnSpacing,
    required this._rowSpacing,
  });

  int _columns;
  int get columns => _columns;
  set columns(int value) {
    if (_columns == value) return;
    _columns = value;
    markNeedsLayout();
  }

  bool _evenColumns;
  bool get evenColumns => _evenColumns;
  set evenColumns(bool value) {
    if (_evenColumns == value) return;
    _evenColumns = value;
    markNeedsLayout();
  }

  bool _snapAligned;
  bool get snapAligned => _snapAligned;
  set snapAligned(bool value) {
    if (_snapAligned == value) return;
    _snapAligned = value;
    markNeedsLayout();
  }

  double _columnSpacing;
  double get columnSpacing => _columnSpacing;
  set columnSpacing(double value) {
    if (_columnSpacing == value) return;
    _columnSpacing = value;
    markNeedsLayout();
  }

  double _rowSpacing;
  double get rowSpacing => _rowSpacing;
  set rowSpacing(double value) {
    if (_rowSpacing == value) return;
    _rowSpacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BuiGridParentData) {
      child.parentData = _BuiGridParentData();
    }
  }

  List<RenderBox> _collectChildren() {
    final list = <RenderBox>[];
    var c = firstChild;
    while (c != null) {
      list.add(c);
      c = childAfter(c);
    }
    return list;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _computeIntrinsicWidth(height, min: true);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _computeIntrinsicWidth(height, min: false);

  double _computeIntrinsicWidth(double height, {required bool min}) {
    final kids = _collectChildren();
    if (kids.isEmpty) return 0.0;
    final cols = math.min(_columns, kids.length);
    final colWidths = List<double>.filled(cols, 0.0);
    for (var i = 0; i < kids.length; i++) {
      final col = i % _columns;
      if (col < cols) {
        final w = min
            ? kids[i].getMinIntrinsicWidth(height)
            : kids[i].getMaxIntrinsicWidth(height);
        colWidths[col] = math.max(colWidths[col], w);
      }
    }
    if (_evenColumns) {
      var maxW = 0.0;
      for (final w in colWidths) {
        maxW = math.max(maxW, w);
      }
      return maxW * cols + _columnSpacing * (cols - 1);
    }
    var sum = 0.0;
    for (final w in colWidths) {
      sum += w;
    }
    return sum + _columnSpacing * (cols - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: true);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: false);

  double _computeIntrinsicHeight(double width, {required bool min}) {
    final kids = _collectChildren();
    if (kids.isEmpty) return 0.0;
    final cols = _columns;
    final cellW = width.isFinite
        ? math.max(0.0, (width - _columnSpacing * (cols - 1)) / cols)
        : double.infinity;
    final rows = (kids.length + cols - 1) ~/ cols;
    var totalH = 0.0;
    for (var r = 0; r < rows; r++) {
      var rowH = 0.0;
      for (var c = 0; c < cols; c++) {
        final idx = r * cols + c;
        if (idx >= kids.length) break;
        final h = min
            ? kids[idx].getMinIntrinsicHeight(cellW)
            : kids[idx].getMaxIntrinsicHeight(cellW);
        rowH = math.max(rowH, h);
      }
      totalH += rowH;
    }
    return totalH + _rowSpacing * math.max(0, rows - 1);
  }

  @override
  void performLayout() {
    final kids = _collectChildren();
    final n = kids.length;
    if (n == 0) {
      size = constraints.constrain(Size.zero);
      return;
    }

    final cols = _columns;
    final activeCols = math.min(cols, n);
    final rows = (n + cols - 1) ~/ cols;
    final boundedW = constraints.hasBoundedWidth;

    final colIntrinsic = List<double>.filled(cols, 0.0);
    if (!_evenColumns || !boundedW) {
      for (var i = 0; i < n; i++) {
        final col = i % cols;
        colIntrinsic[col] = math.max(
          colIntrinsic[col],
          kids[i].getMaxIntrinsicWidth(double.infinity),
        );
      }
    }

    final totalColGaps = _columnSpacing * (cols - 1);
    List<(double offset, double extent)> colSpans;

    if (boundedW) {
      final targetW = _snapAligned
          ? constraints.maxWidth.floorToDouble()
          : constraints.maxWidth;
      final availW = math.max(0.0, targetW - totalColGaps);

      List<double> rawColWidths;
      if (_evenColumns) {
        rawColWidths = List<double>.filled(cols, availW / cols);
      } else {
        var intrinsicSum = 0.0;
        for (final w in colIntrinsic) {
          intrinsicSum += w;
        }
        if (intrinsicSum <= 0.0) {
          rawColWidths = List<double>.filled(cols, availW / cols);
        } else {
          rawColWidths = <double>[
            for (final w in colIntrinsic) availW * (w / intrinsicSum),
          ];
        }
      }

      if (_snapAligned) {
        colSpans = BuiCorners.snapAlignedSpans(rawColWidths);
      } else {
        colSpans = <(double, double)>[];
        var x = 0.0;
        for (var c = 0; c < cols; c++) {
          final cw = rawColWidths[c];
          colSpans.add((x, cw));
          x += cw + _columnSpacing;
        }
      }
    } else {
      var maxIntrinsic = 0.0;
      for (final w in colIntrinsic) {
        maxIntrinsic = math.max(maxIntrinsic, w);
      }
      colSpans = <(double, double)>[];
      var x = 0.0;
      for (var c = 0; c < activeCols; c++) {
        final cw = _evenColumns ? maxIntrinsic : colIntrinsic[c];
        colSpans.add((x, cw));
        x += cw + _columnSpacing;
      }
      for (var c = activeCols; c < cols; c++) {
        colSpans.add((x, 0.0));
      }
    }

    final rawRowHeights = List<double>.filled(rows, 0.0);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final idx = r * cols + c;
        if (idx >= n) break;
        final cw = colSpans[c].$2;
        kids[idx].layout(
          BoxConstraints(minWidth: cw, maxWidth: cw),
          parentUsesSize: true,
        );
        rawRowHeights[r] = math.max(rawRowHeights[r], kids[idx].size.height);
      }
    }

    List<(double offset, double extent)> rowSpans;
    if (_snapAligned) {
      rowSpans = BuiCorners.snapAlignedSpans(rawRowHeights);
      for (var r = 0; r < rows; r++) {
        final rh = rowSpans[r].$2;
        for (var c = 0; c < cols; c++) {
          final idx = r * cols + c;
          if (idx >= n) break;
          if (kids[idx].size.height != rh) {
            final cw = colSpans[c].$2;
            kids[idx].layout(
              BoxConstraints.tightFor(width: cw, height: rh),
              parentUsesSize: true,
            );
          }
        }
      }
    } else {
      rowSpans = <(double, double)>[];
      var y = 0.0;
      for (var r = 0; r < rows; r++) {
        final rh = rawRowHeights[r];
        rowSpans.add((y, rh));
        y += rh + _rowSpacing;
      }
    }

    for (var i = 0; i < n; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final pd = kids[i].parentData! as _BuiGridParentData;
      final cellY = rowSpans[r].$1;
      final cellH = rowSpans[r].$2;
      final dy = _snapAligned
          ? cellY
          : cellY + (cellH - kids[i].size.height) * 0.5;
      pd.offset = Offset(colSpans[c].$1, dy);
    }

    final totalH = rowSpans.last.$1 + rowSpans.last.$2;
    final usedCols = boundedW ? cols : activeCols;
    final totalW = boundedW
        ? constraints.maxWidth
        : (colSpans[usedCols - 1].$1 + colSpans[usedCols - 1].$2);

    size = constraints.constrain(Size(totalW, totalH));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
