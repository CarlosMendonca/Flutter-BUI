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

import 'booleans_routes.dart';
import 'buttons_routes.dart';
import 'choices_routes.dart';
import 'color_routes.dart';
import 'core_theming_routes.dart';
import 'curves_scopes_routes.dart';
import 'file_browser_routes.dart';
import 'layout_basic_routes.dart';
import 'layout_workspace_routes.dart';
import 'media_canvas_routes.dart';
import 'menus_routes.dart';
import 'nodes_routes.dart';
import 'numbers_routes.dart';
import 'playground_entry.dart';
import 'templates_routes.dart';
import 'text_routes.dart';
import 'views_routes.dart';
import 'virtualized_routes.dart';

/// Complete ordered registry of every component & variation route in the
/// `flutter_bui` documentation playground.
final List<PlaygroundRoute> playgroundRoutes = <PlaygroundRoute>[
  ...coreThemingRoutes,
  ...layoutBasicRoutes,
  ...layoutWorkspaceRoutes,
  ...numbersRoutes,
  ...textRoutes,
  ...booleansRoutes,
  ...choicesRoutes,
  ...buttonsRoutes,
  ...colorRoutes,
  ...curvesScopesRoutes,
  ...menusRoutes,
  ...viewsRoutes,
  ...templatesRoutes,
  ...nodesRoutes,
  ...mediaCanvasRoutes,
  ...fileBrowserRoutes,
  ...virtualizedRoutes,
];

/// Fast lookup map from normalized route path (`/group/widget/variant`) to its
/// [PlaygroundRoute].
final Map<String, PlaygroundRoute> playgroundRouteMap =
    <String, PlaygroundRoute>{
      for (final PlaygroundRoute entry in playgroundRoutes) entry.path: entry,
    };
