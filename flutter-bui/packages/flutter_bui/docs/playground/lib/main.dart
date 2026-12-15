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

import 'package:bui_playground_shared/bui_playground_shared.dart';
import 'package:flutter/widgets.dart';

import 'routes/playground_entry.dart';
import 'routes/route_registry.dart';

void main() {
  runApp(const FlutterBuiPlaygroundApp());
}

final List<PlaygroundRouteSpec> _playgroundRouteSpecs =
    List<PlaygroundRouteSpec>.unmodifiable(
      playgroundRoutes.map(
        (PlaygroundRoute route) => PlaygroundRouteSpec(
          route: route.path,
          title: route.title,
          group: route.widgetName,
          subtitle: route.group,
          keywords: <String>[route.group, route.widgetName, route.path],
          builder: route.builder,
        ),
      ),
    );

/// Standalone & iframe-embeddable Flutter Web playground for `flutter_bui`.
class FlutterBuiPlaygroundApp extends StatelessWidget {
  const FlutterBuiPlaygroundApp({
    super.key,
    this.initialRoute,
    this.initialDarkTheme,
    this.isEmbedded,
    this.bridge,
  });

  final String? initialRoute;
  final bool? initialDarkTheme;
  final bool? isEmbedded;
  final PlaygroundBridge? bridge;

  @override
  Widget build(BuildContext context) {
    return BuiPlaygroundApp(
      title: 'flutter_bui Playground',
      routes: _playgroundRouteSpecs,
      searchPlaceholder: 'Filter widgets or routes…',
      initialRoute: initialRoute,
      initialDarkTheme: initialDarkTheme,
      embedded: isEmbedded,
      bridge: bridge,
    );
  }
}
