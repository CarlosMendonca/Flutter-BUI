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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../search/bui_string_search.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_menu_item.dart';

/// Describes a top-level [BuiMenuBar] item so an open [BuiMenu] can switch
/// immediately when the pointer hovers or drags across sibling menu labels.
@immutable
class BuiMenuBarTarget {
  const BuiMenuBarTarget({
    required this.label,
    required this.items,
    required this.getGlobalRect,
  });

  final String label;
  final List<BuiMenuItem> items;
  final Rect? Function() getGlobalRect;
}

/// Handle returned by [BuiMenu.show] to observe, drag-drive, or dismiss an
/// open popup menu.
class BuiMenuController {
  BuiMenuController._();

  final Completer<void> _closedCompleter = Completer<void>();
  _BuiMenuOverlayState? _state;
  VoidCallback? _disposeEntry;
  bool _isOpen = true;

  /// Whether this popup menu is currently mounted and open.
  bool get isOpen => _isOpen;

  /// Completes when the menu finishes closing.
  Future<void> get closed => _closedCompleter.future;

  /// Closes the menu immediately if open.
  void dismiss() {
    if (!_isOpen) return;
    _isOpen = false;
    _disposeEntry?.call();
    _disposeEntry = null;
    _state = null;
    if (!_closedCompleter.isCompleted) {
      _closedCompleter.complete();
    }
  }

  /// Updates pointer position during a press-drag-release gesture started on
  /// [BuiMenuButton] or [BuiMenuBar].
  void updateDragGlobal(Offset globalPosition) {
    _state?._handleExternalDragMove(globalPosition);
  }

  /// Finishes a press-drag-release gesture started on [BuiMenuButton] or
  /// [BuiMenuBar].
  ///
  /// If released over an interactive leaf item, activates it and closes the
  /// menu. If released back on the originating button, leaves the menu open in
  /// click-open mode.
  void releaseDragGlobal(Offset globalPosition, {required bool draggedFar}) {
    _state?._handleExternalDragRelease(globalPosition, draggedFar: draggedFar);
  }

  /// Replaces the root menu in-place (used by [BuiMenuBar] when hovering across
  /// sibling top-level pulldown buttons).
  void replaceMenu({
    required Offset position,
    required List<BuiMenuItem> items,
    String? title,
    Rect? anchorRect,
    int activeBarIndex = -1,
  }) {
    _state?._replaceRootMenu(
      position: position,
      items: items,
      title: title,
      anchorRect: anchorRect,
      activeBarIndex: activeBarIndex,
    );
  }
}

class _FlattenedMenuEntry {
  const _FlattenedMenuEntry({required this.pathLabel, required this.item});

  final String pathLabel;
  final BuiMenuItem item;
}

class _MenuLevel {
  _MenuLevel({
    required this.items,
    required this.anchorGlobal,
    this.parentRowRectGlobal,
    this.title,
  });

  final List<BuiMenuItem> items;
  final Offset anchorGlobal;
  final Rect? parentRowRectGlobal;
  final String? title;
  int hoveredIndex = -1;
  Rect resolvedOverlayRect = Rect.zero;
  List<Rect> rowLocalRects = const <Rect>[];
}

/// Blender popup menu (`BK_menu` in `kit_menus.c`).
///
/// Supports:
/// - Click-open and press-drag-release selection
/// - Hover-opened nested submenus (`BuiMenuItem.submenu`) with viewport-edge flip
/// - Instant type-to-search flattening (`"Submenu ▸ Item"` via [BuiStringSearch]
///   and [BuiScopeController.recentSearchCache]) with live screen-reader match
///   count announcements
/// - Full keyboard navigation (`ArrowUp`, `ArrowDown`, `ArrowLeft`, `ArrowRight`,
///   `Enter`, `Backspace`, `Escape`).
class BuiMenu extends StatelessWidget {
  const BuiMenu({
    super.key,
    required this.items,
    this.title,
    this.minWidth,
    this.onDismissRequest,
  });

  final List<BuiMenuItem> items;
  final String? title;
  final double? minWidth;
  final VoidCallback? onDismissRequest;

  /// Opens a floating [BuiMenu] in the nearest [Overlay] and registers it in
  /// `BuiScope`'s LIFO popup stack.
  static BuiMenuController show({
    required BuildContext context,
    required Offset position,
    required List<BuiMenuItem> items,
    String? title,
    Rect? anchorRect,
    double? minWidth,
    VoidCallback? onClosed,
    List<BuiMenuBarTarget>? barTargets,
    int activeBarIndex = -1,
    ValueChanged<int>? onBarTargetActivated,
  }) {
    final controller = BuiMenuController._();
    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
    if (overlay == null) {
      controller.dismiss();
      onClosed?.call();
      return controller;
    }

    final scope = BuiScope.read(context);
    late final OverlayEntry overlayEntry;
    late final BuiPopupEntry popupEntry;

    var cleanedUp = false;
    void cleanup() {
      if (cleanedUp) return;
      cleanedUp = true;
      scope.removePopup(popupEntry);
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
      overlayEntry.dispose();
      onClosed?.call();
    }

    popupEntry = BuiPopupEntry(
      dismiss: controller.dismiss,
      containsGlobalPoint: (Offset pt) =>
          controller._state?._containsGlobalPoint(pt) ?? false,
    );
    controller._disposeEntry = cleanup;

    overlayEntry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        return _BuiMenuOverlay(
          controller: controller,
          scope: scope,
          initialPosition: position,
          initialItems: items,
          initialTitle: title,
          initialAnchorRect: anchorRect,
          minWidth: minWidth,
          barTargets: barTargets,
          initialActiveBarIndex: activeBarIndex,
          onBarTargetActivated: onBarTargetActivated,
        );
      },
    );

    scope.pushPopup(popupEntry);
    overlay.insert(overlayEntry);
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final panelLayout = _computePanelLayout(
      items: items,
      title: title,
      metrics: metrics,
      minWidth: minWidth ?? metrics.menuMinWidth,
      maxHeight: 480.0 * metrics.scale,
    );
    return SizedBox(
      width: panelLayout.size.width,
      height: panelLayout.size.height,
      child: _BuiMenuPanelSurface(
        items: items,
        title: title,
        layout: panelLayout,
        hoveredIndex: -1,
        theme: theme,
        metrics: metrics,
        onHoverRow: (_) {},
        onActivateRow: (int index) {
          final item = items[index];
          if (item.isInteractive && !item.hasSubmenu) {
            item.activate();
            onDismissRequest?.call();
          }
        },
      ),
    );
  }
}

class _MenuPanelLayout {
  const _MenuPanelLayout({
    required this.size,
    required this.titleRect,
    required this.rowRects,
    required this.contentHeight,
    required this.hasIconsOrChecks,
  });

  final Size size;
  final Rect? titleRect;
  final List<Rect> rowRects;
  final double contentHeight;
  final bool hasIconsOrChecks;
}

_MenuPanelLayout _computePanelLayout({
  required List<BuiMenuItem> items,
  required String? title,
  required BuiMetrics metrics,
  required double minWidth,
  required double maxHeight,
}) {
  final pad = metrics.menuPadding;
  final unit = metrics.unitDouble;
  final hasIconsOrChecks = items.any(
    (BuiMenuItem it) => it.icon != null || it.checked != null,
  );
  final leadW = hasIconsOrChecks
      ? (metrics.iconSize + 6.0 * metrics.scale)
      : 0.0;

  var maxRowW = minWidth;
  if (title != null && title.isNotEmpty) {
    final titleW =
        BuiTypography.measureWidth(title, metrics: metrics) +
        metrics.padX * 2.0 +
        pad * 2.0;
    maxRowW = math.max(maxRowW, titleW);
  }

  for (final item in items) {
    if (item.isSeparator) continue;
    final labelW = BuiTypography.measureWidth(item.label, metrics: metrics);
    var trailW = 0.0;
    if (item.hasSubmenu) {
      trailW = metrics.iconSize + metrics.padX;
    } else if (item.shortcut != null && item.shortcut!.isNotEmpty) {
      trailW =
          BuiTypography.measureWidth(item.shortcut!, metrics: metrics) +
          unit * 0.8;
    }
    final w = pad * 2.0 + metrics.padX * 2.0 + leadW + labelW + trailW;
    maxRowW = math.max(maxRowW, w);
  }

  final width = maxRowW.clamp(minWidth, 420.0 * metrics.scale).roundToDouble();
  final innerW = math.max(1.0, width - pad * 2.0);

  var y = pad;
  Rect? titleRect;
  if (title != null && title.isNotEmpty) {
    final th = (0.95 * unit).roundToDouble();
    titleRect = Rect.fromLTWH(pad, y, innerW, th);
    y += th;
  }

  final rowRects = <Rect>[];
  for (final item in items) {
    final double rh;
    switch (item.kind) {
      case BuiMenuItemKind.separator:
        rh = (0.45 * unit).roundToDouble();
      case BuiMenuItemKind.section:
        rh = (0.95 * unit).roundToDouble();
      case BuiMenuItemKind.action:
        rh = unit;
    }
    rowRects.add(Rect.fromLTWH(pad, y, innerW, rh));
    y += rh;
  }
  y += pad;

  final contentHeight = y;
  final clampedH = math.min(contentHeight, math.max(unit * 2.0, maxHeight));
  return _MenuPanelLayout(
    size: Size(width, clampedH),
    titleRect: titleRect,
    rowRects: rowRects,
    contentHeight: contentHeight,
    hasIconsOrChecks: hasIconsOrChecks,
  );
}

class _BuiMenuOverlay extends StatefulWidget {
  const _BuiMenuOverlay({
    required this.controller,
    required this.scope,
    required this.initialPosition,
    required this.initialItems,
    required this.initialTitle,
    required this.initialAnchorRect,
    required this.minWidth,
    required this.barTargets,
    required this.initialActiveBarIndex,
    required this.onBarTargetActivated,
  });

  final BuiMenuController controller;
  final BuiScopeController scope;
  final Offset initialPosition;
  final List<BuiMenuItem> initialItems;
  final String? initialTitle;
  final Rect? initialAnchorRect;
  final double? minWidth;
  final List<BuiMenuBarTarget>? barTargets;
  final int initialActiveBarIndex;
  final ValueChanged<int>? onBarTargetActivated;

  @override
  State<_BuiMenuOverlay> createState() => _BuiMenuOverlayState();
}

class _BuiMenuOverlayState extends State<_BuiMenuOverlay> {
  final GlobalKey _stackKey = GlobalKey();
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiMenuOverlay');

  late Offset _rootPosition;
  late List<BuiMenuItem> _rootItems;
  String? _rootTitle;
  Rect? _anchorRect;
  late int _activeBarIndex;

  final List<_MenuLevel> _levels = <_MenuLevel>[];

  // Instant Type-to-Search state (`kit_menus.c`)
  bool _searchActive = false;
  String _searchQuery = '';
  List<_FlattenedMenuEntry> _flattenedEntries = const <_FlattenedMenuEntry>[];
  List<_FlattenedMenuEntry> _searchResults = const <_FlattenedMenuEntry>[];
  int _searchSelectedIndex = 0;
  Rect _searchPanelOverlayRect = Rect.zero;
  List<Rect> _searchRowLocalRects = const <Rect>[];

  bool _pointerDownInsideMenu = false;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _rootPosition = widget.initialPosition;
    _rootItems = widget.initialItems;
    _rootTitle = widget.initialTitle;
    _anchorRect = widget.initialAnchorRect;
    _activeBarIndex = widget.initialActiveBarIndex;
    _resetLevels();
  }

  @override
  void dispose() {
    if (identical(widget.controller._state, this)) {
      widget.controller._state = null;
    }
    _focusNode.dispose();
    super.dispose();
  }

  void _resetLevels() {
    _levels
      ..clear()
      ..add(
        _MenuLevel(
          items: _rootItems,
          anchorGlobal: _rootPosition,
          title: _rootTitle,
        ),
      );
    _searchActive = false;
    _searchQuery = '';
    _flattenedEntries = _flattenItems(_rootItems, '');
    _searchResults = const <_FlattenedMenuEntry>[];
    _searchSelectedIndex = 0;
  }

  void _replaceRootMenu({
    required Offset position,
    required List<BuiMenuItem> items,
    String? title,
    Rect? anchorRect,
    int activeBarIndex = -1,
  }) {
    if (!mounted) return;
    setState(() {
      _rootPosition = position;
      _rootItems = items;
      _rootTitle = title;
      _anchorRect = anchorRect;
      _activeBarIndex = activeBarIndex;
      _resetLevels();
    });
    _focusNode.requestFocus();
  }

  static List<_FlattenedMenuEntry> _flattenItems(
    List<BuiMenuItem> items,
    String prefix,
  ) {
    final out = <_FlattenedMenuEntry>[];
    for (final item in items) {
      if (item.isSeparator || item.isSection || !item.enabled) continue;
      final path = prefix.isEmpty
          ? item.label
          : '$prefix $kBuiMenuArrowSep ${item.label}';
      if (item.hasSubmenu) {
        out.addAll(_flattenItems(item.submenu!, path));
      } else {
        out.add(_FlattenedMenuEntry(pathLabel: path, item: item));
      }
    }
    return out;
  }

  void _recomputeSearchResults() {
    final searcher = BuiStringSearch<_FlattenedMenuEntry>(
      heuristic: BuiSearchWordsHeuristic.lastGroup,
      recentCache: widget.scope.recentSearchCache,
    );
    for (final entry in _flattenedEntries) {
      searcher.add(entry.pathLabel, entry);
    }
    final matches = _searchQuery.trim().isEmpty
        ? List<_FlattenedMenuEntry>.of(_flattenedEntries)
        : searcher.query(_searchQuery);
    _searchResults = matches;
    if (_searchResults.isEmpty) {
      _searchSelectedIndex = -1;
    } else {
      _searchSelectedIndex = _searchSelectedIndex.clamp(
        0,
        _searchResults.length - 1,
      );
    }
  }

  Offset _globalToOverlay(Offset globalPoint) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return globalPoint;
    return box.globalToLocal(globalPoint);
  }

  bool _containsGlobalPoint(Offset globalPoint) {
    final local = _globalToOverlay(globalPoint);
    if (_searchActive) {
      if (_searchPanelOverlayRect.contains(local)) return true;
    } else {
      for (final lvl in _levels) {
        if (lvl.resolvedOverlayRect.contains(local)) return true;
      }
    }
    if (_anchorRect != null && _anchorRect!.contains(globalPoint)) {
      return true;
    }
    final targets = widget.barTargets;
    if (targets != null) {
      for (final t in targets) {
        final r = t.getGlobalRect();
        if (r != null && r.contains(globalPoint)) return true;
      }
    }
    return false;
  }

  int _hitBarTargetGlobal(Offset globalPoint) {
    final targets = widget.barTargets;
    if (targets == null) return -1;
    for (var i = 0; i < targets.length; i++) {
      final r = targets[i].getGlobalRect();
      if (r != null && r.contains(globalPoint)) return i;
    }
    return -1;
  }

  void _maybeSwitchBarTargetOnHover(Offset globalPoint) {
    final hitBar = _hitBarTargetGlobal(globalPoint);
    if (hitBar >= 0 && hitBar != _activeBarIndex) {
      widget.onBarTargetActivated?.call(hitBar);
    }
  }

  void _handleExternalDragMove(Offset globalPoint) {
    if (!mounted) return;
    final hitBar = _hitBarTargetGlobal(globalPoint);
    if (hitBar >= 0 && hitBar != _activeBarIndex) {
      widget.onBarTargetActivated?.call(hitBar);
      return;
    }
    final overlayPt = _globalToOverlay(globalPoint);
    if (_searchActive) {
      _updateSearchHoverAtOverlay(overlayPt);
    } else {
      _updateLevelHoverAtOverlay(overlayPt);
    }
  }

  void _handleExternalDragRelease(
    Offset globalPoint, {
    required bool draggedFar,
  }) {
    if (!mounted) return;
    final overlayPt = _globalToOverlay(globalPoint);

    if (_searchActive) {
      final idx = _hitSearchRowOverlay(overlayPt);
      if (idx >= 0 && idx < _searchResults.length) {
        _activateSearchEntry(_searchResults[idx]);
        return;
      }
    } else {
      for (var l = _levels.length - 1; l >= 0; l--) {
        final lvl = _levels[l];
        if (lvl.resolvedOverlayRect.contains(overlayPt)) {
          final localPt = overlayPt - lvl.resolvedOverlayRect.topLeft;
          final rowIdx = _hitRowInList(lvl.rowLocalRects, localPt);
          if (rowIdx >= 0 && rowIdx < lvl.items.length) {
            final item = lvl.items[rowIdx];
            if (item.isInteractive && !item.hasSubmenu) {
              _activateMenuItem(item, _pathForLevelItem(l, item.label));
            }
          }
          return;
        }
      }
    }

    // If released over the originating anchor button or menu bar target without
    // picking an item, keep the menu open in click-open mode!
    if (_anchorRect != null && _anchorRect!.contains(globalPoint)) {
      return;
    }
    if (_hitBarTargetGlobal(globalPoint) >= 0) {
      return;
    }
    if (draggedFar) {
      widget.controller.dismiss();
    }
  }

  String _pathForLevelItem(int levelIndex, String leafLabel) {
    if (levelIndex <= 0) return leafLabel;
    final parts = <String>[];
    for (var i = 0; i < levelIndex; i++) {
      final hi = _levels[i].hoveredIndex;
      if (hi >= 0 && hi < _levels[i].items.length) {
        parts.add(_levels[i].items[hi].label);
      }
    }
    parts.add(leafLabel);
    return parts.join(' $kBuiMenuArrowSep ');
  }

  int _hitRowInList(List<Rect> rects, Offset localPt) {
    for (var i = 0; i < rects.length; i++) {
      if (rects[i].contains(localPt)) return i;
    }
    return -1;
  }

  int _hitSearchRowOverlay(Offset overlayPt) {
    if (!_searchPanelOverlayRect.contains(overlayPt)) return -1;
    final localPt = overlayPt - _searchPanelOverlayRect.topLeft;
    return _hitRowInList(_searchRowLocalRects, localPt);
  }

  void _updateSearchHoverAtOverlay(Offset overlayPt) {
    final idx = _hitSearchRowOverlay(overlayPt);
    if (idx >= 0 && idx != _searchSelectedIndex) {
      setState(() => _searchSelectedIndex = idx);
    }
  }

  void _updateLevelHoverAtOverlay(Offset overlayPt) {
    for (var l = _levels.length - 1; l >= 0; l--) {
      final lvl = _levels[l];
      if (!lvl.resolvedOverlayRect.contains(overlayPt)) continue;
      final localPt = overlayPt - lvl.resolvedOverlayRect.topLeft;
      final rowIdx = _hitRowInList(lvl.rowLocalRects, localPt);
      _hoverRowAtLevel(l, rowIdx);
      return;
    }
  }

  void _hoverRowAtLevel(int levelIndex, int rowIndex) {
    if (levelIndex < 0 || levelIndex >= _levels.length) return;
    final lvl = _levels[levelIndex];
    if (rowIndex < 0 || rowIndex >= lvl.items.length) {
      if (lvl.hoveredIndex != -1 && levelIndex == _levels.length - 1) {
        setState(() => lvl.hoveredIndex = -1);
      }
      return;
    }

    final item = lvl.items[rowIndex];
    if (!item.isInteractive) {
      setState(() {
        lvl.hoveredIndex = -1;
        if (_levels.length > levelIndex + 1) {
          _levels.removeRange(levelIndex + 1, _levels.length);
        }
      });
      return;
    }

    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    Rect? rowGlobal;
    if (rowIndex < lvl.rowLocalRects.length) {
      final rowOverlay = lvl.rowLocalRects[rowIndex].shift(
        lvl.resolvedOverlayRect.topLeft,
      );
      rowGlobal = box != null && box.hasSize
          ? Rect.fromPoints(
              box.localToGlobal(rowOverlay.topLeft),
              box.localToGlobal(rowOverlay.bottomRight),
            )
          : rowOverlay;
    }

    setState(() {
      lvl.hoveredIndex = rowIndex;
      if (_levels.length > levelIndex + 1) {
        _levels.removeRange(levelIndex + 1, _levels.length);
      }
      if (item.hasSubmenu && rowGlobal != null) {
        _levels.add(
          _MenuLevel(
            items: item.submenu!,
            anchorGlobal: rowGlobal.topRight,
            parentRowRectGlobal: rowGlobal,
          ),
        );
      }
    });
  }

  void _activateMenuItem(BuiMenuItem item, String recordLabel) {
    if (!item.isInteractive || item.hasSubmenu) return;
    widget.scope.recentSearchCache.recordSelection(recordLabel);
    widget.controller.dismiss();
    item.activate();
  }

  void _activateSearchEntry(_FlattenedMenuEntry entry) {
    if (!entry.item.isInteractive) return;
    widget.scope.recentSearchCache.recordSelection(entry.pathLabel);
    widget.controller.dismiss();
    entry.item.activate();
  }

  int _nextInteractiveIndex(List<BuiMenuItem> items, int start, int delta) {
    if (items.isEmpty) return -1;
    var idx = start;
    for (var step = 0; step < items.length; step++) {
      idx = (idx + delta) % items.length;
      if (idx < 0) idx += items.length;
      if (items[idx].isInteractive) return idx;
    }
    return -1;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;

    if (key == LogicalKeyboardKey.escape) {
      if (_searchActive) {
        setState(() {
          _searchActive = false;
          _searchQuery = '';
        });
        return KeyEventResult.handled;
      }
      if (_levels.length > 1) {
        setState(() => _levels.removeLast());
        return KeyEventResult.handled;
      }
      widget.controller.dismiss();
      return KeyEventResult.handled;
    }

    if (_searchActive) {
      if (key == LogicalKeyboardKey.arrowDown) {
        if (_searchResults.isNotEmpty) {
          setState(() {
            _searchSelectedIndex =
                (_searchSelectedIndex + 1) % _searchResults.length;
          });
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        if (_searchResults.isNotEmpty) {
          setState(() {
            _searchSelectedIndex = (_searchSelectedIndex - 1 < 0)
                ? _searchResults.length - 1
                : _searchSelectedIndex - 1;
          });
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        if (_searchSelectedIndex >= 0 &&
            _searchSelectedIndex < _searchResults.length) {
          _activateSearchEntry(_searchResults[_searchSelectedIndex]);
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.backspace) {
        setState(() {
          if (_searchQuery.isNotEmpty) {
            final runes = _searchQuery.runes.toList();
            runes.removeLast();
            _searchQuery = String.fromCharCodes(runes);
          }
          if (_searchQuery.isEmpty) {
            _searchActive = false;
          } else {
            _recomputeSearchResults();
          }
        });
        return KeyEventResult.handled;
      }
    } else {
      final deepestIdx = _levels.length - 1;
      final deepest = _levels[deepestIdx];

      if (key == LogicalKeyboardKey.arrowDown) {
        final next = _nextInteractiveIndex(
          deepest.items,
          deepest.hoveredIndex < 0 ? -1 : deepest.hoveredIndex,
          1,
        );
        if (next >= 0) {
          setState(() => deepest.hoveredIndex = next);
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        final prev = _nextInteractiveIndex(
          deepest.items,
          deepest.hoveredIndex < 0 ? 0 : deepest.hoveredIndex,
          -1,
        );
        if (prev >= 0) {
          setState(() => deepest.hoveredIndex = prev);
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        final hi = deepest.hoveredIndex;
        if (hi >= 0 &&
            hi < deepest.items.length &&
            deepest.items[hi].hasSubmenu &&
            deepest.items[hi].isInteractive) {
          _hoverRowAtLevel(deepestIdx, hi);
          if (_levels.length > deepestIdx + 1) {
            final child = _levels.last;
            final first = _nextInteractiveIndex(child.items, -1, 1);
            setState(() => child.hoveredIndex = first);
          }
          return KeyEventResult.handled;
        }
        final targets = widget.barTargets;
        if (targets != null && targets.isNotEmpty && _activeBarIndex >= 0) {
          final nextBar = (_activeBarIndex + 1) % targets.length;
          widget.onBarTargetActivated?.call(nextBar);
          return KeyEventResult.handled;
        }
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        if (_levels.length > 1) {
          setState(() => _levels.removeLast());
          return KeyEventResult.handled;
        }
        final targets = widget.barTargets;
        if (targets != null && targets.isNotEmpty && _activeBarIndex >= 0) {
          final prevBar =
              (_activeBarIndex - 1 + targets.length) % targets.length;
          widget.onBarTargetActivated?.call(prevBar);
          return KeyEventResult.handled;
        }
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        final hi = deepest.hoveredIndex;
        if (hi >= 0 && hi < deepest.items.length) {
          final item = deepest.items[hi];
          if (item.hasSubmenu && item.isInteractive) {
            _hoverRowAtLevel(deepestIdx, hi);
            if (_levels.length > deepestIdx + 1) {
              final child = _levels.last;
              setState(() {
                child.hoveredIndex = _nextInteractiveIndex(child.items, -1, 1);
              });
            }
          } else if (item.isInteractive) {
            _activateMenuItem(item, _pathForLevelItem(deepestIdx, item.label));
          }
        }
        return KeyEventResult.handled;
      }
    }

    // Printable character -> Instant Type-to-Search (`kit_menus.c`)
    final ch = event.character;
    if (!ctrlOrMeta && !alt && ch != null && ch.isNotEmpty) {
      final runes = ch.runes.where((int r) => r >= 0x20 && r != 0x7F).toList();
      if (runes.isNotEmpty && _searchQuery.length < 256) {
        final appendStr = String.fromCharCodes(runes);
        // Ignore leading space when not yet searching unless there are entries.
        if (_searchActive || appendStr.trim().isNotEmpty) {
          setState(() {
            _searchActive = true;
            _searchQuery = '$_searchQuery$appendStr';
            _searchSelectedIndex = 0;
            _recomputeSearchResults();
          });
          return KeyEventResult.handled;
        }
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.scope.theme;
    final metrics = widget.scope.metrics;
    final minW = widget.minWidth ?? metrics.menuMinWidth;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 1920.0;
          final maxH = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 1080.0;
          final overlaySize = Size(maxW, maxH);

          final stackChildren = <Widget>[
            // Full-screen barrier catching outside clicks and sibling bar hovers.
            Positioned.fill(
              child: MouseRegion(
                hitTestBehavior: HitTestBehavior.translucent,
                onHover: (PointerHoverEvent ev) {
                  _maybeSwitchBarTargetOnHover(ev.position);
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent ev) {
                    final hitBar = _hitBarTargetGlobal(ev.position);
                    if (hitBar >= 0) {
                      if (hitBar == _activeBarIndex) {
                        widget.controller.dismiss();
                      } else {
                        widget.onBarTargetActivated?.call(hitBar);
                      }
                      return;
                    }
                    widget.controller.dismiss();
                  },
                ),
              ),
            ),
          ];

          if (_searchActive) {
            stackChildren.add(
              _buildSearchPanel(
                overlaySize: overlaySize,
                theme: theme,
                metrics: metrics,
                minWidth: math.max(minW, 11.0 * metrics.unit),
              ),
            );
          } else {
            stackChildren.addAll(
              _buildHierarchicalPanels(
                overlaySize: overlaySize,
                theme: theme,
                metrics: metrics,
                minWidth: minW,
              ),
            );
          }

          return Stack(
            key: _stackKey,
            fit: StackFit.expand,
            children: stackChildren,
          );
        },
      ),
    );
  }

  List<Widget> _buildHierarchicalPanels({
    required Size overlaySize,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required double minWidth,
  }) {
    final out = <Widget>[];
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final maxPanelH = math.max(metrics.unit * 3.0, overlaySize.height - 12.0);

    for (var l = 0; l < _levels.length; l++) {
      final lvl = _levels[l];
      final layout = _computePanelLayout(
        items: lvl.items,
        title: lvl.title,
        metrics: metrics,
        minWidth: l == 0 ? minWidth : metrics.menuMinWidth,
        maxHeight: maxPanelH,
      );
      lvl.rowLocalRects = layout.rowRects;

      final pw = layout.size.width;
      final ph = layout.size.height;

      Offset anchorLocal = box != null && box.hasSize
          ? box.globalToLocal(lvl.anchorGlobal)
          : lvl.anchorGlobal;

      double left;
      double top;
      if (l == 0) {
        left = anchorLocal.dx;
        top = anchorLocal.dy;
        if (left + pw > overlaySize.width - 4.0) {
          left = math.max(4.0, overlaySize.width - pw - 4.0);
        }
        if (top + ph > overlaySize.height - 4.0) {
          if (_anchorRect != null) {
            final anchorTopLocal = box != null && box.hasSize
                ? box.globalToLocal(_anchorRect!.topLeft).dy
                : _anchorRect!.top;
            if (anchorTopLocal - ph >= 4.0) {
              top = anchorTopLocal - ph;
            } else {
              top = math.max(4.0, overlaySize.height - ph - 4.0);
            }
          } else {
            top = math.max(4.0, overlaySize.height - ph - 4.0);
          }
        }
        left = math.max(4.0, left);
        top = math.max(4.0, top);
      } else {
        final prevRect = _levels[l - 1].resolvedOverlayRect;
        final overlap = 2.0 * metrics.scale;
        left = prevRect.right - overlap;
        if (left + pw > overlaySize.width - 4.0) {
          left = math.max(4.0, prevRect.left - pw + overlap);
        }
        if (lvl.parentRowRectGlobal != null) {
          anchorLocal = box != null && box.hasSize
              ? box.globalToLocal(lvl.parentRowRectGlobal!.topLeft)
              : lvl.parentRowRectGlobal!.topLeft;
        }
        top = (anchorLocal.dy - metrics.menuPadding).clamp(
          4.0,
          math.max(4.0, overlaySize.height - ph - 4.0),
        );
      }

      final panelRect = Rect.fromLTWH(
        left.roundToDouble(),
        top.roundToDouble(),
        pw,
        ph,
      );
      lvl.resolvedOverlayRect = panelRect;

      final levelIdx = l;
      out.add(
        Positioned.fromRect(
          rect: panelRect,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (PointerDownEvent ev) {
              _pointerDownInsideMenu = true;
              final rowIdx = _hitRowInList(layout.rowRects, ev.localPosition);
              _hoverRowAtLevel(levelIdx, rowIdx);
            },
            onPointerMove: (PointerMoveEvent ev) {
              _maybeSwitchBarTargetOnHover(ev.position);
              _updateLevelHoverAtOverlay(_globalToOverlay(ev.position));
            },
            onPointerUp: (PointerUpEvent ev) {
              final rowIdx = _hitRowInList(layout.rowRects, ev.localPosition);
              if (rowIdx >= 0 && rowIdx < lvl.items.length) {
                final item = lvl.items[rowIdx];
                if (item.isInteractive && !item.hasSubmenu) {
                  _activateMenuItem(
                    item,
                    _pathForLevelItem(levelIdx, item.label),
                  );
                } else if (item.isInteractive && item.hasSubmenu) {
                  _hoverRowAtLevel(levelIdx, rowIdx);
                }
              } else if (_pointerDownInsideMenu) {
                _pointerDownInsideMenu = false;
              }
            },
            child: _BuiMenuPanelSurface(
              items: lvl.items,
              title: lvl.title,
              layout: layout,
              hoveredIndex: lvl.hoveredIndex,
              theme: theme,
              metrics: metrics,
              onHoverRow: (int rowIdx) => _hoverRowAtLevel(levelIdx, rowIdx),
              onActivateRow: (int rowIdx) {
                final item = lvl.items[rowIdx];
                if (item.isInteractive && !item.hasSubmenu) {
                  _activateMenuItem(
                    item,
                    _pathForLevelItem(levelIdx, item.label),
                  );
                } else if (item.isInteractive && item.hasSubmenu) {
                  _hoverRowAtLevel(levelIdx, rowIdx);
                }
              },
            ),
          ),
        ),
      );
    }

    return out;
  }

  Widget _buildSearchPanel({
    required Size overlaySize,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required double minWidth,
  }) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final pad = metrics.menuPadding;
    final unit = metrics.unitDouble;
    final headerH = unit + pad;

    var maxW = minWidth;
    for (final entry in _searchResults) {
      final labelW = BuiTypography.measureWidth(
        entry.pathLabel,
        metrics: metrics,
      );
      final scW =
          (entry.item.shortcut != null && entry.item.shortcut!.isNotEmpty)
          ? BuiTypography.measureWidth(entry.item.shortcut!, metrics: metrics) +
                unit * 0.8
          : 0.0;
      final rowW =
          pad * 2.0 + metrics.padX * 2.0 + metrics.iconSize + labelW + scW;
      maxW = math.max(maxW, rowW);
    }
    final pw = maxW.clamp(minWidth, 460.0 * metrics.scale).roundToDouble();
    final innerW = pw - pad * 2.0;

    const maxVisibleRows = 12;
    final visibleCount = math.max(
      1,
      math.min(_searchResults.length, maxVisibleRows),
    );
    final ph = (pad * 2.0 + headerH + visibleCount * unit)
        .clamp(unit * 2.5, math.max(unit * 2.5, overlaySize.height - 12.0))
        .roundToDouble();

    final anchorLocal = box != null && box.hasSize
        ? box.globalToLocal(_rootPosition)
        : _rootPosition;
    final left = anchorLocal.dx
        .clamp(4.0, math.max(4.0, overlaySize.width - pw - 4.0))
        .roundToDouble();
    final top = anchorLocal.dy
        .clamp(4.0, math.max(4.0, overlaySize.height - ph - 4.0))
        .roundToDouble();

    final panelRect = Rect.fromLTWH(left, top, pw, ph);
    _searchPanelOverlayRect = panelRect;

    final rowRects = <Rect>[];
    final rowCount = math.min(_searchResults.length, maxVisibleRows);
    for (var i = 0; i < rowCount; i++) {
      rowRects.add(Rect.fromLTWH(pad, pad + headerH + i * unit, innerW, unit));
    }
    _searchRowLocalRects = rowRects;

    final matchAnnouncement = _searchResults.length == 1
        ? '1 match for $_searchQuery'
        : '${_searchResults.length} matches for $_searchQuery';

    final searchHeaderRect = Rect.fromLTWH(pad, pad, innerW, unit);
    final clearHitRect = Rect.fromLTWH(
      searchHeaderRect.right - unit,
      searchHeaderRect.top,
      unit,
      unit,
    );

    return Positioned.fromRect(
      rect: panelRect,
      child: Semantics(
        namesRoute: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: 'Menu search',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent ev) {
            if (clearHitRect.contains(ev.localPosition)) {
              setState(() {
                _searchActive = false;
                _searchQuery = '';
              });
              return;
            }
            final idx = _hitRowInList(rowRects, ev.localPosition);
            if (idx >= 0) {
              setState(() => _searchSelectedIndex = idx);
            }
          },
          onPointerMove: (PointerMoveEvent ev) {
            final idx = _hitRowInList(rowRects, ev.localPosition);
            if (idx >= 0 && idx != _searchSelectedIndex) {
              setState(() => _searchSelectedIndex = idx);
            }
          },
          onPointerUp: (PointerUpEvent ev) {
            if (clearHitRect.contains(ev.localPosition)) return;
            final idx = _hitRowInList(rowRects, ev.localPosition);
            if (idx >= 0 && idx < _searchResults.length) {
              _activateSearchEntry(_searchResults[idx]);
            }
          },
          child: MouseRegion(
            onHover: (PointerHoverEvent ev) {
              final idx = _hitRowInList(rowRects, ev.localPosition);
              if (idx >= 0 && idx != _searchSelectedIndex) {
                setState(() => _searchSelectedIndex = idx);
              }
            },
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ListenableBuilder(
                    listenable: BuiIconCache.instance,
                    builder: (BuildContext context, _) {
                      return CustomPaint(
                        painter: _BuiMenuSearchPainter(
                          query: _searchQuery,
                          results: _searchResults,
                          rowRects: rowRects,
                          selectedIndex: _searchSelectedIndex,
                          searchBoxRect: searchHeaderRect,
                          theme: theme,
                          metrics: metrics,
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  width: 1,
                  height: 1,
                  child: Semantics(liveRegion: true, label: matchAnnouncement),
                ),
                for (var i = 0; i < rowCount; i++)
                  Positioned.fromRect(
                    rect: rowRects[i],
                    child: Semantics(
                      button: true,
                      selected: i == _searchSelectedIndex,
                      enabled: _searchResults[i].item.enabled,
                      label: _searchResults[i].pathLabel,
                      onTap: () => _activateSearchEntry(_searchResults[i]),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiMenuPanelSurface extends StatelessWidget {
  const _BuiMenuPanelSurface({
    required this.items,
    required this.title,
    required this.layout,
    required this.hoveredIndex,
    required this.theme,
    required this.metrics,
    required this.onHoverRow,
    required this.onActivateRow,
  });

  final List<BuiMenuItem> items;
  final String? title;
  final _MenuPanelLayout layout;
  final int hoveredIndex;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final ValueChanged<int> onHoverRow;
  final ValueChanged<int> onActivateRow;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      namesRoute: true,
      scopesRoute: true,
      explicitChildNodes: true,
      label: title ?? 'Menu',
      child: MouseRegion(
        onHover: (PointerHoverEvent ev) {
          for (var i = 0; i < layout.rowRects.length; i++) {
            if (layout.rowRects[i].contains(ev.localPosition)) {
              onHoverRow(i);
              return;
            }
          }
        },
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ListenableBuilder(
                listenable: BuiIconCache.instance,
                builder: (BuildContext context, _) {
                  return CustomPaint(
                    painter: _BuiMenuPanelPainter(
                      items: items,
                      title: title,
                      layout: layout,
                      hoveredIndex: hoveredIndex,
                      theme: theme,
                      metrics: metrics,
                    ),
                  );
                },
              ),
            ),
            for (var i = 0; i < items.length; i++)
              if (!items[i].isSeparator)
                Positioned.fromRect(
                  rect: layout.rowRects[i],
                  child: Semantics(
                    button: items[i].kind == BuiMenuItemKind.action,
                    header: items[i].isSection,
                    enabled: items[i].isSection ? null : items[i].enabled,
                    checked: items[i].checked,
                    label:
                        items[i].shortcut != null &&
                            items[i].shortcut!.isNotEmpty
                        ? '${items[i].label}, ${items[i].shortcut}'
                        : items[i].label,
                    onTap: items[i].isInteractive
                        ? () => onActivateRow(i)
                        : null,
                    child: const SizedBox.expand(),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

void _paintSubmenuRightArrow(
  Canvas canvas,
  Offset center,
  double size,
  Color color,
) {
  if (BuiIconCache.instance.isPackLoaded) {
    BuiIconPainter.paint(
      canvas,
      icon: BuiIcons.rightarrow,
      center: center,
      size: size,
      themeTextColor: color,
      colorOverride: color,
    );
    return;
  }
  final r = size * 0.22;
  final path = Path()
    ..moveTo(center.dx - r * 0.5, center.dy - r)
    ..lineTo(center.dx + r * 0.6, center.dy)
    ..lineTo(center.dx - r * 0.5, center.dy + r);
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, size * 0.095)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

void _paintMenuPathText(
  Canvas canvas,
  String pathText,
  Rect bounds, {
  required BuiMetrics metrics,
  required Color color,
}) {
  const sepToken = ' $kBuiMenuArrowSep ';
  if (!pathText.contains(sepToken)) {
    BuiTypography.paintText(
      canvas,
      pathText,
      bounds,
      metrics: metrics,
      color: color,
    );
    return;
  }
  final segments = pathText.split(sepToken);
  var x = bounds.left;
  final triGap = 14.0 * metrics.scale;
  for (var i = 0; i < segments.length; i++) {
    if (x >= bounds.right) break;
    final seg = segments[i];
    final isLast = i == segments.length - 1;
    final segColor = isLast ? color : color.withValues(alpha: color.a * 0.72);
    final segW = math.min(
      bounds.right - x,
      BuiTypography.measureWidth(seg, metrics: metrics) + 2.0,
    );
    BuiTypography.paintText(
      canvas,
      seg,
      Rect.fromLTWH(x, bounds.top, segW, bounds.height),
      metrics: metrics,
      color: segColor,
      ellipsis: isLast,
    );
    x += segW;
    if (!isLast && x + triGap <= bounds.right) {
      final cx = x + triGap * 0.5;
      final cy = bounds.center.dy;
      final r = 2.6 * metrics.scale;
      final tri = Path()
        ..moveTo(cx - r * 0.6, cy - r)
        ..lineTo(cx + r * 0.8, cy)
        ..lineTo(cx - r * 0.6, cy + r)
        ..close();
      canvas.drawPath(
        tri,
        Paint()..color = color.withValues(alpha: color.a * 0.6),
      );
      x += triGap;
    }
  }
}

class _BuiMenuPanelPainter extends CustomPainter {
  const _BuiMenuPanelPainter({
    required this.items,
    required this.title,
    required this.layout,
    required this.hoveredIndex,
    required this.theme,
    required this.metrics,
  });

  final List<BuiMenuItem> items;
  final String? title;
  final _MenuPanelLayout layout;
  final int hoveredIndex;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final panelRect = Offset.zero & size;
    final backRad = theme.menuBack.roundness * metrics.unit;

    BuiWidgetPainter.paintPopupShadow(
      canvas,
      panelRect,
      radius: backRad,
      theme: theme,
      metrics: metrics,
    );

    final backColors = BuiWidgetPainter.paintWidgetBase(
      canvas,
      panelRect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
    );

    canvas.save();
    canvas.clipRRect(
      BuiCorners.toRRect(
        panelRect.deflate(metrics.px),
        BuiCorners.all,
        backRad,
      ),
    );

    if (title != null && title!.isNotEmpty && layout.titleRect != null) {
      final tr = layout.titleRect!;
      BuiTypography.paintText(
        canvas,
        title!,
        Rect.fromLTWH(
          tr.left + metrics.padX,
          tr.top,
          math.max(0.0, tr.width - metrics.padX * 2.0),
          tr.height,
        ),
        metrics: metrics,
        color: backColors.text.withValues(alpha: 0.65),
      );
    }

    final leadColW = layout.hasIconsOrChecks
        ? (metrics.iconSize + 6.0 * metrics.scale)
        : 0.0;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final rr = layout.rowRects[i];
      if (rr.top > size.height) break;

      if (item.isSeparator) {
        final y = rr.center.dy.roundToDouble() + 0.5 * metrics.px;
        canvas.drawLine(
          Offset(rr.left + 4.0 * metrics.scale, y),
          Offset(rr.right - 4.0 * metrics.scale, y),
          Paint()
            ..color = backColors.text.withValues(alpha: 0.16)
            ..strokeWidth = metrics.px,
        );
        continue;
      }

      if (item.isSection) {
        BuiTypography.paintText(
          canvas,
          item.label,
          Rect.fromLTWH(
            rr.left + metrics.padX,
            rr.top,
            math.max(0.0, rr.width - metrics.padX * 2.0),
            rr.height,
          ),
          metrics: metrics,
          color: backColors.text.withValues(alpha: 0.62),
          bold: true,
        );
        continue;
      }

      final isHovered = i == hoveredIndex && item.isInteractive;
      var textColor = isHovered
          ? theme.menuItem.textSelected
          : theme.menuItem.text;
      if (!item.enabled) {
        textColor = textColor.withValues(alpha: textColor.a * 0.45);
      }

      if (isHovered) {
        BuiWidgetPainter.paintWidgetBase(
          canvas,
          rr,
          wcol: theme.menuItem,
          theme: theme,
          metrics: metrics,
          state: BuiWidgetState.selected,
          roundnessOverride: 0.2,
        );
      }

      final contentLeft = rr.left + metrics.padX;
      if (item.checked != null) {
        final boxSize = (14.0 * metrics.scale).roundToDouble();
        final chkRect = Rect.fromCenter(
          center: Offset(contentLeft + boxSize * 0.5, rr.center.dy),
          width: boxSize,
          height: boxSize,
        );
        var chkState = item.checked!
            ? BuiWidgetState.selected
            : BuiWidgetState.none;
        if (!item.enabled) chkState |= BuiWidgetState.disabled;
        final chkColors = BuiWidgetPainter.paintWidgetBase(
          canvas,
          chkRect,
          wcol: theme.option,
          theme: theme,
          metrics: metrics,
          state: chkState,
        );
        if (item.checked!) {
          BuiWidgetPainter.paintCheckmark(
            canvas,
            chkRect,
            chkColors.item,
            metrics.scale,
          );
        }
      } else if (item.icon != null) {
        final iconData = resolveBuiIcon(item.icon);
        if (iconData != null) {
          BuiIconPainter.paint(
            canvas,
            icon: iconData,
            center: Offset(contentLeft + metrics.iconSize * 0.5, rr.center.dy),
            size: metrics.iconSize,
            themeTextColor: textColor,
            opacity: item.enabled ? 1.0 : 0.45,
          );
        }
      }

      var rightLimit = rr.right - metrics.padX;
      if (item.hasSubmenu) {
        _paintSubmenuRightArrow(
          canvas,
          Offset(rr.right - metrics.iconSize * 0.55, rr.center.dy),
          metrics.iconSize * 0.85,
          textColor.withValues(alpha: textColor.a * 0.85),
        );
        rightLimit -= metrics.iconSize;
      } else if (item.shortcut != null && item.shortcut!.isNotEmpty) {
        final scW =
            BuiTypography.measureWidth(item.shortcut!, metrics: metrics) + 2.0;
        BuiTypography.paintText(
          canvas,
          item.shortcut!,
          Rect.fromLTWH(rightLimit - scW, rr.top, scW, rr.height),
          metrics: metrics,
          color: textColor.withValues(alpha: textColor.a * 0.58),
          align: TextAlign.right,
        );
        rightLimit -= scW + 8.0 * metrics.scale;
      }

      final labelLeft = contentLeft + leadColW;
      if (rightLimit > labelLeft) {
        BuiTypography.paintText(
          canvas,
          item.label,
          Rect.fromLTWH(labelLeft, rr.top, rightLimit - labelLeft, rr.height),
          metrics: metrics,
          color: textColor,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BuiMenuPanelPainter oldDelegate) =>
      oldDelegate.items != items ||
      oldDelegate.title != title ||
      oldDelegate.hoveredIndex != hoveredIndex ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiMenuSearchPainter extends CustomPainter {
  const _BuiMenuSearchPainter({
    required this.query,
    required this.results,
    required this.rowRects,
    required this.selectedIndex,
    required this.searchBoxRect,
    required this.theme,
    required this.metrics,
  });

  final String query;
  final List<_FlattenedMenuEntry> results;
  final List<Rect> rowRects;
  final int selectedIndex;
  final Rect searchBoxRect;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final panelRect = Offset.zero & size;
    final backRad = theme.menuBack.roundness * metrics.unit;

    BuiWidgetPainter.paintPopupShadow(
      canvas,
      panelRect,
      radius: backRad,
      theme: theme,
      metrics: metrics,
    );

    final backColors = BuiWidgetPainter.paintWidgetBase(
      canvas,
      panelRect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
    );

    // Search text box at top of menu
    final tfColors = BuiWidgetPainter.paintWidgetBase(
      canvas,
      searchBoxRect,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.selected,
    );

    final iconCenter = Offset(
      searchBoxRect.left + metrics.padX + metrics.iconSize * 0.45,
      searchBoxRect.center.dy,
    );
    BuiIconPainter.paint(
      canvas,
      icon: BuiIcons.viewzoom,
      center: iconCenter,
      size: metrics.iconSize * 0.9,
      themeTextColor: tfColors.text.withValues(alpha: 0.75),
    );

    final queryLeft =
        iconCenter.dx + metrics.iconSize * 0.65 + 4.0 * metrics.scale;
    final queryRight = searchBoxRect.right - metrics.unitDouble;
    if (queryRight > queryLeft) {
      final qRect = Rect.fromLTWH(
        queryLeft,
        searchBoxRect.top,
        queryRight - queryLeft,
        searchBoxRect.height,
      );
      BuiTypography.paintText(
        canvas,
        query,
        qRect,
        metrics: metrics,
        color: tfColors.text,
      );
      final qW = math.min(
        qRect.width,
        BuiTypography.measureWidth(query, metrics: metrics),
      );
      final caretX = (queryLeft + qW + 1.0 * metrics.scale).roundToDouble();
      canvas.drawLine(
        Offset(caretX, searchBoxRect.top + 4.0 * metrics.scale),
        Offset(caretX, searchBoxRect.bottom - 4.0 * metrics.scale),
        Paint()
          ..color = theme.cursor
          ..strokeWidth = math.max(1.0, 1.4 * metrics.scale),
      );
    }

    BuiIconPainter.paint(
      canvas,
      icon: BuiIcons.x,
      center: Offset(
        searchBoxRect.right - metrics.unitDouble * 0.5,
        searchBoxRect.center.dy,
      ),
      size: metrics.iconSize * 0.8,
      themeTextColor: tfColors.text.withValues(alpha: 0.7),
    );

    if (results.isEmpty) {
      final emptyRect = Rect.fromLTWH(
        searchBoxRect.left + metrics.padX,
        searchBoxRect.bottom + metrics.menuPadding,
        searchBoxRect.width - metrics.padX * 2.0,
        metrics.unitDouble,
      );
      BuiTypography.paintText(
        canvas,
        'No Results',
        emptyRect,
        metrics: metrics,
        color: backColors.text.withValues(alpha: 0.55),
      );
      return;
    }

    for (var i = 0; i < rowRects.length && i < results.length; i++) {
      final rr = rowRects[i];
      final entry = results[i];
      final isSel = i == selectedIndex;
      if (isSel) {
        BuiWidgetPainter.paintWidgetBase(
          canvas,
          rr,
          wcol: theme.menuItem,
          theme: theme,
          metrics: metrics,
          state: BuiWidgetState.selected,
          roundnessOverride: 0.2,
        );
      }
      final textColor = isSel
          ? theme.menuItem.textSelected
          : theme.menuItem.text;
      final leadLeft = rr.left + metrics.padX;
      if (entry.item.icon != null) {
        final iconData = resolveBuiIcon(entry.item.icon);
        if (iconData != null) {
          BuiIconPainter.paint(
            canvas,
            icon: iconData,
            center: Offset(leadLeft + metrics.iconSize * 0.5, rr.center.dy),
            size: metrics.iconSize,
            themeTextColor: textColor,
          );
        }
      }
      var rightLimit = rr.right - metrics.padX;
      if (entry.item.shortcut != null && entry.item.shortcut!.isNotEmpty) {
        final scW =
            BuiTypography.measureWidth(entry.item.shortcut!, metrics: metrics) +
            2.0;
        BuiTypography.paintText(
          canvas,
          entry.item.shortcut!,
          Rect.fromLTWH(rightLimit - scW, rr.top, scW, rr.height),
          metrics: metrics,
          color: textColor.withValues(alpha: 0.58),
          align: TextAlign.right,
        );
        rightLimit -= scW + 8.0 * metrics.scale;
      }
      final pathLeft = leadLeft + metrics.iconSize + 6.0 * metrics.scale;
      if (rightLimit > pathLeft) {
        _paintMenuPathText(
          canvas,
          entry.pathLabel,
          Rect.fromLTWH(pathLeft, rr.top, rightLimit - pathLeft, rr.height),
          metrics: metrics,
          color: textColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BuiMenuSearchPainter oldDelegate) =>
      oldDelegate.query != query ||
      oldDelegate.results != results ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
