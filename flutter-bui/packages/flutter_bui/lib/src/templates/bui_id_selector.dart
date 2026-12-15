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
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../menus/bui_menu_button.dart';
import '../menus/bui_menu_item.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../theme/bui_widget_colors.dart';
import '../typography/bui_typography.dart';

/// Blender `template_ID` datablock selector bar (`IDSelector` in `templates.py`).
///
/// - When [value] is `null` or empty, renders `[Icon Browse Dropdown | + New]`.
/// - When [value] is non-empty, renders the joined stitched bar:
///   `[Icon Browse Dropdown | Text Rename Field | UserCount? | FakeUser Shield | Duplicate | Unlink]`.
class BuiIdSelector extends StatefulWidget {
  const BuiIdSelector({
    super.key,
    this.items = const <String>[],
    this.value,
    this.icon,
    this.fakeUser = false,
    this.userCount = 1,
    this.onChanged,
    this.onNew,
    this.onDuplicate,
    this.onUnlink,
    this.onFakeUserChanged,
    this.enabled = true,
    this.newLabel = 'New',
  });

  /// Available datablock names shown in the browse dropdown.
  final List<String> items;

  /// Active datablock name, or `null` / empty when unlinked.
  final String? value;

  /// Datablock type icon (`BuiIcons.materialData`, `'MATERIAL'`, etc.).
  final Object? icon;

  /// Whether this datablock is protected with a Fake User (`FAKE_USER_ON`).
  final bool fakeUser;

  /// Reference count; when `> 1`, displays the multi-user count badge segment.
  final int userCount;

  /// Invoked when an existing datablock is selected, renamed, duplicated, or
  /// unlinked (`null`).
  final ValueChanged<String?>? onChanged;

  /// Invoked when the `+ New` button is pressed while unlinked.
  final VoidCallback? onNew;

  /// Invoked with the auto-incremented name (e.g. `'Material.001'`) when
  /// duplicating the active datablock.
  final ValueChanged<String>? onDuplicate;

  /// Invoked when the `Unlink` (`X`) button is pressed.
  final VoidCallback? onUnlink;

  /// Invoked when the Fake User shield toggle is clicked.
  final ValueChanged<bool>? onFakeUserChanged;

  final bool enabled;
  final String newLabel;

  /// Computes Blender's unique `.001` auto-incremented duplicate name
  /// (`'Material'` -> `'Material.001'`, `'Material.001'` -> `'Material.002'`),
  /// skipping any names already present in [existing].
  static String nextDuplicateName(
    String currentName,
    Iterable<String> existing,
  ) {
    final sanitized = _sanitizeIdName(currentName);
    final raw = sanitized.isEmpty ? 'Data' : sanitized;
    final existingSet = existing.toSet();

    var base = raw;
    var index = 1;
    final suffixMatch = RegExp(r'^(.*)\.(\d{3,})$').firstMatch(raw);
    if (suffixMatch != null && suffixMatch.group(1)!.isNotEmpty) {
      base = suffixMatch.group(1)!;
      final parsed = int.tryParse(suffixMatch.group(2)!);
      if (parsed != null) {
        index = parsed + 1;
      }
    }

    while (true) {
      final candidate = '$base.${index.toString().padLeft(3, '0')}';
      if (!existingSet.contains(candidate)) {
        return candidate;
      }
      index++;
    }
  }

  static String _sanitizeIdName(String input) {
    if (input.isEmpty) return '';
    final bounded = input.length > 256 ? input.substring(0, 256) : input;
    return String.fromCharCodes(
      bounded.runes.where((int r) => r != 0 && r != 0x0A && r != 0x0D),
    ).trim();
  }

  @override
  State<BuiIdSelector> createState() => _BuiIdSelectorState();
}

class _BuiIdSelectorState extends State<BuiIdSelector>
    implements BuiHoveredValueTarget {
  bool _editingName = false;
  bool _nameHovered = false;
  bool _nameFocused = false;

  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;
  final Object _undoCoalesceKey = Object();

  String get _activeValue => widget.value ?? '';
  bool get _hasActiveValue => _activeValue.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _activeValue);
    _nameFocusNode = FocusNode(debugLabel: 'BuiIdSelectorName');
    _nameFocusNode.addListener(_onNameFocusChanged);
  }

  BuiScopeController? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiIdSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editingName && widget.value != oldWidget.value) {
      _nameController.text = _activeValue;
    } else if (_editingName && !_hasActiveValue) {
      _cancelInlineRename();
    }
  }

  @override
  void dispose() {
    if (_editingName) {
      _scope?.endInlineEdit();
    }
    if (_nameHovered) {
      _scope?.hoverRegistry.exit(this);
    }
    _nameFocusNode.removeListener(_onNameFocusChanged);
    _nameFocusNode.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Hover target (on datablock name field)
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => _hasActiveValue ? _activeValue : null;

  @override
  bool onHoverPaste(String text) {
    if (!widget.enabled || !_hasActiveValue || widget.onChanged == null) {
      return false;
    }
    final clean = BuiIdSelector._sanitizeIdName(text);
    if (clean.isEmpty || clean == _activeValue) return false;
    _emitValueChange(clean, label: 'Rename Data-Block');
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool onHoverResetToDefault() => false;

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) {
    if (!widget.enabled || widget.items.isEmpty || widget.onChanged == null) {
      return false;
    }
    final curIdx = widget.items.indexOf(_activeValue);
    final nextIdx = curIdx < 0
        ? 0
        : (curIdx - steps).clamp(0, widget.items.length - 1);
    final int idx = nextIdx;
    final nextVal = widget.items[idx];
    if (nextVal == _activeValue) return false;
    _emitValueChange(nextVal, label: 'Select Data-Block');
    return true;
  }

  @override
  bool get canResetToDefault => false;

  // ---------------------------------------------------------------------------
  // Actions & Inline Rename
  // ---------------------------------------------------------------------------

  void _emitValueChange(String? next, {required String label}) {
    final prev = widget.value;
    if (prev == next) return;
    if (widget.onChanged != null) {
      BuiScope.read(context).undoStack.recordChange<String?>(
        label: label,
        before: prev,
        after: next,
        coalesceKey: _undoCoalesceKey,
        apply: (String? v) => widget.onChanged?.call(v),
      );
      widget.onChanged!(next);
    }
  }

  void _beginInlineRename() {
    if (!widget.enabled || !_hasActiveValue || _editingName) return;
    _nameController.text = _activeValue;
    _nameController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _nameController.text.length,
    );
    BuiScope.read(context).beginInlineEdit();
    setState(() => _editingName = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingName) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  void _cancelInlineRename() {
    if (!_editingName) return;
    BuiScope.read(context).endInlineEdit();
    setState(() => _editingName = false);
  }

  void _commitInlineRename({required bool apply}) {
    if (!_editingName) return;
    BuiScope.read(context).endInlineEdit();
    final raw = _nameController.text;
    setState(() => _editingName = false);
    if (!apply) return;
    final clean = BuiIdSelector._sanitizeIdName(raw);
    if (clean.isNotEmpty && clean != _activeValue) {
      _emitValueChange(clean, label: 'Rename Data-Block');
    }
  }

  void _onNameFocusChanged() {
    setState(() => _nameFocused = _nameFocusNode.hasFocus);
    if (!_nameFocusNode.hasFocus && _editingName) {
      _commitInlineRename(apply: true);
    }
  }

  void _handleNew() {
    if (!widget.enabled) return;
    if (_editingName) _commitInlineRename(apply: true);
    if (widget.onNew != null) {
      widget.onNew!();
    } else if (widget.onChanged != null) {
      final created = BuiIdSelector.nextDuplicateName(
        widget.newLabel,
        widget.items,
      );
      _emitValueChange(created, label: 'New Data-Block');
    }
  }

  void _handleDuplicate() {
    if (!widget.enabled || !_hasActiveValue) return;
    if (_editingName) _commitInlineRename(apply: true);
    final prev = widget.value;
    final dupName = BuiIdSelector.nextDuplicateName(_activeValue, widget.items);
    widget.onDuplicate?.call(dupName);
    if (widget.onChanged != null) {
      BuiScope.read(context).undoStack.recordChange<String?>(
        label: 'Duplicate Data-Block',
        before: prev,
        after: dupName,
        apply: (String? v) => widget.onChanged?.call(v),
      );
      widget.onChanged!(dupName);
    }
  }

  void _handleUnlink() {
    if (!widget.enabled || !_hasActiveValue) return;
    if (_editingName) _cancelInlineRename();
    final prev = widget.value;
    widget.onUnlink?.call();
    if (widget.onChanged != null) {
      BuiScope.read(context).undoStack.recordChange<String?>(
        label: 'Unlink Data-Block',
        before: prev,
        after: null,
        apply: (String? v) => widget.onChanged?.call(v),
      );
      widget.onChanged!(null);
    }
  }

  void _handleToggleFakeUser() {
    if (!widget.enabled || widget.onFakeUserChanged == null) return;
    final prev = widget.fakeUser;
    final next = !prev;
    BuiScope.read(context).undoStack.recordChange<bool>(
      label: 'Toggle Fake User',
      before: prev,
      after: next,
      apply: (bool v) => widget.onFakeUserChanged?.call(v),
    );
    widget.onFakeUserChanged!(next);
  }

  List<BuiMenuItem> _buildBrowseMenuItems(BuiIconData effectiveIcon) {
    return <BuiMenuItem>[
      for (final String item in widget.items)
        BuiMenuItem(
          label: item,
          icon: effectiveIcon,
          onSelected: () {
            if (_editingName) _cancelInlineRename();
            _emitValueChange(item, label: 'Select Data-Block');
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentCorners = BuiStitchScope.cornersOf(context);
    final suppressBottom = BuiStitchScope.suppressBottomEmbossOf(context);

    final effectiveIcon = resolveBuiIcon(widget.icon) ?? BuiIcons.meshData;
    final menuItems = _buildBrowseMenuItems(effectiveIcon);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Data-block selector',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final fallbackWidth = 10.0 * metrics.unit;
          final rowChild = !_hasActiveValue
              ? _buildUnlinkedRow(
                  effectiveIcon: effectiveIcon,
                  menuItems: menuItems,
                  parentCorners: parentCorners,
                  suppressBottom: suppressBottom,
                  theme: theme,
                  metrics: metrics,
                  focusMode: focusMode,
                )
              : _buildLinkedRow(
                  effectiveIcon: effectiveIcon,
                  menuItems: menuItems,
                  parentCorners: parentCorners,
                  suppressBottom: suppressBottom,
                  theme: theme,
                  metrics: metrics,
                  focusMode: focusMode,
                );

          return SizedBox(
            width: constraints.hasBoundedWidth ? null : fallbackWidth,
            height: metrics.unitDouble,
            child: rowChild,
          );
        },
      ),
    );
  }

  Widget _buildUnlinkedRow({
    required BuiIconData effectiveIcon,
    required List<BuiMenuItem> menuItems,
    required int parentCorners,
    required bool suppressBottom,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    final leftCorners = BuiCorners.forHorizontalSegment(0, 2, parentCorners);
    final rightCorners = BuiCorners.forHorizontalSegment(1, 2, parentCorners);

    return Row(
      children: <Widget>[
        BuiStitchScope(
          corners: leftCorners,
          suppressBottomEmboss: suppressBottom,
          child: BuiMenuButton(
            icon: effectiveIcon,
            items: menuItems,
            enabled: widget.enabled && menuItems.isNotEmpty,
            tooltip: 'Browse data-blocks to be linked',
          ),
        ),
        Expanded(
          child: _BuiIdSegmentButton(
            wcol: theme.tool,
            icon: BuiIcons.add,
            label: widget.newLabel,
            semanticLabel: widget.newLabel,
            tooltip: 'Create new data-block',
            enabled:
                widget.enabled &&
                (widget.onNew != null || widget.onChanged != null),
            selected: false,
            corners: rightCorners,
            suppressBottomEmboss: suppressBottom,
            focusMode: focusMode,
            onTap: _handleNew,
          ),
        ),
      ],
    );
  }

  Widget _buildLinkedRow({
    required BuiIconData effectiveIcon,
    required List<BuiMenuItem> menuItems,
    required int parentCorners,
    required bool suppressBottom,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    final showUserCount = widget.userCount > 1;
    // Segments:
    // 0: Browse Dropdown
    // 1: Rename TextField
    // [2]: UserCount? (when userCount > 1)
    // next: FakeUser Shield
    // next: Duplicate
    // next: Unlink
    final totalSegments = showUserCount ? 6 : 5;
    var segIdx = 0;

    final browseCorners = BuiCorners.forHorizontalSegment(
      segIdx++,
      totalSegments,
      parentCorners,
    );
    final renameCorners = BuiCorners.forHorizontalSegment(
      segIdx++,
      totalSegments,
      parentCorners,
    );
    final int? userCountCorners = showUserCount
        ? BuiCorners.forHorizontalSegment(
            segIdx++,
            totalSegments,
            parentCorners,
          )
        : null;
    final fakeUserCorners = BuiCorners.forHorizontalSegment(
      segIdx++,
      totalSegments,
      parentCorners,
    );
    final dupCorners = BuiCorners.forHorizontalSegment(
      segIdx++,
      totalSegments,
      parentCorners,
    );
    final unlinkCorners = BuiCorners.forHorizontalSegment(
      segIdx++,
      totalSegments,
      parentCorners,
    );

    final countLabel = '${widget.userCount}';
    final countWidth = showUserCount
        ? math.max(
            metrics.unitDouble,
            (BuiTypography.measureWidth(countLabel, metrics: metrics) +
                    metrics.padX * 1.25)
                .roundToDouble(),
          )
        : 0.0;

    return Row(
      children: <Widget>[
        BuiStitchScope(
          corners: browseCorners,
          suppressBottomEmboss: suppressBottom,
          child: BuiMenuButton(
            icon: effectiveIcon,
            items: menuItems,
            enabled: widget.enabled && menuItems.isNotEmpty,
            tooltip: 'Browse data-blocks to be linked',
          ),
        ),
        Expanded(
          child: _buildRenameField(
            corners: renameCorners,
            suppressBottom: suppressBottom,
            theme: theme,
            metrics: metrics,
            focusMode: focusMode,
          ),
        ),
        if (showUserCount)
          SizedBox(
            width: countWidth,
            height: metrics.unitDouble,
            child: _BuiIdSegmentButton(
              wcol: theme.tool,
              label: countLabel,
              semanticLabel: 'Data-block users: $countLabel',
              tooltip:
                  'Number of users of this data-block (click to make single-user copy)',
              enabled: widget.enabled,
              selected: false,
              corners: userCountCorners!,
              suppressBottomEmboss: suppressBottom,
              focusMode: focusMode,
              onTap: _handleDuplicate,
            ),
          ),
        SizedBox(
          width: metrics.unitDouble,
          height: metrics.unitDouble,
          child: _BuiIdSegmentButton(
            wcol: theme.toggle,
            icon: widget.fakeUser ? BuiIcons.fakeUserOn : BuiIcons.fakeUserOff,
            semanticLabel: 'Fake user',
            tooltip: 'Save this data-block even if it has no users',
            enabled: widget.enabled && widget.onFakeUserChanged != null,
            selected: widget.fakeUser,
            isToggle: true,
            corners: fakeUserCorners,
            suppressBottomEmboss: suppressBottom,
            focusMode: focusMode,
            onTap: _handleToggleFakeUser,
          ),
        ),
        SizedBox(
          width: metrics.unitDouble,
          height: metrics.unitDouble,
          child: _BuiIdSegmentButton(
            wcol: theme.tool,
            icon: BuiIcons.duplicate,
            semanticLabel: 'Duplicate data-block',
            tooltip: 'Create a duplicate copy of this data-block',
            enabled: widget.enabled,
            selected: false,
            corners: dupCorners,
            suppressBottomEmboss: suppressBottom,
            focusMode: focusMode,
            onTap: _handleDuplicate,
          ),
        ),
        SizedBox(
          width: metrics.unitDouble,
          height: metrics.unitDouble,
          child: _BuiIdSegmentButton(
            wcol: theme.tool,
            icon: BuiIcons.x,
            semanticLabel: 'Unlink data-block',
            tooltip: 'Unlink this data-block',
            enabled: widget.enabled,
            selected: false,
            corners: unlinkCorners,
            suppressBottomEmboss: suppressBottom,
            focusMode: focusMode,
            onTap: _handleUnlink,
          ),
        ),
      ],
    );
  }

  Widget _buildRenameField({
    required int corners,
    required bool suppressBottom,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiFocusMode focusMode,
  }) {
    var state = BuiWidgetState.none;
    if (!widget.enabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (_editingName) state |= BuiWidgetState.selected;
      if (_nameHovered && !_editingName) state |= BuiWidgetState.hovered;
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
      label: 'Data-block name',
      value: _activeValue,
      onTap: widget.enabled ? _beginInlineRename : null,
      child: Focus(
        canRequestFocus:
            widget.enabled &&
            !_editingName &&
            focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) {
          if (!_editingName) {
            setState(() => _nameFocused = f);
          }
        },
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (_editingName || !widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.enter ||
              ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
              ev.logicalKey == LogicalKeyboardKey.f2) {
            _beginInlineRename();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.text
              : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _nameHovered = true);
            if (widget.enabled) {
              BuiScope.read(context).hoverRegistry.enter(this);
            }
          },
          onExit: (_) {
            setState(() => _nameHovered = false);
            final scope = BuiScope.read(context);
            scope.hoverRegistry.exit(this);
            scope.cancelTooltip(this);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? _beginInlineRename : null,
            onSecondaryTapUp: (TapUpDetails d) {
              BuiScope.read(context).showValueContextMenu(
                context: context,
                globalPosition: d.globalPosition,
                target: this,
              );
            },
            child: CustomPaint(
              painter: _BuiIdRenamePainter(
                text: _editingName ? '' : _activeValue,
                state: state,
                corners: corners,
                focused:
                    !_editingName &&
                    _nameFocused &&
                    focusMode == BuiFocusMode.fullAccessible,
                theme: theme,
                metrics: metrics,
              ),
              child: _editingName
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: metrics.padX),
                        child: Focus(
                          onKeyEvent: (FocusNode node, KeyEvent ev) {
                            if (ev is KeyDownEvent &&
                                ev.logicalKey == LogicalKeyboardKey.escape) {
                              _commitInlineRename(apply: false);
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          },
                          child: EditableText(
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            style: editStyle,
                            cursorColor: theme.cursor,
                            backgroundCursorColor: theme.selection,
                            selectionColor: theme.selection,
                            onSubmitted: (_) =>
                                _commitInlineRename(apply: true),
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
}

class _BuiIdRenamePainter extends CustomPainter {
  const _BuiIdRenamePainter({
    required this.text,
    required this.state,
    required this.corners,
    required this.focused,
    required this.theme,
    required this.metrics,
  });

  final String text;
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

    if (text.isNotEmpty) {
      final textBounds = Rect.fromLTWH(
        metrics.padX,
        0.0,
        math.max(0.0, size.width - metrics.padX * 2.0),
        size.height,
      );
      BuiTypography.paintText(
        canvas,
        text,
        textBounds,
        metrics: metrics,
        color: resolved.text,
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
  bool shouldRepaint(_BuiIdRenamePainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.focused != focused ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiIdSegmentButton extends StatefulWidget {
  const _BuiIdSegmentButton({
    required this.wcol,
    this.icon,
    this.label = '',
    required this.semanticLabel,
    required this.tooltip,
    required this.enabled,
    required this.selected,
    this.isToggle = false,
    required this.corners,
    required this.suppressBottomEmboss,
    required this.focusMode,
    required this.onTap,
  });

  final BuiWidgetColors wcol;
  final BuiIconData? icon;
  final String label;
  final String semanticLabel;
  final String tooltip;
  final bool enabled;
  final bool selected;
  final bool isToggle;
  final int corners;
  final bool suppressBottomEmboss;
  final BuiFocusMode focusMode;
  final VoidCallback onTap;

  @override
  State<_BuiIdSegmentButton> createState() => _BuiIdSegmentButtonState();
}

class _BuiIdSegmentButtonState extends State<_BuiIdSegmentButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  BuiScopeController? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = BuiScope.read(context);
  }

  Rect? _globalRect() {
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  @override
  void dispose() {
    _scope?.cancelTooltip(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    var state = BuiWidgetState.none;
    if (!widget.enabled) {
      state |= BuiWidgetState.disabled;
    } else {
      if (widget.selected || _pressed) state |= BuiWidgetState.selected;
      if (_hovered) state |= BuiWidgetState.hovered;
    }
    if (widget.suppressBottomEmboss) {
      state |= BuiWidgetState.suppressBottomEmboss;
    }

    return Semantics(
      button: true,
      enabled: widget.enabled,
      toggled: widget.isToggle ? widget.selected : null,
      label: widget.semanticLabel,
      onTap: widget.enabled ? widget.onTap : null,
      child: Focus(
        canRequestFocus:
            widget.enabled && widget.focusMode == BuiFocusMode.fullAccessible,
        onFocusChange: (bool f) => setState(() => _focused = f),
        onKeyEvent: (FocusNode node, KeyEvent ev) {
          if (!widget.enabled || ev is! KeyDownEvent) {
            return KeyEventResult.ignored;
          }
          if (ev.logicalKey == LogicalKeyboardKey.enter ||
              ev.logicalKey == LogicalKeyboardKey.numpadEnter ||
              ev.logicalKey == LogicalKeyboardKey.space) {
            widget.onTap();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) {
            setState(() => _hovered = true);
            if (widget.enabled && widget.tooltip.isNotEmpty) {
              final rect = _globalRect();
              if (rect != null) {
                BuiScope.read(context).scheduleTooltip(
                  owner: this,
                  anchorGlobalRect: rect,
                  text: widget.tooltip,
                );
              }
            }
          },
          onExit: (_) {
            setState(() {
              _hovered = false;
              _pressed = false;
            });
            BuiScope.read(context).cancelTooltip(this);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.enabled
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapUp: widget.enabled
                ? (_) {
                    setState(() => _pressed = false);
                    BuiScope.read(context).cancelTooltip(this);
                    widget.onTap();
                  }
                : null,
            onTapCancel: widget.enabled
                ? () => setState(() => _pressed = false)
                : null,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _BuiIdSegmentPainter(
                    wcol: widget.wcol,
                    icon: widget.icon,
                    label: widget.label,
                    state: state,
                    corners: widget.corners,
                    focused:
                        _focused &&
                        widget.focusMode == BuiFocusMode.fullAccessible,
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

class _BuiIdSegmentPainter extends CustomPainter {
  const _BuiIdSegmentPainter({
    required this.wcol,
    required this.icon,
    required this.label,
    required this.state,
    required this.corners,
    required this.focused,
    required this.theme,
    required this.metrics,
  });

  final BuiWidgetColors wcol;
  final BuiIconData? icon;
  final String label;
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
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final disabled = (state & BuiWidgetState.disabled) != 0;
    final iconOpacity = disabled ? 0.5 : 1.0;

    if (icon != null && label.isEmpty) {
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: rect.center,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        opacity: iconOpacity,
      );
    } else if (icon == null && label.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        label,
        rect,
        metrics: metrics,
        color: resolved.text,
        align: TextAlign.center,
      );
    } else if (icon != null && label.isNotEmpty) {
      final gap = 4.0 * metrics.scale;
      final textW = BuiTypography.measureWidth(label, metrics: metrics);
      final totalW = metrics.iconSize + gap + textW;
      final startX = math.max(metrics.padX * 0.5, (size.width - totalW) * 0.5);
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(startX + metrics.iconSize * 0.5, size.height * 0.5),
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        opacity: iconOpacity,
      );
      final textRect = Rect.fromLTWH(
        startX + metrics.iconSize + gap,
        0.0,
        math.max(0.0, size.width - (startX + metrics.iconSize + gap) - 2.0),
        size.height,
      );
      BuiTypography.paintText(
        canvas,
        label,
        textRect,
        metrics: metrics,
        color: resolved.text,
      );
    }

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: wcol.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiIdSegmentPainter oldDelegate) =>
      oldDelegate.wcol != wcol ||
      oldDelegate.icon != icon ||
      oldDelegate.label != label ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.focused != focused ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
