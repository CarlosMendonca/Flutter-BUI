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

final List<PlaygroundRoute> layoutBasicRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/layout/bui-column/basic',
    group: 'Layout',
    widgetName: 'BuiColumn',
    title: 'Standard Spaced Column',
    builder: (BuildContext context) => const _ColumnBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-column/aligned-heading',
    group: 'Layout',
    widgetName: 'BuiColumn',
    title: 'Aligned Corner-Stitched Column',
    builder: (BuildContext context) => const _ColumnAlignedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-row/basic',
    group: 'Layout',
    widgetName: 'BuiRow',
    title: 'Equal-Weight Horizontal Row',
    builder: (BuildContext context) => const _RowBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-row/aligned-stitched',
    group: 'Layout',
    widgetName: 'BuiRow',
    title: 'Stitched Aligned Strip',
    builder: (BuildContext context) => const _RowAlignedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-row/weighted-controls',
    group: 'Layout',
    widgetName: 'BuiRow',
    title: 'Mixed Intrinsic & Flex Weights',
    builder: (BuildContext context) => const _RowWeightedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-split/property-split',
    group: 'Layout',
    widgetName: 'BuiSplit',
    title: '40/60 Property Label Split',
    builder: (BuildContext context) => const _SplitPropertyDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-split/aligned-factor',
    group: 'Layout',
    widgetName: 'BuiSplit',
    title: 'Custom Factor & Aligned Split',
    builder: (BuildContext context) => const _SplitAlignedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-grid/standard',
    group: 'Layout',
    widgetName: 'BuiGrid',
    title: 'Multi-Column Control Grid',
    builder: (BuildContext context) => const _GridStandardDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-grid/stitched-matrix',
    group: 'Layout',
    widgetName: 'BuiGrid',
    title: '2D Corner-Stitched Matrix',
    builder: (BuildContext context) => const _GridStitchedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-box/recessed-group',
    group: 'Layout',
    widgetName: 'BuiBox',
    title: 'Recessed Modifier Box',
    builder: (BuildContext context) => const _BoxRecessedDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-box/custom-background',
    group: 'Layout',
    widgetName: 'BuiBox',
    title: 'Custom Tint & Aligned Children',
    builder: (BuildContext context) => const _BoxCustomDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-panel/collapsible',
    group: 'Layout',
    widgetName: 'BuiPanel',
    title: 'Collapsible Region Panel',
    builder: (BuildContext context) => const _PanelCollapsibleDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-panel/header-widgets-and-subpanel',
    group: 'Layout',
    widgetName: 'BuiPanel',
    title: 'Header Checkbox & Nested Sub-Panel',
    builder: (BuildContext context) => const _PanelSubPanelDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-panel-group/solo-and-reorder',
    group: 'Layout',
    widgetName: 'BuiPanelGroup',
    title: 'Drag-Reorder & Ctrl+Click Solo',
    builder: (BuildContext context) => const _PanelGroupReorderDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-panel-group/compact-stack',
    group: 'Layout',
    widgetName: 'BuiPanelGroup',
    title: 'Compact Properties Stack',
    builder: (BuildContext context) => const _PanelGroupCompactDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-scroll-view/vertical-view2d',
    group: 'Layout',
    widgetName: 'BuiScrollView',
    title: 'Vertical View2D Proximity Scrollbar',
    builder: (BuildContext context) => const _ScrollViewVerticalDemo(),
  ),
  PlaygroundRoute(
    path: '/layout/bui-scroll-view/horizontal-strip',
    group: 'Layout',
    widgetName: 'BuiScrollView',
    title: 'Horizontal Scroll Strip',
    builder: (BuildContext context) => const _ScrollViewHorizontalDemo(),
  ),
];

class _ColumnBasicDemo extends StatefulWidget {
  const _ColumnBasicDemo();

  @override
  State<_ColumnBasicDemo> createState() => _ColumnBasicDemoState();
}

class _ColumnBasicDemoState extends State<_ColumnBasicDemo> {
  double _fov = 50.0;
  bool _dof = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        heading: 'Camera Lens',
        children: <Widget>[
          BuiNumberField(
            label: 'Focal Length',
            value: _fov,
            suffix: ' mm',
            onChanged: (double v) => setState(() => _fov = v),
          ),
          BuiCheckbox(
            label: 'Depth of Field',
            value: _dof,
            onChanged: (bool v) => setState(() => _dof = v),
          ),
          BuiButton(
            text: 'Frame Camera Bounds',
            icon: BuiIcons.cameraData,
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _ColumnAlignedDemo extends StatefulWidget {
  const _ColumnAlignedDemo();

  @override
  State<_ColumnAlignedDemo> createState() => _ColumnAlignedDemoState();
}

class _ColumnAlignedDemoState extends State<_ColumnAlignedDemo> {
  double _x = 0.0;
  double _y = 1.5;
  double _z = 3.0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      child: BuiColumn(
        heading: 'Dimensions (align: true)',
        align: true,
        children: <Widget>[
          BuiNumberField(
            label: 'X',
            value: _x,
            suffix: ' m',
            onChanged: (double v) => setState(() => _x = v),
          ),
          BuiNumberField(
            label: 'Y',
            value: _y,
            suffix: ' m',
            onChanged: (double v) => setState(() => _y = v),
          ),
          BuiNumberField(
            label: 'Z',
            value: _z,
            suffix: ' m',
            onChanged: (double v) => setState(() => _z = v),
          ),
        ],
      ),
    );
  }
}

class _RowBasicDemo extends StatelessWidget {
  const _RowBasicDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        children: <Widget>[
          BuiButton(text: 'Apply', icon: BuiIcons.checkmark, onPressed: () {}),
          BuiButton(
            text: 'Duplicate',
            icon: BuiIcons.duplicate,
            onPressed: () {},
          ),
          BuiButton(text: 'Delete', icon: BuiIcons.trash, onPressed: () {}),
        ],
      ),
    );
  }
}

class _RowAlignedDemo extends StatefulWidget {
  const _RowAlignedDemo();

  @override
  State<_RowAlignedDemo> createState() => _RowAlignedDemoState();
}

class _RowAlignedDemoState extends State<_RowAlignedDemo> {
  bool _x = true;
  bool _y = false;
  bool _z = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        align: true,
        children: <Widget>[
          BuiToggle(
            label: 'Lock X',
            value: _x,
            onChanged: (bool v) => setState(() => _x = v),
          ),
          BuiToggle(
            label: 'Lock Y',
            value: _y,
            onChanged: (bool v) => setState(() => _y = v),
          ),
          BuiToggle(
            label: 'Lock Z',
            value: _z,
            onChanged: (bool v) => setState(() => _z = v),
          ),
        ],
      ),
    );
  }
}

class _RowWeightedDemo extends StatefulWidget {
  const _RowWeightedDemo();

  @override
  State<_RowWeightedDemo> createState() => _RowWeightedDemoState();
}

class _RowWeightedDemoState extends State<_RowWeightedDemo> {
  double _rough = 0.35;
  bool _keyed = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Roughness',
            value: _rough,
            onChanged: (double v) => setState(() => _rough = v),
          ),
          BuiIconButton(
            icon: BuiIcons.fileRefresh,
            tooltip: 'Reset',
            onPressed: () => setState(() => _rough = 0.5),
          ),
          BuiDecorator(
            value: _keyed,
            onChanged: (bool v) => setState(() => _keyed = v),
          ),
        ],
      ),
    );
  }
}

class _SplitPropertyDemo extends StatefulWidget {
  const _SplitPropertyDemo();

  @override
  State<_SplitPropertyDemo> createState() => _SplitPropertyDemoState();
}

class _SplitPropertyDemoState extends State<_SplitPropertyDemo> {
  int _engine = 0;
  double _samples = 128;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiSplit(
            left: const BuiLabel(text: 'Render Engine', align: TextAlign.right),
            right: BuiDropdown(
              items: const <String>['Cycles', 'EEVEE Next', 'Workbench'],
              value: _engine,
              onChanged: (int idx) => setState(() => _engine = idx),
            ),
          ),
          BuiSplit(
            left: const BuiLabel(text: 'Max Samples', align: TextAlign.right),
            right: BuiNumberField(
              value: _samples,
              min: 1,
              max: 4096,
              isInt: true,
              onChanged: (double v) => setState(() => _samples = v),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitAlignedDemo extends StatefulWidget {
  const _SplitAlignedDemo();

  @override
  State<_SplitAlignedDemo> createState() => _SplitAlignedDemoState();
}

class _SplitAlignedDemoState extends State<_SplitAlignedDemo> {
  double _ratio = 0.35;
  double _value = 1.0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Split Factor',
            value: _ratio,
            min: 0.2,
            max: 0.7,
            onChanged: (double v) => setState(() => _ratio = v),
          ),
          BuiSplit(
            factor: _ratio,
            align: true,
            left: BuiButton(text: 'Scale', onPressed: () {}),
            right: BuiNumberField(
              value: _value,
              onChanged: (double v) => setState(() => _value = v),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridStandardDemo extends StatelessWidget {
  const _GridStandardDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiGrid(
        columns: 3,
        children: <Widget>[
          for (final label in const <String>[
            'Cube',
            'Sphere',
            'Cylinder',
            'Cone',
            'Torus',
            'Plane',
          ])
            BuiButton(text: label, icon: BuiIcons.meshCube, onPressed: () {}),
        ],
      ),
    );
  }
}

class _GridStitchedDemo extends StatefulWidget {
  const _GridStitchedDemo();

  @override
  State<_GridStitchedDemo> createState() => _GridStitchedDemoState();
}

class _GridStitchedDemoState extends State<_GridStitchedDemo> {
  final List<double> _m = <double>[1, 0, 0, 0, 1, 0, 0, 0, 1];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 340,
      child: BuiGrid(
        columns: 3,
        align: true,
        children: <Widget>[
          for (var i = 0; i < 9; i++)
            BuiNumberField(
              value: _m[i],
              precision: 2,
              onChanged: (double v) => setState(() => _m[i] = v),
            ),
        ],
      ),
    );
  }
}

class _BoxRecessedDemo extends StatefulWidget {
  const _BoxRecessedDemo();

  @override
  State<_BoxRecessedDemo> createState() => _BoxRecessedDemoState();
}

class _BoxRecessedDemoState extends State<_BoxRecessedDemo> {
  double _levels = 2;
  bool _optimal = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiBox(
        children: <Widget>[
          const BuiLabel(
            text: 'Subdivision Surface',
            icon: BuiIcons.modifier,
            bold: true,
          ),
          BuiNumberField(
            label: 'Levels Viewport',
            value: _levels,
            min: 0,
            max: 6,
            isInt: true,
            onChanged: (double v) => setState(() => _levels = v),
          ),
          BuiCheckbox(
            label: 'Optimal Display',
            value: _optimal,
            onChanged: (bool v) => setState(() => _optimal = v),
          ),
        ],
      ),
    );
  }
}

class _BoxCustomDemo extends StatelessWidget {
  const _BoxCustomDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiBox(
        align: true,
        backgroundColor: const Color(0x224772B3),
        padding: const EdgeInsets.all(10),
        children: <Widget>[
          BuiButton(text: 'Import glTF 2.0', onPressed: () {}),
          BuiButton(text: 'Export glTF 2.0', onPressed: () {}),
        ],
      ),
    );
  }
}

class _PanelCollapsibleDemo extends StatefulWidget {
  const _PanelCollapsibleDemo();

  @override
  State<_PanelCollapsibleDemo> createState() => _PanelCollapsibleDemoState();
}

class _PanelCollapsibleDemoState extends State<_PanelCollapsibleDemo> {
  double _metallic = 0.8;
  double _roughness = 0.25;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiPanel(
        title: 'Principled BSDF',
        icon: BuiIcons.materialData,
        children: <Widget>[
          BuiNumberSlider(
            label: 'Metallic',
            value: _metallic,
            onChanged: (double v) => setState(() => _metallic = v),
          ),
          BuiNumberSlider(
            label: 'Roughness',
            value: _roughness,
            onChanged: (double v) => setState(() => _roughness = v),
          ),
        ],
      ),
    );
  }
}

class _PanelSubPanelDemo extends StatefulWidget {
  const _PanelSubPanelDemo();

  @override
  State<_PanelSubPanelDemo> createState() => _PanelSubPanelDemoState();
}

class _PanelSubPanelDemoState extends State<_PanelSubPanelDemo> {
  bool _denoise = true;
  double _samples = 128;
  double _threshold = 0.01;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiPanel(
        title: 'Sampling',
        icon: BuiIcons.sceneData,
        headerWidgets: <Widget>[
          BuiCheckbox(
            value: _denoise,
            tooltip: 'Enable Denoising',
            onChanged: (bool v) => setState(() => _denoise = v),
          ),
        ],
        children: <Widget>[
          BuiNumberField(
            label: 'Max Samples',
            value: _samples,
            min: 1,
            max: 4096,
            isInt: true,
            onChanged: (double v) => setState(() => _samples = v),
          ),
          BuiPanel(
            title: 'Adaptive Sampling',
            isSubPanel: true,
            children: <Widget>[
              BuiNumberSlider(
                label: 'Noise Threshold',
                value: _threshold,
                min: 0.001,
                max: 0.2,
                onChanged: (double v) => setState(() => _threshold = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelGroupReorderDemo extends StatefulWidget {
  const _PanelGroupReorderDemo();

  @override
  State<_PanelGroupReorderDemo> createState() => _PanelGroupReorderDemoState();
}

class _PanelGroupReorderDemoState extends State<_PanelGroupReorderDemo> {
  final List<String> _order = <String>['Transform', 'Relations', 'Viewport'];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Drag right-hand grip dots to reorder · Ctrl+Click header to solo',
      child: BuiPanelGroup(
        onReorder: (int oldIndex, int newIndex) {
          setState(() {
            final item = _order.removeAt(oldIndex);
            _order.insert(newIndex, item);
          });
        },
        children: <Widget>[
          for (final title in _order)
            BuiPanel(
              key: ValueKey<String>(title),
              title: title,
              children: <Widget>[
                BuiLabel(text: '$title panel properties', dim: true),
              ],
            ),
        ],
      ),
    );
  }
}

class _PanelGroupCompactDemo extends StatelessWidget {
  const _PanelGroupCompactDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiPanelGroup(
        spacing: 2,
        children: <Widget>[
          BuiPanel(
            title: 'Output Format',
            children: <Widget>[BuiLabel(text: 'OpenEXR MultiLayer (16-bit)')],
          ),
          BuiPanel(
            title: 'Color Management',
            defaultCollapsed: true,
            children: <Widget>[BuiLabel(text: 'View Transform: AgX')],
          ),
          BuiPanel(
            title: 'Metadata Stamp',
            defaultCollapsed: true,
            children: <Widget>[BuiLabel(text: 'Burn Frame + Timecode')],
          ),
        ],
      ),
    );
  }
}

class _ScrollViewVerticalDemo extends StatelessWidget {
  const _ScrollViewVerticalDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Move pointer near right edge to watch View2D pill expand (5 -> 9px)',
      child: BuiBox(
        padding: EdgeInsets.zero,
        child: BuiScrollView(
          height: 170,
          padding: const EdgeInsets.all(8),
          child: BuiColumn(
            children: <Widget>[
              for (var i = 1; i <= 18; i++)
                BuiLabel(
                  text: 'Scene Layer #$i — View2D Scrollable Item',
                  icon: BuiIcons.outlinerCollection,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScrollViewHorizontalDemo extends StatelessWidget {
  const _ScrollViewHorizontalDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiBox(
        padding: EdgeInsets.zero,
        child: BuiScrollView(
          horizontal: true,
          height: 54,
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 1; i <= 12; i++) ...<Widget>[
                BuiButton(text: 'Preset $i', onPressed: () {}),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
