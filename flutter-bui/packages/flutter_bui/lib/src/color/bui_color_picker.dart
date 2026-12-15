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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../theme/bui_widget_colors.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';
import 'bui_color_math.dart';

/// Visual 2D chromaticity layout of [BuiColorPicker].
enum BuiColorPickerMode {
  /// Smooth 2D HSV Hue/Saturation wheel + vertical Value luminance bar.
  circle,

  /// Smooth 2D Saturation/Value square + horizontal Hue rainbow strip.
  square,
}

enum _ColorTabMode { rgb, hsv, hsl }

/// Blender color picker (`kit_color.c`), usable standalone or inside a
/// floating popover opened by `BuiColorSwatch`.
class BuiColorPicker extends StatefulWidget {
  const BuiColorPicker({
    super.key,
    required this.color,
    this.onChanged,
    this.alpha = true,
    this.mode = BuiColorPickerMode.circle,
    this.enabled = true,
  });

  final Color color;
  final ValueChanged<Color>? onChanged;
  final bool alpha;
  final BuiColorPickerMode mode;
  final bool enabled;

  @override
  State<BuiColorPicker> createState() => _BuiColorPickerState();
}

class _BuiColorPickerState extends State<BuiColorPicker> {
  double _h = 0.0;
  double _s = 0.0;
  double _v = 1.0;
  double _hslS = 0.0;
  double _hslL = 1.0;
  double _a = 1.0;

  _ColorTabMode _tab = _ColorTabMode.rgb;

  Color? _dragStartColor;
  final Object _undoCoalesceKey = Object();

  bool _editingHex = false;
  late final TextEditingController _hexController;
  late final FocusNode _hexFocusNode;

  bool _eyebtnHovered = false;
  BuiScopeController? _scope;

  @override
  void initState() {
    super.initState();
    _hexController = TextEditingController();
    _hexFocusNode = FocusNode(debugLabel: 'BuiColorPickerHex');
    _hexFocusNode.addListener(_onHexFocusChanged);
    _syncFromColor(widget.color);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_colorsClose(widget.color, _currentColor)) {
      _syncFromColor(widget.color);
    }
  }

  @override
  void dispose() {
    if (_editingHex) {
      _scope?.endInlineEdit();
    }
    _hexFocusNode.removeListener(_onHexFocusChanged);
    _hexFocusNode.dispose();
    _hexController.dispose();
    super.dispose();
  }

  static bool _colorsClose(Color a, Color b) =>
      (a.r - b.r).abs() < 0.002 &&
      (a.g - b.g).abs() < 0.002 &&
      (a.b - b.b).abs() < 0.002 &&
      (a.a - b.a).abs() < 0.002;

  Color get _currentColor {
    final rgb = BuiColorMath.hsvToRgb(_h, _s, _v);
    return BuiColorMath.fromRgbaFloats(
      rgb.$1,
      rgb.$2,
      rgb.$3,
      widget.alpha ? _a : 1.0,
    );
  }

  void _syncFromColor(Color c) {
    final hsv = BuiColorMath.rgbToHsvCompat(
      c.r,
      c.g,
      c.b,
      prevH: _h,
      prevS: _s,
    );
    final hsl = BuiColorMath.rgbToHslCompat(c.r, c.g, c.b, prevH: hsv.$1);
    _h = hsv.$1;
    _s = hsv.$2;
    _v = hsv.$3;
    _hslS = hsl.$2;
    _hslL = hsl.$3;
    _a = widget.alpha ? c.a : 1.0;
  }

  void _emitFromHsv({bool recordUndo = false, Color? undoBefore}) {
    final rgb = BuiColorMath.hsvToRgb(_h, _s, _v);
    final hsl = BuiColorMath.rgbToHslCompat(rgb.$1, rgb.$2, rgb.$3, prevH: _h);
    _hslS = hsl.$2;
    _hslL = hsl.$3;
    final next = BuiColorMath.fromRgbaFloats(
      rgb.$1,
      rgb.$2,
      rgb.$3,
      widget.alpha ? _a : 1.0,
    );
    if (recordUndo) {
      final before = undoBefore ?? widget.color;
      BuiScope.read(context).undoStack.recordChange<Color>(
        label: 'Change Color',
        before: before,
        after: next,
        coalesceKey: _undoCoalesceKey,
        apply: (Color c) {
          if (mounted) {
            setState(() => _syncFromColor(c));
          }
          widget.onChanged?.call(c);
        },
      );
    }
    widget.onChanged?.call(next);
  }

  void _emitColorDirect(
    Color next, {
    bool recordUndo = true,
    Color? undoBefore,
  }) {
    final clean = widget.alpha ? next : next.withValues(alpha: 1.0);
    final before = undoBefore ?? _currentColor;
    setState(() => _syncFromColor(clean));
    if (recordUndo && before != clean) {
      BuiScope.read(context).undoStack.recordChange<Color>(
        label: 'Change Color',
        before: before,
        after: clean,
        coalesceKey: _undoCoalesceKey,
        apply: (Color c) {
          if (mounted) {
            setState(() => _syncFromColor(c));
          }
          widget.onChanged?.call(c);
        },
      );
    }
    widget.onChanged?.call(clean);
  }

  // ---------------------------------------------------------------------------
  // Hex Inline Editing
  // ---------------------------------------------------------------------------

  void _beginHexEdit() {
    if (!widget.enabled || _editingHex) return;
    _hexController.text = BuiColorMath.formatHex(
      _currentColor,
      includeAlpha: widget.alpha,
    );
    _hexController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _hexController.text.length,
    );
    BuiScope.read(context).beginInlineEdit();
    setState(() => _editingHex = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingHex) {
        _hexFocusNode.requestFocus();
      }
    });
  }

  void _commitHexEdit({required bool apply}) {
    if (!_editingHex) return;
    BuiScope.read(context).endInlineEdit();
    final raw = _hexController.text;
    setState(() => _editingHex = false);
    if (!apply) return;
    final parsed = BuiColorMath.parseColor(
      raw,
      includeAlpha: widget.alpha,
      fallbackAlpha: _a,
    );
    if (parsed != null) {
      _emitColorDirect(parsed);
    }
  }

  void _onHexFocusChanged() {
    if (!_hexFocusNode.hasFocus && _editingHex) {
      _commitHexEdit(apply: true);
    }
  }

  // ---------------------------------------------------------------------------
  // Eyedropper
  // ---------------------------------------------------------------------------

  void _startEyedropper() {
    if (!widget.enabled) return;
    final preSample = _currentColor;
    BuiScope.read(context).startEyedropper(
      onSampleHover: (Color sampled) {
        final preview = widget.alpha ? sampled : sampled.withValues(alpha: 1.0);
        if (mounted) {
          setState(() => _syncFromColor(preview));
        }
        widget.onChanged?.call(preview);
      },
      onSampleCommit: (Color sampled) {
        final committed = widget.alpha
            ? sampled
            : sampled.withValues(alpha: 1.0);
        _emitColorDirect(committed, undoBefore: preSample);
      },
      onCancel: () {
        if (mounted) {
          setState(() => _syncFromColor(preSample));
        }
        widget.onChanged?.call(preSample);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 2D Wheel / Square Interaction
  // ---------------------------------------------------------------------------

  void _updateWheel(Offset localPos, double diameter) {
    final r = diameter * 0.5;
    final dx = localPos.dx - r;
    final dy = localPos.dy - r;
    final dist = math.sqrt(dx * dx + dy * dy);
    final nextH =
        ((math.atan2(dy, dx) - math.pi * 0.5) / (2.0 * math.pi)) % 1.0;
    final nextS = (dist / r).clamp(0.0, 1.0);
    setState(() {
      _h = nextH;
      _s = nextS;
      if (_v < 0.001) _v = 1.0;
    });
    _emitFromHsv();
  }

  void _updateVerticalValueBar(Offset localPos, double height) {
    final nextV = (1.0 - (localPos.dy / math.max(1.0, height))).clamp(0.0, 1.0);
    setState(() => _v = nextV);
    _emitFromHsv();
  }

  void _updateSvSquare(Offset localPos, Size sqSize) {
    final nextS = (localPos.dx / math.max(1.0, sqSize.width)).clamp(0.0, 1.0);
    final nextV = (1.0 - (localPos.dy / math.max(1.0, sqSize.height))).clamp(
      0.0,
      1.0,
    );
    setState(() {
      _s = nextS;
      _v = nextV;
    });
    _emitFromHsv();
  }

  void _updateHueBar(Offset localPos, double width) {
    final nextH = (localPos.dx / math.max(1.0, width)).clamp(0.0, 1.0);
    setState(() => _h = nextH % 1.0);
    _emitFromHsv();
  }

  void _finish2DDrag() {
    final start = _dragStartColor;
    _dragStartColor = null;
    if (start != null) {
      _emitFromHsv(recordUndo: true, undoBefore: start);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final unit = metrics.unitDouble;
    final pickerWidth = math.max(metrics.popoverMinWidth, 10.5 * unit);

    final curCol = _currentColor;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Color Picker',
      child: SizedBox(
        width: pickerWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (widget.mode == BuiColorPickerMode.circle)
              _buildCircleArea(theme, metrics, pickerWidth)
            else
              _buildSquareArea(theme, metrics, pickerWidth),
            SizedBox(height: 6.0 * scale),
            _buildModeTabs(theme, metrics),
            SizedBox(height: 6.0 * scale),
            _buildChannelSliders(curCol, theme, metrics),
            SizedBox(height: 6.0 * scale),
            _buildHexAndEyedropperRow(curCol, theme, metrics),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleArea(
    BuiThemeData theme,
    BuiMetrics metrics,
    double totalWidth,
  ) {
    final scale = metrics.scale;
    final barW = (16.0 * scale).roundToDouble();
    final gap = (8.0 * scale).roundToDouble();
    final wheelD = math
        .min(148.0 * scale, math.max(80.0, totalWidth - barW - gap))
        .roundToDouble();

    return SizedBox(
      height: wheelD,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Semantics(
            slider: true,
            label: 'Hue and Saturation wheel',
            value: 'H ${_h.toStringAsFixed(2)}, S ${_s.toStringAsFixed(2)}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: widget.enabled
                  ? (DragDownDetails d) {
                      _dragStartColor = _currentColor;
                      _updateWheel(d.localPosition, wheelD);
                    }
                  : null,
              onPanUpdate: widget.enabled
                  ? (DragUpdateDetails d) =>
                        _updateWheel(d.localPosition, wheelD)
                  : null,
              onPanEnd: widget.enabled ? (_) => _finish2DDrag() : null,
              onPanCancel: widget.enabled ? _finish2DDrag : null,
              child: CustomPaint(
                size: Size.square(wheelD),
                painter: _BuiHsvWheelPainter(
                  hue: _h,
                  saturation: _s,
                  value: _v,
                  theme: theme,
                  metrics: metrics,
                ),
              ),
            ),
          ),
          SizedBox(width: gap),
          Semantics(
            slider: true,
            label: 'Value luminance',
            value: _v.toStringAsFixed(3),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanDown: widget.enabled
                  ? (DragDownDetails d) {
                      _dragStartColor = _currentColor;
                      _updateVerticalValueBar(d.localPosition, wheelD);
                    }
                  : null,
              onPanUpdate: widget.enabled
                  ? (DragUpdateDetails d) =>
                        _updateVerticalValueBar(d.localPosition, wheelD)
                  : null,
              onPanEnd: widget.enabled ? (_) => _finish2DDrag() : null,
              onPanCancel: widget.enabled ? _finish2DDrag : null,
              child: CustomPaint(
                size: Size(barW, wheelD),
                painter: _BuiValueBarPainter(
                  hue: _h,
                  saturation: _s,
                  value: _v,
                  theme: theme,
                  metrics: metrics,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSquareArea(
    BuiThemeData theme,
    BuiMetrics metrics,
    double totalWidth,
  ) {
    final scale = metrics.scale;
    final sqH = (128.0 * scale).roundToDouble();
    final hueH = (14.0 * scale).roundToDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Semantics(
          slider: true,
          label: 'Saturation and Value square',
          value: 'S ${_s.toStringAsFixed(2)}, V ${_v.toStringAsFixed(2)}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: widget.enabled
                ? (DragDownDetails d) {
                    _dragStartColor = _currentColor;
                    _updateSvSquare(d.localPosition, Size(totalWidth, sqH));
                  }
                : null,
            onPanUpdate: widget.enabled
                ? (DragUpdateDetails d) =>
                      _updateSvSquare(d.localPosition, Size(totalWidth, sqH))
                : null,
            onPanEnd: widget.enabled ? (_) => _finish2DDrag() : null,
            onPanCancel: widget.enabled ? _finish2DDrag : null,
            child: CustomPaint(
              size: Size(totalWidth, sqH),
              painter: _BuiSvSquarePainter(
                hue: _h,
                saturation: _s,
                value: _v,
                theme: theme,
                metrics: metrics,
              ),
            ),
          ),
        ),
        SizedBox(height: 6.0 * scale),
        Semantics(
          slider: true,
          label: 'Hue strip',
          value: _h.toStringAsFixed(3),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: widget.enabled
                ? (DragDownDetails d) {
                    _dragStartColor = _currentColor;
                    _updateHueBar(d.localPosition, totalWidth);
                  }
                : null,
            onPanUpdate: widget.enabled
                ? (DragUpdateDetails d) =>
                      _updateHueBar(d.localPosition, totalWidth)
                : null,
            onPanEnd: widget.enabled ? (_) => _finish2DDrag() : null,
            onPanCancel: widget.enabled ? _finish2DDrag : null,
            child: CustomPaint(
              size: Size(totalWidth, hueH),
              painter: _BuiHueStripPainter(
                hue: _h,
                theme: theme,
                metrics: metrics,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeTabs(BuiThemeData theme, BuiMetrics metrics) {
    const labels = <String>['RGB', 'HSV', 'HSL'];
    const modes = <_ColorTabMode>[
      _ColorTabMode.rgb,
      _ColorTabMode.hsv,
      _ColorTabMode.hsl,
    ];

    return SizedBox(
      height: metrics.unitDouble,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < 3; i++)
            Expanded(
              child: _BuiJoinedRadioSegment(
                label: labels[i],
                selected: _tab == modes[i],
                enabled: widget.enabled,
                corners: BuiCorners.forHorizontalSegment(i, 3),
                onTap: () => setState(() => _tab = modes[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChannelSliders(
    Color curCol,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final specs = <_ChannelSpec>[];
    switch (_tab) {
      case _ColorTabMode.rgb:
        specs.addAll(<_ChannelSpec>[
          _ChannelSpec(
            label: 'R',
            value: curCol.r,
            defaultValue: 1.0,
            onChanged: (double v, bool undo, Color? before) {
              _emitColorDirect(
                BuiColorMath.fromRgbaFloats(v, curCol.g, curCol.b, _a),
                recordUndo: undo,
                undoBefore: before,
              );
            },
          ),
          _ChannelSpec(
            label: 'G',
            value: curCol.g,
            defaultValue: 1.0,
            onChanged: (double v, bool undo, Color? before) {
              _emitColorDirect(
                BuiColorMath.fromRgbaFloats(curCol.r, v, curCol.b, _a),
                recordUndo: undo,
                undoBefore: before,
              );
            },
          ),
          _ChannelSpec(
            label: 'B',
            value: curCol.b,
            defaultValue: 1.0,
            onChanged: (double v, bool undo, Color? before) {
              _emitColorDirect(
                BuiColorMath.fromRgbaFloats(curCol.r, curCol.g, v, _a),
                recordUndo: undo,
                undoBefore: before,
              );
            },
          ),
        ]);
      case _ColorTabMode.hsv:
        specs.addAll(<_ChannelSpec>[
          _ChannelSpec(
            label: 'H',
            value: _h,
            defaultValue: 0.0,
            onChanged: (double v, bool undo, Color? before) {
              setState(() => _h = v.clamp(0.0, 1.0) % 1.0);
              _emitFromHsv(recordUndo: undo, undoBefore: before);
            },
          ),
          _ChannelSpec(
            label: 'S',
            value: _s,
            defaultValue: 0.0,
            onChanged: (double v, bool undo, Color? before) {
              setState(() => _s = v.clamp(0.0, 1.0));
              _emitFromHsv(recordUndo: undo, undoBefore: before);
            },
          ),
          _ChannelSpec(
            label: 'V',
            value: _v,
            defaultValue: 1.0,
            onChanged: (double v, bool undo, Color? before) {
              setState(() => _v = v.clamp(0.0, 1.0));
              _emitFromHsv(recordUndo: undo, undoBefore: before);
            },
          ),
        ]);
      case _ColorTabMode.hsl:
        specs.addAll(<_ChannelSpec>[
          _ChannelSpec(
            label: 'H',
            value: _h,
            defaultValue: 0.0,
            onChanged: (double v, bool undo, Color? before) {
              final nextH = v.clamp(0.0, 1.0) % 1.0;
              final rgb = BuiColorMath.hslToRgb(nextH, _hslS, _hslL);
              final hsv = BuiColorMath.rgbToHsvCompat(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                prevH: nextH,
                prevS: _s,
              );
              setState(() {
                _h = nextH;
                _s = hsv.$2;
                _v = hsv.$3;
              });
              final out = BuiColorMath.fromRgbaFloats(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                widget.alpha ? _a : 1.0,
              );
              if (undo) {
                _emitColorDirect(out, undoBefore: before);
              } else {
                widget.onChanged?.call(out);
              }
            },
          ),
          _ChannelSpec(
            label: 'S',
            value: _hslS,
            defaultValue: 0.0,
            onChanged: (double v, bool undo, Color? before) {
              final nextS = v.clamp(0.0, 1.0);
              final rgb = BuiColorMath.hslToRgb(_h, nextS, _hslL);
              final hsv = BuiColorMath.rgbToHsvCompat(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                prevH: _h,
                prevS: _s,
              );
              setState(() {
                _hslS = nextS;
                _s = hsv.$2;
                _v = hsv.$3;
              });
              final out = BuiColorMath.fromRgbaFloats(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                widget.alpha ? _a : 1.0,
              );
              if (undo) {
                _emitColorDirect(out, undoBefore: before);
              } else {
                widget.onChanged?.call(out);
              }
            },
          ),
          _ChannelSpec(
            label: 'L',
            value: _hslL,
            defaultValue: 1.0,
            onChanged: (double v, bool undo, Color? before) {
              final nextL = v.clamp(0.0, 1.0);
              final rgb = BuiColorMath.hslToRgb(_h, _hslS, nextL);
              final hsv = BuiColorMath.rgbToHsvCompat(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                prevH: _h,
                prevS: _s,
              );
              setState(() {
                _hslL = nextL;
                _s = hsv.$2;
                _v = hsv.$3;
              });
              final out = BuiColorMath.fromRgbaFloats(
                rgb.$1,
                rgb.$2,
                rgb.$3,
                widget.alpha ? _a : 1.0,
              );
              if (undo) {
                _emitColorDirect(out, undoBefore: before);
              } else {
                widget.onChanged?.call(out);
              }
            },
          ),
        ]);
    }

    if (widget.alpha) {
      specs.add(
        _ChannelSpec(
          label: 'A',
          value: _a,
          defaultValue: 1.0,
          onChanged: (double v, bool undo, Color? before) {
            setState(() => _a = v.clamp(0.0, 1.0));
            _emitFromHsv(recordUndo: undo, undoBefore: before);
          },
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < specs.length; i++)
          _BuiColorSliderRow(
            spec: specs[i],
            currentColorGetter: () => _currentColor,
            enabled: widget.enabled,
            corners: BuiCorners.forVerticalSegment(i, specs.length),
            suppressBottomEmboss: i < specs.length - 1,
          ),
      ],
    );
  }

  Widget _buildHexAndEyedropperRow(
    Color curCol,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final hexDisplay = BuiColorMath.formatHex(
      curCol,
      includeAlpha: widget.alpha,
    );
    final textStyle = BuiTypography.style(
      metrics: metrics,
      color: theme.textfield.textSelected,
    );

    return SizedBox(
      height: metrics.unitDouble,
      child: Row(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 6.0 * metrics.scale),
            child: Text(
              'Hex',
              style: BuiTypography.style(
                metrics: metrics,
                color: theme.text.withValues(alpha: 0.8),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              textField: true,
              enabled: widget.enabled,
              label: 'Hex color',
              value: hexDisplay,
              onTap: widget.enabled ? _beginHexEdit : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.enabled ? _beginHexEdit : null,
                child: CustomPaint(
                  painter: _BuiSimpleBoxPainter(
                    wcol: theme.textfield,
                    state: _editingHex
                        ? BuiWidgetState.selected
                        : BuiWidgetState.none,
                    corners: BuiCorners.left,
                    text: _editingHex ? null : hexDisplay,
                    textAlign: TextAlign.center,
                    theme: theme,
                    metrics: metrics,
                  ),
                  child: _editingHex
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: metrics.padX,
                            ),
                            child: Focus(
                              onKeyEvent: (FocusNode node, KeyEvent ev) {
                                if (ev is KeyDownEvent &&
                                    ev.logicalKey ==
                                        LogicalKeyboardKey.escape) {
                                  _commitHexEdit(apply: false);
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: EditableText(
                                controller: _hexController,
                                focusNode: _hexFocusNode,
                                style: textStyle,
                                cursorColor: theme.cursor,
                                backgroundCursorColor: theme.selection,
                                selectionColor: theme.selection,
                                textAlign: TextAlign.center,
                                onSubmitted: (_) => _commitHexEdit(apply: true),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            enabled: widget.enabled,
            label: 'Eyedropper',
            onTap: widget.enabled ? _startEyedropper : null,
            child: MouseRegion(
              cursor: widget.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: (_) => setState(() => _eyebtnHovered = true),
              onExit: (_) => setState(() => _eyebtnHovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.enabled ? _startEyedropper : null,
                child: SizedBox(
                  width: metrics.unitDouble,
                  height: metrics.unitDouble,
                  child: ListenableBuilder(
                    listenable: BuiIconCache.instance,
                    builder: (BuildContext context, _) {
                      return CustomPaint(
                        painter: _BuiSimpleBoxPainter(
                          wcol: theme.tool,
                          state:
                              (!widget.enabled
                                  ? BuiWidgetState.disabled
                                  : (_eyebtnHovered
                                        ? BuiWidgetState.hovered
                                        : BuiWidgetState.none)) |
                              (BuiScope.of(context).isEyedropperActive
                                  ? BuiWidgetState.selected
                                  : BuiWidgetState.none),
                          corners: BuiCorners.right,
                          icon: BuiIcons.eyedropper,
                          theme: theme,
                          metrics: metrics,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelSpec {
  const _ChannelSpec({
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double defaultValue;
  final void Function(double value, bool recordUndo, Color? undoBefore)
  onChanged;
}

class _BuiColorSliderRow extends StatefulWidget {
  const _BuiColorSliderRow({
    required this.spec,
    required this.currentColorGetter,
    required this.enabled,
    required this.corners,
    required this.suppressBottomEmboss,
  });

  final _ChannelSpec spec;
  final Color Function() currentColorGetter;
  final bool enabled;
  final int corners;
  final bool suppressBottomEmboss;

  @override
  State<_BuiColorSliderRow> createState() => _BuiColorSliderRowState();
}

class _BuiColorSliderRowState extends State<_BuiColorSliderRow>
    implements BuiHoveredValueTarget {
  bool _hovered = false;
  bool _editing = false;
  bool _dragging = false;
  double _dragAccum = 0.0;
  double _dragStartVal = 0.0;
  Color? _dragStartCol;

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  BuiScopeController? _scope;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode(debugLabel: 'BuiColorChannelEdit');
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _editing) {
        _commitInline(apply: true);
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
    if (_editing) {
      _scope?.endInlineEdit();
    }
    if (_hovered) {
      _scope?.hoverRegistry.exit(this);
    }
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  String? onHoverCopy() =>
      BuiFloatPrecision.formatForEdit(widget.spec.value, precision: 3);

  @override
  bool onHoverPaste(String text) {
    if (!widget.enabled) return false;
    final evaluated = BuiExprEvaluator.tryEvaluate(text);
    if (evaluated == null) return false;
    widget.spec.onChanged(
      evaluated.clamp(0.0, 1.0),
      true,
      widget.currentColorGetter(),
    );
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool get canResetToDefault => widget.enabled;

  @override
  bool onHoverResetToDefault() {
    if (!widget.enabled) return false;
    widget.spec.onChanged(
      widget.spec.defaultValue,
      true,
      widget.currentColorGetter(),
    );
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) {
    if (!widget.enabled) return false;
    final next = (widget.spec.value + steps * 0.01).clamp(0.0, 1.0);
    widget.spec.onChanged(next, true, widget.currentColorGetter());
    return true;
  }

  void _beginInline() {
    if (!widget.enabled || _editing) return;
    _controller.text = BuiFloatPrecision.formatForEdit(
      widget.spec.value,
      precision: 3,
    );
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    BuiScope.read(context).beginInlineEdit();
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) {
        _focusNode.requestFocus();
      }
    });
  }

  void _commitInline({required bool apply}) {
    if (!_editing) return;
    BuiScope.read(context).endInlineEdit();
    final text = _controller.text;
    setState(() => _editing = false);
    if (!apply) return;
    final val = BuiExprEvaluator.tryEvaluate(
      text,
      parameters: <String, double>{'x': widget.spec.value},
    );
    if (val != null) {
      widget.spec.onChanged(
        val.clamp(0.0, 1.0),
        true,
        widget.currentColorGetter(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final valStr = BuiFloatPrecision.formatValue(
      widget.spec.value,
      precision: 3,
    );
    final incStr = BuiFloatPrecision.formatValue(
      (widget.spec.value + 0.05).clamp(0.0, 1.0),
      precision: 3,
    );
    final decStr = BuiFloatPrecision.formatValue(
      (widget.spec.value - 0.05).clamp(0.0, 1.0),
      precision: 3,
    );

    return Semantics(
      slider: !_editing,
      textField: _editing,
      enabled: widget.enabled,
      label: widget.spec.label,
      value: valStr,
      increasedValue: widget.enabled ? incStr : null,
      decreasedValue: widget.enabled ? decStr : null,
      onIncrease: widget.enabled
          ? () => widget.spec.onChanged(
              (widget.spec.value + 0.05).clamp(0.0, 1.0),
              true,
              widget.currentColorGetter(),
            )
          : null,
      onDecrease: widget.enabled
          ? () => widget.spec.onChanged(
              (widget.spec.value - 0.05).clamp(0.0, 1.0),
              true,
              widget.currentColorGetter(),
            )
          : null,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.resizeLeftRight
            : SystemMouseCursors.basic,
        onEnter: (_) {
          setState(() => _hovered = true);
          BuiScope.read(context).hoverRegistry.enter(this);
        },
        onExit: (_) {
          setState(() => _hovered = false);
          BuiScope.read(context).hoverRegistry.exit(this);
        },
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final width = math.max(1.0, constraints.maxWidth);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onSecondaryTapUp: (TapUpDetails d) {
                BuiScope.read(context).showValueContextMenu(
                  context: context,
                  globalPosition: d.globalPosition,
                  target: this,
                );
              },
              onHorizontalDragStart: widget.enabled && !_editing
                  ? (DragStartDetails d) {
                      _dragging = false;
                      _dragAccum = 0.0;
                      _dragStartVal = widget.spec.value;
                      _dragStartCol = widget.currentColorGetter();
                    }
                  : null,
              onHorizontalDragUpdate: widget.enabled && !_editing
                  ? (DragUpdateDetails d) {
                      _dragAccum += d.delta.dx.abs();
                      if (!_dragging && _dragAccum >= metrics.dragThreshold) {
                        setState(() => _dragging = true);
                      }
                      if (_dragging) {
                        final hw = HardwareKeyboard.instance;
                        final precision = hw.isShiftPressed ? 0.1 : 1.0;
                        var next =
                            (_dragStartVal + (d.delta.dx / width) * precision)
                                .clamp(0.0, 1.0);
                        _dragStartVal = next;
                        if (hw.isControlPressed || hw.isMetaPressed) {
                          next = (next * 10.0).round() / 10.0;
                        }
                        widget.spec.onChanged(next, false, null);
                      }
                    }
                  : null,
              onHorizontalDragEnd: widget.enabled && !_editing
                  ? (_) {
                      final wasDrag = _dragging;
                      setState(() => _dragging = false);
                      final startCol = _dragStartCol;
                      _dragStartCol = null;
                      if (wasDrag && startCol != null) {
                        widget.spec.onChanged(
                          widget.spec.value,
                          true,
                          startCol,
                        );
                      }
                    }
                  : null,
              onTap: widget.enabled && !_editing ? _beginInline : null,
              child: SizedBox(
                height: metrics.unitDouble,
                child: CustomPaint(
                  painter: _BuiChannelSliderPainter(
                    label: widget.spec.label,
                    valueText: valStr,
                    factor: widget.spec.value,
                    hovered: _hovered,
                    editing: _editing,
                    dragging: _dragging,
                    enabled: widget.enabled,
                    corners: widget.corners,
                    suppressBottomEmboss: widget.suppressBottomEmboss,
                    theme: theme,
                    metrics: metrics,
                  ),
                  child: _editing
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: metrics.numPadX,
                            ),
                            child: Focus(
                              onKeyEvent: (FocusNode node, KeyEvent ev) {
                                if (ev is KeyDownEvent &&
                                    ev.logicalKey ==
                                        LogicalKeyboardKey.escape) {
                                  _commitInline(apply: false);
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: EditableText(
                                controller: _controller,
                                focusNode: _focusNode,
                                style: BuiTypography.style(
                                  metrics: metrics,
                                  color: theme.numslider.textSelected,
                                ),
                                cursorColor: theme.cursor,
                                backgroundCursorColor: theme.selection,
                                selectionColor: theme.selection,
                                textAlign: TextAlign.center,
                                onSubmitted: (_) => _commitInline(apply: true),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BuiJoinedRadioSegment extends StatefulWidget {
  const _BuiJoinedRadioSegment({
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
  State<_BuiJoinedRadioSegment> createState() => _BuiJoinedRadioSegmentState();
}

class _BuiJoinedRadioSegmentState extends State<_BuiJoinedRadioSegment> {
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
      label: widget.label,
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
            painter: _BuiSimpleBoxPainter(
              wcol: theme.radio,
              state: state,
              corners: widget.corners,
              text: widget.label,
              textAlign: TextAlign.center,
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

class _BuiChannelSliderPainter extends CustomPainter {
  const _BuiChannelSliderPainter({
    required this.label,
    required this.valueText,
    required this.factor,
    required this.hovered,
    required this.editing,
    required this.dragging,
    required this.enabled,
    required this.corners,
    required this.suppressBottomEmboss,
    required this.theme,
    required this.metrics,
  });

  final String label;
  final String valueText;
  final double factor;
  final bool hovered;
  final bool editing;
  final bool dragging;
  final bool enabled;
  final int corners;
  final bool suppressBottomEmboss;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    var state = BuiWidgetState.none;
    if (!enabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (hovered) state |= BuiWidgetState.hovered;
      if (editing || dragging) state |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      state |= BuiWidgetState.suppressBottomEmboss;
    }

    if (editing) {
      BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.numslider,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
      );
      return;
    }

    final resolved = BuiWidgetPainter.paintSliderWithFill(
      canvas,
      rect,
      factor: factor,
      wcol: theme.numslider,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final pad = metrics.numPadX;
    final inner = Rect.fromLTWH(
      pad,
      0,
      math.max(0.0, size.width - pad * 2.0),
      size.height,
    );
    BuiTypography.paintText(
      canvas,
      label,
      inner,
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.left,
    );
    BuiTypography.paintText(
      canvas,
      valueText,
      inner,
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(_BuiChannelSliderPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.valueText != valueText ||
      oldDelegate.factor != factor ||
      oldDelegate.hovered != hovered ||
      oldDelegate.editing != editing ||
      oldDelegate.dragging != dragging ||
      oldDelegate.enabled != enabled ||
      oldDelegate.corners != corners ||
      oldDelegate.suppressBottomEmboss != suppressBottomEmboss ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiSimpleBoxPainter extends CustomPainter {
  const _BuiSimpleBoxPainter({
    required this.wcol,
    required this.state,
    required this.corners,
    required this.theme,
    required this.metrics,
    this.text,
    this.textAlign = TextAlign.left,
    this.icon,
  });

  final BuiWidgetColors wcol;
  final int state;
  final int corners;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final String? text;
  final TextAlign textAlign;
  final Object? icon;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: wcol,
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
      );
    } else if (text != null && text!.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        text!,
        Rect.fromLTWH(
          metrics.padX,
          0,
          math.max(0.0, size.width - metrics.padX * 2.0),
          size.height,
        ),
        metrics: metrics,
        color: resolved.text,
        align: textAlign,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiSimpleBoxPainter oldDelegate) =>
      oldDelegate.wcol != wcol ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiHsvWheelPainter extends CustomPainter {
  const _BuiHsvWheelPainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.theme,
    required this.metrics,
  });

  final double hue;
  final double saturation;
  final double value;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  static const List<Color> _hsvStops = <Color>[
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  static const List<double> _hsvColorStops = <double>[
    0.0,
    1.0 / 6.0,
    2.0 / 6.0,
    3.0 / 6.0,
    4.0 / 6.0,
    5.0 / 6.0,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * 0.5 - metrics.px;
    if (radius <= 1.0) return;

    final wheelRect = Rect.fromCircle(center: center, radius: radius);

    // 1. Hue sweep (Red at bottom `+Y`, matching `gpu_raster.c`).
    final sweepShader = const SweepGradient(
      transform: GradientRotation(math.pi * 0.5),
      colors: _hsvStops,
      stops: _hsvColorStops,
    ).createShader(wheelRect);
    canvas.drawCircle(center, radius, Paint()..shader = sweepShader);

    // 2. White radial desaturation toward center.
    final satShader = const RadialGradient(
      colors: <Color>[Color(0xFFFFFFFF), Color(0x00FFFFFF)],
    ).createShader(wheelRect);
    canvas.drawCircle(center, radius, Paint()..shader = satShader);

    // 3. Value luminance darkening.
    final darkAlpha = (1.0 - value.clamp(0.0, 1.0)).clamp(0.0, 1.0);
    if (darkAlpha > 0.001) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Color.from(alpha: darkAlpha, red: 0, green: 0, blue: 0),
      );
    }

    // 4. Crisp outline ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x88000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );

    // 5. Dual-ring cursor dot.
    final theta = hue * 2.0 * math.pi + math.pi * 0.5;
    final rCur = saturation.clamp(0.0, 1.0) * radius;
    final cur = Offset(
      center.dx + math.cos(theta) * rCur,
      center.dy + math.sin(theta) * rCur,
    );
    _paintPickerDot(canvas, cur, metrics.scale);
  }

  @override
  bool shouldRepaint(_BuiHsvWheelPainter oldDelegate) =>
      oldDelegate.hue != hue ||
      oldDelegate.saturation != saturation ||
      oldDelegate.value != value ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiValueBarPainter extends CustomPainter {
  const _BuiValueBarPainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.theme,
    required this.metrics,
  });

  final double hue;
  final double saturation;
  final double value;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(metrics.px * 0.5),
      Radius.circular(3.0 * metrics.scale),
    );
    final topRgb = BuiColorMath.hsvToRgb(hue, saturation, 1.0);
    final topCol = BuiColorMath.fromRgbaFloats(topRgb.$1, topRgb.$2, topRgb.$3);

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          <Color>[topCol, const Color(0xFF000000)],
        ),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = theme.box.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );

    final y = ((1.0 - value.clamp(0.0, 1.0)) * size.height).clamp(
      2.0 * metrics.scale,
      size.height - 2.0 * metrics.scale,
    );
    final marker = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, y),
        width: size.width,
        height: 4.0 * metrics.scale,
      ),
      Radius.circular(2.0 * metrics.scale),
    );
    canvas.drawRRect(
      marker,
      Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * metrics.scale,
    );
    canvas.drawRRect(
      marker,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * metrics.scale,
    );
  }

  @override
  bool shouldRepaint(_BuiValueBarPainter oldDelegate) =>
      oldDelegate.hue != hue ||
      oldDelegate.saturation != saturation ||
      oldDelegate.value != value ||
      oldDelegate.metrics != metrics;
}

class _BuiSvSquarePainter extends CustomPainter {
  const _BuiSvSquarePainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.theme,
    required this.metrics,
  });

  final double hue;
  final double saturation;
  final double value;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(metrics.px * 0.5),
      Radius.circular(3.0 * metrics.scale),
    );
    final pureRgb = BuiColorMath.hsvToRgb(hue, 1.0, 1.0);
    final pureCol = BuiColorMath.fromRgbaFloats(
      pureRgb.$1,
      pureRgb.$2,
      pureRgb.$3,
    );

    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          <Color>[const Color(0xFFFFFFFF), pureCol],
        ),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          <Color>[const Color(0x00000000), const Color(0xFF000000)],
        ),
    );
    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = theme.box.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );

    final cur = Offset(
      saturation.clamp(0.0, 1.0) * size.width,
      (1.0 - value.clamp(0.0, 1.0)) * size.height,
    );
    _paintPickerDot(canvas, cur, metrics.scale);
  }

  @override
  bool shouldRepaint(_BuiSvSquarePainter oldDelegate) =>
      oldDelegate.hue != hue ||
      oldDelegate.saturation != saturation ||
      oldDelegate.value != value ||
      oldDelegate.metrics != metrics;
}

class _BuiHueStripPainter extends CustomPainter {
  const _BuiHueStripPainter({
    required this.hue,
    required this.theme,
    required this.metrics,
  });

  final double hue;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(metrics.px * 0.5),
      Radius.circular(3.0 * metrics.scale),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          _BuiHsvWheelPainter._hsvStops,
          _BuiHsvWheelPainter._hsvColorStops,
        ),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = theme.box.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px,
    );

    final x = (hue.clamp(0.0, 1.0) * size.width).clamp(
      2.0 * metrics.scale,
      size.width - 2.0 * metrics.scale,
    );
    final marker = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(x, size.height * 0.5),
        width: 4.0 * metrics.scale,
        height: size.height,
      ),
      Radius.circular(2.0 * metrics.scale),
    );
    canvas.drawRRect(
      marker,
      Paint()
        ..color = const Color(0xFF000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * metrics.scale,
    );
    canvas.drawRRect(
      marker,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * metrics.scale,
    );
  }

  @override
  bool shouldRepaint(_BuiHueStripPainter oldDelegate) =>
      oldDelegate.hue != hue || oldDelegate.metrics != metrics;
}

void _paintPickerDot(Canvas canvas, Offset center, double scale) {
  final r = 4.2 * scale;
  canvas.drawCircle(
    center,
    r + 1.0 * scale,
    Paint()
      ..color = const Color(0xCC000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * scale,
  );
  canvas.drawCircle(
    center,
    r,
    Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * scale,
  );
}
