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

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_file_browser.dart';
import 'bui_file_models.dart';
import 'bui_file_system_provider.dart';

/// Modal Blender File View window presenter (`WM_event_add_fileselect` /
/// `kit_filebrowser.c`).
abstract final class BuiFileDialog {
  /// Presents [BuiFileBrowser] inside a modal overlay inheriting the caller's
  /// [BuiScope] theme, scale, and accessibility mode.
  ///
  /// Returns the selected canonicalized file/directory path list, or `null` if
  /// cancelled.
  static Future<List<String>?> show(
    BuildContext context, {
    BuiFileDialogMode mode = BuiFileDialogMode.openFile,
    BuiFileSystemProvider? provider,
    String? initialDirectory,
    String initialFileName = '',
    BuiFileViewMode initialViewMode = BuiFileViewMode.verticalList,
    List<BuiFileFilterGroup> filters = const <BuiFileFilterGroup>[],
    int initialFilterIndex = 0,
    String? title,
    String? confirmLabel,
    Size preferredSize = const Size(860, 540),
    bool barrierDismissible = true,
  }) {
    final scope = BuiScope.read(context);
    final theme = scope.theme;
    final scale = scope.metrics.scale;
    final focusMode = scope.focusMode;
    final animationsEnabled = BuiScope.animationsEnabledOf(context);
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;

    final resolvedTitle = title ?? _defaultTitleFor(mode);

    return showGeneralDialog<List<String>>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'Dismiss File Browser',
      barrierColor: const Color(0x8A000000),
      transitionDuration: animationsEnabled
          ? const Duration(milliseconds: 120)
          : Duration.zero,
      pageBuilder:
          (
            BuildContext dialogContext,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) {
            return Directionality(
              textDirection: textDirection,
              child: BuiScope(
                theme: theme,
                scale: scale,
                focusMode: focusMode,
                animationsEnabled: animationsEnabled,
                child: _BuiFileDialogWindow(
                  title: resolvedTitle,
                  preferredSize: preferredSize,
                  onClose: () {
                    Navigator.of(dialogContext).pop<List<String>>(null);
                  },
                  child: BuiFileBrowser(
                    mode: mode,
                    provider: provider,
                    initialDirectory: initialDirectory,
                    initialFileName: initialFileName,
                    initialViewMode: initialViewMode,
                    filters: filters,
                    initialFilterIndex: initialFilterIndex,
                    confirmLabel: confirmLabel,
                    onConfirm: (List<String> paths) {
                      Navigator.of(dialogContext).pop<List<String>>(paths);
                    },
                    onCancel: () {
                      Navigator.of(dialogContext).pop<List<String>>(null);
                    },
                  ),
                ),
              ),
            );
          },
    );
  }

  /// Opens a single-file selection modal and returns the chosen path or `null`.
  static Future<String?> openFile(
    BuildContext context, {
    BuiFileSystemProvider? provider,
    String? initialDirectory,
    BuiFileViewMode initialViewMode = BuiFileViewMode.verticalList,
    List<BuiFileFilterGroup> filters = const <BuiFileFilterGroup>[],
    String? title,
  }) async {
    final res = await show(
      context,
      mode: BuiFileDialogMode.openFile,
      provider: provider,
      initialDirectory: initialDirectory,
      initialViewMode: initialViewMode,
      filters: filters,
      title: title,
    );
    return (res != null && res.isNotEmpty) ? res.first : null;
  }

  /// Opens a multi-file selection modal and returns the chosen paths or `null`.
  static Future<List<String>?> openFiles(
    BuildContext context, {
    BuiFileSystemProvider? provider,
    String? initialDirectory,
    BuiFileViewMode initialViewMode = BuiFileViewMode.verticalList,
    List<BuiFileFilterGroup> filters = const <BuiFileFilterGroup>[],
    String? title,
  }) {
    return show(
      context,
      mode: BuiFileDialogMode.openFiles,
      provider: provider,
      initialDirectory: initialDirectory,
      initialViewMode: initialViewMode,
      filters: filters,
      title: title,
    );
  }

  /// Opens a save-file modal (with inline overwrite confirmation) and returns
  /// the chosen destination path or `null`.
  static Future<String?> saveFile(
    BuildContext context, {
    BuiFileSystemProvider? provider,
    String? initialDirectory,
    String initialFileName = 'untitled.blend',
    BuiFileViewMode initialViewMode = BuiFileViewMode.verticalList,
    List<BuiFileFilterGroup> filters = const <BuiFileFilterGroup>[],
    String? title,
  }) async {
    final res = await show(
      context,
      mode: BuiFileDialogMode.saveFile,
      provider: provider,
      initialDirectory: initialDirectory,
      initialFileName: initialFileName,
      initialViewMode: initialViewMode,
      filters: filters,
      title: title,
    );
    return (res != null && res.isNotEmpty) ? res.first : null;
  }

  /// Opens a directory picker modal and returns the chosen directory path or `null`.
  static Future<String?> selectDirectory(
    BuildContext context, {
    BuiFileSystemProvider? provider,
    String? initialDirectory,
    String? title,
  }) async {
    final res = await show(
      context,
      mode: BuiFileDialogMode.selectDirectory,
      provider: provider,
      initialDirectory: initialDirectory,
      title: title,
    );
    return (res != null && res.isNotEmpty) ? res.first : null;
  }

  static String _defaultTitleFor(BuiFileDialogMode mode) {
    switch (mode) {
      case BuiFileDialogMode.openFile:
      case BuiFileDialogMode.openFiles:
        return 'Blender File View — Open';
      case BuiFileDialogMode.saveFile:
        return 'Blender File View — Save';
      case BuiFileDialogMode.selectDirectory:
        return 'Blender File View — Select Directory';
    }
  }
}

class _BuiFileDialogWindow extends StatelessWidget {
  const _BuiFileDialogWindow({
    required this.title,
    required this.preferredSize,
    required this.onClose,
    required this.child,
  });

  final String title;
  final Size preferredSize;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final rad = (6.0 * metrics.scale).roundToDouble();
    final titleBarH = metrics.areaHeaderHeight;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final margin = 24.0 * metrics.scale;
        final w = math.min(
          preferredSize.width * metrics.scale,
          math.max(320.0, constraints.maxWidth - margin * 2),
        );
        final h = math.min(
          preferredSize.height * metrics.scale,
          math.max(260.0, constraints.maxHeight - margin * 2),
        );

        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: CustomPaint(
              painter: _DialogShadowPainter(
                radius: rad,
                theme: theme,
                metrics: metrics,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(rad),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.fileBack,
                    borderRadius: BorderRadius.circular(rad),
                    border: Border.all(
                      color: theme.panelOutline,
                      width: metrics.px,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        height: titleBarH,
                        color: theme.areaHeader,
                        padding: EdgeInsets.symmetric(horizontal: metrics.padX),
                        child: Row(
                          children: <Widget>[
                            const BuiIcon(BuiIcons.fileFolder),
                            SizedBox(width: metrics.spaceX * 1.5),
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BuiTypography.style(
                                  metrics: metrics,
                                  color: theme.textHi,
                                  bold: true,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Close File Dialog',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onClose,
                                child: Padding(
                                  padding: EdgeInsets.all(2.0 * metrics.scale),
                                  child: const BuiIcon(BuiIcons.x),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: metrics.px, color: theme.panelOutline),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DialogShadowPainter extends CustomPainter {
  const _DialogShadowPainter({
    required this.radius,
    required this.theme,
    required this.metrics,
  });

  final double radius;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      Offset.zero & size,
      radius: radius,
      theme: theme,
      metrics: metrics,
    );
  }

  @override
  bool shouldRepaint(_DialogShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
