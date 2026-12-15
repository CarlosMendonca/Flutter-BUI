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
import 'package:flutter_bui/flutter_bui.dart';

import 'bui_chart_axes_and_grid.dart';
import 'bui_chart_data.dart';
import 'bui_chart_format.dart';
import 'bui_chart_interaction.dart';
import 'bui_chart_legend_and_states.dart';
import 'bui_chart_palettes.dart';
import 'bui_chart_semantics.dart';
import 'bui_chart_theme.dart';

/// Camera zoom mode for [BuiSceneView] (`Zoom` in `addons/bui-charts/src/derived/scene.rs`).
enum BuiSceneZoomMode { off, wheel, wheelAndDrag }

/// Polygon or polyline primitive in a [BuiChartScene] (`Shape` in `derived/scene.rs`).
@immutable
class BuiSceneShape {
  const BuiSceneShape({
    required this.points,
    this.fill,
    this.strokeColor,
    this.strokeWidth = 0.0,
    this.tip,
    this.slop = 0.0,
    this.lineStyle = const BuiLineStyle.solid(),
  });

  /// Filled polygon with optional tooltip note index [tip].
  const BuiSceneShape.filled(this.points, Color color, {this.tip})
    : fill = color,
      strokeColor = null,
      strokeWidth = 0.0,
      slop = 0.0,
      lineStyle = const BuiLineStyle.solid();

  /// Open polyline with [strokeWidth] and optional tooltip note index [tip].
  const BuiSceneShape.line(
    this.points,
    Color color,
    this.strokeWidth, {
    this.tip,
    this.lineStyle = const BuiLineStyle.solid(),
  }) : fill = null,
       strokeColor = color,
       slop = 0.0;

  final List<Offset> points;
  final Color? fill;
  final Color? strokeColor;
  final double strokeWidth;
  final int? tip;
  final double slop;
  final BuiLineStyle lineStyle;

  /// Expands hover hit-testing around polygon edges by [extraSlop] pixels.
  BuiSceneShape loose(double extraSlop) => BuiSceneShape(
    points: points,
    fill: fill,
    strokeColor: strokeColor,
    strokeWidth: strokeWidth,
    tip: tip,
    slop: extraSlop,
    lineStyle: lineStyle,
  );

  /// Adds an outline border to a shape (`Shape::outlined`).
  BuiSceneShape outlined(Color color, double width, {BuiLineStyle? style}) =>
      BuiSceneShape(
        points: points,
        fill: fill,
        strokeColor: color,
        strokeWidth: width,
        tip: tip,
        slop: slop,
        lineStyle: style ?? lineStyle,
      );

  /// Hit-tests [at] in unmapped scene coordinates (`Shape::contains`).
  bool contains(Offset at) {
    if (points.isEmpty) return false;
    bool nearSegments(double reach) {
      if (points.length == 1) {
        return (points.first - at).distance <= reach;
      }
      for (var i = 0; i < points.length - 1; i++) {
        if (BuiSceneGeom.distanceToSegment(points[i], points[i + 1], at) <=
            reach) {
          return true;
        }
      }
      return false;
    }

    if (fill != null) {
      if (BuiSceneGeom.inside(points, at)) return true;
      if (slop > 0.0) {
        if (nearSegments(slop)) return true;
        if (points.length >= 2 &&
            BuiSceneGeom.distanceToSegment(points.last, points.first, at) <=
                slop) {
          return true;
        }
      }
      return false;
    }
    final halfW = strokeColor != null ? strokeWidth * 0.5 : 0.0;
    return nearSegments(math.max(slop, halfW + 3.0));
  }

  /// Bounding box of [points] in scene coordinates.
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var minX = points.first.dx;
    var maxX = points.first.dx;
    var minY = points.first.dy;
    var maxY = points.first.dy;
    for (var i = 1; i < points.length; i++) {
      final p = points[i];
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final pad = math.max(2.0, strokeWidth * 0.5 + slop);
    return Rect.fromLTRB(minX - pad, minY - pad, maxX + pad, maxY + pad);
  }
}

/// Text label in a [BuiChartScene] (`Label` in `derived/scene.rs`).
@immutable
class BuiSceneLabel {
  const BuiSceneLabel({
    required this.text,
    required this.at,
    this.align = TextAlign.left,
    this.size = 10.0,
    required this.color,
    this.bold = false,
  });

  final String text;
  final Offset at;
  final TextAlign align;
  final double size;
  final Color color;
  final bool bold;
}

/// Hover tooltip note attached to shapes via `tip` index (`Note` in `scene.rs`).
@immutable
class BuiSceneNote {
  const BuiSceneNote({
    required this.title,
    this.accent,
    this.rows = const <BuiTooltipRow>[],
  });

  /// Convenience constructor matching `(Color?, String, String)` tuples in `scene.rs`.
  factory BuiSceneNote.simple({
    required String title,
    Color? accent,
    List<(Color?, String, String)> rows = const <(Color?, String, String)>[],
  }) {
    return BuiSceneNote(
      title: title,
      accent: accent,
      rows: <BuiTooltipRow>[
        for (final r in rows)
          BuiTooltipRow(color: r.$1, label: r.$2, value: r.$3),
      ],
    );
  }

  final String title;
  final Color? accent;
  final List<BuiTooltipRow> rows;
}

/// Inset inner plot box (`Area` in `derived/scene.rs`).
@immutable
class BuiSceneArea {
  const BuiSceneArea({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  factory BuiSceneArea.inset(
    double width,
    double height,
    (double, double, double, double) insets,
  ) {
    return BuiSceneArea(
      left: insets.$1,
      top: insets.$2,
      right: width - insets.$3,
      bottom: height - insets.$4,
    );
  }

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => math.max(1.0, right - left);
  double get height => math.max(1.0, bottom - top);
  Rect get rect => Rect.fromLTRB(left, top, right, bottom);

  bool holds(Offset at) =>
      at.dx >= left - 0.5 &&
      at.dx <= right + 0.5 &&
      at.dy >= top - 0.5 &&
      at.dy <= bottom + 0.5;
}

/// Resolved palette & surface tokens passed to scene layout functions (`Ink`).
@immutable
class BuiSceneInk {
  const BuiSceneInk({
    required this.colors,
    required this.text,
    required this.muted,
    required this.rule,
    required this.background,
    required this.frame,
    required this.metrics,
  });

  factory BuiSceneInk.fromTheme(BuiChartTheme chartTheme) {
    return BuiSceneInk(
      colors: chartTheme.colors,
      text: chartTheme.frame.foreground,
      muted: chartTheme.frame.mutedForeground,
      rule: chartTheme.frame.chartGrid,
      background: chartTheme.frame.background,
      frame: chartTheme.frame,
      metrics: chartTheme.metrics,
    );
  }

  final BuiChartColors colors;
  final Color text;
  final Color muted;
  final Color rule;
  final Color background;
  final BuiChartFrameColors frame;
  final BuiMetrics metrics;
}

/// Layout context passed to [BuiSceneView.layout] (`Frame` in `derived/scene.rs`).
@immutable
class BuiSceneFrame {
  const BuiSceneFrame({
    required this.width,
    required this.height,
    required this.ink,
    required this.hidden,
    required this.focus,
    required this.chartTheme,
  });

  final double width;
  final double height;
  final BuiSceneInk ink;
  final Set<int> hidden;
  final int? focus;
  final BuiChartTheme chartTheme;
}

/// Mutable retained 2D chart scene (`Scene` in `derived/scene.rs`).
class BuiChartScene {
  BuiChartScene({
    List<BuiSceneShape>? shapes,
    List<BuiSceneLabel>? labels,
    List<BuiSceneNote>? notes,
  }) : shapes = shapes ?? <BuiSceneShape>[],
       labels = labels ?? <BuiSceneLabel>[],
       notes = notes ?? <BuiSceneNote>[];

  final List<BuiSceneShape> shapes;
  final List<BuiSceneLabel> labels;
  final List<BuiSceneNote> notes;

  /// Appends a [BuiSceneLabel] (`Scene::label`).
  void addLabel(
    String text,
    Offset at, {
    TextAlign align = TextAlign.left,
    double size = BuiAxisLabelsLayout.textSize,
    required Color color,
    bool bold = false,
  }) {
    labels.add(
      BuiSceneLabel(
        text: text,
        at: at,
        align: align,
        size: size,
        color: color,
        bold: bold,
      ),
    );
  }

  /// Appends a [BuiSceneNote] and returns its `tip` index (`Scene::note`).
  int addNote(BuiSceneNote note) {
    notes.add(note);
    return notes.length - 1;
  }

  /// Clips [points] to [area] and appends polyline runs (`Scene::lines`).
  void addLines(
    Iterable<Offset> points,
    BuiSceneArea area,
    Color color,
    double width, {
    int? tip,
    BuiLineStyle lineStyle = const BuiLineStyle.solid(),
  }) {
    for (final run in BuiSceneGeom.clip(points, area)) {
      shapes.add(
        BuiSceneShape.line(run, color, width, tip: tip, lineStyle: lineStyle),
      );
    }
  }

  /// Appends a 48-step vertical colorbar with high/low labels (`Scene::scale_bar`).
  void addScaleBar(
    Color Function(double t) sample,
    (double, double) domain,
    BuiSceneArea area,
    BuiSceneInk ink, {
    int steps = 48,
  }) {
    final effSteps = math.max(2, steps);
    final stepH = area.height / effSteps;
    for (var step = 0; step < effSteps; step++) {
      final t = 1.0 - (step + 0.5) / effSteps;
      shapes.add(
        BuiSceneShape.filled(
          BuiSceneGeom.rect(
            area.left,
            area.top + step * stepH,
            area.width,
            stepH + 0.5,
          ),
          sample(t),
        ),
      );
    }
    const textSz = BuiAxisLabelsLayout.textSize;
    addLabel(
      BuiChartFormat.trimmed(domain.$2),
      Offset(area.right + 4.0, area.top - textSz * 0.5),
      size: textSz,
      color: ink.muted,
    );
    addLabel(
      BuiChartFormat.trimmed(domain.$1),
      Offset(area.right + 4.0, area.bottom - textSz * 0.5),
      size: textSz,
      color: ink.muted,
    );
  }
}

/// Geometry primitives ported 1:1 from `addons/bui-charts/src/derived/scene.rs`.
abstract final class BuiSceneGeom {
  /// Polar point around [center] with `0` rad at 12 o'clock, clockwise.
  static Offset polar(Offset center, double radius, double angleRadians) {
    return Offset(
      center.dx + radius * math.sin(angleRadians),
      center.dy - radius * math.cos(angleRadians),
    );
  }

  /// Annular sector / pie wedge polygon (`wedge` in `scene.rs`).
  static List<Offset> wedge(
    Offset center,
    (double, double) radii,
    (double, double) angles,
  ) {
    const tau = math.pi * 2.0;
    final steps = math.max(
      2,
      (((angles.$2 - angles.$1).abs() / tau) * 96.0).ceil(),
    );
    List<Offset> arc(double radius) => <Offset>[
      for (var step = 0; step <= steps; step++)
        polar(
          center,
          radius,
          angles.$1 + (angles.$2 - angles.$1) * (step / steps),
        ),
    ];

    final points = arc(radii.$2);
    if (radii.$1 > 0.0) {
      points.addAll(arc(radii.$1).reversed);
    } else {
      points.add(center);
    }
    return points;
  }

  /// Approximates an ellipse with [steps] vertices (`ellipse` in `scene.rs`).
  static List<Offset> ellipse(
    Offset center,
    (double, double) radii, [
    int steps = 64,
  ]) {
    final effSteps = math.max(3, steps);
    const tau = math.pi * 2.0;
    return <Offset>[
      for (var step = 0; step < effSteps; step++)
        Offset(
          center.dx + radii.$1 * math.cos((tau * step) / effSteps),
          center.dy + radii.$2 * math.sin((tau * step) / effSteps),
        ),
    ];
  }

  /// Axis-aligned rectangle polygon (`rect` in `scene.rs`).
  static List<Offset> rect(double x, double y, double width, double height) {
    return <Offset>[
      Offset(x, y),
      Offset(x + width, y),
      Offset(x + width, y + height),
      Offset(x, y + height),
    ];
  }

  /// Pointy-top regular hexagon (`hexagon` in `scene.rs`).
  static List<Offset> hexagon(Offset center, double radius) {
    const tau = math.pi * 2.0;
    return <Offset>[
      for (var corner = 0; corner < 6; corner++)
        polar(center, radius, (tau * corner) / 6.0),
    ];
  }

  /// Quadratic Bézier polyline (`curve` in `scene.rs`).
  static List<Offset> curve(
    Offset from,
    Offset control,
    Offset to, [
    int steps = 24,
  ]) {
    final effSteps = math.max(1, steps);
    return <Offset>[
      for (var step = 0; step <= effSteps; step++)
        () {
          final t = step / effSteps;
          final u = 1.0 - t;
          return Offset(
            u * u * from.dx + 2.0 * u * t * control.dx + t * t * to.dx,
            u * u * from.dy + 2.0 * u * t * control.dy + t * t * to.dy,
          );
        }(),
    ];
  }

  /// Cubic Bézier polyline (used for Sankey/Alluvial ribbons and Bézier links).
  static List<Offset> cubicCurve(
    Offset p0,
    Offset p1,
    Offset p2,
    Offset p3, [
    int steps = 28,
  ]) {
    final effSteps = math.max(1, steps);
    return <Offset>[
      for (var step = 0; step <= effSteps; step++)
        () {
          final t = step / effSteps;
          final u = 1.0 - t;
          final b0 = u * u * u;
          final b1 = 3.0 * u * u * t;
          final b2 = 3.0 * u * t * t;
          final b3 = t * t * t;
          return Offset(
            b0 * p0.dx + b1 * p1.dx + b2 * p2.dx + b3 * p3.dx,
            b0 * p0.dy + b1 * p1.dy + b2 * p2.dy + b3 * p3.dy,
          );
        }(),
    ];
  }

  /// Even-odd ray-casting point-in-polygon test (`inside` in `scene.rs`).
  static bool inside(List<Offset> points, Offset at) {
    if (points.length < 3) return false;
    var odd = false;
    var previous = points.last;
    for (final current in points) {
      if ((current.dy > at.dy) != (previous.dy > at.dy) &&
          at.dx <
              ((previous.dx - current.dx) * (at.dy - current.dy)) /
                      (previous.dy - current.dy) +
                  current.dx) {
        odd = !odd;
      }
      previous = current;
    }
    return odd;
  }

  /// Euclidean distance from [at] to line segment `[a, b]` (`distance` in `scene.rs`).
  static double distanceToSegment(Offset a, Offset b, Offset at) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final lenSq = dx * dx + dy * dy;
    final t = lenSq > 0.0
        ? (((at.dx - a.dx) * dx + (at.dy - a.dy) * dy) / lenSq).clamp(0.0, 1.0)
        : 0.0;
    final projX = a.dx + t * dx;
    final projY = a.dy + t * dy;
    return math.sqrt(
      (at.dx - projX) * (at.dx - projX) + (at.dy - projY) * (at.dy - projY),
    );
  }

  /// Estimated width of [text] at [size] (`text_width` in `scene.rs`).
  static double textWidth(String text, double size, {BuiMetrics? metrics}) {
    if (metrics != null) {
      return BuiTypography.measureWidth(
        text,
        metrics: metrics,
        fontSizeOverride: size * metrics.scale * metrics.textScale,
      );
    }
    return text.runes.length * size * 0.56;
  }

  /// Splits [points] into finite polyline runs inside [area] (`clip` in `scene.rs`).
  static List<List<Offset>> clip(Iterable<Offset> points, BuiSceneArea area) {
    final runs = <List<Offset>>[];
    var current = <Offset>[];
    for (final at in points) {
      if (at.dx.isFinite && at.dy.isFinite && area.holds(at)) {
        current.add(at);
      } else if (current.isNotEmpty) {
        if (current.length > 1) runs.add(current);
        current = <Offset>[];
      }
    }
    if (current.length > 1) {
      runs.add(current);
    }
    return runs;
  }
}

/// Interactive custom-geometry chart view ported 1:1 from `scene_view` in
/// `addons/bui-charts/src/derived/scene.rs`.
///
/// Supports hover hit-testing with `0.35` focus dimming, quadrant-aware popover
/// tooltips, interactive legend filtering, click-to-focus (`clickable`),
/// wheel/drag zoom & pan (`zoom`), double-click zoom reset, and `Semantics`.
class BuiSceneView extends StatefulWidget {
  const BuiSceneView({
    super.key,
    required this.layout,
    this.groups = const <String>[],
    this.groupColors,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.clickable = false,
    this.zoom = BuiSceneZoomMode.off,
    this.uniformZoom = true,
    this.semanticLabel = 'Chart',
    this.semanticSummary,
    this.controller,
    this.isEmpty = false,
    this.emptyMessage = 'No data',
  });

  final BuiChartScene Function(BuiSceneFrame frame) layout;
  final List<String> groups;
  final List<Color>? groupColors;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final bool clickable;
  final BuiSceneZoomMode zoom;
  final bool uniformZoom;
  final String semanticLabel;
  final String? semanticSummary;
  final BuiChartInteractionController? controller;
  final bool isEmpty;
  final String emptyMessage;

  @override
  State<BuiSceneView> createState() => _BuiSceneViewState();
}

class _BuiSceneViewState extends State<BuiSceneView> {
  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController());

  @override
  void didUpdateWidget(BuiSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _updateHover(
    Offset localPosition,
    Size canvasSize,
    BuiChartScene scene,
  ) {
    if (_controller.isDragging) return;
    final unmapped = _controller.camera.unmapPoint(localPosition, canvasSize);
    int? hitTip;
    for (var i = scene.shapes.length - 1; i >= 0; i--) {
      final shape = scene.shapes[i];
      if (shape.tip != null && shape.contains(unmapped)) {
        hitTip = shape.tip;
        break;
      }
    }
    if (hitTip == null || hitTip < 0 || hitTip >= scene.notes.length) {
      _controller.clearHover();
      return;
    }
    final note = scene.notes[hitTip];
    _controller.setHover(
      localPosition: localPosition,
      pointIndex: hitTip,
      tooltip: BuiTooltipPayload(
        localAnchor: localPosition,
        viewportSize: canvasSize,
        title: note.title,
        accentColor: note.accent,
        rows: note.rows,
      ),
    );
  }

  void _activateTipByIndex(int tipIndex, Size canvasSize, BuiChartScene scene) {
    if (tipIndex < 0 || tipIndex >= scene.notes.length) return;
    Rect? tipBounds;
    for (final shape in scene.shapes) {
      if (shape.tip == tipIndex && shape.points.isNotEmpty) {
        tipBounds = tipBounds == null
            ? shape.bounds
            : tipBounds.expandToInclude(shape.bounds);
      }
    }
    final anchor = tipBounds != null
        ? _controller.camera.mapPoint(tipBounds.center, canvasSize)
        : Offset(canvasSize.width * 0.5, canvasSize.height * 0.5);
    final note = scene.notes[tipIndex];
    _controller.setHover(
      localPosition: anchor,
      pointIndex: tipIndex,
      tooltip: BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: canvasSize,
        title: note.title,
        accentColor: note.accent,
        rows: note.rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmpty) {
      return BuiChartEmptyState(message: widget.emptyMessage);
    }

    final chartTheme = BuiChartTheme.of(context);
    final resolvedLegend =
        widget.legend ??
        (widget.groups.isEmpty
            ? const BuiLegendConfig.hidden()
            : const BuiLegendConfig.list());

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final legendEntries = <BuiLegendSeriesEntry>[
          if (resolvedLegend.isVisible && widget.groups.isNotEmpty)
            for (var i = 0; i < widget.groups.length; i++)
              BuiLegendSeriesEntry(
                index: i,
                name: widget.groups[i],
                color:
                    (widget.groupColors != null &&
                        i < widget.groupColors!.length)
                    ? widget.groupColors![i]
                    : chartTheme.colors.series(i),
                hidden: _controller.isSeriesHidden(i),
              ),
        ];

        final legendWidget = legendEntries.isEmpty
            ? null
            : BuiChartLegend(
                config: resolvedLegend,
                entries: legendEntries,
                onToggleSeries: (int idx, {required bool append}) =>
                    _controller.toggleLegendSeries(
                      idx,
                      widget.groups.length,
                      append: append,
                    ),
              );

        final canvasPane = Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final width = math.max(
                1.0,
                constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0,
              );
              final height = math.max(
                1.0,
                constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0,
              );
              final canvasSize = Size(width, height);
              final canvasBounds = Offset.zero & canvasSize;

              final frame = BuiSceneFrame(
                width: width,
                height: height,
                ink: BuiSceneInk.fromTheme(chartTheme),
                hidden: _controller.hiddenSeries,
                focus: _controller.focusedIndex,
                chartTheme: chartTheme,
              );
              final scene = widget.layout(frame);

              final semanticMarks = <BuiSemanticMark>[];
              if (scene.notes.isNotEmpty && scene.notes.length <= 64) {
                for (var t = 0; t < scene.notes.length; t++) {
                  Rect? unionRect;
                  for (final s in scene.shapes) {
                    if (s.tip == t && s.points.isNotEmpty) {
                      unionRect = unionRect == null
                          ? s.bounds
                          : unionRect.expandToInclude(s.bounds);
                    }
                  }
                  if (unionRect != null) {
                    final topLeft = _controller.camera.mapPoint(
                      unionRect.topLeft,
                      canvasSize,
                    );
                    final bottomRight = _controller.camera.mapPoint(
                      unionRect.bottomRight,
                      canvasSize,
                    );
                    final clamped = Rect.fromPoints(
                      topLeft,
                      bottomRight,
                    ).intersect(canvasBounds);
                    if (clamped.width > 0 && clamped.height > 0) {
                      final note = scene.notes[t];
                      final valSummary = note.rows
                          .map((BuiTooltipRow r) => '${r.label}: ${r.value}')
                          .join(', ');
                      final capturedIdx = t;
                      semanticMarks.add(
                        BuiSemanticMark(
                          bounds: clamped,
                          label: note.title,
                          value: valSummary.isEmpty ? null : valSummary,
                          selected: _controller.focusedIndex == capturedIdx,
                          onTap: widget.clickable
                              ? () => _controller.setFocusedIndex(
                                  _controller.focusedIndex == capturedIdx
                                      ? null
                                      : capturedIdx,
                                )
                              : () => _activateTipByIndex(
                                  capturedIdx,
                                  canvasSize,
                                  scene,
                                ),
                        ),
                      );
                    }
                  }
                }
              }

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _ScenePainter(
                  scene: scene,
                  camera: _controller.camera,
                  hoveredTip: _controller.hoveredPointIndex,
                  chartTheme: chartTheme,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  BuiChartCrosshairAndTooltipOverlay(
                    controller: _controller,
                    plotRect: canvasBounds,
                    tooltipConfig: widget.tooltip,
                  ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) =>
                    _updateHover(e.localPosition, canvasSize, scene),
                onExit: (_) => _controller.clearHover(),
                cursor: widget.clickable
                    ? SystemMouseCursors.click
                    : MouseCursor.defer,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent e) {
                    if (widget.zoom != BuiSceneZoomMode.off &&
                        e.buttons == kPrimaryMouseButton) {
                      final now = DateTime.now();
                      if (_lastPrimaryDownTime != null &&
                          _lastPrimaryDownPos != null &&
                          now
                                  .difference(_lastPrimaryDownTime!)
                                  .inMilliseconds <=
                              300 &&
                          (e.localPosition - _lastPrimaryDownPos!).distance <=
                              12.0) {
                        _lastPrimaryDownTime = null;
                        _lastPrimaryDownPos = null;
                        _controller.resetZoom();
                        return;
                      }
                      _lastPrimaryDownTime = now;
                      _lastPrimaryDownPos = e.localPosition;
                    }
                  },
                  onPointerSignal: (PointerSignalEvent signal) {
                    if (widget.zoom != BuiSceneZoomMode.off &&
                        signal is PointerScrollEvent) {
                      _controller.handleSceneWheelZoom(
                        event: signal,
                        canvasBounds: canvasBounds,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: widget.clickable
                        ? (TapUpDetails d) {
                            _updateHover(d.localPosition, canvasSize, scene);
                            final nextTip = _controller.hoveredPointIndex;
                            _controller.setFocusedIndex(
                              _controller.focusedIndex == nextTip
                                  ? null
                                  : nextTip,
                            );
                          }
                        : null,
                    onPanStart: widget.zoom != BuiSceneZoomMode.off
                        ? (DragStartDetails d) {
                            final shift =
                                HardwareKeyboard.instance.isShiftPressed;
                            final pan =
                                widget.zoom == BuiSceneZoomMode.wheel || shift;
                            if (pan && _controller.camera.isHome) return;
                            _controller.beginDrag(d.localPosition, pan: pan);
                          }
                        : null,
                    onPanUpdate: widget.zoom != BuiSceneZoomMode.off
                        ? (DragUpdateDetails d) => _controller.updateDrag(
                            d.localPosition,
                            plotRect: canvasBounds,
                            sceneMode: true,
                          )
                        : null,
                    onPanEnd: widget.zoom != BuiSceneZoomMode.off
                        ? (_) => _controller.endSceneDrag(
                            canvasBounds,
                            uniform: widget.uniformZoom,
                          )
                        : null,
                    child: surface,
                  ),
                ),
              );

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue: widget.semanticSummary,
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                marks: semanticMarks,
                onKeyEvent: scene.notes.isEmpty
                    ? null
                    : (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: scene.notes.length,
                            onActivateIndex: (int idx) =>
                                _activateTipByIndex(idx, canvasSize, scene),
                          ),
                child: surface,
              );
            },
          ),
        );

        if (legendWidget == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane],
          );
        }
        if (resolvedLegend.isOnRight) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane, legendWidget],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[canvasPane, legendWidget],
        );
      },
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({
    required this.scene,
    required this.camera,
    required this.hoveredTip,
    required this.chartTheme,
  });

  final BuiChartScene scene;
  final BuiSceneCameraView camera;
  final int? hoveredTip;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    final isClipped = !camera.isHome;
    if (isClipped) {
      canvas
        ..save()
        ..clipRect(Offset.zero & size);
    }

    final scale = chartTheme.metrics.scale;
    for (final shape in scene.shapes) {
      if (shape.points.length < 2) continue;
      final dim =
          hoveredTip != null && shape.tip != null && shape.tip != hoveredTip;
      Color fade(Color c) => dim ? c.withValues(alpha: c.a * 0.35) : c;

      final path = Path();
      for (var i = 0; i < shape.points.length; i++) {
        final mapped = camera.mapPoint(shape.points[i], size);
        if (i == 0) {
          path.moveTo(mapped.dx, mapped.dy);
        } else {
          path.lineTo(mapped.dx, mapped.dy);
        }
      }
      if (shape.fill != null) {
        path.close();
        canvas.drawPath(
          path,
          Paint()
            ..color = fade(shape.fill!)
            ..style = PaintingStyle.fill
            ..isAntiAlias = true,
        );
      }
      if (shape.strokeColor != null && shape.strokeWidth > 0.0) {
        BuiAxesAndGridPainter.paintStyledPath(
          canvas,
          path,
          color: fade(shape.strokeColor!),
          strokeWidth: shape.strokeWidth * scale,
          lineStyle: shape.lineStyle,
        );
      }
    }

    for (final label in scene.labels) {
      final mapped = camera.mapPoint(label.at, size);
      if (mapped.dx >= -100.0 &&
          mapped.dx <= size.width + 100.0 &&
          mapped.dy >= -100.0 &&
          mapped.dy <= size.height + 100.0) {
        final fontSize = label.size * scale * chartTheme.metrics.textScale;
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          label.text,
          mapped,
          metrics: chartTheme.metrics,
          color: label.color,
          fontSize: fontSize,
          align: label.align,
          bold: label.bold,
        );
      }
    }

    if (isClipped) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.camera != camera ||
      oldDelegate.hoveredTip != hoveredTip ||
      oldDelegate.chartTheme != chartTheme;
}
