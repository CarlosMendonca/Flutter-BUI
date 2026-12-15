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

import 'bui_chart_axes_and_grid.dart';
import 'bui_chart_interaction.dart';
import 'bui_chart_legend_and_states.dart';
import 'bui_chart_scales.dart';
import 'bui_chart_semantics.dart';
import 'bui_chart_theme.dart';

/// Resolved layout & scale bundle supplied to [BuiCartesianChartScaffold] callbacks.
@immutable
class BuiCartesianPlotLayout {
  const BuiCartesianPlotLayout({
    required this.canvasBounds,
    required this.plotRect,
    required this.xScale,
    required this.yScale,
    required this.xLabels,
    required this.yLabels,
    required this.chartTheme,
  });

  final Rect canvasBounds;
  final Rect plotRect;
  final BuiNumericScale xScale;
  final BuiNumericScale yScale;
  final BuiAxisLabelsLayout xLabels;
  final BuiAxisLabelsLayout yLabels;
  final BuiChartTheme chartTheme;

  /// Maps domain `(x, y)` into canvas pixel coordinates inside [plotRect].
  Offset mapDomain(double x, double y) {
    final fx = xScale.fraction(x);
    final fy = yScale.fraction(y);
    return Offset(
      plotRect.left + plotRect.width * fx,
      plotRect.bottom - plotRect.height * fy,
    );
  }

  /// Unmaps canvas pixel [local] back into domain `(x, y)`.
  (double, double) unmapLocal(Offset local) {
    final fx = plotRect.width > 0
        ? ((local.dx - plotRect.left) / plotRect.width).clamp(0.0, 1.0)
        : 0.0;
    final fy = plotRect.height > 0
        ? ((plotRect.bottom - local.dy) / plotRect.height).clamp(0.0, 1.0)
        : 0.0;
    return (xScale.invert(fx), yScale.invert(fy));
  }
}

/// Reusable Cartesian chart scaffold wiring axes, gridlines, clipped data plot,
/// crosshairs, quadrant-aware tooltips, wheel/marquee zoom + Shift-pan,
/// double-click zoom reset, interactive legend, and screen-reader `Semantics`.
class BuiCartesianChartScaffold extends StatefulWidget {
  /// Creates a cartesian chart scaffold wrapping [paintPlot] with shared
  /// axes, gridlines, crosshairs, tooltips, zoom/pan, legend, and semantics.
  const BuiCartesianChartScaffold({
    super.key,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.xExtent,
    this.yExtent,
    this.exactX = false,
    this.exactY = false,
    this.legendConfig = const BuiLegendConfig.hidden(),
    this.legendEntriesBuilder,
    this.seriesCount = 0,
    this.tooltipConfig = const BuiTooltipConfig.single(),
    this.selectionMode = BuiSelectionMode.x,
    this.zoomMode = BuiZoomMode.cooperative,
    this.lockedAspect = false,
    this.enableZoomAndSelect = true,
    this.onSelect,
    this.controller,
    required this.paintPlot,
    this.paintForeground,
    this.resolveHover,
    this.firstSeriesColor,
    this.rightAxisExtraWidth,
    this.extraTimezoneRows = 0,
    this.semanticLabel = 'Chart',
    this.semanticSummary,
    this.semanticMarksBuilder,
    this.pointCount = 0,
    this.onActivatePointIndex,
    this.isEmpty = false,
    this.emptyMessage = 'No data',
  });

  /// Horizontal X-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig xAxis;

  /// Vertical Y-axis scale, label, tick, and grid configuration.
  final BuiAxisConfig yAxis;

  /// Domain `[min, max]` extent for the X axis before nice-tick rounding.
  final (double, double)? xExtent;

  /// Domain `[min, max]` extent for the Y axis before nice-tick rounding.
  final (double, double)? yExtent;

  /// When `true`, uses [xExtent] verbatim instead of expanding to nice ticks.
  final bool exactX;

  /// When `true`, uses [yExtent] verbatim instead of expanding to nice ticks.
  final bool exactY;

  /// Legend placement, visibility, and layout mode (`hidden`, `list`, `table`).
  final BuiLegendConfig legendConfig;

  /// Builds interactive legend entries for the current theme and hidden set.
  final List<BuiLegendSeriesEntry> Function(
    BuiChartTheme chartTheme,
    Set<int> hiddenSeries,
  )?
  legendEntriesBuilder;

  /// Total number of toggleable series managed by the legend.
  final int seriesCount;

  /// Tooltip display mode (`single`, `multi`, or `hidden`) and sorting.
  final BuiTooltipConfig tooltipConfig;

  /// Axes enabled for drag-to-zoom marquee selection (`x`, `xy`, or `none`).
  final BuiSelectionMode selectionMode;

  /// Wheel zoom activation policy (`cooperative` Ctrl+Wheel vs `direct`).
  final BuiZoomMode zoomMode;

  /// Locks X and Y zoom factors together to preserve geometric aspect ratio.
  final bool lockedAspect;

  /// Enables pointer wheel zoom, marquee drag-zoom, Shift-pan, and reset.
  final bool enableZoomAndSelect;

  /// Invoked when the user completes a drag selection or zoom range change.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller shared across linked charts.
  final BuiChartInteractionController? controller;

  /// Callback that renders chart marks inside the clipped plot rectangle.
  final void Function(
    Canvas canvas,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )
  paintPlot;

  /// Optional callback painted unclipped over axes and plot marks.
  final void Function(
    Canvas canvas,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )?
  paintForeground;

  /// Resolves hover tooltip content for a pointer position inside the plot.
  final BuiTooltipPayload? Function(
    Offset localPosition,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )?
  resolveHover;

  /// Color of the first series, used when axis labels inherit series color.
  final Color? firstSeriesColor;

  /// Extra horizontal margin reserved on the right for secondary axes.
  final double? rightAxisExtraWidth;

  /// Number of additional X-axis rows reserved for multi-timezone labels.
  final int extraTimezoneRows;

  /// Top-level screen-reader label announced for the chart container.
  final String semanticLabel;

  /// Optional human-readable summary announced alongside [semanticLabel].
  final String? semanticSummary;

  /// Builds individual screen-reader focusable marks for assistive tech.
  final List<BuiSemanticMark> Function(
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )?
  semanticMarksBuilder;

  /// Number of keyboard-steppable points navigated via `ArrowLeft`/`ArrowRight`.
  final int pointCount;

  /// Callback invoked when keyboard navigation activates a point index.
  final void Function(
    int index,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )?
  onActivatePointIndex;

  /// Renders the centered empty-state overlay instead of chart marks when `true`.
  final bool isEmpty;

  /// Message displayed inside the empty-state placeholder when [isEmpty] is `true`.
  final String emptyMessage;

  @override
  State<BuiCartesianChartScaffold> createState() =>
      _BuiCartesianChartScaffoldState();
}

class _BuiCartesianChartScaffoldState extends State<BuiCartesianChartScaffold> {
  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: widget.selectionMode,
        zoomMode: widget.zoomMode,
        lockedAspect: widget.lockedAspect,
      ));

  @override
  void didUpdateWidget(BuiCartesianChartScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        (oldWidget.selectionMode != widget.selectionMode ||
            oldWidget.zoomMode != widget.zoomMode ||
            oldWidget.lockedAspect != widget.lockedAspect)) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: widget.selectionMode,
        zoomMode: widget.zoomMode,
        lockedAspect: widget.lockedAspect,
      );
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  BuiNumericScale _buildScale({
    required BuiAxisConfig axis,
    required (double, double)? extent,
    required (double, double)? zoomOverride,
    required bool exact,
  }) {
    if (zoomOverride != null) {
      return BuiNumericScale.exact(
        kind: axis.scale,
        extent: zoomOverride,
        hardMin: zoomOverride.$1,
        hardMax: zoomOverride.$2,
        isTime: axis.isTime,
        utcOffsetMinutes: axis.utcOffsetMinutes,
        reverse: axis.reverse,
      );
    }
    final ctor = exact || axis.categories != null
        ? BuiNumericScale.exact
        : BuiNumericScale.nice;
    return ctor(
      kind: axis.scale,
      extent: extent,
      softMin: axis.softMin,
      softMax: axis.softMax,
      hardMin: axis.min,
      hardMax: axis.max,
      centeredZero: axis.centeredZero,
      isTime: axis.isTime,
      utcOffsetMinutes: axis.utcOffsetMinutes,
      reverse: axis.reverse,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmpty) {
      return BuiChartEmptyState(message: widget.emptyMessage);
    }

    final chartTheme = BuiChartTheme.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final legendEntries =
            (widget.legendConfig.isVisible &&
                widget.legendEntriesBuilder != null)
            ? widget.legendEntriesBuilder!(chartTheme, _controller.hiddenSeries)
            : const <BuiLegendSeriesEntry>[];

        final effectiveSeriesCount = widget.seriesCount > 0
            ? widget.seriesCount
            : legendEntries.length;

        final legendWidget = legendEntries.isEmpty
            ? null
            : BuiChartLegend(
                config: widget.legendConfig,
                entries: legendEntries,
                onToggleSeries: effectiveSeriesCount > 0
                    ? (int idx, {required bool append}) =>
                          _controller.toggleLegendSeries(
                            idx,
                            effectiveSeriesCount,
                            append: append,
                          )
                    : null,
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

              final xScale = _buildScale(
                axis: widget.xAxis,
                extent: widget.xExtent,
                zoomOverride: _controller.zoomX,
                exact: widget.exactX,
              );
              final yScale = _buildScale(
                axis: widget.yAxis,
                extent: widget.yExtent,
                zoomOverride: _controller.zoomY,
                exact: widget.exactY,
              );

              final arranged = BuiAxisLabelsLayout.layoutCartesianPlot(
                canvasBounds: canvasBounds,
                xScale: xScale,
                yScale: yScale,
                xAxis: widget.xAxis,
                yAxis: widget.yAxis,
                metrics: chartTheme.metrics,
                rightAxisExtraWidth: widget.rightAxisExtraWidth,
                extraTimezoneRows: widget.extraTimezoneRows,
              );

              final plotLayout = BuiCartesianPlotLayout(
                canvasBounds: canvasBounds,
                plotRect: arranged.plotRect,
                xScale: xScale,
                yScale: yScale,
                xLabels: arranged.xLabels,
                yLabels: arranged.yLabels,
                chartTheme: chartTheme,
              );

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _CartesianScaffoldPainter(
                  layout: plotLayout,
                  xAxis: widget.xAxis,
                  yAxis: widget.yAxis,
                  controller: _controller,
                  paintPlot: widget.paintPlot,
                  paintForeground: widget.paintForeground,
                  firstSeriesColor: widget.firstSeriesColor,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  BuiChartCrosshairAndTooltipOverlay(
                    controller: _controller,
                    plotRect: plotLayout.plotRect,
                    tooltipConfig: widget.tooltipConfig,
                  ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) {
                  if (_controller.isDragging || widget.resolveHover == null) {
                    return;
                  }
                  if (!plotLayout.plotRect.contains(e.localPosition)) {
                    _controller.clearHover();
                    return;
                  }
                  final payload = widget.resolveHover!(
                    e.localPosition,
                    plotLayout,
                    _controller,
                  );
                  if (payload == null) {
                    _controller.clearHover();
                  } else {
                    _controller.setHover(
                      localPosition: e.localPosition,
                      tooltip: payload,
                    );
                  }
                },
                onExit: (_) => _controller.clearHover(),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent e) {
                    if (widget.enableZoomAndSelect &&
                        e.buttons == kPrimaryMouseButton &&
                        plotLayout.plotRect.contains(e.localPosition)) {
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
                    if (widget.enableZoomAndSelect &&
                        signal is PointerScrollEvent) {
                      _controller.handleCartesianWheelZoom(
                        event: signal,
                        plotRect: plotLayout.plotRect,
                        xScale: xScale,
                        yScale: yScale,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: widget.enableZoomAndSelect
                        ? (DragStartDetails d) {
                            if (!plotLayout.plotRect.contains(
                              d.localPosition,
                            )) {
                              return;
                            }
                            final pan =
                                HardwareKeyboard.instance.isShiftPressed &&
                                _controller.isZoomed;
                            _controller.beginDrag(d.localPosition, pan: pan);
                          }
                        : null,
                    onPanUpdate: widget.enableZoomAndSelect
                        ? (DragUpdateDetails d) => _controller.updateDrag(
                            d.localPosition,
                            plotRect: plotLayout.plotRect,
                            xScale: xScale,
                            yScale: yScale,
                          )
                        : null,
                    onPanEnd: widget.enableZoomAndSelect
                        ? (_) => _controller.endCartesianDrag(
                            plotRect: plotLayout.plotRect,
                            xScale: xScale,
                            yScale: yScale,
                            onSelect: widget.onSelect,
                          )
                        : null,
                    child: surface,
                  ),
                ),
              );

              final marks = widget.semanticMarksBuilder != null
                  ? widget.semanticMarksBuilder!(plotLayout, _controller)
                  : const <BuiSemanticMark>[];

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue: widget.semanticSummary,
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                marks: marks,
                onKeyEvent:
                    (widget.pointCount > 0 &&
                        widget.onActivatePointIndex != null)
                    ? (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: widget.pointCount,
                            onActivateIndex: (int idx) =>
                                widget.onActivatePointIndex!(
                                  idx,
                                  plotLayout,
                                  _controller,
                                ),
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
        if (widget.legendConfig.isOnRight) {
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

class _CartesianScaffoldPainter extends CustomPainter {
  _CartesianScaffoldPainter({
    required this.layout,
    required this.xAxis,
    required this.yAxis,
    required this.controller,
    required this.paintPlot,
    this.paintForeground,
    this.firstSeriesColor,
  }) : super(repaint: controller);

  final BuiCartesianPlotLayout layout;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiChartInteractionController controller;
  final void Function(
    Canvas canvas,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )
  paintPlot;
  final void Function(
    Canvas canvas,
    BuiCartesianPlotLayout layout,
    BuiChartInteractionController controller,
  )?
  paintForeground;
  final Color? firstSeriesColor;

  @override
  void paint(Canvas canvas, Size size) {
    BuiAxesAndGridPainter.paintCartesianGrid(
      canvas,
      canvasBounds: layout.canvasBounds,
      plotRect: layout.plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: layout.xLabels,
      yLabels: layout.yLabels,
      chartTheme: layout.chartTheme,
    );

    canvas
      ..save()
      ..clipRect(layout.plotRect);
    paintPlot(canvas, layout, controller);
    canvas.restore();

    BuiAxesAndGridPainter.paintCartesianAxesLabels(
      canvas,
      canvasBounds: layout.canvasBounds,
      plotRect: layout.plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: layout.xLabels,
      yLabels: layout.yLabels,
      chartTheme: layout.chartTheme,
      firstSeriesColor: firstSeriesColor,
    );

    paintForeground?.call(canvas, layout, controller);
  }

  @override
  bool shouldRepaint(_CartesianScaffoldPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.yAxis != yAxis ||
      oldDelegate.controller != controller ||
      oldDelegate.paintPlot != paintPlot ||
      oldDelegate.paintForeground != paintForeground ||
      oldDelegate.firstSeriesColor != firstSeriesColor;
}
