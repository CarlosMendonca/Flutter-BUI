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
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

import 'routes/routes.dart';

void main() {
  runApp(const PanelsPlaygroundApp());
}

/// Standalone & embedded Flutter Web playground for `flutter_bui_panels`.
class PanelsPlaygroundApp extends StatelessWidget {
  const PanelsPlaygroundApp({
    super.key,
    this.initialRoute,
    this.initialIsDark,
    this.embedded,
    this.bridge,
  });

  final String? initialRoute;
  final bool? initialIsDark;
  final bool? embedded;
  final PlaygroundBridge? bridge;

  @override
  Widget build(BuildContext context) {
    return BuiPlaygroundApp(
      title: 'flutter_bui_panels Playground',
      routes: kPlaygroundRouteList,
      headerIcon: BuiIcons.window,
      initialRoute: initialRoute,
      initialDarkTheme: initialIsDark,
      embedded: embedded,
      bridge: bridge,
      shellWrapper: (BuildContext context, Widget child) {
        final palette = BuiPanelPalette.of(context);
        return ColoredBox(color: palette.background, child: child);
      },
    );
  }
}
