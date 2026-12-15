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

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'bui_gauge_options.dart';

/// Horizontal text alignment inside merged timeline blocks
/// (`ValueAlign` in `addons/bui-charts/src/state_timeline/options.rs`).
enum BuiStateValueAlign { left, center, right }

/// Null-bridging behavior for [BuiStateTimeline] (`NullSpan` in `trend/options.rs`).
@immutable
class BuiTimelineNullSpan {
  /// Breaks state segments at missing (`null` / `NaN`) values (`NullSpan::Never`).
  const BuiTimelineNullSpan.never() : _maxGap = -1.0;

  /// Bridges across all missing values (`NullSpan::Always`).
  const BuiTimelineNullSpan.always() : _maxGap = double.infinity;

  /// Bridges missing values only when the X gap does not exceed [maxGap].
  const BuiTimelineNullSpan.threshold(double maxGap) : _maxGap = maxGap;

  final double _maxGap;

  bool bridges(double gap) {
    if (_maxGap < 0.0) return false;
    if (_maxGap.isInfinite) return true;
    return gap <= _maxGap;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiTimelineNullSpan && other._maxGap == _maxGap);

  @override
  int get hashCode => _maxGap.hashCode;
}

/// Typed lane descriptor (`<StateRow>` / `<StatusRow>`) for [BuiStateTimeline]
/// and [BuiStatusHistory].
@immutable
class BuiStateRowSpec<T> {
  const BuiStateRowSpec({
    required this.value,
    this.name,
    this.mappings,
    this.color,
    this.thresholds,
    this.fillOpacity,
    this.lineWidth,
    this.spanNulls,
    this.insertNulls,
    this.hideFrom,
  });

  /// Creates a [BuiStateRowSpec] from a raw value closure (`num?`, `String?`,
  /// `bool?`, or [BuiStateValue]).
  factory BuiStateRowSpec.fromRaw({
    required Object? Function(T row) value,
    String? name,
    BuiValueMappings? mappings,
    BuiGaugeColor? color,
    BuiThresholds? thresholds,
    double? fillOpacity,
    double? lineWidth,
    BuiTimelineNullSpan? spanNulls,
    double? insertNulls,
    BuiHideFrom? hideFrom,
  }) {
    return BuiStateRowSpec<T>(
      name: name,
      value: (T row) => BuiStateValue.fromObject(value(row)),
      mappings: mappings,
      color: color,
      thresholds: thresholds,
      fillOpacity: fillOpacity,
      lineWidth: lineWidth,
      spanNulls: spanNulls,
      insertNulls: insertNulls,
      hideFrom: hideFrom,
    );
  }

  /// Adapts a shared [BuiStatusRowSpec] from `core` into a [BuiStateRowSpec].
  factory BuiStateRowSpec.fromStatusRow(BuiStatusRowSpec<T> row) {
    return BuiStateRowSpec<T>(
      name: row.name,
      value: row.value,
      mappings: row.mappings,
      color: row.fixedColor != null
          ? BuiGaugeColor.fixed(row.fixedColor!)
          : null,
      thresholds: row.thresholds,
      fillOpacity: row.fillOpacity,
      lineWidth: row.lineWidth,
      hideFrom: row.hideFrom,
    );
  }

  final BuiStateValue Function(T row) value;
  final String? name;
  final BuiValueMappings? mappings;
  final BuiGaugeColor? color;
  final BuiThresholds? thresholds;
  final double? fillOpacity;
  final double? lineWidth;
  final BuiTimelineNullSpan? spanNulls;
  final double? insertNulls;
  final BuiHideFrom? hideFrom;
}

/// `#5` `state-timeline` (`<StateTimeline>`) — horizontal state lanes over time,
/// merging consecutive equal states into duration blocks.
///
/// Ported 1:1 from `addons/bui-charts/src/state_timeline/`.
class BuiStateTimeline<T> extends StatelessWidget {
  /// Creates a horizontal state timeline merging consecutive state spans per lane.
  const BuiStateTimeline({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.rows = const <Never>[],
    this.mergeValues = true,
    this.showValue = BuiVisibilityMode.auto,
    this.alignValue = BuiStateValueAlign.left,
    this.rowHeight = 0.9,
    this.perPage = 20,
    this.mappings,
    this.color,
    this.thresholds,
    this.min,
    this.max,
    this.fillOpacity = 0.7,
    this.lineWidth = 0.0,
    this.spanNulls = const BuiTimelineNullSpan.never(),
    this.insertNulls = double.infinity,
    this.hideFrom = BuiHideFrom.none,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'State timeline',
  });

  /// Dataset supplying timestamped rows or columnar frames.
  final BuiDataset<T> data;

  /// Accessor returning the epoch-ms or numeric X coordinate for each row.
  final double Function(T row)? x;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Explicit lane specifications mapping each row to a named state channel.
  final List<BuiStateRowSpec<T>> rows;

  /// Merges adjacent equal state samples into continuous duration bars when `true`.
  final bool mergeValues;

  /// Controls whether state labels are drawn inside bars (`auto`, `always`, `never`).
  final BuiVisibilityMode showValue;

  /// Horizontal alignment of in-bar state labels (`left`, `center`, or `right`).
  final BuiStateValueAlign alignValue;

  /// Fraction of each lane's vertical slot occupied by its bar (`0.0 .. 1.0`).
  final double rowHeight;

  /// Maximum number of lanes shown per page before pagination controls appear.
  final int perPage;

  /// Value-to-label/color mappings for discrete or categorical states.
  final BuiValueMappings? mappings;

  /// Color strategy used when a state is not matched by [mappings].
  final BuiGaugeColor? color;

  /// Optional numeric thresholds mapping continuous state values to colors.
  final BuiThresholds? thresholds;

  /// Optional explicit lower bound for continuous state color mapping.
  final double? min;

  /// Optional explicit upper bound for continuous state color mapping.
  final double? max;

  /// Opacity (`0.0 .. 1.0`) of filled state segments.
  final double fillOpacity;

  /// Stroke width in logical pixels drawn along segment borders (`0.0` disables).
  final double lineWidth;

  /// Policy for bridging missing (`null` / `NaN`) gaps across consecutive states.
  final BuiTimelineNullSpan spanNulls;

  /// Maximum X-gap threshold above which a blank disconnect is inserted.
  final double insertNulls;

  /// Hides lanes from tooltip, legend, or canvas surfaces.
  final BuiHideFrom hideFrom;

  /// Horizontal time or numeric X-axis configuration.
  final BuiAxisConfig xAxis;

  /// Vertical lane Y-axis configuration.
  final BuiAxisConfig yAxis;

  /// Interactive legend configuration.
  final BuiLegendConfig legend;

  /// Hover tooltip configuration.
  final BuiTooltipConfig tooltip;

  /// Callback invoked when the user drags a time range selection.
  final ValueChanged<BuiSelectedRange>? onSelect;

  /// Optional external interaction controller.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the state timeline.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return _TimelineSurface<T>(
      data: data,
      x: x,
      xField: xField,
      lanes: rows,
      sampledCells: false,
      mergeValues: mergeValues,
      colWidth: 1.0,
      showValue: showValue,
      alignValue: alignValue,
      rowHeight: rowHeight,
      perPage: perPage,
      mappings: mappings,
      color: color ?? const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
      thresholds: thresholds,
      min: min,
      max: max,
      fillOpacity: fillOpacity,
      lineWidth: lineWidth,
      spanNulls: spanNulls,
      insertNulls: insertNulls,
      hideFrom: hideFrom,
      xAxis: xAxis,
      yAxis: yAxis,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// `#10` `status-history` (`<StatusHistory>`) — discrete sample grid with one
/// colored cell per sample across named lanes.
///
/// Ported 1:1 from `addons/bui-charts/src/status_history.rs`.
class BuiStatusHistory<T> extends StatelessWidget {
  const BuiStatusHistory({
    super.key,
    required this.data,
    this.x,
    this.xField,
    this.rows = const <Never>[],
    this.statusRows,
    this.showValue = BuiVisibilityMode.auto,
    this.rowHeight = 0.9,
    this.colWidth = 0.9,
    this.perPage = 20,
    this.mappings,
    this.color,
    this.thresholds,
    this.min,
    this.max,
    this.fillOpacity = 0.7,
    this.lineWidth = 1.0,
    this.hideFrom = BuiHideFrom.none,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Status history',
  });

  final BuiDataset<T> data;
  final double Function(T row)? x;
  final String? xField;
  final List<BuiStateRowSpec<T>> rows;
  final List<BuiStatusRowSpec<T>>? statusRows;
  final BuiVisibilityMode showValue;
  final double rowHeight;
  final double colWidth;
  final int perPage;
  final BuiValueMappings? mappings;
  final BuiGaugeColor? color;
  final BuiThresholds? thresholds;
  final double? min;
  final double? max;
  final double fillOpacity;
  final double lineWidth;
  final BuiHideFrom hideFrom;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveRows = <BuiStateRowSpec<T>>[
      ...rows,
      if (statusRows != null)
        for (final sr in statusRows!) BuiStateRowSpec<T>.fromStatusRow(sr),
    ];
    return _TimelineSurface<T>(
      data: data,
      x: x,
      xField: xField,
      lanes: effectiveRows,
      sampledCells: true,
      mergeValues: false,
      colWidth: colWidth,
      showValue: showValue,
      alignValue: BuiStateValueAlign.center,
      rowHeight: rowHeight,
      perPage: perPage,
      mappings: mappings,
      color: color ?? const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
      thresholds: thresholds,
      min: min,
      max: max,
      fillOpacity: fillOpacity,
      lineWidth: lineWidth,
      spanNulls: const BuiTimelineNullSpan.never(),
      insertNulls: double.infinity,
      hideFrom: hideFrom,
      xAxis: xAxis,
      yAxis: yAxis,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// `#45` `gantt` (`<Gantt>`) — project & schedule chart placing one horizontal
/// interval bar per task on a shared time/numeric axis.
///
/// Ported 1:1 from `addons/bui-charts/src/derived/flow.rs` (`gantt`).
class BuiGantt<T> extends StatelessWidget {
  const BuiGantt({
    super.key,
    required this.data,
    required this.name,
    required this.start,
    required this.end,
    this.group,
    this.rowHeight = 0.7,
    this.showValue = BuiVisibilityMode.auto,
    this.xAxis,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Gantt chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) start;
  final double Function(T row) end;
  final String Function(T row)? group;
  final double rowHeight;
  final BuiVisibilityMode showValue;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedXAxis = xAxis ?? BuiAxisConfig.time();
    return _TimelineSurface<T>.gantt(
      data: data,
      taskName: name,
      taskStart: start,
      taskEnd: end,
      taskGroup: group,
      rowHeight: rowHeight,
      showValue: showValue,
      xAxis: resolvedXAxis,
      yAxis: yAxis,
      legend: legend,
      tooltip: tooltip,
      onSelect: onSelect,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

enum _StateKeyKind { mapping, step, value }

@immutable
class _StateKey {
  const _StateKey.mapping(int this.index)
    : kind = _StateKeyKind.mapping,
      stateValue = null;

  const _StateKey.step(int this.index)
    : kind = _StateKeyKind.step,
      stateValue = null;

  const _StateKey.value(BuiStateValue this.stateValue)
    : kind = _StateKeyKind.value,
      index = null;

  final _StateKeyKind kind;
  final int? index;
  final BuiStateValue? stateValue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _StateKey &&
          other.kind == kind &&
          other.index == index &&
          other.stateValue == stateValue);

  @override
  int get hashCode => Object.hash(kind, index, stateValue);
}

@immutable
class _ResolvedState {
  const _ResolvedState({
    required this.key,
    required this.text,
    required this.color,
    this.legendIndex,
  });

  final _StateKey key;
  final String text;
  final Color color;
  final int? legendIndex;
}

@immutable
class _TimelineSegment {
  const _TimelineSegment({
    required this.start,
    required this.end,
    required this.color,
    required this.text,
    this.legendIndex,
  });

  final double start;
  final double end;
  final Color color;
  final String text;
  final int? legendIndex;
}

@immutable
class _TimelineLane {
  const _TimelineLane({
    required this.name,
    required this.segments,
    required this.fillOpacity,
    required this.lineWidth,
    required this.showInTooltip,
  });

  final String name;
  final List<_TimelineSegment> segments;
  final double fillOpacity;
  final double lineWidth;
  final bool showInTooltip;

  _TimelineSegment? segmentAt(
    double xVal, {
    Set<int> hiddenLegend = const <int>{},
  }) {
    if (segments.isEmpty) return null;
    var lo = 0;
    var hi = segments.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (segments[mid].start <= xVal) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo == 0) return null;
    final seg = segments[lo - 1];
    if (xVal >= seg.end) return null;
    if (seg.legendIndex != null && hiddenLegend.contains(seg.legendIndex)) {
      return null;
    }
    return seg;
  }
}

@immutable
class _TimelineModel {
  const _TimelineModel({
    required this.lanes,
    required this.range,
    this.legendItems = const <(String, Color)>[],
    this.gradientRamp,
  });

  final List<_TimelineLane> lanes;
  final (double, double) range;
  final List<(String, Color)> legendItems;
  final (List<Color>, String, String)? gradientRamp;

  bool get isEmpty => lanes.isEmpty;
}

class _TimelineSurface<T> extends StatefulWidget {
  const _TimelineSurface({
    super.key,
    required this.data,
    required this.x,
    required this.xField,
    required this.lanes,
    required this.sampledCells,
    required this.mergeValues,
    required this.colWidth,
    required this.showValue,
    required this.alignValue,
    required this.rowHeight,
    required this.perPage,
    required this.mappings,
    required this.color,
    required this.thresholds,
    required this.min,
    required this.max,
    required this.fillOpacity,
    required this.lineWidth,
    required this.spanNulls,
    required this.insertNulls,
    required this.hideFrom,
    required this.xAxis,
    required this.yAxis,
    required this.legend,
    required this.tooltip,
    required this.onSelect,
    required this.controller,
    required this.semanticLabel,
  }) : isGantt = false,
       taskName = null,
       taskStart = null,
       taskEnd = null,
       taskGroup = null;

  const _TimelineSurface.gantt({
    super.key,
    required this.data,
    required String Function(T row) this.taskName,
    required double Function(T row) this.taskStart,
    required double Function(T row) this.taskEnd,
    required this.taskGroup,
    required this.rowHeight,
    required this.showValue,
    required this.xAxis,
    required this.yAxis,
    required this.legend,
    required this.tooltip,
    required this.onSelect,
    required this.controller,
    required this.semanticLabel,
  }) : isGantt = true,
       x = null,
       xField = null,
       lanes = const <Never>[],
       sampledCells = false,
       mergeValues = true,
       colWidth = 1.0,
       alignValue = BuiStateValueAlign.left,
       perPage = 10000,
       mappings = null,
       color = const BuiGaugeColor.palette(),
       thresholds = null,
       min = null,
       max = null,
       fillOpacity = 0.85,
       lineWidth = 0.0,
       spanNulls = const BuiTimelineNullSpan.never(),
       insertNulls = double.infinity,
       hideFrom = BuiHideFrom.none;

  final BuiDataset<T> data;
  final bool isGantt;
  final String Function(T row)? taskName;
  final double Function(T row)? taskStart;
  final double Function(T row)? taskEnd;
  final String Function(T row)? taskGroup;

  final double Function(T row)? x;
  final String? xField;
  final List<BuiStateRowSpec<T>> lanes;
  final bool sampledCells;
  final bool mergeValues;
  final double colWidth;
  final BuiVisibilityMode showValue;
  final BuiStateValueAlign alignValue;
  final double rowHeight;
  final int perPage;
  final BuiValueMappings? mappings;
  final BuiGaugeColor color;
  final BuiThresholds? thresholds;
  final double? min;
  final double? max;
  final double fillOpacity;
  final double lineWidth;
  final BuiTimelineNullSpan spanNulls;
  final double insertNulls;
  final BuiHideFrom hideFrom;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<_TimelineSurface<T>> createState() => _TimelineSurfaceState<T>();
}

class _TimelineSurfaceState<T> extends State<_TimelineSurface<T>> {
  BuiChartInteractionController? _ownedController;
  int _page = 0;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.x,
      ));

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(_TimelineSurface<T> oldWidget) {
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

  static String _stepLabel(BuiThresholds steps, int index) {
    final unit = steps.mode == BuiThresholdsMode.percentage ? '%' : '';
    if (index == 0) {
      if (steps.steps.length <= 1) return 'Base';
      return '< ${BuiChartFormat.trimmed(steps.steps[1].$1)}$unit';
    }
    return '${BuiChartFormat.trimmed(steps.steps[index].$1)}$unit+';
  }

  static int _stepIndex(
    BuiThresholds steps,
    double value,
    (double, double) range,
  ) {
    var active = 0;
    for (var i = 1; i < steps.steps.length; i++) {
      if (value >= steps.stepValue(steps.steps[i].$1, range)) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }

  _TimelineModel _buildGanttModel(BuiChartColors colors) {
    final items = widget.data.rows;
    if (items.isEmpty) {
      return const _TimelineModel(lanes: <_TimelineLane>[], range: (0.0, 1.0));
    }
    final nameFn = widget.taskName!;
    final startFn = widget.taskStart!;
    final endFn = widget.taskEnd!;
    final groupFn = widget.taskGroup;

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    final distinctGroups = <String>[];
    final lanes = <_TimelineLane>[];

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final taskTitle = nameFn(item);
      final s = startFn(item);
      final e = endFn(item);
      if (s.isFinite) {
        if (s < minX) minX = s;
        if (s > maxX) maxX = s;
      }
      if (e.isFinite) {
        if (e < minX) minX = e;
        if (e > maxX) maxX = e;
      }
      final label = groupFn != null ? groupFn(item) : taskTitle;
      var groupIdx = distinctGroups.indexOf(label);
      if (groupIdx < 0) {
        distinctGroups.add(label);
        groupIdx = distinctGroups.length - 1;
      }
      final segs = <_TimelineSegment>[
        if (s.isFinite && e.isFinite && e > s)
          _TimelineSegment(
            start: s,
            end: e,
            color: colors.series(groupIdx),
            text: label,
            legendIndex: groupIdx,
          ),
      ];
      lanes.add(
        _TimelineLane(
          name: taskTitle,
          segments: segs,
          fillOpacity: 0.85,
          lineWidth: 0.0,
          showInTooltip: true,
        ),
      );
    }

    final resolvedRange = minX <= maxX ? (minX, maxX) : (0.0, 1.0);
    final legendItems = <(String, Color)>[
      for (var i = 0; i < distinctGroups.length; i++)
        (distinctGroups[i], colors.series(i)),
    ];
    return _TimelineModel(
      lanes: lanes,
      range: resolvedRange,
      legendItems: legendItems,
    );
  }

  _TimelineModel _buildTimelineModel(BuiChartColors colors) {
    if (widget.isGantt) {
      return _buildGanttModel(colors);
    }

    final rows = widget.data.rows;
    final schema = widget.data.frameSchema;
    if (rows.isEmpty) {
      return const _TimelineModel(lanes: <_TimelineLane>[], range: (0.0, 1.0));
    }

    final xIndex = schema == null
        ? 0
        : (widget.xField != null
              ? (schema.indexOfField(widget.xField!) ?? 0)
              : 0);

    var effectiveSpecs = widget.lanes;
    if (effectiveSpecs.isEmpty && schema != null) {
      effectiveSpecs = <BuiStateRowSpec<T>>[
        for (var idx = 0; idx < schema.names.length; idx++)
          if (idx != xIndex)
            () {
              final colIdx = idx;
              return BuiStateRowSpec<T>(
                name: schema.names[colIdx],
                value: (T row) {
                  if (row is List<double> && colIdx < row.length) {
                    final v = row[colIdx];
                    return v.isNaN
                        ? const BuiStateValue.nullValue()
                        : BuiStateValue.number(v);
                  }
                  return const BuiStateValue.nullValue();
                },
              );
            }(),
      ];
    }

    final double Function(T row)? xAccessor =
        widget.x ??
        (schema != null
            ? (T row) => (row is List<double> && xIndex < row.length)
                  ? row[xIndex]
                  : double.nan
            : null);

    if (xAccessor == null || effectiveSpecs.isEmpty) {
      return const _TimelineModel(lanes: <_TimelineLane>[], range: (0.0, 1.0));
    }

    final xs = <double>[for (final r in rows) xAccessor(r)];
    var firstX = double.infinity;
    var lastX = double.negativeInfinity;
    for (final xv in xs) {
      if (xv.isFinite) {
        if (xv < firstX) firstX = xv;
        if (xv > lastX) lastX = xv;
      }
    }
    if (!firstX.isFinite) firstX = 0.0;
    if (!lastX.isFinite) lastX = 1.0;

    final gaps = <double>[];
    for (var i = 0; i + 1 < xs.length; i++) {
      final gap = xs[i + 1] - xs[i];
      if (gap.isFinite && gap > 0.0) gaps.add(gap);
    }
    gaps.sort();
    final typical = gaps.isEmpty ? 1.0 : gaps[gaps.length ~/ 2];
    final half = widget.sampledCells ? typical * 0.5 : 0.0;
    final endX = widget.xAxis.max ?? (lastX + typical - half);
    final fullRange = (firstX - half, endX);

    final fallbackSteps = BuiThresholds.fallback(colors);
    final distinctTexts = <String>[];
    final usedMappings = <BuiValueMappings>[];
    BuiThresholds? usedSteps;
    (BuiChartColorRamp, (double, double))? usedScheme;
    var anyText = false;
    var anyPalette = false;

    final builtLanes = <_TimelineLane>[];

    // Pre-build mapping legend index lookup if mappings exist.
    final mappingLegendEntries = <(String, Color)>[];
    int registerLegendEntry(String label, Color c) {
      for (var i = 0; i < mappingLegendEntries.length; i++) {
        if (mappingLegendEntries[i].$1 == label) return i;
      }
      mappingLegendEntries.add((label, c));
      return mappingLegendEntries.length - 1;
    }

    for (var laneIdx = 0; laneIdx < effectiveSpecs.length; laneIdx++) {
      final spec = effectiveSpecs[laneIdx];
      final effHide = spec.hideFrom ?? widget.hideFrom;
      if (effHide.viz) continue;

      final effFillOpacity = spec.fillOpacity ?? widget.fillOpacity;
      final effLineWidth = spec.lineWidth ?? widget.lineWidth;
      final effSpanNulls = spec.spanNulls ?? widget.spanNulls;
      final effInsertNulls = spec.insertNulls ?? widget.insertNulls;
      final effColor = spec.color ?? widget.color;
      final effMappings = spec.mappings ?? widget.mappings;
      final effSteps = spec.thresholds ?? widget.thresholds ?? fallbackSteps;

      final stateValues = <BuiStateValue>[for (final r in rows) spec.value(r)];

      var minNum = double.infinity;
      var maxNum = double.negativeInfinity;
      for (final sv in stateValues) {
        final n = sv.finiteNumber;
        if (n != null) {
          if (n < minNum) minNum = n;
          if (n > maxNum) maxNum = n;
        }
        if (sv.textValue != null || sv.boolValue != null) {
          anyText = true;
        }
      }
      final laneDomain = (
        widget.min ?? (minNum.isFinite ? minNum : 0.0),
        widget.max ?? (maxNum.isFinite ? maxNum : 1.0),
      );

      if (effMappings != null && !usedMappings.contains(effMappings)) {
        usedMappings.add(effMappings);
        for (var m = 0; m < effMappings.length; m++) {
          final entry = effMappings.entryAt(m);
          registerLegendEntry(entry.$1, entry.$2);
        }
      }
      if (effColor.isThresholds) {
        usedSteps ??= effSteps;
      } else if (effColor.isScheme && effColor.effectiveRamp != null) {
        usedScheme ??= (effColor.effectiveRamp!, laneDomain);
      } else if (effColor.isPalette) {
        anyPalette = true;
      }

      _ResolvedState? resolveOne(BuiStateValue sv) {
        if (effMappings != null) {
          final mapped = effMappings.find(sv);
          if (mapped != null) {
            final legIdx = registerLegendEntry(mapped.text, mapped.color);
            return _ResolvedState(
              key: _StateKey.mapping(mapped.index),
              text: mapped.text,
              color: mapped.color,
              legendIndex: legIdx,
            );
          }
        }
        if (sv.isNull) return null;
        final number = sv.finiteNumber;
        if (number == null) {
          final txt = sv.displayText;
          var dIdx = distinctTexts.indexOf(txt);
          if (dIdx < 0) {
            distinctTexts.add(txt);
            dIdx = distinctTexts.length - 1;
          }
          final c = effColor.isFixed
              ? (effColor.fixedColor ?? colors.fallback)
              : colors.series(dIdx);
          return _ResolvedState(
            key: _StateKey.value(sv),
            text: txt,
            color: c,
            legendIndex: usedMappings.isEmpty ? dIdx : null,
          );
        }

        if (effColor.isThresholds) {
          final sIdx = _stepIndex(effSteps, number, laneDomain);
          final c = sIdx < effSteps.steps.length
              ? effSteps.steps[sIdx].$2
              : colors.fallback;
          if (widget.mergeValues && !widget.sampledCells) {
            return _ResolvedState(
              key: _StateKey.step(sIdx),
              text: _stepLabel(effSteps, sIdx),
              color: c,
              legendIndex: usedMappings.isEmpty ? sIdx : null,
            );
          }
          return _ResolvedState(
            key: _StateKey.value(sv),
            text: BuiChartFormat.trimmed(number),
            color: c,
            legendIndex: usedMappings.isEmpty ? sIdx : null,
          );
        }

        if (effColor.isScheme) {
          final ramp = effColor.effectiveRamp;
          final span = laneDomain.$2 - laneDomain.$1;
          final t = span > 0.0
              ? ((number - laneDomain.$1) / span).clamp(0.0, 1.0)
              : 0.5;
          final c = ramp?.sample(colors, t) ?? colors.fallback;
          return _ResolvedState(
            key: _StateKey.value(sv),
            text: BuiChartFormat.trimmed(number),
            color: c,
          );
        }

        if (effColor.isPalette) {
          return _ResolvedState(
            key: _StateKey.value(sv),
            text: BuiChartFormat.trimmed(number),
            color: colors.series(laneIdx),
            legendIndex: usedMappings.isEmpty ? laneIdx : null,
          );
        }

        return _ResolvedState(
          key: _StateKey.value(sv),
          text: BuiChartFormat.trimmed(number),
          color: effColor.fixedColor ?? colors.fallback,
        );
      }

      final resolvedList = <_ResolvedState?>[
        for (final sv in stateValues) resolveOne(sv),
      ];

      final List<_TimelineSegment> segments;
      if (widget.sampledCells) {
        segments = <_TimelineSegment>[
          for (var i = 0; i < xs.length; i++)
            if (xs[i].isFinite && resolvedList[i] != null)
              _TimelineSegment(
                start: xs[i] - half,
                end: xs[i] + half,
                color: resolvedList[i]!.color,
                text: resolvedList[i]!.text,
                legendIndex: resolvedList[i]!.legendIndex,
              ),
        ];
      } else {
        segments = _buildMergedSegments(
          xs: xs,
          resolved: resolvedList,
          merge: widget.mergeValues,
          spanNulls: effSpanNulls,
          insertNulls: effInsertNulls,
          endX: endX,
        );
      }

      builtLanes.add(
        _TimelineLane(
          name: spec.name ?? 'Series ${laneIdx + 1}',
          segments: segments,
          fillOpacity: effFillOpacity,
          lineWidth: effLineWidth,
          showInTooltip: !effHide.tooltip,
        ),
      );
    }

    List<(String, Color)> legendList = const <(String, Color)>[];
    (List<Color>, String, String)? gradientRamp;

    if (mappingLegendEntries.isNotEmpty) {
      legendList = mappingLegendEntries;
    } else if (usedSteps != null) {
      legendList = <(String, Color)>[
        for (var i = 0; i < usedSteps.steps.length; i++)
          (_stepLabel(usedSteps, i), usedSteps.steps[i].$2),
      ];
    } else if (anyText) {
      legendList = <(String, Color)>[
        for (var i = 0; i < distinctTexts.length; i++)
          (distinctTexts[i], colors.series(i)),
      ];
    } else if (anyPalette) {
      legendList = <(String, Color)>[
        for (var i = 0; i < builtLanes.length; i++)
          (builtLanes[i].name, colors.series(i)),
      ];
    } else if (usedScheme != null) {
      const samples = 16;
      final stops = <Color>[
        for (var i = 0; i < samples; i++)
          usedScheme.$1.sample(colors, i / (samples - 1)) ?? colors.fallback,
      ];
      gradientRamp = (
        stops,
        BuiChartFormat.trimmed(usedScheme.$2.$1),
        BuiChartFormat.trimmed(usedScheme.$2.$2),
      );
    }

    return _TimelineModel(
      lanes: builtLanes,
      range: fullRange,
      legendItems: legendList,
      gradientRamp: gradientRamp,
    );
  }

  static List<_TimelineSegment> _buildMergedSegments({
    required List<double> xs,
    required List<_ResolvedState?> resolved,
    required bool merge,
    required BuiTimelineNullSpan spanNulls,
    required double insertNulls,
    required double endX,
  }) {
    final segments = <_TimelineSegment>[];
    (int, double)? open;
    double? previousX;

    void closeSegment((int, double) openState, double closeAt) {
      final st = resolved[openState.$1];
      if (st != null && closeAt > openState.$2) {
        segments.add(
          _TimelineSegment(
            start: openState.$2,
            end: closeAt,
            color: st.color,
            text: st.text,
            legendIndex: st.legendIndex,
          ),
        );
      }
    }

    for (var idx = 0; idx < xs.length; idx++) {
      final at = xs[idx];
      if (!at.isFinite) continue;

      if (open != null && previousX != null && (at - previousX) > insertNulls) {
        closeSegment(open, previousX + insertNulls);
        open = null;
      }

      final current = resolved[idx];
      if (current == null) {
        if (open != null) {
          int? nextNonNull;
          for (var later = idx + 1; later < xs.length; later++) {
            if (resolved[later] != null && xs[later].isFinite) {
              nextNonNull = later;
              break;
            }
          }
          final gap = nextNonNull == null
              ? double.infinity
              : (xs[nextNonNull] - (previousX ?? at));
          if (!spanNulls.bridges(gap)) {
            closeSegment(open, at);
            open = null;
          }
        }
      } else {
        final same =
            open != null &&
            merge &&
            resolved[open.$1] != null &&
            resolved[open.$1]!.key == current.key;
        if (!same) {
          if (open != null) {
            closeSegment(open, at);
          }
          open = (idx, at);
        }
        previousX = at;
      }
    }

    if (open != null) {
      closeSegment(open, endX);
    }
    return segments;
  }

  BuiTooltipPayload? _resolveTooltip({
    required Offset localPos,
    required Size canvasSize,
    required Rect plotRect,
    required BuiNumericScale xScale,
    required _TimelineModel model,
    required int pageStart,
    required int pageEnd,
  }) {
    if (!plotRect.contains(localPos) || pageEnd <= pageStart) return null;
    final visibleCount = pageEnd - pageStart;
    final laneHeight = plotRect.height / visibleCount;
    final relLane = ((localPos.dy - plotRect.top) / laneHeight).floor().clamp(
      0,
      visibleCount - 1,
    );
    final laneIndex = pageStart + relLane;
    final fx = plotRect.width > 0.0
        ? ((localPos.dx - plotRect.left) / plotRect.width).clamp(0.0, 1.0)
        : 0.0;
    final hoverX = xScale.invert(fx);

    BuiTooltipRow? rowForLane(_TimelineLane lane, {required bool single}) {
      if (!lane.showInTooltip) return null;
      final seg = lane.segmentAt(
        hoverX,
        hiddenLegend: _controller.hiddenSeries,
      );
      if (seg == null) return null;
      String valStr = seg.text;
      if (single && !widget.sampledCells) {
        final durationStr = widget.xAxis.isTime
            ? BuiChartTime.span(seg.end - seg.start)
            : BuiChartFormat.trimmed(seg.end - seg.start);
        valStr = '${seg.text} ($durationStr)';
      }
      return BuiTooltipRow(color: seg.color, label: lane.name, value: valStr);
    }

    final isMulti = widget.tooltip.mode == BuiTooltipMode.multi;
    final tipRows = <BuiTooltipRow>[];
    double titleAtX = hoverX;

    if (isMulti) {
      for (final lane in model.lanes) {
        final r = rowForLane(lane, single: false);
        if (r != null) tipRows.add(r);
      }
    } else if (laneIndex < model.lanes.length) {
      final lane = model.lanes[laneIndex];
      final seg = lane.segmentAt(
        hoverX,
        hiddenLegend: _controller.hiddenSeries,
      );
      if (seg != null && lane.showInTooltip) {
        if (!widget.sampledCells) {
          titleAtX = seg.start;
        } else {
          titleAtX = (seg.start + seg.end) * 0.5;
        }
        final r = rowForLane(lane, single: true);
        if (r != null) tipRows.add(r);
      }
    }

    if (tipRows.isEmpty) return null;

    if (widget.sampledCells && isMulti) {
      for (final lane in model.lanes) {
        final seg = lane.segmentAt(
          hoverX,
          hiddenLegend: _controller.hiddenSeries,
        );
        if (seg != null) {
          titleAtX = (seg.start + seg.end) * 0.5;
          break;
        }
      }
    }

    return BuiTooltipPayload(
      localAnchor: localPos,
      viewportSize: canvasSize,
      title: widget.xAxis.formatValue(titleAtX),
      rows: tipRows,
      crosshairX: isMulti ? localPos.dx : null,
    );
  }

  Widget _buildGradientLegendBar(
    (List<Color>, String, String) rampData,
    BuiChartTheme chartTheme,
  ) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final style = BuiTypography.style(
      metrics: metrics,
      color: chartTheme.frame.mutedForeground,
      fontSizeOverride: 11.0 * scale * metrics.textScale,
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 4.0 * scale,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(rampData.$2, style: style),
          SizedBox(width: 6.0 * scale),
          SizedBox(
            width: 140.0 * scale,
            height: 8.0 * scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2.0 * scale),
                gradient: LinearGradient(colors: rampData.$1),
              ),
            ),
          ),
          SizedBox(width: 6.0 * scale),
          Text(rampData.$3, style: style),
        ],
      ),
    );
  }

  Widget _buildPager(
    int currentPage,
    int totalPages,
    BuiChartTheme chartTheme,
  ) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final muted = chartTheme.frame.mutedForeground;
    final border = chartTheme.frame.border;

    Widget pageButton({
      required String semanticLabel,
      required BuiChartControlIconName icon,
      required bool disabled,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        enabled: !disabled,
        label: semanticLabel,
        child: Opacity(
          opacity: disabled ? 0.4 : 1.0,
          child: MouseRegion(
            cursor: disabled
                ? SystemMouseCursors.basic
                : SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: disabled ? null : onTap,
              child: Container(
                width: 22.0 * scale,
                height: 22.0 * scale,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: border, width: metrics.px),
                  borderRadius: BorderRadius.circular(4.0 * scale),
                ),
                child: BuiChartControlIcon(
                  name: icon,
                  color: muted,
                  size: 13.0 * scale,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.0 * scale),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          pageButton(
            semanticLabel: 'Previous page',
            icon: BuiChartControlIconName.chevronLeft,
            disabled: currentPage <= 0,
            onTap: () => setState(() => _page = math.max(0, currentPage - 1)),
          ),
          SizedBox(width: 8.0 * scale),
          Text(
            '${currentPage + 1} / $totalPages',
            style: BuiTypography.style(
              metrics: metrics,
              color: muted,
              fontSizeOverride: 11.0 * scale * metrics.textScale,
            ),
          ),
          SizedBox(width: 8.0 * scale),
          pageButton(
            semanticLabel: 'Next page',
            icon: BuiChartControlIconName.chevronRight,
            disabled: currentPage + 1 >= totalPages,
            onTap: () => setState(
              () => _page = math.min(totalPages - 1, currentPage + 1),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final model = _buildTimelineModel(chartTheme.colors);
    if (model.isEmpty) {
      return const BuiChartEmptyState();
    }

    final effPerPage = math.max(1, widget.perPage);
    final totalLanes = model.lanes.length;
    final totalPages = math.max(1, (totalLanes + effPerPage - 1) ~/ effPerPage);
    final currentPage = _page.clamp(0, totalPages - 1);
    final pageStart = currentPage * effPerPage;
    final pageEnd = math.min(totalLanes, pageStart + effPerPage);

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        Widget? legendWidget;
        if (widget.legend.isVisible) {
          if (model.legendItems.isNotEmpty) {
            final entries = <BuiLegendSeriesEntry>[
              for (var i = 0; i < model.legendItems.length; i++)
                BuiLegendSeriesEntry(
                  index: i,
                  name: model.legendItems[i].$1,
                  color: model.legendItems[i].$2,
                  hidden: _controller.isSeriesHidden(i),
                ),
            ];
            legendWidget = BuiChartLegend(
              config: widget.legend,
              entries: entries,
              onToggleSeries: (int idx, {required bool append}) =>
                  _controller.toggleLegendSeries(
                    idx,
                    model.legendItems.length,
                    append: append,
                  ),
            );
          } else if (model.gradientRamp != null) {
            legendWidget = _buildGradientLegendBar(
              model.gradientRamp!,
              chartTheme,
            );
          }
        }

        final canvasColumn = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final width = math.max(
                      1.0,
                      constraints.maxWidth.isFinite
                          ? constraints.maxWidth
                          : 320.0,
                    );
                    final height = math.max(
                      1.0,
                      constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : 200.0,
                    );
                    final canvasSize = Size(width, height);
                    final canvasBounds = Offset.zero & canvasSize;

                    final zoomX = _controller.zoomX;
                    final xScale = BuiNumericScale.exact(
                      kind: widget.xAxis.scale,
                      extent: zoomX ?? model.range,
                      softMin: zoomX == null ? widget.xAxis.softMin : null,
                      softMax: zoomX == null ? widget.xAxis.softMax : null,
                      hardMin: zoomX?.$1 ?? widget.xAxis.min,
                      hardMax: zoomX?.$2 ?? widget.xAxis.max,
                      isTime: widget.xAxis.isTime,
                      utcOffsetMinutes: widget.xAxis.utcOffsetMinutes,
                      reverse: widget.xAxis.reverse,
                    );

                    final visibleNames = <String>[
                      for (var i = pageStart; i < pageEnd; i++)
                        model.lanes[i].name,
                    ];
                    final layout = _TimelineLayout.arrange(
                      canvasBounds: canvasBounds,
                      xScale: xScale,
                      xAxis: widget.xAxis,
                      yAxis: widget.yAxis,
                      visibleNames: visibleNames,
                      metrics: chartTheme.metrics,
                    );

                    Widget surface = CustomPaint(
                      size: canvasSize,
                      painter: _TimelinePainter(
                        layout: layout,
                        model: model,
                        pageStart: pageStart,
                        pageEnd: pageEnd,
                        rowHeight: widget.rowHeight,
                        colWidth: widget.colWidth,
                        showValue: widget.showValue,
                        alignValue: widget.alignValue,
                        xAxis: widget.xAxis,
                        yAxis: widget.yAxis,
                        hoveredPoint: _controller.hoverLocalPosition,
                        hiddenLegend: Set<int>.unmodifiable(
                          _controller.hiddenSeries,
                        ),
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
                            plotRect: layout.plotRect,
                            tooltipConfig: widget.tooltip,
                          ),
                        ),
                      ],
                    );

                    surface = MouseRegion(
                      onHover: (PointerHoverEvent e) {
                        if (_controller.isDragging) return;
                        final tip = _resolveTooltip(
                          localPos: e.localPosition,
                          canvasSize: canvasSize,
                          plotRect: layout.plotRect,
                          xScale: xScale,
                          model: model,
                          pageStart: pageStart,
                          pageEnd: pageEnd,
                        );
                        if (tip == null) {
                          _controller.clearHover();
                        } else {
                          _controller.setHover(
                            localPosition: e.localPosition,
                            tooltip: tip,
                          );
                        }
                      },
                      onExit: (_) => _controller.clearHover(),
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (PointerDownEvent e) {
                          if (e.buttons == kPrimaryMouseButton &&
                              layout.plotRect.contains(e.localPosition)) {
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
                        },
                        onPointerSignal: (PointerSignalEvent signal) {
                          if (signal is PointerScrollEvent) {
                            _controller.handleCartesianWheelZoom(
                              event: signal,
                              plotRect: layout.plotRect,
                              xScale: xScale,
                            );
                          }
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: (DragStartDetails d) {
                            if (!layout.plotRect.contains(d.localPosition)) {
                              return;
                            }
                            final pan =
                                HardwareKeyboard.instance.isShiftPressed &&
                                _controller.isZoomed;
                            _controller.beginDrag(d.localPosition, pan: pan);
                          },
                          onPanUpdate: (DragUpdateDetails d) =>
                              _controller.updateDrag(
                                d.localPosition,
                                plotRect: layout.plotRect,
                                xScale: xScale,
                              ),
                          onPanEnd: (_) => _controller.endCartesianDrag(
                            plotRect: layout.plotRect,
                            xScale: xScale,
                            yScale: xScale,
                            onSelect: widget.onSelect,
                          ),
                          child: surface,
                        ),
                      ),
                    );

                    final semanticMarks = <BuiSemanticMark>[];
                    if (pageEnd > pageStart && (pageEnd - pageStart) <= 32) {
                      final laneH =
                          layout.plotRect.height / (pageEnd - pageStart);
                      for (var i = pageStart; i < pageEnd; i++) {
                        final offset = i - pageStart;
                        final lane = model.lanes[i];
                        final rect = Rect.fromLTWH(
                          layout.plotRect.left,
                          layout.plotRect.top + laneH * offset,
                          layout.plotRect.width,
                          laneH,
                        );
                        final summary = lane.segments.isEmpty
                            ? 'empty'
                            : '${lane.segments.length} state${lane.segments.length == 1 ? '' : 's'}, latest ${lane.segments.last.text}';
                        semanticMarks.add(
                          BuiSemanticMark(
                            bounds: rect,
                            label: lane.name,
                            value: summary,
                          ),
                        );
                      }
                    }

                    return BuiChartSemantics.wrapChart(
                      context: context,
                      chartLabel: widget.semanticLabel,
                      summaryValue:
                          '${model.lanes.length} lane${model.lanes.length == 1 ? '' : 's'}',
                      onResetZoom: _controller.isZoomed
                          ? _controller.resetZoom
                          : null,
                      marks: semanticMarks,
                      child: surface,
                    );
                  },
                ),
              ),
              if (totalPages > 1)
                _buildPager(currentPage, totalPages, chartTheme),
            ],
          ),
        );

        if (legendWidget == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasColumn],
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
              canvasColumn,
              SizedBox(width: legendW, child: legendWidget),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[canvasColumn, legendWidget],
        );
      },
    );
  }
}

@immutable
class _TimelineLayout {
  const _TimelineLayout({
    required this.canvasBounds,
    required this.plotRect,
    required this.xScale,
    required this.xLabels,
    required this.visibleNames,
  });

  factory _TimelineLayout.arrange({
    required Rect canvasBounds,
    required BuiNumericScale xScale,
    required BuiAxisConfig xAxis,
    required BuiAxisConfig yAxis,
    required List<String> visibleNames,
    required BuiMetrics metrics,
  }) {
    final scale = metrics.scale;
    final pad = BuiAxisLabelsLayout.padding * scale;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;

    var nameColWidth = 0.0;
    if (yAxis.isVisible && visibleNames.isNotEmpty) {
      if (yAxis.width != null) {
        nameColWidth = yAxis.width! * scale;
      } else {
        for (final n in visibleNames) {
          final w = BuiTypography.measureWidth(
            n,
            metrics: metrics,
            fontSizeOverride: fontSize,
          );
          if (w > nameColWidth) nameColWidth = w;
        }
        nameColWidth += BuiAxisLabelsLayout.textGap * 3.0 * scale;
      }
    }

    final yOnRight = yAxis.placement == BuiAxisPlacement.right;
    final xOnTop = xAxis.placement == BuiAxisPlacement.top;
    final xGutter = BuiAxisLabelsLayout.horizontalGutterHeight(xAxis, metrics);

    final top = pad + (xOnTop ? xGutter : 0.0);
    final bottom = pad + (!xOnTop ? xGutter : 0.0);
    final left = pad + (!yOnRight ? nameColWidth : 0.0);
    final right = pad + (yOnRight ? nameColWidth : 0.0);

    final plotW = math.max(16.0, canvasBounds.width - left - right);
    final plotH = math.max(16.0, canvasBounds.height - top - bottom);
    final plotRect = Rect.fromLTWH(
      canvasBounds.left + left,
      canvasBounds.top + top,
      plotW,
      plotH,
    );

    final xLabels = BuiAxisLabelsLayout.compute(
      scale: xScale,
      axis: xAxis,
      metrics: metrics,
      lengthPx: plotW,
      spacingPx: BuiAxisLabelsLayout.xTickSpacing,
      toLocalPx: (double f) => left + plotW * f,
    );

    return _TimelineLayout(
      canvasBounds: canvasBounds,
      plotRect: plotRect,
      xScale: xScale,
      xLabels: xLabels,
      visibleNames: visibleNames,
    );
  }

  final Rect canvasBounds;
  final Rect plotRect;
  final BuiNumericScale xScale;
  final BuiAxisLabelsLayout xLabels;
  final List<String> visibleNames;

  double mapX(double domainX) =>
      plotRect.left + plotRect.width * xScale.fraction(domainX);
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter({
    required this.layout,
    required this.model,
    required this.pageStart,
    required this.pageEnd,
    required this.rowHeight,
    required this.colWidth,
    required this.showValue,
    required this.alignValue,
    required this.xAxis,
    required this.yAxis,
    required this.hoveredPoint,
    required this.hiddenLegend,
    required this.chartTheme,
  });

  final _TimelineLayout layout;
  final _TimelineModel model;
  final int pageStart;
  final int pageEnd;
  final double rowHeight;
  final double colWidth;
  final BuiVisibilityMode showValue;
  final BuiStateValueAlign alignValue;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final Offset? hoveredPoint;
  final Set<int> hiddenLegend;
  final BuiChartTheme chartTheme;

  static String? _fitSegmentLabel(
    String label,
    double roomPx,
    BuiVisibilityMode mode,
    BuiMetrics metrics,
    double fontSize,
  ) {
    if (label.isEmpty || roomPx <= 0.0 || mode == BuiVisibilityMode.never) {
      return null;
    }
    final fullWidth = BuiTypography.measureWidth(
      label,
      metrics: metrics,
      fontSizeOverride: fontSize,
    );
    if (fullWidth <= roomPx) return label;
    final runes = label.runes.toList(growable: false);
    final avgChar = fullWidth / math.max(1, runes.length);
    final fits = math.max(0, (roomPx / math.max(1.0, avgChar)).floor() - 1);
    if (fits < 2 && mode == BuiVisibilityMode.auto) return null;
    final prefix = String.fromCharCodes(runes.take(math.max(1, fits)));
    return '$prefix…';
  }

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final px = metrics.px;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
    final textGap = BuiAxisLabelsLayout.textGap * scale;
    final textPad = 4.0 * scale;
    final plot = layout.plotRect;

    // 1. Vertical X gridlines.
    if (xAxis.grid) {
      final gridPaint = Paint()
        ..color = chartTheme.frame.chartGrid
        ..strokeWidth = px;
      for (final tick in layout.xLabels.ticks) {
        final x = (layout.canvasBounds.left + tick.offsetPx).roundToDouble();
        if (x >= plot.left - 0.5 && x <= plot.right + 0.5) {
          canvas.drawLine(
            Offset(x, plot.top),
            Offset(x, plot.bottom),
            gridPaint,
          );
        }
      }
    }

    final visibleCount = math.max(1, pageEnd - pageStart);
    final laneHeight = plot.height / visibleCount;
    final clampedRowH = rowHeight.clamp(0.05, 1.0);
    final clampedColW = colWidth.clamp(0.05, 1.0);

    int? hoveredLaneIndex;
    double? hoveredDomainX;
    if (hoveredPoint != null && plot.contains(hoveredPoint!)) {
      final rel = ((hoveredPoint!.dy - plot.top) / laneHeight).floor().clamp(
        0,
        visibleCount - 1,
      );
      hoveredLaneIndex = pageStart + rel;
      final fx = ((hoveredPoint!.dx - plot.left) / plot.width).clamp(0.0, 1.0);
      hoveredDomainX = layout.xScale.invert(fx);
    }

    // 2. Clipped state blocks & in-block labels.
    canvas
      ..save()
      ..clipRect(plot);

    for (var offset = 0; offset < (pageEnd - pageStart); offset++) {
      final laneIdx = pageStart + offset;
      final lane = model.lanes[laneIdx];
      final laneTop = plot.top + laneHeight * offset;
      final boxH = laneHeight * clampedRowH;
      final top = laneTop + (laneHeight - boxH) * 0.5;
      final stroke = lane.lineWidth * scale;

      for (final seg in lane.segments) {
        if (seg.legendIndex != null && hiddenLegend.contains(seg.legendIndex)) {
          continue;
        }
        final rawLeft = layout.mapX(seg.start);
        final rawRight = layout.mapX(seg.end);
        final inset = (rawRight - rawLeft) * (1.0 - clampedColW) * 0.5;
        final left = rawLeft + inset;
        final right = rawRight - inset;
        if (right < plot.left || left > plot.right) continue;

        final segRect = Rect.fromLTWH(
          left,
          top,
          math.max(1.0, right - left),
          boxH,
        );
        final bg = seg.color.a < 1.0
            ? seg.color
            : seg.color.withValues(alpha: lane.fillOpacity.clamp(0.0, 1.0));

        canvas.drawRect(segRect, Paint()..color = bg);
        if (stroke > 0.0) {
          canvas.drawRect(
            segRect.deflate(stroke * 0.5),
            Paint()
              ..color = seg.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke,
          );
        }

        if (hoveredLaneIndex == laneIdx &&
            hoveredDomainX != null &&
            seg.start <= hoveredDomainX &&
            hoveredDomainX < seg.end) {
          canvas.drawRect(
            segRect.deflate(px * 0.5),
            Paint()
              ..color = chartTheme.frame.foreground
              ..style = PaintingStyle.stroke
              ..strokeWidth = px,
          );
        }

        if (showValue != BuiVisibilityMode.never && boxH >= fontSize) {
          final visLeft = math.max(left, plot.left);
          final visRight = math.min(right, plot.right);
          final room = (visRight - visLeft) - stroke * 2.0 - textPad * 2.0;
          final fitted = _fitSegmentLabel(
            seg.text,
            room,
            showValue,
            metrics,
            fontSize,
          );
          if (fitted != null) {
            final hslLight = HSLColor.fromColor(bg).lightness;
            final ink = (bg.a >= 0.5 && hslLight < 0.58)
                ? const Color(0xFFFFFFFF)
                : chartTheme.frame.foreground;
            final midY = top + (boxH - fontSize * 1.15) * 0.5;
            final (tx, align) = switch (alignValue) {
              BuiStateValueAlign.left => (
                visLeft + stroke + textPad,
                TextAlign.left,
              ),
              BuiStateValueAlign.right => (
                visRight - stroke - textPad,
                TextAlign.right,
              ),
              BuiStateValueAlign.center => (
                (visLeft + visRight) * 0.5,
                TextAlign.center,
              ),
            };
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              fitted,
              Offset(tx, midY),
              metrics: metrics,
              color: ink,
              fontSize: fontSize,
              align: align,
            );
          }
        }
      }
    }

    canvas.restore();

    // 3. Lane names on left/right Y gutter.
    if (yAxis.isVisible) {
      final onRight = yAxis.placement == BuiAxisPlacement.right;
      final anchorX = onRight
          ? plot.right + textGap * 2.0
          : plot.left - textGap * 2.0;
      final align = onRight ? TextAlign.left : TextAlign.right;
      for (var i = 0; i < layout.visibleNames.length; i++) {
        final cy = plot.top + laneHeight * (i + 0.5) - fontSize * 0.6;
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          layout.visibleNames[i],
          Offset(anchorX, cy),
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: align,
        );
      }
    }

    // 4. X axis labels & optional border.
    if (xAxis.isVisible) {
      final pad = BuiAxisLabelsLayout.padding * scale;
      final xOnTop = xAxis.placement == BuiAxisPlacement.top;
      final yTop = xOnTop
          ? plot.top - textGap - fontSize * 1.25
          : plot.bottom + textGap;
      for (final tick in layout.xLabels.ticks) {
        final tx = layout.canvasBounds.left + tick.offsetPx;
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          tick.label,
          Offset(tx, yTop),
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: TextAlign.center,
          clampHorizontalBounds: (
            layout.canvasBounds.left + pad * 0.5,
            layout.canvasBounds.right - pad * 0.5,
          ),
        );
      }
      if (xAxis.label != null && xAxis.label!.isNotEmpty) {
        final titleY = xOnTop
            ? yTop - BuiAxisLabelsLayout.labelHeight * scale
            : yTop +
                  (BuiAxisLabelsLayout.textHeight +
                          BuiAxisLabelsLayout.textGap) *
                      scale;
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          xAxis.label!,
          Offset(plot.center.dx, titleY),
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: TextAlign.center,
          bold: true,
        );
      }
    }

    if (xAxis.border) {
      canvas.drawLine(
        Offset(plot.left, plot.bottom),
        Offset(plot.right, plot.bottom),
        Paint()
          ..color = chartTheme.frame.border
          ..strokeWidth = px,
      );
    }
  }

  @override
  bool shouldRepaint(_TimelinePainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.model != model ||
      oldDelegate.pageStart != pageStart ||
      oldDelegate.pageEnd != pageEnd ||
      oldDelegate.rowHeight != rowHeight ||
      oldDelegate.colWidth != colWidth ||
      oldDelegate.showValue != showValue ||
      oldDelegate.alignValue != alignValue ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.yAxis != yAxis ||
      oldDelegate.hoveredPoint != hoveredPoint ||
      !setEquals(oldDelegate.hiddenLegend, hiddenLegend) ||
      oldDelegate.chartTheme != chartTheme;
}
