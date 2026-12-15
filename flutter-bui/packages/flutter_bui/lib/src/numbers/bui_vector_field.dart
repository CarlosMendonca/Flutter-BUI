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

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_scope.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../painting/bui_corners.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';
import '_bui_number_core.dart';
import 'bui_number_field.dart';
import 'bui_number_slider.dart';

/// Stitched multi-axis Blender numeric vector control (`X`, `Y`, `Z`, `W`)
/// supporting `Alt`-linked scrubbing/editing across all components and
/// `Ctrl+Alt+C` / `Ctrl+Alt+V` vector tuple clipboard operations.
class BuiVectorField extends StatefulWidget {
  const BuiVectorField({
    super.key,
    this.label = '',
    required this.values,
    this.onChanged,
    this.axes = 'XYZW',
    this.vertical = true,
    this.slider = false,
    this.min = -double.infinity,
    this.max = double.infinity,
    this.softMin,
    this.softMax,
    this.step = 1.0,
    this.precision = 3,
    this.isInt = false,
    this.suffix = '',
    this.defaultValues,
    this.enabled = true,
    this.tooltip,
  });

  /// Optional header label rendered above or beside the vector components.
  final String label;

  /// Current numeric component values (typically 2, 3, or 4 elements).
  final List<double> values;

  /// Called with a new component list whenever any axis changes.
  final ValueChanged<List<double>>? onChanged;

  /// Axis label characters mapped by index (defaults to `'XYZW'`).
  final String axes;

  /// Whether component controls stack vertically (`true`) or sit side-by-side (`false`).
  final bool vertical;

  /// Whether to render filled [BuiNumberSlider] controls instead of [BuiNumberField]s.
  final bool slider;

  /// Hard lower clamp bound shared by all components.
  final double min;

  /// Hard upper clamp bound shared by all components.
  final double max;

  /// Optional soft lower drag bound (inline editing can still reach [min]).
  final double? softMin;

  /// Optional soft upper drag bound (inline editing can still reach [max]).
  final double? softMax;

  /// Scrubbing and arrow-step increment size.
  final double step;

  /// Decimal precision formatted for floating-point values.
  final int precision;

  /// Whether component values are constrained to integers.
  final bool isInt;

  /// Unit suffix appended to each component (for example, `'m'` or `'°'`).
  final String suffix;

  /// Optional default component values restored on `Backspace` / Reset.
  final List<double>? defaultValues;

  /// Whether the vector field accepts user interaction.
  final bool enabled;

  /// Optional Blender hover tooltip text.
  final String? tooltip;

  @override
  State<BuiVectorField> createState() => _BuiVectorFieldState();
}

class _BuiVectorFieldState extends State<BuiVectorField> {
  List<double>? _snapshotValues;
  late List<double> _workingValues;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _workingValues = List<double>.of(widget.values, growable: false);
  }

  @override
  void didUpdateWidget(BuiVectorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.values, _workingValues)) {
      _workingValues = List<double>.of(widget.values, growable: false);
    }
  }

  double _clampComponent(double raw, {required bool hardBoundsOnly}) {
    final hardLo = math.min(widget.min, widget.max);
    final hardHi = math.max(widget.min, widget.max);
    final lo = hardBoundsOnly
        ? hardLo
        : math.max(
            hardLo,
            widget.softMin ??
                (widget.slider ? (hardLo.isFinite ? hardLo : 0.0) : hardLo),
          );
    final hi = hardBoundsOnly
        ? hardHi
        : math.min(
            hardHi,
            widget.softMax ??
                (widget.slider ? (hardHi.isFinite ? hardHi : 1.0) : hardHi),
          );
    var v = raw.clamp(lo, hi);
    if (widget.isInt) {
      v = v.roundToDouble().clamp(lo, hi);
    } else {
      v = double.parse(v.toStringAsPrecision(12));
      if (v.abs() < 1e-12) v = 0.0;
    }
    return v;
  }

  void _captureSnapshot() {
    _snapshotValues = List<double>.of(_workingValues, growable: false);
  }

  void _applyLinkedDelta(double delta) {
    if (!_isInteractive) return;
    final base = _snapshotValues ?? _workingValues;
    final next = List<double>.generate(
      base.length,
      (int i) => _clampComponent(base[i] + delta, hardBoundsOnly: false),
      growable: false,
    );
    if (!listEquals(next, _workingValues)) {
      _workingValues = next;
      widget.onChanged?.call(next);
    }
  }

  void _restoreSnapshot() {
    final snap = _snapshotValues;
    if (!_isInteractive || snap == null) return;
    if (!listEquals(snap, _workingValues)) {
      final copy = List<double>.of(snap, growable: false);
      _workingValues = copy;
      widget.onChanged?.call(copy);
    }
  }

  void _commitLinkedUndo(String action) {
    final snap = _snapshotValues;
    _snapshotValues = null;
    if (!_isInteractive || snap == null) return;
    final after = List<double>.of(_workingValues, growable: false);
    if (listEquals(snap, after)) return;

    final cb = widget.onChanged!;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<List<double>>(
      label: widget.label.isNotEmpty ? '$action ${widget.label}' : action,
      before: snap,
      after: after,
      apply: (List<double> v) {
        final copy = List<double>.of(v, growable: false);
        _workingValues = copy;
        cb(copy);
      },
    );
  }

  String? _copyVectorTuple() {
    if (widget.values.isEmpty) return null;
    final formatted = widget.values
        .map(
          (double v) => BuiFloatPrecision.formatForEdit(
            v,
            precision: widget.precision,
            isInt: widget.isInt,
          ),
        )
        .join(', ');
    return '[$formatted]';
  }

  bool _pasteVectorTuple(String rawText) {
    if (!_isInteractive || widget.values.isEmpty) return false;
    var trimmed = rawText.trim();
    if ((trimmed.startsWith('[') && trimmed.endsWith(']')) ||
        (trimmed.startsWith('(') && trimmed.endsWith(')'))) {
      trimmed = trimmed.substring(1, trimmed.length - 1).trim();
    }
    if (trimmed.isEmpty) return false;

    final parts = _splitTopLevelVectorElements(trimmed);
    if (parts.length < 2) return false;

    final parsed = <double>[];
    for (var i = 0; i < parts.length && i < widget.values.length; i++) {
      final current = widget.values[i];
      final val = BuiExprEvaluator.tryEvaluate(
        parts[i],
        parameters: <String, double>{'x': current, 'value': current},
        unitSuffix: widget.suffix,
      );
      if (val == null) return false;
      parsed.add(_clampComponent(val, hardBoundsOnly: true));
    }
    if (parsed.isEmpty) return false;

    final before = List<double>.of(widget.values, growable: false);
    final after = List<double>.generate(
      before.length,
      (int i) => i < parsed.length ? parsed[i] : before[i],
      growable: false,
    );
    if (listEquals(before, after)) return true;

    final cb = widget.onChanged!;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<List<double>>(
      label: widget.label.isNotEmpty
          ? 'Paste Vector ${widget.label}'
          : 'Paste Vector',
      before: before,
      after: after,
      apply: (List<double> v) => cb(List<double>.of(v, growable: false)),
    );
    cb(after);
    return true;
  }

  static List<String> _splitTopLevelVectorElements(String input) {
    final parts = <String>[];
    final buf = StringBuffer();
    var depth = 0;
    var sawComma = false;

    for (final rune in input.runes) {
      if (rune == 0x28 || rune == 0x5B) {
        depth++;
        buf.writeCharCode(rune);
      } else if (rune == 0x29 || rune == 0x5D) {
        if (depth > 0) depth--;
        buf.writeCharCode(rune);
      } else if (rune == 0x2C && depth == 0) {
        sawComma = true;
        final item = buf.toString().trim();
        if (item.isNotEmpty) parts.add(item);
        buf.clear();
      } else {
        buf.writeCharCode(rune);
      }
    }
    final tail = buf.toString().trim();
    if (tail.isNotEmpty) parts.add(tail);

    if (!sawComma && parts.length == 1) {
      final wsParts = tail
          .split(RegExp(r'\s+'))
          .where((String s) => s.isNotEmpty)
          .toList(growable: false);
      if (wsParts.length >= 2) return wsParts;
    }
    return parts;
  }

  void _updateComponent(int index, double nextComponentValue) {
    if (!_isInteractive || index < 0 || index >= _workingValues.length) return;
    if (_workingValues[index] == nextComponentValue) return;
    final next = List<double>.of(_workingValues, growable: false);
    next[index] = nextComponentValue;
    _workingValues = next;
    widget.onChanged?.call(next);
  }

  Widget _buildComponent(int index) {
    final axisLabel = index < widget.axes.length ? widget.axes[index] : '';
    final defVal =
        (widget.defaultValues != null && index < widget.defaultValues!.length)
        ? widget.defaultValues![index]
        : 0.0;
    final current = widget.values[index];

    if (widget.slider) {
      final effSoftMin =
          widget.softMin ?? (widget.min.isFinite ? widget.min : 0.0);
      final effSoftMax =
          widget.softMax ?? (widget.max.isFinite ? widget.max : 1.0);
      return BuiNumberSlider(
        label: axisLabel,
        value: current,
        onChanged: _isInteractive
            ? (double v) => _updateComponent(index, v)
            : null,
        min: widget.min,
        max: widget.max,
        softMin: effSoftMin,
        softMax: effSoftMax,
        step: widget.step,
        precision: widget.precision,
        isInt: widget.isInt,
        suffix: widget.suffix,
        defaultValue: defVal,
        enabled: widget.enabled,
        tooltip: widget.tooltip,
      );
    }

    return BuiNumberField(
      label: axisLabel,
      value: current,
      onChanged: _isInteractive
          ? (double v) => _updateComponent(index, v)
          : null,
      min: widget.min,
      max: widget.max,
      softMin: widget.softMin,
      softMax: widget.softMax,
      step: widget.step,
      precision: widget.precision,
      isInt: widget.isInt,
      suffix: widget.suffix,
      defaultValue: defVal,
      enabled: widget.enabled,
      tooltip: widget.tooltip,
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.values.length;
    if (count == 0) return const SizedBox.shrink();

    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final parentSuppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(
      context,
    );

    final labelColor = widget.enabled
        ? theme.text
        : theme.text.withValues(alpha: theme.text.a * 0.5);

    Widget vectorBody;
    if (widget.vertical) {
      final children = <Widget>[
        if (widget.label.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: metrics.spaceY),
            child: Text(
              '${widget.label}:',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(metrics: metrics, color: labelColor),
            ),
          ),
        for (var i = 0; i < count; i++)
          BuiStitchScope(
            corners: BuiCorners.forVerticalSegment(i, count, parentCorners),
            suppressBottomEmboss: i < count - 1 || parentSuppressBottomEmboss,
            child: _buildComponent(i),
          ),
      ];
      vectorBody = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    } else {
      vectorBody = LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final hasLabel = widget.label.isNotEmpty;
          final labelText = hasLabel ? widget.label : '';
          final rawLabelW = hasLabel
              ? BuiTypography.measureWidth(labelText, metrics: metrics) +
                    metrics.columnSpace
              : 0.0;
          final labelW = constraints.hasBoundedWidth
              ? math.min(constraints.maxWidth, rawLabelW)
              : rawLabelW;

          final totalAvail = constraints.hasBoundedWidth
              ? math.max(0.0, (constraints.maxWidth - labelW).floorToDouble())
              : count * 5.0 * metrics.unitDouble;
          final spans = BuiCorners.snapAlignedSpans(
            List<double>.filled(count, totalAvail / count),
          );

          return Row(
            mainAxisSize: constraints.hasBoundedWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            children: <Widget>[
              if (hasLabel)
                SizedBox(
                  width: labelW,
                  height: metrics.unitDouble,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(right: metrics.columnSpace),
                      child: Text(
                        labelText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: labelColor,
                        ),
                      ),
                    ),
                  ),
                ),
              for (var i = 0; i < count; i++)
                SizedBox(
                  width: spans[i].$2,
                  child: BuiStitchScope(
                    corners: BuiCorners.forHorizontalSegment(
                      i,
                      count,
                      parentCorners,
                    ),
                    suppressBottomEmboss: parentSuppressBottomEmboss,
                    child: _buildComponent(i),
                  ),
                ),
            ],
          );
        },
      );
    }

    return BuiVectorLinkScope(
      onCaptureSnapshot: _captureSnapshot,
      onApplyLinkedDelta: _applyLinkedDelta,
      onRestoreSnapshot: _restoreSnapshot,
      onCommitLinkedUndo: _commitLinkedUndo,
      onCopyVector: _copyVectorTuple,
      onPasteVector: _pasteVectorTuple,
      child: Semantics(
        container: true,
        label: widget.label.isNotEmpty ? widget.label : null,
        child: vectorBody,
      ),
    );
  }
}
