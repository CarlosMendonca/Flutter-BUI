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

/// Blender property-split row (`uiLayout::split` / `bk_cls_split` in `kit_widgets.c`).
///
/// Allocates [factor] (`0.05..0.95`, default `0.4`) of `(availableWidth - gap)`
/// to [left] (right-aligned by default for property labels) and `1 - factor`
/// to [right], separated by `metrics.columnSpace` (`8px` at `1.0x`) when
/// `align == false` or `0px` with corner stitching when `align == true`.
class BuiSplit extends StatelessWidget {
  const BuiSplit({
    super.key,
    required this.left,
    required this.right,
    this.factor = 0.4,
    this.align = false,
    this.enabled = true,
  });

  final Widget left;
  final Widget right;
  final double factor;
  final bool align;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final clampedFactor = factor.isFinite ? factor.clamp(0.05, 0.95) : 0.4;
    final gap = align ? 0.0 : metrics.columnSpace;

    Widget leftChild = DefaultTextStyle.merge(
      textAlign: TextAlign.right,
      child: align
          ? left
          : Align(alignment: Alignment.centerRight, child: left),
    );
    Widget rightChild = right;

    if (align) {
      leftChild = BuiStitchScope(
        corners: BuiCorners.forHorizontalSegment(0, 2, parentCorners),
        suppressBottomEmboss: parentSuppressEmboss,
        child: leftChild,
      );
      rightChild = BuiStitchScope(
        corners: BuiCorners.forHorizontalSegment(1, 2, parentCorners),
        suppressBottomEmboss: parentSuppressEmboss,
        child: rightChild,
      );
    } else if (parentCorners != BuiCorners.all || parentSuppressEmboss) {
      leftChild = BuiStitchScope(corners: BuiCorners.all, child: leftChild);
      rightChild = BuiStitchScope(corners: BuiCorners.all, child: rightChild);
    }

    final splitWidget = _BuiSplitLayout(
      factor: clampedFactor,
      gap: gap,
      snapAligned: align,
      children: <Widget>[leftChild, rightChild],
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: enabled,
      child: splitWidget,
    );
  }
}

class _BuiSplitParentData extends ContainerBoxParentData<RenderBox> {}

class _BuiSplitLayout extends MultiChildRenderObjectWidget {
  const _BuiSplitLayout({
    required this.factor,
    required this.gap,
    required this.snapAligned,
    required super.children,
  });

  final double factor;
  final double gap;
  final bool snapAligned;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderBuiSplit(factor: factor, gap: gap, snapAligned: snapAligned);
  }

  @override
  void updateRenderObject(BuildContext context, _RenderBuiSplit renderObject) {
    renderObject
      ..factor = factor
      ..gap = gap
      ..snapAligned = snapAligned;
  }
}

class _RenderBuiSplit extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BuiSplitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BuiSplitParentData> {
  _RenderBuiSplit({
    required this._factor,
    required this._gap,
    required this._snapAligned,
  });

  double _factor;
  double get factor => _factor;
  set factor(double value) {
    if (_factor == value) return;
    _factor = value;
    markNeedsLayout();
  }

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

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BuiSplitParentData) {
      child.parentData = _BuiSplitParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    final leftBox = firstChild;
    final rightBox = leftBox != null ? childAfter(leftBox) : null;
    final lw = leftBox?.getMinIntrinsicWidth(height) ?? 0.0;
    final rw = rightBox?.getMinIntrinsicWidth(height) ?? 0.0;
    return lw + rw + _gap;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final leftBox = firstChild;
    final rightBox = leftBox != null ? childAfter(leftBox) : null;
    final lw = leftBox?.getMaxIntrinsicWidth(height) ?? 0.0;
    final rw = rightBox?.getMaxIntrinsicWidth(height) ?? 0.0;
    final fromLeft = _factor > 0 ? lw / _factor : lw;
    final fromRight = (1.0 - _factor) > 0 ? rw / (1.0 - _factor) : rw;
    return math.max(fromLeft, fromRight) + _gap;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: true);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _computeIntrinsicHeight(width, min: false);

  double _computeIntrinsicHeight(double width, {required bool min}) {
    final leftBox = firstChild;
    final rightBox = leftBox != null ? childAfter(leftBox) : null;
    final avail = math.max(0.0, width - _gap);
    final lw = avail * _factor;
    final rw = avail * (1.0 - _factor);
    final lh = leftBox == null
        ? 0.0
        : (min
              ? leftBox.getMinIntrinsicHeight(lw)
              : leftBox.getMaxIntrinsicHeight(lw));
    final rh = rightBox == null
        ? 0.0
        : (min
              ? rightBox.getMinIntrinsicHeight(rw)
              : rightBox.getMaxIntrinsicHeight(rw));
    return math.max(lh, rh);
  }

  @override
  void performLayout() {
    final leftBox = firstChild;
    final rightBox = leftBox != null ? childAfter(leftBox) : null;
    if (leftBox == null || rightBox == null) {
      size = constraints.constrain(Size.zero);
      return;
    }

    if (!constraints.hasBoundedWidth) {
      final loose = BoxConstraints(maxHeight: constraints.maxHeight);
      leftBox.layout(loose, parentUsesSize: true);
      rightBox.layout(loose, parentUsesSize: true);
      final h = constraints.constrainHeight(
        math.max(leftBox.size.height, rightBox.size.height),
      );
      (leftBox.parentData! as _BuiSplitParentData).offset = Offset(
        0,
        (h - leftBox.size.height) * 0.5,
      );
      (rightBox.parentData! as _BuiSplitParentData).offset = Offset(
        leftBox.size.width + _gap,
        (h - rightBox.size.height) * 0.5,
      );
      size = Size(
        constraints.constrainWidth(
          leftBox.size.width + _gap + rightBox.size.width,
        ),
        h,
      );
      return;
    }

    final totalW = _snapAligned
        ? constraints.maxWidth.floorToDouble()
        : constraints.maxWidth;
    final avail = math.max(0.0, totalW - _gap);

    double leftW;
    double rightX;
    double rightW;
    if (_snapAligned) {
      final spans = BuiCorners.snapAlignedSpans(<double>[
        avail * _factor,
        avail * (1.0 - _factor),
      ]);
      leftW = spans[0].$2;
      rightX = spans[1].$1;
      rightW = spans[1].$2;
    } else {
      leftW = (avail * _factor).roundToDouble();
      rightW = math.max(0.0, avail - leftW);
      rightX = leftW + _gap;
    }

    leftBox.layout(
      BoxConstraints(
        minWidth: leftW,
        maxWidth: leftW,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );
    rightBox.layout(
      BoxConstraints(
        minWidth: rightW,
        maxWidth: rightW,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );

    final h = constraints.constrainHeight(
      math.max(leftBox.size.height, rightBox.size.height),
    );
    (leftBox.parentData! as _BuiSplitParentData).offset = Offset(
      0,
      (h - leftBox.size.height) * 0.5,
    );
    (rightBox.parentData! as _BuiSplitParentData).offset = Offset(
      rightX,
      (h - rightBox.size.height) * 0.5,
    );

    size = Size(constraints.maxWidth, h);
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
