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
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Vector primitive kinds supported by [BuiCanvas] (`tk.Canvas` &
/// `examples/svg_demo.c` parity).
enum BuiCanvasShapeType {
  line,
  rect,
  roundRect,
  oval,
  arc,
  polygon,
  polyline,
  text,
}

/// Retained-mode 2D vector item managed by [BuiCanvasController].
@immutable
class BuiCanvasItem {
  BuiCanvasItem({
    required this.id,
    required this.shape,
    Set<String> tags = const <String>{},
    this.zIndex = 0,
    List<Offset> points = const <Offset>[],
    this.bounds,
    this.cornerRadius = 0.0,
    this.startAngle = 0.0,
    this.sweepAngle = math.pi * 0.5,
    this.useCenter = false,
    this.text,
    this.fontSize = 12.0,
    this.fillColor,
    this.strokeColor,
    this.strokeWidth = 1.0,
    List<double>? dashPattern,
  }) : tags = Set<String>.unmodifiable(tags),
       points = List<Offset>.unmodifiable(points),
       dashPattern = dashPattern != null
           ? List<double>.unmodifiable(dashPattern)
           : null;

  /// Unique integer identifier assigned to this item within a [BuiCanvasController].
  final int id;

  /// Unmodifiable set of string tags used for batch lookup, movement, and deletion.
  final Set<String> tags;

  /// Stacking order (lower values paint behind higher values).
  final int zIndex;

  /// Geometric primitive kind to render.
  final BuiCanvasShapeType shape;

  /// Ordered vertices or anchor points (used by line, polyline, polygon, and text).
  final List<Offset> points;

  /// Bounding rectangle (used by rect, roundRect, oval, and arc shapes).
  final Rect? bounds;

  /// Corner radius in logical pixels for [BuiCanvasShapeType.roundRect].
  final double cornerRadius;

  /// Starting angle in radians for [BuiCanvasShapeType.arc].
  final double startAngle;

  /// Angular sweep in radians for [BuiCanvasShapeType.arc].
  final double sweepAngle;

  /// Whether an arc closes through the center to form a pie wedge.
  final bool useCenter;

  /// Text string rendered when [shape] is [BuiCanvasShapeType.text].
  final String? text;

  /// Font size in logical pixels for [BuiCanvasShapeType.text].
  final double fontSize;

  /// Optional interior fill color (`null` paints unfilled).
  final Color? fillColor;

  /// Optional outline stroke color (`null` paints unstroked).
  final Color? strokeColor;

  /// Stroke width in logical pixels.
  final double strokeWidth;

  /// Optional dash/gap pattern lengths for stroked primitives.
  final List<double>? dashPattern;

  /// Returns a copy of this item with the specified properties replaced.
  BuiCanvasItem copyWith({
    Set<String>? tags,
    int? zIndex,
    BuiCanvasShapeType? shape,
    List<Offset>? points,
    Rect? bounds,
    double? cornerRadius,
    double? startAngle,
    double? sweepAngle,
    bool? useCenter,
    String? text,
    double? fontSize,
    Color? fillColor,
    bool clearFill = false,
    Color? strokeColor,
    bool clearStroke = false,
    double? strokeWidth,
    List<double>? dashPattern,
    bool clearDashPattern = false,
  }) {
    return BuiCanvasItem(
      id: id,
      tags: tags ?? this.tags,
      zIndex: zIndex ?? this.zIndex,
      shape: shape ?? this.shape,
      points: points ?? this.points,
      bounds: bounds ?? this.bounds,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      startAngle: startAngle ?? this.startAngle,
      sweepAngle: sweepAngle ?? this.sweepAngle,
      useCenter: useCenter ?? this.useCenter,
      text: text ?? this.text,
      fontSize: fontSize ?? this.fontSize,
      fillColor: clearFill ? null : (fillColor ?? this.fillColor),
      strokeColor: clearStroke ? null : (strokeColor ?? this.strokeColor),
      strokeWidth: strokeWidth ?? this.strokeWidth,
      dashPattern: clearDashPattern ? null : (dashPattern ?? this.dashPattern),
    );
  }

  /// Returns a translated copy shifted by [delta].
  BuiCanvasItem translated(Offset delta) {
    return copyWith(
      points: points.isEmpty
          ? points
          : <Offset>[for (final p in points) p + delta],
      bounds: bounds?.shift(delta),
    );
  }

  /// Geometric hit-test at [localPos] within [hitSlop] logical pixels.
  bool containsPoint(Offset localPos, {double hitSlop = 5.0}) {
    final tol = math.max(hitSlop, strokeWidth * 0.5 + 2.0);
    switch (shape) {
      case BuiCanvasShapeType.line:
        if (points.length < 2) return false;
        return _distToSegment(localPos, points[0], points[1]) <= tol;
      case BuiCanvasShapeType.polyline:
        for (var i = 0; i + 1 < points.length; i++) {
          if (_distToSegment(localPos, points[i], points[i + 1]) <= tol) {
            return true;
          }
        }
        return false;
      case BuiCanvasShapeType.polygon:
        if (points.length < 3) return false;
        if (fillColor != null && fillColor!.a > 0) {
          final path = Path()..addPolygon(points, true);
          if (path.contains(localPos)) return true;
        }
        for (var i = 0; i < points.length; i++) {
          final next = points[(i + 1) % points.length];
          if (_distToSegment(localPos, points[i], next) <= tol) return true;
        }
        return false;
      case BuiCanvasShapeType.rect:
        final b = bounds;
        if (b == null) return false;
        if (fillColor != null && fillColor!.a > 0) {
          return b.inflate(hitSlop * 0.5).contains(localPos);
        }
        return b.inflate(tol).contains(localPos) &&
            !b.deflate(tol).contains(localPos);
      case BuiCanvasShapeType.roundRect:
        final b = bounds;
        if (b == null) return false;
        final rr = RRect.fromRectAndRadius(b, Radius.circular(cornerRadius));
        if (fillColor != null && fillColor!.a > 0) {
          return rr.inflate(hitSlop * 0.5).contains(localPos);
        }
        return rr.inflate(tol).contains(localPos) &&
            !rr.deflate(tol).contains(localPos);
      case BuiCanvasShapeType.oval:
      case BuiCanvasShapeType.arc:
        final b = bounds;
        if (b == null || b.width <= 0 || b.height <= 0) return false;
        final rx = b.width * 0.5;
        final ry = b.height * 0.5;
        final dx = (localPos.dx - b.center.dx) / (rx + tol);
        final dy = (localPos.dy - b.center.dy) / (ry + tol);
        final normDist = dx * dx + dy * dy;
        if (normDist > 1.0) return false;
        if (shape == BuiCanvasShapeType.oval &&
            fillColor != null &&
            fillColor!.a > 0) {
          return true;
        }
        if (shape == BuiCanvasShapeType.arc) {
          final path = Path();
          if (useCenter) {
            path.moveTo(b.center.dx, b.center.dy);
            path.arcTo(b, startAngle, sweepAngle, false);
            path.close();
          } else {
            path.addArc(b, startAngle, sweepAngle);
          }
          if (useCenter && fillColor != null && fillColor!.a > 0) {
            return path.contains(localPos);
          }
        }
        final innerRx = math.max(0.1, rx - tol);
        final innerRy = math.max(0.1, ry - tol);
        final idx = (localPos.dx - b.center.dx) / innerRx;
        final idy = (localPos.dy - b.center.dy) / innerRy;
        return (idx * idx + idy * idy) >= 1.0;
      case BuiCanvasShapeType.text:
        final origin = points.isNotEmpty ? points.first : Offset.zero;
        final txt = text ?? '';
        final approxW = math.max(16.0, txt.length * fontSize * 0.62);
        final approxH = fontSize * 1.35;
        return Rect.fromLTWH(
          origin.dx,
          origin.dy,
          approxW,
          approxH,
        ).inflate(hitSlop).contains(localPos);
    }
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq <= 1e-9) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq).clamp(
      0.0,
      1.0,
    );
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }
}

/// Retained-mode scene controller for [BuiCanvas] with tag-based mutations,
/// z-ordered hit testing, and valid XML-escaped SVG export (`svg_demo.c`).
class BuiCanvasController extends ChangeNotifier {
  final Map<int, BuiCanvasItem> _itemsById = <int, BuiCanvasItem>{};
  List<BuiCanvasItem>? _sortedCache;
  int _nextId = 1;

  /// Items ordered back-to-front (`zIndex` ascending, then `id` ascending).
  List<BuiCanvasItem> get items {
    if (_sortedCache != null) return _sortedCache!;
    final list = _itemsById.values.toList(growable: false)
      ..sort((BuiCanvasItem a, BuiCanvasItem b) {
        final z = a.zIndex.compareTo(b.zIndex);
        return z != 0 ? z : a.id.compareTo(b.id);
      });
    _sortedCache = List<BuiCanvasItem>.unmodifiable(list);
    return _sortedCache!;
  }

  /// Total number of retained items currently in the scene.
  int get length => _itemsById.length;

  void _invalidateAndNotify() {
    _sortedCache = null;
    notifyListeners();
  }

  /// Adds a pre-constructed [BuiCanvasItem] and returns its assigned ID.
  int addItem(BuiCanvasItem item) {
    final assignedId = item.id > 0 && !_itemsById.containsKey(item.id)
        ? item.id
        : _nextId++;
    if (assignedId >= _nextId) {
      _nextId = assignedId + 1;
    }
    final stored = BuiCanvasItem(
      id: assignedId,
      shape: item.shape,
      tags: item.tags,
      zIndex: item.zIndex,
      points: item.points,
      bounds: item.bounds,
      cornerRadius: item.cornerRadius,
      startAngle: item.startAngle,
      sweepAngle: item.sweepAngle,
      useCenter: item.useCenter,
      text: item.text,
      fontSize: item.fontSize,
      fillColor: item.fillColor,
      strokeColor: item.strokeColor,
      strokeWidth: item.strokeWidth,
      dashPattern: item.dashPattern,
    );
    _itemsById[assignedId] = stored;
    _invalidateAndNotify();
    return assignedId;
  }

  /// Adds a line segment between [p1] and [p2] and returns its assigned ID.
  int addLine(
    Offset p1,
    Offset p2, {
    Color strokeColor = const Color(0xFFE5E5E5),
    double strokeWidth = 1.5,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.line,
        points: <Offset>[p1, p2],
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds an axis-aligned rectangle defined by [rect] and returns its assigned ID.
  int addRect(
    Rect rect, {
    Color? fillColor,
    Color? strokeColor,
    double strokeWidth = 1.0,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.rect,
        bounds: rect,
        fillColor: fillColor,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds a rounded rectangle defined by [rect] and [cornerRadius], returning its ID.
  int addRoundRect(
    Rect rect, {
    double cornerRadius = 6.0,
    Color? fillColor,
    Color? strokeColor,
    double strokeWidth = 1.0,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.roundRect,
        bounds: rect,
        cornerRadius: cornerRadius,
        fillColor: fillColor,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds an ellipse inscribed in [rect] and returns its assigned ID.
  int addOval(
    Rect rect, {
    Color? fillColor,
    Color? strokeColor,
    double strokeWidth = 1.0,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.oval,
        bounds: rect,
        fillColor: fillColor,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds an elliptical arc within [rect] and returns its assigned ID.
  int addArc(
    Rect rect, {
    required double startAngle,
    required double sweepAngle,
    bool useCenter = false,
    Color? fillColor,
    Color? strokeColor = const Color(0xFFE5E5E5),
    double strokeWidth = 1.5,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.arc,
        bounds: rect,
        startAngle: startAngle,
        sweepAngle: sweepAngle,
        useCenter: useCenter,
        fillColor: fillColor,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds a closed polygon from [points] and returns its assigned ID.
  int addPolygon(
    List<Offset> points, {
    Color? fillColor,
    Color? strokeColor,
    double strokeWidth = 1.0,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.polygon,
        points: points,
        fillColor: fillColor,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds an open multi-segment polyline from [points] and returns its assigned ID.
  int addPolyline(
    List<Offset> points, {
    Color strokeColor = const Color(0xFFE5E5E5),
    double strokeWidth = 1.5,
    List<double>? dashPattern,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.polyline,
        points: points,
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Adds a text item displaying [text] at [position] and returns its assigned ID.
  int addText(
    String text,
    Offset position, {
    Color fillColor = const Color(0xFFE5E5E5),
    double fontSize = 12.0,
    Iterable<String> tags = const <String>[],
    int zIndex = 0,
  }) {
    return addItem(
      BuiCanvasItem(
        id: _nextId++,
        shape: BuiCanvasShapeType.text,
        points: <Offset>[position],
        text: text,
        fontSize: fontSize,
        fillColor: fillColor,
        tags: tags.toSet(),
        zIndex: zIndex,
      ),
    );
  }

  /// Looks up a retained item by [id], or returns `null` if absent.
  BuiCanvasItem? getById(int id) => _itemsById[id];

  /// Returns all items carrying [tag], ordered back-to-front.
  List<BuiCanvasItem> findByTag(String tag) {
    return <BuiCanvasItem>[
      for (final item in items)
        if (item.tags.contains(tag)) item,
    ];
  }

  /// Translates the item with [id] by [delta] logical pixels.
  void moveById(int id, Offset delta) {
    final existing = _itemsById[id];
    if (existing == null || delta == Offset.zero) return;
    _itemsById[id] = existing.translated(delta);
    _invalidateAndNotify();
  }

  /// Translates every item carrying [tag] by [delta] logical pixels.
  void moveByTag(String tag, Offset delta) {
    if (delta == Offset.zero) return;
    var changed = false;
    for (final id in _itemsById.keys.toList(growable: false)) {
      final item = _itemsById[id]!;
      if (item.tags.contains(tag)) {
        _itemsById[id] = item.translated(delta);
        changed = true;
      }
    }
    if (changed) _invalidateAndNotify();
  }

  /// Replaces the item with [id] using [updater].
  void updateById(
    int id,
    BuiCanvasItem Function(BuiCanvasItem current) updater,
  ) {
    final existing = _itemsById[id];
    if (existing == null) return;
    _itemsById[id] = updater(existing);
    _invalidateAndNotify();
  }

  /// Batch-updates styling or transforms for every item carrying [tag].
  void updateByTag(
    String tag, {
    Color? fillColor,
    bool clearFill = false,
    Color? strokeColor,
    bool clearStroke = false,
    double? strokeWidth,
    List<double>? dashPattern,
    bool clearDashPattern = false,
    int? zIndex,
    String? text,
    BuiCanvasItem Function(BuiCanvasItem current)? transform,
  }) {
    var changed = false;
    for (final id in _itemsById.keys.toList(growable: false)) {
      final cur = _itemsById[id]!;
      if (!cur.tags.contains(tag)) continue;
      var next = cur.copyWith(
        fillColor: fillColor,
        clearFill: clearFill,
        strokeColor: strokeColor,
        clearStroke: clearStroke,
        strokeWidth: strokeWidth,
        dashPattern: dashPattern,
        clearDashPattern: clearDashPattern,
        zIndex: zIndex,
        text: text,
      );
      if (transform != null) {
        next = transform(next);
      }
      _itemsById[id] = next;
      changed = true;
    }
    if (changed) _invalidateAndNotify();
  }

  /// Removes the item with [id] from the scene if present.
  void deleteById(int id) {
    if (_itemsById.remove(id) != null) {
      _invalidateAndNotify();
    }
  }

  /// Removes every item carrying [tag] from the scene.
  void deleteByTag(String tag) {
    final before = _itemsById.length;
    _itemsById.removeWhere((_, BuiCanvasItem item) => item.tags.contains(tag));
    if (_itemsById.length != before) {
      _invalidateAndNotify();
    }
  }

  /// Removes all items from the scene.
  void clear() {
    if (_itemsById.isEmpty) return;
    _itemsById.clear();
    _invalidateAndNotify();
  }

  /// Hit-tests [localPos] returning matching items ordered top-most first.
  List<BuiCanvasItem> hitTest(Offset localPos, {double hitSlop = 5.0}) {
    final ordered = items;
    final hits = <BuiCanvasItem>[];
    for (var i = ordered.length - 1; i >= 0; i--) {
      final item = ordered[i];
      if (item.containsPoint(localPos, hitSlop: hitSlop)) {
        hits.add(item);
      }
    }
    return hits;
  }

  /// Returns the union of tags on all items hit at [localPos].
  Set<String> hitTestTags(Offset localPos, {double hitSlop = 5.0}) {
    final tags = <String>{};
    for (final item in hitTest(localPos, hitSlop: hitSlop)) {
      tags.addAll(item.tags);
    }
    return tags;
  }

  /// Exports the retained 2D vector scene to valid, strictly XML-escaped SVG
  /// matching `examples/svg_demo.c`.
  String toSvgString({required Size size, Color? backgroundColor}) {
    final w = math.max(1, size.width.round());
    final h = math.max(1, size.height.round());
    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h" viewBox="0 0 $w $h">',
      );

    if (backgroundColor != null && backgroundColor.a > 0) {
      sb.writeln(
        '  <rect x="0" y="0" width="$w" height="$h"${_svgPaintAttrs(backgroundColor, null, 0, null)}/>',
      );
    }

    for (final item in items) {
      final tagAttr = item.tags.isEmpty
          ? ''
          : ' data-tags="${_escapeXml(item.tags.join(' '))}"';
      final paintAttrs = _svgPaintAttrs(
        item.fillColor,
        item.strokeColor,
        item.strokeWidth,
        item.dashPattern,
      );

      switch (item.shape) {
        case BuiCanvasShapeType.line:
          if (item.points.length >= 2) {
            final p0 = item.points[0];
            final p1 = item.points[1];
            sb.writeln(
              '  <line id="item-${item.id}" x1="${_fmt(p0.dx)}" y1="${_fmt(p0.dy)}" x2="${_fmt(p1.dx)}" y2="${_fmt(p1.dy)}"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.rect:
          final b = item.bounds;
          if (b != null) {
            sb.writeln(
              '  <rect id="item-${item.id}" x="${_fmt(b.left)}" y="${_fmt(b.top)}" width="${_fmt(b.width)}" height="${_fmt(b.height)}"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.roundRect:
          final b = item.bounds;
          if (b != null) {
            sb.writeln(
              '  <rect id="item-${item.id}" x="${_fmt(b.left)}" y="${_fmt(b.top)}" width="${_fmt(b.width)}" height="${_fmt(b.height)}" rx="${_fmt(item.cornerRadius)}" ry="${_fmt(item.cornerRadius)}"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.oval:
          final b = item.bounds;
          if (b != null) {
            sb.writeln(
              '  <ellipse id="item-${item.id}" cx="${_fmt(b.center.dx)}" cy="${_fmt(b.center.dy)}" rx="${_fmt(b.width * 0.5)}" ry="${_fmt(b.height * 0.5)}"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.arc:
          final b = item.bounds;
          if (b != null && b.width > 0 && b.height > 0) {
            final d = _svgArcPathData(
              b,
              item.startAngle,
              item.sweepAngle,
              item.useCenter,
            );
            sb.writeln(
              '  <path id="item-${item.id}" d="$d"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.polygon:
          if (item.points.isNotEmpty) {
            final pts = item.points
                .map((Offset p) => '${_fmt(p.dx)},${_fmt(p.dy)}')
                .join(' ');
            sb.writeln(
              '  <polygon id="item-${item.id}" points="$pts"$paintAttrs$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.polyline:
          if (item.points.isNotEmpty) {
            final pts = item.points
                .map((Offset p) => '${_fmt(p.dx)},${_fmt(p.dy)}')
                .join(' ');
            final polyPaint = _svgPaintAttrs(
              null,
              item.strokeColor,
              item.strokeWidth,
              item.dashPattern,
            );
            sb.writeln(
              '  <polyline id="item-${item.id}" points="$pts"$polyPaint$tagAttr/>',
            );
          }
        case BuiCanvasShapeType.text:
          final origin = item.points.isNotEmpty
              ? item.points.first
              : Offset.zero;
          final fill = item.fillColor ?? const Color(0xFFE5E5E5);
          final baselineY = origin.dy + item.fontSize;
          sb.writeln(
            '  <text id="item-${item.id}" x="${_fmt(origin.dx)}" y="${_fmt(baselineY)}" font-family="Inter, sans-serif" font-size="${_fmt(item.fontSize)}" fill="${_hexRgb(fill)}"${fill.a < 0.999 ? ' fill-opacity="${_fmtAlpha(fill.a)}"' : ''}$tagAttr>${_escapeXml(item.text ?? '')}</text>',
          );
      }
    }

    sb.writeln('</svg>');
    return sb.toString();
  }

  static String _fmt(double v) => v.toStringAsFixed(1);
  static String _fmtAlpha(double a) => a.clamp(0.0, 1.0).toStringAsFixed(3);

  static String _hexRgb(Color c) {
    final r = (c.r * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    final g = (c.g * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    final b = (c.b * 255.0)
        .round()
        .clamp(0, 255)
        .toRadixString(16)
        .padLeft(2, '0');
    return '#$r$g$b';
  }

  static String _svgPaintAttrs(
    Color? fill,
    Color? stroke,
    double strokeWidth,
    List<double>? dashPattern,
  ) {
    final sb = StringBuffer();
    if (fill != null && fill.a > 0) {
      sb.write(' fill="${_hexRgb(fill)}"');
      if (fill.a < 0.999) {
        sb.write(' fill-opacity="${_fmtAlpha(fill.a)}"');
      }
    } else {
      sb.write(' fill="none"');
    }
    if (stroke != null && stroke.a > 0 && strokeWidth > 0) {
      sb.write(' stroke="${_hexRgb(stroke)}"');
      if (stroke.a < 0.999) {
        sb.write(' stroke-opacity="${_fmtAlpha(stroke.a)}"');
      }
      sb.write(' stroke-width="${_fmt(strokeWidth)}"');
      if (dashPattern != null && dashPattern.isNotEmpty) {
        final dashes = dashPattern.map(_fmt).join(',');
        sb.write(' stroke-dasharray="$dashes"');
      }
    }
    return sb.toString();
  }

  static String _svgArcPathData(
    Rect b,
    double startAngle,
    double sweepAngle,
    bool useCenter,
  ) {
    final rx = b.width * 0.5;
    final ry = b.height * 0.5;
    final cx = b.center.dx;
    final cy = b.center.dy;
    final clampedSweep = sweepAngle.clamp(-math.pi * 1.9999, math.pi * 1.9999);
    final endAngle = startAngle + clampedSweep;
    final x0 = cx + rx * math.cos(startAngle);
    final y0 = cy + ry * math.sin(startAngle);
    final x1 = cx + rx * math.cos(endAngle);
    final y1 = cy + ry * math.sin(endAngle);
    final largeArc = clampedSweep.abs() > math.pi ? 1 : 0;
    final sweepFlag = clampedSweep >= 0 ? 1 : 0;
    if (useCenter) {
      return 'M ${_fmt(cx)} ${_fmt(cy)} L ${_fmt(x0)} ${_fmt(y0)} A ${_fmt(rx)} ${_fmt(ry)} 0 $largeArc $sweepFlag ${_fmt(x1)} ${_fmt(y1)} Z';
    }
    return 'M ${_fmt(x0)} ${_fmt(y0)} A ${_fmt(rx)} ${_fmt(ry)} 0 $largeArc $sweepFlag ${_fmt(x1)} ${_fmt(y1)}';
  }

  static String _escapeXml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}

/// Interactive retained-mode 2D vector canvas widget.
class BuiCanvas extends StatefulWidget {
  const BuiCanvas({
    super.key,
    required this.controller,
    this.width,
    this.height,
    this.backgroundColor,
    this.showGrid = false,
    this.borderRadius = 4.0,
    this.semanticLabel,
    this.onItemDown,
    this.onItemDrag,
    this.onItemHover,
    this.onCanvasDown,
    this.onCanvasDrag,
  });

  final BuiCanvasController controller;
  final double? width;
  final double? height;
  final Color? backgroundColor;
  final bool showGrid;
  final double borderRadius;
  final String? semanticLabel;

  final void Function(BuiCanvasItem item, Offset localPosition)? onItemDown;
  final void Function(BuiCanvasItem item, Offset localPosition, Offset delta)?
  onItemDrag;
  final void Function(BuiCanvasItem? item, Offset localPosition)? onItemHover;
  final ValueChanged<Offset>? onCanvasDown;
  final void Function(Offset localPosition, Offset delta)? onCanvasDrag;

  @override
  State<BuiCanvas> createState() => _BuiCanvasState();
}

class _BuiCanvasState extends State<BuiCanvas> {
  int? _activeItemId;
  int? _hoveredItemId;
  Offset? _lastPointerPos;

  void _handleHover(PointerHoverEvent ev) {
    final hits = widget.controller.hitTest(ev.localPosition);
    final top = hits.isNotEmpty ? hits.first : null;
    if (top?.id != _hoveredItemId) {
      setState(() => _hoveredItemId = top?.id);
    }
    widget.onItemHover?.call(top, ev.localPosition);
  }

  void _handlePointerDown(PointerDownEvent ev) {
    _lastPointerPos = ev.localPosition;
    final hits = widget.controller.hitTest(ev.localPosition);
    if (hits.isNotEmpty) {
      final top = hits.first;
      _activeItemId = top.id;
      widget.onItemDown?.call(top, ev.localPosition);
    } else {
      _activeItemId = null;
      widget.onCanvasDown?.call(ev.localPosition);
    }
  }

  void _handlePointerMove(PointerMoveEvent ev) {
    final prev = _lastPointerPos;
    _lastPointerPos = ev.localPosition;
    final delta = prev != null ? (ev.localPosition - prev) : ev.delta;
    if (_activeItemId != null) {
      final current = widget.controller.getById(_activeItemId!);
      if (current != null) {
        widget.onItemDrag?.call(current, ev.localPosition, delta);
        return;
      }
    }
    widget.onCanvasDrag?.call(ev.localPosition, delta);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final rad = widget.borderRadius * metrics.scale;

    Widget surface = Semantics(
      container: true,
      label: widget.semanticLabel ?? '2D Vector Canvas',
      child: MouseRegion(
        cursor:
            _hoveredItemId != null &&
                (widget.onItemDown != null || widget.onItemDrag != null)
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onHover: _handleHover,
        onExit: (_) {
          if (_hoveredItemId != null) {
            setState(() => _hoveredItemId = null);
          }
          widget.onItemHover?.call(null, Offset.zero);
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _handlePointerDown,
          onPointerMove: _handlePointerMove,
          onPointerUp: (_) {
            _activeItemId = null;
            _lastPointerPos = null;
          },
          onPointerCancel: (_) {
            _activeItemId = null;
            _lastPointerPos = null;
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(rad),
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _BuiCanvasScenePainter(
                    items: widget.controller.items,
                    backgroundColor: widget.backgroundColor ?? theme.nodeBack,
                    showGrid: widget.showGrid,
                    borderRadius: rad,
                    theme: theme,
                    metrics: metrics,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        ),
      ),
    );

    if (widget.width != null || widget.height != null) {
      surface = SizedBox(
        width: widget.width,
        height: widget.height,
        child: surface,
      );
    }
    return surface;
  }
}

class _BuiCanvasScenePainter extends CustomPainter {
  const _BuiCanvasScenePainter({
    required this.items,
    required this.backgroundColor,
    required this.showGrid,
    required this.borderRadius,
    required this.theme,
    required this.metrics,
  });

  final List<BuiCanvasItem> items;
  final Color backgroundColor;
  final bool showGrid;
  final double borderRadius;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = backgroundColor);

    if (showGrid) {
      final step = (20.0 * metrics.scale).roundToDouble();
      final gridPaint = Paint()
        ..color = theme.nodeGrid.withValues(alpha: 0.45)
        ..strokeWidth = metrics.px;
      for (var x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (var y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    for (final item in items) {
      _paintItem(canvas, item);
    }

    // Subtle crisp frame outline
    if (theme.panelOutline.a > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(metrics.px * 0.5),
          Radius.circular(math.max(0.0, borderRadius - metrics.px * 0.5)),
        ),
        Paint()
          ..color = theme.panelOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = metrics.px,
      );
    }
  }

  void _paintItem(Canvas canvas, BuiCanvasItem item) {
    if (item.shape == BuiCanvasShapeType.text) {
      final txt = item.text;
      if (txt == null || txt.isEmpty) return;
      final origin = item.points.isNotEmpty ? item.points.first : Offset.zero;
      final tp = TextPainter(
        text: TextSpan(
          text: txt,
          style: BuiTypography.style(
            metrics: metrics,
            color: item.fillColor ?? theme.text,
            fontSizeOverride: item.fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, origin);
      tp.dispose();
      return;
    }

    final path = _buildPath(item);
    if (path == null) return;

    if (item.fillColor != null &&
        item.fillColor!.a > 0 &&
        item.shape != BuiCanvasShapeType.line &&
        item.shape != BuiCanvasShapeType.polyline) {
      canvas.drawPath(path, Paint()..color = item.fillColor!);
    }

    if (item.strokeColor != null &&
        item.strokeColor!.a > 0 &&
        item.strokeWidth > 0) {
      final strokePaint = Paint()
        ..color = item.strokeColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = item.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final dashes = item.dashPattern;
      if (dashes != null && dashes.isNotEmpty) {
        _drawDashedPath(canvas, path, dashes, strokePaint);
      } else {
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  Path? _buildPath(BuiCanvasItem item) {
    switch (item.shape) {
      case BuiCanvasShapeType.line:
        if (item.points.length < 2) return null;
        return Path()
          ..moveTo(item.points[0].dx, item.points[0].dy)
          ..lineTo(item.points[1].dx, item.points[1].dy);
      case BuiCanvasShapeType.rect:
        final b = item.bounds;
        if (b == null) return null;
        return Path()..addRect(b);
      case BuiCanvasShapeType.roundRect:
        final b = item.bounds;
        if (b == null) return null;
        return Path()..addRRect(
          RRect.fromRectAndRadius(b, Radius.circular(item.cornerRadius)),
        );
      case BuiCanvasShapeType.oval:
        final b = item.bounds;
        if (b == null) return null;
        return Path()..addOval(b);
      case BuiCanvasShapeType.arc:
        final b = item.bounds;
        if (b == null) return null;
        final p = Path();
        if (item.useCenter) {
          p.moveTo(b.center.dx, b.center.dy);
          p.arcTo(b, item.startAngle, item.sweepAngle, false);
          p.close();
        } else {
          p.addArc(b, item.startAngle, item.sweepAngle);
        }
        return p;
      case BuiCanvasShapeType.polygon:
        if (item.points.length < 2) return null;
        return Path()..addPolygon(item.points, true);
      case BuiCanvasShapeType.polyline:
        if (item.points.length < 2) return null;
        return Path()..addPolygon(item.points, false);
      case BuiCanvasShapeType.text:
        return null;
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path source,
    List<double> pattern,
    Paint paint,
  ) {
    final sanitized = <double>[
      for (final d in pattern)
        if (d.isFinite && d > 0.25) d,
    ];
    if (sanitized.isEmpty) {
      canvas.drawPath(source, paint);
      return;
    }
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var dist = 0.0;
      var idx = 0;
      var draw = true;
      while (dist < metric.length) {
        final len = sanitized[idx % sanitized.length];
        final next = math.min(metric.length, dist + len);
        if (draw) {
          out.addPath(metric.extractPath(dist, next), Offset.zero);
        }
        dist = next;
        draw = !draw;
        idx++;
      }
    }
    canvas.drawPath(out, paint);
  }

  @override
  bool shouldRepaint(_BuiCanvasScenePainter oldDelegate) =>
      !identical(oldDelegate.items, items) ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
