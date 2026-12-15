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

import 'package:meta/meta.dart';

import '../model/bui_layout_persistence.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panel_navigation.dart';
import '../nav/bui_panels_keymap.dart';
import 'bui_panel_view_type.dart';

/// Broadcast events emitted by [BuiPanelWorkspaceController]
/// (`WorkspaceEvent` in `workspace.rs`).
@immutable
sealed class BuiWorkspaceEvent {
  const BuiWorkspaceEvent();
}

/// Emitted whenever the workspace layout [document] changes.
@immutable
final class BuiWorkspaceChangeEvent extends BuiWorkspaceEvent {
  const BuiWorkspaceChangeEvent(this.document);

  final BuiLayoutDocument document;
}

/// Emitted when a new [view] is opened in the workspace.
@immutable
final class BuiWorkspaceOpenEvent extends BuiWorkspaceEvent {
  const BuiWorkspaceOpenEvent(this.view);

  final BuiPanelViewInfo view;
}

/// Emitted when a [view] is closed and removed from the workspace.
@immutable
final class BuiWorkspaceCloseEvent extends BuiWorkspaceEvent {
  const BuiWorkspaceCloseEvent(this.view);

  final BuiPanelViewInfo view;
}

/// Emitted when keyboard/panel focus moves to [viewId] (or `null` when cleared).
@immutable
final class BuiWorkspaceFocusEvent extends BuiWorkspaceEvent {
  const BuiWorkspaceFocusEvent(this.viewId);

  final String? viewId;
}

/// Emitted when camera framing changes to [framedId] (or `null` in overview).
@immutable
final class BuiWorkspaceNavigateEvent extends BuiWorkspaceEvent {
  const BuiWorkspaceNavigateEvent(this.framedId);

  final String? framedId;
}

/// Reuse policy when opening a view (`Reuse` in `workspace.rs`).
enum BuiViewReuse { auto, none, type, params }

/// Options for opening a view (`OpenOptions` in `workspace.rs`).
@immutable
class BuiOpenViewOptions {
  const BuiOpenViewOptions({
    this.params,
    this.id,
    this.title,
    this.placement,
    this.reuse = BuiViewReuse.auto,
    this.focus = true,
  });

  final Object? params;
  final String? id;
  final String? title;
  final BuiPanelPlacement? placement;
  final BuiViewReuse reuse;
  final bool focus;
}

/// Snapshot of a user-closed tab stored in the undo stack (`Closed` in `workspace.rs`).
@immutable
class BuiClosedTabRecord {
  const BuiClosedTabRecord({
    required this.viewId,
    required this.title,
    this.instance,
    this.panelId,
    this.tabIndex,
    this.exactGeneration,
    this.exactSnapshot,
  });

  final String viewId;
  final String title;
  final BuiViewInstance? instance;
  final String? panelId;
  final int? tabIndex;
  final int? exactGeneration;
  final BuiLayoutDocument? exactSnapshot;

  BuiClosedTabRecord withoutExact() => BuiClosedTabRecord(
    viewId: viewId,
    title: title,
    instance: instance,
    panelId: panelId,
    tabIndex: tabIndex,
  );
}

/// Active undo-toast state exposed to the UI after a user closes a tab.
@immutable
class BuiUndoToastState {
  const BuiUndoToastState({required this.viewId, required this.title});

  final String viewId;
  final String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiUndoToastState &&
          other.viewId == viewId &&
          other.title == title);

  @override
  int get hashCode => Object.hash(viewId, title);
}

/// Configuration options for [BuiPanelWorkspaceController]
/// (`WorkspaceOptions` in `workspace.rs`).
@immutable
class BuiWorkspaceOptions {
  BuiWorkspaceOptions({
    this.floatingLayer = BuiFloatingLayer.overlay,
    this.navigationMode = BuiNavigationMode.docked,
    this.reducedMotion = false,
    BuiPanelsKeymap? keymap,
    BuiGestureKeys? gestureKeys,
    this.panelMenuMode = BuiPanelMenuMode.standard,
    this.panelMenuCustomizer,
    this.undoToastDuration = const Duration(seconds: 5),
    this.defaultLayout,
    this.initialDocument,
    this.persistence,
    this.persistVersion,
    this.persistDebounce = const Duration(milliseconds: 120),
    this.gap = 6.0,
    this.tabbarHeight = 34.0,
    this.panelMinWidth = 80.0,
    this.detailSize = 48.0,
    this.detailOutlineDepth = 2,
    this.isMac = false,
  }) : keymap = keymap ?? BuiPanelsKeymap.defaults(),
       gestureKeys = gestureKeys ?? BuiGestureKeys.defaults();

  /// Floating layer for floating panels, or `null` to disable floating panels.
  final BuiFloatingLayer? floatingLayer;
  final BuiNavigationMode navigationMode;
  final bool reducedMotion;
  final BuiPanelsKeymap keymap;
  final BuiGestureKeys gestureKeys;
  final BuiPanelMenuMode panelMenuMode;
  final BuiPanelMenuCustomizer? panelMenuCustomizer;
  final Duration undoToastDuration;
  final BuiLayoutDocument? defaultLayout;
  final BuiLayoutDocument? initialDocument;
  final BuiLayoutPersistence? persistence;
  final String? persistVersion;
  final Duration persistDebounce;
  final double gap;
  final double tabbarHeight;
  final double panelMinWidth;
  final double detailSize;
  final int detailOutlineDepth;
  final bool isMac;
}
