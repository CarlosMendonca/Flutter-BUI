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

import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../model/bui_layout_types.dart';

const DeepCollectionEquality _kDeepEq = DeepCollectionEquality();

/// Tab badge shown next to a view's title (`Badge` in `workspace.rs`).
@immutable
sealed class BuiPanelBadge {
  const BuiPanelBadge();

  const factory BuiPanelBadge.dot() = BuiPanelDotBadge;
  const factory BuiPanelBadge.text(String label) = BuiPanelTextBadge;
}

/// Compact dot indicator badge shown next to a tab title (e.g. unsaved state).
@immutable
final class BuiPanelDotBadge extends BuiPanelBadge {
  const BuiPanelDotBadge();

  @override
  bool operator ==(Object other) => other is BuiPanelDotBadge;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Text pill badge (such as a count or status tag) shown next to a tab title.
@immutable
final class BuiPanelTextBadge extends BuiPanelBadge {
  const BuiPanelTextBadge(this.label);

  final String label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelTextBadge && other.label == label);

  @override
  int get hashCode => label.hashCode;
}

/// Inset metrics for views using [BuiTabbarMode.overlay] (`Titlebar` in `features.rs`).
@immutable
class BuiPanelTitlebarMetrics {
  const BuiPanelTitlebarMetrics({this.height = 0.0, this.insetEnd = 0.0});

  static const BuiPanelTitlebarMetrics zero = BuiPanelTitlebarMetrics();

  final double height;
  final double insetEnd;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelTitlebarMetrics &&
          other.height == height &&
          other.insetEnd == insetEnd);

  @override
  int get hashCode => Object.hash(height, insetEnd);
}

/// Where a view is currently placed (`ViewPlacement` in `workspace.rs`).
enum BuiPanelViewPlacement { docked, stage, floating, hidden }

/// Snapshot of a live view's metadata (`ViewInfo` in `workspace.rs`).
@immutable
class BuiPanelViewInfo {
  const BuiPanelViewInfo({
    required this.id,
    required this.type,
    required this.title,
    required this.placement,
    required this.selected,
    this.params,
    this.panelId,
  });

  final String id;
  final String type;
  final Object? params;
  final String title;
  final String? panelId;
  final BuiPanelViewPlacement placement;
  final bool selected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelViewInfo &&
          other.id == id &&
          other.type == type &&
          other.title == title &&
          other.panelId == panelId &&
          other.placement == placement &&
          other.selected == selected &&
          _kDeepEq.equals(other.params, params));

  @override
  int get hashCode => Object.hash(
    id,
    type,
    title,
    panelId,
    placement,
    selected,
    _kDeepEq.hash(params),
  );
}

/// Built-in panel menu item IDs (`menu::builtin` in `menu.rs`).
abstract final class BuiBuiltinMenuIds {
  static const String maximize = 'maximize';
  static const String float = 'float';
  static const String dock = 'dock';
  static const String move = 'move';
  static const String splitRight = 'split-right';
  static const String splitBelow = 'split-below';
  static const String hide = 'hide';
  static const String close = 'close';
  static const String closeOthers = 'close-others';
}

/// Region passed into panel menu customizers (`MenuRegion` in `menu.rs`).
enum BuiPanelMenuRegion { stage, side, floating }

/// Context passed to a custom panel menu builder (`PanelMenuContext` in `menu.rs`).
@immutable
class BuiPanelMenuContext {
  const BuiPanelMenuContext({
    required this.panelId,
    required this.view,
    required this.region,
  });

  final String panelId;
  final BuiPanelViewInfo view;
  final BuiPanelMenuRegion region;
}

/// Panel menu configuration mode (`PanelMenu` in `menu.rs`).
enum BuiPanelMenuMode { standard, off }

/// Sealed entry in a panel context menu (`MenuEntry` in `menu.rs`).
@immutable
sealed class BuiPanelMenuEntry {
  const BuiPanelMenuEntry();
}

/// Horizontal rule separating groups of items in a panel context menu.
@immutable
final class BuiPanelMenuSeparator extends BuiPanelMenuEntry {
  const BuiPanelMenuSeparator();
}

/// Actionable item (or submenu parent) in a panel context menu.
@immutable
final class BuiPanelMenuItem extends BuiPanelMenuEntry {
  BuiPanelMenuItem({
    required this.label,
    this.id,
    this.shortcut,
    this.disabled = false,
    this.checked,
    this.danger = false,
    this.onSelected,
    List<BuiPanelMenuEntry> submenu = const <BuiPanelMenuEntry>[],
  }) : submenu = List<BuiPanelMenuEntry>.unmodifiable(submenu);

  final String? id;
  final String label;
  final String? shortcut;
  final bool disabled;
  final bool? checked;
  final bool danger;
  final VoidCallback? onSelected;
  final List<BuiPanelMenuEntry> submenu;

  bool get hasSubmenu => submenu.isNotEmpty;
}

/// Removes leading, trailing, and consecutive duplicate separators
/// (`tidy_menu` in `menu.rs`).
List<BuiPanelMenuEntry> tidyPanelMenuEntries(List<BuiPanelMenuEntry> entries) {
  final out = <BuiPanelMenuEntry>[];
  for (final BuiPanelMenuEntry entry in entries) {
    final isSep = entry is BuiPanelMenuSeparator;
    if (isSep && (out.isEmpty || out.last is BuiPanelMenuSeparator)) {
      continue;
    }
    out.add(entry);
  }
  while (out.isNotEmpty && out.last is BuiPanelMenuSeparator) {
    out.removeLast();
  }
  return out;
}

/// Builder function producing the widget body for a panel view.
typedef BuiPanelViewBuilder =
    Widget Function(BuildContext context, BuiPanelViewHandle handle);

/// Optional trailing tab-bar accessory builder for a panel view.
typedef BuiPanelAccessoryBuilder =
    Widget Function(BuildContext context, BuiPanelViewHandle handle);

/// Optional per-view context menu entries builder.
typedef BuiPanelViewMenuBuilder =
    List<BuiPanelMenuEntry> Function(BuiPanelViewInfo info);

/// Optional workspace-level panel menu rewriter.
typedef BuiPanelMenuCustomizer =
    List<BuiPanelMenuEntry> Function(
      List<BuiPanelMenuEntry> entries,
      BuiPanelMenuContext context,
    );

/// Registered view type descriptor (`ViewType` in `workspace.rs`).
@immutable
class BuiPanelViewType {
  const BuiPanelViewType({
    required this.type,
    required this.title,
    required this.builder,
    this.titleBuilder,
    this.icon,
    this.rules = const BuiViewRules(),
    this.accessoryBuilder,
    this.menuBuilder,
  });

  final String type;
  final String title;
  final String Function(Object? params)? titleBuilder;
  final BuiIconData? icon;
  final BuiViewRules rules;
  final BuiPanelViewBuilder builder;
  final BuiPanelAccessoryBuilder? accessoryBuilder;
  final BuiPanelViewMenuBuilder? menuBuilder;

  String resolveTitle(Object? params) =>
      titleBuilder != null ? titleBuilder!(params) : title;

  BuiPanelViewType copyWith({
    String? type,
    String? title,
    String Function(Object? params)? titleBuilder,
    BuiIconData? icon,
    BuiViewRules? rules,
    BuiPanelViewBuilder? builder,
    BuiPanelAccessoryBuilder? accessoryBuilder,
    BuiPanelViewMenuBuilder? menuBuilder,
  }) => BuiPanelViewType(
    type: type ?? this.type,
    title: title ?? this.title,
    titleBuilder: titleBuilder ?? this.titleBuilder,
    icon: icon ?? this.icon,
    rules: rules ?? this.rules,
    builder: builder ?? this.builder,
    accessoryBuilder: accessoryBuilder ?? this.accessoryBuilder,
    menuBuilder: menuBuilder ?? this.menuBuilder,
  );
}

/// Callback signature for a view's close guard. Return `false` to prevent closing.
typedef BuiPanelCloseGuard = bool Function();

/// Imperative handle passed to each rendered panel view (`ViewHandle` in `workspace.rs`).
abstract interface class BuiPanelViewHandle {
  String get viewId;
  String get type;
  Object? get params;
  String get title;
  BuiIconData? get icon;
  BuiPanelBadge? get badge;
  double get scale;
  BuiPanelTitlebarMetrics get titlebar;

  void setTitle(String title);
  void setIcon(BuiIconData? icon);
  void setParams(Map<String, Object?> patch);
  void setBadge(BuiPanelBadge? badge);
  void focus();
  bool close({bool force = false});
  void hide();

  /// Registers a close guard returning `false` to block user closes.
  /// Returns a disposer callback that unregisters the guard.
  VoidCallback addCloseGuard(BuiPanelCloseGuard guard);

  /// Replaces the primary close guard for this view (convenience for widget
  /// state hooks matching upstream `view.guard_close(...)`).
  void guardClose(BuiPanelCloseGuard? guard);

  /// Removes all close guards registered on this view.
  void clearCloseGuards();
}
