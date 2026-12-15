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

/// Descriptor for a single interactive route in the `flutter_bui` playground.
class PlaygroundRoute {
  const PlaygroundRoute({
    required this.path,
    required this.group,
    required this.widgetName,
    required this.title,
    required this.builder,
  });

  final String path;
  final String group;
  final String widgetName;
  final String title;
  final WidgetBuilder builder;
}

/// Centered, responsive preview surface used by form-style component demos.
///
/// Automatically adapts to narrow embeds without RenderFlex overflow by using a
/// scrollable viewport and `theme.regionBg` canvas.
class PlaygroundCard extends StatelessWidget {
  const PlaygroundCard({
    super.key,
    required this.child,
    this.maxWidth = 460.0,
    this.padding = const EdgeInsets.all(16.0),
    this.status,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    return ColoredBox(
      color: theme.regionBg,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SingleChildScrollView(
            padding: padding,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - padding.vertical).clamp(
                  0.0,
                  double.infinity,
                ),
                minWidth: double.infinity,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      child,
                      if (status != null) ...<Widget>[
                        const SizedBox(height: 10),
                        BuiBox(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          child: BuiLabel(
                            text: status!,
                            icon: BuiIcons.info,
                            dim: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Full-bleed preview wrapper for editors, browsers, splitters, and tables.
class PlaygroundViewport extends StatelessWidget {
  const PlaygroundViewport({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(10.0),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    return ColoredBox(
      color: theme.regionBg,
      child: Padding(padding: padding, child: child),
    );
  }
}
