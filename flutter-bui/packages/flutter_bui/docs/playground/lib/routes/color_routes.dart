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

final List<PlaygroundRoute> colorRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/color/bui-color-swatch/basic-and-alpha',
    group: 'Color',
    widgetName: 'BuiColorSwatch',
    title: 'Split Alpha Swatches & Popover',
    builder: (BuildContext context) => const _ColorSwatchBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-swatch/rgba-factory',
    group: 'Color',
    widgetName: 'BuiColorSwatch',
    title: 'Float RGBA Factory & Reset Default',
    builder: (BuildContext context) => const _ColorSwatchRgbaDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-picker/circle-mode',
    group: 'Color',
    widgetName: 'BuiColorPicker',
    title: 'HSV Circle Wheel & Alpha',
    builder: (BuildContext context) => const _ColorPickerCircleDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-picker/square-mode',
    group: 'Color',
    widgetName: 'BuiColorPicker',
    title: 'Square SV + Hue Picker',
    builder: (BuildContext context) => const _ColorPickerSquareDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-picker/opaque-mode',
    group: 'Color',
    widgetName: 'BuiColorPicker',
    title: 'Opaque RGB / HSV / HSL Picker',
    builder: (BuildContext context) => const _ColorPickerOpaqueDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-ramp/linear-gradient',
    group: 'Color',
    widgetName: 'BuiColorRamp',
    title: 'Multi-Stop Gradient Editor',
    builder: (BuildContext context) => const _ColorRampLinearDemo(),
  ),
  PlaygroundRoute(
    path: '/color/bui-color-ramp/interpolation-modes',
    group: 'Color',
    widgetName: 'BuiColorRamp',
    title: 'Constant, Ease & B-Spline Modes',
    builder: (BuildContext context) => const _ColorRampModesDemo(),
  ),
];

class _ColorSwatchBasicDemo extends StatefulWidget {
  const _ColorSwatchBasicDemo();

  @override
  State<_ColorSwatchBasicDemo> createState() => _ColorSwatchBasicDemoState();
}

class _ColorSwatchBasicDemoState extends State<_ColorSwatchBasicDemo> {
  Color _base = const Color(0xFF4772B3);
  Color _glass = const Color(0x9964D2FF);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Click a swatch to open BuiColorPicker, or hover + Ctrl+C / V',
      child: BuiColumn(
        children: <Widget>[
          BuiColorSwatch(
            label: 'Base Color',
            color: _base,
            alpha: false,
            onChanged: (Color c) => setState(() => _base = c),
          ),
          BuiColorSwatch(
            label: 'Glass Tint (Alpha)',
            color: _glass,
            alpha: true,
            onChanged: (Color c) => setState(() => _glass = c),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatchRgbaDemo extends StatefulWidget {
  const _ColorSwatchRgbaDemo();

  @override
  State<_ColorSwatchRgbaDemo> createState() => _ColorSwatchRgbaDemoState();
}

class _ColorSwatchRgbaDemoState extends State<_ColorSwatchRgbaDemo> {
  List<double> _rgba = <double>[0.92, 0.48, 0.20, 0.85];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'RGBA: [${_rgba.map((double v) => v.toStringAsFixed(2)).join(', ')}]',
      child: BuiColorSwatch.rgba(
        label: 'Emission (Float RGBA)',
        rgba: _rgba,
        pickerMode: BuiColorPickerMode.circle,
        defaultRgba: const <double>[1.0, 1.0, 1.0, 1.0],
        onRgbaChanged: (List<double> next) => setState(() => _rgba = next),
      ),
    );
  }
}

class _ColorPickerCircleDemo extends StatefulWidget {
  const _ColorPickerCircleDemo();

  @override
  State<_ColorPickerCircleDemo> createState() => _ColorPickerCircleDemoState();
}

class _ColorPickerCircleDemoState extends State<_ColorPickerCircleDemo> {
  Color _color = const Color(0xFF4772B3);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      child: BuiColorPicker(
        color: _color,
        mode: BuiColorPickerMode.circle,
        alpha: true,
        onChanged: (Color c) => setState(() => _color = c),
      ),
    );
  }
}

class _ColorPickerSquareDemo extends StatefulWidget {
  const _ColorPickerSquareDemo();

  @override
  State<_ColorPickerSquareDemo> createState() => _ColorPickerSquareDemoState();
}

class _ColorPickerSquareDemoState extends State<_ColorPickerSquareDemo> {
  Color _color = const Color(0xFF47B385);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      child: BuiColorPicker(
        color: _color,
        mode: BuiColorPickerMode.square,
        alpha: true,
        onChanged: (Color c) => setState(() => _color = c),
      ),
    );
  }
}

class _ColorPickerOpaqueDemo extends StatefulWidget {
  const _ColorPickerOpaqueDemo();

  @override
  State<_ColorPickerOpaqueDemo> createState() => _ColorPickerOpaqueDemoState();
}

class _ColorPickerOpaqueDemoState extends State<_ColorPickerOpaqueDemo> {
  Color _color = const Color(0xFFE07A5F);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      status: 'alpha: false hides the alpha slider and exports 6-digit hex',
      child: BuiColorPicker(
        color: _color,
        mode: BuiColorPickerMode.circle,
        alpha: false,
        onChanged: (Color c) => setState(() => _color = c),
      ),
    );
  }
}

class _ColorRampLinearDemo extends StatefulWidget {
  const _ColorRampLinearDemo();

  @override
  State<_ColorRampLinearDemo> createState() => _ColorRampLinearDemoState();
}

class _ColorRampLinearDemoState extends State<_ColorRampLinearDemo> {
  List<BuiColorStop> _stops = const <BuiColorStop>[
    BuiColorStop(position: 0.0, color: Color(0xFF1A2A44)),
    BuiColorStop(position: 0.5, color: Color(0xFF4772B3)),
    BuiColorStop(position: 1.0, color: Color(0xFFF2C94C)),
  ];
  BuiRampInterpolation _interp = BuiRampInterpolation.linear;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 420,
      child: BuiColorRamp(
        stops: _stops,
        interpolation: _interp,
        onChanged: (List<BuiColorStop> s) => setState(() => _stops = s),
        onInterpolationChanged: (BuiRampInterpolation m) =>
            setState(() => _interp = m),
      ),
    );
  }
}

class _ColorRampModesDemo extends StatefulWidget {
  const _ColorRampModesDemo();

  @override
  State<_ColorRampModesDemo> createState() => _ColorRampModesDemoState();
}

class _ColorRampModesDemoState extends State<_ColorRampModesDemo> {
  List<BuiColorStop> _stops = const <BuiColorStop>[
    BuiColorStop.pos(0.0, Color(0xFF2B2D42)),
    BuiColorStop.pos(0.35, Color(0xFFEF233C)),
    BuiColorStop.pos(0.7, Color(0xFFFFB703)),
    BuiColorStop.pos(1.0, Color(0xFFF8F9FA)),
  ];
  BuiRampInterpolation _interp = BuiRampInterpolation.constant;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 420,
      child: BuiColorRamp(
        stops: _stops,
        interpolation: _interp,
        onChanged: (List<BuiColorStop> s) => setState(() => _stops = s),
        onInterpolationChanged: (BuiRampInterpolation m) =>
            setState(() => _interp = m),
      ),
    );
  }
}
