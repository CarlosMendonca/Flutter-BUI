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
import 'dart:ui' show Offset, Rect;

import 'bui_node_models.dart';

/// Exact Blender `space_node` layout, coordinate transforms, 24-segment cubic
/// Bezier noodle evaluation, and knife-cut segment intersection math
/// (`kit_nodes.c` / `drawnode.cc` / `node_draw.cc`).
abstract final class BuiNodeGeometry {
  /// Standard node row height in graph units (`NODE_DY = 20.0f` in `kit_nodes.c`).
  static const double nodeDy = 20.0;

  /// Half-unit margin (`NODE_DYS = 10.0f` in `kit_nodes.c`).
  static const double nodeDys = 10.0;

  /// Vertical gap between socket rows (`NODE_ITEM_SPACING_Y = 2.0f`).
  static const double itemSpacingY = 2.0;

  /// Socket radius in graph units (`NODE_SOCKSIZE = 5.0f`).
  static const double sockRadius = 5.0;

  /// Node card corner radius in graph units (`BASIS_RAD = 4.0f`).
  static const double basisRadius = 4.0;

  /// Number of Bezier segments per noodle (`NODE_LINK_RESOL * 2 = 24`).
  static const int bezierSegments = 24;

  /// Converts a graph coordinate to local canvas screen pixels.
  static Offset graphToScreen(
    Offset graphPt, {
    required Offset pan,
    required double uiScale,
    required double zoom,
  }) {
    final s = uiScale * zoom;
    return Offset(pan.dx + graphPt.dx * s, pan.dy + graphPt.dy * s);
  }

  /// Converts a local canvas screen coordinate to graph units.
  static Offset screenToGraph(
    Offset screenPt, {
    required Offset pan,
    required double uiScale,
    required double zoom,
  }) {
    final s = math.max(1e-5, uiScale * zoom);
    return Offset((screenPt.dx - pan.dx) / s, (screenPt.dy - pan.dy) / s);
  }

  /// Computes total height of [node] in graph units (`node_height` in `kit_nodes.c`).
  static double nodeHeightGraph(BuiGraphNode node) {
    if (node.collapsed) return nodeDy;
    final rows = node.outputs.length + node.inputs.length;
    final customExtra = node.customBody != null
        ? (node.customBodyHeight + itemSpacingY)
        : 0.0;
    return nodeDy +
        nodeDys * 0.5 +
        rows * (nodeDy + itemSpacingY) +
        customExtra +
        nodeDys * 0.5;
  }

  /// Bounding rectangle of [node] in graph units.
  static Rect nodeBoundsGraph(BuiGraphNode node) => Rect.fromLTWH(
    node.position.dx,
    node.position.dy,
    math.max(60.0, node.width),
    nodeHeightGraph(node),
  );

  /// Bounding rectangle of [node] in local screen pixels.
  static Rect nodeBoundsScreen(
    BuiGraphNode node, {
    required Offset pan,
    required double uiScale,
    required double zoom,
  }) {
    final s = uiScale * zoom;
    final g = nodeBoundsGraph(node);
    return Rect.fromLTWH(
      pan.dx + g.left * s,
      pan.dy + g.top * s,
      g.width * s,
      g.height * s,
    );
  }

  /// Graph-space Y center of output `index` or input `index` (`socket_y` in `kit_nodes.c`:
  /// outputs first, optional `customBody` in middle, then inputs).
  static double socketYGraph(
    BuiGraphNode node, {
    required bool isOutput,
    required int index,
  }) {
    if (node.collapsed) {
      return node.position.dy + nodeDy * 0.5;
    }
    if (isOutput) {
      return node.position.dy +
          nodeDy +
          nodeDys * 0.5 +
          index * (nodeDy + itemSpacingY) +
          nodeDy * 0.5;
    }
    final customExtra = node.customBody != null
        ? (node.customBodyHeight + itemSpacingY)
        : 0.0;
    final outEnd =
        node.position.dy +
        nodeDy +
        nodeDys * 0.5 +
        node.outputs.length * (nodeDy + itemSpacingY) +
        customExtra;
    return outEnd + index * (nodeDy + itemSpacingY) + nodeDy * 0.5;
  }

  /// Graph-space bounding rect for [BuiGraphNode.customBody] when expanded.
  static Rect? customBodyRectGraph(BuiGraphNode node) {
    if (node.collapsed || node.customBody == null) return null;
    final top =
        node.position.dy +
        nodeDy +
        nodeDys * 0.5 +
        node.outputs.length * (nodeDy + itemSpacingY);
    final w = math.max(60.0, node.width) - nodeDys * 2.0;
    return Rect.fromLTWH(
      node.position.dx + nodeDys,
      top,
      math.max(0.0, w),
      node.customBodyHeight,
    );
  }

  /// Center of a socket in graph coordinates.
  static Offset socketCenterGraph(
    BuiGraphNode node, {
    required bool isOutput,
    required int index,
  }) {
    final w = math.max(60.0, node.width);
    final gx = isOutput ? node.position.dx + w : node.position.dx;
    final gy = socketYGraph(node, isOutput: isOutput, index: index);
    return Offset(gx, gy);
  }

  /// Center of a socket in local screen pixels.
  static Offset socketCenterScreen(
    BuiGraphNode node, {
    required bool isOutput,
    required int index,
    required Offset pan,
    required double uiScale,
    required double zoom,
  }) {
    return graphToScreen(
      socketCenterGraph(node, isOutput: isOutput, index: index),
      pan: pan,
      uiScale: uiScale,
      zoom: zoom,
    );
  }

  /// Screen-space inner row rectangle for input socket [inputIndex] when expanded.
  static Rect inputFieldRectScreen(
    BuiGraphNode node, {
    required int inputIndex,
    required Offset pan,
    required double uiScale,
    required double zoom,
  }) {
    final s = uiScale * zoom;
    final w = math.max(60.0, node.width);
    final x = pan.dx + (node.position.dx + nodeDys) * s;
    final cy =
        pan.dy + socketYGraph(node, isOutput: false, index: inputIndex) * s;
    final rowH = (nodeDy - 2.0) * s;
    return Rect.fromLTWH(
      x,
      cy - rowH * 0.5,
      math.max(0.0, (w - nodeDys * 2.0) * s),
      rowH,
    );
  }

  /// Exact port of `bezier_points` (`calculate_inner_link_bezier_points` in
  /// `kit_nodes.c` lines 432–445): evaluates `segments + 1` points along a cubic
  /// Bezier noodle whose horizontal tangents shrink smoothly as slope -> 0.
  static List<Offset> computeBezierPoints(
    Offset p0,
    Offset p3, {
    double noodleCurving = 4.0,
    int segments = bezierSegments,
  }) {
    final distX = (p0.dx - p3.dx).abs();
    final distY = (p0.dy - p3.dy).abs();
    final slope = distX != 0.0 ? distY / distX : 0.0;
    final clampFactor = math.min(1.0, slope * (4.5 - 0.25 * noodleCurving));
    var dist = noodleCurving * 0.10 * distX * clampFactor;
    if (p3.dx < p0.dx) {
      // Backwards S-curve: ensure outward tangent loop even when vertically aligned.
      dist = math.max(dist, math.min(64.0, distX * 0.45 + 24.0));
    }
    final x1 = p0.dx + dist;
    final x2 = p3.dx - dist;

    final out = List<Offset>.filled(segments + 1, Offset.zero);
    for (var i = 0; i <= segments; i++) {
      final t = i / segments;
      final it = 1.0 - t;
      final a = it * it * it;
      final b = 3.0 * it * it * t;
      final c = 3.0 * it * t * t;
      final d = t * t * t;
      out[i] = Offset(
        a * p0.dx + b * x1 + c * x2 + d * p3.dx,
        a * p0.dy + b * p0.dy + c * p3.dy + d * p3.dy,
      );
    }
    return out;
  }

  /// Exact port of `segments_cross` (`kit_nodes.c` lines 799–806): returns `true`
  /// when segment `a -> b` strictly crosses segment `c -> d`.
  static bool segmentsCross(Offset a, Offset b, Offset c, Offset d) {
    final d1 = (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);
    final d2 = (b.dx - a.dx) * (d.dy - a.dy) - (b.dy - a.dy) * (d.dx - a.dx);
    final d3 = (d.dx - c.dx) * (a.dy - c.dy) - (d.dy - c.dy) * (a.dx - c.dx);
    final d4 = (d.dx - c.dx) * (b.dy - c.dy) - (d.dy - c.dy) * (b.dx - c.dx);
    return (d1 > 0.0) != (d2 > 0.0) && (d3 > 0.0) != (d4 > 0.0);
  }

  /// Tests whether a knife polyline [cutTrail] intersects any segment of [bezierPts].
  static bool doesKnifeIntersectBezier(
    List<Offset> bezierPts,
    List<Offset> cutTrail,
  ) {
    if (bezierPts.length < 2 || cutTrail.length < 2) return false;
    for (var i = 0; i + 1 < bezierPts.length; i++) {
      final pA = bezierPts[i];
      final pB = bezierPts[i + 1];
      for (var j = 0; j + 1 < cutTrail.length; j++) {
        if (segmentsCross(pA, pB, cutTrail[j], cutTrail[j + 1])) {
          return true;
        }
      }
    }
    return false;
  }
}
