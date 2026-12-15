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

final List<PlaygroundRoute> viewsRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/views/bui-list-view/material-slots',
    group: 'Views',
    widgetName: 'BuiListView',
    title: 'Filterable, Renameable UIList',
    builder: (BuildContext context) => const _ListViewMaterialDemo(),
  ),
  PlaygroundRoute(
    path: '/views/bui-list-view/compact-readonly',
    group: 'Views',
    widgetName: 'BuiListView',
    title: 'Compact Vertex Group List',
    builder: (BuildContext context) => const _ListViewCompactDemo(),
  ),
  PlaygroundRoute(
    path: '/views/bui-tree-view/scene-outliner',
    group: 'Views',
    widgetName: 'BuiTreeView',
    title: 'Blender Scene Outliner',
    builder: (BuildContext context) => const _TreeViewOutlinerDemo(),
  ),
  PlaygroundRoute(
    path: '/views/bui-tree-view/custom-metrics-and-icons',
    group: 'Views',
    widgetName: 'BuiTreeView',
    title: 'Custom Row Height, Indent & Badges',
    builder: (BuildContext context) => const _TreeViewCustomDemo(),
  ),
  PlaygroundRoute(
    path: '/views/bui-grid-view/asset-browser',
    group: 'Views',
    widgetName: 'BuiGridView',
    title: 'Asset Browser Icon Grid',
    builder: (BuildContext context) => const _GridViewAssetDemo(),
  ),
  PlaygroundRoute(
    path: '/views/bui-grid-view/color-swatches',
    group: 'Views',
    widgetName: 'BuiGridView',
    title: 'Material Swatch Preview Grid',
    builder: (BuildContext context) => const _GridViewSwatchDemo(),
  ),
];

class _ListViewMaterialDemo extends StatefulWidget {
  const _ListViewMaterialDemo();

  @override
  State<_ListViewMaterialDemo> createState() => _ListViewMaterialDemoState();
}

class _ListViewMaterialDemoState extends State<_ListViewMaterialDemo> {
  final List<String> _slots = <String>[
    'Brushed_Steel',
    'Carbon_Fiber',
    'Clear_Acrylic',
    'Emissive_Trim',
    'Rubber_Grip',
    'Anodized_Blue',
  ];
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Selected: ${_slots[_selected]} (double-click or F2 to rename, drag bottom grip to resize)',
      child: BuiListView(
        items: _slots,
        selectedIndex: _selected,
        icons: List<Object>.filled(_slots.length, BuiIcons.materialData),
        trailingLabels: const <String>['3u', '2u', '1u', 'F', '4u', '1u'],
        rows: 5.5,
        onSelected: (int idx) => setState(() => _selected = idx),
        onRename: (int idx, String next) => setState(() => _slots[idx] = next),
      ),
    );
  }
}

class _ListViewCompactDemo extends StatefulWidget {
  const _ListViewCompactDemo();

  @override
  State<_ListViewCompactDemo> createState() => _ListViewCompactDemoState();
}

class _ListViewCompactDemoState extends State<_ListViewCompactDemo> {
  int _selected = 1;
  static const List<String> _groups = <String>[
    'Spine.001',
    'Shoulder.L',
    'Shoulder.R',
    'Hand_IK.L',
    'Hand_IK.R',
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiListView(
        items: _groups,
        selectedIndex: _selected,
        icons: List<Object>.filled(_groups.length, BuiIcons.armatureData),
        rows: 4.5,
        filterable: false,
        sortable: false,
        resizable: false,
        onSelected: (int idx) => setState(() => _selected = idx),
      ),
    );
  }
}

class _TreeViewOutlinerDemo extends StatefulWidget {
  const _TreeViewOutlinerDemo();

  @override
  State<_TreeViewOutlinerDemo> createState() => _TreeViewOutlinerDemoState();
}

class _TreeViewOutlinerDemoState extends State<_TreeViewOutlinerDemo> {
  String? _selectedId = 'cube';
  late List<BuiTreeItem> _roots;

  @override
  void initState() {
    super.initState();
    _roots = const <BuiTreeItem>[
      BuiTreeItem(
        id: 'scene',
        label: 'Scene Collection',
        icon: BuiIcons.outlinerCollection,
        children: <BuiTreeItem>[
          BuiTreeItem(
            id: 'hero',
            label: 'Hero_Assets',
            icon: BuiIcons.outlinerCollection,
            children: <BuiTreeItem>[
              BuiTreeItem(
                id: 'cube',
                label: 'Chassis_Mesh',
                icon: BuiIcons.meshCube,
              ),
              BuiTreeItem(
                id: 'curve',
                label: 'Cable_Spline',
                icon: BuiIcons.curveData,
              ),
            ],
          ),
          BuiTreeItem(
            id: 'cam',
            label: 'Main_Camera',
            icon: BuiIcons.cameraData,
          ),
          BuiTreeItem(
            id: 'sun',
            label: 'Key_Sun',
            icon: BuiIcons.lightSun,
            flags: <String, bool>{'hide': false, 'render': false},
          ),
        ],
      ),
    ];
  }

  List<BuiTreeItem> _updateTree(
    List<BuiTreeItem> nodes,
    String targetId,
    BuiTreeItem Function(BuiTreeItem) transform,
  ) {
    return nodes.map((BuiTreeItem node) {
      final updatedChildren = node.children.isEmpty
          ? node.children
          : _updateTree(node.children, targetId, transform);
      final base = node.copyWith(children: updatedChildren);
      return base.id == targetId ? transform(base) : base;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 480,
      status:
          'Selected: $_selectedId · Drag vertically down the eye/arrow/camera columns to sweep-toggle',
      child: BuiTreeView(
        roots: _roots,
        selectedId: _selectedId,
        rows: 7.5,
        onSelected: (BuiTreeItem item) => setState(() => _selectedId = item.id),
        onExpandedChanged: (BuiTreeItem item, bool expanded, bool recursive) {
          setState(() {
            _roots = _updateTree(
              _roots,
              item.id,
              (BuiTreeItem n) => n.copyWith(expanded: expanded),
            );
          });
        },
        onColumnToggle: (BuiTreeItem item, String key, bool val) {
          setState(() {
            _roots = _updateTree(_roots, item.id, (BuiTreeItem n) {
              final nextFlags = Map<String, bool>.of(n.flags)..[key] = val;
              return n.copyWith(flags: nextFlags);
            });
          });
        },
        onRename: (BuiTreeItem item, String next) {
          setState(() {
            _roots = _updateTree(
              _roots,
              item.id,
              (BuiTreeItem n) => n.copyWith(label: next),
            );
          });
        },
      ),
    );
  }
}

class _TreeViewCustomDemo extends StatefulWidget {
  const _TreeViewCustomDemo();

  @override
  State<_TreeViewCustomDemo> createState() => _TreeViewCustomDemoState();
}

class _TreeViewCustomDemoState extends State<_TreeViewCustomDemo> {
  String? _selected = 'lib';
  static const List<BuiTreeItem> _items = <BuiTreeItem>[
    BuiTreeItem(
      id: 'lib',
      label: 'lib',
      icon: BuiIcons.fileFolder,
      children: <BuiTreeItem>[
        BuiTreeItem(id: 'main', label: 'main.dart', icon: BuiIcons.fileScript),
        BuiTreeItem(
          id: 'theme',
          label: 'theme.dart',
          icon: BuiIcons.fileScript,
        ),
      ],
    ),
    BuiTreeItem(
      id: 'assets',
      label: 'assets',
      icon: BuiIcons.fileFolder,
      children: <BuiTreeItem>[
        BuiTreeItem(id: 'logo', label: 'logo.svg', icon: BuiIcons.fileImage),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiTreeView(
        roots: _items,
        selectedId: _selected,
        columns: const <BuiTreeColumn>[],
        rows: 5.5,
        rowHeight: 24.0,
        indent: 18.0,
        showZebraStripes: false,
        onSelected: (BuiTreeItem item) => setState(() => _selected = item.id),
      ),
    );
  }
}

class _GridViewAssetDemo extends StatefulWidget {
  const _GridViewAssetDemo();

  @override
  State<_GridViewAssetDemo> createState() => _GridViewAssetDemoState();
}

class _GridViewAssetDemoState extends State<_GridViewAssetDemo> {
  int _selected = 0;
  String _activated = 'Double-click or press Enter on any tile';

  static const List<BuiGridItem> _items = <BuiGridItem>[
    BuiGridItem(
      label: 'Cube Rig',
      icon: BuiIcons.meshCube,
      subtitle: '2.4k tris',
    ),
    BuiGridItem(
      label: 'Studio Cam',
      icon: BuiIcons.cameraData,
      subtitle: '50 mm',
    ),
    BuiGridItem(label: 'Key Sun', icon: BuiIcons.lightSun, subtitle: '5500 K'),
    BuiGridItem(
      label: 'Chrome Shader',
      icon: BuiIcons.materialData,
      subtitle: 'PBR',
    ),
    BuiGridItem(
      label: 'Spline Path',
      icon: BuiIcons.curveData,
      subtitle: 'Bezier',
    ),
    BuiGridItem(
      label: 'Geo Scatter',
      icon: BuiIcons.nodeMaterial,
      subtitle: 'Node Group',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 520,
      status: _activated,
      child: BuiGridView(
        items: _items,
        selectedIndex: _selected,
        rows: 2.3,
        tileUnits: 4.5,
        onSelected: (int idx) => setState(() => _selected = idx),
        onActivate: (int idx) => setState(
          () => _activated = 'Activated asset: ${_items[idx].label}',
        ),
      ),
    );
  }
}

class _GridViewSwatchDemo extends StatefulWidget {
  const _GridViewSwatchDemo();

  @override
  State<_GridViewSwatchDemo> createState() => _GridViewSwatchDemoState();
}

class _GridViewSwatchDemoState extends State<_GridViewSwatchDemo> {
  int _selected = 2;
  static const List<BuiGridItem> _swatches = <BuiGridItem>[
    BuiGridItem(label: 'Blender Blue', previewColor: Color(0xFF4772B3)),
    BuiGridItem(label: 'Warm Amber', previewColor: Color(0xFFD69E2E)),
    BuiGridItem(label: 'Emerald', previewColor: Color(0xFF2E8B57)),
    BuiGridItem(label: 'Coral Red', previewColor: Color(0xFFD83B01)),
    BuiGridItem(label: 'Frosted Glass', previewColor: Color(0x8864D2FF)),
    BuiGridItem(label: 'Slate Metal', previewColor: Color(0xFF5A6577)),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 520,
      status: 'Selected palette tile: ${_swatches[_selected].label}',
      child: BuiGridView(
        items: _swatches,
        selectedIndex: _selected,
        rows: 2.2,
        tileUnits: 4.2,
        onSelected: (int idx) => setState(() => _selected = idx),
      ),
    );
  }
}
