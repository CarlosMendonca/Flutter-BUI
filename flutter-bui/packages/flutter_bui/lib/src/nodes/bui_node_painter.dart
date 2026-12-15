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
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';
import 'bui_node_geometry.dart';
import 'bui_node_models.dart';

/// Identifies a specific socket on a node for hover, magnetic snap, or inline edit.
class BuiSocketRef {
  const BuiSocketRef({
    required this.nodeId,
    required this.socketId,
    required this.isOutput,
    required this.index,
  });

  final String nodeId;
  final String socketId;
  final bool isOutput;
  final int index;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSocketRef &&
          other.nodeId == nodeId &&
          other.socketId == socketId &&
          other.isOutput == isOutput);

  @override
  int get hashCode => Object.hash(nodeId, socketId, isOutput);
}

/// Active link-drag preview state passed to [BuiNodeCanvasPainter].
class BuiDraggedLinkPreview {
  const BuiDraggedLinkPreview({
    required this.anchorScreen,
    required this.cursorScreen,
    required this.fromOutput,
    required this.color,
    this.snappedTarget,
  });

  final Offset anchorScreen;
  final Offset cursorScreen;
  final bool fromOutput;
  final Color color;
  final BuiSocketRef? snappedTarget;
}

/// CustomPainter rendering the complete Blender `space_node` canvas:
/// 3-level zooming View2D dot grid, 24-segment cubic Bezier noodles, node cards,
/// socket shapes, inline unlinked socket controls, dashed box marquee, and red
/// knife-cut polyline (`kit_nodes.c`).
class BuiNodeCanvasPainter extends CustomPainter {
  const BuiNodeCanvasPainter({
    required this.theme,
    required this.metrics,
    required this.nodes,
    required this.links,
    required this.pan,
    required this.zoom,
    required this.noodleCurving,
    required this.activeNodeId,
    required this.hoveredSocket,
    required this.hoveredInputField,
    required this.editingInputField,
    required this.draggedLink,
    required this.boxSelectRect,
    required this.knifeTrail,
    required this.enabled,
    required this.showFocusRing,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final List<BuiGraphNode> nodes;
  final List<BuiNodeLink> links;
  final Offset pan;
  final double zoom;
  final double noodleCurving;
  final String? activeNodeId;
  final BuiSocketRef? hoveredSocket;
  final BuiSocketRef? hoveredInputField;
  final BuiSocketRef? editingInputField;
  final BuiDraggedLinkPreview? draggedLink;
  final Rect? boxSelectRect;
  final List<Offset> knifeTrail;
  final bool enabled;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final canvasRect = Offset.zero & size;
    if (canvasRect.isEmpty) return;

    // 1. Canvas background (`space_node.back`)
    canvas.drawRect(canvasRect, Paint()..color = theme.nodeBack);

    canvas.save();
    canvas.clipRect(canvasRect);

    // 2. 3-level zooming View2D dot grid (`view2d_dot_grid_draw` in `kit_nodes.c`)
    _paintDotGrid(canvas, size);

    // Build fast lookup map for nodes
    final nodeMap = <String, BuiGraphNode>{
      for (final BuiGraphNode n in nodes) n.id: n,
    };
    final linkedInputs = <(String, String)>{
      for (final BuiNodeLink l in links) (l.toNodeId, l.toSocketId),
    };

    // 3. 24-segment cubic Bezier noodles (`draw_noodle` in `kit_nodes.c`)
    for (final link in links) {
      final fromNode = nodeMap[link.fromNodeId];
      final toNode = nodeMap[link.toNodeId];
      if (fromNode == null || toNode == null) continue;

      final outIdx = fromNode.outputs.indexWhere(
        (BuiNodeSocket s) => s.id == link.fromSocketId,
      );
      final inIdx = toNode.inputs.indexWhere(
        (BuiNodeSocket s) => s.id == link.toSocketId,
      );
      if (outIdx < 0 || inIdx < 0) continue;

      final p0 = BuiNodeGeometry.socketCenterScreen(
        fromNode,
        isOutput: true,
        index: outIdx,
        pan: pan,
        uiScale: metrics.scale,
        zoom: zoom,
      );
      final p3 = BuiNodeGeometry.socketCenterScreen(
        toNode,
        isOutput: false,
        index: inIdx,
        pan: pan,
        uiScale: metrics.scale,
        zoom: zoom,
      );

      final pts = BuiNodeGeometry.computeBezierPoints(
        p0,
        p3,
        noodleCurving: noodleCurving,
      );

      final isCutHovered =
          knifeTrail.length >= 2 &&
          BuiNodeGeometry.doesKnifeIntersectBezier(pts, knifeTrail);
      final isMuted = fromNode.muted || toNode.muted;
      final endpointSelected = fromNode.selected || toNode.selected;
      final endpointActive =
          (fromNode.selected && fromNode.id == activeNodeId) ||
          (toNode.selected && toNode.id == activeNodeId);

      _paintNoodle(
        canvas,
        pts,
        fromColor: fromNode.outputs[outIdx].type.color,
        toColor: toNode.inputs[inIdx].type.color,
        endpointSelected: endpointSelected,
        endpointActive: endpointActive,
        muted: isMuted,
        cutPreview: isCutHovered,
      );
    }

    // 4. Node cards (in Z-order: active/raised last)
    for (final node in nodes) {
      _paintNodeCard(canvas, size, node, linkedInputs);
    }

    // 5. Live dragged Bezier link preview
    final drag = draggedLink;
    if (drag != null) {
      final p0 = drag.fromOutput ? drag.anchorScreen : drag.cursorScreen;
      final p3 = drag.fromOutput ? drag.cursorScreen : drag.anchorScreen;
      final pts = BuiNodeGeometry.computeBezierPoints(
        p0,
        p3,
        noodleCurving: noodleCurving,
      );
      _paintNoodle(
        canvas,
        pts,
        fromColor: drag.color,
        toColor: drag.color,
        endpointSelected: true,
        endpointActive: drag.snappedTarget != null,
        muted: false,
        cutPreview: false,
      );
    }

    // 6. Dashed box-select marquee (`WM_gesture_box`)
    if (boxSelectRect != null && !boxSelectRect!.isEmpty) {
      _paintDashedMarquee(canvas, boxSelectRect!);
    }

    // 7. Red Knife Link-Cut polyline (`NODE_OT_links_cut`)
    if (knifeTrail.length >= 2) {
      _paintKnifeTrail(canvas, knifeTrail);
    }

    canvas.restore();

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        canvasRect.deflate(metrics.px),
        corners: BuiCorners.all,
        radius: 2.0,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  /// Exact port of `draw_grid` (`view2d_dot_grid_draw` in `kit_nodes.c` lines 387–428).
  void _paintDotGrid(Canvas canvas, Size size) {
    const gridSubdivisions = 3;
    final clampedZoom = math.max(1e-4, zoom);
    final px = metrics.px;
    final minPointSize = 2.0 * px;
    final maxPointSize = 1.5 * minPointSize;
    final viewLevel =
        math.log(BuiNodeGeometry.nodeDy * metrics.scale / clampedZoom) /
        math.log(5.0);
    final largestVisibleLevel = viewLevel.floor();
    final baseGridColor = theme.nodeGrid;

    for (var levelOffset = 0; levelOffset <= gridSubdivisions; levelOffset++) {
      final level = largestVisibleLevel - levelOffset;
      if (level < -1) break;

      final levelScale = math.pow(5.0, level).toDouble();
      final precise = minPointSize * levelScale * clampedZoom;
      final drawn = precise.clamp(minPointSize, maxPointSize).ceilToDouble();
      final offset = (drawn * 0.5 - px) * clampedZoom;
      final ratio = precise / drawn;
      final alpha = ratio * ratio;
      const alphaCutoff = 0.01;
      if (alpha < alphaCutoff) break;

      final alphaClamped = ((1.0 + alphaCutoff) * alpha - alphaCutoff).clamp(
        0.0,
        1.0,
      );
      final fract = viewLevel - viewLevel.floorToDouble();
      final fade = levelOffset == gridSubdivisions ? (1.0 - fract) : 1.0;
      final effAlpha = (baseGridColor.a * alphaClamped * fade).clamp(0.0, 1.0);
      if (effAlpha <= 0.005) continue;

      final step =
          BuiNodeGeometry.nodeDy * levelScale * metrics.scale * clampedZoom;
      // Guard ultra-dense sub-4px grids so frame times stay <1ms at any resolution.
      if (step < 4.0) continue;

      var ox = pan.dx % step;
      if (ox < 0) ox += step;
      var oy = pan.dy % step;
      if (oy < 0) oy += step;

      final pts = <Offset>[];
      for (var y = oy - step; y <= size.height + step; y += step) {
        if (y < -drawn || y > size.height + drawn) continue;
        for (var x = ox - step; x <= size.width + step; x += step) {
          if (x < -drawn || x > size.width + drawn) continue;
          pts.add(Offset(x + offset, y - offset));
        }
      }
      if (pts.isEmpty) continue;

      canvas.drawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = baseGridColor.withValues(alpha: effAlpha)
          ..strokeWidth = drawn
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintNoodle(
    Canvas canvas,
    List<Offset> pts, {
    required Color fromColor,
    required Color toColor,
    required bool endpointSelected,
    required bool endpointActive,
    required bool muted,
    required bool cutPreview,
  }) {
    if (pts.length < 2) return;

    final linkW = 2.5 * math.max(metrics.scale * zoom, 1.0);
    final outlineW = 2.0 * linkW;
    final innerW = outlineW * 0.65;

    if (muted && !cutPreview) {
      // Muted node link: dark casing + dashed coral-red segments
      final casingPaint = Paint()
        ..color = theme.nodeWire.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineW * 0.85
        ..strokeCap = StrokeCap.round;
      final dashPaint = Paint()
        ..color = const Color(0xFFE05252).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerW
        ..strokeCap = StrokeCap.round;

      for (var i = 0; i + 1 < pts.length; i += 2) {
        canvas.drawLine(pts[i], pts[i + 1], casingPaint);
        canvas.drawLine(pts[i], pts[i + 1], dashPaint);
      }
      return;
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }

    // Outer dark wire casing (`theme.nodeWire`)
    canvas.drawPath(
      path,
      Paint()
        ..color = theme.nodeWire.withValues(alpha: 1.0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Inner core gradient (or red knife-cut highlight)
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = innerW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (cutPreview) {
      innerPaint.color = const Color(0xFFFF3B3B);
    } else {
      var c0 = fromColor;
      var c1 = toColor;
      if (endpointActive) {
        c0 = Color.lerp(c0, theme.nodeActive, 0.48)!;
        c1 = Color.lerp(c1, theme.nodeActive, 0.48)!;
      } else if (endpointSelected) {
        c0 = Color.lerp(c0, theme.nodeSelected, 0.42)!;
        c1 = Color.lerp(c1, theme.nodeSelected, 0.42)!;
      }
      if ((pts.first - pts.last).distance > 1.0) {
        innerPaint.shader = ui.Gradient.linear(pts.first, pts.last, <Color>[
          c0,
          c1,
        ]);
      } else {
        innerPaint.color = c0;
      }
    }

    canvas.drawPath(path, innerPaint);
  }

  void _paintNodeCard(
    Canvas canvas,
    Size viewportSize,
    BuiGraphNode node,
    Set<(String, String)> linkedInputs,
  ) {
    final s = metrics.scale * zoom;
    final rect = BuiNodeGeometry.nodeBoundsScreen(
      node,
      pan: pan,
      uiScale: metrics.scale,
      zoom: zoom,
    );
    final sockMargin = (BuiNodeGeometry.sockRadius + 6.0) * s;
    if (rect.right + sockMargin < 0 ||
        rect.left - sockMargin > viewportSize.width ||
        rect.bottom + sockMargin < 0 ||
        rect.top - sockMargin > viewportSize.height) {
      return;
    }

    final rad = BuiNodeGeometry.basisRadius * s;
    final headerH = BuiNodeGeometry.nodeDy * s;

    // 1. Subtle node drop shadow (`node_draw_shadow` in `kit_nodes.c`)
    final shadowRect = Rect.fromLTWH(
      rect.left - 1.5 * s,
      rect.top + 2.5 * s,
      rect.width + 3.0 * s,
      rect.height + 3.0 * s,
    );
    canvas.drawRRect(
      BuiCorners.toRRect(shadowRect, BuiCorners.all, rad + 1.5 * s),
      Paint()..color = const Color(0x44000000),
    );

    // 2. Node card body (`theme.nodeBody`)
    final bodyColor = node.muted
        ? theme.nodeBody.withValues(
            alpha: (theme.nodeBody.a * 0.65).clamp(0.0, 1.0),
          )
        : theme.nodeBody;
    canvas.drawRRect(
      BuiCorners.toRRect(rect, BuiCorners.all, rad),
      Paint()..color = bodyColor,
    );

    // 3. Colored header (`node.headerColor`)
    final headerRect = Rect.fromLTWH(rect.left, rect.top, rect.width, headerH);
    final headerCorners = node.collapsed ? BuiCorners.all : BuiCorners.top;
    var headCol = node.headerColor;
    if (node.muted) {
      headCol = Color.lerp(
        headCol,
        const Color(0xFF5A2A2A),
        0.55,
      )!.withValues(alpha: 0.78);
    }
    canvas.drawRRect(
      BuiCorners.toRRect(headerRect, headerCorners, rad),
      Paint()..color = headCol,
    );

    // Muted red top indicator bar inside header
    if (node.muted) {
      canvas.save();
      canvas.clipRRect(BuiCorners.toRRect(headerRect, headerCorners, rad));
      canvas.drawRect(
        Rect.fromLTWH(
          headerRect.left,
          headerRect.top,
          headerRect.width,
          math.max(2.0, 2.2 * s),
        ),
        Paint()..color = const Color(0xFFE05252),
      );
      canvas.restore();
    }

    // 4. Crisp selection / active outline (`theme.nodeActive` / `theme.nodeSelected` / `theme.nodeOutline`)
    final isActive = node.selected && node.id == activeNodeId;
    final outlineColor = isActive
        ? theme.nodeActive
        : (node.selected ? theme.nodeSelected : theme.nodeOutline);
    final strokeW = node.selected
        ? math.max(1.5, 1.6 * metrics.px)
        : math.max(1.0, metrics.px);
    canvas.drawRRect(
      BuiCorners.toRRect(rect, BuiCorners.all, rad),
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    // 5. Header collapse chevron & title (`kit_nodes.c` lines 533-542)
    final chevronCenter = Offset(
      rect.left + 0.5 * BuiNodeGeometry.nodeDy * s,
      rect.top + headerH * 0.5,
    );
    const headerTextColor = Color(0xFFEBEBEB);
    BuiWidgetPainter.paintPanelChevron(
      canvas,
      chevronCenter,
      math.max(6.0, 14.0 * s),
      headerTextColor.withValues(alpha: node.muted ? 0.6 : 0.88),
      node.collapsed ? 0.0 : 1.0,
    );

    if (s > 0.28) {
      final scaledMetrics = metrics.withTextScale(zoom);
      final titleLeft = rect.left + 0.92 * BuiNodeGeometry.nodeDy * s;
      final titleRight = rect.right - 0.35 * BuiNodeGeometry.nodeDy * s;
      if (titleRight > titleLeft) {
        final displayTitle = node.muted ? '${node.title} [M]' : node.title;
        BuiTypography.paintText(
          canvas,
          displayTitle,
          Rect.fromLTRB(titleLeft, rect.top, titleRight, rect.top + headerH),
          metrics: scaledMetrics,
          color: headerTextColor.withValues(alpha: node.muted ? 0.65 : 0.95),
          shadow: true,
        );
      }
    }

    // 6. Output rows & sockets (above inputs)
    final scaledMetrics = metrics.withTextScale(zoom);
    final contentMargin = BuiNodeGeometry.nodeDys * s;

    for (var k = 0; k < node.outputs.length; k++) {
      final sock = node.outputs[k];
      final center = BuiNodeGeometry.socketCenterScreen(
        node,
        isOutput: true,
        index: k,
        pan: pan,
        uiScale: metrics.scale,
        zoom: zoom,
      );

      if (!node.collapsed && s > 0.30) {
        final rowRect = Rect.fromLTWH(
          rect.left + contentMargin,
          center.dy - headerH * 0.5,
          math.max(0.0, rect.width - contentMargin * 2.0),
          headerH,
        );
        BuiTypography.paintText(
          canvas,
          sock.name,
          rowRect,
          metrics: scaledMetrics,
          color: theme.text.withValues(alpha: node.muted ? 0.55 : 1.0),
          align: TextAlign.right,
        );
      }

      final ref = BuiSocketRef(
        nodeId: node.id,
        socketId: sock.id,
        isOutput: true,
        index: k,
      );
      _paintSocketGlyph(
        canvas,
        center: center,
        socket: sock,
        scaleZoom: s,
        highlighted: ref == hoveredSocket || ref == draggedLink?.snappedTarget,
      );
    }

    // 7. Input rows, unlinked defaultValue controls, & sockets
    for (var k = 0; k < node.inputs.length; k++) {
      final sock = node.inputs[k];
      final center = BuiNodeGeometry.socketCenterScreen(
        node,
        isOutput: false,
        index: k,
        pan: pan,
        uiScale: metrics.scale,
        zoom: zoom,
      );
      final isLinked = linkedInputs.contains((node.id, sock.id));
      final ref = BuiSocketRef(
        nodeId: node.id,
        socketId: sock.id,
        isOutput: false,
        index: k,
      );

      if (!node.collapsed && s > 0.30) {
        final fieldRect = BuiNodeGeometry.inputFieldRectScreen(
          node,
          inputIndex: k,
          pan: pan,
          uiScale: metrics.scale,
          zoom: zoom,
        );
        if (!isLinked && sock.defaultValue != null) {
          if (ref != editingInputField) {
            _paintUnlinkedInputControl(
              canvas,
              fieldRect: fieldRect,
              socket: sock,
              scaledMetrics: scaledMetrics,
              scaleZoom: s,
              hovered: ref == hoveredInputField && enabled,
              muted: node.muted,
            );
          }
        } else {
          BuiTypography.paintText(
            canvas,
            sock.name,
            fieldRect,
            metrics: scaledMetrics,
            color: theme.text.withValues(alpha: node.muted ? 0.55 : 1.0),
          );
        }
      }

      _paintSocketGlyph(
        canvas,
        center: center,
        socket: sock,
        scaleZoom: s,
        highlighted: ref == hoveredSocket || ref == draggedLink?.snappedTarget,
      );
    }
  }

  void _paintUnlinkedInputControl(
    Canvas canvas, {
    required Rect fieldRect,
    required BuiNodeSocket socket,
    required BuiMetrics scaledMetrics,
    required double scaleZoom,
    required bool hovered,
    required bool muted,
  }) {
    if (fieldRect.width <= 4.0 || fieldRect.height <= 4.0) return;
    final val = socket.defaultValue;
    final st =
        (hovered ? BuiWidgetState.hovered : BuiWidgetState.none) |
        (muted || !enabled ? BuiWidgetState.disabled : BuiWidgetState.none) |
        BuiWidgetState.suppressBottomEmboss;

    if (val is bool) {
      final boxSz = math.min(fieldRect.height * 0.78, 14.0 * scaleZoom);
      final chkRect = Rect.fromLTWH(
        fieldRect.left,
        fieldRect.center.dy - boxSz * 0.5,
        boxSz,
        boxSz,
      );
      final chkState = st | (val ? BuiWidgetState.selected : 0);
      final resolved = BuiWidgetPainter.paintWidgetBase(
        canvas,
        chkRect,
        wcol: theme.option,
        theme: theme,
        metrics: scaledMetrics,
        state: chkState,
        corners: BuiCorners.all,
        roundnessOverride: 0.2,
      );
      if (val) {
        BuiWidgetPainter.paintCheckmark(
          canvas,
          chkRect,
          resolved.item,
          scaleZoom,
        );
      }
      final labelLeft = chkRect.right + 5.0 * scaleZoom;
      if (fieldRect.right > labelLeft) {
        BuiTypography.paintText(
          canvas,
          socket.name,
          Rect.fromLTRB(
            labelLeft,
            fieldRect.top,
            fieldRect.right,
            fieldRect.bottom,
          ),
          metrics: scaledMetrics,
          color: theme.text.withValues(alpha: muted ? 0.55 : 1.0),
        );
      }
      return;
    }

    if (val is Color) {
      final swatchW = math.min(fieldRect.width * 0.42, 46.0 * scaleZoom);
      final swatchRect = Rect.fromLTWH(
        fieldRect.right - swatchW,
        fieldRect.top + 1.0 * scaleZoom,
        swatchW,
        math.max(0.0, fieldRect.height - 2.0 * scaleZoom),
      );
      final swatchRRect = BuiCorners.toRRect(
        swatchRect,
        BuiCorners.all,
        3.0 * scaleZoom,
      );
      if (val.a < 1.0) {
        canvas.save();
        canvas.clipRRect(swatchRRect);
        BuiWidgetPainter.paintCheckerboard(canvas, swatchRect, scaleZoom);
        canvas.restore();
      }
      canvas.drawRRect(swatchRRect, Paint()..color = val);
      canvas.drawRRect(
        swatchRRect,
        Paint()
          ..color = hovered ? theme.textHi : theme.nodeOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = metrics.px,
      );

      final labelRight = swatchRect.left - 4.0 * scaleZoom;
      if (labelRight > fieldRect.left) {
        BuiTypography.paintText(
          canvas,
          socket.name,
          Rect.fromLTRB(
            fieldRect.left,
            fieldRect.top,
            labelRight,
            fieldRect.bottom,
          ),
          metrics: scaledMetrics,
          color: theme.text.withValues(alpha: muted ? 0.55 : 1.0),
        );
      }
      return;
    }

    if (val is num) {
      final resolved = BuiWidgetPainter.paintWidgetBase(
        canvas,
        fieldRect,
        wcol: theme.num,
        theme: theme,
        metrics: scaledMetrics,
        state: st,
        corners: BuiCorners.all,
        roundnessOverride: 0.22,
      );
      if (hovered) {
        BuiWidgetPainter.paintNumberStepArrows(
          canvas,
          fieldRect,
          resolved.text,
        );
      }
      final isInt = socket.type == BuiSocketType.int || val is int;
      final formatted = BuiFloatPrecision.formatValue(
        val.toDouble(),
        isInt: isInt,
      );
      final padX = (hovered ? 11.0 : 6.0) * scaleZoom;
      final inner = Rect.fromLTRB(
        fieldRect.left + padX,
        fieldRect.top,
        fieldRect.right - padX,
        fieldRect.bottom,
      );
      if (inner.width > 4.0) {
        final valW = BuiTypography.measureWidth(
          formatted,
          metrics: scaledMetrics,
        );
        BuiTypography.paintText(
          canvas,
          formatted,
          inner,
          metrics: scaledMetrics,
          color: resolved.text,
          align: TextAlign.right,
        );
        final nameRight = inner.right - valW - 4.0 * scaleZoom;
        if (nameRight > inner.left) {
          BuiTypography.paintText(
            canvas,
            socket.name,
            Rect.fromLTRB(inner.left, inner.top, nameRight, inner.bottom),
            metrics: scaledMetrics,
            color: resolved.text.withValues(alpha: resolved.text.a * 0.88),
          );
        }
      }
      return;
    }

    // String or fallback value
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      fieldRect,
      wcol: theme.textfield,
      theme: theme,
      metrics: scaledMetrics,
      state: st,
      corners: BuiCorners.all,
      roundnessOverride: 0.2,
    );
    final strVal = val.toString();
    final inner = fieldRect.deflate(5.0 * scaleZoom);
    if (inner.width > 4.0) {
      final display = socket.name.isEmpty ? strVal : '${socket.name}: $strVal';
      BuiTypography.paintText(
        canvas,
        display,
        Rect.fromLTRB(inner.left, fieldRect.top, inner.right, fieldRect.bottom),
        metrics: scaledMetrics,
        color: resolved.text,
      );
    }
  }

  void _paintSocketGlyph(
    Canvas canvas, {
    required Offset center,
    required BuiNodeSocket socket,
    required double scaleZoom,
    required bool highlighted,
  }) {
    final baseR = BuiNodeGeometry.sockRadius * scaleZoom;
    final r = highlighted ? baseR * 1.28 : baseR;
    final borderW = math.max(1.0, 1.15 * metrics.px);
    final wireColor = theme.nodeWire.withValues(alpha: 1.0);
    final fillColor = highlighted
        ? Color.lerp(socket.type.color, const Color(0xFFFFFFFF), 0.30)!
        : socket.type.color;

    switch (socket.shape) {
      case BuiSocketShape.circle:
        canvas.drawCircle(center, r + borderW, Paint()..color = wireColor);
        canvas.drawCircle(center, r, Paint()..color = fillColor);
        if (socket.type == BuiSocketType.virtual) {
          canvas.drawCircle(center, r * 0.55, Paint()..color = theme.nodeBody);
        }

      case BuiSocketShape.diamond:
      case BuiSocketShape.diamondDot:
        final dOuter = (r + borderW) * 1.22;
        final dInner = r * 1.22;
        Path diamond(double rad) => Path()
          ..moveTo(center.dx, center.dy - rad)
          ..lineTo(center.dx + rad, center.dy)
          ..lineTo(center.dx, center.dy + rad)
          ..lineTo(center.dx - rad, center.dy)
          ..close();
        canvas.drawPath(diamond(dOuter), Paint()..color = wireColor);
        canvas.drawPath(diamond(dInner), Paint()..color = fillColor);
        if (socket.shape == BuiSocketShape.diamondDot) {
          canvas.drawCircle(
            center,
            math.max(1.2, r * 0.36),
            Paint()..color = wireColor,
          );
        }

      case BuiSocketShape.square:
        final outerRect = Rect.fromCenter(
          center: center,
          width: (r + borderW) * 1.9,
          height: (r + borderW) * 1.9,
        );
        final innerRect = Rect.fromCenter(
          center: center,
          width: r * 1.9,
          height: r * 1.9,
        );
        final cr = Radius.circular(math.max(1.0, r * 0.28));
        canvas.drawRRect(
          RRect.fromRectAndRadius(outerRect, cr),
          Paint()..color = wireColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(innerRect, cr),
          Paint()..color = fillColor,
        );
    }
  }

  void _paintDashedMarquee(Canvas canvas, Rect rawRect) {
    final rect = Rect.fromLTRB(
      math.min(rawRect.left, rawRect.right),
      math.min(rawRect.top, rawRect.bottom),
      math.max(rawRect.left, rawRect.right),
      math.max(rawRect.top, rawRect.bottom),
    );
    canvas.drawRect(rect, Paint()..color = const Color(0x12FFFFFF));

    final dashPaint = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, metrics.px);

    final dashLen = 5.0 * metrics.scale;
    final gapLen = 4.0 * metrics.scale;

    void drawDashedEdge(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total <= 0) return;
      final dir = (b - a) / total;
      var dist = 0.0;
      while (dist < total) {
        final end = math.min(total, dist + dashLen);
        canvas.drawLine(a + dir * dist, a + dir * end, dashPaint);
        dist += dashLen + gapLen;
      }
    }

    drawDashedEdge(rect.topLeft, rect.topRight);
    drawDashedEdge(rect.topRight, rect.bottomRight);
    drawDashedEdge(rect.bottomRight, rect.bottomLeft);
    drawDashedEdge(rect.bottomLeft, rect.topLeft);
  }

  void _paintKnifeTrail(Canvas canvas, List<Offset> trail) {
    final path = Path()..moveTo(trail.first.dx, trail.first.dy);
    for (var i = 1; i < trail.length; i++) {
      path.lineTo(trail[i].dx, trail[i].dy);
    }

    // Subtle dark outer shadow/casing for visibility on both Dark & Light themes
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(3.0, 3.6 * metrics.scale)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Crisp Blender red knife cut polyline
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFF3B3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, 2.0 * metrics.scale)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotR = math.max(2.5, 3.0 * metrics.scale);
    canvas.drawCircle(
      trail.first,
      dotR,
      Paint()..color = const Color(0xFFFF3B3B),
    );
    canvas.drawCircle(
      trail.last,
      dotR,
      Paint()..color = const Color(0xFFFF3B3B),
    );
  }

  @override
  bool shouldRepaint(BuiNodeCanvasPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.nodes != nodes ||
      oldDelegate.links != links ||
      oldDelegate.pan != pan ||
      oldDelegate.zoom != zoom ||
      oldDelegate.noodleCurving != noodleCurving ||
      oldDelegate.activeNodeId != activeNodeId ||
      oldDelegate.hoveredSocket != hoveredSocket ||
      oldDelegate.hoveredInputField != hoveredInputField ||
      oldDelegate.editingInputField != editingInputField ||
      oldDelegate.draggedLink != draggedLink ||
      oldDelegate.boxSelectRect != boxSelectRect ||
      oldDelegate.knifeTrail != knifeTrail ||
      oldDelegate.enabled != enabled ||
      oldDelegate.showFocusRing != showFocusRing;
}
