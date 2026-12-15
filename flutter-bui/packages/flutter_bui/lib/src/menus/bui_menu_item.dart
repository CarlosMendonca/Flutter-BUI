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

import 'package:flutter/foundation.dart';

/// Classification of a [BuiMenuItem] row inside a [BuiMenu].
enum BuiMenuItemKind {
  /// Standard clickable action, checkbox toggle, or submenu parent.
  action,

  /// Non-interactive section title row.
  section,

  /// Horizontal divider line (`"-"`, `0.5 * unit` tall).
  separator,
}

/// Describes a single entry in a [BuiMenu], [BuiMenuButton], or [BuiMenuBar].
@immutable
class BuiMenuItem {
  /// Creates an interactive menu action, checkbox item, or submenu parent.
  const BuiMenuItem({
    required this.label,
    this.onSelected,
    this.icon,
    this.shortcut,
    this.enabled = true,
    this.checked,
    this.onCheckedChanged,
    this.submenu,
    this.tooltip,
  }) : kind = BuiMenuItemKind.action;

  /// Creates a non-interactive section header row.
  const BuiMenuItem.section(String title)
    : label = title,
      onSelected = null,
      icon = null,
      shortcut = null,
      enabled = false,
      checked = null,
      onCheckedChanged = null,
      submenu = null,
      tooltip = null,
      kind = BuiMenuItemKind.section;

  /// Creates a horizontal divider row (`"-"`).
  const BuiMenuItem.separator()
    : label = '-',
      onSelected = null,
      icon = null,
      shortcut = null,
      enabled = false,
      checked = null,
      onCheckedChanged = null,
      submenu = null,
      tooltip = null,
      kind = BuiMenuItemKind.separator;

  /// Normalizes a loose specification (`BuiMenuItem`, `'-'`, `null`, or `String`)
  /// into a typed [BuiMenuItem], matching BUI Python's `menu_items(...)` helper.
  factory BuiMenuItem.fromSpec(Object? spec, {ValueChanged<String>? onPick}) {
    if (spec == null || spec == '-') {
      return const BuiMenuItem.separator();
    }
    if (spec is BuiMenuItem) {
      if (spec.kind != BuiMenuItemKind.action) return spec;
      final normalizedSub = spec.submenu
          ?.map((s) => BuiMenuItem.fromSpec(s, onPick: onPick))
          .toList(growable: false);
      final effectiveOnSelected =
          spec.onSelected ??
          ((normalizedSub == null || normalizedSub.isEmpty) && onPick != null
              ? () => onPick(spec.label)
              : null);
      return BuiMenuItem(
        label: spec.label,
        onSelected: effectiveOnSelected,
        icon: spec.icon,
        shortcut: spec.shortcut,
        enabled: spec.enabled,
        checked: spec.checked,
        onCheckedChanged: spec.onCheckedChanged,
        submenu: normalizedSub,
        tooltip: spec.tooltip,
      );
    }
    final text = spec.toString();
    if (text == '-') {
      return const BuiMenuItem.separator();
    }
    return BuiMenuItem(
      label: text,
      onSelected: onPick != null ? () => onPick(text) : null,
    );
  }

  final String label;
  final VoidCallback? onSelected;

  /// Optional icon (`BuiIconData`, Blender icon name `String`, or icon `int` ID).
  final Object? icon;

  /// Optional right-aligned keyboard shortcut hint (e.g. `'Ctrl N'`).
  final String? shortcut;

  final bool enabled;

  /// When non-null, renders a Blender checkbox on the left of the row.
  final bool? checked;

  /// Invoked with `!checked` when a checkbox menu item is activated.
  final ValueChanged<bool>? onCheckedChanged;

  /// When non-null and non-empty, hovering or pressing `ArrowRight` opens a
  /// child submenu panel beside this row.
  final List<BuiMenuItem>? submenu;

  final String? tooltip;
  final BuiMenuItemKind kind;

  bool get isSeparator => kind == BuiMenuItemKind.separator;
  bool get isSection => kind == BuiMenuItemKind.section;
  bool get hasSubmenu => submenu != null && submenu!.isNotEmpty;
  bool get isInteractive => kind == BuiMenuItemKind.action && enabled;

  /// Executes this item's callback (`onCheckedChanged` and/or `onSelected`).
  void activate() {
    if (!isInteractive || hasSubmenu) return;
    if (checked != null && onCheckedChanged != null) {
      onCheckedChanged!(!checked!);
    }
    onSelected?.call();
  }
}
