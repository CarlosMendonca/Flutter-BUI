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

import 'routes/routes.dart';

void main() => runApp(const MediaPlaygroundApp());

/// Root Flutter Web playground application embedded inside the
/// `flutter_bui_media` Hugo documentation site.
class MediaPlaygroundApp extends StatelessWidget {
  const MediaPlaygroundApp({
    super.key,
    this.initialRoute,
    this.initialIsDark,
    this.isEmbedded,
    this.bridge,
  });

  final String? initialRoute;
  final bool? initialIsDark;
  final bool? isEmbedded;
  final PlaygroundBridge? bridge;

  @override
  Widget build(BuildContext context) {
    return BuiPlaygroundApp(
      title: 'flutter_bui_media Playground',
      routes: kMediaPlaygroundRoutes,
      initialRoute: initialRoute,
      initialDarkTheme: initialIsDark,
      embedded: isEmbedded,
      bridge: bridge,
      headerIcon: BuiIcons.sequence,
      searchPlaceholder: 'Filter media routes…',
    );
  }
}
