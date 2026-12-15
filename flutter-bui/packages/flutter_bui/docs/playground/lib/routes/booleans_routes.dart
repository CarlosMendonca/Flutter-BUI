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

final List<PlaygroundRoute> booleansRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/booleans/bui-checkbox/drag-sweep',
    group: 'Booleans',
    widgetName: 'BuiCheckbox',
    title: 'Drag-Sweep Checkboxes',
    builder: (BuildContext context) => const _CheckboxDragSweepDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-checkbox/tristate',
    group: 'Booleans',
    widgetName: 'BuiCheckbox',
    title: 'Tristate & Mixed State',
    builder: (BuildContext context) => const _CheckboxTristateDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-toggle/embossed-and-icons',
    group: 'Booleans',
    widgetName: 'BuiToggle',
    title: 'Embossed Dual-Icon Toggles',
    builder: (BuildContext context) => const _ToggleEmbossedDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-toggle/flat-outliner',
    group: 'Booleans',
    widgetName: 'BuiToggle',
    title: 'Flat Outliner Sweep Strip',
    builder: (BuildContext context) => const _ToggleFlatDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-decorator/keyframe-column',
    group: 'Booleans',
    widgetName: 'BuiDecorator',
    title: 'Keyframe Sweep Column',
    builder: (BuildContext context) => const _DecoratorColumnDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-decorator/property-rows',
    group: 'Booleans',
    widgetName: 'BuiDecorator',
    title: 'Transform Property Rows',
    builder: (BuildContext context) => const _DecoratorPropertiesDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-radio/render-engine',
    group: 'Booleans',
    widgetName: 'BuiRadio',
    title: 'Radio Option Group',
    builder: (BuildContext context) => const _RadioBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/booleans/bui-radio/disabled-option',
    group: 'Booleans',
    widgetName: 'BuiRadio',
    title: 'Conditional & Disabled Options',
    builder: (BuildContext context) => const _RadioDisabledDemo(),
  ),
];

class _CheckboxDragSweepDemo extends StatefulWidget {
  const _CheckboxDragSweepDemo();

  @override
  State<_CheckboxDragSweepDemo> createState() => _CheckboxDragSweepDemoState();
}

class _CheckboxDragSweepDemoState extends State<_CheckboxDragSweepDemo> {
  final List<bool> _passes = <bool>[true, true, false, false, true];
  static const List<String> _names = <String>[
    'Combined',
    'Z-Depth',
    'Normal',
    'Diffuse Direct',
    'Ambient Occlusion',
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Click and drag vertically across checkboxes to sweep-toggle all',
      child: BuiColumn(
        heading: 'Render Passes',
        children: <Widget>[
          for (var i = 0; i < _names.length; i++)
            BuiCheckbox(
              label: _names[i],
              value: _passes[i],
              onChanged: (bool v) => setState(() => _passes[i] = v),
            ),
        ],
      ),
    );
  }
}

class _CheckboxTristateDemo extends StatefulWidget {
  const _CheckboxTristateDemo();

  @override
  State<_CheckboxTristateDemo> createState() => _CheckboxTristateDemoState();
}

class _CheckboxTristateDemoState extends State<_CheckboxTristateDemo> {
  bool _a = true;
  bool _b = false;

  bool? get _allState {
    if (_a && _b) return true;
    if (!_a && !_b) return false;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiCheckbox.tristate(
            label: 'All Selected Meshes (Tristate)',
            triValue: _allState,
            onChanged: (bool? next) {
              final target = next ?? true;
              setState(() {
                _a = target;
                _b = target;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: BuiColumn(
              children: <Widget>[
                BuiCheckbox(
                  label: 'Hero_Mesh',
                  value: _a,
                  onChanged: (bool v) => setState(() => _a = v),
                ),
                BuiCheckbox(
                  label: 'Backdrop_Plane',
                  value: _b,
                  onChanged: (bool v) => setState(() => _b = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleEmbossedDemo extends StatefulWidget {
  const _ToggleEmbossedDemo();

  @override
  State<_ToggleEmbossedDemo> createState() => _ToggleEmbossedDemoState();
}

class _ToggleEmbossedDemoState extends State<_ToggleEmbossedDemo> {
  bool _snap = true;
  bool _gizmo = true;
  bool _lock = false;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiRow(
        align: true,
        children: <Widget>[
          BuiToggle(
            label: 'Snap',
            icon: BuiIcons.snapOff,
            iconOn: BuiIcons.snapOn,
            value: _snap,
            onChanged: (bool v) => setState(() => _snap = v),
          ),
          BuiToggle(
            label: 'Gizmos',
            icon: BuiIcons.gizmo,
            value: _gizmo,
            onChanged: (bool v) => setState(() => _gizmo = v),
          ),
          BuiToggle(
            label: _lock ? 'Locked' : 'Unlocked',
            icon: BuiIcons.unlocked,
            iconOn: BuiIcons.locked,
            value: _lock,
            onChanged: (bool v) => setState(() => _lock = v),
          ),
        ],
      ),
    );
  }
}

class _ToggleFlatDemo extends StatefulWidget {
  const _ToggleFlatDemo();

  @override
  State<_ToggleFlatDemo> createState() => _ToggleFlatDemoState();
}

class _ToggleFlatDemoState extends State<_ToggleFlatDemo> {
  bool _visible = true;
  bool _pinned = false;
  bool _overlay = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Flat emboss: false toggles sweep smoothly when dragged across',
      child: BuiBox(
        child: BuiRow(
          children: <Widget>[
            const BuiLabel(text: 'Viewport Overlays', icon: BuiIcons.view3d),
            BuiWeighted(
              weight: 0,
              child: BuiToggle(
                icon: BuiIcons.hideOn,
                iconOn: BuiIcons.hideOff,
                emboss: false,
                value: _visible,
                tooltip: 'Visibility',
                onChanged: (bool v) => setState(() => _visible = v),
              ),
            ),
            BuiWeighted(
              weight: 0,
              child: BuiToggle(
                icon: BuiIcons.unpinned,
                iconOn: BuiIcons.pinned,
                emboss: false,
                value: _pinned,
                tooltip: 'Pin Panel',
                onChanged: (bool v) => setState(() => _pinned = v),
              ),
            ),
            BuiWeighted(
              weight: 0,
              child: BuiToggle(
                icon: BuiIcons.overlay,
                emboss: false,
                value: _overlay,
                tooltip: 'Show Overlays',
                onChanged: (bool v) => setState(() => _overlay = v),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecoratorColumnDemo extends StatefulWidget {
  const _DecoratorColumnDemo();

  @override
  State<_DecoratorColumnDemo> createState() => _DecoratorColumnDemoState();
}

class _DecoratorColumnDemoState extends State<_DecoratorColumnDemo> {
  final List<bool> _keyed = <bool>[true, false, true, false];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Drag vertically across the dots/diamonds to keyframe in 1 swipe',
      child: BuiColumn(
        children: <Widget>[
          for (var i = 0; i < _keyed.length; i++)
            BuiRow(
              children: <Widget>[
                BuiLabel(text: 'Channel ${i + 1}'),
                BuiDecorator(
                  value: _keyed[i],
                  tooltip: 'Toggle Keyframe',
                  onChanged: (bool v) => setState(() => _keyed[i] = v),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DecoratorPropertiesDemo extends StatefulWidget {
  const _DecoratorPropertiesDemo();

  @override
  State<_DecoratorPropertiesDemo> createState() =>
      _DecoratorPropertiesDemoState();
}

class _DecoratorPropertiesDemoState extends State<_DecoratorPropertiesDemo> {
  double _rough = 0.4;
  double _metal = 0.0;
  bool _keyRough = true;
  bool _keyMetal = false;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiNumberSlider(
                label: 'Roughness',
                value: _rough,
                onChanged: (double v) => setState(() => _rough = v),
              ),
              BuiDecorator(
                value: _keyRough,
                onChanged: (bool v) => setState(() => _keyRough = v),
              ),
            ],
          ),
          BuiRow(
            children: <Widget>[
              BuiNumberSlider(
                label: 'Metallic',
                value: _metal,
                onChanged: (double v) => setState(() => _metal = v),
              ),
              BuiDecorator(
                value: _keyMetal,
                onChanged: (bool v) => setState(() => _keyMetal = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadioBasicDemo extends StatefulWidget {
  const _RadioBasicDemo();

  @override
  State<_RadioBasicDemo> createState() => _RadioBasicDemoState();
}

class _RadioBasicDemoState extends State<_RadioBasicDemo> {
  String _engine = 'cycles';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Active render engine: $_engine',
      child: BuiColumn(
        heading: 'Render Engine',
        children: <Widget>[
          BuiRadio<String>(
            label: 'Cycles (Path Tracing)',
            value: 'cycles',
            groupValue: _engine,
            onChanged: (String v) => setState(() => _engine = v),
          ),
          BuiRadio<String>(
            label: 'EEVEE Next (Real-Time)',
            value: 'eevee',
            groupValue: _engine,
            onChanged: (String v) => setState(() => _engine = v),
          ),
          BuiRadio<String>(
            label: 'Workbench (Viewport)',
            value: 'workbench',
            groupValue: _engine,
            onChanged: (String v) => setState(() => _engine = v),
          ),
        ],
      ),
    );
  }
}

class _RadioDisabledDemo extends StatefulWidget {
  const _RadioDisabledDemo();

  @override
  State<_RadioDisabledDemo> createState() => _RadioDisabledDemoState();
}

class _RadioDisabledDemoState extends State<_RadioDisabledDemo> {
  int _device = 0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        heading: 'Compute Device',
        children: <Widget>[
          BuiRadio<int>(
            label: 'CPU',
            value: 0,
            groupValue: _device,
            onChanged: (int v) => setState(() => _device = v),
          ),
          BuiRadio<int>(
            label: 'GPU Compute',
            value: 1,
            groupValue: _device,
            onChanged: (int v) => setState(() => _device = v),
          ),
          BuiRadio<int>(
            label: 'Cluster Farm (Offline)',
            value: 2,
            groupValue: _device,
            enabled: false,
            onChanged: (int v) => setState(() => _device = v),
          ),
        ],
      ),
    );
  }
}
