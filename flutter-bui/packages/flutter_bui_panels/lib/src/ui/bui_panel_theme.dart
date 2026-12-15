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

/// Resolved Blender 5.x Dark/Light palette for [BuiPanelWorkspace] chrome.
///
/// Maps directly onto [BuiThemeData] tokens (`BuiScope.themeOf(context)`) so
/// switching between Blender Dark, Blender Light, and custom themes updates
/// every workspace surface, tab bar, border, divider, menu, and drop preview
/// consistently.
@immutable
class BuiPanelPalette {
  const BuiPanelPalette({
    required this.isDark,
    required this.background,
    required this.stage,
    required this.panel,
    required this.tabbar,
    required this.tabActive,
    required this.tabHover,
    required this.text,
    required this.textHi,
    required this.textMuted,
    required this.border,
    required this.borderFocused,
    required this.accent,
    required this.accentContrast,
    required this.slotFill,
    required this.slotBorder,
    required this.menuBack,
    required this.menuBorder,
    required this.menuHover,
    required this.menuText,
    required this.menuTextSelected,
    required this.toastBackground,
    required this.toastText,
    required this.danger,
    required this.dirtyIndicator,
    required this.shadow,
    required this.panelRadius,
    required this.tabRadius,
  });

  /// Derives a Blender-faithful panel palette from [theme].
  factory BuiPanelPalette.fromTheme(BuiThemeData theme) {
    final dark = theme.isDark;
    final accent = theme.radio.innerSelected;
    final panelBg = theme.regionBg;
    final tabbarBg = dark
        ? Color.lerp(theme.headerBg, const Color(0xFF0E0E10), 0.35)!
        : Color.lerp(theme.headerBg, const Color(0xFFDADCDF), 0.35)!;
    final canvasBg = dark
        ? Color.lerp(theme.editorBorder, const Color(0xFF0A0A0C), 0.35)!
        : Color.lerp(theme.editorBorder, const Color(0xFFC8CCD2), 0.25)!;
    final stageBg = dark
        ? Color.lerp(canvasBg, panelBg, 0.35)!
        : Color.lerp(canvasBg, panelBg, 0.55)!;
    final border = dark
        ? theme.editorOutline.withValues(alpha: 0.9)
        : theme.panelOutline.withValues(alpha: 0.75);
    final focusedBorder = dark
        ? Color.lerp(theme.editorOutlineActive, accent, 0.65)!
        : accent.withValues(alpha: 0.85);
    final tabHover = dark
        ? const Color(0xFFFFFFFF).withValues(alpha: 0.07)
        : const Color(0xFF000000).withValues(alpha: 0.06);

    return BuiPanelPalette(
      isDark: dark,
      background: canvasBg,
      stage: stageBg,
      panel: panelBg,
      tabbar: tabbarBg,
      tabActive: panelBg,
      tabHover: tabHover,
      text: theme.text,
      textHi: theme.textHi,
      textMuted: theme.text.withValues(alpha: dark ? 0.68 : 0.65),
      border: border,
      borderFocused: focusedBorder,
      accent: accent,
      accentContrast: const Color(0xFFFFFFFF),
      slotFill: accent.withValues(alpha: dark ? 0.22 : 0.16),
      slotBorder: accent,
      menuBack: theme.menuBack.inner,
      menuBorder: theme.menuBack.outline,
      menuHover: theme.menuItem.innerSelected,
      menuText: theme.menuItem.text,
      menuTextSelected: theme.menuItem.textSelected,
      toastBackground: dark ? const Color(0xEE18191D) : const Color(0xEE22242A),
      toastText: const Color(0xFFF3F4F6),
      danger: const Color(0xFFE55B5B),
      dirtyIndicator: dark ? const Color(0xFFE5A84B) : const Color(0xFFC97A16),
      shadow: const Color(0xFF000000).withValues(alpha: dark ? 0.45 : 0.22),
      panelRadius: (theme.panelRoundness * 8.0).clamp(4.0, 10.0),
      tabRadius: 6.0,
    );
  }

  /// Resolves the active [BuiPanelPalette] from the enclosing [BuiScope].
  static BuiPanelPalette of(BuildContext context) =>
      BuiPanelPalette.fromTheme(BuiScope.themeOf(context));

  final bool isDark;
  final Color background;
  final Color stage;
  final Color panel;
  final Color tabbar;
  final Color tabActive;
  final Color tabHover;
  final Color text;
  final Color textHi;
  final Color textMuted;
  final Color border;
  final Color borderFocused;
  final Color accent;
  final Color accentContrast;
  final Color slotFill;
  final Color slotBorder;
  final Color menuBack;
  final Color menuBorder;
  final Color menuHover;
  final Color menuText;
  final Color menuTextSelected;
  final Color toastBackground;
  final Color toastText;
  final Color danger;
  final Color dirtyIndicator;
  final Color shadow;
  final double panelRadius;
  final double tabRadius;
}

/// Deterministic widget keys for `flutter_bui_panels` interactive parts,
/// mirroring upstream `zopra-*` element IDs in `render.rs`.
abstract final class BuiPanelKeys {
  static const ValueKey<String> workspaceRoot = ValueKey<String>(
    'bui-panels-workspace',
  );
  static const ValueKey<String> dropSlot = ValueKey<String>(
    'bui-panels-drop-slot',
  );
  static const ValueKey<String> liftedPreview = ValueKey<String>(
    'bui-panels-lifted-preview',
  );
  static const ValueKey<String> undoToast = ValueKey<String>(
    'bui-panels-undo-toast',
  );
  static const ValueKey<String> undoButton = ValueKey<String>(
    'bui-panels-undo-button',
  );
  static const ValueKey<String> hiddenTray = ValueKey<String>(
    'bui-panels-hidden-tray',
  );
  static const ValueKey<String> shortcutsOverlay = ValueKey<String>(
    'bui-panels-shortcuts',
  );
  static const ValueKey<String> marquee = ValueKey<String>(
    'bui-panels-marquee',
  );
  static const ValueKey<String> menuBackdrop = ValueKey<String>(
    'bui-panels-menu-backdrop',
  );

  static ValueKey<String> panel(String panelId) =>
      ValueKey<String>('bui-panel-$panelId');

  static ValueKey<String> panelBody(String panelId) =>
      ValueKey<String>('bui-panel-body-$panelId');

  static ValueKey<String> tabBar(String panelId) =>
      ValueKey<String>('bui-panel-tabbar-$panelId');

  static ValueKey<String> tab(String viewId) =>
      ValueKey<String>('bui-panel-tab-$viewId');

  static ValueKey<String> tabClose(String viewId) =>
      ValueKey<String>('bui-panel-close-$viewId');

  static ValueKey<String> tabDirty(String viewId) =>
      ValueKey<String>('bui-panel-dirty-$viewId');

  static ValueKey<String> tabBadge(String viewId) =>
      ValueKey<String>('bui-panel-badge-$viewId');

  static ValueKey<String> menuButton(String panelId) =>
      ValueKey<String>('bui-panel-menu-btn-$panelId');

  static ValueKey<String> floatDockButton(String panelId) =>
      ValueKey<String>('bui-panel-dock-btn-$panelId');

  static ValueKey<String> divider(String splitId, int index) =>
      ValueKey<String>('bui-panel-divider-$splitId-$index');

  static ValueKey<String> resizeHandle(String panelId, String direction) =>
      ValueKey<String>('bui-panel-resize-$panelId-$direction');

  static ValueKey<String> hiddenRestore(String panelId) =>
      ValueKey<String>('bui-panel-hidden-$panelId');

  static ValueKey<String> menuItem(String id) =>
      ValueKey<String>('bui-panel-menu-item-$id');

  static ValueKey<String> stage(String stageId) =>
      ValueKey<String>('bui-panel-stage-$stageId');
}
