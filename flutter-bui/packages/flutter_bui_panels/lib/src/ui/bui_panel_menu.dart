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
import 'package:flutter_bui/flutter_bui.dart';

import '../controller/bui_panel_view_type.dart';
import 'bui_panel_theme.dart';

const double _kMenuRowHeight = 26.0;
const double _kMenuSeparatorHeight = 9.0;
const double _kMenuPadding = 4.0;
const double _kMenuMinWidth = 176.0;
const double _kMenuCharWidth = 7.2;

/// Maps built-in [BuiBuiltinMenuIds] to matching Blender icons.
BuiIconData? iconForBuiltinPanelMenuId(String? id) {
  if (id == null) {
    return null;
  }
  return switch (id) {
    BuiBuiltinMenuIds.maximize => BuiIcons.fullscreenEnter,
    BuiBuiltinMenuIds.float => BuiIcons.window,
    BuiBuiltinMenuIds.dock => BuiIcons.areaDock,
    BuiBuiltinMenuIds.move => BuiIcons.arrowLeftright,
    BuiBuiltinMenuIds.splitRight => BuiIcons.splitHorizontal,
    BuiBuiltinMenuIds.splitBelow => BuiIcons.splitVertical,
    BuiBuiltinMenuIds.hide => BuiIcons.hideOn,
    BuiBuiltinMenuIds.close || BuiBuiltinMenuIds.closeOthers => BuiIcons.x,
    _ => null,
  };
}

/// Converts panel menu entries into native `flutter_bui` [BuiMenuItem]s for
/// interop with [BuiMenu] and [BuiMenuButton].
List<BuiMenuItem> toBuiMenuItems(List<BuiPanelMenuEntry> entries) {
  return <BuiMenuItem>[
    for (final BuiPanelMenuEntry entry in entries)
      switch (entry) {
        BuiPanelMenuSeparator() => const BuiMenuItem.separator(),
        BuiPanelMenuItem() => BuiMenuItem(
          label: entry.label,
          icon: iconForBuiltinPanelMenuId(entry.id),
          shortcut: entry.shortcut,
          enabled: !entry.disabled,
          checked: entry.checked,
          onSelected: entry.hasSubmenu ? null : entry.onSelected,
          submenu: entry.hasSubmenu ? toBuiMenuItems(entry.submenu) : null,
        ),
      },
  ];
}

/// Active state of an open panel context menu popup (`Popup` in `menu.rs`).
class BuiPanelMenuPopupState {
  BuiPanelMenuPopupState({
    required this.panelId,
    required this.entries,
    required this.anchor,
  });

  final String panelId;
  final List<BuiPanelMenuEntry> entries;
  final Offset anchor;
  final List<int> path = <int>[];

  List<BuiPanelMenuEntry> column(int level) {
    var current = entries;
    for (var i = 0; i < level && i < path.length; i++) {
      final idx = path[i];
      if (idx < 0 || idx >= current.length) {
        return const <BuiPanelMenuEntry>[];
      }
      final entry = current[idx];
      if (entry is BuiPanelMenuItem && entry.hasSubmenu) {
        current = entry.submenu;
      } else {
        return const <BuiPanelMenuEntry>[];
      }
    }
    return current;
  }

  BuiPanelMenuItem? itemAt(int level, int index) {
    final col = column(level);
    if (index < 0 || index >= col.length) {
      return null;
    }
    final entry = col[index];
    return entry is BuiPanelMenuItem ? entry : null;
  }

  int get depth {
    var d = 1;
    while (d <= path.length) {
      final parentItem = itemAt(d - 1, path[d - 1]);
      if (parentItem != null && parentItem.hasSubmenu && !parentItem.disabled) {
        d += 1;
      } else {
        break;
      }
    }
    return d;
  }

  bool highlight(int level, int index) {
    if (path.length == level + 1 && path[level] == index) {
      return false;
    }
    if (path.length > level) {
      path.removeRange(level, path.length);
    }
    path.add(index);
    return true;
  }

  bool step(int delta) {
    final level = path.isEmpty ? 0 : path.length - 1;
    final col = column(level);
    if (col.isEmpty) {
      return false;
    }
    final start = level < path.length
        ? path[level]
        : (delta > 0 ? -1 : col.length);
    for (var k = 1; k <= col.length; k++) {
      final idx = (start + delta * k) % col.length;
      final wrapped = idx < 0 ? idx + col.length : idx;
      final entry = col[wrapped];
      if (entry is BuiPanelMenuItem && !entry.disabled) {
        if (path.length > level) {
          path.removeRange(level, path.length);
        }
        path.add(wrapped);
        return true;
      }
    }
    return false;
  }

  bool enterSubmenu() {
    final level = path.length;
    if (level == 0 || depth <= level) {
      return false;
    }
    final col = column(level);
    for (var i = 0; i < col.length; i++) {
      final entry = col[i];
      if (entry is BuiPanelMenuItem && !entry.disabled) {
        path.add(i);
        return true;
      }
    }
    return false;
  }

  bool leaveSubmenu() {
    if (path.length > 1) {
      path.removeLast();
      return true;
    }
    return false;
  }

  static double measureWidth(List<BuiPanelMenuEntry> col, double scale) {
    var width = _kMenuMinWidth * scale;
    for (final BuiPanelMenuEntry entry in col) {
      if (entry is BuiPanelMenuItem) {
        final chars =
            entry.label.length +
            (entry.shortcut != null ? entry.shortcut!.length + 4 : 0);
        final w = (chars * _kMenuCharWidth + 72.0) * scale;
        width = math.max(width, w);
      }
    }
    return math.min(width, 340.0 * scale);
  }

  static double measureHeight(List<BuiPanelMenuEntry> col, double scale) {
    var h = _kMenuPadding * 2.0 * scale;
    for (final BuiPanelMenuEntry entry in col) {
      h +=
          (entry is BuiPanelMenuSeparator
              ? _kMenuSeparatorHeight
              : _kMenuRowHeight) *
          scale;
    }
    return h;
  }

  static double rowTop(List<BuiPanelMenuEntry> col, int index, double scale) {
    var y = _kMenuPadding * scale;
    for (var i = 0; i < index && i < col.length; i++) {
      y +=
          (col[i] is BuiPanelMenuSeparator
              ? _kMenuSeparatorHeight
              : _kMenuRowHeight) *
          scale;
    }
    return y;
  }

  List<(int, Rect)> layoutColumns(Size viewport, double scale) {
    final out = <(int, Rect)>[];
    final d = depth;
    for (var level = 0; level < d; level++) {
      final col = column(level);
      final w = measureWidth(col, scale);
      final h = math.min(
        measureHeight(col, scale),
        math.max(40.0, viewport.height - 8.0),
      );
      double x;
      double y;
      if (out.isEmpty) {
        x = anchor.dx;
        y = anchor.dy;
      } else {
        final parentRect = out.last.$2;
        final parentCol = column(level - 1);
        final top =
            parentRect.top +
            rowTop(parentCol, path[level - 1], scale) -
            _kMenuPadding * scale;
        final right = parentRect.right - 2.0;
        x = right + w > viewport.width ? parentRect.left - w + 2.0 : right;
        y = top;
      }
      final clampedX = x
          .clamp(4.0, math.max(4.0, viewport.width - w - 4.0))
          .toDouble();
      final clampedY = y
          .clamp(4.0, math.max(4.0, viewport.height - h - 4.0))
          .toDouble();
      out.add((level, Rect.fromLTWH(clampedX, clampedY, w, h)));
    }
    return out;
  }
}

/// Blender-styled cascading context menu layer rendered inside
/// [BuiPanelWorkspace] (`menu_layer` in `menu.rs`).
class BuiPanelMenuOverlay extends StatefulWidget {
  const BuiPanelMenuOverlay({
    super.key,
    required this.popup,
    required this.viewport,
    required this.palette,
    required this.onDismiss,
  });

  final BuiPanelMenuPopupState popup;
  final Size viewport;
  final BuiPanelPalette palette;
  final VoidCallback onDismiss;

  @override
  State<BuiPanelMenuOverlay> createState() => _BuiPanelMenuOverlayState();
}

class _BuiPanelMenuOverlayState extends State<BuiPanelMenuOverlay> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiPanelMenuOverlay');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _activate(BuiPanelMenuItem item) {
    if (item.disabled || item.hasSubmenu) {
      return;
    }
    final callback = item.onSelected;
    widget.onDismiss();
    callback?.call();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (widget.popup.leaveSubmenu()) {
        setState(() {});
      } else {
        widget.onDismiss();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => widget.popup.step(1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => widget.popup.step(-1));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      setState(() => widget.popup.enterSubmenu());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      setState(() => widget.popup.leaveSubmenu());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      final path = widget.popup.path;
      if (path.isEmpty) {
        return KeyEventResult.handled;
      }
      if (widget.popup.enterSubmenu()) {
        setState(() {});
        return KeyEventResult.handled;
      }
      final level = path.length - 1;
      final item = widget.popup.itemAt(level, path.last);
      if (item != null && !item.disabled) {
        _activate(item);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final p = widget.palette;
    final columns = widget.popup.layoutColumns(widget.viewport, scale);

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKey,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: Listener(
              key: BuiPanelKeys.menuBackdrop,
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => widget.onDismiss(),
            ),
          ),
          for (final (int level, Rect rect) in columns)
            Positioned(
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height: rect.height,
              child: Semantics(
                label: level == 0 ? 'Panel menu' : 'Panel submenu',
                container: true,
                child: Container(
                  padding: EdgeInsets.all(_kMenuPadding * scale),
                  decoration: BoxDecoration(
                    color: p.menuBack,
                    borderRadius: BorderRadius.circular(6.0 * scale),
                    border: Border.all(color: p.menuBorder, width: 1.0),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: p.shadow,
                        blurRadius: 16.0 * scale,
                        offset: Offset(0.0, 6.0 * scale),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _buildColumnRows(level, scale, p),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildColumnRows(int level, double scale, BuiPanelPalette p) {
    final col = widget.popup.column(level);
    final highlightedIndex = level < widget.popup.path.length
        ? widget.popup.path[level]
        : -1;
    final rows = <Widget>[];
    for (var i = 0; i < col.length; i++) {
      final entry = col[i];
      if (entry is BuiPanelMenuSeparator) {
        rows.add(
          SizedBox(
            height: _kMenuSeparatorHeight * scale,
            child: Center(
              child: Container(
                height: 1.0,
                margin: EdgeInsets.symmetric(horizontal: 6.0 * scale),
                color: p.border,
              ),
            ),
          ),
        );
        continue;
      }
      final item = entry as BuiPanelMenuItem;
      final highlighted = i == highlightedIndex && !item.disabled;
      final baseColor = item.danger ? p.danger : p.menuText;
      final fgColor = highlighted ? p.menuTextSelected : baseColor;
      final icon = item.checked == true
          ? BuiIcons.checkmark
          : iconForBuiltinPanelMenuId(item.id);
      rows.add(
        Semantics(
          button: true,
          enabled: !item.disabled,
          checked: item.checked,
          label: item.label,
          child: MouseRegion(
            cursor: item.disabled
                ? SystemMouseCursors.basic
                : SystemMouseCursors.click,
            onEnter: (_) {
              if (widget.popup.highlight(level, i)) {
                setState(() {});
              }
            },
            child: GestureDetector(
              key: item.id != null ? BuiPanelKeys.menuItem(item.id!) : null,
              behavior: HitTestBehavior.opaque,
              onTap: item.disabled
                  ? null
                  : () {
                      if (item.hasSubmenu) {
                        setState(() => widget.popup.highlight(level, i));
                      } else {
                        _activate(item);
                      }
                    },
              child: Opacity(
                opacity: item.disabled ? 0.45 : 1.0,
                child: Container(
                  height: _kMenuRowHeight * scale,
                  padding: EdgeInsets.symmetric(horizontal: 6.0 * scale),
                  decoration: BoxDecoration(
                    color: highlighted ? p.menuHover : const Color(0x00000000),
                    borderRadius: BorderRadius.circular(4.0 * scale),
                  ),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 16.0 * scale,
                        child: icon != null
                            ? Center(
                                child: BuiIcon(
                                  icon,
                                  size: 13.0 * scale,
                                  color: fgColor,
                                ),
                              )
                            : null,
                      ),
                      SizedBox(width: 6.0 * scale),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fgColor,
                            fontSize: 12.0 * scale,
                            fontWeight: highlighted
                                ? FontWeight.w500
                                : FontWeight.w400,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (item.shortcut != null && item.shortcut!.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(left: 8.0 * scale),
                          child: Text(
                            item.shortcut!,
                            style: TextStyle(
                              color: highlighted
                                  ? p.menuTextSelected.withValues(alpha: 0.85)
                                  : p.textMuted,
                              fontSize: 11.0 * scale,
                            ),
                          ),
                        ),
                      if (item.hasSubmenu)
                        Padding(
                          padding: EdgeInsets.only(left: 6.0 * scale),
                          child: BuiIcon(
                            BuiIcons.rightarrow,
                            size: 11.0 * scale,
                            color: fgColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return rows;
  }
}
