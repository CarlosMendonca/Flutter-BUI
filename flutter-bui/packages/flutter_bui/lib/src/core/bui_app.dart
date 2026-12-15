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

import '../theme/bui_theme_data.dart';
import 'bui_scope.dart';
import 'bui_undo_stack.dart';
import 'pointer_lock/bui_pointer_lock_delegate.dart';

/// Root desktop/cross-platform application shell for Blender-styled apps
/// (`bui.App` in upstream BUI).
///
/// Wraps [WidgetsApp] + [BuiScope] with Blender's region background color,
/// selection color, localization delegates (so `EditableText` and overlays work
/// without needing `MaterialApp`), and full keyboard/overlay support.
class BuiApp extends StatelessWidget {
  const BuiApp({
    super.key,
    this.title = 'BUI Application',
    this.theme,
    this.scale = 1.0,
    this.focusMode = BuiFocusMode.blenderClassic,
    this.touchConfig = const BuiTouchConfig(),
    this.animationsEnabled = true,
    this.undoStack,
    this.pointerLockDelegate,
    this.debugShowCheckedModeBanner = false,
    required this.home,
  });

  final String title;
  final BuiThemeData? theme;
  final double scale;
  final BuiFocusMode focusMode;
  final BuiTouchConfig touchConfig;
  final bool animationsEnabled;
  final BuiUndoStack? undoStack;
  final BuiPointerLockDelegate? pointerLockDelegate;
  final bool debugShowCheckedModeBanner;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    final initialTheme = theme ?? BuiThemeData.dark();
    return WidgetsApp(
      title: title,
      color: initialTheme.radio.innerSelected,
      debugShowCheckedModeBanner: debugShowCheckedModeBanner,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        DefaultWidgetsLocalizations.delegate,
      ],
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) {
        return PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        );
      },
      home: BuiScope(
        theme: initialTheme,
        scale: scale,
        focusMode: focusMode,
        touchConfig: touchConfig,
        animationsEnabled: animationsEnabled,
        undoStack: undoStack,
        pointerLockDelegate: pointerLockDelegate,
        child: Builder(
          builder: (context) {
            final activeTheme = BuiScope.themeOf(context);
            return ColoredBox(color: activeTheme.regionBg, child: home);
          },
        ),
      ),
    );
  }
}
