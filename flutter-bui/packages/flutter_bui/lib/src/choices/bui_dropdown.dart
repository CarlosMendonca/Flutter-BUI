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

import '../core/bui_hover_registry.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../search/bui_string_search.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender dropdown selector (`theme.menu` + floating `theme.menuBack` popup).
///
/// Supports both **press-drag-release** (press button -> drag into popup ->
/// release over item) and **click-open** selection, instant fuzzy
/// type-to-search via [BuiStringSearch] + [BuiRecentSearchCache], keyboard
/// arrow navigation, and `Ctrl+Wheel` hover cycling with undo recording.
class BuiDropdown extends StatefulWidget {
  const BuiDropdown({
    super.key,
    this.label = '',
    required this.items,
    required this.value,
    this.onChanged,
    this.icons,
    this.iconOnly = false,
    this.defaultValue,
    this.enabled = true,
    this.tooltip,
  });

  final String label;
  final List<String> items;

  /// Selected 0-based index into [items].
  final int value;
  final ValueChanged<int>? onChanged;
  final List<Object?>? icons;
  final bool iconOnly;
  final int? defaultValue;
  final bool enabled;
  final String? tooltip;

  @override
  State<BuiDropdown> createState() => _BuiDropdownState();
}

class _BuiDropdownState extends State<BuiDropdown>
    implements BuiHoveredValueTarget {
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _popupBoxKey = GlobalKey();
  late final FocusNode _buttonFocusNode;
  late final FocusNode _popupFocusNode;
  late final ScrollController _popupScrollController;

  BuiScopeController? _registeredScope;
  BuiPopupEntry? _popupEntry;

  bool _hovered = false;
  bool _focused = false;
  bool _isOpen = false;
  bool _inlineLockHeld = false;

  // Press-drag-release tracking
  int? _pressPointer;
  Offset _pressGlobalOrigin = Offset.zero;
  bool _draggedIntoPopup = false;

  // Popup state
  Rect _anchorGlobalRect = Rect.zero;
  String _searchQuery = '';
  bool _searchVisible = false;
  List<int> _filteredIndices = const <int>[];
  int _highlightedPos = -1;

  bool get _isInteractive =>
      widget.enabled && widget.onChanged != null && widget.items.isNotEmpty;

  int get _clampedValue => widget.items.isEmpty
      ? -1
      : widget.value.clamp(0, widget.items.length - 1);

  @override
  void initState() {
    super.initState();
    _popupScrollController = ScrollController();
    _buttonFocusNode = FocusNode(
      debugLabel: 'BuiDropdown(${widget.label})',
      onKeyEvent: _handleButtonKeyEvent,
    )..addListener(_handleButtonFocusChange);
    _popupFocusNode = FocusNode(
      debugLabel: 'BuiDropdownPopup(${widget.label})',
      skipTraversal: true,
      onKeyEvent: _handlePopupKeyEvent,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = BuiScope.read(context);
    if (!identical(_registeredScope, scope)) {
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
    }
  }

  @override
  void didUpdateWidget(BuiDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _isOpen) {
      _closePopup();
    } else if (_isOpen && oldWidget.items != widget.items) {
      _recomputeFilteredItems();
    }
  }

  @override
  void dispose() {
    if (_isOpen) {
      if (_popupEntry != null) {
        _registeredScope?.removePopup(_popupEntry!);
        _popupEntry = null;
      }
      if (_inlineLockHeld) {
        _registeredScope?.endInlineEdit();
        _inlineLockHeld = false;
      }
      _isOpen = false;
    }
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _popupScrollController.dispose();
    _buttonFocusNode
      ..removeListener(_handleButtonFocusChange)
      ..dispose();
    _popupFocusNode.dispose();
    super.dispose();
  }

  Rect? _computeAnchorRect() {
    if (!mounted) return null;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  Rect? _computePopupRect() {
    final ctx = _popupBoxKey.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  void _emitIndexWithUndo(
    int nextIndex, {
    String actionLabel = 'Select',
    Object? coalesceKey,
  }) {
    if (!_isInteractive) return;
    if (nextIndex < 0 || nextIndex >= widget.items.length) return;
    final prev = _clampedValue;
    if (nextIndex == prev) return;

    final cb = widget.onChanged!;
    BuiScope.read(context).undoStack.recordChange<int>(
      label: widget.label.isNotEmpty
          ? '$actionLabel ${widget.label}'
          : '$actionLabel ${widget.items[nextIndex]}',
      before: prev,
      after: nextIndex,
      apply: cb,
      coalesceKey: coalesceKey,
    );
    cb(nextIndex);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() {
    final idx = _clampedValue;
    if (idx < 0 || idx >= widget.items.length) return null;
    return widget.items[idx];
  }

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final trimmed = text.trim();
    var matchIdx = widget.items.indexWhere((String s) => s == trimmed);
    if (matchIdx < 0) {
      final lower = trimmed.toLowerCase();
      matchIdx = widget.items.indexWhere(
        (String s) => s.toLowerCase() == lower,
      );
    }
    if (matchIdx < 0) {
      final asInt = int.tryParse(trimmed);
      if (asInt != null && asInt >= 0 && asInt < widget.items.length) {
        matchIdx = asInt;
      }
    }
    if (matchIdx < 0) return false;
    _emitIndexWithUndo(matchIdx, actionLabel: 'Paste');
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool get canResetToDefault => _isInteractive;

  @override
  bool onHoverResetToDefault() {
    if (!_isInteractive) return false;
    final target = (widget.defaultValue ?? 0).clamp(0, widget.items.length - 1);
    _emitIndexWithUndo(target, actionLabel: 'Reset');
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) {
    if (!_isInteractive || _isOpen || steps == 0) return false;
    // Wheel up (steps > 0) selects previous item; wheel down selects next item,
    // matching Blender's `kit_widgets.c` enum wheel convention.
    final next = (_clampedValue - steps).clamp(0, widget.items.length - 1);
    _emitIndexWithUndo(next, actionLabel: 'Cycle', coalesceKey: this);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Popup Lifecycle & Search
  // ---------------------------------------------------------------------------

  void _recomputeFilteredItems() {
    final scope = BuiScope.read(context);
    if (_searchQuery.trim().isEmpty) {
      _filteredIndices = List<int>.generate(
        widget.items.length,
        (int i) => i,
        growable: false,
      );
      final pos = _filteredIndices.indexOf(_clampedValue);
      _highlightedPos = pos >= 0 ? pos : (_filteredIndices.isEmpty ? -1 : 0);
      return;
    }

    final searcher = BuiStringSearch<int>(recentCache: scope.recentSearchCache);
    for (var i = 0; i < widget.items.length; i++) {
      searcher.add(widget.items[i], i);
    }
    _filteredIndices = searcher.query(_searchQuery);
    _highlightedPos = _filteredIndices.isEmpty ? -1 : 0;
  }

  void _openPopup() {
    if (!_isInteractive || _isOpen) return;
    final anchor = _computeAnchorRect();
    if (anchor == null) return;

    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    _anchorGlobalRect = anchor;
    _searchQuery = '';
    _searchVisible = widget.items.length >= 10;
    _recomputeFilteredItems();

    _popupEntry = BuiPopupEntry(
      dismiss: _closePopup,
      containsGlobalPoint: (Offset pt) =>
          _computePopupRect()?.contains(pt) ?? false,
    );
    scope.pushPopup(_popupEntry!);
    if (!_inlineLockHeld) {
      scope.beginInlineEdit();
      _inlineLockHeld = true;
    }

    setState(() => _isOpen = true);
    _portalController.show();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isOpen) {
        _popupFocusNode.requestFocus();
      }
    });
  }

  void _closePopup() {
    if (!_isOpen) return;
    final scope = _registeredScope;
    if (_popupEntry != null) {
      final entry = _popupEntry!;
      _popupEntry = null;
      scope?.removePopup(entry);
    }
    if (_inlineLockHeld) {
      scope?.endInlineEdit();
      _inlineLockHeld = false;
    }
    _isOpen = false;
    _pressPointer = null;
    _draggedIntoPopup = false;
    if (_portalController.isShowing) {
      _portalController.hide();
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _commitPopupSelection(int filteredPos) {
    if (filteredPos < 0 || filteredPos >= _filteredIndices.length) {
      _closePopup();
      return;
    }
    final itemIdx = _filteredIndices[filteredPos];
    if (_searchQuery.isNotEmpty &&
        itemIdx >= 0 &&
        itemIdx < widget.items.length) {
      BuiScope.read(
        context,
      ).recentSearchCache.recordSelection(widget.items[itemIdx]);
    }
    _closePopup();
    _emitIndexWithUndo(itemIdx);
  }

  int? _hitFilteredPosAtGlobal(Offset globalPos, BuiMetrics metrics) {
    final popupRect = _computePopupRect();
    if (popupRect == null || !popupRect.contains(globalPos)) return null;

    final pad = metrics.menuPadding;
    final rowH = metrics.unitDouble;
    final searchHeaderH = _searchVisible ? (rowH + pad) : 0.0;
    final scrollOffset = _popupScrollController.hasClients
        ? _popupScrollController.offset
        : 0.0;
    final relY =
        (globalPos.dy - popupRect.top - pad - searchHeaderH) + scrollOffset;
    if (relY < 0) return null;
    final idx = (relY / rowH).floor();
    if (idx < 0 || idx >= _filteredIndices.length) return null;
    return idx;
  }

  void _ensureHighlightedVisible(BuiMetrics metrics) {
    if (!_popupScrollController.hasClients || _highlightedPos < 0) return;
    final rowH = metrics.unitDouble;
    final targetTop = _highlightedPos * rowH;
    final targetBottom = targetTop + rowH;
    final pos = _popupScrollController.position;
    if (targetTop < pos.pixels) {
      _popupScrollController.jumpTo(targetTop);
    } else if (targetBottom > pos.pixels + pos.viewportDimension) {
      _popupScrollController.jumpTo(targetBottom - pos.viewportDimension);
    }
  }

  // ---------------------------------------------------------------------------
  // Keyboard & Pointer Handlers
  // ---------------------------------------------------------------------------

  void _handleButtonFocusChange() {
    if (!mounted) return;
    final hasFocus = _buttonFocusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
  }

  KeyEventResult _handleButtonKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || _isOpen || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.arrowDown) {
      _openPopup();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handlePopupKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isOpen || (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final metrics = BuiScope.read(context).metrics;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      if (_searchQuery.isNotEmpty) {
        setState(() {
          _searchQuery = '';
          _recomputeFilteredItems();
        });
      } else {
        _closePopup();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_highlightedPos >= 0 && _highlightedPos < _filteredIndices.length) {
        _commitPopupSelection(_highlightedPos);
      } else {
        _closePopup();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_filteredIndices.isNotEmpty) {
        setState(() {
          _highlightedPos = (_highlightedPos + 1) % _filteredIndices.length;
        });
        _ensureHighlightedVisible(metrics);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_filteredIndices.isNotEmpty) {
        setState(() {
          _highlightedPos = _highlightedPos <= 0
              ? _filteredIndices.length - 1
              : _highlightedPos - 1;
        });
        _ensureHighlightedVisible(metrics);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.home) {
      if (_filteredIndices.isNotEmpty) {
        setState(() => _highlightedPos = 0);
        _ensureHighlightedVisible(metrics);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.end) {
      if (_filteredIndices.isNotEmpty) {
        setState(() => _highlightedPos = _filteredIndices.length - 1);
        _ensureHighlightedVisible(metrics);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.backspace) {
      if (_searchQuery.isNotEmpty) {
        final runes = _searchQuery.runes.toList();
        runes.removeLast();
        setState(() {
          _searchQuery = String.fromCharCodes(runes);
          _recomputeFilteredItems();
        });
      }
      return KeyEventResult.handled;
    }

    final hw = HardwareKeyboard.instance;
    final hasShortcutMod =
        hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed;
    final ch = event.character;
    if (!hasShortcutMod && ch != null && ch.isNotEmpty) {
      final firstRune = ch.runes.first;
      if (firstRune >= 0x20 && firstRune != 0x7F) {
        setState(() {
          _searchVisible = true;
          _searchQuery += ch;
          _recomputeFilteredItems();
        });
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  void _handleButtonPointerDown(PointerDownEvent event) {
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    if (event.buttons == kSecondaryMouseButton) {
      if (_isInteractive && !_isOpen) {
        scope.showValueContextMenu(
          context: context,
          globalPosition: event.position,
          target: this,
        );
      }
      return;
    }

    if (event.buttons != kPrimaryMouseButton || !_isInteractive) return;

    if (_isOpen) {
      _closePopup();
      return;
    }

    _pressPointer = event.pointer;
    _pressGlobalOrigin = event.position;
    _draggedIntoPopup = false;
    _openPopup();
  }

  void _handleButtonPointerMove(PointerMoveEvent event) {
    if (!_isOpen || event.pointer != _pressPointer) return;
    final metrics = BuiScope.read(context).metrics;
    final popupRect = _computePopupRect();
    if (popupRect != null && popupRect.contains(event.position)) {
      _draggedIntoPopup = true;
      final hit = _hitFilteredPosAtGlobal(event.position, metrics);
      if (hit != null && hit != _highlightedPos) {
        setState(() => _highlightedPos = hit);
      }
    } else if (_draggedIntoPopup && _highlightedPos != -1) {
      setState(() => _highlightedPos = -1);
    } else if ((event.position - _pressGlobalOrigin).distance >
            metrics.dragThreshold &&
        popupRect != null &&
        !popupRect.contains(event.position)) {
      // Waiting to see if user drags into popup
    }
  }

  void _handleButtonPointerUp(PointerUpEvent event) {
    if (event.pointer != _pressPointer) return;
    _pressPointer = null;
    if (!_isOpen) return;

    if (_draggedIntoPopup) {
      final metrics = BuiScope.read(context).metrics;
      final hit = _hitFilteredPosAtGlobal(event.position, metrics);
      if (hit != null) {
        _commitPopupSelection(hit);
      } else {
        _closePopup();
      }
      _draggedIntoPopup = false;
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    setState(() => _hovered = true);
    final tip = widget.tooltip;
    if (tip != null && tip.isNotEmpty && !_isOpen) {
      final rect = _computeAnchorRect();
      if (rect != null) {
        scope.scheduleTooltip(owner: this, anchorGlobalRect: rect, text: tip);
      }
    }
  }

  void _handleMouseExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    scope.cancelTooltip(this);
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Overlay Builder
  // ---------------------------------------------------------------------------

  Widget _buildPopupOverlay(BuildContext overlayContext) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final overlayBox = Overlay.maybeOf(
      overlayContext,
    )?.context.findRenderObject();
    final overlaySize = (overlayBox is RenderBox && overlayBox.hasSize)
        ? overlayBox.size
        : MediaQuery.sizeOf(overlayContext);
    final overlayOrigin = (overlayBox is RenderBox && overlayBox.hasSize)
        ? overlayBox.localToGlobal(Offset.zero)
        : Offset.zero;

    final localAnchor = _anchorGlobalRect.shift(-overlayOrigin);
    final pad = metrics.menuPadding;
    final rowH = metrics.unitDouble;
    final searchH = _searchVisible ? (rowH + pad) : 0.0;

    // Measure natural menu width across items
    var maxItemTextW = 0.0;
    final hasAnyIcon = widget.icons != null && widget.icons!.isNotEmpty;
    for (final item in widget.items) {
      final w = BuiTypography.measureWidth(item, metrics: metrics);
      if (w > maxItemTextW) maxItemTextW = w;
    }
    final iconAllowance =
        (hasAnyIcon ? metrics.iconSize + metrics.spaceX : 0.0) +
        metrics.unitDouble;
    final popupWidth = math.max(
      localAnchor.width,
      math.max(metrics.menuMinWidth, maxItemTextW + iconAllowance + 2 * pad),
    );

    final rowCount = math.max(1, _filteredIndices.length);
    const maxVisibleRows = 12;
    final listHeight = math.min(rowCount, maxVisibleRows) * rowH;
    final totalHeight = pad * 2.0 + searchH + listHeight;

    var left = localAnchor.left;
    if (left + popupWidth > overlaySize.width - 4.0) {
      left = math.max(4.0, overlaySize.width - popupWidth - 4.0);
    }
    var top = localAnchor.bottom + 2.0 * metrics.scale;
    if (top + totalHeight > overlaySize.height - 4.0 &&
        localAnchor.top - totalHeight - 2.0 * metrics.scale >= 4.0) {
      top = localAnchor.top - totalHeight - 2.0 * metrics.scale;
    }

    final menuRadius = theme.menuBack.roundness * metrics.unit;

    return IgnorePointer(
      ignoring: scope.isEyedropperActive,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _closePopup(),
            ),
          ),
          Positioned(
            left: left.roundToDouble(),
            top: top.roundToDouble(),
            width: popupWidth.roundToDouble(),
            child: Focus(
              focusNode: _popupFocusNode,
              child: CustomPaint(
                key: _popupBoxKey,
                painter: _BuiDropdownPopupBgPainter(
                  theme: theme,
                  metrics: metrics,
                  radius: menuRadius,
                ),
                child: Padding(
                  padding: EdgeInsets.all(pad),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (_searchVisible)
                        Padding(
                          padding: EdgeInsets.only(bottom: pad),
                          child: CustomPaint(
                            size: Size(popupWidth - pad * 2.0, rowH),
                            painter: _BuiPopupSearchBarPainter(
                              query: _searchQuery,
                              theme: theme,
                              metrics: metrics,
                            ),
                          ),
                        ),
                      if (_filteredIndices.isEmpty)
                        SizedBox(
                          height: rowH,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: metrics.padX,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'No results found',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BuiTypography.style(
                                  metrics: metrics,
                                  color: theme.menuBack.text.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: listHeight),
                          child: SingleChildScrollView(
                            controller: _popupScrollController,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                for (
                                  var pos = 0;
                                  pos < _filteredIndices.length;
                                  pos++
                                )
                                  _buildPopupRow(
                                    pos: pos,
                                    itemIndex: _filteredIndices[pos],
                                    theme: theme,
                                    metrics: metrics,
                                    hasAnyIcon: hasAnyIcon,
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopupRow({
    required int pos,
    required int itemIndex,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required bool hasAnyIcon,
  }) {
    final isHighlighted = pos == _highlightedPos;
    final isCurrent = itemIndex == _clampedValue;
    final itemText = widget.items[itemIndex];
    final itemIcon = (widget.icons != null && itemIndex < widget.icons!.length)
        ? resolveBuiIcon(widget.icons![itemIndex])
        : null;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (_highlightedPos != pos) {
          setState(() => _highlightedPos = pos);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _commitPopupSelection(pos),
        child: CustomPaint(
          size: Size(double.infinity, metrics.unitDouble),
          painter: _BuiDropdownItemPainter(
            text: itemText,
            icon: itemIcon,
            hasAnyIcon: hasAnyIcon,
            highlighted: isHighlighted,
            checked: isCurrent,
            theme: theme,
            metrics: metrics,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final curIdx = _clampedValue;
    final curText = (curIdx >= 0 && curIdx < widget.items.length)
        ? widget.items[curIdx]
        : '';
    final curIcon =
        (widget.icons != null && curIdx >= 0 && curIdx < widget.icons!.length)
        ? resolveBuiIcon(widget.icons![curIdx])
        : null;

    final displayText = widget.iconOnly
        ? ''
        : (widget.label.isNotEmpty
              ? (curText.isNotEmpty
                    ? '${widget.label}: $curText'
                    : widget.label)
              : curText);

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered && !_isOpen) stateBits |= BuiWidgetState.hovered;
      if (_isOpen) stateBits |= BuiWidgetState.selected;
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final double naturalWidth;
    if (widget.iconOnly) {
      naturalWidth = (1.65 * metrics.unitDouble).roundToDouble();
    } else {
      final textW = BuiTypography.measureWidth(displayText, metrics: metrics);
      final iconW = curIcon != null ? (metrics.iconSize + metrics.spaceX) : 0.0;
      naturalWidth = math.max(
        4.5 * metrics.unitDouble,
        textW + iconW + metrics.padX + metrics.unitDouble,
      );
    }
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        !_isOpen &&
        _focused &&
        focusMode == BuiFocusMode.fullAccessible &&
        widget.enabled;
    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: _buildPopupOverlay,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final effectiveWidth = constraints.hasBoundedWidth
              ? (widget.iconOnly && constraints.minWidth == 0
                    ? math.min(constraints.maxWidth, naturalWidth)
                    : constraints.maxWidth)
              : naturalWidth;

          final button = Focus(
            focusNode: _buttonFocusNode,
            canRequestFocus: canTraverse,
            skipTraversal: !canTraverse,
            child: MouseRegion(
              cursor: _isInteractive
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: _handleMouseEnter,
              onExit: _handleMouseExit,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _handleButtonPointerDown,
                onPointerMove: _handleButtonPointerMove,
                onPointerUp: _handleButtonPointerUp,
                child: CustomPaint(
                  size: Size(effectiveWidth, visualHeight),
                  painter: _BuiDropdownButtonPainter(
                    text: displayText,
                    icon: curIcon,
                    iconOnly: widget.iconOnly,
                    theme: theme,
                    metrics: metrics,
                    state: stateBits,
                    corners: corners,
                    showFocusRing: showFocusRing,
                  ),
                ),
              ),
            ),
          );

          return Semantics(
            button: true,
            enabled: widget.enabled,
            expanded: _isOpen,
            label: widget.label.isNotEmpty
                ? widget.label
                : (widget.tooltip ?? 'Dropdown'),
            value: curText,
            onTap: _isInteractive
                ? () => (_isOpen ? _closePopup() : _openPopup())
                : null,
            child: button,
          );
        },
      ),
    );
  }
}

class _BuiDropdownButtonPainter extends CustomPainter {
  _BuiDropdownButtonPainter({
    required this.text,
    required this.icon,
    required this.iconOnly,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final String text;
  final BuiIconData? icon;
  final bool iconOnly;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menu,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );

    final chevronWidth = metrics.unitDouble * 0.72;
    final chevronCenter = Offset(
      rect.right - chevronWidth * 0.5,
      rect.center.dy,
    );
    BuiWidgetPainter.paintDropdownChevron(
      canvas,
      chevronCenter,
      metrics.iconSize,
      resolved.text.withValues(alpha: resolved.text.a * 0.85),
    );

    if (iconOnly) {
      if (icon != null) {
        final iconX = (rect.left + (rect.width - chevronWidth) * 0.5).clamp(
          rect.left + metrics.iconSize * 0.5,
          rect.right - chevronWidth * 0.5,
        );
        BuiIconPainter.paint(
          canvas,
          icon: icon!,
          center: Offset(iconX, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: resolved.text,
          colorOverride: resolved.text,
        );
      }
    } else {
      var leftX = rect.left + metrics.padX * 0.75;
      if (icon != null) {
        BuiIconPainter.paint(
          canvas,
          icon: icon!,
          center: Offset(leftX + metrics.iconSize * 0.5, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: resolved.text,
          colorOverride: resolved.text,
        );
        leftX += metrics.iconSize + metrics.spaceX;
      }
      final textBounds = Rect.fromLTRB(
        leftX,
        rect.top,
        rect.right - chevronWidth,
        rect.bottom,
      );
      if (textBounds.width > 0 && text.isNotEmpty) {
        BuiTypography.paintText(
          canvas,
          text,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.left,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.menu.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiDropdownButtonPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.iconOnly != iconOnly ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}

class _BuiDropdownPopupBgPainter extends CustomPainter {
  const _BuiDropdownPopupBgPainter({
    required this.theme,
    required this.metrics,
    required this.radius,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: radius,
      theme: theme,
      metrics: metrics,
    );
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.none,
      corners: BuiCorners.all,
      emboss: true,
    );
  }

  @override
  bool shouldRepaint(_BuiDropdownPopupBgPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.radius != radius;
}

class _BuiPopupSearchBarPainter extends CustomPainter {
  _BuiPopupSearchBarPainter({
    required this.query,
    required this.theme,
    required this.metrics,
  }) : super(repaint: BuiIconCache.instance);

  final String query;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.selected,
      corners: BuiCorners.all,
      keepShadeOrderOnSelect: true,
    );

    final iconCenter = Offset(
      rect.left + 0.2 * metrics.unitDouble + metrics.iconSize * 0.5,
      rect.center.dy,
    );
    BuiIconPainter.paint(
      canvas,
      icon: BuiIcons.viewzoom,
      center: iconCenter,
      size: metrics.iconSize,
      themeTextColor: resolved.text,
      colorOverride: resolved.text,
      opacity: 0.75,
    );

    final textLeft = rect.left + 0.45 * metrics.unitDouble + metrics.iconSize;
    final textBounds = Rect.fromLTRB(
      textLeft,
      rect.top,
      rect.right - metrics.padX,
      rect.bottom,
    );
    if (textBounds.width > 0) {
      final hasQuery = query.isNotEmpty;
      final shown = hasQuery ? query : 'Search';
      final color = hasQuery
          ? resolved.text
          : resolved.text.withValues(alpha: resolved.text.a * 0.45);
      BuiTypography.paintText(
        canvas,
        shown,
        textBounds,
        metrics: metrics,
        color: color,
        align: TextAlign.left,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiPopupSearchBarPainter oldDelegate) =>
      oldDelegate.query != query ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiDropdownItemPainter extends CustomPainter {
  _BuiDropdownItemPainter({
    required this.text,
    required this.icon,
    required this.hasAnyIcon,
    required this.highlighted,
    required this.checked,
    required this.theme,
    required this.metrics,
  }) : super(repaint: BuiIconCache.instance);

  final String text;
  final BuiIconData? icon;
  final bool hasAnyIcon;
  final bool highlighted;
  final bool checked;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    Color textColor = theme.menuItem.text;
    if (highlighted) {
      final resolved = BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.menuItem,
        theme: theme,
        metrics: metrics,
        state: BuiWidgetState.selected,
        corners: BuiCorners.all,
        emboss: false,
        innerOverride: theme.menuItem.innerSelected,
        roundnessOverride: 0.2,
      );
      textColor = resolved.text;
    }

    final checkBoxW = metrics.unitDouble * 0.85;
    if (checked) {
      final checkRect = Rect.fromCenter(
        center: Offset(rect.left + checkBoxW * 0.5, rect.center.dy),
        width: 12.0 * metrics.scale,
        height: 12.0 * metrics.scale,
      );
      BuiWidgetPainter.paintCheckmark(
        canvas,
        checkRect,
        textColor,
        metrics.scale,
      );
    }

    var textLeft = rect.left + checkBoxW;
    if (hasAnyIcon) {
      if (icon != null) {
        BuiIconPainter.paint(
          canvas,
          icon: icon!,
          center: Offset(textLeft + metrics.iconSize * 0.5, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: textColor,
          colorOverride: textColor,
        );
      }
      textLeft += metrics.iconSize + metrics.spaceX;
    }

    final textBounds = Rect.fromLTRB(
      textLeft,
      rect.top,
      rect.right - metrics.padX * 0.6,
      rect.bottom,
    );
    if (textBounds.width > 0) {
      BuiTypography.paintText(
        canvas,
        text,
        textBounds,
        metrics: metrics,
        color: textColor,
        align: TextAlign.left,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiDropdownItemPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.icon != icon ||
      oldDelegate.hasAnyIcon != hasAnyIcon ||
      oldDelegate.highlighted != highlighted ||
      oldDelegate.checked != checked ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
