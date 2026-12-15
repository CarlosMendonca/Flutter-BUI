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
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Analytic Blinn–Phong shaded 3D unit-normal direction ball (`BK_normal_ball` /
/// `UNITVEC` in `kit_color.c` & `gpu_raster.c`).
///
/// Dragging aims `(nx, ny, nz)` smoothly on the unit hemisphere (`Shift` applies
/// `0.15x` precision); `Backspace` or double-click resets to `(0.0, 0.0, 1.0)`
/// with full `BuiUndoStack` support.
class BuiNormalBall extends StatefulWidget {
  const BuiNormalBall({
    super.key,
    this.label = '',
    required this.normal,
    this.onChanged,
    this.sizeUnits = 4.0,
    this.enabled = true,
  });

  final String label;
  final (double, double, double) normal;
  final ValueChanged<(double, double, double)>? onChanged;
  final double sizeUnits;
  final bool enabled;

  static const (double, double, double) defaultNormal = (0.0, 0.0, 1.0);

  @override
  State<BuiNormalBall> createState() => _BuiNormalBallState();
}

class _BuiNormalBallState extends State<BuiNormalBall>
    implements BuiHoveredValueTarget {
  bool _hovered = false;
  (double, double, double)? _dragStartNormal;
  late (double, double, double) _liveNormal;
  final Object _coalesceKey = Object();
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiNormalBall');

  BuiScopeController? _scope;

  @override
  void initState() {
    super.initState();
    _liveNormal = _normalize(widget.normal);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiNormalBall oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.normal != oldWidget.normal) {
      _liveNormal = _normalize(widget.normal);
    }
  }

  @override
  void dispose() {
    if (_hovered) {
      _scope?.hoverRegistry.exit(this);
    }
    _focusNode.dispose();
    super.dispose();
  }

  static (double, double, double) _normalize((double, double, double) v) {
    final x = v.$1.isFinite ? v.$1 : 0.0;
    final y = v.$2.isFinite ? v.$2 : 0.0;
    final z = v.$3.isFinite ? v.$3 : 1.0;
    final len = math.sqrt(x * x + y * y + z * z);
    if (len <= 1e-7) return BuiNormalBall.defaultNormal;
    return (x / len, y / len, z / len);
  }

  static bool _normalsEqual(
    (double, double, double) a,
    (double, double, double) b,
  ) =>
      (a.$1 - b.$1).abs() < 1e-5 &&
      (a.$2 - b.$2).abs() < 1e-5 &&
      (a.$3 - b.$3).abs() < 1e-5;

  void _commitWithUndo(
    (double, double, double) nextRaw, {
    required String label,
    (double, double, double)? undoBefore,
  }) {
    final next = _normalize(nextRaw);
    final before = undoBefore ?? _liveNormal;
    setState(() => _liveNormal = next);
    if (!_normalsEqual(before, next)) {
      BuiScope.read(context).undoStack.recordChange<(double, double, double)>(
        label: label,
        before: before,
        after: next,
        coalesceKey: _coalesceKey,
        apply: ((double, double, double) val) {
          if (mounted) {
            setState(() => _liveNormal = val);
          }
          widget.onChanged?.call(val);
        },
      );
    }
    widget.onChanged?.call(next);
  }

  void _resetToDefault() {
    if (!widget.enabled || widget.onChanged == null) return;
    if (_normalsEqual(_liveNormal, BuiNormalBall.defaultNormal)) return;
    _commitWithUndo(
      BuiNormalBall.defaultNormal,
      label: 'Reset Normal Direction',
    );
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() {
    final n = _liveNormal;
    return '[${n.$1.toStringAsFixed(4)}, ${n.$2.toStringAsFixed(4)}, ${n.$3.toStringAsFixed(4)}]';
  }

  @override
  String? onHoverCopyVector() => onHoverCopy();

  @override
  bool onHoverPaste(String text) {
    if (!widget.enabled || widget.onChanged == null) return false;
    final trimmed = text.trim();
    if (trimmed.length > 256) return false;
    final inner =
        (trimmed.startsWith('[') && trimmed.endsWith(']')) ||
            (trimmed.startsWith('(') && trimmed.endsWith(')'))
        ? trimmed.substring(1, trimmed.length - 1)
        : trimmed;
    final parts = inner.split(',');
    if (parts.length != 3) return false;
    final vals = <double>[];
    for (final p in parts) {
      final v = BuiExprEvaluator.tryEvaluate(p.trim());
      if (v == null) return false;
      vals.add(v);
    }
    _commitWithUndo((vals[0], vals[1], vals[2]), label: 'Paste Normal');
    return true;
  }

  @override
  bool onHoverPasteVector(String text) => onHoverPaste(text);

  @override
  bool get canResetToDefault =>
      widget.enabled &&
      widget.onChanged != null &&
      !_normalsEqual(_liveNormal, BuiNormalBall.defaultNormal);

  @override
  bool onHoverResetToDefault() {
    if (!canResetToDefault) return false;
    _resetToDefault();
    return true;
  }

  @override
  bool onHoverNegate() {
    if (!widget.enabled || widget.onChanged == null) return false;
    final n = _liveNormal;
    _commitWithUndo((-n.$1, -n.$2, n.$3), label: 'Negate Normal');
    return true;
  }

  @override
  bool onHoverWheelStep(int steps) => false;

  // ---------------------------------------------------------------------------
  // Hemisphere Drag Aiming
  // ---------------------------------------------------------------------------

  void _aimByDelta(Offset delta, double radius) {
    if (radius <= 1.0) return;
    final precision = HardwareKeyboard.instance.isShiftPressed ? 0.15 : 1.0;
    var nx = _liveNormal.$1 + (delta.dx / radius) * precision;
    var ny = _liveNormal.$2 - (delta.dy / radius) * precision;
    final r = math.sqrt(nx * nx + ny * ny);
    double nz;
    if (r > 1.0) {
      nx /= r;
      ny /= r;
      nz = 0.0;
    } else {
      nz = math.sqrt(math.max(0.0, 1.0 - r * r));
    }
    final next = (nx, ny, nz);
    setState(() => _liveNormal = next);
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final diameter = math.max(
      2.0 * metrics.unit,
      (widget.sizeUnits * metrics.unit).roundToDouble(),
    );
    final radius = diameter * 0.5 - 2.0 * metrics.scale;

    final n = _liveNormal;
    final semanticVal =
        '(${n.$1.toStringAsFixed(2)}, ${n.$2.toStringAsFixed(2)}, ${n.$3.toStringAsFixed(2)})';

    Widget sphereWidget = Semantics(
      slider: true,
      enabled: widget.enabled,
      label: widget.label.isNotEmpty ? widget.label : 'Normal direction',
      value: semanticVal,
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus:
            widget.enabled && focusMode == BuiFocusMode.fullAccessible,
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (!widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.backspace) {
            _resetToDefault();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.precise
              : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _hovered = true);
            BuiScope.read(context).hoverRegistry.enter(this);
          },
          onExit: (_) {
            setState(() => _hovered = false);
            BuiScope.read(context).hoverRegistry.exit(this);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: widget.enabled ? _resetToDefault : null,
            onSecondaryTapUp: (TapUpDetails d) {
              BuiScope.read(context).showValueContextMenu(
                context: context,
                globalPosition: d.globalPosition,
                target: this,
              );
            },
            onPanStart: widget.enabled
                ? (_) {
                    _focusNode.requestFocus();
                    _dragStartNormal = _liveNormal;
                  }
                : null,
            onPanUpdate: widget.enabled
                ? (DragUpdateDetails d) => _aimByDelta(d.delta, radius)
                : null,
            onPanEnd: widget.enabled
                ? (_) {
                    final before = _dragStartNormal;
                    _dragStartNormal = null;
                    if (before != null) {
                      _commitWithUndo(
                        _liveNormal,
                        label: 'Aim Normal Direction',
                        undoBefore: before,
                      );
                    }
                  }
                : null,
            onPanCancel: widget.enabled
                ? () {
                    final before = _dragStartNormal;
                    _dragStartNormal = null;
                    if (before != null) {
                      _commitWithUndo(
                        _liveNormal,
                        label: 'Aim Normal Direction',
                        undoBefore: before,
                      );
                    }
                  }
                : null,
            child: SizedBox(
              width: diameter,
              height: diameter,
              child: CustomPaint(
                painter: _BuiNormalBallPainter(
                  normal: _liveNormal,
                  hovered: _hovered,
                  enabled: widget.enabled,
                  theme: theme,
                  metrics: metrics,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.label.isNotEmpty) {
      sphereWidget = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          sphereWidget,
          SizedBox(height: 3.0 * metrics.scale),
          Text(
            widget.label,
            style: BuiTypography.style(
              metrics: metrics,
              color: widget.enabled
                  ? theme.text
                  : theme.text.withValues(alpha: 0.5),
            ),
          ),
        ],
      );
    }

    return sphereWidget;
  }
}

class _BuiNormalBallPainter extends CustomPainter {
  const _BuiNormalBallPainter({
    required this.normal,
    required this.hovered,
    required this.enabled,
    required this.theme,
    required this.metrics,
  });

  final (double, double, double) normal;
  final bool hovered;
  final bool enabled;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  static const int _rings = 18;
  static const int _sectors = 36;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius =
        math.min(size.width, size.height) * 0.5 - 2.0 * metrics.scale;
    if (radius <= 2.0) return;

    // Normalize light direction `L = (nx, ny, nz)` (`+X` right, `+Y` up, `+Z` viewer).
    var lx = normal.$1;
    var ly = normal.$2;
    var lz = normal.$3;
    final lLen = math.sqrt(lx * lx + ly * ly + lz * lz);
    if (lLen > 1e-7) {
      lx /= lLen;
      ly /= lLen;
      lz /= lLen;
    } else {
      lx = 0.0;
      ly = 0.0;
      lz = 1.0;
    }

    // Halfway vector `H = normalize(L + V)` with `V = (0, 0, 1)`.
    var hx = lx;
    var hy = ly;
    var hz = lz + 1.0;
    final hLen = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (hLen > 1e-7) {
      hx /= hLen;
      hy /= hLen;
      hz /= hLen;
    } else {
      hx = 0.0;
      hy = 0.0;
      hz = 1.0;
    }

    final baseAlb = enabled ? 0.76 : 0.42;

    // Build polar mesh vertices: vertex 0 = center, plus `_rings * _sectors` ring vertices.
    const vertCount = 1 + _rings * _sectors;
    final positions = Float32List(vertCount * 2);
    final colors = Int32List(vertCount);

    int shadeAt(double ux, double uyScreen) {
      // `uyScreen` is `+Y` down; surface normal `ny` is `+Y` up (`-uyScreen`).
      final nx = ux;
      final ny = -uyScreen;
      final r2 = nx * nx + ny * ny;
      final nz = math.sqrt(math.max(0.0, 1.0 - r2));

      final nDotL = math.max(0.0, nx * lx + ny * ly + nz * lz);
      final nDotH = math.max(0.0, nx * hx + ny * hy + nz * hz);
      final spec = math.pow(nDotH, 16.0).toDouble();

      final lum =
          (baseAlb * (0.12 + 0.88 * nDotL) +
                  (enabled ? 0.60 * spec : 0.15 * spec))
              .clamp(0.0, 1.0);
      final byte = (lum * 255.0).round();
      return (0xFF << 24) | (byte << 16) | (byte << 8) | byte;
    }

    positions[0] = center.dx;
    positions[1] = center.dy;
    colors[0] = shadeAt(0.0, 0.0);

    // Slight radial overshoot clipped by circular path avoids facet gaps on rim.
    final drawR = radius + 0.75;
    var vi = 1;
    for (var r = 1; r <= _rings; r++) {
      final frac = r / _rings;
      for (var s = 0; s < _sectors; s++) {
        final theta = (s / _sectors) * 2.0 * math.pi;
        final ux = math.cos(theta) * frac;
        final uy = math.sin(theta) * frac;
        positions[vi * 2] = center.dx + ux * drawR;
        positions[vi * 2 + 1] = center.dy + uy * drawR;
        colors[vi] = shadeAt(ux, uy);
        vi++;
      }
    }

    // Fan for inner ring + quads (`2` tris) for outer rings.
    const triCount = _sectors + (_rings - 1) * _sectors * 2;
    final indices = Uint16List(triCount * 3);
    var ti = 0;
    for (var s = 0; s < _sectors; s++) {
      final nextS = (s + 1) % _sectors;
      indices[ti++] = 0;
      indices[ti++] = 1 + s;
      indices[ti++] = 1 + nextS;
    }
    for (var r = 1; r < _rings; r++) {
      final innerBase = 1 + (r - 1) * _sectors;
      final outerBase = 1 + r * _sectors;
      for (var s = 0; s < _sectors; s++) {
        final nextS = (s + 1) % _sectors;
        final i0 = innerBase + s;
        final i1 = innerBase + nextS;
        final o0 = outerBase + s;
        final o1 = outerBase + nextS;

        indices[ti++] = i0;
        indices[ti++] = o0;
        indices[ti++] = o1;

        indices[ti++] = i0;
        indices[ti++] = o1;
        indices[ti++] = i1;
      }
    }

    final ballRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius + 1.2 * metrics.scale,
      Paint()..color = const Color(0xFF181818),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(ballRect));
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      positions,
      colors: colors,
      indices: indices,
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
    canvas.restore();

    // Rim outline (+ subtle hover highlight matching `kit_color.c` `normal_draw`).
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = hovered
            ? theme.text.withValues(alpha: 0.45)
            : const Color(0xAA0A0A0A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = hovered ? 1.3 * metrics.scale : metrics.px,
    );
  }

  @override
  bool shouldRepaint(_BuiNormalBallPainter oldDelegate) =>
      oldDelegate.normal != normal ||
      oldDelegate.hovered != hovered ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
