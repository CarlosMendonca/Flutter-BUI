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

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Immutable `(x, y)` control point for [BuiCurveMapping].
@immutable
class BuiCurvePoint {
  const BuiCurvePoint({required this.x, required this.y});

  const BuiCurvePoint.xy(this.x, this.y);

  factory BuiCurvePoint.fromOffset(Offset offset) =>
      BuiCurvePoint(x: offset.dx, y: offset.dy);

  final double x;
  final double y;

  Offset toOffset() => Offset(x, y);

  BuiCurvePoint copyWith({double? x, double? y}) =>
      BuiCurvePoint(x: x ?? this.x, y: y ?? this.y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiCurvePoint &&
          (other.x - x).abs() < 1e-9 &&
          (other.y - y).abs() < 1e-9);

  @override
  int get hashCode => Object.hash((x * 1e6).round(), (y * 1e6).round());
}

/// Blender `CurveMapping` editor (`BK_curve_mapping` in `kit_color.c`).
///
/// Uses an exact Fritsch–Carlson monotone cubic Hermite spline ([evaluate]) so
/// curves never overshoot between monotone control points and clamp flat outside
/// the first and last control point.
class BuiCurveMapping extends StatefulWidget {
  const BuiCurveMapping({
    super.key,
    this.channels = const <String>['C', 'R', 'G', 'B'],
    this.channelPoints,
    this.points,
    this.onChannelsChanged,
    this.onPointsChanged,
    this.heightUnits = 8.0,
    this.enabled = true,
  });

  final List<String> channels;
  final Map<int, List<Offset>>? channelPoints;
  final List<Offset>? points;
  final ValueChanged<Map<int, List<Offset>>>? onChannelsChanged;
  final ValueChanged<List<Offset>>? onPointsChanged;
  final double heightUnits;
  final bool enabled;

  static const List<Offset> _defaultLinear = <Offset>[
    Offset(0.0, 0.0),
    Offset(1.0, 1.0),
  ];

  static const List<Color> _channelStrokes = <Color>[
    Color(0xFFE6E6E6),
    Color(0xFFF25959),
    Color(0xFF66D966),
    Color(0xFF738CFF),
  ];

  /// Exact Fritsch–Carlson monotone cubic Hermite spline (`curve_eval` in
  /// `kit_color.c`).
  ///
  /// Guarantees zero overshoot between monotone control points and clamps flat
  /// outside the first and last point.
  static double evaluate(double x, List<Offset> sortedPoints) {
    if (sortedPoints.isEmpty) {
      return x.isFinite ? x.clamp(0.0, 1.0) : 0.0;
    }

    // Ensure sorted order by X even if caller passed unsorted offsets.
    List<Offset> p = sortedPoints;
    for (var i = 1; i < p.length; i++) {
      if (p[i].dx < p[i - 1].dx) {
        p = List<Offset>.of(sortedPoints);
        mergeSort<Offset>(
          p,
          compare: (Offset a, Offset b) => a.dx.compareTo(b.dx),
        );
        break;
      }
    }

    final n = p.length;
    if (!x.isFinite || x <= p[0].dx) {
      return p[0].dy.clamp(0.0, 1.0);
    }
    if (x >= p[n - 1].dx || n < 2) {
      return p[n - 1].dy.clamp(0.0, 1.0);
    }

    if (n == 2) {
      final h = p[1].dx - p[0].dx;
      if (h <= 1e-9) return p[1].dy.clamp(0.0, 1.0);
      final t = ((x - p[0].dx) / h).clamp(0.0, 1.0);
      return (p[0].dy + (p[1].dy - p[0].dy) * t).clamp(0.0, 1.0);
    }

    final dd = List<double>.filled(n - 1, 0.0);
    for (var i = 0; i < n - 1; i++) {
      final dx = p[i + 1].dx - p[i].dx;
      dd[i] = dx <= 1e-9 ? 0.0 : (p[i + 1].dy - p[i].dy) / dx;
    }

    final m = List<double>.filled(n, 0.0);
    m[0] = dd[0];
    m[n - 1] = dd[n - 2];
    for (var i = 1; i < n - 1; i++) {
      if (dd[i - 1] * dd[i] <= 0.0) {
        m[i] = 0.0;
      } else {
        m[i] = 0.5 * (dd[i - 1] + dd[i]);
      }
    }

    // Fritsch–Carlson circle clamp `a^2 + b^2 <= 9`
    for (var i = 0; i < n - 1; i++) {
      final d = dd[i];
      if (d.abs() <= 1e-9) {
        m[i] = 0.0;
        m[i + 1] = 0.0;
      } else {
        final a = m[i] / d;
        final b = m[i + 1] / d;
        final s = a * a + b * b;
        if (s > 9.0) {
          final tau = 3.0 / math.sqrt(s);
          m[i] = tau * a * d;
          m[i + 1] = tau * b * d;
        }
      }
    }

    for (var i = 0; i < n - 1; i++) {
      if (x <= p[i + 1].dx) {
        final h = math.max(1e-9, p[i + 1].dx - p[i].dx);
        final t = ((x - p[i].dx) / h).clamp(0.0, 1.0);
        final t2 = t * t;
        final t3 = t2 * t;
        final y =
            (2.0 * t3 - 3.0 * t2 + 1.0) * p[i].dy +
            (t3 - 2.0 * t2 + t) * h * m[i] +
            (-2.0 * t3 + 3.0 * t2) * p[i + 1].dy +
            (t3 - t2) * h * m[i + 1];
        return y.clamp(0.0, 1.0);
      }
    }
    return p[n - 1].dy.clamp(0.0, 1.0);
  }

  @override
  State<BuiCurveMapping> createState() => _BuiCurveMappingState();
}

class _BuiCurveMappingState extends State<BuiCurveMapping> {
  int _activeChannel = 0;
  int _selectedPoint = -1;
  bool _draggingPoint = false;
  int? _dragActiveChannel;
  List<Offset>? _dragActivePoints;
  Map<int, List<Offset>>? _dragBeforeMap;
  final Object _coalesceKey = Object();
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiCurveMapping');

  bool get _isSingleCurveMode =>
      widget.points != null && widget.channelPoints == null;

  int get _effectiveChannelCount =>
      _isSingleCurveMode ? 1 : math.max(1, widget.channels.length);

  List<Offset> _pointsForChannel(int ch) {
    if (_draggingPoint &&
        _dragActiveChannel == ch &&
        _dragActivePoints != null) {
      return _sortedCopy(_dragActivePoints!);
    }
    if (_isSingleCurveMode) {
      return _sortedCopy(widget.points ?? BuiCurveMapping._defaultLinear);
    }
    final fromMap = widget.channelPoints?[ch];
    return _sortedCopy(fromMap ?? BuiCurveMapping._defaultLinear);
  }

  Map<int, List<Offset>> _snapshotAllChannels() {
    final count = _effectiveChannelCount;
    final out = <int, List<Offset>>{};
    for (var c = 0; c < count; c++) {
      out[c] = _pointsForChannel(c);
    }
    return out;
  }

  static List<Offset> _sortedCopy(List<Offset> pts) {
    if (pts.isEmpty) {
      return List<Offset>.of(BuiCurveMapping._defaultLinear);
    }
    final copy = <Offset>[
      for (final p in pts)
        Offset(
          p.dx.isFinite ? p.dx.clamp(0.0, 1.0) : 0.0,
          p.dy.isFinite ? p.dy.clamp(0.0, 1.0) : 0.0,
        ),
    ];
    mergeSort<Offset>(
      copy,
      compare: (Offset a, Offset b) => a.dx.compareTo(b.dx),
    );
    return copy;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _emitChannelPoints(
    int channel,
    List<Offset> nextChannelPts, {
    required String undoLabel,
    bool recordUndo = true,
    Map<int, List<Offset>>? undoBefore,
  }) {
    final sorted = _sortedCopy(nextChannelPts);
    final beforeMap = undoBefore ?? _snapshotAllChannels();
    final afterMap = Map<int, List<Offset>>.of(beforeMap)..[channel] = sorted;

    if (recordUndo) {
      BuiScope.read(context).undoStack.recordChange<_CurveMapSnapshot>(
        label: undoLabel,
        before: _CurveMapSnapshot(beforeMap),
        after: _CurveMapSnapshot(afterMap),
        coalesceKey: _coalesceKey,
        apply: (_CurveMapSnapshot snap) {
          if (mounted) {
            setState(() => _selectedPoint = -1);
          }
          if (channel == 0 || _isSingleCurveMode) {
            widget.onPointsChanged?.call(
              snap.channels[channel] ?? BuiCurveMapping._defaultLinear,
            );
          }
          widget.onChannelsChanged?.call(snap.channels);
        },
      );
    }

    widget.onPointsChanged?.call(sorted);
    widget.onChannelsChanged?.call(afterMap);
  }

  bool _canDeleteSelected(List<Offset> pts) =>
      widget.enabled &&
      pts.length > 2 &&
      _selectedPoint > 0 &&
      _selectedPoint < pts.length - 1;

  void _deleteSelectedPoint() {
    final ch = _activeChannel.clamp(0, _effectiveChannelCount - 1);
    final pts = _pointsForChannel(ch);
    if (!_canDeleteSelected(pts)) return;
    final next = List<Offset>.of(pts)..removeAt(_selectedPoint);
    setState(() => _selectedPoint = -1);
    _emitChannelPoints(ch, next, undoLabel: 'Delete Curve Point');
  }

  void _resetCurrentCurve() {
    if (!widget.enabled) return;
    final ch = _activeChannel.clamp(0, _effectiveChannelCount - 1);
    setState(() => _selectedPoint = -1);
    _emitChannelPoints(
      ch,
      BuiCurveMapping._defaultLinear,
      undoLabel: 'Reset Curve',
    );
  }

  Offset _canvasToUnit(Offset localPos, Size canvasSize, {required bool snap}) {
    var fx = (localPos.dx / math.max(1.0, canvasSize.width)).clamp(0.0, 1.0);
    var fy = (1.0 - (localPos.dy / math.max(1.0, canvasSize.height))).clamp(
      0.0,
      1.0,
    );
    if (snap) {
      fx = (fx * 8.0).round() / 8.0;
      fy = (fy * 8.0).round() / 8.0;
    }
    return Offset(fx, fy);
  }

  Offset _unitToCanvas(Offset pt, Size canvasSize) =>
      Offset(pt.dx * canvasSize.width, (1.0 - pt.dy) * canvasSize.height);

  int _findNearestPoint(
    Offset localPos,
    List<Offset> pts,
    Size canvasSize,
    BuiMetrics metrics,
  ) {
    var bestIdx = -1;
    var bestDist = 0.55 * metrics.unit;
    for (var i = 0; i < pts.length; i++) {
      final px = _unitToCanvas(pts[i], canvasSize);
      final d = (px - localPos).distance;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final unit = metrics.unitDouble;
    final scale = metrics.scale;

    final chCount = _effectiveChannelCount;
    final ch = _activeChannel.clamp(0, chCount - 1);
    final activePts = _pointsForChannel(ch);
    final canDelete = _canDeleteSelected(activePts);
    final canvasH = math.max(
      3.0 * unit,
      (widget.heightUnits * unit).roundToDouble(),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Curve Mapping',
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (!widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.delete ||
              ev.logicalKey == LogicalKeyboardKey.keyX) {
            if (_canDeleteSelected(_pointsForChannel(ch))) {
              _deleteSelectedPoint();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Top bar: joined channel selector (`C`, `R`, `G`, `B`) + Reset + Delete
            SizedBox(
              height: unit,
              child: Row(
                children: <Widget>[
                  if (widget.channels.isNotEmpty && !_isSingleCurveMode)
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          for (var i = 0; i < widget.channels.length; i++)
                            Expanded(
                              child: _BuiCurveRadioTab(
                                label: widget.channels[i],
                                selected: ch == i,
                                enabled: widget.enabled,
                                corners: BuiCorners.forHorizontalSegment(
                                  i,
                                  widget.channels.length,
                                ),
                                onTap: () {
                                  setState(() {
                                    _activeChannel = i;
                                    _selectedPoint = -1;
                                  });
                                },
                              ),
                            ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  SizedBox(width: metrics.spaceX),
                  _BuiCurveIconButton(
                    icon: BuiIcons.loopBack,
                    semanticLabel: 'Reset curve',
                    enabled: widget.enabled,
                    corners: BuiCorners.left,
                    onTap: _resetCurrentCurve,
                  ),
                  _BuiCurveIconButton(
                    icon: BuiIcons.x,
                    semanticLabel: 'Delete curve point',
                    enabled: canDelete,
                    corners: BuiCorners.right,
                    onTap: _deleteSelectedPoint,
                  ),
                ],
              ),
            ),
            SizedBox(height: 4.0 * scale),

            // Curve Canvas
            SizedBox(
              height: canvasH,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final canvasW = math.max(1.0, constraints.maxWidth);
                  final canvasSize = Size(canvasW, canvasH);

                  return Semantics(
                    label: 'Curve graph (${activePts.length} control points)',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanDown: widget.enabled
                          ? (DragDownDetails d) {
                              _focusNode.requestFocus();
                              final pts = _pointsForChannel(ch);
                              final near = _findNearestPoint(
                                d.localPosition,
                                pts,
                                canvasSize,
                                metrics,
                              );
                              _dragBeforeMap = _snapshotAllChannels();
                              if (near >= 0) {
                                setState(() {
                                  _selectedPoint = near;
                                  _draggingPoint = true;
                                });
                                return;
                              }
                              // Insert point on empty curve / canvas click (up to 64 pts)
                              if (pts.length < 64) {
                                final hw = HardwareKeyboard.instance;
                                final snap =
                                    hw.isControlPressed || hw.isMetaPressed;
                                final unitPt = _canvasToUnit(
                                  d.localPosition,
                                  canvasSize,
                                  snap: snap,
                                );
                                final next = _sortedCopy(<Offset>[
                                  ...pts,
                                  unitPt,
                                ]);
                                final insertedIdx = next.indexOf(unitPt);
                                setState(() {
                                  _selectedPoint = insertedIdx >= 0
                                      ? insertedIdx
                                      : 0;
                                  _draggingPoint = true;
                                  _dragActiveChannel = ch;
                                  _dragActivePoints = next;
                                });
                                _emitChannelPoints(
                                  ch,
                                  next,
                                  undoLabel: 'Insert Curve Point',
                                  recordUndo: false,
                                );
                              }
                            }
                          : null,
                      onPanUpdate: widget.enabled
                          ? (DragUpdateDetails d) {
                              if (!_draggingPoint || _selectedPoint < 0) {
                                return;
                              }
                              final pts = _pointsForChannel(ch);
                              if (_selectedPoint >= pts.length) return;
                              final hw = HardwareKeyboard.instance;
                              final snap =
                                  hw.isControlPressed || hw.isMetaPressed;
                              final moved = _canvasToUnit(
                                d.localPosition,
                                canvasSize,
                                snap: snap,
                              );
                              final updated = List<Offset>.of(pts)
                                ..[_selectedPoint] = moved;
                              final sorted = _sortedCopy(updated);
                              final newIdx = sorted.indexOf(moved);
                              setState(() {
                                if (newIdx >= 0) _selectedPoint = newIdx;
                                _dragActiveChannel = ch;
                                _dragActivePoints = sorted;
                              });
                              _emitChannelPoints(
                                ch,
                                sorted,
                                undoLabel: 'Move Curve Point',
                                recordUndo: false,
                              );
                            }
                          : null,
                      onPanEnd: widget.enabled
                          ? (_) {
                              final finalPts = _pointsForChannel(ch);
                              final before = _dragBeforeMap;
                              _dragBeforeMap = null;
                              _draggingPoint = false;
                              _dragActiveChannel = null;
                              _dragActivePoints = null;
                              if (before != null) {
                                _emitChannelPoints(
                                  ch,
                                  finalPts,
                                  undoLabel: 'Edit Curve',
                                  recordUndo: true,
                                  undoBefore: before,
                                );
                              }
                            }
                          : null,
                      onPanCancel: widget.enabled
                          ? () {
                              final finalPts = _pointsForChannel(ch);
                              final before = _dragBeforeMap;
                              _dragBeforeMap = null;
                              _draggingPoint = false;
                              _dragActiveChannel = null;
                              _dragActivePoints = null;
                              if (before != null) {
                                _emitChannelPoints(
                                  ch,
                                  finalPts,
                                  undoLabel: 'Edit Curve',
                                  recordUndo: true,
                                  undoBefore: before,
                                );
                              }
                            }
                          : null,
                      child: CustomPaint(
                        size: canvasSize,
                        painter: _BuiCurveCanvasPainter(
                          allChannels: _snapshotAllChannels(),
                          activeChannel: ch,
                          selectedPoint: _selectedPoint,
                          channelLabels: widget.channels,
                          enabled: widget.enabled,
                          theme: theme,
                          metrics: metrics,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurveMapSnapshot {
  const _CurveMapSnapshot(this.channels);
  final Map<int, List<Offset>> channels;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! _CurveMapSnapshot ||
        other.channels.length != channels.length) {
      return false;
    }
    for (final entry in channels.entries) {
      final b = other.channels[entry.key];
      if (b == null || b.length != entry.value.length) return false;
      for (var i = 0; i < b.length; i++) {
        if ((b[i].dx - entry.value[i].dx).abs() > 1e-7 ||
            (b[i].dy - entry.value[i].dy).abs() > 1e-7) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  int get hashCode => channels.length;
}

class _BuiCurveRadioTab extends StatefulWidget {
  const _BuiCurveRadioTab({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.corners,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final int corners;
  final VoidCallback onTap;

  @override
  State<_BuiCurveRadioTab> createState() => _BuiCurveRadioTabState();
}

class _BuiCurveRadioTabState extends State<_BuiCurveRadioTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    var state = widget.selected ? BuiWidgetState.selected : BuiWidgetState.none;
    if (!widget.enabled) {
      state |= BuiWidgetState.disabled;
    } else if (_hovered) {
      state |= BuiWidgetState.hovered;
    }

    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: widget.enabled,
      label: 'Channel ${widget.label}',
      onTap: widget.enabled ? widget.onTap : null,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: CustomPaint(
            painter: _BuiCurveBtnPainter(
              text: widget.label,
              state: state,
              corners: widget.corners,
              isRadio: true,
              enabled: widget.enabled,
              theme: theme,
              metrics: metrics,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _BuiCurveIconButton extends StatefulWidget {
  const _BuiCurveIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.corners,
    required this.onTap,
  });

  final Object icon;
  final String semanticLabel;
  final bool enabled;
  final int corners;
  final VoidCallback onTap;

  @override
  State<_BuiCurveIconButton> createState() => _BuiCurveIconButtonState();
}

class _BuiCurveIconButtonState extends State<_BuiCurveIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    var state = BuiWidgetState.none;
    if (!widget.enabled) {
      state |= BuiWidgetState.disabled;
    } else if (_hovered) {
      state |= BuiWidgetState.hovered;
    }

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      onTap: widget.enabled ? widget.onTap : null,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          child: SizedBox(
            width: metrics.unitDouble,
            height: metrics.unitDouble,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _BuiCurveBtnPainter(
                    icon: widget.icon,
                    state: state,
                    corners: widget.corners,
                    isRadio: false,
                    enabled: widget.enabled,
                    theme: theme,
                    metrics: metrics,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiCurveBtnPainter extends CustomPainter {
  const _BuiCurveBtnPainter({
    this.text,
    this.icon,
    required this.state,
    required this.corners,
    required this.isRadio,
    required this.enabled,
    required this.theme,
    required this.metrics,
  });

  final String? text;
  final Object? icon;
  final int state;
  final int corners;
  final bool isRadio;
  final bool enabled;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: isRadio ? theme.radio : theme.tool,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );
    final iconData = resolveBuiIcon(icon);
    if (iconData != null) {
      BuiIconPainter.paint(
        canvas,
        icon: iconData,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        opacity: enabled ? 1.0 : 0.45,
      );
    } else if (text != null && text!.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        text!,
        rect,
        metrics: metrics,
        color: resolved.text,
        align: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiCurveBtnPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiCurveCanvasPainter extends CustomPainter {
  const _BuiCurveCanvasPainter({
    required this.allChannels,
    required this.activeChannel,
    required this.selectedPoint,
    required this.channelLabels,
    required this.enabled,
    required this.theme,
    required this.metrics,
  });

  final Map<int, List<Offset>> allChannels;
  final int activeChannel;
  final int selectedPoint;
  final List<String> channelLabels;
  final bool enabled;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  static const int _steps = 128;

  Color _channelColor(int ch) {
    if (ch < channelLabels.length) {
      switch (channelLabels[ch].toUpperCase()) {
        case 'R':
          return BuiCurveMapping._channelStrokes[1];
        case 'G':
          return BuiCurveMapping._channelStrokes[2];
        case 'B':
          return BuiCurveMapping._channelStrokes[3];
      }
    }
    return theme.curve.innerSelected;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final wcol = theme.curve;
    final rad = wcol.roundness * metrics.unit;
    final rrect = BuiCorners.toRRect(rect, BuiCorners.all, rad);

    canvas.drawRRect(rrect, Paint()..color = wcol.inner);

    canvas.save();
    canvas.clipRRect(rrect.deflate(metrics.px));

    // 1. 4x4 interior grid lines + diagonal (0,0)->(1,1) reference line
    final gridPaint = Paint()
      ..color = wcol.outlineSelected.withValues(alpha: 64.0 / 255.0)
      ..strokeWidth = metrics.px;
    for (var k = 1; k < 4; k++) {
      final x = (size.width * k / 4.0).roundToDouble();
      final y = (size.height * k / 4.0).roundToDouble();
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, 0),
      Paint()
        ..color = wcol.outlineSelected.withValues(alpha: 0.28)
        ..strokeWidth = metrics.px,
    );

    // 2. Inactive channels dimmed in background
    for (final entry in allChannels.entries) {
      if (entry.key == activeChannel) continue;
      final path = _buildSplinePath(entry.value, size);
      canvas.drawPath(
        path,
        Paint()
          ..color = _channelColor(entry.key).withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, 1.2 * metrics.scale),
      );
    }

    // 3. Active channel filled area + smooth stroke
    final activePts =
        allChannels[activeChannel] ?? BuiCurveMapping._defaultLinear;
    final activePath = _buildSplinePath(activePts, size);
    final fillPath = Path.from(activePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = wcol.item);

    final strokeCol = allChannels.length > 1
        ? _channelColor(activeChannel)
        : wcol.innerSelected;
    canvas.drawPath(
      activePath,
      Paint()
        ..color = enabled ? strokeCol : strokeCol.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, 1.5 * metrics.scale)
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. Control point handles
    final basePtR = math.max(metrics.px * 1.5, 3.2 * metrics.scale);
    for (var i = 0; i < activePts.length; i++) {
      final p = activePts[i];
      final center = Offset(p.dx * size.width, (1.0 - p.dy) * size.height);
      final isSel = i == selectedPoint;
      final r = isSel ? basePtR * 1.38 : basePtR;
      canvas.drawCircle(
        center,
        r + metrics.px,
        Paint()..color = const Color(0xAA000000),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = (isSel ? wcol.textSelected : wcol.text).withValues(
            alpha: enabled ? 1.0 : 0.5,
          ),
      );
    }

    canvas.restore();

    // Crisp outer border
    canvas.drawRRect(
      rrect.deflate(metrics.px * 0.5),
      Paint()
        ..color = wcol.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );
  }

  Path _buildSplinePath(List<Offset> pts, Size size) {
    final path = Path();
    for (var i = 0; i <= _steps; i++) {
      final x = i / _steps;
      final y = BuiCurveMapping.evaluate(x, pts);
      final px = x * size.width;
      final py = (1.0 - y) * size.height;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_BuiCurveCanvasPainter oldDelegate) =>
      oldDelegate.allChannels != allChannels ||
      oldDelegate.activeChannel != activeChannel ||
      oldDelegate.selectedPoint != selectedPoint ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
