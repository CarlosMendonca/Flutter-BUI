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

final List<PlaygroundRoute> choicesRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/choices/bui-dropdown/basic',
    group: 'Choices',
    widgetName: 'BuiDropdown',
    title: 'Type-to-Search Dropdown',
    builder: (BuildContext context) => const _DropdownBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/choices/bui-dropdown/with-icons',
    group: 'Choices',
    widgetName: 'BuiDropdown',
    title: 'Icon-Annotated Dropdown',
    builder: (BuildContext context) => const _DropdownIconsDemo(),
  ),
  PlaygroundRoute(
    path: '/choices/bui-dropdown/icon-only',
    group: 'Choices',
    widgetName: 'BuiDropdown',
    title: 'Compact Icon-Only Header Picker',
    builder: (BuildContext context) => const _DropdownIconOnlyDemo(),
  ),
  PlaygroundRoute(
    path: '/choices/bui-enum-row/horizontal-single',
    group: 'Choices',
    widgetName: 'BuiEnumRow',
    title: 'Horizontal Segmented Selector',
    builder: (BuildContext context) => const _EnumRowSingleDemo(),
  ),
  PlaygroundRoute(
    path: '/choices/bui-enum-row/multi-select-icons',
    group: 'Choices',
    widgetName: 'BuiEnumRow',
    title: 'Multi-Select & Icon-Only Strip',
    builder: (BuildContext context) => const _EnumRowMultiDemo(),
  ),
  PlaygroundRoute(
    path: '/choices/bui-enum-row/vertical-stack',
    group: 'Choices',
    widgetName: 'BuiEnumRow',
    title: 'Vertical Stitched Enum Stack',
    builder: (BuildContext context) => const _EnumRowVerticalDemo(),
  ),
];

class _DropdownBasicDemo extends StatefulWidget {
  const _DropdownBasicDemo();

  @override
  State<_DropdownBasicDemo> createState() => _DropdownBasicDemoState();
}

class _DropdownBasicDemoState extends State<_DropdownBasicDemo> {
  int _mode = 0;
  static const List<String> _modes = <String>[
    'AgX',
    'Filmic',
    'Filmic Log',
    'Standard',
    'Khronos PBR Neutral',
    'Raw',
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Selected: ${_modes[_mode]} (open & type to fuzzy-filter, or Ctrl+Wheel)',
      child: BuiDropdown(
        label: 'View Transform',
        items: _modes,
        value: _mode,
        defaultValue: 0,
        onChanged: (int idx) => setState(() => _mode = idx),
      ),
    );
  }
}

class _DropdownIconsDemo extends StatefulWidget {
  const _DropdownIconsDemo();

  @override
  State<_DropdownIconsDemo> createState() => _DropdownIconsDemoState();
}

class _DropdownIconsDemoState extends State<_DropdownIconsDemo> {
  int _shading = 1;
  static const List<String> _items = <String>[
    'Wireframe',
    'Solid',
    'Material Preview',
    'Rendered',
  ];
  static const List<Object> _icons = <Object>[
    BuiIcons.shadingWire,
    BuiIcons.shadingSolid,
    BuiIcons.shadingTexture,
    BuiIcons.shadingRendered,
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiDropdown(
        label: 'Viewport Shading',
        items: _items,
        icons: _icons,
        value: _shading,
        onChanged: (int idx) => setState(() => _shading = idx),
      ),
    );
  }
}

class _DropdownIconOnlyDemo extends StatefulWidget {
  const _DropdownIconOnlyDemo();

  @override
  State<_DropdownIconOnlyDemo> createState() => _DropdownIconOnlyDemoState();
}

class _DropdownIconOnlyDemoState extends State<_DropdownIconOnlyDemo> {
  int _selected = 0;
  static const List<String> _items = <String>[
    '3D Viewport',
    'Shader Editor',
    'Outliner',
    'Spreadsheet',
  ];
  static const List<Object> _icons = <Object>[
    BuiIcons.view3d,
    BuiIcons.nodeMaterial,
    BuiIcons.outlinerCollection,
    BuiIcons.spreadsheet,
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Active editor icon: ${_items[_selected]}',
      child: BuiAreaHeader(
        children: <Widget>[
          BuiDropdown(
            items: _items,
            icons: _icons,
            iconOnly: true,
            value: _selected,
            tooltip: 'Switch Editor',
            onChanged: (int idx) => setState(() => _selected = idx),
          ),
          BuiLabel(text: _items[_selected], bold: true),
        ],
      ),
    );
  }
}

class _EnumRowSingleDemo extends StatefulWidget {
  const _EnumRowSingleDemo();

  @override
  State<_EnumRowSingleDemo> createState() => _EnumRowSingleDemoState();
}

class _EnumRowSingleDemoState extends State<_EnumRowSingleDemo> {
  int _space = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiEnumRow(
        label: 'Transform Orientation',
        items: const <String>['Global', 'Local', 'Normal', 'Gimbal'],
        value: _space,
        onChanged: (int idx) => setState(() => _space = idx),
      ),
    );
  }
}

class _EnumRowMultiDemo extends StatefulWidget {
  const _EnumRowMultiDemo();

  @override
  State<_EnumRowMultiDemo> createState() => _EnumRowMultiDemoState();
}

class _EnumRowMultiDemoState extends State<_EnumRowMultiDemo> {
  Set<int> _axes = <int>{0, 2};
  int _shadingIdx = 1;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiEnumRow(
            label: 'Mirror Axes',
            items: const <String>['X', 'Y', 'Z'],
            multiSelect: true,
            selectedValues: _axes,
            onMultiChanged: (Set<int> next) => setState(() => _axes = next),
          ),
          BuiEnumRow(
            label: 'Shading',
            items: const <String>['Wire', 'Solid', 'Material', 'Rendered'],
            icons: const <Object>[
              BuiIcons.shadingWire,
              BuiIcons.shadingSolid,
              BuiIcons.shadingTexture,
              BuiIcons.shadingRendered,
            ],
            iconOnly: true,
            value: _shadingIdx,
            onChanged: (int v) => setState(() => _shadingIdx = v),
          ),
        ],
      ),
    );
  }
}

class _EnumRowVerticalDemo extends StatefulWidget {
  const _EnumRowVerticalDemo();

  @override
  State<_EnumRowVerticalDemo> createState() => _EnumRowVerticalDemoState();
}

class _EnumRowVerticalDemoState extends State<_EnumRowVerticalDemo> {
  int _type = 1;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 300,
      child: BuiEnumRow(
        label: 'Light Type',
        items: const <String>['Point', 'Sun', 'Spot', 'Area'],
        vertical: true,
        value: _type,
        onChanged: (int v) => setState(() => _type = v),
      ),
    );
  }
}
