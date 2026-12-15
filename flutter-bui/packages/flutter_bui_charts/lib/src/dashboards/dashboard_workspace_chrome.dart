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

import 'package:flutter/widgets.dart';

import 'dashboard_workspace_primitives.dart';

/// Shared state mixin consolidating panel key tracking, maximize toggling,
/// seed refresh ticks, and header/workspace chrome across the 4 dashboards.
mixin BuiDashboardWorkspaceChromeMixin<T extends StatefulWidget> on State<T> {
  int _refreshTick = 0;
  String? _maximizedPanelId;
  final Map<String, GlobalKey> _panelKeys = <String, GlobalKey>{};

  /// Current refresh counter incremented when the header Refresh button is tapped.
  int get refreshTick => _refreshTick;

  /// Currently maximized panel identifier, or `null` when showing the split layout.
  String? get maximizedPanelId => _maximizedPanelId;

  /// Increments [refreshTick] and triggers a dashboard rebuild.
  void refreshWorkspace() {
    setState(() => _refreshTick++);
  }

  /// Toggles maximization for [panelId] (restoring split layout if already maximized).
  void toggleMaximize(String panelId) {
    setState(() {
      _maximizedPanelId = _maximizedPanelId == panelId ? null : panelId;
    });
  }

  /// Clears any active maximized panel without changing other state.
  void resetMaximizedPanel() {
    _maximizedPanelId = null;
  }

  /// Builds a keyed [BuiWorkspacePanel] wired to [toggleMaximize].
  Widget buildWorkspacePanel(String id, List<BuiWorkspaceViewSpec> views) {
    return BuiWorkspacePanel(
      key: _panelKeys.putIfAbsent(id, () => GlobalKey(debugLabel: id)),
      panelId: id,
      views: views,
      isMaximized: _maximizedPanelId == id,
      onToggleMaximize: () => toggleMaximize(id),
    );
  }

  /// Wraps [workspaceBody] with [Semantics] and [BuiDashboardHeader],
  /// automatically substituting the maximized panel from [panelsById] when set.
  Widget buildDashboardChrome({
    required String semanticLabel,
    required String title,
    required String note,
    required Map<String, Widget> panelsById,
    required Widget workspaceBody,
    List<Widget> trailing = const <Widget>[],
  }) {
    final activeBody = _maximizedPanelId != null
        ? (panelsById[_maximizedPanelId!] ?? workspaceBody)
        : workspaceBody;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiDashboardHeader(
            title: title,
            note: note,
            trailing: trailing,
            onRefresh: refreshWorkspace,
          ),
          Expanded(child: activeBody),
        ],
      ),
    );
  }
}
