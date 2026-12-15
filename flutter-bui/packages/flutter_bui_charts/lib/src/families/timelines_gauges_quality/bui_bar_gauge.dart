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

/// `#7` `bar-gauge` (`<BarGauge>`) — horizontal or vertical progress gauges
/// against a known `[min, max]` range with `Gradient`, `Lcd`, and `Basic` modes.
///
/// Ported 1:1 from `addons/bui-charts/src/bar_gauge/`.
class BuiBarGauge<T> extends StatefulWidget {
  /// Creates a bar gauge displaying one threshold-colored bar per item in [data].
  const BuiBarGauge({
    super.key,
    required this.data,
    this.name,
    this.value,
    this.reduce,
    this.fields,
    this.display = BuiBarDisplay.gradient,
    this.valueMode = BuiBarValueMode.color,
    this.namePlacement = BuiBarNamePlacement.auto,
    this.textMode = BuiGaugeTextMode.auto,
    this.orientation = BuiBarOrientation.auto,
    this.showUnfilled = true,
    this.sizing = const BuiGaugeSizing.auto(),
    this.titleSize,
    this.valueSize,
    this.min = 0.0,
    this.max = 100.0,
    this.thresholds,
    this.color = const BuiGaugeColor.thresholds(),
    this.format,
    this.decimals,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Bar gauge',
  });

  /// Dataset supplying rows or columnar frames to summarize into bars.
  final BuiDataset<T> data;

  /// Accessor returning the display label for each row.
  final String Function(T row)? name;

  /// Accessor returning the numeric value for each row.
  final double Function(T row)? value;

  /// Reduction strategy (`last`, `mean`, `max`, etc.) when reducing series columns.
  final BuiGaugeReduce? reduce;

  /// Optional list of frame column names to include when auto-reducing a frame.
  final List<String>? fields;

  /// Bar fill style (`basic`, `gradient`, or segmented `lcd` cells).
  final BuiBarDisplay display;

  /// Coloring mode for the value readout (`color`, `text`, or `hidden`).
  final BuiBarValueMode valueMode;

  /// Placement of bar labels (`auto`, `top`, `left`, or `hidden`).
  final BuiBarNamePlacement namePlacement;

  /// Controls which text elements (title, value, or both) are rendered.
  final BuiGaugeTextMode textMode;

  /// Bar layout orientation (`auto`, `horizontal`, or `vertical`).
  final BuiBarOrientation orientation;

  /// Draws the unfilled background track behind each bar when `true`.
  final bool showUnfilled;

  /// Controls automatic vs manual bar thickness and spacing constraints.
  final BuiGaugeSizing sizing;

  /// Explicit font size in logical pixels for bar titles (`null` auto-fits).
  final double? titleSize;

  /// Explicit font size in logical pixels for bar values (`null` auto-fits).
  final double? valueSize;

  /// Lower bound of the gauge scale domain.
  final double min;

  /// Upper bound of the gauge scale domain.
  final double max;

  /// Stepped threshold bands determining bar fill and value colors.
  final BuiThresholds? thresholds;

  /// Coloring strategy (`thresholds`, `scheme`, `palette`, or `fixed`).
  final BuiGaugeColor color;

  /// Custom value formatter applied to bar readouts and tooltip entries.
  final String Function(double value)? format;

  /// Fixed decimal places used by the default numeric formatter.
  final int? decimals;

  /// Legend configuration for multi-bar gauges.
  final BuiLegendConfig legend;

  /// Hover tooltip configuration.
  final BuiTooltipConfig tooltip;

  /// Optional external interaction controller for synchronized hover/legend state.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the bar gauge.
  final String semanticLabel;

  @override
  State<BuiBarGauge<T>> createState() => _BuiBarGaugeState<T>();
}

class _BuiBarGaugeState<T> extends State<BuiBarGauge<T>> {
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
  void didUpdateWidget(BuiBarGauge<T> oldWidget) {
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

  void _activateSlot(
    int slotIndex,
    List<(int, BuiSingleStatItem, Color)> visibleBars,
    _BarSlots slots,
    Size canvasSize,
  ) {
    if (slotIndex < 0 || slotIndex >= visibleBars.length) return;
    final entry = visibleBars[slotIndex];
    final rect = slots.at(slotIndex);
    final anchor = rect.center;
    final pct =
        BuiThresholds.percentInRange(entry.$2.value, widget.min, widget.max) *
        100.0;
    _controller.setHover(
      localPosition: anchor,
      pointIndex: slotIndex,
      tooltip: BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: canvasSize,
        title: entry.$2.name.isEmpty ? 'Bar ${entry.$1 + 1}' : entry.$2.name,
        accentColor: entry.$3,
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: entry.$3,
            label: 'Value',
            value: entry.$2.text,
            numericValue: entry.$2.value,
          ),
          BuiTooltipRow(
            label: 'Fill',
            value: '${BuiChartFormat.trimmed(pct.clamp(0.0, 100.0))}%',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effReduce =
        widget.reduce ??
        (widget.value != null
            ? const BuiGaugeReduce.all()
            : BuiGaugeReduce.last);
    final extracted = BuiSingleStatEngine.extract<T>(
      data: widget.data,
      name: widget.name,
      value: widget.value,
      fields: widget.fields,
      reduce: effReduce,
      format: widget.format,
      decimals: widget.decimals,
      needSparkline: false,
      needPercentChange: false,
    );

    if (extracted.items.isEmpty) {
      return const BuiChartEmptyState();
    }

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final steps = widget.thresholds ?? BuiThresholds.fallback(colors);
    final range = (widget.min, widget.max);

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final legendEntries = <BuiLegendSeriesEntry>[
          if (widget.legend.isVisible)
            for (var i = 0; i < extracted.items.length; i++)
              BuiLegendSeriesEntry(
                index: i,
                name: extracted.items[i].name.isEmpty
                    ? 'Bar ${i + 1}'
                    : extracted.items[i].name,
                color: widget.color.resolveAt(
                  value: extracted.items[i].value,
                  index: i,
                  steps: steps,
                  range: range,
                  colors: colors,
                ),
                hidden: _controller.isSeriesHidden(i),
                values: <double>[extracted.items[i].value],
                formatValue: widget.format,
              ),
        ];

        final legendWidget = legendEntries.isEmpty
            ? null
            : BuiChartLegend(
                config: widget.legend,
                entries: legendEntries,
                onToggleSeries: (int idx, {required bool append}) =>
                    _controller.toggleLegendSeries(
                      idx,
                      extracted.items.length,
                      append: append,
                    ),
              );

        final visibleBars = <(int, BuiSingleStatItem, Color)>[
          for (var i = 0; i < extracted.items.length; i++)
            if (!_controller.isSeriesHidden(i))
              (
                i,
                extracted.items[i],
                widget.color.resolveAt(
                  value: extracted.items[i].value,
                  index: i,
                  steps: steps,
                  range: range,
                  colors: colors,
                ),
              ),
        ];

        final canvasPane = Expanded(
          child: LayoutBuilder(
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
              final pad = 6.0 * scale;
              final innerBounds = canvasBounds.deflate(pad);

              final isVert = switch (widget.orientation) {
                BuiBarOrientation.auto =>
                  innerBounds.width > innerBounds.height,
                BuiBarOrientation.vertical => true,
                BuiBarOrientation.horizontal => false,
              };
              final slotSpacing =
                  (widget.display == BuiBarDisplay.lcd ? 4.0 : 10.0) * scale;
              final slots = _BarSlots.compute(
                bounds: innerBounds,
                count: visibleBars.length,
                vertical: isVert,
                spacing: slotSpacing,
                sizing: widget.sizing,
                scale: scale,
              );

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _BarGaugePainter(
                  innerBounds: innerBounds,
                  visibleBars: visibleBars,
                  slots: slots,
                  vertical: isVert,
                  display: widget.display,
                  valueMode: widget.valueMode,
                  namePlacement: widget.namePlacement,
                  textMode: widget.textMode,
                  showUnfilled: widget.showUnfilled,
                  titleSize: widget.titleSize,
                  valueSize: widget.valueSize,
                  range: range,
                  steps: steps,
                  gaugeColor: widget.color,
                  named: widget.name != null || widget.data.frameSchema != null,
                  hoveredSlot: _controller.hoveredPointIndex,
                  chartTheme: chartTheme,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  ExcludeSemantics(
                    child: BuiChartCrosshairAndTooltipOverlay(
                      controller: _controller,
                      plotRect: canvasBounds,
                      tooltipConfig: widget.tooltip,
                    ),
                  ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) {
                  int? hitSlot;
                  for (var s = 0; s < visibleBars.length; s++) {
                    if (slots.at(s).contains(e.localPosition)) {
                      hitSlot = s;
                      break;
                    }
                  }
                  if (hitSlot == null) {
                    _controller.clearHover();
                  } else {
                    final entry = visibleBars[hitSlot];
                    final pct =
                        BuiThresholds.percentInRange(
                          entry.$2.value,
                          widget.min,
                          widget.max,
                        ) *
                        100.0;
                    _controller.setHover(
                      localPosition: e.localPosition,
                      pointIndex: hitSlot,
                      tooltip: BuiTooltipPayload(
                        localAnchor: e.localPosition,
                        viewportSize: canvasSize,
                        title: entry.$2.name.isEmpty
                            ? 'Bar ${entry.$1 + 1}'
                            : entry.$2.name,
                        accentColor: entry.$3,
                        rows: <BuiTooltipRow>[
                          BuiTooltipRow(
                            color: entry.$3,
                            label: 'Value',
                            value: entry.$2.text,
                            numericValue: entry.$2.value,
                          ),
                          BuiTooltipRow(
                            label: 'Fill',
                            value:
                                '${BuiChartFormat.trimmed(pct.clamp(0.0, 100.0))}%',
                          ),
                        ],
                      ),
                    );
                  }
                },
                onExit: (_) => _controller.clearHover(),
                child: surface,
              );

              final marks = <BuiSemanticMark>[
                if (visibleBars.length <= 48)
                  for (var s = 0; s < visibleBars.length; s++)
                    () {
                      final rect = slots.at(s).intersect(canvasBounds);
                      final item = visibleBars[s].$2;
                      final idx = s;
                      return BuiSemanticMark(
                        bounds: rect,
                        label: item.name.isEmpty ? 'Bar ${s + 1}' : item.name,
                        value: item.text,
                        onTap: () =>
                            _activateSlot(idx, visibleBars, slots, canvasSize),
                      );
                    }(),
              ];

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue:
                    '${visibleBars.length} bar${visibleBars.length == 1 ? '' : 's'}',
                marks: marks,
                onKeyEvent: visibleBars.isEmpty
                    ? null
                    : (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: visibleBars.length,
                            onActivateIndex: (int idx) => _activateSlot(
                              idx,
                              visibleBars,
                              slots,
                              canvasSize,
                            ),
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
        if (widget.legend.isOnRight) {
          final legendW =
              (widget.legend.width ??
                  (widget.legend.mode == BuiLegendMode.table ? 216.0 : 136.0)) *
              chartTheme.metrics.scale;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              canvasPane,
              SizedBox(width: legendW, child: legendWidget),
            ],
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

@immutable
class _BarSlots {
  const _BarSlots({
    required this.origin,
    required this.vertical,
    required this.slotSize,
    required this.step,
    required this.overflow,
  });

  factory _BarSlots.compute({
    required Rect bounds,
    required int count,
    required bool vertical,
    required double spacing,
    required BuiGaugeSizing sizing,
    required double scale,
  }) {
    final (minW, minH, maxH) = sizing.limits(scale);
    final n = math.max(1, count).toDouble();
    final width = math.max(1.0, bounds.width);
    final height = math.max(1.0, bounds.height);

    final Size slotSize;
    if (vertical) {
      final w = math.max(minW, width / n + spacing * (1.0 / n - 1.0));
      slotSize = Size(w, height);
    } else {
      final fitted = (height + spacing) / n - spacing;
      final h = fitted.clamp(minH, math.max(minH, maxH)).toDouble();
      slotSize = Size(width, h);
    }

    final extent = vertical ? slotSize.width : slotSize.height;
    final total = extent * n + spacing * (n - 1.0);
    final overflow = total > (vertical ? width : height) + 0.5;

    return _BarSlots(
      origin: bounds.topLeft,
      vertical: vertical,
      slotSize: slotSize,
      step: extent + spacing,
      overflow: overflow,
    );
  }

  final Offset origin;
  final bool vertical;
  final Size slotSize;
  final double step;
  final bool overflow;

  Rect at(int index) {
    final offset = step * index;
    final topLeft = vertical
        ? Offset(origin.dx + offset, origin.dy)
        : Offset(origin.dx, origin.dy + offset);
    return topLeft & slotSize;
  }
}

@immutable
class _LabelRegion {
  const _LabelRegion({
    required this.bounds,
    required this.fontSize,
    required this.align,
  });

  final Rect bounds;
  final double fontSize;
  final TextAlign align;

  Offset anchor(Offset slotOrigin, double valuePadding) {
    final x = switch (align) {
      TextAlign.center => bounds.center.dx,
      TextAlign.right || TextAlign.end => bounds.right - valuePadding,
      _ => bounds.left,
    };
    return Offset(
      slotOrigin.dx + x,
      slotOrigin.dy + bounds.top + (bounds.height - fontSize * 1.15) * 0.5,
    );
  }
}

@immutable
class _BarParts {
  const _BarParts({this.title, this.value, required this.track});

  final _LabelRegion? title;
  final _LabelRegion? value;
  final Rect track;
}

class _BarGaugePainter extends CustomPainter {
  const _BarGaugePainter({
    required this.innerBounds,
    required this.visibleBars,
    required this.slots,
    required this.vertical,
    required this.display,
    required this.valueMode,
    required this.namePlacement,
    required this.textMode,
    required this.showUnfilled,
    required this.titleSize,
    required this.valueSize,
    required this.range,
    required this.steps,
    required this.gaugeColor,
    required this.named,
    required this.hoveredSlot,
    required this.chartTheme,
  });

  final Rect innerBounds;
  final List<(int, BuiSingleStatItem, Color)> visibleBars;
  final _BarSlots slots;
  final bool vertical;
  final BuiBarDisplay display;
  final BuiBarValueMode valueMode;
  final BuiBarNamePlacement namePlacement;
  final BuiGaugeTextMode textMode;
  final bool showUnfilled;
  final double? titleSize;
  final double? valueSize;
  final (double, double) range;
  final BuiThresholds steps;
  final BuiGaugeColor gaugeColor;
  final bool named;
  final int? hoveredSlot;
  final BuiChartTheme chartTheme;

  _BarParts _computeParts({
    required Size area,
    required String? longestTitle,
    required String? longestValue,
    required bool overflow,
  }) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final minValH = 18.0 * scale;
    final maxValH = 50.0 * scale;
    final maxValW = 150.0 * scale;
    const titleLineH = 1.5;
    final valPad = 10.0 * scale;
    final overflowPad = 15.0 * scale;

    final effTitle =
        (longestTitle != null &&
            longestTitle.isNotEmpty &&
            namePlacement != BuiBarNamePlacement.hidden)
        ? longestTitle
        : null;

    if (vertical) {
      final tFont = (titleSize != null ? titleSize! * scale : 13.0 * scale);
      final tHeight = effTitle != null ? tFont * titleLineH : 0.0;
      final vHeight = longestValue != null
          ? (valueSize != null
                ? valueSize! * scale * 1.2
                : (area.height * 0.12).clamp(minValH, maxValH))
          : 0.0;
      final vFont = longestValue != null
          ? (valueSize != null
                ? valueSize! * scale
                : BuiSingleStatEngine.fitFontSize(
                    longestValue,
                    maxWidth: math.max(4.0, area.width - 4.0 * scale),
                    maxHeight: vHeight,
                    lineHeight: 1.05,
                    metrics: metrics,
                  ).clamp(9.0 * scale, 28.0 * scale))
          : 0.0;

      return _BarParts(
        title: effTitle == null
            ? null
            : _LabelRegion(
                bounds: Rect.fromLTWH(
                  0.0,
                  math.max(0.0, area.height - tHeight),
                  area.width,
                  tHeight,
                ),
                fontSize: tFont,
                align: TextAlign.center,
              ),
        value: longestValue == null
            ? null
            : _LabelRegion(
                bounds: Rect.fromLTWH(0.0, 0.0, area.width, vHeight),
                fontSize: vFont,
                align: TextAlign.center,
              ),
        track: Rect.fromLTWH(
          0.0,
          vHeight,
          area.width,
          math.max(2.0, area.height - tHeight - vHeight),
        ),
      );
    }

    final above =
        (area.height > 40.0 * scale &&
            namePlacement == BuiBarNamePlacement.auto) ||
        namePlacement == BuiBarNamePlacement.top;

    double tWidth = 0.0;
    double tHeight = 0.0;
    double tFont = 0.0;

    if (effTitle != null) {
      if (above) {
        final autoH = (area.height * 0.45).clamp(17.0 * scale, maxValH);
        tFont = titleSize != null ? titleSize! * scale : autoH / titleLineH;
        tHeight = titleSize != null ? tFont * titleLineH : autoH;
      } else {
        tFont = titleSize != null
            ? titleSize! * scale
            : math.max(minValH, area.height * 0.6) / titleLineH;
        final measured = BuiTypography.measureWidth(
          effTitle,
          metrics: metrics,
          fontSizeOverride: tFont,
        );
        tWidth = math.min(area.width * 0.4, measured + overflowPad);
      }
    }

    final bodyH = math.max(4.0, area.height - tHeight);
    double vWidth = 0.0;
    double vFont = 0.0;
    if (longestValue != null) {
      final probeFont = valueSize != null
          ? valueSize! * scale
          : math.max(12.0 * scale, tFont);
      final measured = BuiTypography.measureWidth(
        longestValue,
        metrics: metrics,
        fontSizeOverride: probeFont,
      );
      vWidth = math.max(
        math.min(area.width * 0.2, maxValW),
        measured + valPad * 2.0,
      );
      vFont = valueSize != null
          ? valueSize! * scale
          : BuiSingleStatEngine.fitFontSize(
              longestValue,
              maxWidth: math.max(8.0, vWidth - valPad * 2.0),
              maxHeight: bodyH,
              lineHeight: 1.1,
              metrics: metrics,
            ).clamp(10.0 * scale, 28.0 * scale);
    }

    final rightPad = overflow ? overflowPad : 0.0;
    final trackW = math.max(4.0, area.width - vWidth - tWidth - rightPad);

    return _BarParts(
      title: effTitle == null
          ? null
          : above
          ? _LabelRegion(
              bounds: Rect.fromLTWH(0.0, 0.0, area.width, tHeight),
              fontSize: tFont,
              align: TextAlign.left,
            )
          : _LabelRegion(
              bounds: Rect.fromLTWH(
                0.0,
                0.0,
                math.max(0.0, tWidth - 8.0 * scale),
                area.height,
              ),
              fontSize: tFont,
              align: TextAlign.right,
            ),
      value: longestValue == null
          ? null
          : _LabelRegion(
              bounds: Rect.fromLTWH(
                area.width - vWidth - rightPad,
                tHeight,
                vWidth,
                bodyH,
              ),
              fontSize: vFont,
              align: TextAlign.right,
            ),
      track: Rect.fromLTWH(tWidth, tHeight, trackW, bodyH),
    );
  }

  Rect _axisSpan(Rect track, double from, double to) {
    final a = math.max(0.0, from);
    final b = math.max(a, to);
    if (vertical) {
      return Rect.fromLTWH(track.left, track.bottom - b, track.width, b - a);
    }
    return Rect.fromLTWH(track.left + a, track.top, b - a, track.height);
  }

  void _paintBlend(
    Canvas canvas,
    Rect track,
    double from,
    double to,
    Color start,
    Color end,
  ) {
    if (to <= from) return;
    if (start == end) {
      canvas.drawRect(_axisSpan(track, from, to), Paint()..color = start);
      return;
    }
    final spanRect = _axisSpan(track, from, to);
    final shader = LinearGradient(
      begin: vertical ? Alignment.bottomCenter : Alignment.centerLeft,
      end: vertical ? Alignment.topCenter : Alignment.centerRight,
      colors: <Color>[start, end],
    ).createShader(spanRect);
    canvas.drawRect(spanRect, Paint()..shader = shader);
  }

  void _paintGradientBar(
    Canvas canvas, {
    required Rect track,
    required double extent,
    required double value,
    required Color resolvedColor,
  }) {
    if (gaugeColor.isThresholds) {
      if (steps.steps.isEmpty) {
        canvas.drawRect(
          _axisSpan(track, 0.0, extent),
          Paint()..color = resolvedColor,
        );
        return;
      }
      var from = 0.0;
      var prevColor = steps.steps.first.$2;
      var lastPos = 0.0;
      for (var i = 1; i < steps.steps.length; i++) {
        final step = steps.steps[i];
        final pos = steps.stepFraction(step.$1, range) * extent;
        if (value < steps.stepValue(step.$1, range)) {
          break;
        }
        final offset = ((pos + lastPos) * 0.5).roundToDouble();
        final hold = i == 1 ? (from + offset) * 0.5 : from;
        _paintBlend(canvas, track, from, hold, prevColor, prevColor);
        _paintBlend(canvas, track, hold, offset, prevColor, step.$2);
        from = offset;
        prevColor = step.$2;
        lastPos = pos;
      }
      _paintBlend(canvas, track, from, extent, prevColor, prevColor);
      return;
    }

    if (gaugeColor.isScheme) {
      final stops =
          gaugeColor.effectiveRamp?.stopsIn(chartTheme.colors) ??
          const <Color>[];
      if (stops.length < 2) {
        canvas.drawRect(
          _axisSpan(track, 0.0, extent),
          Paint()..color = resolvedColor,
        );
        return;
      }
      final stepLen = extent / (stops.length - 1);
      for (var i = 0; i < stops.length - 1; i++) {
        final f = stepLen * i;
        _paintBlend(canvas, track, f, f + stepLen, stops[i], stops[i + 1]);
      }
      return;
    }

    canvas.drawRect(
      _axisSpan(track, 0.0, extent),
      Paint()..color = resolvedColor,
    );
  }

  void _paintLcdBar(
    Canvas canvas, {
    required Rect track,
    required double extent,
    required double value,
    required int originalIndex,
    required double scale,
  }) {
    final cellStride = 12.0 * scale;
    final cellCount = (extent / cellStride).floor();
    if (cellCount < 1) return;
    final gap = 2.0 * scale;
    final cellLen = math.max(
      1.0,
      ((extent - gap * cellCount) / cellCount).floorToDouble(),
    );
    final r = Radius.circular(2.0 * scale);

    for (var pos = 0; pos < cellCount; pos++) {
      final at = range.$1 + (range.$2 - range.$1) * (pos / cellCount);
      final tone = gaugeColor.resolveAt(
        value: at,
        index: originalIndex,
        steps: steps,
        range: range,
        colors: chartTheme.colors,
      );
      final start = (cellLen + gap) * pos;
      final cellRect = _axisSpan(track, start, start + cellLen);
      final lit = value.isFinite && at <= value;
      final bg = tone.withValues(alpha: lit ? 0.95 : 0.18);
      final rrect = RRect.fromRectAndRadius(cellRect, r);
      canvas.drawRRect(rrect, Paint()..color = bg);
      if (lit) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = tone.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = chartTheme.metrics.px,
        );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (visibleBars.isEmpty) return;
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final radius = Radius.circular(2.0 * scale);
    final valPad = vertical ? 0.0 : 10.0 * scale;

    String? longestTitle;
    if (textMode.showsName(visibleBars.length, named: named)) {
      for (final b in visibleBars) {
        if (longestTitle == null || b.$2.name.length > longestTitle.length) {
          longestTitle = b.$2.name;
        }
      }
    }
    String? longestValue;
    if (textMode.showsValue && valueMode != BuiBarValueMode.hidden) {
      for (final b in visibleBars) {
        if (longestValue == null || b.$2.text.length > longestValue.length) {
          longestValue = b.$2.text;
        }
      }
    }

    final parts = _computeParts(
      area: slots.slotSize,
      longestTitle: longestTitle,
      longestValue: longestValue,
      overflow: slots.overflow,
    );

    canvas
      ..save()
      ..clipRect(innerBounds);

    for (var slotIdx = 0; slotIdx < visibleBars.length; slotIdx++) {
      final (origIdx, item, color) = visibleBars[slotIdx];
      final slotRect = slots.at(slotIdx);
      final track = parts.track.shift(slotRect.topLeft);
      final extent = vertical ? track.height : track.width;

      if (display == BuiBarDisplay.lcd) {
        _paintLcdBar(
          canvas,
          track: track,
          extent: extent,
          value: item.value,
          originalIndex: origIdx,
          scale: scale,
        );
      } else {
        if (showUnfilled) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(track, radius),
            Paint()..color = chartTheme.frame.muted,
          );
        }
        final frac = BuiThresholds.percentInRange(
          item.value,
          range.$1,
          range.$2,
        ).clamp(0.0, 1.0);
        if (item.value.isFinite && extent > 0.0) {
          final filledLen = math.max(1.0, frac * extent);
          final barRect = _axisSpan(track, 0.0, filledLen);
          if (display == BuiBarDisplay.basic) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(barRect, radius),
              Paint()..color = color.withValues(alpha: 0.35),
            );
            final edgeW = math.min(filledLen, 2.0 * scale);
            canvas.drawRect(
              _axisSpan(track, filledLen - edgeW, filledLen),
              Paint()..color = color,
            );
          } else {
            canvas
              ..save()
              ..clipRRect(RRect.fromRectAndRadius(barRect, radius));
            _paintGradientBar(
              canvas,
              track: track,
              extent: extent,
              value: item.value,
              resolvedColor: color,
            );
            canvas.restore();
          }
        }
      }

      if (hoveredSlot == slotIdx) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(track, radius),
          Paint()
            ..color = chartTheme.frame.foreground.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = metrics.px,
        );
      }

      if (parts.title != null && item.name.isNotEmpty) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          item.name,
          parts.title!.anchor(slotRect.topLeft, 0.0),
          metrics: metrics,
          color: chartTheme.frame.foreground,
          fontSize: parts.title!.fontSize,
          align: parts.title!.align,
        );
      }
      if (parts.value != null && item.text.isNotEmpty) {
        final vColor = valueMode == BuiBarValueMode.color
            ? color
            : chartTheme.frame.foreground;
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          item.text,
          parts.value!.anchor(slotRect.topLeft, valPad),
          metrics: metrics,
          color: vColor,
          fontSize: parts.value!.fontSize,
          align: parts.value!.align,
          bold: true,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarGaugePainter oldDelegate) =>
      oldDelegate.innerBounds != innerBounds ||
      !listEquals(oldDelegate.visibleBars, visibleBars) ||
      oldDelegate.slots != slots ||
      oldDelegate.vertical != vertical ||
      oldDelegate.display != display ||
      oldDelegate.valueMode != valueMode ||
      oldDelegate.namePlacement != namePlacement ||
      oldDelegate.textMode != textMode ||
      oldDelegate.showUnfilled != showUnfilled ||
      oldDelegate.titleSize != titleSize ||
      oldDelegate.valueSize != valueSize ||
      oldDelegate.range != range ||
      oldDelegate.steps != steps ||
      oldDelegate.gaugeColor != gaugeColor ||
      oldDelegate.named != named ||
      oldDelegate.hoveredSlot != hoveredSlot ||
      oldDelegate.chartTheme != chartTheme;
}
