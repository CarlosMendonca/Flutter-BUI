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

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'bui_gauge_options.dart';

/// Dial arc geometry for [BuiGauge] (`GaugeShape` in `gauge/options.rs`).
enum BuiGaugeShape {
  /// Classic `220°` horseshoe dial (`250°` to `110°` clockwise).
  gauge,

  /// Full `360°` circular ring.
  circle,
}

/// Arc endcap style for [BuiGauge] (`BarShape` in `gauge/options.rs`).
enum BuiGaugeBarShape { flat, rounded }

/// Leading/trailing endpoint indicator on [BuiGauge] (`EndpointMarker`).
enum BuiGaugeEndpointMarker { point, glow, none }

/// Visual shader & halo effects for [BuiGauge] (`GaugeEffects` in `gauge/options.rs`).
@immutable
class BuiGaugeEffects {
  const BuiGaugeEffects({
    this.barGlow = false,
    this.centerGlow = false,
    this.gradient = false,
  });

  /// Enables `barGlow`, `centerGlow`, and `gradient` (`GaugeEffects::all()`).
  const BuiGaugeEffects.all()
    : barGlow = true,
      centerGlow = true,
      gradient = true;

  final bool barGlow;
  final bool centerGlow;
  final bool gradient;

  BuiGaugeEffects withBarGlow([bool enabled = true]) => BuiGaugeEffects(
    barGlow: enabled,
    centerGlow: centerGlow,
    gradient: gradient,
  );

  BuiGaugeEffects withCenterGlow([bool enabled = true]) => BuiGaugeEffects(
    barGlow: barGlow,
    centerGlow: enabled,
    gradient: gradient,
  );

  BuiGaugeEffects withGradient([bool enabled = true]) => BuiGaugeEffects(
    barGlow: barGlow,
    centerGlow: centerGlow,
    gradient: enabled,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiGaugeEffects &&
          other.barGlow == barGlow &&
          other.centerGlow == centerGlow &&
          other.gradient == gradient);

  @override
  int get hashCode => Object.hash(barGlow, centerGlow, gradient);
}

/// `#12` `gauge` (`<Gauge>`) — `220°` arc or `360°` ring dial with outer
/// threshold bands, rim labels, segments, neutral anchors, glows, and sparkline.
///
/// Ported 1:1 from `addons/bui-charts/src/gauge/`.
class BuiGauge<T> extends StatefulWidget {
  /// Creates a dial or ring gauge displaying one or more items from [data].
  const BuiGauge({
    super.key,
    required this.data,
    this.name,
    this.value,
    this.x,
    this.xField,
    this.reduce = BuiGaugeReduce.last,
    this.fields,
    this.shape = BuiGaugeShape.gauge,
    this.barShape = BuiGaugeBarShape.flat,
    this.barWidthFactor = 0.5,
    this.segmentCount = 1,
    this.segmentSpacing = 0.3,
    this.effects = const BuiGaugeEffects(),
    this.endpointMarker = BuiGaugeEndpointMarker.point,
    this.showThresholdMarkers = true,
    this.showThresholdLabels = false,
    this.neutral,
    this.sizing = const BuiGaugeSizing.auto(),
    this.sparkline = true,
    this.textMode = BuiGaugeTextMode.auto,
    this.orientation = BuiBarOrientation.auto,
    this.titleSize,
    this.valueSize,
    this.min = 0.0,
    this.max = 100.0,
    this.thresholds,
    this.color = const BuiGaugeColor.thresholds(),
    this.mappings,
    this.format,
    this.decimals,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Gauge',
  });

  /// Dataset supplying rows or time-series columns rendered as dials.
  final BuiDataset<T> data;

  /// Accessor returning the dial title for each row.
  final String Function(T row)? name;

  /// Accessor returning the numeric value for each row.
  final double Function(T row)? value;

  /// Optional X-axis accessor used to order sparkline history samples.
  final double Function(T row)? x;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Reduction applied to series columns (`last`, `mean`, `max`, `min`, etc.).
  final BuiGaugeReduce reduce;

  /// Optional list of frame column names to render as separate dials.
  final List<String>? fields;

  /// Overall arc geometry (`gauge` 220° dial vs `ring` 360° loop).
  final BuiGaugeShape shape;

  /// Arc cap and sweep profile (`flat` or `rounded`).
  final BuiGaugeBarShape barShape;

  /// Relative ring thickness factor in `(0, 1]`.
  final double barWidthFactor;

  /// Number of discrete arc segments (`1` for continuous arc).
  final int segmentCount;

  /// Angular gap ratio between segments when [segmentCount] is greater than `1`.
  final double segmentSpacing;

  /// Optional glow, gradient, and track visual effects for the dial arc.
  final BuiGaugeEffects effects;

  /// Marker style drawn at the active value tip of the arc.
  final BuiGaugeEndpointMarker endpointMarker;

  /// Draws the thin outer threshold rim bands around the dial when `true`.
  final bool showThresholdMarkers;

  /// Draws numeric threshold tick labels along the outer rim when `true`.
  final bool showThresholdLabels;

  /// Optional center/zero anchor from which positive and negative arcs grow.
  final double? neutral;

  /// Controls dial grid cell sizing and padding constraints.
  final BuiGaugeSizing sizing;

  /// Draws an inline sparkline underneath the value when history points exist.
  final bool sparkline;

  /// Controls which text elements (title, value, or both) are shown inside the dial.
  final BuiGaugeTextMode textMode;

  /// Multi-dial grid flow orientation (`auto`, `horizontal`, or `vertical`).
  final BuiBarOrientation orientation;

  /// Explicit font size in logical pixels for dial titles (`null` auto-fits).
  final double? titleSize;

  /// Explicit font size in logical pixels for dial values (`null` auto-fits).
  final double? valueSize;

  /// Lower bound of the dial range.
  final double min;

  /// Upper bound of the dial range.
  final double max;

  /// Stepped threshold bands used for arc color, outer rim markers, and labels.
  final BuiThresholds? thresholds;

  /// Coloring mode (`thresholds`, `scheme`, `palette`, or `fixed`).
  final BuiGaugeColor color;

  /// Value-to-text/color mappings overriding raw numeric readouts.
  final BuiValueMappings? mappings;

  /// Custom formatter applied to displayed values and tooltip entries.
  final String Function(double value)? format;

  /// Fixed decimal precision used by the default formatter.
  final int? decimals;

  /// Hover tooltip configuration.
  final BuiTooltipConfig tooltip;

  /// Optional external interaction controller.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the gauge widget.
  final String semanticLabel;

  @override
  State<BuiGauge<T>> createState() => _BuiGaugeState<T>();
}

class _BuiGaugeState<T> extends State<BuiGauge<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController());

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiGauge<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  static (double, double) _safeRange(double rawMin, double rawMax) {
    var lo = rawMin;
    var hi = rawMax;
    if ((hi - lo).abs() < 1e-9) {
      final pad = lo == 0.0 ? 1.0 : lo.abs() * 0.1;
      lo -= pad;
      hi += pad;
    }
    return (lo, hi);
  }

  static List<(double, double, Color)> _computeBands(
    BuiThresholds steps,
    (double, double) range,
  ) {
    final span = range.$2 - range.$1;
    if (span <= 0.0 || steps.steps.isEmpty) {
      return const <(double, double, Color)>[];
    }
    double frac(double v) => ((v - range.$1) / span).clamp(0.0, 1.0);
    final vals = <double>[
      for (final s in steps.steps)
        s.$1.isFinite ? steps.stepValue(s.$1, range) : range.$1,
    ];
    final out = <(double, double, Color)>[];
    for (var i = 0; i < vals.length; i++) {
      final lo = frac(vals[i]);
      final hi = (i + 1 < vals.length) ? frac(vals[i + 1]) : 1.0;
      if (hi > lo) {
        out.add((lo, hi, steps.steps[i].$2));
      }
    }
    return out;
  }

  BuiTooltipPayload _buildDialTooltip({
    required Offset anchor,
    required Size viewport,
    required int index,
    required BuiSingleStatItem item,
    required String displayText,
    required Color resolvedColor,
    required (double, double) range,
  }) {
    final pct =
        BuiThresholds.percentInRange(item.value, range.$1, range.$2) * 100.0;
    return BuiTooltipPayload(
      localAnchor: anchor,
      viewportSize: viewport,
      title: item.name.isEmpty ? 'Gauge ${index + 1}' : item.name,
      accentColor: resolvedColor,
      rows: <BuiTooltipRow>[
        BuiTooltipRow(
          color: resolvedColor,
          label: 'Value',
          value: displayText,
          numericValue: item.value,
        ),
        BuiTooltipRow(
          label: 'Range',
          value:
              '${BuiChartFormat.trimmed(range.$1)} – ${BuiChartFormat.trimmed(range.$2)} (${BuiChartFormat.trimmed(pct.clamp(0.0, 100.0))}%)',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final values = BuiSingleStatEngine.extract<T>(
      data: widget.data,
      name: widget.name,
      value: widget.value,
      x: widget.x,
      xField: widget.xField,
      fields: widget.fields,
      reduce: widget.reduce,
      format: widget.format,
      decimals: widget.decimals,
      needSparkline: widget.sparkline,
      needPercentChange: false,
    );

    if (values.items.isEmpty) {
      return const BuiChartEmptyState();
    }

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final steps = widget.thresholds ?? BuiThresholds.fallback(colors);
    final range = _safeRange(widget.min, widget.max);
    final thresholdBands = _computeBands(steps, range);

    final rimLabels = <(double, String)>[];
    if (widget.showThresholdLabels) {
      final pts = <double>[
        for (final b in thresholdBands) range.$1 + (range.$2 - range.$1) * b.$1,
        range.$2,
      ];
      if (widget.neutral != null && !pts.contains(widget.neutral!)) {
        pts.add(widget.neutral!);
      }
      for (final pt in pts) {
        final lbl = steps.mode == BuiThresholdsMode.percentage
            ? '${BuiChartFormat.trimmed(((pt - range.$1) / (range.$2 - range.$1)) * 100.0)}%'
            : BuiSingleStatEngine.formatScalar(
                pt,
                format: widget.format,
                decimals: widget.decimals,
              );
        rimLabels.add((pt, lbl));
      }
    }

    final resolved = <(String, Color)>[
      for (var i = 0; i < values.items.length; i++)
        () {
          final item = values.items[i];
          if (widget.mappings != null) {
            final found = widget.mappings!.find(
              BuiStateValue.number(item.value),
            );
            if (found != null) {
              return (found.text.isEmpty ? item.text : found.text, found.color);
            }
          }
          return (
            item.text,
            widget.color.resolveAt(
              value: item.value,
              index: i,
              steps: steps,
              range: range,
              colors: colors,
            ),
          );
        }(),
    ];

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final width = math.max(
              1.0,
              constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0,
            );
            final height = math.max(
              1.0,
              constraints.maxHeight.isFinite ? constraints.maxHeight : 200.0,
            );
            final canvasSize = Size(width, height);
            final canvasBounds = Offset.zero & canvasSize;
            final scale = chartTheme.metrics.scale;
            final minLimits = widget.sizing.isManual
                ? (
                    widget.sizing.minWidth * scale,
                    widget.sizing.minHeight * scale,
                  )
                : const (0.0, 0.0);
            final cells = BuiSingleStatEngine.layoutCells(
              bounds: canvasBounds.deflate(4.0 * scale),
              count: values.items.length,
              orientation: widget.orientation,
              spacing: 16.0 * scale,
              minimum: minLimits,
            );

            Widget surface = CustomPaint(
              size: canvasSize,
              painter: _GaugePainter(
                items: values.items,
                resolved: resolved,
                cells: cells,
                shape: widget.shape,
                barShape: widget.barShape,
                barWidthFactor: widget.barWidthFactor,
                segments: math.max(1, widget.segmentCount),
                segmentSpacing: widget.segmentSpacing,
                effects: widget.effects,
                endpointMarker: widget.endpointMarker,
                showThresholdMarkers: widget.showThresholdMarkers,
                thresholdBands: thresholdBands,
                rimLabels: rimLabels,
                neutral: widget.neutral,
                sparkline: widget.sparkline,
                textMode: widget.textMode,
                titleSize: widget.titleSize,
                valueSize: widget.valueSize,
                range: range,
                steps: steps,
                gaugeColor: widget.color,
                named: widget.name != null || widget.data.frameSchema != null,
                hoveredIndex: _controller.hoveredPointIndex,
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
              onHover: (PointerHoverEvent e) {
                int? hit;
                for (var i = 0; i < cells.length; i++) {
                  if (cells[i].contains(e.localPosition)) {
                    hit = i;
                    break;
                  }
                }
                if (hit == null) {
                  _controller.clearHover();
                } else {
                  _controller.setHover(
                    localPosition: e.localPosition,
                    pointIndex: hit,
                    tooltip: _buildDialTooltip(
                      anchor: e.localPosition,
                      viewport: canvasSize,
                      index: hit,
                      item: values.items[hit],
                      displayText: resolved[hit].$1,
                      resolvedColor: resolved[hit].$2,
                      range: range,
                    ),
                  );
                }
              },
              onExit: (_) => _controller.clearHover(),
              child: surface,
            );

            final marks = <BuiSemanticMark>[
              for (var i = 0; i < cells.length && i < 48; i++)
                () {
                  final idx = i;
                  final item = values.items[idx];
                  return BuiSemanticMark(
                    bounds: cells[idx].intersect(canvasBounds),
                    label: item.name.isEmpty ? 'Gauge ${idx + 1}' : item.name,
                    value: resolved[idx].$1,
                    onTap: () {
                      final anchor = cells[idx].center;
                      _controller.setHover(
                        localPosition: anchor,
                        pointIndex: idx,
                        tooltip: _buildDialTooltip(
                          anchor: anchor,
                          viewport: canvasSize,
                          index: idx,
                          item: item,
                          displayText: resolved[idx].$1,
                          resolvedColor: resolved[idx].$2,
                          range: range,
                        ),
                      );
                    },
                  );
                }(),
            ];

            final summary = values.items.length == 1
                ? resolved.first.$1
                : '${values.items.length} gauges';

            return BuiChartSemantics.wrapChart(
              context: context,
              chartLabel: widget.semanticLabel,
              summaryValue: summary,
              marks: marks,
              onKeyEvent: cells.isEmpty
                  ? null
                  : (FocusNode _, KeyEvent event) =>
                        _controller.handlePointStepKey(
                          event,
                          pointCount: cells.length,
                          onActivateIndex: (int idx) {
                            final anchor = cells[idx].center;
                            _controller.setHover(
                              localPosition: anchor,
                              pointIndex: idx,
                              tooltip: _buildDialTooltip(
                                anchor: anchor,
                                viewport: canvasSize,
                                index: idx,
                                item: values.items[idx],
                                displayText: resolved[idx].$1,
                                resolvedColor: resolved[idx].$2,
                                range: range,
                              ),
                            );
                          },
                        ),
              child: surface,
            );
          },
        );
      },
    );
  }
}

@immutable
class _GaugeDims {
  const _GaugeDims({
    required this.radius,
    required this.centerX,
    required this.centerY,
    required this.barWidth,
    required this.bottomY,
    required this.markerRadius,
    required this.markerWidth,
    required this.labelSize,
    required this.labelRadius,
  });

  static const double arcStart = 250.0;
  static const double arcEnd = 110.0;

  static double toRad(double deg) => (deg - 90.0) * math.pi / 180.0;

  static (double, double) angles(BuiGaugeShape shape) {
    return switch (shape) {
      BuiGaugeShape.gauge => (arcStart, 360.0 - arcStart + arcEnd),
      BuiGaugeShape.circle => (0.0, 360.0),
    };
  }

  static (double, double) valueAngles(
    double fraction,
    double? neutralFraction,
    double sweepDeg,
  ) {
    final val = fraction.clamp(0.0, 1.0) * sweepDeg;
    if (neutralFraction != null) {
      final neut = neutralFraction.clamp(0.0, 1.0) * sweepDeg;
      final start = math.min(neut, val);
      final len = (val - neut).abs().clamp(0.0, sweepDeg);
      return (start, len);
    }
    return (0.0, val.clamp(0.0, sweepDeg));
  }

  factory _GaugeDims.compute({
    required double width,
    required double height,
    required BuiGaugeShape shape,
    required bool glow,
    required bool rounded,
    required double widthFactor,
    required bool markers,
    required bool labels,
  }) {
    final endDeg = shape == BuiGaugeShape.gauge ? arcEnd : 360.0;
    final yMaxAngle = math.min(180.0, endDeg);
    final margin = glow ? 0.02 * math.min(width, height) : 0.0;
    var maxW = width * 0.5 - margin;
    final below = math.sin(toRad(yMaxAngle));
    var maxH = (height - margin * 2.0) / (1.0 + below);
    final maxRadius = math.min(maxW, maxH);
    final limitedByHeight = maxH <= maxW;
    var outer = maxRadius;
    final barWidth = math.max(2.0, widthFactor * (maxRadius / 3.0));
    final endcap = (yMaxAngle < 180.0 && rounded) ? barWidth * 0.5 : 0.0;
    final radEndcap = endcap * 0.5;
    outer -= radEndcap;
    maxH -= radEndcap;
    maxW -= radEndcap;

    var labelSize = 0.0;
    var labelRadius = 0.0;
    if (labels && outer > 4.0) {
      labelRadius = outer;
      labelSize = math.max(10.0, 0.12 * math.pow(outer, 0.92).toDouble());
      final used = labelSize * 1.2 + labelSize / 3.0;
      outer -= used;
      maxW -= used;
      maxH -= used;
      if (limitedByHeight && endDeg < 180.0) {
        final amount = outer * 0.07;
        labelRadius -= amount;
        maxH -= amount;
        maxW -= amount;
        outer -= amount;
      }
    }

    final markerWidth = markers
        ? (0.2 * math.pow(barWidth, 0.92).toDouble()).clamp(4.0, 12.0)
        : 0.0;
    final markerSpacing = (markerWidth * 0.5).clamp(2.0, 12.0);
    var markerRadius = 0.0;
    if (markerWidth > 0.0) {
      markerRadius = outer - markerWidth * 0.5;
      maxW -= markerWidth + markerSpacing;
      maxH -= markerWidth + markerSpacing;
      outer = math.min(maxW, maxH);
    }

    final radius = outer - barWidth * 0.5;
    final belowCenter = maxRadius * math.sin(toRad(yMaxAngle));
    final rest = height - belowCenter - margin * 2.0 - maxRadius;
    final centerY = maxRadius + margin + rest * 0.5 - (endcap - radEndcap);

    return _GaugeDims(
      radius: radius,
      centerX: width * 0.5,
      centerY: centerY,
      barWidth: barWidth,
      bottomY: centerY + belowCenter,
      markerRadius: markerRadius,
      markerWidth: markerWidth,
      labelSize: labelSize,
      labelRadius: labelRadius,
    );
  }

  final double radius;
  final double centerX;
  final double centerY;
  final double barWidth;
  final double bottomY;
  final double markerRadius;
  final double markerWidth;
  final double labelSize;
  final double labelRadius;
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({
    required this.items,
    required this.resolved,
    required this.cells,
    required this.shape,
    required this.barShape,
    required this.barWidthFactor,
    required this.segments,
    required this.segmentSpacing,
    required this.effects,
    required this.endpointMarker,
    required this.showThresholdMarkers,
    required this.thresholdBands,
    required this.rimLabels,
    required this.neutral,
    required this.sparkline,
    required this.textMode,
    required this.titleSize,
    required this.valueSize,
    required this.range,
    required this.steps,
    required this.gaugeColor,
    required this.named,
    required this.hoveredIndex,
    required this.chartTheme,
  });

  static const double _sliceDeg = 2.0;
  static const double _overlapDeg = 0.4;
  static const double _lineHeight = 1.21;
  static const double _markerMinAngle = 10.0;

  final List<BuiSingleStatItem> items;
  final List<(String, Color)> resolved;
  final List<Rect> cells;
  final BuiGaugeShape shape;
  final BuiGaugeBarShape barShape;
  final double barWidthFactor;
  final int segments;
  final double segmentSpacing;
  final BuiGaugeEffects effects;
  final BuiGaugeEndpointMarker endpointMarker;
  final bool showThresholdMarkers;
  final List<(double, double, Color)> thresholdBands;
  final List<(double, String)> rimLabels;
  final double? neutral;
  final bool sparkline;
  final BuiGaugeTextMode textMode;
  final double? titleSize;
  final double? valueSize;
  final (double, double) range;
  final BuiThresholds steps;
  final BuiGaugeColor gaugeColor;
  final bool named;
  final int? hoveredIndex;
  final BuiChartTheme chartTheme;

  static Offset _ringPoint(Offset center, double angleDeg, double r) {
    final rad = _GaugeDims.toRad(angleDeg);
    return Offset(center.dx + r * math.cos(rad), center.dy + r * math.sin(rad));
  }

  static void _paintRingArc(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double width,
    required double fromDeg,
    required double lenDeg,
    required Color color,
  }) {
    if (lenDeg <= 0.0 || width <= 0.0 || radius <= 0.0 || color.a <= 0.0) {
      return;
    }
    final stepCnt = math.max(2, (lenDeg / _sliceDeg).ceil());
    final outer = radius + width * 0.5;
    final inner = math.max(0.0, radius - width * 0.5);
    final path = Path();
    for (var i = 0; i <= stepCnt; i++) {
      final a = fromDeg + lenDeg * (i / stepCnt);
      final pt = _ringPoint(center, a, outer);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    for (var i = stepCnt; i >= 0; i--) {
      final a = fromDeg + lenDeg * (i / stepCnt);
      final pt = _ringPoint(center, a, inner);
      path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  static void _paintShadedRingArc(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double width,
    required double fromDeg,
    required double lenDeg,
    required Color Function(double midAngleDeg) colorAt,
  }) {
    if (lenDeg <= 0.0 || width <= 0.0 || radius <= 0.0) return;
    final stepCnt = math.max(1, (lenDeg / _sliceDeg).ceil());
    final slice = lenDeg / stepCnt;
    for (var i = 0; i < stepCnt; i++) {
      final s = fromDeg + slice * i;
      final extra = (i + 1 < stepCnt) ? _overlapDeg : 0.0;
      _paintRingArc(
        canvas,
        center: center,
        radius: radius,
        width: width,
        fromDeg: s,
        lenDeg: slice + extra,
        color: colorAt(s + slice * 0.5),
      );
    }
  }

  static Color _sampleStops(List<(double, Color)> stops, double fraction) {
    if (stops.isEmpty) return const Color(0xFF6C7086);
    if (fraction <= stops.first.$1) return stops.first.$2;
    for (var i = 0; i + 1 < stops.length; i++) {
      final a = stops[i];
      final b = stops[i + 1];
      if (fraction <= b.$1) {
        final w = b.$1 - a.$1;
        final t = w > 0.0 ? ((fraction - a.$1) / w).clamp(0.0, 1.0) : 0.0;
        return BuiChartColorMath.mix(a.$2, b.$2, t);
      }
    }
    return stops.last.$2;
  }

  List<(double, Color)> _buildGradientStops(Color baseColor, double fraction) {
    final colors = chartTheme.colors;
    if (gaugeColor.isThresholds) {
      final out = <(double, Color)>[
        for (final b in thresholdBands) (b.$1, b.$3),
      ];
      if (out.isNotEmpty) {
        out.add((1.0, out.last.$2));
      }
      return out;
    }
    if (gaugeColor.isScheme) {
      final ramp = gaugeColor.effectiveRamp;
      return <(double, Color)>[
        for (var i = 0; i <= 16; i++)
          (i / 16.0, ramp?.sample(colors, i / 16.0) ?? colors.fallback),
      ];
    }
    final dark = chartTheme.isDark;
    final darker = BuiSingleStatEngine.shiftLightness(
      BuiChartColorMath.spinHue(baseColor, -20.0),
      dark ? -15.0 : -5.0,
    );
    final lighter = BuiSingleStatEngine.shiftLightness(
      BuiChartColorMath.spinHue(
        BuiSingleStatEngine.saturate(baseColor, 20.0),
        20.0,
      ),
      18.0,
    );
    final under = dark
        ? <(double, Color)>[(0.0, darker), (1.0, lighter)]
        : <(double, Color)>[(0.0, lighter), (1.0, darker)];
    final startC = dark ? _sampleStops(under, 1.0 - fraction) : under.first.$2;
    final endC = dark ? under.last.$2 : _sampleStops(under, fraction);
    return <(double, Color)>[(0.0, startC), (fraction, endC), (1.0, endC)];
  }

  static Color _guideColor(Color c) {
    const dark = Color(0xFF111217);
    final la = BuiChartColorMath.luminance(dark);
    final lb = BuiChartColorMath.luminance(c);
    final ratio = (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    return ratio >= 4.5 ? dark : const Color(0xFFFBFBFB);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty || cells.isEmpty) return;
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final colors = chartTheme.colors;
    final count = items.length;

    final showVal = textMode.showsValue;
    final showName = textMode.showsName(count, named: named);
    final aligned = count > 1;

    var longestVal = '';
    for (final r in resolved) {
      if (r.$1.runes.length > longestVal.runes.length) longestVal = r.$1;
    }
    var longestName = '';
    for (final it in items) {
      if (it.name.runes.length > longestName.runes.length) {
        longestName = it.name;
      }
    }

    final (startAngle, sweepAngle) = _GaugeDims.angles(shape);
    final rounded = barShape == BuiGaugeBarShape.rounded;
    final spanDomain = range.$2 - range.$1;
    double fracOf(double v) =>
        spanDomain > 0.0 ? (v - range.$1) / spanDomain : 0.0;

    final showMarkers =
        showThresholdMarkers && thresholdBands.isNotEmpty && spanDomain > 0.0;

    for (var idx = 0; idx < items.length && idx < cells.length; idx++) {
      final item = items[idx];
      final (dispText, resColor) = resolved[idx];
      final cell = cells[idx];

      final dims = _GaugeDims.compute(
        width: cell.width,
        height: cell.height,
        shape: shape,
        glow: effects.barGlow,
        rounded: rounded,
        widthFactor: barWidthFactor,
        markers: showMarkers,
        labels: rimLabels.isNotEmpty,
      );
      if (dims.radius <= 1.0) continue;

      final center = Offset(cell.left + dims.centerX, cell.top + dims.centerY);
      final valFrac = item.value.isFinite ? fracOf(item.value) : 0.0;
      final (offsetDeg, lengthDeg) = _GaugeDims.valueAngles(
        valFrac,
        neutral != null ? fracOf(neutral!) : null,
        sweepAngle,
      );

      final stops = effects.gradient
          ? _buildGradientStops(resColor, valFrac.clamp(0.0, 1.0))
          : null;
      final capDeg = (shape == BuiGaugeShape.gauge && rounded)
          ? (dims.barWidth / (math.pi * (dims.radius + dims.barWidth) * 2.0)) *
                360.0
          : 0.0;
      final gradOrigin = startAngle - capDeg;
      final gradSpan = sweepAngle + capDeg * 2.0;

      Color barColorAt(double angleDeg, Color solid) {
        if (stops == null) return solid;
        var delta = (angleDeg - gradOrigin) % 360.0;
        if (delta < 0.0) delta += 360.0;
        return _sampleStops(stops, (delta / gradSpan).clamp(0.0, 1.0));
      }

      void drawArcWithCaps(
        double fromDeg,
        double lenDeg,
        Color solid, {
        required bool useStops,
      }) {
        if (lenDeg <= 0.0) return;
        if (useStops && stops != null) {
          _paintShadedRingArc(
            canvas,
            center: center,
            radius: dims.radius,
            width: dims.barWidth,
            fromDeg: fromDeg,
            lenDeg: lenDeg,
            colorAt: (double a) => barColorAt(a, solid),
          );
        } else {
          _paintRingArc(
            canvas,
            center: center,
            radius: dims.radius,
            width: dims.barWidth,
            fromDeg: fromDeg,
            lenDeg: lenDeg,
            color: solid,
          );
        }
        if (rounded) {
          final capR = dims.barWidth * 0.5;
          final cStart = useStops ? barColorAt(fromDeg, solid) : solid;
          final cEnd = useStops ? barColorAt(fromDeg + lenDeg, solid) : solid;
          canvas.drawCircle(
            _ringPoint(center, fromDeg, dims.radius),
            capR,
            Paint()..color = cStart,
          );
          canvas.drawCircle(
            _ringPoint(center, fromDeg + lenDeg, dims.radius),
            capR,
            Paint()..color = cEnd,
          );
        }
      }

      // 1. Optional bar glow halo.
      if (effects.barGlow && lengthDeg > 0.0) {
        final glowStep = 0.75 + dims.barWidth * 0.08;
        final haloTone = barColorAt(
          startAngle + offsetDeg + lengthDeg,
          resColor,
        ).withValues(alpha: 0.12);
        for (var layer = 1; layer <= 3; layer++) {
          _paintRingArc(
            canvas,
            center: center,
            radius: dims.radius,
            width: dims.barWidth + glowStep * 2.0 * layer,
            fromDeg: startAngle + offsetDeg,
            lenDeg: lengthDeg,
            color: haloTone,
          );
        }
      }

      // 2. Segmented or continuous dial arc.
      if (segments > 1) {
        final between =
            segmentSpacing * math.max(2.0, sweepAngle / 1.5 / segments);
        final innerR = math.max(1.0, dims.radius - dims.barWidth * 0.5);
        final circum = math.pi * innerR * 2.0 * (sweepAngle / 360.0);
        final fitSegs = math.min(
          segments,
          math.max(1, (circum / (between + 3.0)).floor()),
        );
        final segArc = sweepAngle / fitSegs - between;
        for (var s = 0; s < fitSegs; s++) {
          final segVal = range.$1 + spanDomain * (s / fitSegs);
          final segAngle = fracOf(segVal) * sweepAngle;
          final isTrack =
              segAngle < offsetDeg || segAngle >= offsetDeg + lengthDeg;
          final fromDeg = startAngle + (sweepAngle / fitSegs) * s + 0.01;
          if (isTrack) {
            _paintRingArc(
              canvas,
              center: center,
              radius: dims.radius,
              width: dims.barWidth,
              fromDeg: fromDeg,
              lenDeg: segArc,
              color: chartTheme.frame.border,
            );
          } else if (stops != null) {
            _paintShadedRingArc(
              canvas,
              center: center,
              radius: dims.radius,
              width: dims.barWidth,
              fromDeg: fromDeg,
              lenDeg: segArc,
              colorAt: (double a) => barColorAt(a, resColor),
            );
          } else {
            final segC = gaugeColor.resolveAt(
              value: segVal,
              index: 0,
              steps: steps,
              range: range,
              colors: colors,
            );
            _paintRingArc(
              canvas,
              center: center,
              radius: dims.radius,
              width: dims.barWidth,
              fromDeg: fromDeg,
              lenDeg: segArc,
              color: segC,
            );
          }
        }
      } else {
        if (offsetDeg > 0.0) {
          drawArcWithCaps(
            startAngle,
            offsetDeg,
            chartTheme.frame.muted,
            useStops: false,
          );
        }
        drawArcWithCaps(
          startAngle + offsetDeg + lengthDeg,
          sweepAngle - offsetDeg - lengthDeg,
          chartTheme.frame.muted,
          useStops: false,
        );
        drawArcWithCaps(
          startAngle + offsetDeg,
          lengthDeg,
          resColor,
          useStops: true,
        );

        final endDeg = startAngle + offsetDeg + lengthDeg;
        if (endpointMarker == BuiGaugeEndpointMarker.point && rounded) {
          final dotR = math.min(8.0 * scale, dims.barWidth * 0.2);
          if (lengthDeg > _markerMinAngle) {
            final gStart = _guideColor(
              barColorAt(startAngle + offsetDeg, resColor),
            ).withValues(alpha: 0.5);
            canvas.drawCircle(
              _ringPoint(center, startAngle + offsetDeg, dims.radius),
              dotR,
              Paint()..color = gStart,
            );
          }
          if (lengthDeg > 0.0) {
            final gEnd = _guideColor(
              barColorAt(endDeg, resColor),
            ).withValues(alpha: 0.5);
            canvas.drawCircle(
              _ringPoint(center, endDeg, dims.radius),
              dotR,
              Paint()..color = gEnd,
            );
          }
        } else if (endpointMarker == BuiGaugeEndpointMarker.glow &&
            chartTheme.isDark &&
            lengthDeg > _markerMinAngle) {
          final tip = barColorAt(endDeg, resColor);
          final tint = BuiChartColorMath.mix(tip, const Color(0xFFFFFFFF), 0.8);
          final shiftDeg = rounded
              ? (dims.barWidth / (2.0 * dims.radius)) * 180.0 / math.pi
              : 0.0;
          final focus = _ringPoint(center, endDeg + shiftDeg, dims.radius);
          final reach = dims.barWidth * 1.5;
          final fromGlow = math.max(startAngle + offsetDeg, endDeg - 80.0);
          _paintShadedRingArc(
            canvas,
            center: center,
            radius: dims.radius,
            width: dims.barWidth,
            fromDeg: fromGlow,
            lenDeg: endDeg - fromGlow,
            colorAt: (double a) {
              final spot = _ringPoint(center, a, dims.radius);
              final dist = (spot - focus).distance;
              final alpha = 0.85 * math.max(0.0, 1.0 - dist / reach);
              return tint.withValues(alpha: alpha);
            },
          );
        }
      }

      // 3. Optional center radial glow.
      if (effects.centerGlow) {
        final clipRect = shape == BuiGaugeShape.gauge
            ? Rect.fromLTWH(
                center.dx - dims.radius,
                center.dy - dims.radius,
                dims.radius * 2.0,
                dims.radius *
                    (1.0 + math.sin(_GaugeDims.toRad(_GaugeDims.arcEnd))),
              )
            : cell;
        final discR = dims.radius * 0.9;
        if (discR > 1.0) {
          final circleRect = Rect.fromCircle(center: center, radius: discR);
          canvas
            ..save()
            ..clipRect(clipRect)
            ..drawCircle(
              center,
              discR,
              Paint()
                ..shader = RadialGradient(
                  colors: <Color>[
                    resColor.withValues(alpha: 0.26),
                    resColor.withValues(alpha: 0.0),
                  ],
                ).createShader(circleRect),
            )
            ..restore();
        }
      }

      // 4. Outer threshold marker ring.
      if (showMarkers && dims.markerWidth > 0.0) {
        for (final (lo, hi, bandC) in thresholdBands) {
          final fromDeg = startAngle + lo * sweepAngle;
          final lenDeg = (hi - lo) * sweepAngle;
          if (stops != null) {
            _paintShadedRingArc(
              canvas,
              center: center,
              radius: dims.markerRadius,
              width: dims.markerWidth,
              fromDeg: fromDeg,
              lenDeg: lenDeg,
              colorAt: (double a) => barColorAt(a, bandC),
            );
          } else {
            _paintRingArc(
              canvas,
              center: center,
              radius: dims.markerRadius,
              width: dims.markerWidth,
              fromDeg: fromDeg,
              lenDeg: lenDeg,
              color: bandC,
            );
          }
        }
      }

      // 5. Rim threshold labels.
      if (rimLabels.isNotEmpty && dims.labelSize > 0.0) {
        final lblR = dims.labelRadius - dims.labelSize * 1.2;
        final isCircle = sweepAngle >= 360.0;
        final pathLen =
            (sweepAngle / 360.0) * math.pi * 2.0 * math.max(1.0, lblR);
        final shown = <(double, String)>[
          for (final l in rimLabels)
            if (l.$1 >= range.$1 && l.$1 <= range.$2) l,
        ];
        if (shown.isNotEmpty) {
          var loV = shown.first.$1;
          var hiV = shown.first.$1;
          for (final s in shown) {
            if (s.$1 < loV) loV = s.$1;
            if (s.$1 > hiV) hiV = s.$1;
          }
          for (final (v, txt) in shown) {
            final measured = BuiTypography.measureWidth(
              txt,
              metrics: metrics,
              fontSizeOverride: dims.labelSize,
            );
            var off = fracOf(v) * pathLen;
            if (isCircle) {
              if ((v - loV).abs() < 1e-9) {
                off += measured * 0.65;
              } else if ((v - hiV).abs() < 1e-9) {
                off -= measured * 0.65;
              }
            } else {
              if ((v - loV).abs() < 1e-9 && off - measured * 0.5 < 0.0) {
                off += measured * 0.5;
              }
              if ((v - hiV).abs() < 1e-9 && off + measured * 0.5 > pathLen) {
                off -= measured * 0.5;
              }
            }
            final ang =
                startAngle + (off / math.max(1.0, pathLen)) * sweepAngle;
            final rad = _GaugeDims.toRad(ang);
            final reach =
                (measured * 0.5) * math.cos(rad).abs() +
                (dims.labelSize * 0.5) * math.sin(rad).abs();
            final anchor = _ringPoint(center, ang, lblR + reach);
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              txt,
              Offset(anchor.dx, anchor.dy - dims.labelSize * 0.55),
              metrics: metrics,
              color: chartTheme.frame.foreground,
              fontSize: dims.labelSize,
              align: TextAlign.center,
            );
          }
        }
      }

      // 6. Center value & title labels + bottom sparkline.
      final r = dims.radius;
      final maxTextW = math.max(8.0, r * 2.0 - dims.barWidth - r / 7.0);
      final scaledR = math.pow(math.max(1.0, r), 0.86).toDouble();
      final valRoom = 0.82 * scaledR;
      final nameRoom = (showVal && showName)
          ? 0.45 * scaledR
          : math.max(8.0, r * 0.25);

      final fitValStr = aligned ? longestVal : dispText;
      final fitNameStr = aligned ? longestName : item.name;
      final vFont = valueSize != null
          ? valueSize! * scale
          : math.max(
              8.0,
              BuiSingleStatEngine.fitFontSize(
                fitValStr.isEmpty ? '0' : fitValStr,
                maxWidth: maxTextW,
                maxHeight: valRoom,
                lineHeight: _lineHeight,
                metrics: metrics,
              ),
            );
      final nFont = titleSize != null
          ? titleSize! * scale
          : math.max(
              10.0 * scale,
              BuiSingleStatEngine.fitFontSize(
                fitNameStr.isEmpty ? '0' : fitNameStr,
                maxWidth: maxTextW,
                maxHeight: nameRoom,
                lineHeight: _lineHeight,
                metrics: metrics,
              ),
            );

      final vBoxH = vFont * _lineHeight;
      final nBoxH = nFont * _lineHeight;
      final valY = showName ? dims.centerY - nBoxH * 0.3 : dims.centerY;
      final nameY = showVal ? valY + vBoxH * 0.7 : dims.centerY;

      final hasSpark = sparkline && item.hasSparkline;
      var lift = 0.0;
      if (shape == BuiGaugeShape.gauge) {
        lift += (vBoxH + nBoxH) * 0.25;
      }
      if (hasSpark) {
        lift += 8.0 * scale;
      }

      if (showVal && dispText.isNotEmpty) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          dispText,
          Offset(center.dx, cell.top + valY - lift - vFont * 0.55),
          metrics: metrics,
          color: chartTheme.frame.foreground,
          fontSize: vFont,
          align: TextAlign.center,
          bold: true,
        );
      }
      if (showName && item.name.isNotEmpty) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          item.name,
          Offset(center.dx, cell.top + nameY - lift - nFont * 0.55),
          metrics: metrics,
          color: showVal
              ? chartTheme.frame.mutedForeground
              : chartTheme.frame.foreground,
          fontSize: nFont,
          align: TextAlign.center,
        );
      }

      if (hasSpark) {
        final both = showVal && showName;
        final sparkH = math.max(6.0, r * 0.25);
        final factor = shape == BuiGaugeShape.gauge ? 1.4 : 1.6;
        final sparkW = math.max(12.0, r * factor - dims.barWidth);
        final sparkTop = shape == BuiGaugeShape.gauge
            ? dims.bottomY - sparkH - 8.0 * scale
            : cell.height * 0.5 + r / (both ? 3.3 : 4.0);
        final sparkRect = Rect.fromLTWH(
          cell.left + dims.centerX - sparkW * 0.5,
          cell.top + sparkTop,
          sparkW,
          sparkH,
        );
        BuiSingleStatEngine.paintSparkline(
          canvas,
          bounds: sparkRect,
          xs: item.xs,
          ys: item.ys,
          lineColor: resColor,
          verticalGradientFill: (
            resColor.withValues(alpha: 0.40),
            resColor.withValues(alpha: 0.0),
          ),
          smooth: true,
          strokeWidth: 1.3 * scale,
        );
      }

      if (hoveredIndex == idx) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            cell.deflate(metrics.px * 0.5),
            Radius.circular(4.0 * scale),
          ),
          Paint()
            ..color = chartTheme.frame.foreground.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = metrics.px,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      !listEquals(oldDelegate.items, items) ||
      !listEquals(oldDelegate.resolved, resolved) ||
      !listEquals(oldDelegate.cells, cells) ||
      oldDelegate.shape != shape ||
      oldDelegate.barShape != barShape ||
      oldDelegate.barWidthFactor != barWidthFactor ||
      oldDelegate.segments != segments ||
      oldDelegate.segmentSpacing != segmentSpacing ||
      oldDelegate.effects != effects ||
      oldDelegate.endpointMarker != endpointMarker ||
      oldDelegate.showThresholdMarkers != showThresholdMarkers ||
      !listEquals(oldDelegate.thresholdBands, thresholdBands) ||
      !listEquals(oldDelegate.rimLabels, rimLabels) ||
      oldDelegate.neutral != neutral ||
      oldDelegate.sparkline != sparkline ||
      oldDelegate.textMode != textMode ||
      oldDelegate.titleSize != titleSize ||
      oldDelegate.valueSize != valueSize ||
      oldDelegate.range != range ||
      oldDelegate.steps != steps ||
      oldDelegate.gaugeColor != gaugeColor ||
      oldDelegate.named != named ||
      oldDelegate.hoveredIndex != hoveredIndex ||
      oldDelegate.chartTheme != chartTheme;
}
