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

/// Unprefixed BUI component barrel matching BUI's exact 45 native Blender
/// component names (`Column`, `Row`, `Panel`, `NumberSlider`, `PieMenu`, etc.)
/// plus BUI v0.4 FileBrowser, Media, Canvas, and Virtualized components.
///
/// Use this barrel in standalone BUI screens (or import with a prefix such as
/// `import 'package:flutter_bui/components.dart' as bui;`) when you prefer
/// BUI's exact upstream API naming. When mixing directly with unwrapped
/// `package:flutter/widgets.dart` or `package:flutter/material.dart`, prefer
/// `package:flutter_bui/flutter_bui.dart` (`Bui*` names).
library;

import 'flutter_bui.dart';

export 'flutter_bui.dart';

// App & Scope

/// Unprefixed alias for [BuiApp], the root Blender UI application shell.
typedef App = BuiApp;

/// Unprefixed alias for [BuiScope], the inherited theme, metrics, undo, and popup coordinator.
typedef Scope = BuiScope;

/// Unprefixed alias for [BuiDisabledScope], propagating disabled state down a subtree.
typedef DisabledScope = BuiDisabledScope;

/// Unprefixed alias for [BuiStitchScope], propagating stitched corner flags to grouped controls.
typedef StitchScope = BuiStitchScope;

/// Unprefixed alias for [BuiWeighted], assigning flex weight inside [Row] and [Column] layouts.
typedef Weighted = BuiWeighted;

/// Unprefixed alias for [BuiIcons], the 787 generated Blender vector icon constants.
typedef Icons = BuiIcons;

/// Unprefixed alias for [BuiIcon], painting a single Blender vector icon.
typedef Icon = BuiIcon;

// Layout (#1-#11 + Splitter)

/// Unprefixed alias for [BuiColumn], a Blender vertical layout container with optional stitching.
typedef Column = BuiColumn;

/// Unprefixed alias for [BuiRow], a Blender horizontal layout container with optional stitching.
typedef Row = BuiRow;

/// Unprefixed alias for [BuiSplit], a two-child proportional split layout.
typedef Split = BuiSplit;

/// Unprefixed alias for [BuiGrid], a uniform multi-column Blender grid layout.
typedef Grid = BuiGrid;

/// Unprefixed alias for [BuiBox], a recessed Blender group box container.
typedef Box = BuiBox;

/// Unprefixed alias for [BuiPanel], a collapsible Blender property panel with disclosure header.
typedef Panel = BuiPanel;

/// Unprefixed alias for [BuiPanelGroup], an accordion stack of [BuiPanel] sections.
typedef PanelGroup = BuiPanelGroup;

/// Unprefixed alias for [BuiTabs], a horizontal Blender tab bar and content switcher.
typedef Tabs = BuiTabs;

/// Unprefixed alias for [BuiTab], a single tab entry inside [BuiTabs].
typedef Tab = BuiTab;

/// Unprefixed alias for [BuiSideTabs], a vertical Blender properties-style icon tab rail.
typedef SideTabs = BuiSideTabs;

/// Unprefixed alias for [BuiSideTab], a single tab entry inside [BuiSideTabs].
typedef SideTab = BuiSideTab;

/// Unprefixed alias for [BuiSidebar], a collapsible Blender N-panel sidebar with vertical rotated tabs.
typedef Sidebar = BuiSidebar;

/// Unprefixed alias for [BuiSidebarTab], a single vertical tab entry inside [BuiSidebar].
typedef SidebarTab = BuiSidebarTab;

/// Unprefixed alias for [BuiScrollView], a Blender View2D scroll container with proximity-expanding scrollbars.
typedef ScrollView = BuiScrollView;

/// Unprefixed alias for [BuiSplitter], a draggable two-pane resize splitter.
typedef Splitter = BuiSplitter;

/// Unprefixed alias for [BuiVectorField], a stitched multi-axis numeric vector input (`X`/`Y`/`Z`/`W`).
typedef VectorField = BuiVectorField;

// Numbers, Text, Booleans & Choices (#12-#22 + Radio & TextArea)

/// Unprefixed alias for [BuiNumberField], a scrubbable Blender numeric field with inline math evaluation.
typedef NumberField = BuiNumberField;

/// Unprefixed alias for [BuiNumberSlider], a Blender filled numeric slider with fine scrubbing and cursor warp.
typedef NumberSlider = BuiNumberSlider;

/// Unprefixed alias for [BuiTextField], a single-line Blender text input control.
typedef TextField = BuiTextField;

/// Unprefixed alias for [BuiSearchField], a clearable Blender search field with icon and recent-history support.
typedef SearchField = BuiSearchField;

/// Unprefixed alias for [BuiHotkeyField], a keyboard shortcut capture field.
typedef HotkeyField = BuiHotkeyField;

/// Unprefixed alias for [BuiTextArea], a scrollable multi-line Blender text editor and code view.
typedef TextArea = BuiTextArea;

/// Unprefixed alias for [BuiCheckbox], a Blender boolean checkbox with drag-toggle sweeping.
typedef Checkbox = BuiCheckbox;

/// Unprefixed alias for [BuiToggle], a Blender push-toggle button with drag-toggle sweeping.
typedef Toggle = BuiToggle;

/// Unprefixed alias for [BuiDecorator], a Blender animation keyframe diamond toggle.
typedef Decorator = BuiDecorator;

/// Unprefixed alias for [BuiRadio], a mutually exclusive Blender radio option control.
typedef Radio<T> = BuiRadio<T>;

/// Unprefixed alias for [BuiDropdown], a Blender selector button opening a popup choice menu.
typedef Dropdown = BuiDropdown;

/// Unprefixed alias for [BuiEnumRow], a stitched segmented choice row supporting single or multi-selection.
typedef EnumRow = BuiEnumRow;

/// Unprefixed alias for [BuiColorSwatch], a color preview button with alpha checkerboard and picker popup.
typedef ColorSwatch = BuiColorSwatch;

/// Unprefixed alias for [BuiColorPicker], Blender's HSV/RGB/Hex color picker with eyedropper support.
typedef ColorPicker = BuiColorPicker;

// Buttons, Feedback & Media (#23-#29 + Image, Video, Meter, Canvas)

/// Unprefixed alias for [BuiButton], a standard Blender push button.
typedef Button = BuiButton;

/// Unprefixed alias for [BuiIconButton], a compact Blender icon-only action button.
typedef IconButton = BuiIconButton;

/// Unprefixed alias for [BuiPopover], a button that opens a floating Blender popover panel.
typedef Popover = BuiPopover;

/// Unprefixed alias for [BuiLabel], a Blender-styled text label with optional leading icon.
typedef Label = BuiLabel;

/// Unprefixed alias for [BuiProgressBar], a determinate or indeterminate Blender progress indicator.
typedef ProgressBar = BuiProgressBar;

/// Unprefixed alias for [BuiMeter], a color-banded Blender telemetry or audio level meter.
typedef Meter = BuiMeter;

/// Unprefixed alias for [BuiSeparator], a subtle Blender horizontal or vertical divider rule.
typedef Separator = BuiSeparator;

/// Unprefixed alias for [BuiSpacer], a unit-scaled or flexible layout gap.
typedef Spacer = BuiSpacer;

/// Unprefixed alias for [BuiImage], a security-hardened raster and sanitized SVG display widget.
typedef Image = BuiImage;

/// Unprefixed alias for [BuiVideo], a Blender timeline video viewport and transport control bar.
typedef Video = BuiVideo;

/// Unprefixed alias for [BuiCanvas], a retained-mode 2D vector drawing surface with hit testing and SVG export.
typedef Canvas = BuiCanvas;

/// Unprefixed alias for [BuiCanvasController], the retained scene controller for [BuiCanvas].
typedef CanvasController = BuiCanvasController;

/// Unprefixed alias for [BuiCanvasItem], an immutable vector primitive inside [BuiCanvasController].
typedef CanvasItem = BuiCanvasItem;

// Data Views (#30-#32)

/// Unprefixed alias for [BuiListView], a Blender `UIList` scrollable selectable list with optional filter bar.
typedef ListView = BuiListView;

/// Unprefixed alias for [BuiTreeView], a Blender Outliner hierarchical tree view with restriction columns.
typedef TreeView = BuiTreeView;

/// Unprefixed alias for [BuiTreeItem], a node entry in [BuiTreeView].
typedef TreeItem = BuiTreeItem;

/// Unprefixed alias for [BuiTreeColumn], a restriction toggle column descriptor for [BuiTreeView].
typedef TreeColumn = BuiTreeColumn;

/// Unprefixed alias for [BuiTreeRowMarkPart], identifying disclosure vs. item icon slots in [BuiTreeView].
typedef TreeRowMarkPart = BuiTreeRowMarkPart;

/// Unprefixed alias for [BuiTreeRowIconContext], metadata passed to custom [BuiTreeView] icon builders.
typedef TreeRowIconContext = BuiTreeRowIconContext;

/// Unprefixed alias for [BuiTreeRowIconBuilder], a callback returning custom disclosure or row icon widgets.
typedef TreeRowIconBuilder = BuiTreeRowIconBuilder;

/// Unprefixed alias for [BuiGridView], a Blender Asset Browser thumbnail grid view.
typedef GridView = BuiGridView;

/// Unprefixed alias for [BuiGridItem], a thumbnail tile descriptor in [BuiGridView].
typedef GridItem = BuiGridItem;

// Menus & Pie Menus (#33-#36)

/// Unprefixed alias for [BuiMenuButton], a Blender pulldown button that opens a [BuiMenu].
typedef MenuButton = BuiMenuButton;

/// Unprefixed alias for [BuiMenuItem], an action, separator, header, or submenu entry in a [BuiMenu].
typedef MenuItem = BuiMenuItem;

/// Unprefixed alias for [BuiMenuBar], a horizontal Blender application top menu bar with hover-switching.
typedef MenuBar = BuiMenuBar;

/// Unprefixed alias for [BuiMenu], a floating Blender popup context or pulldown menu.
typedef Menu = BuiMenu;

/// Unprefixed alias for [BuiPieMenu], Blender's 8-direction radial pie menu overlay.
typedef PieMenu = BuiPieMenu;

/// Unprefixed alias for [BuiPieMenuTrigger], a wrapper widget that opens a [BuiPieMenu] on hotkey or press.
typedef PieMenuTrigger = BuiPieMenuTrigger;

/// Unprefixed alias for [BuiPieItem], a directional slice entry in a [BuiPieMenu].
typedef PieItem = BuiPieItem;

// Specialized Editors & Templates (#37-#43)

/// Unprefixed alias for [BuiColorRamp], Blender's multi-stop gradient ramp editor.
typedef ColorRamp = BuiColorRamp;

/// Unprefixed alias for [BuiColorStop], a single position/color stop inside [BuiColorRamp].
typedef ColorStop = BuiColorStop;

/// Unprefixed alias for [BuiCurveMapping], Blender's interactive spline curve mapping editor.
typedef CurveMapping = BuiCurveMapping;

/// Unprefixed alias for [BuiCurvePoint], a single control point inside [BuiCurveMapping].
typedef CurvePoint = BuiCurvePoint;

/// Unprefixed alias for [BuiNormalBall], Blender's 3D unit-normal sphere widget.
typedef NormalBall = BuiNormalBall;

/// Unprefixed alias for [BuiHistogram], Blender's RGB/Luma histogram scope display.
typedef Histogram = BuiHistogram;

/// Unprefixed alias for [BuiIdSelector], Blender's `template_ID` datablock selector widget.
typedef IDSelector = BuiIdSelector;

/// Lower-camel unprefixed alias for [BuiIdSelector].
typedef IdSelector = BuiIdSelector;

/// Unprefixed alias for [BuiPathField], a Blender file/directory path field with browse button.
typedef PathField = BuiPathField;

// Node Editor & Areas (#44-#45)

/// Unprefixed alias for [BuiNodeEditor], Blender's interactive zoomable node graph canvas.
typedef NodeEditor = BuiNodeEditor;

/// Unprefixed alias for [BuiGraphNode], a draggable node block inside [BuiNodeEditor].
typedef Node = BuiGraphNode;

/// Unprefixed alias for [BuiGraphNode], a draggable node block inside [BuiNodeEditor].
typedef GraphNode = BuiGraphNode;

/// Unprefixed alias for [BuiNodeSocket], an input or output socket on a [BuiGraphNode].
typedef NodeSocket = BuiNodeSocket;

/// Unprefixed alias for [BuiNodeLink], a bezier connection between two [BuiNodeSocket]s.
typedef NodeLink = BuiNodeLink;

/// Unprefixed alias for [BuiAreaHeader], a Blender editor area header bar with editor type selector.
typedef AreaHeader = BuiAreaHeader;

/// Unprefixed alias for [BuiArea], a Blender framed editor region with optional header and body.
typedef Area = BuiArea;

/// Unprefixed alias for [BuiEditorType], an editor type entry shown in [BuiAreaHeader].
typedef EditorType = BuiEditorType;

// File Browser & Virtualized Extras

/// Unprefixed alias for [BuiFileBrowser], Blender's full file browser workspace widget.
typedef FileBrowser = BuiFileBrowser;

/// Unprefixed alias for [BuiFileDialog], a modal dialog helper hosting [BuiFileBrowser].
typedef FileDialog = BuiFileDialog;

/// Unprefixed alias for [BuiDataTable], a virtualized high-row-count Blender Spreadsheet data table.
typedef DataTable = BuiDataTable;

/// Unprefixed alias for [BuiTableColumn], a column descriptor for [BuiDataTable].
typedef TableColumn = BuiTableColumn;

/// Unprefixed alias for [BuiVirtualList], a Fenwick-indexed variable-height virtualized list view.
typedef VirtualList = BuiVirtualList;

/// Unprefixed alias for [BuiChatList], a virtualized chat/log message transcript view.
typedef ChatList = BuiChatList;

/// Unprefixed alias for [BuiChatMessage], an immutable message entry displayed by [BuiChatList].
typedef ChatMessage = BuiChatMessage;
