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
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

import 'controller_events_routes.dart';
import 'layout_model_routes.dart';
import 'navigation_keymap_routes.dart';
import 'playground_helpers.dart';
import 'workspace_ui_routes.dart';

export 'playground_helpers.dart' show PlaygroundRouteSpec;

/// Complete ordered catalog of all interactive playground routes.
final List<PlaygroundRouteSpec> kPlaygroundRouteList = <PlaygroundRouteSpec>[
  PlaygroundRouteSpec(
    route: '/',
    title: 'Interactive Workspace Workbench',
    group: 'Overview',
    builder: (_) => const _OverviewWorkbenchDemo(),
  ),
  ...buildWorkspaceUiRoutes(),
  ...buildControllerEventsRoutes(),
  ...buildLayoutModelRoutes(),
  ...buildNavigationKeymapRoutes(),
];

/// Route lookup map keyed by normalized route path (e.g. `'/workspace/docked-ide'`).
final Map<String, PlaygroundRouteSpec> kPlaygroundRoutes =
    <String, PlaygroundRouteSpec>{
      for (final PlaygroundRouteSpec spec in kPlaygroundRouteList)
        spec.route: spec,
    };

class _OverviewWorkbenchDemo extends StatefulWidget {
  const _OverviewWorkbenchDemo();

  @override
  State<_OverviewWorkbenchDemo> createState() => _OverviewWorkbenchDemoState();
}

class _OverviewWorkbenchDemoState extends State<_OverviewWorkbenchDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument(includeFloat: true);
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        navigationMode: BuiNavigationMode.docked,
        defaultLayout: doc,
        initialDocument: doc,
      ),
    );
    _controller.setBadge('main.dart', const BuiPanelBadge.dot());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Docked',
                active: _controller.navigationMode == BuiNavigationMode.docked,
                onTap: () =>
                    _controller.setNavigationMode(BuiNavigationMode.docked),
              ),
              PgChip(
                label: 'Free Camera',
                active: _controller.navigationMode == BuiNavigationMode.free,
                onTap: () =>
                    _controller.setNavigationMode(BuiNavigationMode.free),
              ),
              PgChip(
                label: 'Frame Stage',
                icon: BuiIcons.fullscreenEnter,
                active: _controller.framedNodeId != null,
                onTap: () {
                  if (_controller.framedNodeId != null) {
                    _controller.overview();
                  } else {
                    _controller.frameStage();
                  }
                },
              ),
              PgChip(
                label: 'Reset',
                icon: BuiIcons.fileRefresh,
                onTap: _controller.reset,
              ),
            ],
            trailing: PgStatusPill(
              text:
                  '${_controller.views.length} views • ${_controller.floatingPanels.length} float',
            ),
          ),
          Expanded(child: BuiPanelWorkspace(controller: _controller)),
        ],
      ),
    );
  }
}
