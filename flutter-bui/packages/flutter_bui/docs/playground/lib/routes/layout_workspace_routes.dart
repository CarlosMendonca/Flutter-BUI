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

import 'playground_entry.dart';

final List<PlaygroundRoute> layoutWorkspaceRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/layout/bui-tabs/basic',
    group: 'Layout',
    widgetName: 'BuiTabs',
    title: 'Horizontal Top Tabs',
    builder: (BuildContext context) => const _TabsBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-tabs/icon-tabs',
    group: 'Layout',
    widgetName: 'BuiTabs',
    title: 'Icon-Annotated Workspace Tabs',
    builder: (BuildContext context) => const _TabsIconDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-side-tabs/properties-rail',
    group: 'Layout',
    widgetName: 'BuiSideTabs',
    title: 'Properties Vertical Icon Rail',
    builder: (BuildContext context) => const _SideTabsBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-side-tabs/grouped-sections',
    group: 'Layout',
    widgetName: 'BuiSideTabs',
    title: 'Grouped Tabs with Null Dividers',
    builder: (BuildContext context) => const _SideTabsGroupedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-sidebar/viewport-n-panel',
    group: 'Layout',
    widgetName: 'BuiSidebar',
    title: '3D Viewport N-Panel Sidebar',
    builder: (BuildContext context) => const _SidebarBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-sidebar/auto-categorized',
    group: 'Layout',
    widgetName: 'BuiSidebar',
    title: 'Auto-Categorized Panels Sidebar',
    builder: (BuildContext context) => const _SidebarAutoDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-splitter/horizontal',
    group: 'Layout',
    widgetName: 'BuiSplitter',
    title: 'Horizontal Resizable Split View',
    builder: (BuildContext context) => const _SplitterHorizontalDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-splitter/vertical',
    group: 'Layout',
    widgetName: 'BuiSplitter',
    title: 'Vertical Top/Bottom Split View',
    builder: (BuildContext context) => const _SplitterVerticalDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-area-header/viewport-header',
    group: 'Layout',
    widgetName: 'BuiAreaHeader',
    title: 'Viewport Editor Header Bar',
    builder: (BuildContext context) => const _AreaHeaderViewportDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-area-header/custom-tint',
    group: 'Layout',
    widgetName: 'BuiAreaHeader',
    title: 'Custom Background & Flexible Spacer',
    builder: (BuildContext context) => const _AreaHeaderTintDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-area/editor-switcher',
    group: 'Layout',
    widgetName: 'BuiArea',
    title: '23-Editor Blender Type Switcher',
    builder: (BuildContext context) => const _AreaSwitcherDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-area/custom-header',
    group: 'Layout',
    widgetName: 'BuiArea',
    title: 'Area with Custom Header Controls',
    builder: (BuildContext context) => const _AreaCustomHeaderDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-weighted/proportional-row',
    group: 'Layout',
    widgetName: 'BuiWeighted',
    title: 'Proportional Flex Ratios (1 : 2 : 1)',
    builder: (BuildContext context) => const _WeightedProportionalDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-weighted/fixed-and-flex',
    group: 'Layout',
    widgetName: 'BuiWeighted',
    title: 'Intrinsic Weight 0 + Expanding Control',
    builder: (BuildContext context) => const _WeightedFixedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-disabled-scope/interactive-toggle',
    group: 'Layout',
    widgetName: 'BuiDisabledScope',
    title: 'Subtree Enable / Disable Switch',
    builder: (BuildContext context) => const _DisabledToggleDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-disabled-scope/nested-regions',
    group: 'Layout',
    widgetName: 'BuiDisabledScope',
    title: 'No Double-Dimming Nested Scopes',
    builder: (BuildContext context) => const _DisabledNestedDemo(),
  ),
];

class _TabsBasicDemo extends StatefulWidget {
  const _TabsBasicDemo();

  @override
  State<_TabsBasicDemo> createState() => _TabsBasicDemoState();
}

class _TabsBasicDemoState extends State<_TabsBasicDemo> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiTabs(
        current: _index,
        onChanged: (int i) => setState(() => _index = i),
        tabs: const <BuiTab>[
          BuiTab(
            label: 'Layout',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: '3D Viewport & Outliner layout settings'),
            ),
          ),
          BuiTab(
            label: 'Shading',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Shader node tree & HDRI world lighting'),
            ),
          ),
          BuiTab(
            label: 'Rendering',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Cycles sampling, denoising & EXR output'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabsIconDemo extends StatefulWidget {
  const _TabsIconDemo();

  @override
  State<_TabsIconDemo> createState() => _TabsIconDemoState();
}

class _TabsIconDemoState extends State<_TabsIconDemo> {
  int _index = 1;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiTabs(
        current: _index,
        onChanged: (int i) => setState(() => _index = i),
        tabs: const <BuiTab>[
          BuiTab(
            label: 'Scene',
            icon: BuiIcons.sceneData,
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Units: Metric · Gravity: -9.81 m/s²'),
            ),
          ),
          BuiTab(
            label: 'Material',
            icon: BuiIcons.materialData,
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Principled BSDF Surface Material'),
            ),
          ),
          BuiTab(
            label: 'World',
            icon: BuiIcons.world,
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Nishita Sky Texture · Strength 1.0'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideTabsBasicDemo extends StatefulWidget {
  const _SideTabsBasicDemo();

  @override
  State<_SideTabsBasicDemo> createState() => _SideTabsBasicDemoState();
}

class _SideTabsBasicDemoState extends State<_SideTabsBasicDemo> {
  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiSideTabs(
        current: _current,
        onChanged: (int idx) => setState(() => _current = idx),
        tabs: const <BuiSideTab?>[
          BuiSideTab(
            icon: BuiIcons.sceneData,
            tooltip: 'Scene Properties',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiPanel(
                title: 'Scene',
                children: <Widget>[BuiLabel(text: 'Active Camera: Camera.001')],
              ),
            ),
          ),
          BuiSideTab(
            icon: BuiIcons.modifier,
            tooltip: 'Modifiers',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiPanel(
                title: 'Modifier Stack',
                children: <Widget>[
                  BuiLabel(text: 'Subdivision Surface (Lv 2)'),
                ],
              ),
            ),
          ),
          BuiSideTab(
            icon: BuiIcons.materialData,
            tooltip: 'Materials',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiPanel(
                title: 'Material Slots',
                children: <Widget>[BuiLabel(text: 'Slot 1: Principled_Metal')],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideTabsGroupedDemo extends StatefulWidget {
  const _SideTabsGroupedDemo();

  @override
  State<_SideTabsGroupedDemo> createState() => _SideTabsGroupedDemoState();
}

class _SideTabsGroupedDemoState extends State<_SideTabsGroupedDemo> {
  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiSideTabs(
        current: _current,
        onChanged: (int idx) => setState(() => _current = idx),
        tabs: const <BuiSideTab?>[
          BuiSideTab(
            icon: BuiIcons.renderStill,
            tooltip: 'Render',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Render Engine: Cycles'),
            ),
          ),
          BuiSideTab(
            icon: BuiIcons.world,
            tooltip: 'World',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'World Environment Settings'),
            ),
          ),
          null,
          BuiSideTab(
            icon: BuiIcons.objectData,
            tooltip: 'Object',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Object Transform & Visibility'),
            ),
          ),
          BuiSideTab(
            icon: BuiIcons.meshCube,
            tooltip: 'Mesh Data',
            content: Padding(
              padding: EdgeInsets.all(12),
              child: BuiLabel(text: 'Vertex Groups & UV Maps'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarBasicDemo extends StatefulWidget {
  const _SidebarBasicDemo();

  @override
  State<_SidebarBasicDemo> createState() => _SidebarBasicDemoState();
}

class _SidebarBasicDemoState extends State<_SidebarBasicDemo> {
  int _tab = 0;
  bool _closed = false;
  double _fov = 50.0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Center(
              child: BuiLabel(
                text:
                    'Click active vertical tab (or press N) to collapse drawer',
                dim: true,
              ),
            ),
          ),
          BuiSidebar(
            current: _tab,
            closed: _closed,
            drawerWidth: 220,
            onChanged: (int i) => setState(() => _tab = i),
            onClosedChanged: (bool c) => setState(() => _closed = c),
            tabs: <BuiSidebarTab>[
              BuiSidebarTab(
                label: 'Item',
                panels: <Widget>[
                  BuiPanel(
                    title: 'Transform',
                    children: <Widget>[
                      BuiNumberField(
                        label: 'Focal',
                        value: _fov,
                        suffix: ' mm',
                        onChanged: (double v) => setState(() => _fov = v),
                      ),
                    ],
                  ),
                ],
              ),
              const BuiSidebarTab(
                label: 'Tool',
                panels: <Widget>[
                  BuiPanel(
                    title: 'Active Tool',
                    children: <Widget>[BuiLabel(text: 'Select Box')],
                  ),
                ],
              ),
              const BuiSidebarTab(
                label: 'View',
                panels: <Widget>[
                  BuiPanel(
                    title: 'Clip Range',
                    children: <Widget>[BuiLabel(text: '0.1 m — 1000 m')],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SidebarAutoDemo extends StatelessWidget {
  const _SidebarAutoDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Center(
              child: BuiLabel(
                text: 'Tabs auto-grouped from BuiPanel.category',
                dim: true,
              ),
            ),
          ),
          BuiSidebar(
            drawerWidth: 210,
            panels: <Widget>[
              BuiPanel(
                title: 'Location',
                category: 'Item',
                children: <Widget>[BuiLabel(text: 'X: 0.0  Y: 0.0  Z: 1.0')],
              ),
              BuiPanel(
                title: 'Brush',
                category: 'Sculpt',
                children: <Widget>[BuiLabel(text: 'Clay Strips · 45 px')],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplitterHorizontalDemo extends StatefulWidget {
  const _SplitterHorizontalDemo();

  @override
  State<_SplitterHorizontalDemo> createState() =>
      _SplitterHorizontalDemoState();
}

class _SplitterHorizontalDemoState extends State<_SplitterHorizontalDemo> {
  double _ratio = 0.45;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiSplitter(
        axis: Axis.horizontal,
        ratio: _ratio,
        onRatioChanged: (double r) => setState(() => _ratio = r),
        first: BuiBox(
          child: Center(
            child: BuiLabel(
              text: 'Left Pane (${(_ratio * 100).round()}%)',
              icon: BuiIcons.outlinerCollection,
            ),
          ),
        ),
        second: BuiBox(
          child: Center(
            child: BuiLabel(
              text: 'Right Pane (${((1 - _ratio) * 100).round()}%)',
              icon: BuiIcons.view3d,
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitterVerticalDemo extends StatelessWidget {
  const _SplitterVerticalDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundViewport(
      child: BuiSplitter(
        axis: Axis.vertical,
        initialRatio: 0.62,
        minExtent: 56,
        first: BuiBox(
          child: Center(
            child: BuiLabel(text: '3D Viewport (Top)', icon: BuiIcons.view3d),
          ),
        ),
        second: BuiBox(
          child: Center(
            child: BuiLabel(text: 'Timeline (Bottom)', icon: BuiIcons.sequence),
          ),
        ),
      ),
    );
  }
}

class _AreaHeaderViewportDemo extends StatefulWidget {
  const _AreaHeaderViewportDemo();

  @override
  State<_AreaHeaderViewportDemo> createState() =>
      _AreaHeaderViewportDemoState();
}

class _AreaHeaderViewportDemoState extends State<_AreaHeaderViewportDemo> {
  int _mode = 0;
  int _shading = 1;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 520,
      child: BuiAreaHeader(
        children: <Widget>[
          const BuiIcon(BuiIcons.view3d),
          SizedBox(
            width: 118,
            child: BuiDropdown(
              items: const <String>['Object Mode', 'Edit Mode', 'Sculpt Mode'],
              value: _mode,
              onChanged: (int v) => setState(() => _mode = v),
            ),
          ),
          const BuiSpacer(),
          SizedBox(
            width: 112,
            child: BuiEnumRow(
              items: const <String>['Wire', 'Solid', 'Mat', 'Render'],
              icons: const <Object>[
                BuiIcons.shadingWire,
                BuiIcons.shadingSolid,
                BuiIcons.shadingTexture,
                BuiIcons.shadingRendered,
              ],
              iconOnly: true,
              value: _shading,
              onChanged: (int v) => setState(() => _shading = v),
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaHeaderTintDemo extends StatelessWidget {
  const _AreaHeaderTintDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 520,
      child: BuiAreaHeader(
        backgroundColor: const Color(0xFF2B3A4E),
        children: <Widget>[
          const BuiLabel(
            text: 'Render Output Preview',
            icon: BuiIcons.renderStill,
            bold: true,
          ),
          const BuiSpacer(),
          BuiButton(
            text: 'Save EXR',
            icon: BuiIcons.fileTick,
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _AreaSwitcherDemo extends StatefulWidget {
  const _AreaSwitcherDemo();

  @override
  State<_AreaSwitcherDemo> createState() => _AreaSwitcherDemoState();
}

class _AreaSwitcherDemoState extends State<_AreaSwitcherDemo> {
  BuiEditorType _editor = BuiEditorType.view3d;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: BuiArea(
        editor: _editor,
        onEditorChanged: (BuiEditorType next) => setState(() => _editor = next),
        headerWidgets: <Widget>[
          BuiLabel(text: _editor.label, bold: true),
          const BuiSpacer(),
          BuiLabel(text: _editor.category.label, dim: true),
        ],
        editorBuilders: <BuiEditorType, WidgetBuilder>{
          BuiEditorType.view3d: (BuildContext context) => const Center(
            child: BuiLabel(
              text:
                  '3D Viewport — Click the top-left icon to switch among all 23 Blender editors',
              icon: BuiIcons.view3d,
            ),
          ),
          BuiEditorType.shaderEditor: (BuildContext context) => const Center(
            child: BuiLabel(
              text: 'Shader Editor Active',
              icon: BuiIcons.nodeMaterial,
            ),
          ),
        },
        body: Center(
          child: BuiLabel(
            text: 'Active Editor: ${_editor.label} (${_editor.category.label})',
            icon: BuiIcons.info,
          ),
        ),
      ),
    );
  }
}

class _AreaCustomHeaderDemo extends StatefulWidget {
  const _AreaCustomHeaderDemo();

  @override
  State<_AreaCustomHeaderDemo> createState() => _AreaCustomHeaderDemoState();
}

class _AreaCustomHeaderDemoState extends State<_AreaCustomHeaderDemo> {
  bool _overlays = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: BuiArea(
        defaultEditor: BuiEditorType.properties,
        headerWidgets: <Widget>[
          const BuiLabel(text: 'Properties', bold: true),
          const BuiSpacer(),
          BuiToggle(
            label: 'Pin',
            icon: BuiIcons.unpinned,
            iconOn: BuiIcons.pinned,
            value: _overlays,
            onChanged: (bool v) => setState(() => _overlays = v),
          ),
        ],
        body: const Padding(
          padding: EdgeInsets.all(12),
          child: BuiPanel(
            title: 'Active Object',
            children: <Widget>[BuiLabel(text: 'Cube · 8 vertices · 6 faces')],
          ),
        ),
      ),
    );
  }
}

class _WeightedProportionalDemo extends StatelessWidget {
  const _WeightedProportionalDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        align: true,
        children: <Widget>[
          BuiWeighted(
            weight: 1,
            child: BuiButton(text: '1x', onPressed: () {}),
          ),
          BuiWeighted(
            weight: 2,
            child: BuiButton(text: '2x Primary', onPressed: () {}),
          ),
          BuiWeighted(
            weight: 1,
            child: BuiButton(text: '1x', onPressed: () {}),
          ),
        ],
      ),
    );
  }
}

class _WeightedFixedDemo extends StatefulWidget {
  const _WeightedFixedDemo();

  @override
  State<_WeightedFixedDemo> createState() => _WeightedFixedDemoState();
}

class _WeightedFixedDemoState extends State<_WeightedFixedDemo> {
  String _name = 'Scene_01';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        children: <Widget>[
          const BuiWeighted(
            weight: 0,
            child: BuiLabel(text: 'Name:', bold: true),
          ),
          BuiWeighted(
            weight: 1,
            child: BuiTextField(
              value: _name,
              live: true,
              onChanged: (String v) => setState(() => _name = v),
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: BuiIconButton(
              icon: BuiIcons.fileRefresh,
              tooltip: 'Reset',
              onPressed: () => setState(() => _name = 'Scene_01'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DisabledToggleDemo extends StatefulWidget {
  const _DisabledToggleDemo();

  @override
  State<_DisabledToggleDemo> createState() => _DisabledToggleDemoState();
}

class _DisabledToggleDemoState extends State<_DisabledToggleDemo> {
  bool _enabled = false;
  double _strength = 0.65;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiCheckbox(
            label: 'Enable Motion Blur Controls',
            value: _enabled,
            onChanged: (bool v) => setState(() => _enabled = v),
          ),
          BuiDisabledScope(
            enabled: _enabled,
            child: BuiBox(
              children: <Widget>[
                BuiNumberSlider(
                  label: 'Shutter',
                  value: _strength,
                  onChanged: (double v) => setState(() => _strength = v),
                ),
                BuiButton(text: 'Bake Velocity', onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DisabledNestedDemo extends StatelessWidget {
  const _DisabledNestedDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Nested BuiDisabledScope avoids stacking 0.5 * 0.5 double-dimming',
      child: BuiDisabledScope(
        enabled: false,
        child: BuiBox(
          children: <Widget>[
            const BuiLabel(text: 'Outer Disabled Scope (0.5x opacity)'),
            BuiDisabledScope(
              enabled: false,
              child: BuiButton(
                text: 'Inner Disabled Button (still crisp 0.5x)',
                onPressed: () {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}
