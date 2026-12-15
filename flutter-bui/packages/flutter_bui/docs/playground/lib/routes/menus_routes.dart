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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import 'playground_entry.dart';

final List<PlaygroundRoute> menusRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/menus/bui-menu/inline-and-popup',
    group: 'Menus',
    widgetName: 'BuiMenu',
    title: 'Context Menu Popup & Inline Preview',
    builder: (BuildContext context) => const _MenuPopupDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-menu/submenus-and-checks',
    group: 'Menus',
    widgetName: 'BuiMenu',
    title: 'Nested Submenus & Checkboxes',
    builder: (BuildContext context) => const _MenuSubmenuDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-menu-bar/blender-topbar',
    group: 'Menus',
    widgetName: 'BuiMenuBar',
    title: 'Blender Top Header Menu Bar',
    builder: (BuildContext context) => const _MenuBarBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-menu-bar/trailing-controls',
    group: 'Menus',
    widgetName: 'BuiMenuBar',
    title: 'Menu Bar with Trailing Widgets',
    builder: (BuildContext context) => const _MenuBarTrailingDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-menu-button/standard',
    group: 'Menus',
    widgetName: 'BuiMenuButton',
    title: 'Anchored Action Menu Button',
    builder: (BuildContext context) => const _MenuButtonStandardDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-menu-button/pulldown-header',
    group: 'Menus',
    widgetName: 'BuiMenuButton',
    title: 'Pulldown Header Style',
    builder: (BuildContext context) => const _MenuButtonPulldownDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-pie-menu/static-radial',
    group: 'Menus',
    widgetName: 'BuiPieMenu',
    title: '8-Slice Radial Pie Menu',
    builder: (BuildContext context) => const _PieMenuStaticDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-pie-menu/imperative-show',
    group: 'Menus',
    widgetName: 'BuiPieMenu',
    title: 'Imperative BuiPieMenu.show',
    builder: (BuildContext context) => const _PieMenuShowDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-pie-menu-trigger/shading-pie',
    group: 'Menus',
    widgetName: 'BuiPieMenuTrigger',
    title: 'Hotkey Q Shading Pie Trigger',
    builder: (BuildContext context) => const _PieTriggerShadingDemo(),
  ),
  PlaygroundRoute(
    path: '/menus/bui-pie-menu-trigger/transform-pie',
    group: 'Menus',
    widgetName: 'BuiPieMenuTrigger',
    title: 'Custom Key Z Transform Pie',
    builder: (BuildContext context) => const _PieTriggerTransformDemo(),
  ),
];

class _MenuPopupDemo extends StatefulWidget {
  const _MenuPopupDemo();

  @override
  State<_MenuPopupDemo> createState() => _MenuPopupDemoState();
}

class _MenuPopupDemoState extends State<_MenuPopupDemo> {
  String _picked = 'Click button to open BuiMenu.show or inspect inline';

  List<BuiMenuItem> _buildItems() => <BuiMenuItem>[
    const BuiMenuItem.section('Object Actions'),
    BuiMenuItem(
      label: 'Duplicate Objects',
      icon: BuiIcons.duplicate,
      shortcut: 'Shift D',
      onSelected: () => setState(() => _picked = 'Selected: Duplicate Objects'),
    ),
    BuiMenuItem(
      label: 'Shade Smooth',
      icon: BuiIcons.shadingSolid,
      onSelected: () => setState(() => _picked = 'Selected: Shade Smooth'),
    ),
    const BuiMenuItem.separator(),
    BuiMenuItem(
      label: 'Delete',
      icon: BuiIcons.trash,
      shortcut: 'X',
      onSelected: () => setState(() => _picked = 'Selected: Delete'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _picked,
      child: BuiColumn(
        children: <Widget>[
          Builder(
            builder: (BuildContext btnCtx) => BuiButton(
              text: 'Open Floating Context Menu',
              icon: BuiIcons.meshCube,
              onPressed: () {
                final box = btnCtx.findRenderObject() as RenderBox?;
                final pos =
                    box?.localToGlobal(Offset(0, box.size.height + 4)) ??
                    const Offset(80, 80);
                BuiMenu.show(
                  context: btnCtx,
                  position: pos,
                  title: 'Object Context Menu',
                  items: _buildItems(),
                );
              },
            ),
          ),
          const BuiSeparator(),
          Center(
            child: BuiMenu(
              title: 'Inline Menu Preview',
              minWidth: 220,
              items: _buildItems(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSubmenuDemo extends StatefulWidget {
  const _MenuSubmenuDemo();

  @override
  State<_MenuSubmenuDemo> createState() => _MenuSubmenuDemoState();
}

class _MenuSubmenuDemoState extends State<_MenuSubmenuDemo> {
  bool _autoSmooth = true;
  String _last = 'Hover "Add Mesh" submenu or type to search';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _last,
      child: Center(
        child: BuiMenuButton(
          text: 'Open Nested Menu',
          icon: BuiIcons.add,
          items: <BuiMenuItem>[
            BuiMenuItem(
              label: 'Add Mesh',
              icon: BuiIcons.meshCube,
              submenu: <BuiMenuItem>[
                BuiMenuItem(
                  label: 'Cube',
                  icon: BuiIcons.meshCube,
                  onSelected: () => setState(() => _last = 'Added Cube'),
                ),
                BuiMenuItem(
                  label: 'Camera',
                  icon: BuiIcons.cameraData,
                  onSelected: () => setState(() => _last = 'Added Camera'),
                ),
                BuiMenuItem(
                  label: 'Sun Light',
                  icon: BuiIcons.lightSun,
                  onSelected: () => setState(() => _last = 'Added Sun Light'),
                ),
              ],
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Auto Smooth Normals',
              checked: _autoSmooth,
              onCheckedChanged: (bool v) => setState(() {
                _autoSmooth = v;
                _last = 'Auto Smooth: $v';
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuBarBasicDemo extends StatefulWidget {
  const _MenuBarBasicDemo();

  @override
  State<_MenuBarBasicDemo> createState() => _MenuBarBasicDemoState();
}

class _MenuBarBasicDemoState extends State<_MenuBarBasicDemo> {
  String _status = 'Click a menu, then glide horizontally across sibling menus';

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiMenuBar(
            menus: <(String, List<BuiMenuItem>)>[
              (
                'File',
                <BuiMenuItem>[
                  BuiMenuItem(
                    label: 'New',
                    icon: BuiIcons.fileNew,
                    shortcut: 'Ctrl N',
                    onSelected: () => setState(() => _status = 'File -> New'),
                  ),
                  BuiMenuItem(
                    label: 'Open…',
                    icon: BuiIcons.fileFolder,
                    shortcut: 'Ctrl O',
                    onSelected: () => setState(() => _status = 'File -> Open'),
                  ),
                  const BuiMenuItem.separator(),
                  BuiMenuItem(
                    label: 'Save',
                    icon: BuiIcons.fileTick,
                    shortcut: 'Ctrl S',
                    onSelected: () => setState(() => _status = 'File -> Save'),
                  ),
                ],
              ),
              (
                'Edit',
                <BuiMenuItem>[
                  BuiMenuItem(
                    label: 'Preferences…',
                    icon: BuiIcons.preferences,
                    onSelected: () =>
                        setState(() => _status = 'Edit -> Preferences'),
                  ),
                ],
              ),
              (
                'Render',
                <BuiMenuItem>[
                  BuiMenuItem(
                    label: 'Render Image',
                    icon: BuiIcons.renderStill,
                    shortcut: 'F12',
                    onSelected: () =>
                        setState(() => _status = 'Render -> Render Image'),
                  ),
                ],
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: BuiLabel(text: _status, icon: BuiIcons.info, dim: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuBarTrailingDemo extends StatefulWidget {
  const _MenuBarTrailingDemo();

  @override
  State<_MenuBarTrailingDemo> createState() => _MenuBarTrailingDemoState();
}

class _MenuBarTrailingDemoState extends State<_MenuBarTrailingDemo> {
  int _scene = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiMenuBar(
            menus: <(String, List<BuiMenuItem>)>[
              (
                'Workspace',
                <BuiMenuItem>[
                  BuiMenuItem(label: 'Layout', onSelected: () {}),
                  BuiMenuItem(label: 'Shading', onSelected: () {}),
                ],
              ),
            ],
            trailing: <Widget>[
              SizedBox(
                width: 150,
                child: BuiDropdown(
                  items: const <String>['Scene', 'Compositing', 'Turntable'],
                  value: _scene,
                  onChanged: (int idx) => setState(() => _scene = idx),
                ),
              ),
            ],
          ),
          const Expanded(
            child: Center(
              child: BuiLabel(
                text:
                    'Trailing widgets sit flush on the right edge of BuiMenuBar',
                dim: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuButtonStandardDemo extends StatefulWidget {
  const _MenuButtonStandardDemo();

  @override
  State<_MenuButtonStandardDemo> createState() =>
      _MenuButtonStandardDemoState();
}

class _MenuButtonStandardDemoState extends State<_MenuButtonStandardDemo> {
  String _picked = 'Press-drag-release or click to choose a modifier';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _picked,
      child: Center(
        child: BuiMenuButton(
          text: 'Add Modifier',
          icon: BuiIcons.modifier,
          menuTitle: 'Generate',
          items: <BuiMenuItem>[
            BuiMenuItem(
              label: 'Subdivision Surface',
              icon: BuiIcons.modifier,
              onSelected: () =>
                  setState(() => _picked = 'Added Subdivision Surface'),
            ),
            BuiMenuItem(
              label: 'Bevel',
              icon: BuiIcons.modifier,
              onSelected: () => setState(() => _picked = 'Added Bevel'),
            ),
            BuiMenuItem(
              label: 'Mirror',
              icon: BuiIcons.modifier,
              onSelected: () => setState(() => _picked = 'Added Mirror'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuButtonPulldownDemo extends StatefulWidget {
  const _MenuButtonPulldownDemo();

  @override
  State<_MenuButtonPulldownDemo> createState() =>
      _MenuButtonPulldownDemoState();
}

class _MenuButtonPulldownDemoState extends State<_MenuButtonPulldownDemo> {
  String _selected = 'View';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Last menu action: $_selected',
      child: BuiAreaHeader(
        children: <Widget>[
          BuiMenuButton(
            text: 'View',
            pulldown: true,
            showChevron: false,
            items: <BuiMenuItem>[
              BuiMenuItem(
                label: 'Frame Selected',
                shortcut: 'Numpad .',
                onSelected: () => setState(() => _selected = 'Frame Selected'),
              ),
              BuiMenuItem(
                label: 'Frame All',
                shortcut: 'Home',
                onSelected: () => setState(() => _selected = 'Frame All'),
              ),
            ],
          ),
          BuiMenuButton(
            text: 'Select',
            pulldown: true,
            showChevron: false,
            items: <BuiMenuItem>[
              BuiMenuItem(
                label: 'All',
                shortcut: 'A',
                onSelected: () => setState(() => _selected = 'Select All'),
              ),
              BuiMenuItem(
                label: 'Invert',
                shortcut: 'Ctrl I',
                onSelected: () => setState(() => _selected = 'Invert'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PieMenuStaticDemo extends StatefulWidget {
  const _PieMenuStaticDemo();

  @override
  State<_PieMenuStaticDemo> createState() => _PieMenuStaticDemoState();
}

class _PieMenuStaticDemoState extends State<_PieMenuStaticDemo> {
  int _activeSlot = 1;
  static const List<String> _labels = <String>[
    'Wireframe',
    'Solid',
    'Material',
    'Rendered',
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 460,
      status: 'Selected slot: ${_labels[_activeSlot]}',
      child: SizedBox(
        height: 210,
        child: Center(
          child: BuiPieMenu(
            title: 'Shading',
            activeSlot: _activeSlot,
            onSelectSlot: (int slot) {
              if (slot >= 0 && slot < _labels.length) {
                setState(() => _activeSlot = slot);
              }
            },
            items: <BuiPieItem?>[
              const BuiPieItem(
                label: 'Wireframe',
                icon: BuiIcons.shadingWire,
                direction: BuiPieDirection.west,
              ),
              const BuiPieItem(
                label: 'Solid',
                icon: BuiIcons.shadingSolid,
                direction: BuiPieDirection.east,
              ),
              const BuiPieItem(
                label: 'Material',
                icon: BuiIcons.shadingTexture,
                direction: BuiPieDirection.south,
              ),
              const BuiPieItem(
                label: 'Rendered',
                icon: BuiIcons.shadingRendered,
                direction: BuiPieDirection.north,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PieMenuShowDemo extends StatefulWidget {
  const _PieMenuShowDemo();

  @override
  State<_PieMenuShowDemo> createState() => _PieMenuShowDemoState();
}

class _PieMenuShowDemoState extends State<_PieMenuShowDemo> {
  String _chosen = 'Click button to summon modal BuiPieMenu.show';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _chosen,
      child: Center(
        child: Builder(
          builder: (BuildContext btnCtx) => BuiButton(
            text: 'Summon Radial Pie Menu',
            icon: BuiIcons.shadingSolid,
            onPressed: () {
              final box = btnCtx.findRenderObject() as RenderBox?;
              final center =
                  box?.localToGlobal(box.size.center(Offset.zero)) ??
                  const Offset(240, 140);
              BuiPieMenu.show(
                context: btnCtx,
                origin: center,
                title: 'Quick Mode',
                items: <BuiPieItem?>[
                  BuiPieItem(
                    label: 'Object',
                    icon: BuiIcons.objectData,
                    onSelected: () => setState(() => _chosen = 'Mode: Object'),
                  ),
                  BuiPieItem(
                    label: 'Edit',
                    icon: BuiIcons.meshCube,
                    onSelected: () => setState(() => _chosen = 'Mode: Edit'),
                  ),
                  BuiPieItem(
                    label: 'Sculpt',
                    icon: BuiIcons.brushData,
                    onSelected: () => setState(() => _chosen = 'Mode: Sculpt'),
                  ),
                  BuiPieItem(
                    label: 'Camera',
                    icon: BuiIcons.cameraData,
                    onSelected: () => setState(() => _chosen = 'Mode: Camera'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PieTriggerShadingDemo extends StatefulWidget {
  const _PieTriggerShadingDemo();

  @override
  State<_PieTriggerShadingDemo> createState() => _PieTriggerShadingDemoState();
}

class _PieTriggerShadingDemoState extends State<_PieTriggerShadingDemo> {
  String _mode = 'Solid';

  @override
  Widget build(BuildContext context) {
    return BuiPieMenuTrigger(
      triggerKey: LogicalKeyboardKey.keyQ,
      title: 'Viewport Shading',
      items: <BuiPieItem?>[
        BuiPieItem(
          label: 'Wireframe',
          icon: BuiIcons.shadingWire,
          onSelected: () => setState(() => _mode = 'Wireframe'),
        ),
        BuiPieItem(
          label: 'Solid',
          icon: BuiIcons.shadingSolid,
          onSelected: () => setState(() => _mode = 'Solid'),
        ),
        BuiPieItem(
          label: 'Material',
          icon: BuiIcons.shadingTexture,
          onSelected: () => setState(() => _mode = 'Material'),
        ),
        BuiPieItem(
          label: 'Rendered',
          icon: BuiIcons.shadingRendered,
          onSelected: () => setState(() => _mode = 'Rendered'),
        ),
      ],
      child: PlaygroundCard(
        status: 'Active shading: $_mode',
        child: const BuiBox(
          padding: EdgeInsets.all(20),
          child: BuiLabel(
            text:
                'Click inside this area and press or hold Q to open the Shading Pie Menu (1–4 picks slices)',
            icon: BuiIcons.view3d,
            align: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _PieTriggerTransformDemo extends StatefulWidget {
  const _PieTriggerTransformDemo();

  @override
  State<_PieTriggerTransformDemo> createState() =>
      _PieTriggerTransformDemoState();
}

class _PieTriggerTransformDemoState extends State<_PieTriggerTransformDemo> {
  String _pivot = 'Median Point';

  @override
  Widget build(BuildContext context) {
    return BuiPieMenuTrigger(
      triggerKey: LogicalKeyboardKey.keyZ,
      title: 'Pivot Point',
      items: <BuiPieItem?>[
        BuiPieItem(
          label: 'Median Point',
          onSelected: () => setState(() => _pivot = 'Median Point'),
        ),
        BuiPieItem(
          label: '3D Cursor',
          onSelected: () => setState(() => _pivot = '3D Cursor'),
        ),
        BuiPieItem(
          label: 'Active Element',
          onSelected: () => setState(() => _pivot = 'Active Element'),
        ),
        BuiPieItem(
          label: 'Individual Origins',
          onSelected: () => setState(() => _pivot = 'Individual Origins'),
        ),
      ],
      child: PlaygroundCard(
        status: 'Pivot Point: $_pivot',
        child: const BuiBox(
          padding: EdgeInsets.all(20),
          child: BuiLabel(
            text: 'Focus this region and press Z to choose Pivot Point',
            icon: BuiIcons.gizmo,
            align: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
