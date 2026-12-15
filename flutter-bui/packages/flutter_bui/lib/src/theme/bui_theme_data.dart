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

import 'dart:ui' show Brightness, Color, lerpDouble;

import 'package:meta/meta.dart';

import 'bui_theme_presets.g.dart';
import 'bui_widget_colors.dart';

/// Complete Blender UI theme (`BKTheme` in `kit_intern.h` & `kit_theme_presets.c`).
///
/// Includes all 20 widget color sets (`BuiWidgetColors`), all 27 standalone
/// region/panel/filebrowser/node-editor/screen colors, and shadow/roundness scalars.
/// Provides [copyWith] and [lerp] and is supplied to subtrees via
/// `BuiScope` / `BuiApp`.
@immutable
class BuiThemeData {
  const BuiThemeData({
    required this.name,
    required this.brightness,
    required this.regular,
    required this.tool,
    required this.toggle,
    required this.radio,
    required this.option,
    required this.textfield,
    required this.num,
    required this.numslider,
    required this.menu,
    required this.pulldown,
    required this.menuBack,
    required this.menuItem,
    required this.listItem,
    required this.box,
    required this.scroll,
    required this.progress,
    required this.tooltip,
    required this.tab,
    required this.pieMenu,
    required this.curve,
    required this.regionBg,
    required this.headerBg,
    required this.tabsBg,
    required this.panelHeader,
    required this.panelBack,
    required this.panelSubBack,
    required this.panelOutline,
    required this.text,
    required this.textHi,
    required this.emboss,
    required this.cursor,
    required this.selection,
    required this.menuShadowFactor,
    required this.menuShadowWidth,
    required this.panelRoundness,
    required this.fileBack,
    required this.fileText,
    required this.fileHeader,
    required this.fileRowAlternate,
    required this.nodeBack,
    required this.nodeGrid,
    required this.nodeWire,
    required this.nodeBody,
    required this.nodeOutline,
    required this.nodeSelected,
    required this.nodeActive,
    required this.areaHeader,
    required this.editorBorder,
    required this.editorOutline,
    required this.editorOutlineActive,
  });

  /// Blender 5.x Dark preset (`Blender_Dark.xml`, the default theme).
  factory BuiThemeData.dark() => buiDarkThemePreset;

  /// Blender 5.x Light preset (`Blender_Light.xml`).
  factory BuiThemeData.light() => buiLightThemePreset;

  /// Resolves a preset name matching `BK_set_theme` (`"dark"`, `"blender dark"`,
  /// `"light"`, `"blender light"`, case-insensitive). Returns `null` if unknown.
  static BuiThemeData? byName(String name) {
    final normalized = name.trim().toLowerCase().replaceAll('_', ' ');
    switch (normalized) {
      case 'dark':
      case 'blender dark':
        return buiDarkThemePreset;
      case 'light':
      case 'blender light':
        return buiLightThemePreset;
      default:
        return null;
    }
  }

  /// Human-readable preset name (for example, `"Blender Dark"`).
  final String name;

  /// Overall light or dark brightness of this theme.
  final Brightness brightness;

  // 20 widget color sets

  /// Colors for regular push buttons (`wcol_regular`).
  final BuiWidgetColors regular;

  /// Colors for tool and icon buttons (`wcol_tool`).
  final BuiWidgetColors tool;

  /// Colors for push-toggle buttons (`wcol_toggle`).
  final BuiWidgetColors toggle;

  /// Colors for segmented radio/enum buttons (`wcol_radio`).
  final BuiWidgetColors radio;

  /// Colors for checkboxes and boolean options (`wcol_option`).
  final BuiWidgetColors option;

  /// Colors for single-line and multi-line text fields (`wcol_text`).
  final BuiWidgetColors textfield;

  /// Colors for numeric drag fields (`wcol_num`).
  final BuiWidgetColors num;

  /// Colors for filled numeric sliders (`wcol_numslider`).
  final BuiWidgetColors numslider;

  /// Colors for dropdown and menu trigger buttons (`wcol_menu`).
  final BuiWidgetColors menu;

  /// Colors for top menu-bar pulldown items (`wcol_pulldown`).
  final BuiWidgetColors pulldown;

  /// Colors for floating popup menu backgrounds (`wcol_menu_back`).
  final BuiWidgetColors menuBack;

  /// Colors for interactive rows inside popup menus (`wcol_menu_item`).
  final BuiWidgetColors menuItem;

  /// Colors for selectable rows in lists and trees (`wcol_list_item`).
  final BuiWidgetColors listItem;

  /// Colors for recessed group boxes and view frames (`wcol_box`).
  final BuiWidgetColors box;

  /// Colors for scrollbar tracks and thumbs (`wcol_scroll`).
  final BuiWidgetColors scroll;

  /// Colors for determinate and indeterminate progress bars (`wcol_progress`).
  final BuiWidgetColors progress;

  /// Colors for delayed hover tooltips (`wcol_tooltip`).
  final BuiWidgetColors tooltip;

  /// Colors for horizontal and vertical tab strips (`wcol_tab`).
  final BuiWidgetColors tab;

  /// Colors for radial pie menu slices and center disc (`wcol_pie_menu`).
  final BuiWidgetColors pieMenu;

  /// Colors for curve-mapping and histogram plot backgrounds (`wcol_curve`).
  final BuiWidgetColors curve;

  // Region & panel colors

  /// Primary editor region backdrop color (`TH_BACK`).
  final Color regionBg;

  /// Editor header bar fill color (`TH_HEADER`).
  final Color headerBg;

  /// Background strip behind tab rails (`tabs_bg`).
  final Color tabsBg;

  /// Background fill for collapsible panel headers (`TH_PANEL_HEADER`).
  final Color panelHeader;

  /// Background fill for collapsible panel bodies (`TH_PANEL_BACK`).
  final Color panelBack;

  /// Background fill for nested sub-panel sections (`TH_PANEL_SUB_BACK`).
  final Color panelSubBack;

  /// Hairline border color outlining panels and view frames (`TH_PANEL_OUTLINE`).
  final Color panelOutline;

  /// Default body text color (`TH_TEXT`).
  final Color text;

  /// High-emphasis or active text color (`TH_TEXT_HI`).
  final Color textHi;

  /// Subtle bottom highlight emboss stroke under controls (`widget_emboss`).
  final Color emboss;

  /// Text insertion caret color (`cursor`).
  final Color cursor;

  /// Text selection highlight fill color (`selection`).
  final Color selection;

  // Shadow & roundness scalars

  /// Opacity multiplier `[0.0, 1.0]` for floating popup drop shadows.
  final double menuShadowFactor;

  /// Blur/spread width in logical pixels for floating popup drop shadows.
  final int menuShadowWidth;

  /// Corner roundness scalar for panels and group headers.
  final double panelRoundness;

  // File browser colors (`space_file`)

  /// Main content background color in `BuiFileBrowser`.
  final Color fileBack;

  /// Default entry text color in `BuiFileBrowser`.
  final Color fileText;

  /// Navigation header fill color in `BuiFileBrowser`.
  final Color fileHeader;

  /// Alternating zebra-row tint shared by file lists, tables, and trees.
  final Color fileRowAlternate;

  // Node editor colors (`space_node`)

  /// Background canvas fill color in `BuiNodeEditor`.
  final Color nodeBack;

  /// Background dot/line grid color in `BuiNodeEditor`.
  final Color nodeGrid;

  /// Default noodle/link wire color in `BuiNodeEditor`.
  final Color nodeWire;

  /// Default node body fill color in `BuiNodeEditor`.
  final Color nodeBody;

  /// Border outline color for unselected nodes in `BuiNodeEditor`.
  final Color nodeOutline;

  /// Highlight outline color for selected nodes in `BuiNodeEditor`.
  final Color nodeSelected;

  /// Highlight outline color for the active node in `BuiNodeEditor`.
  final Color nodeActive;

  // Editor header (`TH_HEADER`) & screen edges

  /// Background color for `BuiAreaHeader` bars.
  final Color areaHeader;

  /// Divider gap color between split editor areas (`editor_border`).
  final Color editorBorder;

  /// Inactive editor area outline color (`editor_outline`).
  final Color editorOutline;

  /// Active/focused editor area outline color (`editor_outline_active`).
  final Color editorOutlineActive;

  /// Whether [brightness] is [Brightness.dark].
  bool get isDark => brightness == Brightness.dark;

  /// Looks up a widget color set by its C key (`regular`, `menu_back`, etc.).
  BuiWidgetColors? widgetColorsOf(String setName) {
    switch (setName) {
      case 'regular':
        return regular;
      case 'tool':
        return tool;
      case 'toggle':
        return toggle;
      case 'radio':
        return radio;
      case 'option':
        return option;
      case 'textfield':
        return textfield;
      case 'num':
        return num;
      case 'numslider':
        return numslider;
      case 'menu':
        return menu;
      case 'pulldown':
        return pulldown;
      case 'menu_back':
      case 'menuBack':
        return menuBack;
      case 'menu_item':
      case 'menuItem':
        return menuItem;
      case 'list_item':
      case 'listItem':
        return listItem;
      case 'box':
        return box;
      case 'scroll':
        return scroll;
      case 'progress':
        return progress;
      case 'tooltip':
        return tooltip;
      case 'tab':
        return tab;
      case 'pie_menu':
      case 'pieMenu':
        return pieMenu;
      case 'curve':
        return curve;
      default:
        return null;
    }
  }

  /// Exact port of `BK_theme_color(key)`: accepts standalone keys like
  /// `"region_bg"` or dotted widget keys like `"regular.inner"`.
  Color? colorOf(String key) {
    final dot = key.indexOf('.');
    if (dot > 0) {
      final wcol = widgetColorsOf(key.substring(0, dot));
      if (wcol != null) {
        return wcol.colorOf(key.substring(dot + 1));
      }
    }
    switch (key) {
      case 'region_bg':
      case 'region.background':
        return regionBg;
      case 'header_bg':
      case 'header.background':
        return headerBg;
      case 'tabs_bg':
      case 'tab_bar.background':
        return tabsBg;
      case 'panel_header':
      case 'panel.header':
        return panelHeader;
      case 'panel_back':
      case 'panel.background':
        return panelBack;
      case 'panel_sub_back':
      case 'panel.sub_background':
        return panelSubBack;
      case 'panel_outline':
      case 'panel.border':
        return panelOutline;
      case 'text':
        return text;
      case 'text_hi':
      case 'text.highlight':
        return textHi;
      case 'emboss':
      case 'widget.emboss':
        return emboss;
      case 'cursor':
      case 'caret':
        return cursor;
      case 'selection':
      case 'selection.background':
        return selection;
      case 'file_back':
      case 'file_browser.space.background':
        return fileBack;
      case 'file_text':
      case 'file_browser.space.text':
        return fileText;
      case 'file_header':
      case 'file_browser.space.header':
        return fileHeader;
      case 'file_row_alternate':
      case 'file_browser.row_alternate':
        return fileRowAlternate;
      case 'node_back':
      case 'node_editor.space.background':
        return nodeBack;
      case 'node_grid':
      case 'node_editor.grid':
        return nodeGrid;
      case 'node_wire':
      case 'node_editor.wire':
        return nodeWire;
      case 'node_body':
      case 'node_editor.node.body':
        return nodeBody;
      case 'node_outline':
      case 'node_editor.node_outline':
        return nodeOutline;
      case 'node_selected':
      case 'node_editor.node.selected':
        return nodeSelected;
      case 'node_active':
      case 'node_editor.node.active':
        return nodeActive;
      case 'area_header':
      case 'area_header.background':
        return areaHeader;
      case 'editor_border':
      case 'editor.border':
        return editorBorder;
      case 'editor_outline':
      case 'editor.outline':
        return editorOutline;
      case 'editor_outline_active':
      case 'editor.outline.active':
        return editorOutlineActive;
      default:
        return null;
    }
  }

  /// Returns a high-contrast variant when OS high-contrast accessibility is active.
  BuiThemeData withHighContrast() {
    final borderBoost = isDark
        ? const Color(0xFF9E9E9E)
        : const Color(0xFF141414);
    BuiWidgetColors boost(BuiWidgetColors w) =>
        w.outline.a == 0 ? w : w.copyWith(outline: borderBoost);
    return copyWith(
      regular: boost(regular),
      tool: boost(tool),
      toggle: boost(toggle),
      radio: boost(radio),
      option: boost(option),
      textfield: boost(textfield),
      num: boost(num),
      numslider: boost(numslider),
      menu: boost(menu),
      box: boost(box),
      progress: boost(progress),
      panelOutline: borderBoost,
    );
  }

  /// Returns a copy of this theme with any specified fields overridden.
  BuiThemeData copyWith({
    String? name,
    Brightness? brightness,
    BuiWidgetColors? regular,
    BuiWidgetColors? tool,
    BuiWidgetColors? toggle,
    BuiWidgetColors? radio,
    BuiWidgetColors? option,
    BuiWidgetColors? textfield,
    BuiWidgetColors? num,
    BuiWidgetColors? numslider,
    BuiWidgetColors? menu,
    BuiWidgetColors? pulldown,
    BuiWidgetColors? menuBack,
    BuiWidgetColors? menuItem,
    BuiWidgetColors? listItem,
    BuiWidgetColors? box,
    BuiWidgetColors? scroll,
    BuiWidgetColors? progress,
    BuiWidgetColors? tooltip,
    BuiWidgetColors? tab,
    BuiWidgetColors? pieMenu,
    BuiWidgetColors? curve,
    Color? regionBg,
    Color? headerBg,
    Color? tabsBg,
    Color? panelHeader,
    Color? panelBack,
    Color? panelSubBack,
    Color? panelOutline,
    Color? text,
    Color? textHi,
    Color? emboss,
    Color? cursor,
    Color? selection,
    double? menuShadowFactor,
    int? menuShadowWidth,
    double? panelRoundness,
    Color? fileBack,
    Color? fileText,
    Color? fileHeader,
    Color? fileRowAlternate,
    Color? nodeBack,
    Color? nodeGrid,
    Color? nodeWire,
    Color? nodeBody,
    Color? nodeOutline,
    Color? nodeSelected,
    Color? nodeActive,
    Color? areaHeader,
    Color? editorBorder,
    Color? editorOutline,
    Color? editorOutlineActive,
  }) {
    return BuiThemeData(
      name: name ?? this.name,
      brightness: brightness ?? this.brightness,
      regular: regular ?? this.regular,
      tool: tool ?? this.tool,
      toggle: toggle ?? this.toggle,
      radio: radio ?? this.radio,
      option: option ?? this.option,
      textfield: textfield ?? this.textfield,
      num: num ?? this.num,
      numslider: numslider ?? this.numslider,
      menu: menu ?? this.menu,
      pulldown: pulldown ?? this.pulldown,
      menuBack: menuBack ?? this.menuBack,
      menuItem: menuItem ?? this.menuItem,
      listItem: listItem ?? this.listItem,
      box: box ?? this.box,
      scroll: scroll ?? this.scroll,
      progress: progress ?? this.progress,
      tooltip: tooltip ?? this.tooltip,
      tab: tab ?? this.tab,
      pieMenu: pieMenu ?? this.pieMenu,
      curve: curve ?? this.curve,
      regionBg: regionBg ?? this.regionBg,
      headerBg: headerBg ?? this.headerBg,
      tabsBg: tabsBg ?? this.tabsBg,
      panelHeader: panelHeader ?? this.panelHeader,
      panelBack: panelBack ?? this.panelBack,
      panelSubBack: panelSubBack ?? this.panelSubBack,
      panelOutline: panelOutline ?? this.panelOutline,
      text: text ?? this.text,
      textHi: textHi ?? this.textHi,
      emboss: emboss ?? this.emboss,
      cursor: cursor ?? this.cursor,
      selection: selection ?? this.selection,
      menuShadowFactor: menuShadowFactor ?? this.menuShadowFactor,
      menuShadowWidth: menuShadowWidth ?? this.menuShadowWidth,
      panelRoundness: panelRoundness ?? this.panelRoundness,
      fileBack: fileBack ?? this.fileBack,
      fileText: fileText ?? this.fileText,
      fileHeader: fileHeader ?? this.fileHeader,
      fileRowAlternate: fileRowAlternate ?? this.fileRowAlternate,
      nodeBack: nodeBack ?? this.nodeBack,
      nodeGrid: nodeGrid ?? this.nodeGrid,
      nodeWire: nodeWire ?? this.nodeWire,
      nodeBody: nodeBody ?? this.nodeBody,
      nodeOutline: nodeOutline ?? this.nodeOutline,
      nodeSelected: nodeSelected ?? this.nodeSelected,
      nodeActive: nodeActive ?? this.nodeActive,
      areaHeader: areaHeader ?? this.areaHeader,
      editorBorder: editorBorder ?? this.editorBorder,
      editorOutline: editorOutline ?? this.editorOutline,
      editorOutlineActive: editorOutlineActive ?? this.editorOutlineActive,
    );
  }

  /// Linearly interpolates between this theme and [other] at factor [t].
  BuiThemeData lerp(BuiThemeData? other, double t) {
    if (other == null || identical(this, other)) return this;
    return BuiThemeData(
      name: t < 0.5 ? name : other.name,
      brightness: t < 0.5 ? brightness : other.brightness,
      regular: BuiWidgetColors.lerp(regular, other.regular, t),
      tool: BuiWidgetColors.lerp(tool, other.tool, t),
      toggle: BuiWidgetColors.lerp(toggle, other.toggle, t),
      radio: BuiWidgetColors.lerp(radio, other.radio, t),
      option: BuiWidgetColors.lerp(option, other.option, t),
      textfield: BuiWidgetColors.lerp(textfield, other.textfield, t),
      num: BuiWidgetColors.lerp(num, other.num, t),
      numslider: BuiWidgetColors.lerp(numslider, other.numslider, t),
      menu: BuiWidgetColors.lerp(menu, other.menu, t),
      pulldown: BuiWidgetColors.lerp(pulldown, other.pulldown, t),
      menuBack: BuiWidgetColors.lerp(menuBack, other.menuBack, t),
      menuItem: BuiWidgetColors.lerp(menuItem, other.menuItem, t),
      listItem: BuiWidgetColors.lerp(listItem, other.listItem, t),
      box: BuiWidgetColors.lerp(box, other.box, t),
      scroll: BuiWidgetColors.lerp(scroll, other.scroll, t),
      progress: BuiWidgetColors.lerp(progress, other.progress, t),
      tooltip: BuiWidgetColors.lerp(tooltip, other.tooltip, t),
      tab: BuiWidgetColors.lerp(tab, other.tab, t),
      pieMenu: BuiWidgetColors.lerp(pieMenu, other.pieMenu, t),
      curve: BuiWidgetColors.lerp(curve, other.curve, t),
      regionBg: Color.lerp(regionBg, other.regionBg, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      tabsBg: Color.lerp(tabsBg, other.tabsBg, t)!,
      panelHeader: Color.lerp(panelHeader, other.panelHeader, t)!,
      panelBack: Color.lerp(panelBack, other.panelBack, t)!,
      panelSubBack: Color.lerp(panelSubBack, other.panelSubBack, t)!,
      panelOutline: Color.lerp(panelOutline, other.panelOutline, t)!,
      text: Color.lerp(text, other.text, t)!,
      textHi: Color.lerp(textHi, other.textHi, t)!,
      emboss: Color.lerp(emboss, other.emboss, t)!,
      cursor: Color.lerp(cursor, other.cursor, t)!,
      selection: Color.lerp(selection, other.selection, t)!,
      menuShadowFactor:
          lerpDouble(menuShadowFactor, other.menuShadowFactor, t) ??
          menuShadowFactor,
      menuShadowWidth:
          (lerpDouble(menuShadowWidth, other.menuShadowWidth, t) ??
                  menuShadowWidth)
              .round(),
      panelRoundness:
          lerpDouble(panelRoundness, other.panelRoundness, t) ?? panelRoundness,
      fileBack: Color.lerp(fileBack, other.fileBack, t)!,
      fileText: Color.lerp(fileText, other.fileText, t)!,
      fileHeader: Color.lerp(fileHeader, other.fileHeader, t)!,
      fileRowAlternate: Color.lerp(
        fileRowAlternate,
        other.fileRowAlternate,
        t,
      )!,
      nodeBack: Color.lerp(nodeBack, other.nodeBack, t)!,
      nodeGrid: Color.lerp(nodeGrid, other.nodeGrid, t)!,
      nodeWire: Color.lerp(nodeWire, other.nodeWire, t)!,
      nodeBody: Color.lerp(nodeBody, other.nodeBody, t)!,
      nodeOutline: Color.lerp(nodeOutline, other.nodeOutline, t)!,
      nodeSelected: Color.lerp(nodeSelected, other.nodeSelected, t)!,
      nodeActive: Color.lerp(nodeActive, other.nodeActive, t)!,
      areaHeader: Color.lerp(areaHeader, other.areaHeader, t)!,
      editorBorder: Color.lerp(editorBorder, other.editorBorder, t)!,
      editorOutline: Color.lerp(editorOutline, other.editorOutline, t)!,
      editorOutlineActive: Color.lerp(
        editorOutlineActive,
        other.editorOutlineActive,
        t,
      )!,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BuiThemeData &&
        other.name == name &&
        other.brightness == brightness &&
        other.regular == regular &&
        other.tool == tool &&
        other.toggle == toggle &&
        other.radio == radio &&
        other.option == option &&
        other.textfield == textfield &&
        other.num == num &&
        other.numslider == numslider &&
        other.menu == menu &&
        other.pulldown == pulldown &&
        other.menuBack == menuBack &&
        other.menuItem == menuItem &&
        other.listItem == listItem &&
        other.box == box &&
        other.scroll == scroll &&
        other.progress == progress &&
        other.tooltip == tooltip &&
        other.tab == tab &&
        other.pieMenu == pieMenu &&
        other.curve == curve &&
        other.regionBg == regionBg &&
        other.headerBg == headerBg &&
        other.tabsBg == tabsBg &&
        other.panelHeader == panelHeader &&
        other.panelBack == panelBack &&
        other.panelSubBack == panelSubBack &&
        other.panelOutline == panelOutline &&
        other.text == text &&
        other.textHi == textHi &&
        other.emboss == emboss &&
        other.cursor == cursor &&
        other.selection == selection &&
        other.menuShadowFactor == menuShadowFactor &&
        other.menuShadowWidth == menuShadowWidth &&
        other.panelRoundness == panelRoundness &&
        other.fileBack == fileBack &&
        other.fileText == fileText &&
        other.fileHeader == fileHeader &&
        other.fileRowAlternate == fileRowAlternate &&
        other.nodeBack == nodeBack &&
        other.nodeGrid == nodeGrid &&
        other.nodeWire == nodeWire &&
        other.nodeBody == nodeBody &&
        other.nodeOutline == nodeOutline &&
        other.nodeSelected == nodeSelected &&
        other.nodeActive == nodeActive &&
        other.areaHeader == areaHeader &&
        other.editorBorder == editorBorder &&
        other.editorOutline == editorOutline &&
        other.editorOutlineActive == editorOutlineActive;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    name,
    brightness,
    regular,
    tool,
    toggle,
    radio,
    option,
    textfield,
    num,
    numslider,
    menu,
    pulldown,
    menuBack,
    menuItem,
    listItem,
    box,
    scroll,
    progress,
    tooltip,
    tab,
    pieMenu,
    curve,
    regionBg,
    headerBg,
    tabsBg,
    panelHeader,
    panelBack,
    panelSubBack,
    panelOutline,
    text,
    textHi,
    emboss,
    cursor,
    selection,
    menuShadowFactor,
    menuShadowWidth,
    panelRoundness,
    fileBack,
    fileText,
    fileHeader,
    fileRowAlternate,
    nodeBack,
    nodeGrid,
    nodeWire,
    nodeBody,
    nodeOutline,
    nodeSelected,
    nodeActive,
    areaHeader,
    editorBorder,
    editorOutline,
    editorOutlineActive,
  ]);
}
