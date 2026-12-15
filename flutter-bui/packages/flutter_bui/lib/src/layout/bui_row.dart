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

/// Blender horizontal layout row (`uiLayout::row` / `bk_cls_row` in `kit_widgets.c`).
///
/// - Standard children default to `weight: 1.0`; wrap fixed-width items (such as
///   icon buttons or property decorators) in `BuiWeighted(weight: 0, ...)`.
/// - When [align] is `true`, horizontal gap is `0px`, children receive stitched
///   [BuiStitchScope] corner masks, and widths are cumulative-integer snapped via
///   [BuiCorners.snapAlignedSpans] so adjacent controls never show fractional seams.
class BuiRow extends StatelessWidget {
  const BuiRow({
    super.key,
    this.children = const <Widget>[],
    this.align = false,
    this.spacing,
    this.padding,
    this.enabled = true,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final List<Widget> children;
  final bool align;
  final double? spacing;
  final EdgeInsetsGeometry? padding;
  final bool enabled;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final gap = align ? 0.0 : (spacing ?? metrics.spaceX);
    final count = children.length;

    Widget content;
    if (count == 0) {
      content = const SizedBox.shrink();
    } else {
      final weights = <double>[];
      final slotChildren = <Widget>[];

      for (var i = 0; i < count; i++) {
        final (weight, rawChild) = BuiWeighted.unwrapForLayout(
          children[i],
          defaultWeight: 1.0,
        );
        weights.add(weight);

        Widget wrapped;
        if (align) {
          wrapped = BuiStitchScope(
            corners: BuiCorners.forHorizontalSegment(i, count, parentCorners),
            suppressBottomEmboss: parentSuppressEmboss,
            child: rawChild,
          );
        } else if (parentCorners != BuiCorners.all || parentSuppressEmboss) {
          wrapped = BuiStitchScope(corners: BuiCorners.all, child: rawChild);
        } else {
          wrapped = rawChild;
        }
        slotChildren.add(_BuiRowSlot(weight: weight, child: wrapped));
      }

      // When all children have positive weights and align == true, use
      // LayoutBuilder + BuiCorners.snapAlignedSpans for bounded widths while
      // preserving full intrinsic & mixed-weight layout via _BuiRowFlex.
      final allFlex = weights.every((double w) => w > 0.0);
      if (align && allFlex) {
        content = _BuiSnappedFlexRow(
          weights: weights,
          crossAxisAlignment: crossAxisAlignment,
          children: slotChildren,
        );
      } else {
        content = _BuiRowFlex(
          gap: gap,
          snapAligned: align,
          crossAxisAlignment: crossAxisAlignment,
          children: slotChildren,
        );
      }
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

/// Uses [LayoutBuilder] + [BuiCorners.snapAlignedSpans] when bounded, falling
/// back cleanly to [_BuiRowFlex] under unbounded horizontal constraints.
class _BuiSnappedFlexRow extends StatelessWidget {
  const _BuiSnappedFlexRow({
    required this.weights,
    required this.crossAxisAlignment,
    required this.children,
  });

  final List<double> weights;
  final CrossAxisAlignment crossAxisAlignment;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!constraints.hasBoundedWidth) {
          return _BuiRowFlex(
            gap: 0.0,
            snapAligned: true,
            crossAxisAlignment: crossAxisAlignment,
            children: children,
          );
        }
        final availWidth = constraints.maxWidth.floorToDouble();
        var totalWeight = 0.0;
        for (final w in weights) {
          totalWeight += w;
        }
        if (totalWeight <= 0.0) totalWeight = 1.0;

        final rawExtents = <double>[
          for (final w in weights) availWidth * (w / totalWeight),
        ];
        final snapped = BuiCorners.snapAlignedSpans(rawExtents);

        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: crossAxisAlignment,
          children: <Widget>[
            for (var i = 0; i < children.length; i++)
              SizedBox(
                width: snapped[i].$2,
                child: (children[i] as _BuiRowSlot).child,
              ),
          ],
        );
      },
    );
  }
}

class _BuiRowSlot extends ParentDataWidget<_BuiRowParentData> {
  const _BuiRowSlot({required this.weight, required super.child});

  final double weight;

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData! as _BuiRowParentData;
    if (parentData.weight != weight) {
      parentData.weight = weight;
      final targetParent = renderObject.parent;
      if (targetParent is RenderObject) {
        targetParent.markNeedsLayout();
      }
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _BuiRowFlex;
}

class _BuiRowParentData extends ContainerBoxParentData<RenderBox> {
  double weight = 1.0;
}

class _BuiRowFlex extends MultiChildRenderObjectWidget {
  const _BuiRowFlex({
    required this.gap,
    required this.snapAligned,
    required this.crossAxisAlignment,
    required super.children,
  });

  final double gap;
  final bool snapAligned;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderBuiRowFlex(
      gap: gap,
      snapAligned: snapAligned,
      crossAxisAlignment: crossAxisAlignment,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderBuiRowFlex renderObject,
  ) {
    renderObject
      ..gap = gap
      ..snapAligned = snapAligned
      ..crossAxisAlignment = crossAxisAlignment;
  }
}

class _RenderBuiRowFlex extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BuiRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BuiRowParentData> {
  _RenderBuiRowFlex({
    required this._gap,
    required this._snapAligned,
    required this._crossAxisAlignment,
  });

  double _gap;
  double get gap => _gap;
  set gap(double value) {
    if (_gap == value) return;
    _gap = value;
    markNeedsLayout();
  }

  bool _snapAligned;
  bool get snapAligned => _snapAligned;
  set snapAligned(bool value) {
    if (_snapAligned == value) return;
    _snapAligned = value;
    markNeedsLayout();
  }

  CrossAxisAlignment _crossAxisAlignment;
  CrossAxisAlignment get crossAxisAlignment => _crossAxisAlignment;
  set crossAxisAlignment(CrossAxisAlignment value) {
    if (_crossAxisAlignment == value) return;
    _crossAxisAlignment = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BuiRowParentData) {
      child.parentData = _BuiRowParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _computeIntrinsicWidth(height, min: true);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _computeIntrinsicWidth(height, min: false);

  double _computeIntrinsicWidth(double height, {required bool min}) {
    var total = 0.0;
    var count = 0;
    var child = firstChild;
    while (child != null) {
      final w = min
          ? child.getMinIntrinsicWidth(height)
          : child.getMaxIntrinsicWidth(height);
      total += w;
      count++;
      child = childAfter(child);
    }
    if (count > 1) {
      total += _gap * (count - 1);
    }
    return total;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: true);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: false);

  double _computeIntrinsicHeight(double width, {required bool min}) {
    var maxH = 0.0;
    var child = firstChild;
    while (child != null) {
      final h = min
          ? child.getMinIntrinsicHeight(width)
          : child.getMaxIntrinsicHeight(width);
      maxH = math.max(maxH, h);
      child = childAfter(child);
    }
    return maxH;
  }

  @override
  void performLayout() {
    final count = childCount;
    if (count == 0) {
      size = constraints.constrain(Size.zero);
      return;
    }

    final boundedW = constraints.hasBoundedWidth;
    final stretchCross =
        _crossAxisAlignment == CrossAxisAlignment.stretch &&
        constraints.hasBoundedHeight;
    final looseChildConstraints = BoxConstraints(
      minHeight: stretchCross ? constraints.maxHeight : 0.0,
      maxHeight: constraints.maxHeight,
    );

    final childrenList = <RenderBox>[];
    final weights = <double>[];
    final fixedWidths = List<double>.filled(count, 0.0);

    var fixedSum = 0.0;
    var flexWeightSum = 0.0;
    var maxChildHeight = 0.0;

    var child = firstChild;
    var idx = 0;
    while (child != null) {
      final pd = child.parentData! as _BuiRowParentData;
      childrenList.add(child);
      final w = boundedW ? pd.weight : 0.0;
      weights.add(w);
      if (w <= 0.0) {
        child.layout(looseChildConstraints, parentUsesSize: true);
        fixedWidths[idx] = child.size.width;
        fixedSum += child.size.width;
        maxChildHeight = math.max(maxChildHeight, child.size.height);
      } else {
        flexWeightSum += w;
      }
      idx++;
      child = pd.nextSibling;
    }

    final totalGaps = _gap * math.max(0, count - 1);
    final targetMaxW = boundedW
        ? (_snapAligned
              ? constraints.maxWidth.floorToDouble()
              : constraints.maxWidth)
        : fixedSum + totalGaps;
    final availFlexW = math.max(0.0, targetMaxW - fixedSum - totalGaps);
    final denom = flexWeightSum > 0.0 ? flexWeightSum : 1.0;

    final rawExtents = <double>[
      for (var i = 0; i < count; i++)
        weights[i] <= 0.0 ? fixedWidths[i] : availFlexW * (weights[i] / denom),
    ];

    List<(double offset, double extent)> spans;
    if (_snapAligned) {
      spans = BuiCorners.snapAlignedSpans(rawExtents);
    } else {
      spans = <(double, double)>[];
      var x = 0.0;
      for (var i = 0; i < count; i++) {
        final ext = rawExtents[i];
        spans.add((x, ext));
        x += ext + _gap;
      }
    }

    for (var i = 0; i < count; i++) {
      final c = childrenList[i];
      final ext = spans[i].$2;
      if (weights[i] > 0.0 || (_snapAligned && ext != c.size.width)) {
        c.layout(
          BoxConstraints(
            minWidth: ext,
            maxWidth: ext,
            minHeight: stretchCross ? constraints.maxHeight : 0.0,
            maxHeight: constraints.maxHeight,
          ),
          parentUsesSize: true,
        );
      }
      maxChildHeight = math.max(maxChildHeight, c.size.height);
    }

    final rowHeight = constraints.constrainHeight(maxChildHeight);

    // Second pass if stretch was requested with unbounded incoming height.
    if (_crossAxisAlignment == CrossAxisAlignment.stretch &&
        !constraints.hasBoundedHeight &&
        rowHeight.isFinite) {
      for (var i = 0; i < count; i++) {
        final c = childrenList[i];
        final ext = spans[i].$2;
        if (c.size.height != rowHeight) {
          c.layout(
            BoxConstraints.tightFor(width: ext, height: rowHeight),
            parentUsesSize: true,
          );
        }
      }
    }

    var totalUsedW = 0.0;
    for (var i = 0; i < count; i++) {
      final c = childrenList[i];
      final pd = c.parentData! as _BuiRowParentData;
      final dx = spans[i].$1;
      double dy;
      switch (_crossAxisAlignment) {
        case CrossAxisAlignment.start:
          dy = 0.0;
        case CrossAxisAlignment.end:
          dy = rowHeight - c.size.height;
        case CrossAxisAlignment.center:
        case CrossAxisAlignment.stretch:
        case CrossAxisAlignment.baseline:
          dy = (rowHeight - c.size.height) * 0.5;
      }
      pd.offset = Offset(dx, dy);
      totalUsedW = math.max(totalUsedW, dx + spans[i].$2);
    }

    final finalW = boundedW && flexWeightSum > 0.0
        ? constraints.maxWidth
        : constraints.constrainWidth(totalUsedW);
    size = Size(finalW, rowHeight);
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
