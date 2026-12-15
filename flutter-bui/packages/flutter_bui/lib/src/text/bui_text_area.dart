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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Multi-line Blender text editor / viewer (`theme.textfield`) supporting
/// scrollable lines, optional word wrapping, rich [spans] display when
/// [readOnly] is `true`, and coalesced undo recording.
class BuiTextArea extends StatefulWidget {
  const BuiTextArea({
    super.key,
    this.value = '',
    this.rows = 4,
    this.placeholder = '',
    this.readOnly = false,
    this.wordWrap = true,
    this.spans,
    this.enabled = true,
    this.onChanged,
    this.tooltip,
  });

  final String value;
  final int rows;
  final String placeholder;
  final bool readOnly;
  final bool wordWrap;

  /// Optional rich styled spans rendered when [readOnly] is `true` (or when
  /// displaying syntax-highlighted/log output).
  final List<TextSpan>? spans;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final String? tooltip;

  @override
  State<BuiTextArea> createState() => _BuiTextAreaState();
}

class _BuiTextAreaState extends State<BuiTextArea>
    with BuiHoverTooltipMixin<BuiTextArea> {
  late final FocusNode _focusNode;
  late final TextEditingController _controller;
  late final ScrollController _verticalScrollController;
  late final ScrollController _horizontalScrollController;

  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;
  bool _inlineRegistered = false;
  String _lastEmitted = '';

  bool get _canEdit =>
      widget.enabled && !widget.readOnly && widget.spans == null;

  @override
  void initState() {
    super.initState();
    _lastEmitted = widget.value;
    _controller = TextEditingController(text: widget.value);
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
    _focusNode = FocusNode(debugLabel: 'BuiTextArea')
      ..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registeredScope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiTextArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      final prevSel = _controller.selection;
      final clamped = prevSel.isValid
          ? prevSel.extentOffset.clamp(0, widget.value.length)
          : widget.value.length;
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: clamped),
      );
      _lastEmitted = widget.value;
    }
    if (!_canEdit && _inlineRegistered) {
      _registeredScope?.endInlineEdit();
      _inlineRegistered = false;
    }
  }

  @override
  void dispose() {
    if (_inlineRegistered) {
      _registeredScope?.endInlineEdit();
      _inlineRegistered = false;
    }
    _registeredScope?.cancelTooltip(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _controller.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
    final scope = BuiScope.read(context);
    if (hasFocus && _canEdit && !_inlineRegistered) {
      scope.beginInlineEdit();
      _inlineRegistered = true;
    } else if (!hasFocus && _inlineRegistered) {
      scope.endInlineEdit();
      _inlineRegistered = false;
    }
  }

  void _handleTextChanged(String nextText) {
    if (!_canEdit) return;
    setState(() {});
    final cb = widget.onChanged;
    if (cb == null || nextText == _lastEmitted) return;
    final before = _lastEmitted;
    _lastEmitted = nextText;
    BuiScope.read(context).undoStack.recordChange<String>(
      label: 'Edit Text Area',
      before: before,
      after: nextText,
      apply: cb,
      coalesceKey: this,
    );
    cb(nextText);
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    setState(() => _hovered = true);
    if (!_focused) {
      scheduleWidgetTooltip(widget.tooltip);
    }
  }

  void _handleMouseExit(PointerExitEvent event) {
    cancelWidgetTooltip();
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final effectiveRows = math.max(1, widget.rows);
    final boxHeight = effectiveRows * metrics.lineHeight + metrics.padX * 1.25;
    final naturalWidth = 12.0 * metrics.unitDouble;

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered && !_focused) {
        stateBits |= BuiWidgetState.hovered;
      }
      if (_focused && _canEdit) {
        stateBits |= BuiWidgetState.selected;
      }
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final resolved = BuiWidgetPainter.resolveColors(
      theme.textfield,
      theme,
      stateBits,
      keepShadeOrderOnSelect: true,
    );

    final baseStyle = BuiTypography.style(
      metrics: metrics,
      color: resolved.text,
    );

    final showFocusRing =
        _focused &&
        !_canEdit &&
        focusMode == BuiFocusMode.fullAccessible &&
        widget.enabled;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : naturalWidth;

        Widget viewportContent;
        if (widget.spans != null) {
          Widget rich = RichText(
            softWrap: widget.wordWrap,
            text: TextSpan(style: baseStyle, children: widget.spans),
          );
          if (!widget.wordWrap) {
            rich = SingleChildScrollView(
              controller: _horizontalScrollController,
              scrollDirection: Axis.horizontal,
              child: rich,
            );
          }
          viewportContent = SingleChildScrollView(
            controller: _verticalScrollController,
            child: rich,
          );
        } else {
          Widget editor = EditableText(
            controller: _controller,
            focusNode: _focusNode,
            readOnly: !_canEdit,
            onChanged: _handleTextChanged,
            scrollController: _verticalScrollController,
            style: baseStyle,
            cursorColor: theme.cursor,
            backgroundCursorColor: const Color(0x00000000),
            selectionColor: theme.selection,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
          );
          if (!widget.wordWrap) {
            editor = SingleChildScrollView(
              controller: _horizontalScrollController,
              scrollDirection: Axis.horizontal,
              child: IntrinsicWidth(stepWidth: effectiveWidth, child: editor),
            );
          }
          viewportContent = Stack(
            alignment: Alignment.topLeft,
            children: <Widget>[
              if (_controller.text.isEmpty && widget.placeholder.isNotEmpty)
                IgnorePointer(
                  child: Text(
                    widget.placeholder,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: resolved.text.withValues(
                        alpha: resolved.text.a * 0.45,
                      ),
                    ),
                  ),
                ),
              editor,
            ],
          );
        }

        final scrollbarThumb = theme.scroll.item.withValues(
          alpha: (theme.scroll.item.a * 0.75).clamp(0.2, 1.0),
        );

        final body = CustomPaint(
          painter: _BuiTextAreaBoxPainter(
            theme: theme,
            metrics: metrics,
            state: stateBits,
            corners: corners,
            showFocusRing: showFocusRing,
          ),
          child: SizedBox(
            width: effectiveWidth,
            height: boxHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                math.max(
                  0.0,
                  theme.textfield.roundness * metrics.unit - metrics.px,
                ),
              ),
              child: RawScrollbar(
                controller: _verticalScrollController,
                thumbColor: scrollbarThumb,
                radius: Radius.circular(2.0 * metrics.scale),
                thickness: 5.0 * metrics.scale,
                padding: EdgeInsets.all(2.0 * metrics.scale),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.padX,
                    vertical: metrics.padX * 0.5,
                  ),
                  child: viewportContent,
                ),
              ),
            ),
          ),
        );

        final interactive = MouseRegion(
          cursor: !widget.enabled
              ? SystemMouseCursors.basic
              : (_canEdit ? SystemMouseCursors.text : SystemMouseCursors.basic),
          onEnter: _handleMouseEnter,
          onExit: _handleMouseExit,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _canEdit ? () => _focusNode.requestFocus() : null,
            child: body,
          ),
        );

        return Semantics(
          textField: true,
          multiline: true,
          readOnly: widget.readOnly || widget.spans != null,
          enabled: widget.enabled,
          value: widget.spans != null ? widget.value : _controller.text,
          label: widget.placeholder.isNotEmpty ? widget.placeholder : null,
          child: interactive,
        );
      },
    );
  }
}

class _BuiTextAreaBoxPainter extends CustomPainter {
  const _BuiTextAreaBoxPainter({
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      keepShadeOrderOnSelect: true,
    );

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.textfield.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiTextAreaBoxPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
