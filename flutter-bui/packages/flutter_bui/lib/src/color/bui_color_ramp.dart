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

import 'package:collection/collection.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../menus/bui_menu_button.dart';
import '../menus/bui_menu_item.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';
import 'bui_color_math.dart';
import 'bui_color_swatch.dart';

/// Interpolation curve modes for [BuiColorRamp] (`BK_RAMP_*` in `kit_color.c`).
enum BuiRampInterpolation {
  linear,
  ease,
  bSpline,
  constant;

  String get displayName => switch (this) {
    BuiRampInterpolation.linear => 'Linear',
    BuiRampInterpolation.ease => 'Ease',
    BuiRampInterpolation.bSpline => 'B-Spline',
    BuiRampInterpolation.constant => 'Constant',
  };
}

/// One color stop `(position, color)` on a [BuiColorRamp].
@immutable
class BuiColorStop {
  const BuiColorStop({required this.position, required this.color});

  const BuiColorStop.pos(this.position, this.color);

  final double position;
  final Color color;

  BuiColorStop copyWith({double? position, Color? color}) => BuiColorStop(
    position: position ?? this.position,
    color: color ?? this.color,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiColorStop &&
          (other.position - position).abs() < 1e-9 &&
          other.color == color);

  @override
  int get hashCode => Object.hash((position * 1e6).round(), color);
}

/// Multi-stop Blender ColorRamp editor (`BK_color_ramp` in `kit_color.c`).
class BuiColorRamp extends StatefulWidget {
  const BuiColorRamp({
    super.key,
    required this.stops,
    this.onChanged,
    this.onStopsChanged,
    this.interpolation = BuiRampInterpolation.linear,
    this.onInterpolationChanged,
    this.alpha = true,
    this.enabled = true,
  });

  final List<BuiColorStop> stops;
  final ValueChanged<List<BuiColorStop>>? onChanged;
  final ValueChanged<List<BuiColorStop>>? onStopsChanged;
  final BuiRampInterpolation interpolation;
  final ValueChanged<BuiRampInterpolation>? onInterpolationChanged;
  final bool alpha;
  final bool enabled;

  /// Exact port of `BK_ramp_evaluate` (`kit_color.c`).
  ///
  /// Evaluates [stops] at normalized position [t] (`0.0..1.0`) using
  /// [interpolation] (`constant` step, `linear` lerp, `ease` `3t^2 - 2t^3`, or
  /// `bSpline` cubic B-spline weights).
  static Color evaluate(
    double t,
    List<BuiColorStop> stops, [
    BuiRampInterpolation interpolation = BuiRampInterpolation.linear,
  ]) {
    if (stops.isEmpty) return const Color(0xFF000000);
    if (stops.length == 1) return stops.first.color;

    final sorted = List<BuiColorStop>.of(stops);
    mergeSort<BuiColorStop>(
      sorted,
      compare: (BuiColorStop a, BuiColorStop b) =>
          a.position.compareTo(b.position),
    );

    final ct = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
    final n = sorted.length;

    if (ct <= sorted.first.position) {
      return sorted.first.color;
    }
    if (ct >= sorted.last.position) {
      return sorted.last.color;
    }

    var seg = 0;
    for (var i = 0; i < n - 1; i++) {
      if (ct >= sorted[i].position) {
        seg = i;
      } else {
        break;
      }
    }

    final left = sorted[seg];
    final right = sorted[seg + 1];

    if (interpolation == BuiRampInterpolation.constant) {
      return left.color;
    }

    final span = right.position - left.position;
    if (span <= 1e-7) {
      return right.color;
    }
    final u = ((ct - left.position) / span).clamp(0.0, 1.0);

    switch (interpolation) {
      case BuiRampInterpolation.constant:
        return left.color;
      case BuiRampInterpolation.linear:
        return _lerpRgba(left.color, right.color, u);
      case BuiRampInterpolation.ease:
        final w = u * u * (3.0 - 2.0 * u);
        return _lerpRgba(left.color, right.color, w);
      case BuiRampInterpolation.bSpline:
        final c0 = sorted[math.max(0, seg - 1)].color;
        final c1 = left.color;
        final c2 = right.color;
        final c3 = sorted[math.min(n - 1, seg + 2)].color;
        final u2 = u * u;
        final u3 = u2 * u;
        final w0 = (-u3 + 3.0 * u2 - 3.0 * u + 1.0) / 6.0;
        final w1 = (3.0 * u3 - 6.0 * u2 + 4.0) / 6.0;
        final w2 = (-3.0 * u3 + 3.0 * u2 + 3.0 * u + 1.0) / 6.0;
        final w3 = u3 / 6.0;
        return BuiColorMath.fromRgbaFloats(
          c0.r * w0 + c1.r * w1 + c2.r * w2 + c3.r * w3,
          c0.g * w0 + c1.g * w1 + c2.g * w2 + c3.g * w3,
          c0.b * w0 + c1.b * w1 + c2.b * w2 + c3.b * w3,
          c0.a * w0 + c1.a * w1 + c2.a * w2 + c3.a * w3,
        );
    }
  }

  static Color _lerpRgba(Color a, Color b, double t) =>
      BuiColorMath.fromRgbaFloats(
        a.r + (b.r - a.r) * t,
        a.g + (b.g - a.g) * t,
        a.b + (b.b - a.b) * t,
        a.a + (b.a - a.a) * t,
      );

  @override
  State<BuiColorRamp> createState() => _BuiColorRampState();
}

class _BuiColorRampState extends State<BuiColorRamp> {
  int _activeIndex = 0;
  List<BuiColorStop>? _dragStartStops;
  final Object _coalesceKey = Object();

  bool _editingPos = false;
  late final TextEditingController _posController;
  late final FocusNode _posFocusNode;
  final FocusNode _rampFocusNode = FocusNode(debugLabel: 'BuiColorRamp');

  List<BuiColorStop> get _sortedStops {
    if (widget.stops.isEmpty) {
      return const <BuiColorStop>[
        BuiColorStop(position: 0.0, color: Color(0xFF000000)),
      ];
    }
    final copy = List<BuiColorStop>.of(widget.stops);
    mergeSort<BuiColorStop>(
      copy,
      compare: (BuiColorStop a, BuiColorStop b) =>
          a.position.compareTo(b.position),
    );
    return copy;
  }

  BuiScopeController? _scope;

  @override
  void initState() {
    super.initState();
    _posController = TextEditingController();
    _posFocusNode = FocusNode(debugLabel: 'BuiColorRampPos');
    _posFocusNode.addListener(() {
      if (!_posFocusNode.hasFocus && _editingPos) {
        _commitPosEdit(apply: true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void dispose() {
    if (_editingPos) {
      _scope?.endInlineEdit();
    }
    _posFocusNode.dispose();
    _posController.dispose();
    _rampFocusNode.dispose();
    super.dispose();
  }

  void _emitStopsLive(List<BuiColorStop> next) {
    final sorted = List<BuiColorStop>.of(next);
    mergeSort<BuiColorStop>(
      sorted,
      compare: (BuiColorStop a, BuiColorStop b) =>
          a.position.compareTo(b.position),
    );
    widget.onChanged?.call(sorted);
    widget.onStopsChanged?.call(sorted);
  }

  void _commitStopsWithUndo(
    List<BuiColorStop> next, {
    required String label,
    BuiColorStop? focusStop,
    List<BuiColorStop>? undoBefore,
  }) {
    final before = List<BuiColorStop>.of(undoBefore ?? _sortedStops);
    final sorted = List<BuiColorStop>.of(next);
    mergeSort<BuiColorStop>(
      sorted,
      compare: (BuiColorStop a, BuiColorStop b) =>
          a.position.compareTo(b.position),
    );

    int nextActive = _activeIndex.clamp(0, math.max(0, sorted.length - 1));
    if (focusStop != null) {
      final idx = sorted.indexOf(focusStop);
      if (idx >= 0) nextActive = idx;
    }

    setState(() => _activeIndex = nextActive);
    BuiScope.read(context).undoStack.recordChange<_StopsSnapshot>(
      label: label,
      before: _StopsSnapshot(before),
      after: _StopsSnapshot(sorted),
      coalesceKey: _coalesceKey,
      apply: (_StopsSnapshot snap) {
        if (mounted) {
          setState(() {
            _activeIndex = _activeIndex.clamp(
              0,
              math.max(0, snap.stops.length - 1),
            );
          });
        }
        widget.onChanged?.call(snap.stops);
        widget.onStopsChanged?.call(snap.stops);
      },
    );
    widget.onChanged?.call(sorted);
    widget.onStopsChanged?.call(sorted);
  }

  void _addStopAtMidpoint() {
    if (!widget.enabled) return;
    final stops = _sortedStops;
    final ai = _activeIndex.clamp(0, stops.length - 1);
    double newPos;
    if (stops.length == 1) {
      newPos = stops[0].position < 0.5 ? 0.5 : 0.25;
    } else if (ai + 1 < stops.length) {
      newPos = (stops[ai].position + stops[ai + 1].position) * 0.5;
    } else {
      newPos = (stops[ai - 1].position + stops[ai].position) * 0.5;
    }
    newPos = newPos.clamp(0.0, 1.0);
    final sampled = BuiColorRamp.evaluate(newPos, stops, widget.interpolation);
    final added = BuiColorStop(position: newPos, color: sampled);
    _commitStopsWithUndo(
      <BuiColorStop>[...stops, added],
      label: 'Add Color Stop',
      focusStop: added,
    );
  }

  void _insertStopAtPosition(double t) {
    if (!widget.enabled) return;
    final stops = _sortedStops;
    final ct = t.clamp(0.0, 1.0);
    final sampled = BuiColorRamp.evaluate(ct, stops, widget.interpolation);
    final added = BuiColorStop(position: ct, color: sampled);
    _commitStopsWithUndo(
      <BuiColorStop>[...stops, added],
      label: 'Insert Color Stop',
      focusStop: added,
    );
  }

  void _removeActiveStop() {
    if (!widget.enabled) return;
    final stops = _sortedStops;
    if (stops.length <= 1) return;
    final ai = _activeIndex.clamp(0, stops.length - 1);
    final next = List<BuiColorStop>.of(stops)..removeAt(ai);
    setState(() => _activeIndex = math.min(ai, next.length - 1));
    _commitStopsWithUndo(next, label: 'Delete Color Stop');
  }

  void _flipStops() {
    if (!widget.enabled) return;
    final stops = _sortedStops;
    final flipped = <BuiColorStop>[
      for (final s in stops.reversed)
        BuiColorStop(
          position: (1.0 - s.position).clamp(0.0, 1.0),
          color: s.color,
        ),
    ];
    setState(() {
      _activeIndex = (stops.length - 1 - _activeIndex).clamp(
        0,
        stops.length - 1,
      );
    });
    _commitStopsWithUndo(flipped, label: 'Flip Color Ramp');
  }

  // ---------------------------------------------------------------------------
  // Position Inline Edit
  // ---------------------------------------------------------------------------

  void _beginPosEdit(double currentPos) {
    if (!widget.enabled || _editingPos) return;
    _posController.text = BuiFloatPrecision.formatForEdit(
      currentPos,
      precision: 3,
    );
    _posController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _posController.text.length,
    );
    BuiScope.read(context).beginInlineEdit();
    setState(() => _editingPos = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingPos) {
        _posFocusNode.requestFocus();
      }
    });
  }

  void _commitPosEdit({required bool apply}) {
    if (!_editingPos) return;
    BuiScope.read(context).endInlineEdit();
    final raw = _posController.text;
    setState(() => _editingPos = false);
    if (!apply) return;
    final stops = _sortedStops;
    final ai = _activeIndex.clamp(0, stops.length - 1);
    final val = BuiExprEvaluator.tryEvaluate(
      raw,
      parameters: <String, double>{'x': stops[ai].position},
    );
    if (val != null) {
      final updated = stops[ai].copyWith(position: val.clamp(0.0, 1.0));
      final next = List<BuiColorStop>.of(stops)..[ai] = updated;
      _commitStopsWithUndo(next, label: 'Move Color Stop', focusStop: updated);
    }
  }

  int _hitTestStopHandle(Offset localPos, double width, BuiMetrics metrics) {
    final stops = _sortedStops;
    final hitRadius = 8.0 * metrics.scale;
    var bestIdx = -1;
    var bestDist = hitRadius;
    // Prefer currently active stop on exact ties.
    for (var i = 0; i < stops.length; i++) {
      final sx = stops[i].position * width;
      final d = (localPos.dx - sx).abs();
      if (d <= bestDist) {
        if (d < bestDist || i == _activeIndex) {
          bestDist = d;
          bestIdx = i;
        }
      }
    }
    return bestIdx;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final unit = metrics.unitDouble;
    final stops = _sortedStops;
    final activeIdx = _activeIndex.clamp(0, stops.length - 1);
    final activeStop = stops[activeIdx];

    final customActions = <CustomSemanticsAction, VoidCallback>{
      if (widget.enabled)
        const CustomSemanticsAction(label: 'Add color stop'):
            _addStopAtMidpoint,
      if (widget.enabled && stops.length > 1)
        const CustomSemanticsAction(label: 'Delete active stop'):
            _removeActiveStop,
    };

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Color Ramp',
      customSemanticsActions: customActions,
      child: Focus(
        focusNode: _rampFocusNode,
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (!widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (_editingPos ||
              BuiScope.read(context).activeInlineEditorCount > 0) {
            return KeyEventResult.ignored;
          }
          if ((ev.logicalKey == LogicalKeyboardKey.delete ||
                  ev.logicalKey == LogicalKeyboardKey.keyX) &&
              stops.length > 1) {
            _removeActiveStop();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // 1. Top Bar: `[+ | -]`, Flip, Interpolation dropdown
            SizedBox(
              height: unit,
              child: Row(
                children: <Widget>[
                  _BuiRampIconButton(
                    icon: BuiIcons.add,
                    semanticLabel: 'Add color stop',
                    enabled: widget.enabled,
                    corners: BuiCorners.left,
                    onTap: _addStopAtMidpoint,
                  ),
                  _BuiRampIconButton(
                    icon: BuiIcons.remove,
                    semanticLabel: 'Delete active stop',
                    enabled: widget.enabled && stops.length > 1,
                    corners: BuiCorners.right,
                    onTap: _removeActiveStop,
                  ),
                  SizedBox(width: metrics.spaceX),
                  _BuiRampIconButton(
                    icon: BuiIcons.arrowLeftright,
                    semanticLabel: 'Flip color ramp',
                    enabled: widget.enabled && stops.length > 1,
                    corners: BuiCorners.all,
                    onTap: _flipStops,
                  ),
                  SizedBox(width: metrics.spaceX),
                  Expanded(
                    child: BuiMenuButton(
                      text: widget.interpolation.displayName,
                      enabled: widget.enabled,
                      items: <BuiMenuItem>[
                        for (final mode in BuiRampInterpolation.values)
                          BuiMenuItem(
                            label: mode.displayName,
                            onSelected: () =>
                                widget.onInterpolationChanged?.call(mode),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 4.0 * scale),

            // 2. 256-sample Gradient Band + Draggable House Stop Handles
            SizedBox(
              height: (1.55 * unit).roundToDouble(),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bandW = math.max(1.0, constraints.maxWidth);
                  final padH = (5.0 * scale).roundToDouble();
                  final trackW = math.max(1.0, bandW - padH * 2.0);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: widget.enabled
                        ? (TapDownDetails d) {
                            _rampFocusNode.requestFocus();
                            final hw = HardwareKeyboard.instance;
                            final localX = (d.localPosition.dx - padH).clamp(
                              0.0,
                              trackW,
                            );
                            if (hw.isControlPressed || hw.isMetaPressed) {
                              _insertStopAtPosition(localX / trackW);
                              return;
                            }
                            final hit = _hitTestStopHandle(
                              Offset(localX, d.localPosition.dy),
                              trackW,
                              metrics,
                            );
                            if (hit >= 0) {
                              setState(() => _activeIndex = hit);
                            }
                          }
                        : null,
                    onHorizontalDragStart: widget.enabled
                        ? (DragStartDetails d) {
                            _rampFocusNode.requestFocus();
                            final localX = (d.localPosition.dx - padH).clamp(
                              0.0,
                              trackW,
                            );
                            final hit = _hitTestStopHandle(
                              Offset(localX, d.localPosition.dy),
                              trackW,
                              metrics,
                            );
                            if (hit >= 0) {
                              _activeIndex = hit;
                            }
                            _dragStartStops = List<BuiColorStop>.of(
                              _sortedStops,
                            );
                          }
                        : null,
                    onHorizontalDragUpdate: widget.enabled
                        ? (DragUpdateDetails d) {
                            final curStops = _sortedStops;
                            final ai = _activeIndex.clamp(
                              0,
                              curStops.length - 1,
                            );
                            var nextPos = ((d.localPosition.dx - padH) / trackW)
                                .clamp(0.0, 1.0);
                            final hw = HardwareKeyboard.instance;
                            if (hw.isControlPressed || hw.isMetaPressed) {
                              nextPos = (nextPos * 10.0).round() / 10.0;
                            }
                            final moved = curStops[ai].copyWith(
                              position: nextPos,
                            );
                            final updated = List<BuiColorStop>.of(curStops)
                              ..[ai] = moved;
                            mergeSort<BuiColorStop>(
                              updated,
                              compare: (BuiColorStop a, BuiColorStop b) =>
                                  a.position.compareTo(b.position),
                            );
                            final newIdx = updated.indexOf(moved);
                            setState(() {
                              if (newIdx >= 0) _activeIndex = newIdx;
                            });
                            _emitStopsLive(updated);
                          }
                        : null,
                    onHorizontalDragEnd: widget.enabled
                        ? (_) {
                            final start = _dragStartStops;
                            _dragStartStops = null;
                            if (start != null) {
                              _commitStopsWithUndo(
                                _sortedStops,
                                label: 'Move Color Stop',
                                undoBefore: start,
                              );
                            }
                          }
                        : null,
                    child: CustomPaint(
                      size: Size(bandW, (1.55 * unit).roundToDouble()),
                      painter: _BuiColorRampBandPainter(
                        stops: stops,
                        activeIndex: activeIdx,
                        interpolation: widget.interpolation,
                        alpha: widget.alpha,
                        horizPad: padH,
                        theme: theme,
                        metrics: metrics,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 4.0 * scale),

            // 3. Bottom Row: Active stop index + Pos numeric input + ColorSwatch
            SizedBox(
              height: unit,
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    enabled: widget.enabled && stops.length > 1,
                    label: 'Active color stop $activeIdx',
                    onTap: widget.enabled && stops.length > 1
                        ? () => setState(
                            () => _activeIndex =
                                (_activeIndex + 1) % stops.length,
                          )
                        : null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.enabled && stops.length > 1
                          ? () => setState(
                              () => _activeIndex =
                                  (_activeIndex + 1) % stops.length,
                            )
                          : null,
                      child: SizedBox(
                        width: 1.8 * unit,
                        height: unit,
                        child: CustomPaint(
                          painter: _BuiRampPillLabelPainter(
                            text: '$activeIdx',
                            corners: BuiCorners.left,
                            theme: theme,
                            metrics: metrics,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _buildPosField(
                      activeStop,
                      stops,
                      activeIdx,
                      theme,
                      metrics,
                    ),
                  ),
                  SizedBox(width: metrics.spaceX),
                  Expanded(
                    flex: 2,
                    child: BuiColorSwatch(
                      color: activeStop.color,
                      alpha: widget.alpha,
                      enabled: widget.enabled,
                      tooltip: 'Active stop color',
                      onChanged: (Color nextColor) {
                        final cur = _sortedStops;
                        final ai = _activeIndex.clamp(0, cur.length - 1);
                        final updated = cur[ai].copyWith(color: nextColor);
                        final nextList = List<BuiColorStop>.of(cur)
                          ..[ai] = updated;
                        _commitStopsWithUndo(
                          nextList,
                          label: 'Change Stop Color',
                          focusStop: updated,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPosField(
    BuiColorStop activeStop,
    List<BuiColorStop> stops,
    int activeIdx,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final posText =
        'Pos: ${BuiFloatPrecision.formatValue(activeStop.position, precision: 3)}';
    return Semantics(
      textField: _editingPos,
      slider: !_editingPos,
      enabled: widget.enabled,
      label: 'Stop position',
      value: BuiFloatPrecision.formatValue(activeStop.position, precision: 3),
      onTap: widget.enabled ? () => _beginPosEdit(activeStop.position) : null,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final w = math.max(1.0, constraints.maxWidth);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled
                ? () => _beginPosEdit(activeStop.position)
                : null,
            onHorizontalDragStart: widget.enabled && !_editingPos
                ? (_) => _dragStartStops = List<BuiColorStop>.of(_sortedStops)
                : null,
            onHorizontalDragUpdate: widget.enabled && !_editingPos
                ? (DragUpdateDetails d) {
                    final cur = _sortedStops;
                    final ai = _activeIndex.clamp(0, cur.length - 1);
                    final scaleMul = HardwareKeyboard.instance.isShiftPressed
                        ? 0.1
                        : 1.0;
                    var nextPos =
                        (cur[ai].position + (d.delta.dx / w) * scaleMul).clamp(
                          0.0,
                          1.0,
                        );
                    final hw = HardwareKeyboard.instance;
                    if (hw.isControlPressed || hw.isMetaPressed) {
                      nextPos = (nextPos * 10.0).round() / 10.0;
                    }
                    final moved = cur[ai].copyWith(position: nextPos);
                    final updated = List<BuiColorStop>.of(cur)..[ai] = moved;
                    mergeSort<BuiColorStop>(
                      updated,
                      compare: (BuiColorStop a, BuiColorStop b) =>
                          a.position.compareTo(b.position),
                    );
                    final newIdx = updated.indexOf(moved);
                    setState(() {
                      if (newIdx >= 0) _activeIndex = newIdx;
                    });
                    _emitStopsLive(updated);
                  }
                : null,
            onHorizontalDragEnd: widget.enabled && !_editingPos
                ? (_) {
                    final start = _dragStartStops;
                    _dragStartStops = null;
                    if (start != null) {
                      _commitStopsWithUndo(
                        _sortedStops,
                        label: 'Move Color Stop',
                        undoBefore: start,
                      );
                    }
                  }
                : null,
            child: CustomPaint(
              painter: _BuiRampPillLabelPainter(
                text: _editingPos ? '' : posText,
                corners: BuiCorners.right,
                selected: _editingPos,
                theme: theme,
                metrics: metrics,
              ),
              child: _editingPos
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: metrics.numPadX,
                        ),
                        child: Focus(
                          onKeyEvent: (FocusNode node, KeyEvent ev) {
                            if (ev is KeyDownEvent &&
                                ev.logicalKey == LogicalKeyboardKey.escape) {
                              _commitPosEdit(apply: false);
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          },
                          child: EditableText(
                            controller: _posController,
                            focusNode: _posFocusNode,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: theme.num.textSelected,
                            ),
                            cursorColor: theme.cursor,
                            backgroundCursorColor: theme.selection,
                            selectionColor: theme.selection,
                            textAlign: TextAlign.center,
                            onSubmitted: (_) => _commitPosEdit(apply: true),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }
}

class _StopsSnapshot {
  const _StopsSnapshot(this.stops);
  final List<BuiColorStop> stops;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! _StopsSnapshot || other.stops.length != stops.length) {
      return false;
    }
    for (var i = 0; i < stops.length; i++) {
      if (other.stops[i] != stops[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(stops);
}

class _BuiRampIconButton extends StatefulWidget {
  const _BuiRampIconButton({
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
  State<_BuiRampIconButton> createState() => _BuiRampIconButtonState();
}

class _BuiRampIconButtonState extends State<_BuiRampIconButton> {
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
                  painter: _BuiRampIconBtnPainter(
                    icon: widget.icon,
                    state: state,
                    corners: widget.corners,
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

class _BuiRampIconBtnPainter extends CustomPainter {
  const _BuiRampIconBtnPainter({
    required this.icon,
    required this.state,
    required this.corners,
    required this.enabled,
    required this.theme,
    required this.metrics,
  });

  final Object icon;
  final int state;
  final int corners;
  final bool enabled;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.tool,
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
    }
  }

  @override
  bool shouldRepaint(_BuiRampIconBtnPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiRampPillLabelPainter extends CustomPainter {
  const _BuiRampPillLabelPainter({
    required this.text,
    required this.corners,
    required this.theme,
    required this.metrics,
    this.selected = false,
  });

  final String text;
  final int corners;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.num,
      theme: theme,
      metrics: metrics,
      state: selected ? BuiWidgetState.selected : BuiWidgetState.none,
      corners: corners,
    );
    if (text.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        text,
        Rect.fromLTWH(
          metrics.padX,
          0,
          math.max(0.0, size.width - metrics.padX * 2.0),
          size.height,
        ),
        metrics: metrics,
        color: resolved.text,
        align: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiRampPillLabelPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.corners != corners ||
      oldDelegate.selected != selected ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiColorRampBandPainter extends CustomPainter {
  const _BuiColorRampBandPainter({
    required this.stops,
    required this.activeIndex,
    required this.interpolation,
    required this.alpha,
    required this.horizPad,
    required this.theme,
    required this.metrics,
  });

  final List<BuiColorStop> stops;
  final int activeIndex;
  final BuiRampInterpolation interpolation;
  final bool alpha;
  final double horizPad;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  static const int _sampleCount = 256;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = metrics.scale;
    final handleH = (10.0 * scale).roundToDouble();
    final bandRect = Rect.fromLTWH(
      horizPad,
      0,
      math.max(1.0, size.width - horizPad * 2.0),
      math.max(4.0, size.height - handleH * 0.75),
    );
    final bandRRect = RRect.fromRectAndRadius(
      bandRect,
      Radius.circular(2.5 * scale),
    );

    canvas.save();
    canvas.clipRRect(bandRRect);
    if (alpha) {
      BuiWidgetPainter.paintCheckerboard(canvas, bandRect, scale);
    }

    final sampledColors = List<Color>.generate(_sampleCount, (int i) {
      final t = i / (_sampleCount - 1);
      final c = BuiColorRamp.evaluate(t, stops, interpolation);
      return alpha ? c : c.withValues(alpha: 1.0);
    });

    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = ui.Gradient.linear(
          bandRect.centerLeft,
          bandRect.centerRight,
          sampledColors,
          List<double>.generate(
            _sampleCount,
            (int i) => i / (_sampleCount - 1),
          ),
        ),
    );
    canvas.restore();

    canvas.drawRRect(
      bandRRect,
      Paint()
        ..color = theme.box.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );

    // Draw inactive stops first, then active stop on top.
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < stops.length; i++) {
        final isActive = i == activeIndex;
        if ((pass == 0 && isActive) || (pass == 1 && !isActive)) continue;
        _paintHouseStop(
          canvas,
          x: bandRect.left + stops[i].position.clamp(0.0, 1.0) * bandRect.width,
          topY: bandRect.bottom - 3.0 * scale,
          bottomY: size.height,
          color: stops[i].color,
          isActive: isActive,
          scale: scale,
        );
      }
    }
  }

  void _paintHouseStop(
    Canvas canvas, {
    required double x,
    required double topY,
    required double bottomY,
    required Color color,
    required bool isActive,
    required double scale,
  }) {
    final halfW = 4.5 * scale;
    final roofY = topY + 4.5 * scale;

    final housePath = Path()
      ..moveTo(x, topY)
      ..lineTo(x + halfW, roofY)
      ..lineTo(x + halfW, bottomY)
      ..lineTo(x - halfW, bottomY)
      ..lineTo(x - halfW, roofY)
      ..close();

    final roofPath = Path()
      ..moveTo(x, topY)
      ..lineTo(x + halfW, roofY)
      ..lineTo(x - halfW, roofY)
      ..close();

    final bodyRect = Rect.fromLTRB(x - halfW, roofY, x + halfW, bottomY);

    // Subtle vertical guide line inside gradient band for active stop
    if (isActive) {
      canvas.drawLine(
        Offset(x, 1.0),
        Offset(x, topY),
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = metrics.px,
      );
    }

    canvas.drawRect(bodyRect, Paint()..color = color.withValues(alpha: 1.0));
    canvas.drawPath(
      roofPath,
      Paint()
        ..color = isActive ? const Color(0xFFFFFFFF) : const Color(0xFF3A3A3A),
    );
    canvas.drawPath(
      housePath,
      Paint()
        ..color = isActive ? theme.radio.innerSelected : const Color(0xFF101010)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 1.4 * scale : metrics.px,
    );
  }

  @override
  bool shouldRepaint(_BuiColorRampBandPainter oldDelegate) =>
      oldDelegate.stops != stops ||
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.interpolation != interpolation ||
      oldDelegate.alpha != alpha ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
