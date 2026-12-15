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

import '../../core/core.dart';
import 'legend_layout_guard.dart';

/// Polar web ring shape for [BuiSpider] (`SpiderGrid` in `derived/profile.rs`).
enum BuiSpiderGrid { polygon, circle }

enum _ProfileShape { spiderPolygon, spiderCircle, rose, pattern, parallel }

class _WebData {
  const _WebData({
    required this.axes,
    required this.angles,
    required this.groups,
    required this.names,
    required this.members,
    required this.values,
    this.extents = const <(double, double)>[],
    this.groupColors,
  });

  static _WebData fromRows<T>({
    required List<T> rows,
    required List<String> axes,
    required String Function(T row) name,
    String Function(T row)? group,
    required double Function(T row, int axisIndex) value,
    double angleOffset = 0.0,
    bool computeExtents = false,
  }) {
    final groups = <String>[];
    final members = <int>[];
    final names = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final item = rows[i];
      names.add(name(item));
      if (group != null) {
        final gLabel = group(item);
        var slot = groups.indexOf(gLabel);
        if (slot < 0) {
          groups.add(gLabel);
          slot = groups.length - 1;
        }
        members.add(slot);
      } else {
        members.add(i);
      }
    }
    if (group == null) {
      groups.addAll(names);
    }

    final values = <double>[];
    for (final item in rows) {
      for (var axis = 0; axis < axes.length; axis++) {
        values.add(value(item, axis));
      }
    }

    const tau = math.pi * 2.0;
    final axisDenom = math.max(1, axes.length);
    final angles = <double>[
      for (var axis = 0; axis < axes.length; axis++)
        tau * (axis + angleOffset) / axisDenom,
    ];

    final extents = <(double, double)>[];
    if (computeExtents) {
      for (var axis = 0; axis < axes.length; axis++) {
        var low = double.infinity;
        var high = double.negativeInfinity;
        for (var r = 0; r < names.length; r++) {
          final v = values[r * axes.length + axis];
          if (v.isFinite) {
            if (v < low) low = v;
            if (v > high) high = v;
          }
        }
        extents.add(low <= high ? (low, high) : (0.0, 1.0));
      }
    }

    return _WebData(
      axes: axes,
      angles: angles,
      groups: groups,
      names: names,
      members: members,
      values: values,
      extents: extents,
    );
  }

  final List<String> axes;
  final List<double> angles;
  final List<String> groups;
  final List<String> names;
  final List<int> members;
  final List<double> values;
  final List<(double, double)> extents;
  final List<Color?>? groupColors;

  bool get isEmpty => axes.isEmpty || names.isEmpty;

  double valueAt(int row, int axis) {
    final idx = row * axes.length + axis;
    if (idx < 0 || idx >= values.length) return double.nan;
    return values[idx];
  }

  Color colorForGroup(int groupIndex, BuiChartColors colors) {
    final custom = groupColors;
    if (custom != null && groupIndex >= 0 && groupIndex < custom.length) {
      final c = custom[groupIndex];
      if (c != null) return c;
    }
    return colors.series(groupIndex);
  }

  double peak({required bool stacked}) {
    double finitePos(double v) => (v.isFinite && v > 0.0) ? v : 0.0;
    if (stacked) {
      var best = 0.0;
      for (var axis = 0; axis < axes.length; axis++) {
        var sum = 0.0;
        for (var row = 0; row < names.length; row++) {
          sum += finitePos(valueAt(row, axis));
        }
        if (sum > best) best = sum;
      }
      return best;
    }
    var best = 0.0;
    for (final v in values) {
      final fp = finitePos(v);
      if (fp > best) best = fp;
    }
    return best;
  }
}

class _ProfileLook {
  const _ProfileLook({
    required this.shape,
    required this.levels,
    required this.fillOpacity,
    required this.lineWidth,
    required this.minVal,
    required this.maxVal,
  });

  final _ProfileShape shape;
  final int levels;
  final double fillOpacity;
  final double lineWidth;
  final double minVal;
  final double maxVal;

  bool get isParallel => shape == _ProfileShape.parallel;

  double fraction(double value) {
    final span = maxVal - minVal;
    if (span > 0.0 && value.isFinite) {
      return ((value - minVal) / span).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  String formatValue(double value) {
    final shown = BuiChartFormat.trimmed(value);
    return shape == _ProfileShape.pattern ? '$shown dB' : shown;
  }
}

/// Interactive polar / parallel shell ported 1:1 from `shell` in
/// `addons/bui-charts/src/derived/profile.rs`.
class _ProfileChartShell extends StatefulWidget {
  const _ProfileChartShell({
    required this.web,
    required this.look,
    required this.legend,
    required this.tooltip,
    required this.semanticLabel,
    this.controller,
  });

  final _WebData web;
  final _ProfileLook look;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  @override
  State<_ProfileChartShell> createState() => _ProfileChartShellState();
}

class _ProfileChartShellState extends State<_ProfileChartShell> {
  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        zoomMode: BuiZoomMode.cooperative,
      ));

  @override
  void didUpdateWidget(_ProfileChartShell oldWidget) {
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

  static (Offset, double) _polarFrame(Size size, double scale) {
    final margin = 48.0 * scale;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = math.max(
      10.0,
      math.min(size.width, size.height) * 0.5 - margin,
    );
    return (center, radius);
  }

  static Rect _parallelPlot(Size size, double scale) {
    final left = 56.0 * scale;
    final right = math.max(left + 8.0, size.width - 56.0 * scale);
    final top = 28.0 * scale;
    final bottom = math.max(top + 8.0, size.height - 48.0 * scale);
    return Rect.fromLTRB(left, top, right, bottom);
  }

  static double _columnX(
    Rect plot,
    BuiSceneCameraView view,
    int axis,
    int count,
  ) {
    final x = count > 1 ? axis / (count - 1) : 0.5;
    return plot.left + plot.width * ((x - view.x0) / view.sx);
  }

  static List<Offset?> _parallelRowGeometry(
    Rect plot,
    BuiSceneCameraView view,
    _WebData web,
    int row,
  ) {
    final count = web.axes.length;
    return <Offset?>[
      for (var axis = 0; axis < count; axis++)
        () {
          final v = web.valueAt(row, axis);
          if (!v.isFinite) return null;
          final ext = axis < web.extents.length
              ? web.extents[axis]
              : (0.0, 1.0);
          final share = ext.$2 > ext.$1
              ? (v - ext.$1) / (ext.$2 - ext.$1)
              : 0.5;
          return Offset(
            _columnX(plot, view, axis, count),
            plot.top + plot.height * ((1.0 - share - view.y0) / view.sy),
          );
        }(),
    ];
  }

  int? _nearestPolarAxis(Offset localPos, Size canvasSize, double scale) {
    final (center, radius) = _polarFrame(canvasSize, scale);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist > radius + 24.0 * scale || widget.web.angles.isEmpty) {
      return null;
    }
    const tau = math.pi * 2.0;
    var angle = math.atan2(dx, -dy) % tau;
    if (angle < 0.0) angle += tau;

    var bestAxis = 0;
    var bestDelta = double.infinity;
    for (var i = 0; i < widget.web.angles.length; i++) {
      var diff = (angle - widget.web.angles[i]) % tau;
      if (diff < 0.0) diff += tau;
      diff = math.min(diff, tau - diff);
      if (diff < bestDelta) {
        bestDelta = diff;
        bestAxis = i;
      }
    }
    return bestAxis;
  }

  int? _nearestParallelRow(Offset localPos, Size canvasSize, double scale) {
    if (_controller.isDragging) return null;
    final plot = _parallelPlot(canvasSize, scale);
    final view = _controller.camera;
    final count = widget.web.axes.length;
    if (count < 2 ||
        plot.width <= 0.0 ||
        !plot.inflate(14.0 * scale).contains(localPos)) {
      return null;
    }
    final content =
        view.x0 +
        ((localPos.dx - plot.left) / plot.width).clamp(0.0, 1.0) * view.sx;
    final t = content * (count - 1);
    final axis = t.floor().clamp(0, count - 2);
    final blend = t - axis;
    final reach = 12.0 * scale;

    int? bestRow;
    var bestDist = double.infinity;
    for (var row = 0; row < widget.web.names.length; row++) {
      if (_controller.isSeriesHidden(widget.web.members[row])) continue;
      final pts = _parallelRowGeometry(plot, view, widget.web, row);
      final a = pts[axis];
      final b = pts[axis + 1];
      if (a == null || b == null) continue;
      final interpY = a.dy + (b.dy - a.dy) * blend;
      final d = (interpY - localPos.dy).abs();
      if (d <= reach && d < bestDist) {
        bestDist = d;
        bestRow = row;
      }
    }
    return bestRow;
  }

  void _activatePolarAxis(
    int axis,
    Offset anchor,
    Size canvasSize,
    BuiChartTheme chartTheme,
  ) {
    if (axis < 0 || axis >= widget.web.axes.length) return;
    final rows = <BuiTooltipRow>[
      for (var row = 0; row < widget.web.names.length; row++)
        if (!_controller.isSeriesHidden(widget.web.members[row]))
          BuiTooltipRow(
            color: widget.web.colorForGroup(
              widget.web.members[row],
              chartTheme.colors,
            ),
            label: widget.web.names[row],
            value: widget.look.formatValue(widget.web.valueAt(row, axis)),
          ),
    ];
    _controller.setHover(
      localPosition: anchor,
      pointIndex: axis,
      tooltip: BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: canvasSize,
        title: widget.web.axes[axis],
        rows: rows,
      ),
    );
  }

  void _activateParallelRow(
    int row,
    Offset anchor,
    Size canvasSize,
    BuiChartTheme chartTheme,
  ) {
    if (row < 0 || row >= widget.web.names.length) return;
    final accent = widget.web.colorForGroup(
      widget.web.members[row],
      chartTheme.colors,
    );
    final rows = <BuiTooltipRow>[
      for (var axis = 0; axis < widget.web.axes.length; axis++)
        BuiTooltipRow(
          label: widget.web.axes[axis],
          value: widget.look.formatValue(widget.web.valueAt(row, axis)),
        ),
    ];
    _controller.setHover(
      localPosition: anchor,
      seriesIndex: row,
      pointIndex: row,
      tooltip: BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: canvasSize,
        title: widget.web.names[row],
        accentColor: accent,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.web.isEmpty) {
      return const BuiChartEmptyState();
    }

    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;
    final resolvedLegend = normalizeRightLegend(widget.legend)!;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final legendEntries = <BuiLegendSeriesEntry>[
          if (resolvedLegend.isVisible && widget.web.groups.isNotEmpty)
            for (var i = 0; i < widget.web.groups.length; i++)
              BuiLegendSeriesEntry(
                index: i,
                name: widget.web.groups[i],
                color: widget.web.colorForGroup(i, chartTheme.colors),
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
                      widget.web.groups.length,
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
                constraints.maxHeight.isFinite ? constraints.maxHeight : 240.0,
              );
              final canvasSize = Size(width, height);
              final canvasBounds = Offset.zero & canvasSize;
              final parallelPlot = _parallelPlot(canvasSize, scale);

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _ProfilePainter(
                  web: widget.web,
                  look: widget.look,
                  chartTheme: chartTheme,
                  hiddenSeries: _controller.hiddenSeries,
                  hoveredAxis: widget.look.isParallel
                      ? null
                      : _controller.hoveredPointIndex,
                  hoveredRow: widget.look.isParallel
                      ? _controller.hoveredSeriesIndex
                      : null,
                  camera: _controller.camera,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  BuiChartCrosshairAndTooltipOverlay(
                    controller: _controller,
                    plotRect: widget.look.isParallel
                        ? parallelPlot
                        : canvasBounds,
                    tooltipConfig: widget.tooltip,
                  ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) {
                  if (_controller.isDragging) return;
                  if (widget.look.isParallel) {
                    final hitRow = _nearestParallelRow(
                      e.localPosition,
                      canvasSize,
                      scale,
                    );
                    if (hitRow == null) {
                      _controller.clearHover();
                    } else {
                      _activateParallelRow(
                        hitRow,
                        e.localPosition,
                        canvasSize,
                        chartTheme,
                      );
                    }
                  } else {
                    final hitAxis = _nearestPolarAxis(
                      e.localPosition,
                      canvasSize,
                      scale,
                    );
                    if (hitAxis == null) {
                      _controller.clearHover();
                    } else {
                      _activatePolarAxis(
                        hitAxis,
                        e.localPosition,
                        canvasSize,
                        chartTheme,
                      );
                    }
                  }
                },
                onExit: (_) => _controller.clearHover(),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: widget.look.isParallel
                      ? (PointerDownEvent e) {
                          if (e.buttons == kPrimaryMouseButton &&
                              parallelPlot.contains(e.localPosition)) {
                            final now = DateTime.now();
                            if (_lastPrimaryDownTime != null &&
                                _lastPrimaryDownPos != null &&
                                now
                                        .difference(_lastPrimaryDownTime!)
                                        .inMilliseconds <=
                                    300 &&
                                (e.localPosition - _lastPrimaryDownPos!)
                                        .distance <=
                                    12.0) {
                              _lastPrimaryDownTime = null;
                              _lastPrimaryDownPos = null;
                              _controller.resetZoom();
                              return;
                            }
                            _lastPrimaryDownTime = now;
                            _lastPrimaryDownPos = e.localPosition;
                          }
                        }
                      : null,
                  onPointerSignal: widget.look.isParallel
                      ? (PointerSignalEvent signal) {
                          if (signal is PointerScrollEvent) {
                            _controller.handleSceneWheelZoom(
                              event: signal,
                              canvasBounds: parallelPlot,
                            );
                          }
                        }
                      : null,
                  child: widget.look.isParallel
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (DragStartDetails d) {
                            if (!parallelPlot.contains(d.localPosition)) {
                              return;
                            }
                            _controller.beginDrag(d.localPosition, pan: false);
                          },
                          onPanUpdate: (DragUpdateDetails d) =>
                              _controller.updateDrag(
                                d.localPosition,
                                plotRect: parallelPlot,
                                sceneMode: true,
                              ),
                          onPanEnd: (_) => _controller.endSceneDrag(
                            parallelPlot,
                            uniform: false,
                          ),
                          child: surface,
                        )
                      : surface,
                ),
              );

              final semanticMarks = <BuiSemanticMark>[];
              if (widget.look.isParallel) {
                final limit = math.min(widget.web.names.length, 32);
                for (var r = 0; r < limit; r++) {
                  if (_controller.isSeriesHidden(widget.web.members[r])) {
                    continue;
                  }
                  final pts = _parallelRowGeometry(
                    parallelPlot,
                    _controller.camera,
                    widget.web,
                    r,
                  );
                  final mid = pts.firstWhere(
                    (Offset? p) => p != null,
                    orElse: () => parallelPlot.center,
                  )!;
                  final rect = Rect.fromCenter(
                    center: mid,
                    width: 18,
                    height: 14,
                  ).intersect(canvasBounds);
                  if (rect.width > 0 && rect.height > 0) {
                    final captured = r;
                    semanticMarks.add(
                      BuiSemanticMark(
                        bounds: rect,
                        label: widget.web.names[captured],
                        onTap: () => _activateParallelRow(
                          captured,
                          rect.center,
                          canvasSize,
                          chartTheme,
                        ),
                      ),
                    );
                  }
                }
              } else {
                final (center, radius) = _polarFrame(canvasSize, scale);
                final stepStride = math.max(1, widget.web.axes.length ~/ 24);
                for (var a = 0; a < widget.web.axes.length; a += stepStride) {
                  final tipPt = BuiSceneGeom.polar(
                    center,
                    radius * 0.75,
                    widget.web.angles[a],
                  );
                  final rect = Rect.fromCenter(
                    center: tipPt,
                    width: 16,
                    height: 16,
                  ).intersect(canvasBounds);
                  if (rect.width > 0 && rect.height > 0) {
                    final captured = a;
                    semanticMarks.add(
                      BuiSemanticMark(
                        bounds: rect,
                        label: widget.web.axes[captured],
                        onTap: () => _activatePolarAxis(
                          captured,
                          tipPt,
                          canvasSize,
                          chartTheme,
                        ),
                      ),
                    );
                  }
                }
              }

              final stepCount = widget.look.isParallel
                  ? widget.web.names.length
                  : widget.web.axes.length;

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue:
                    '${widget.web.names.length} series across ${widget.web.axes.length} axes',
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                marks: semanticMarks,
                onKeyEvent: stepCount > 0
                    ? (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: stepCount,
                            onActivateIndex: (int idx) {
                              if (widget.look.isParallel) {
                                _activateParallelRow(
                                  idx,
                                  parallelPlot.center,
                                  canvasSize,
                                  chartTheme,
                                );
                              } else {
                                final (c, r) = _polarFrame(canvasSize, scale);
                                _activatePolarAxis(
                                  idx,
                                  BuiSceneGeom.polar(
                                    c,
                                    r * 0.7,
                                    widget.web.angles[idx],
                                  ),
                                  canvasSize,
                                  chartTheme,
                                );
                              }
                            },
                          )
                    : null,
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

class _ProfilePainter extends CustomPainter {
  const _ProfilePainter({
    required this.web,
    required this.look,
    required this.chartTheme,
    required this.hiddenSeries,
    required this.hoveredAxis,
    required this.hoveredRow,
    required this.camera,
  });

  final _WebData web;
  final _ProfileLook look;
  final BuiChartTheme chartTheme;
  final Set<int> hiddenSeries;
  final int? hoveredAxis;
  final int? hoveredRow;
  final BuiSceneCameraView camera;

  static (Offset, TextAlign) _polarLabelAnchor(
    Offset at,
    Offset center,
    double fontSize,
  ) {
    final align = (at.dx - center.dx).abs() < 4.0
        ? TextAlign.center
        : (at.dx > center.dx ? TextAlign.left : TextAlign.right);
    final lift = at.dy < center.dy ? fontSize : 0.0;
    return (Offset(at.dx, at.dy - lift), align);
  }

  void _paintPoly(
    Canvas canvas,
    List<Offset> points, {
    required bool closed,
    Color? fill,
    Color? stroke,
    double strokeWidth = 1.0,
  }) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    if (closed) path.close();
    if (fill != null && points.length >= 3 && fill.a > 0.0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
    }
    if (stroke != null && strokeWidth > 0.0 && stroke.a > 0.0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = chartTheme.metrics.scale;
    final fontSize =
        BuiAxisLabelsLayout.textSize * scale * chartTheme.metrics.textScale;
    final mutedColor = chartTheme.frame.mutedForeground;
    final ruleColor = chartTheme.frame.chartGrid;
    final px = chartTheme.metrics.px;

    if (look.isParallel) {
      final plot = _ProfileChartShellState._parallelPlot(size, scale);
      final count = web.axes.length;
      final upper = 1.0 - camera.y0;
      final lower = 1.0 - camera.y0 - camera.sy;
      final colStep = count > 1 ? plot.width / (count - 1) : plot.width;
      var maxAxisNameW = 0.0;
      for (final axisName in web.axes) {
        final w = BuiSceneGeom.textWidth(
          axisName,
          BuiAxisLabelsLayout.textSize,
          metrics: chartTheme.metrics,
        );
        if (w > maxAxisNameW) maxAxisNameW = w;
      }
      final staggerAxes = count > 2 && colStep < maxAxisNameW + 8.0 * scale;

      final labels = <(String, Offset, TextAlign)>[];
      for (var axis = 0; axis < count; axis++) {
        final x = _ProfileChartShellState._columnX(plot, camera, axis, count);
        if (x < plot.left - 0.5 || x > plot.right + 0.5) continue;
        canvas.drawLine(
          Offset(x, plot.top),
          Offset(x, plot.bottom),
          Paint()
            ..color = ruleColor
            ..strokeWidth = px,
        );
        final ext = axis < web.extents.length ? web.extents[axis] : (0.0, 1.0);
        final span = ext.$2 - ext.$1;
        final rowShift = (staggerAxes && axis.isOdd)
            ? (fontSize + 2.0 * scale)
            : 0.0;
        labels
          ..add((
            BuiChartFormat.trimmed(ext.$1 + upper * span),
            Offset(x, plot.top - (fontSize + 4.0 * scale)),
            TextAlign.center,
          ))
          ..add((
            BuiChartFormat.trimmed(ext.$1 + lower * span),
            Offset(x, plot.bottom + 3.0 * scale),
            TextAlign.center,
          ))
          ..add((
            web.axes[axis],
            Offset(x, plot.bottom + fontSize + 6.0 * scale + rowShift),
            TextAlign.center,
          ));
      }

      void drawRow(int row, double alpha, double width) {
        final baseColor = web.colorForGroup(
          web.members[row],
          chartTheme.colors,
        );
        final color = baseColor.withValues(alpha: alpha.clamp(0.0, 1.0));
        final pts = _ProfileChartShellState._parallelRowGeometry(
          plot,
          camera,
          web,
          row,
        );
        var currentRun = <Offset>[];
        for (final pt in pts) {
          if (pt != null) {
            currentRun.add(pt);
          } else {
            if (currentRun.length >= 2) {
              _paintPoly(
                canvas,
                currentRun,
                closed: false,
                stroke: color,
                strokeWidth: width * scale,
              );
            }
            currentRun = <Offset>[];
          }
        }
        if (currentRun.length >= 2) {
          _paintPoly(
            canvas,
            currentRun,
            closed: false,
            stroke: color,
            strokeWidth: width * scale,
          );
        }
      }

      final clipRect = camera.isHome ? (Offset.zero & size) : plot;
      canvas
        ..save()
        ..clipRect(clipRect);
      for (var row = 0; row < web.names.length; row++) {
        if (hiddenSeries.contains(web.members[row]) || row == hoveredRow) {
          continue;
        }
        drawRow(
          row,
          hoveredRow != null ? look.fillOpacity * 0.4 : look.fillOpacity,
          look.lineWidth,
        );
      }
      if (hoveredRow != null &&
          !hiddenSeries.contains(web.members[hoveredRow!])) {
        drawRow(hoveredRow!, 1.0, look.lineWidth + 1.5);
      }
      canvas.restore();

      for (final lbl in labels) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          lbl.$1,
          lbl.$2,
          metrics: chartTheme.metrics,
          color: mutedColor,
          fontSize: fontSize,
          align: lbl.$3,
        );
      }
      return;
    }

    // Polar rendering (`Spider`, `NightingaleRose`, `RadiationPattern`).
    final (center, radius) = _ProfileChartShellState._polarFrame(size, scale);
    final count = web.axes.length;
    const tau = math.pi * 2.0;
    final outlineAngles = look.shape == _ProfileShape.spiderPolygon
        ? web.angles
        : <double>[for (var s = 0; s < 72; s++) (tau * s) / 72.0];

    final labels = <(String, Offset, TextAlign)>[];
    final effLevels = math.max(1, look.levels);
    for (var lvl = 1; lvl <= effLevels; lvl++) {
      final r = radius * (lvl / effLevels);
      final ringPts = <Offset>[
        for (final ang in outlineAngles) BuiSceneGeom.polar(center, r, ang),
      ];
      _paintPoly(
        canvas,
        ringPts,
        closed: true,
        stroke: ruleColor,
        strokeWidth: px,
      );
      if (look.shape == _ProfileShape.pattern) {
        final v = look.minVal + (look.maxVal - look.minVal) * (lvl / effLevels);
        final topPt = BuiSceneGeom.polar(center, r, 0.0);
        labels.add((
          look.formatValue(v),
          Offset(topPt.dx + 4.0 * scale, topPt.dy - fontSize * 0.5),
          TextAlign.left,
        ));
      }
    }

    final spokes = <(double, String?)>[];
    if (look.shape == _ProfileShape.pattern) {
      for (var step = 0; step < 12; step++) {
        spokes.add(((tau * step) / 12.0, '${step * 30}°'));
      }
    } else if (look.shape == _ProfileShape.rose) {
      for (var axis = 0; axis < count; axis++) {
        spokes.add(((tau * axis) / math.max(1, count), null));
      }
    } else {
      for (final ang in web.angles) {
        spokes.add((ang, null));
      }
    }

    for (final spoke in spokes) {
      final tip = BuiSceneGeom.polar(center, radius, spoke.$1);
      canvas.drawLine(
        center,
        tip,
        Paint()
          ..color = ruleColor
          ..strokeWidth = px,
      );
      if (spoke.$2 != null) {
        final anchor = _polarLabelAnchor(
          BuiSceneGeom.polar(center, radius + 10.0 * scale, spoke.$1),
          center,
          fontSize,
        );
        labels.add((spoke.$2!, anchor.$1, anchor.$2));
      }
    }

    if (look.shape != _ProfileShape.pattern) {
      for (var i = 0; i < count; i++) {
        final anchor = _polarLabelAnchor(
          BuiSceneGeom.polar(center, radius + 10.0 * scale, web.angles[i]),
          center,
          fontSize,
        );
        labels.add((web.axes[i], anchor.$1, anchor.$2));
      }
    }

    if (look.shape == _ProfileShape.rose) {
      final base = List<double>.filled(count, 0.0);
      final half = tau / math.max(1, count) * 0.5;
      for (var row = 0; row < web.names.length; row++) {
        if (hiddenSeries.contains(web.members[row])) continue;
        final color = web.colorForGroup(web.members[row], chartTheme.colors);
        for (var axis = 0; axis < count; axis++) {
          final val = web.valueAt(row, axis);
          if (!val.isFinite || val <= 0.0) continue;
          final innerR = radius * math.sqrt(look.fraction(base[axis]));
          final outerR = radius * math.sqrt(look.fraction(base[axis] + val));
          base[axis] += val;
          final alpha = (hoveredAxis == null || hoveredAxis == axis)
              ? look.fillOpacity
              : look.fillOpacity * 0.5;
          final wedgePts = BuiSceneGeom.wedge(
            center,
            (innerR, outerR),
            (web.angles[axis] - half + 0.01, web.angles[axis] + half - 0.01),
          );
          _paintPoly(
            canvas,
            wedgePts,
            closed: true,
            fill: color.withValues(alpha: alpha.clamp(0.0, 1.0)),
          );
        }
      }
    } else {
      var minAng = tau;
      var maxAng = 0.0;
      for (final a in web.angles) {
        if (a < minAng) minAng = a;
        if (a > maxAng) maxAng = a;
      }
      final closed =
          look.shape != _ProfileShape.pattern || (maxAng - minAng) > tau * 0.97;

      for (var row = 0; row < web.names.length; row++) {
        if (hiddenSeries.contains(web.members[row])) continue;
        final color = web.colorForGroup(web.members[row], chartTheme.colors);
        final corners = <Offset>[
          for (var axis = 0; axis < count; axis++)
            BuiSceneGeom.polar(
              center,
              radius * look.fraction(web.valueAt(row, axis)),
              web.angles[axis],
            ),
        ];
        _paintPoly(
          canvas,
          corners,
          closed: closed,
          fill: (closed && look.fillOpacity > 0.0)
              ? color.withValues(alpha: look.fillOpacity.clamp(0.0, 1.0))
              : null,
          stroke: color,
          strokeWidth: look.lineWidth * scale,
        );
        for (var axis = 0; axis < corners.length; axis++) {
          final isFocused = hoveredAxis == axis;
          if (look.shape != _ProfileShape.pattern || isFocused) {
            final diam = (isFocused ? 8.0 : 5.0) * scale;
            canvas.drawCircle(
              corners[axis],
              diam * 0.5,
              Paint()..color = color,
            );
          }
        }
      }
    }

    for (final lbl in labels) {
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        lbl.$1,
        lbl.$2,
        metrics: chartTheme.metrics,
        color: mutedColor,
        fontSize: fontSize,
        align: lbl.$3,
      );
    }
  }

  @override
  bool shouldRepaint(_ProfilePainter oldDelegate) =>
      oldDelegate.web != web ||
      oldDelegate.look != look ||
      oldDelegate.chartTheme != chartTheme ||
      oldDelegate.hiddenSeries != hiddenSeries ||
      oldDelegate.hoveredAxis != hoveredAxis ||
      oldDelegate.hoveredRow != hoveredRow ||
      oldDelegate.camera != camera;
}

/// Multi-axis radar / spider web chart (`#57` `spider`, `<Spider>` in
/// `addons/bui-charts/src/derived/profile.rs`).
class BuiSpider<T> extends StatelessWidget {
  const BuiSpider({
    super.key,
    required this.data,
    required this.axes,
    required this.name,
    required this.value,
    this.max,
    this.levels = 5,
    this.grid = BuiSpiderGrid.polygon,
    this.fillOpacity = 0.2,
    this.lineWidth = 2.0,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Spider chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final List<String> axes;
  final String Function(T row) name;
  final double Function(T row, int axisIndex) value;
  final double? max;
  final int levels;
  final BuiSpiderGrid grid;
  final double fillOpacity;
  final double lineWidth;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent() {
    final web = _WebData.fromRows<T>(
      rows: data.rows,
      axes: axes,
      name: name,
      value: value,
    );
    final resolvedMax = max ?? web.peak(stacked: false);
    final look = _ProfileLook(
      shape: grid == BuiSpiderGrid.polygon
          ? _ProfileShape.spiderPolygon
          : _ProfileShape.spiderCircle,
      levels: levels,
      fillOpacity: fillOpacity,
      lineWidth: lineWidth,
      minVal: 0.0,
      maxVal: resolvedMax > 0.0 ? resolvedMax : 1.0,
    );
    return _ProfileChartShell(
      web: web,
      look: look,
      legend: legend,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      controller: controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) return _buildContent();
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext _, _) => _buildContent(),
    );
  }
}

/// Stacked area-proportional (`r ∝ √value`) polar rose / coxcomb chart (`#58`
/// `nightingale-rose`, `<NightingaleRose>` in `derived/profile.rs`).
class BuiNightingaleRose<T> extends StatelessWidget {
  const BuiNightingaleRose({
    super.key,
    required this.data,
    required this.sectors,
    required this.name,
    required this.value,
    this.max,
    this.levels = 4,
    this.fillOpacity = 0.85,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Nightingale Rose chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final List<String> sectors;
  final String Function(T row) name;
  final double Function(T row, int sectorIndex) value;
  final double? max;
  final int levels;
  final double fillOpacity;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent() {
    final web = _WebData.fromRows<T>(
      rows: data.rows,
      axes: sectors,
      name: name,
      value: value,
      angleOffset: 0.5,
    );
    final resolvedMax = max ?? web.peak(stacked: true);
    final look = _ProfileLook(
      shape: _ProfileShape.rose,
      levels: levels,
      fillOpacity: fillOpacity,
      lineWidth: 0.0,
      minVal: 0.0,
      maxVal: resolvedMax > 0.0 ? resolvedMax : 1.0,
    );
    return _ProfileChartShell(
      web: web,
      look: look,
      legend: legend,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      controller: controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) return _buildContent();
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext _, _) => _buildContent(),
    );
  }
}

/// Multi-measure parallel coordinates profile chart with hover highlighting &
/// interactive 2D zoom (`#59` `parallel-coordinates`, `<ParallelCoordinates>`
/// in `addons/bui-charts/src/derived/profile.rs`).
class BuiParallelCoordinates<T> extends StatelessWidget {
  const BuiParallelCoordinates({
    super.key,
    required this.data,
    required this.axes,
    required this.name,
    required this.value,
    this.group,
    this.lineOpacity = 0.6,
    this.lineWidth = 1.5,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Parallel Coordinates chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final List<String> axes;
  final String Function(T row) name;
  final double Function(T row, int axisIndex) value;
  final String Function(T row)? group;
  final double lineOpacity;
  final double lineWidth;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent() {
    final web = _WebData.fromRows<T>(
      rows: data.rows,
      axes: axes,
      name: name,
      group: group,
      value: value,
      computeExtents: true,
    );
    final resolvedLegend =
        legend ??
        (group != null
            ? const BuiLegendConfig.list()
            : const BuiLegendConfig.hidden());
    final look = _ProfileLook(
      shape: _ProfileShape.parallel,
      levels: 1,
      fillOpacity: lineOpacity,
      lineWidth: lineWidth,
      minVal: 0.0,
      maxVal: 1.0,
    );
    return _ProfileChartShell(
      web: web,
      look: look,
      legend: resolvedLegend,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      controller: controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) return _buildContent();
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext _, _) => _buildContent(),
    );
  }
}

/// Polar decibel antenna / acoustic radiation pattern (`#69` `radiation-pattern`,
/// `<RadiationPattern>` in `addons/bui-charts/src/derived/profile.rs`).
class BuiRadiationPattern<T> extends StatelessWidget {
  const BuiRadiationPattern({
    super.key,
    required this.data,
    required this.angle,
    required this.series,
    this.min,
    this.max,
    this.levels = 4,
    this.fillOpacity = 0.1,
    this.lineWidth = 2.0,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Radiation Pattern chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final double Function(T row) angle;
  final List<BuiTrendSeriesSpec<T>> series;
  final double? min;
  final double? max;
  final int levels;
  final double fillOpacity;
  final double lineWidth;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent() {
    final rows = data.rows;
    const tau = math.pi * 2.0;
    final degrees = <double>[for (final r in rows) angle(r)];
    final axes = <String>[
      for (final d in degrees) '${BuiChartFormat.trimmed(d)}°',
    ];
    final angles = <double>[
      for (final d in degrees)
        () {
          var rad = (d * math.pi / 180.0) % tau;
          if (rad < 0.0) rad += tau;
          return rad;
        }(),
    ];
    final names = <String>[
      for (var i = 0; i < series.length; i++)
        series[i].name ?? 'Series ${i + 1}',
    ];
    final customColors = <Color?>[for (final s in series) s.color];
    final values = <double>[];
    var high = double.negativeInfinity;
    for (final s in series) {
      for (final r in rows) {
        final v = s.y(r);
        values.add(v);
        if (v.isFinite && v > high) high = v;
      }
    }

    final resolvedTop =
        max ?? (high.isFinite ? (high / 10.0).ceilToDouble() * 10.0 : 0.0);
    final resolvedMin = min ?? (resolvedTop - 40.0);

    final web = _WebData(
      axes: axes,
      angles: angles,
      groups: names,
      names: names,
      members: List<int>.generate(names.length, (int i) => i),
      values: values,
      groupColors: customColors,
    );
    final look = _ProfileLook(
      shape: _ProfileShape.pattern,
      levels: levels,
      fillOpacity: fillOpacity,
      lineWidth: lineWidth,
      minVal: resolvedMin,
      maxVal: resolvedTop > resolvedMin ? resolvedTop : resolvedMin + 10.0,
    );
    return _ProfileChartShell(
      web: web,
      look: look,
      legend: legend,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      controller: controller,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) return _buildContent();
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext _, _) => _buildContent(),
    );
  }
}
