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

import '../core/bui_hover_registry.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender file/directory path control (`PathField` in `templates.py`).
///
/// Renders a joined stitched `[Text input | FILE_FOLDER icon button]` row
/// (`BuiCorners.left` + `BuiCorners.right`), optionally preceded by [label].
class BuiPathField extends StatefulWidget {
  const BuiPathField({
    super.key,
    this.label = '',
    required this.value,
    this.onChanged,
    this.onBrowse,
    this.directory = false,
    this.placeholder = '',
    this.enabled = true,
    this.defaultValue = '',
  });

  final String label;
  final String value;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onBrowse;
  final bool directory;
  final String placeholder;
  final bool enabled;
  final String defaultValue;

  static const int _maxPathChars = 4096;

  static String _sanitizePath(String input) {
    if (input.isEmpty) return '';
    final bounded = input.length > _maxPathChars
        ? input.substring(0, _maxPathChars)
        : input;
    return String.fromCharCodes(
      bounded.runes.where((int r) => r != 0 && r != 0x0A && r != 0x0D),
    );
  }

  @override
  State<BuiPathField> createState() => _BuiPathFieldState();
}

class _BuiPathFieldState extends State<BuiPathField>
    implements BuiHoveredValueTarget {
  bool _editing = false;
  bool _inputHovered = false;
  bool _inputFocused = false;
  bool _browseHovered = false;
  bool _browsePressed = false;
  bool _browseFocused = false;

  late final TextEditingController _controller;
  late final FocusNode _editFocusNode;
  final Object _undoCoalesceKey = Object();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _editFocusNode = FocusNode(debugLabel: 'BuiPathFieldEdit');
    _editFocusNode.addListener(_onEditFocusChanged);
  }

  BuiScopeController? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiPathField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && widget.value != oldWidget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    if (_editing) {
      _scope?.endInlineEdit();
    }
    if (_inputHovered) {
      _scope?.hoverRegistry.exit(this);
    }
    _scope?.cancelTooltip(this);
    _editFocusNode.removeListener(_onEditFocusChanged);
    _editFocusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => widget.value;

  @override
  bool onHoverPaste(String text) {
    if (!widget.enabled || widget.onChanged == null) return false;
    final clean = BuiPathField._sanitizePath(text);
    if (clean == widget.value) return true;
    _emitChange(clean);
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool onHoverResetToDefault() {
    if (!widget.enabled || widget.onChanged == null) return false;
    if (widget.value == widget.defaultValue) return false;
    _emitChange(widget.defaultValue);
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) => false;

  @override
  bool get canResetToDefault =>
      widget.enabled &&
      widget.onChanged != null &&
      widget.value != widget.defaultValue;

  // ---------------------------------------------------------------------------
  // Inline Editing & Browse
  // ---------------------------------------------------------------------------

  void _emitChange(String next) {
    final prev = widget.value;
    if (prev == next || widget.onChanged == null) return;
    BuiScope.read(context).undoStack.recordChange<String>(
      label: widget.label.isNotEmpty ? widget.label : 'Edit Path',
      before: prev,
      after: next,
      coalesceKey: _undoCoalesceKey,
      apply: (String v) => widget.onChanged?.call(v),
    );
    widget.onChanged!(next);
  }

  void _beginEdit() {
    if (!widget.enabled || _editing) return;
    _controller.text = widget.value;
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    BuiScope.read(context).beginInlineEdit();
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) {
        _editFocusNode.requestFocus();
      }
    });
  }

  void _commitEdit({required bool apply}) {
    if (!_editing) return;
    BuiScope.read(context).endInlineEdit();
    final raw = _controller.text;
    setState(() => _editing = false);
    if (!apply) return;
    final clean = BuiPathField._sanitizePath(raw);
    if (clean != widget.value) {
      _emitChange(clean);
    }
  }

  void _onEditFocusChanged() {
    if (!_editFocusNode.hasFocus && _editing) {
      _commitEdit(apply: true);
    }
  }

  void _handleBrowse() {
    if (!widget.enabled || widget.onBrowse == null) return;
    if (_editing) {
      _commitEdit(apply: true);
    }
    BuiScope.read(context).cancelTooltip(this);
    widget.onBrowse!();
  }

  Rect? _browseGlobalRect(BuildContext btnContext) {
    final ro = btnContext.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final suppressBottom = BuiStitchScope.suppressBottomEmbossOf(context);

    final leftCorners = parentCorners & BuiCorners.left;
    final rightCorners = parentCorners & BuiCorners.right;

    final semanticInputLabel = widget.label.isNotEmpty
        ? widget.label
        : (widget.directory ? 'Directory path' : 'File path');
    final browseLabel = widget.directory ? 'Browse directory' : 'Browse file';
    final browseTooltip = widget.directory
        ? 'Open directory browser'
        : 'Open file browser';

    final stitchedPair = Row(
      children: <Widget>[
        Expanded(
          child: _buildTextInput(
            corners: leftCorners,
            suppressBottom: suppressBottom,
            semanticLabel: semanticInputLabel,
            theme: theme,
            metrics: metrics,
            focusMode: focusMode,
          ),
        ),
        SizedBox(
          width: metrics.unitDouble,
          height: metrics.unitDouble,
          child: _buildBrowseButton(
            corners: rightCorners,
            suppressBottom: suppressBottom,
            semanticLabel: browseLabel,
            tooltip: browseTooltip,
            theme: theme,
            metrics: metrics,
            focusMode: focusMode,
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final fallbackWidth = 10.0 * metrics.unit;
        if (widget.label.isEmpty) {
          return SizedBox(
            width: constraints.hasBoundedWidth ? null : fallbackWidth,
            height: metrics.unitDouble,
            child: stitchedPair,
          );
        }

        return SizedBox(
          width: constraints.hasBoundedWidth ? null : fallbackWidth * 1.35,
          height: metrics.unitDouble,
          child: Row(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(right: metrics.columnSpace),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: widget.enabled
                        ? theme.text
                        : theme.text.withValues(alpha: 0.5),
                  ),
                ),
              ),
              Expanded(child: stitchedPair),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextInput({
    required int corners,
    required bool suppressBottom,
    required String semanticLabel,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    var state = BuiWidgetState.none;
    if (!widget.enabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (_editing) state |= BuiWidgetState.selected;
      if (_inputHovered && !_editing) state |= BuiWidgetState.hovered;
    }
    if (suppressBottom) {
      state |= BuiWidgetState.suppressBottomEmboss;
    }

    final editStyle = BuiTypography.style(
      metrics: metrics,
      color: theme.textfield.textSelected,
    );

    return Semantics(
      textField: true,
      enabled: widget.enabled,
      label: semanticLabel,
      value: widget.value,
      hint: widget.value.isEmpty && widget.placeholder.isNotEmpty
          ? widget.placeholder
          : null,
      onTap: widget.enabled ? _beginEdit : null,
      child: Focus(
        canRequestFocus:
            widget.enabled &&
            !_editing &&
            focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) {
          if (!_editing) {
            setState(() => _inputFocused = f);
          }
        },
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (_editing || !widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.enter ||
              ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
              ev.logicalKey == LogicalKeyboardKey.f2) {
            _beginEdit();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.text
              : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _inputHovered = true);
            if (widget.enabled) {
              BuiScope.read(context).hoverRegistry.enter(this);
            }
          },
          onExit: (_) {
            setState(() => _inputHovered = false);
            BuiScope.read(context).hoverRegistry.exit(this);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? _beginEdit : null,
            onSecondaryTapUp: (TapUpDetails d) {
              BuiScope.read(context).showValueContextMenu(
                context: context,
                globalPosition: d.globalPosition,
                target: this,
              );
            },
            child: CustomPaint(
              painter: _BuiPathInputPainter(
                value: _editing ? '' : widget.value,
                placeholder: _editing ? '' : widget.placeholder,
                state: state,
                corners: corners,
                focused:
                    !_editing &&
                    _inputFocused &&
                    focusMode == BuiFocusMode.fullAccessible,
                theme: theme,
                metrics: metrics,
              ),
              child: _editing
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: metrics.padX),
                        child: Focus(
                          onKeyEvent: (FocusNode node, KeyEvent ev) {
                            if (ev is KeyDownEvent &&
                                ev.logicalKey == LogicalKeyboardKey.escape) {
                              _commitEdit(apply: false);
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          },
                          child: EditableText(
                            controller: _controller,
                            focusNode: _editFocusNode,
                            style: editStyle,
                            cursorColor: theme.cursor,
                            backgroundCursorColor: theme.selection,
                            selectionColor: theme.selection,
                            onSubmitted: (_) => _commitEdit(apply: true),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrowseButton({
    required int corners,
    required bool suppressBottom,
    required String semanticLabel,
    required String tooltip,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    final btnEnabled = widget.enabled && widget.onBrowse != null;
    var state = BuiWidgetState.none;
    if (!btnEnabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (_browsePressed) state |= BuiWidgetState.selected;
      if (_browseHovered) state |= BuiWidgetState.hovered;
    }
    if (suppressBottom) {
      state |= BuiWidgetState.suppressBottomEmboss;
    }

    return Builder(
      builder: (BuildContext btnContext) {
        return Semantics(
          button: true,
          enabled: btnEnabled,
          label: semanticLabel,
          onTap: btnEnabled ? _handleBrowse : null,
          child: Focus(
            canRequestFocus:
                btnEnabled && focusMode == BuiFocusMode.fullAccessible,
            onFocusChange: (bool f) => setState(() => _browseFocused = f),
            onKeyEvent: (FocusNode node, KeyEvent ev) {
              if (!btnEnabled || ev is! KeyDownEvent) {
                return KeyEventResult.ignored;
              }
              if (ev.logicalKey == LogicalKeyboardKey.enter ||
                  ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
                  ev.logicalKey == LogicalKeyboardKey.space) {
                _handleBrowse();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: MouseRegion(
              cursor: btnEnabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: (_) {
                setState(() => _browseHovered = true);
                if (btnEnabled) {
                  final rect = _browseGlobalRect(btnContext);
                  if (rect != null) {
                    BuiScope.read(context).scheduleTooltip(
                      owner: this,
                      anchorGlobalRect: rect,
                      text: tooltip,
                    );
                  }
                }
              },
              onExit: (_) {
                setState(() {
                  _browseHovered = false;
                  _browsePressed = false;
                });
                BuiScope.read(context).cancelTooltip(this);
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: btnEnabled
                    ? (_) => setState(() => _browsePressed = true)
                    : null,
                onTapUp: btnEnabled
                    ? (_) {
                        setState(() => _browsePressed = false);
                        _handleBrowse();
                      }
                    : null,
                onTapCancel: btnEnabled
                    ? () => setState(() => _browsePressed = false)
                    : null,
                child: ListenableBuilder(
                  listenable: BuiIconCache.instance,
                  builder: (BuildContext context, _) {
                    return CustomPaint(
                      size: Size.square(metrics.unitDouble),
                      painter: _BuiPathBrowsePainter(
                        state: state,
                        corners: corners,
                        focused:
                            _browseFocused &&
                            focusMode == BuiFocusMode.fullAccessible,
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
      },
    );
  }
}

class _BuiPathInputPainter extends CustomPainter {
  const _BuiPathInputPainter({
    required this.value,
    required this.placeholder,
    required this.state,
    required this.corners,
    required this.focused,
    required this.theme,
    required this.metrics,
  });

  final String value;
  final String placeholder;
  final int state;
  final int corners;
  final bool focused;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final textBounds = Rect.fromLTWH(
      metrics.padX,
      0.0,
      math.max(0.0, size.width - metrics.padX * 2.0),
      size.height,
    );

    if (value.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        value,
        textBounds,
        metrics: metrics,
        color: resolved.text,
      );
    } else if (placeholder.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        placeholder,
        textBounds,
        metrics: metrics,
        color: resolved.text.withValues(alpha: resolved.text.a * 0.45),
      );
    }

    if (focused) {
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
  bool shouldRepaint(_BuiPathInputPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.placeholder != placeholder ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.focused != focused ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiPathBrowsePainter extends CustomPainter {
  const _BuiPathBrowsePainter({
    required this.state,
    required this.corners,
    required this.focused,
    required this.theme,
    required this.metrics,
  });

  final int state;
  final int corners;
  final bool focused;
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

    final disabled = (state & BuiWidgetState.disabled) != 0;
    BuiIconPainter.paint(
      canvas,
      icon: BuiIcons.fileFolder,
      center: rect.center,
      size: metrics.iconSize,
      themeTextColor: resolved.text,
      opacity: disabled ? 0.5 : 1.0,
    );

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.tool.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiPathBrowsePainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.focused != focused ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
