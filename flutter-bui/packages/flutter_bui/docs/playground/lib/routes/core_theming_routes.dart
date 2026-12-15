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

final List<PlaygroundRoute> coreThemingRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/core-and-theming/bui-app/basic',
    group: 'Core & Theming',
    widgetName: 'BuiApp',
    title: 'Minimal BuiApp Shell',
    builder: (BuildContext context) => const _BuiAppBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-app/scaled-and-accessible',
    group: 'Core & Theming',
    widgetName: 'BuiApp',
    title: 'UI Scale & Accessible Focus',
    builder: (BuildContext context) => const _BuiAppScaledDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-scope/nested-theme',
    group: 'Core & Theming',
    widgetName: 'BuiScope',
    title: 'Nested Theme Override',
    builder: (BuildContext context) => const _BuiScopeNestedThemeDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-scope/ui-scale',
    group: 'Core & Theming',
    widgetName: 'BuiScope',
    title: 'Dynamic UI Scale Scope',
    builder: (BuildContext context) => const _BuiScopeScaleDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-icon/catalog',
    group: 'Core & Theming',
    widgetName: 'BuiIcon',
    title: 'Typed & String Icon Lookup',
    builder: (BuildContext context) => const _BuiIconCatalogDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-icon/sizing-and-tint',
    group: 'Core & Theming',
    widgetName: 'BuiIcon',
    title: 'Sizing, Tint & Opacity',
    builder: (BuildContext context) => const _BuiIconSizingDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-stitch-scope/horizontal',
    group: 'Core & Theming',
    widgetName: 'BuiStitchScope',
    title: 'Horizontal Corner Stitching',
    builder: (BuildContext context) => const _BuiStitchHorizontalDemo(),
  ),
  PlaygroundRoute(
    path: '/core-and-theming/bui-stitch-scope/vertical',
    group: 'Core & Theming',
    widgetName: 'BuiStitchScope',
    title: 'Vertical Emboss Suppression',
    builder: (BuildContext context) => const _BuiStitchVerticalDemo(),
  ),
];

class _BuiAppBasicDemo extends StatefulWidget {
  const _BuiAppBasicDemo();

  @override
  State<_BuiAppBasicDemo> createState() => _BuiAppBasicDemoState();
}

class _BuiAppBasicDemoState extends State<_BuiAppBasicDemo> {
  double _roughness = 0.35;
  bool _denoise = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'BuiApp provides WidgetsApp + BuiScope + undo stack + hover shortcuts',
      child: BuiPanel(
        title: 'Surface',
        icon: BuiIcons.materialData,
        children: <Widget>[
          BuiNumberSlider(
            label: 'Roughness',
            value: _roughness,
            min: 0.0,
            max: 1.0,
            onChanged: (double v) => setState(() => _roughness = v),
          ),
          BuiCheckbox(
            label: 'Viewport Denoising',
            value: _denoise,
            onChanged: (bool v) => setState(() => _denoise = v),
          ),
        ],
      ),
    );
  }
}

class _BuiAppScaledDemo extends StatefulWidget {
  const _BuiAppScaledDemo();

  @override
  State<_BuiAppScaledDemo> createState() => _BuiAppScaledDemoState();
}

class _BuiAppScaledDemoState extends State<_BuiAppScaledDemo> {
  double _scale = 1.15;
  bool _fullAccessible = true;
  double _samples = 128;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Scale',
            value: _scale,
            min: 0.85,
            max: 1.4,
            precision: 2,
            onChanged: (double v) => setState(() => _scale = v),
          ),
          BuiCheckbox(
            label: 'BuiFocusMode.fullAccessible (Tab focus rings)',
            value: _fullAccessible,
            onChanged: (bool v) => setState(() => _fullAccessible = v),
          ),
          const BuiSeparator(line: true),
          BuiScope(
            theme: BuiScope.themeOf(context),
            scale: _scale,
            focusMode: _fullAccessible
                ? BuiFocusMode.fullAccessible
                : BuiFocusMode.blenderClassic,
            child: BuiBox(
              children: <Widget>[
                BuiNumberField(
                  label: 'Render Samples',
                  value: _samples,
                  min: 1,
                  max: 4096,
                  isInt: true,
                  onChanged: (double v) => setState(() => _samples = v),
                ),
                BuiButton(
                  text: 'Render Image',
                  icon: BuiIcons.renderStill,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiScopeNestedThemeDemo extends StatefulWidget {
  const _BuiScopeNestedThemeDemo();

  @override
  State<_BuiScopeNestedThemeDemo> createState() =>
      _BuiScopeNestedThemeDemoState();
}

class _BuiScopeNestedThemeDemoState extends State<_BuiScopeNestedThemeDemo> {
  double _leftVal = 0.4;
  double _rightVal = 0.7;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 540,
      child: BuiRow(
        spacing: 12,
        children: <Widget>[
          BuiScope(
            theme: BuiThemeData.dark(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BuiThemeData.dark().regionBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: BuiColumn(
                heading: 'Dark Subtree',
                children: <Widget>[
                  BuiNumberSlider(
                    label: 'Exposure',
                    value: _leftVal,
                    onChanged: (double v) => setState(() => _leftVal = v),
                  ),
                  BuiButton(
                    text: 'Apply Dark',
                    icon: BuiIcons.world,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
          BuiScope(
            theme: BuiThemeData.light(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BuiThemeData.light().regionBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: BuiColumn(
                heading: 'Light Subtree',
                children: <Widget>[
                  BuiNumberSlider(
                    label: 'Exposure',
                    value: _rightVal,
                    onChanged: (double v) => setState(() => _rightVal = v),
                  ),
                  BuiButton(
                    text: 'Apply Light',
                    icon: BuiIcons.lightSun,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiScopeScaleDemo extends StatefulWidget {
  const _BuiScopeScaleDemo();

  @override
  State<_BuiScopeScaleDemo> createState() => _BuiScopeScaleDemoState();
}

class _BuiScopeScaleDemoState extends State<_BuiScopeScaleDemo> {
  int _preset = 1;
  static const List<double> _scales = <double>[0.9, 1.0, 1.25];

  @override
  Widget build(BuildContext context) {
    final activeScale = _scales[_preset];
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiEnumRow(
            label: 'Density',
            items: const <String>['0.9x Compact', '1.0x Studio', '1.25x Touch'],
            value: _preset,
            onChanged: (int idx) => setState(() => _preset = idx),
          ),
          const BuiSeparator(),
          BuiScope(
            theme: BuiScope.themeOf(context),
            scale: activeScale,
            child: BuiBox(
              children: <Widget>[
                BuiLabel(
                  text: 'Unit height: ${(20 * activeScale).round()} px',
                  icon: BuiIcons.settings,
                ),
                BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      text: 'Add',
                      icon: BuiIcons.add,
                      onPressed: () {},
                    ),
                    BuiButton(
                      text: 'Duplicate',
                      icon: BuiIcons.duplicate,
                      onPressed: () {},
                    ),
                    BuiButton(
                      text: 'Delete',
                      icon: BuiIcons.trash,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiIconCatalogDemo extends StatelessWidget {
  const _BuiIconCatalogDemo();

  static const List<(String, Object)> _samples = <(String, Object)>[
    ('meshCube', BuiIcons.meshCube),
    ('sceneData', BuiIcons.sceneData),
    ('materialData', BuiIcons.materialData),
    ('cameraData', BuiIcons.cameraData),
    ('lightSun', BuiIcons.lightSun),
    ('modifier', BuiIcons.modifier),
    ('outlinerCollection', BuiIcons.outlinerCollection),
    ('fileFolder', BuiIcons.fileFolder),
    ('nodeMaterial', BuiIcons.nodeMaterial),
    ("'RENDER_STILL'", 'RENDER_STILL'),
    ("'EYEDROPPER'", 'EYEDROPPER'),
    ("'PREFERENCES'", 'PREFERENCES'),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 520,
      child: BuiGrid(
        columns: 4,
        children: <Widget>[
          for (final item in _samples)
            BuiBox(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BuiIcon(item.$2, size: 20),
                  const SizedBox(height: 6),
                  BuiLabel(text: item.$1, align: TextAlign.center, dim: true),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BuiIconSizingDemo extends StatefulWidget {
  const _BuiIconSizingDemo();

  @override
  State<_BuiIconSizingDemo> createState() => _BuiIconSizingDemoState();
}

class _BuiIconSizingDemoState extends State<_BuiIconSizingDemo> {
  double _size = 24.0;
  double _opacity = 1.0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Size',
            value: _size,
            min: 12,
            max: 48,
            precision: 0,
            suffix: ' px',
            onChanged: (double v) => setState(() => _size = v),
          ),
          BuiNumberSlider(
            label: 'Opacity',
            value: _opacity,
            min: 0.1,
            max: 1.0,
            onChanged: (double v) => setState(() => _opacity = v),
          ),
          const BuiSeparator(),
          BuiBox(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                BuiIcon(BuiIcons.meshCube, size: _size, opacity: _opacity),
                BuiIcon(
                  BuiIcons.lightSun,
                  size: _size,
                  color: const Color(0xFFF2C94C),
                  opacity: _opacity,
                ),
                BuiIcon(
                  BuiIcons.materialData,
                  size: _size,
                  color: const Color(0xFFEB7582),
                  opacity: _opacity,
                ),
                BuiIcon(
                  BuiIcons.cameraData,
                  size: _size,
                  color: const Color(0xFF5E8FD6),
                  opacity: _opacity,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiStitchHorizontalDemo extends StatelessWidget {
  const _BuiStitchHorizontalDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: Row(
        children: <Widget>[
          Expanded(
            child: BuiStitchScope(
              corners: BuiCorners.left,
              child: BuiButton(text: 'Left Cap', onPressed: () {}),
            ),
          ),
          Expanded(
            child: BuiStitchScope(
              corners: BuiCorners.none,
              child: BuiButton(text: 'Middle', onPressed: () {}),
            ),
          ),
          Expanded(
            child: BuiStitchScope(
              corners: BuiCorners.right,
              child: BuiButton(text: 'Right Cap', onPressed: () {}),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuiStitchVerticalDemo extends StatefulWidget {
  const _BuiStitchVerticalDemo();

  @override
  State<_BuiStitchVerticalDemo> createState() => _BuiStitchVerticalDemoState();
}

class _BuiStitchVerticalDemoState extends State<_BuiStitchVerticalDemo> {
  double _x = 0.0;
  double _y = 1.25;
  double _z = 2.5;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BuiStitchScope(
            corners: BuiCorners.top,
            suppressBottomEmboss: true,
            child: BuiNumberField(
              label: 'X',
              value: _x,
              onChanged: (double v) => setState(() => _x = v),
            ),
          ),
          BuiStitchScope(
            corners: BuiCorners.none,
            suppressBottomEmboss: true,
            child: BuiNumberField(
              label: 'Y',
              value: _y,
              onChanged: (double v) => setState(() => _y = v),
            ),
          ),
          BuiStitchScope(
            corners: BuiCorners.bottom,
            child: BuiNumberField(
              label: 'Z',
              value: _z,
              onChanged: (double v) => setState(() => _z = v),
            ),
          ),
        ],
      ),
    );
  }
}
