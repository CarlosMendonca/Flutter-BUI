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

final List<PlaygroundRoute> numbersRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/numbers/bui-number-field/basic',
    group: 'Numbers',
    widgetName: 'BuiNumberField',
    title: 'Scrub & Inline Math',
    builder: (BuildContext context) => const _NumberFieldBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-number-field/soft-range',
    group: 'Numbers',
    widgetName: 'BuiNumberField',
    title: 'Soft vs Hard Bounds',
    builder: (BuildContext context) => const _NumberFieldSoftRangeDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-number-field/integer-units',
    group: 'Numbers',
    widgetName: 'BuiNumberField',
    title: 'Integer Steps & Units',
    builder: (BuildContext context) => const _NumberFieldIntUnitsDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-number-slider/basic',
    group: 'Numbers',
    widgetName: 'BuiNumberSlider',
    title: 'Factor Fill Sliders',
    builder: (BuildContext context) => const _NumberSliderBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-number-slider/soft-hard-bounds',
    group: 'Numbers',
    widgetName: 'BuiNumberSlider',
    title: 'Soft & Hard Limits',
    builder: (BuildContext context) => const _NumberSliderSoftBoundsDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-number-slider/integer-percent',
    group: 'Numbers',
    widgetName: 'BuiNumberSlider',
    title: 'Integer & Percentage',
    builder: (BuildContext context) => const _NumberSliderPercentDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-vector-field/vertical-xyz',
    group: 'Numbers',
    widgetName: 'BuiVectorField',
    title: 'Vertical Stitched XYZ',
    builder: (BuildContext context) => const _VectorFieldVerticalDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-vector-field/horizontal-sliders',
    group: 'Numbers',
    widgetName: 'BuiVectorField',
    title: 'Horizontal Sliders',
    builder: (BuildContext context) => const _VectorFieldHorizontalDemo(),
  ),
  PlaygroundRoute(
    path: '/numbers/bui-vector-field/rgba-4d',
    group: 'Numbers',
    widgetName: 'BuiVectorField',
    title: '4D Quaternion / Custom Axes',
    builder: (BuildContext context) => const _VectorField4dDemo(),
  ),
];

class _NumberFieldBasicDemo extends StatefulWidget {
  const _NumberFieldBasicDemo();

  @override
  State<_NumberFieldBasicDemo> createState() => _NumberFieldBasicDemoState();
}

class _NumberFieldBasicDemoState extends State<_NumberFieldBasicDemo> {
  double _focalLength = 50.0;
  double _clipStart = 0.1;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Drag horizontally to scrub (Shift = 0.05x), or click & type "35 * 2"',
      child: BuiColumn(
        children: <Widget>[
          BuiNumberField(
            label: 'Focal Length',
            value: _focalLength,
            min: 1.0,
            max: 5000.0,
            step: 1.0,
            precision: 1,
            suffix: ' mm',
            defaultValue: 50.0,
            onChanged: (double v) => setState(() => _focalLength = v),
          ),
          BuiNumberField(
            label: 'Clip Start',
            value: _clipStart,
            min: 0.001,
            max: 100.0,
            step: 0.05,
            precision: 3,
            suffix: ' m',
            defaultValue: 0.1,
            onChanged: (double v) => setState(() => _clipStart = v),
          ),
        ],
      ),
    );
  }
}

class _NumberFieldSoftRangeDemo extends StatefulWidget {
  const _NumberFieldSoftRangeDemo();

  @override
  State<_NumberFieldSoftRangeDemo> createState() =>
      _NumberFieldSoftRangeDemoState();
}

class _NumberFieldSoftRangeDemoState extends State<_NumberFieldSoftRangeDemo> {
  double _strength = 1.0;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Drag stops at softMax (10.0), click & type up to hard max (500)',
      child: BuiNumberField(
        label: 'Emission Strength',
        value: _strength,
        min: 0.0,
        max: 500.0,
        softMin: 0.0,
        softMax: 10.0,
        step: 0.25,
        defaultValue: 1.0,
        onChanged: (double v) => setState(() => _strength = v),
      ),
    );
  }
}

class _NumberFieldIntUnitsDemo extends StatefulWidget {
  const _NumberFieldIntUnitsDemo();

  @override
  State<_NumberFieldIntUnitsDemo> createState() =>
      _NumberFieldIntUnitsDemoState();
}

class _NumberFieldIntUnitsDemoState extends State<_NumberFieldIntUnitsDemo> {
  double _resX = 1920;
  double _resY = 1080;
  double _fps = 24;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        align: true,
        children: <Widget>[
          BuiNumberField(
            label: 'Resolution X',
            value: _resX,
            min: 64,
            max: 16384,
            isInt: true,
            suffix: ' px',
            defaultValue: 1920,
            onChanged: (double v) => setState(() => _resX = v),
          ),
          BuiNumberField(
            label: 'Resolution Y',
            value: _resY,
            min: 64,
            max: 16384,
            isInt: true,
            suffix: ' px',
            defaultValue: 1080,
            onChanged: (double v) => setState(() => _resY = v),
          ),
          BuiNumberField(
            label: 'Frame Rate',
            value: _fps,
            min: 1,
            max: 240,
            isInt: true,
            suffix: ' fps',
            defaultValue: 24,
            onChanged: (double v) => setState(() => _fps = v),
          ),
        ],
      ),
    );
  }
}

class _NumberSliderBasicDemo extends StatefulWidget {
  const _NumberSliderBasicDemo();

  @override
  State<_NumberSliderBasicDemo> createState() => _NumberSliderBasicDemoState();
}

class _NumberSliderBasicDemoState extends State<_NumberSliderBasicDemo> {
  double _metallic = 0.85;
  double _roughness = 0.25;
  double _coat = 0.15;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Drag fill bar, hold Shift for fine control, Ctrl to snap',
      child: BuiColumn(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Metallic',
            value: _metallic,
            defaultValue: 0.0,
            onChanged: (double v) => setState(() => _metallic = v),
          ),
          BuiNumberSlider(
            label: 'Roughness',
            value: _roughness,
            defaultValue: 0.5,
            onChanged: (double v) => setState(() => _roughness = v),
          ),
          BuiNumberSlider(
            label: 'Coat Weight',
            value: _coat,
            defaultValue: 0.0,
            onChanged: (double v) => setState(() => _coat = v),
          ),
        ],
      ),
    );
  }
}

class _NumberSliderSoftBoundsDemo extends StatefulWidget {
  const _NumberSliderSoftBoundsDemo();

  @override
  State<_NumberSliderSoftBoundsDemo> createState() =>
      _NumberSliderSoftBoundsDemoState();
}

class _NumberSliderSoftBoundsDemoState
    extends State<_NumberSliderSoftBoundsDemo> {
  double _ior = 1.45;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Slider fill spans softMin..softMax (1.0..2.5), hard max = 10.0',
      child: BuiNumberSlider(
        label: 'IOR',
        value: _ior,
        min: 1.0,
        max: 10.0,
        softMin: 1.0,
        softMax: 2.5,
        defaultValue: 1.45,
        onChanged: (double v) => setState(() => _ior = v),
      ),
    );
  }
}

class _NumberSliderPercentDemo extends StatefulWidget {
  const _NumberSliderPercentDemo();

  @override
  State<_NumberSliderPercentDemo> createState() =>
      _NumberSliderPercentDemoState();
}

class _NumberSliderPercentDemoState extends State<_NumberSliderPercentDemo> {
  double _resolutionScale = 100;
  double _compression = 15;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiNumberSlider(
            label: 'Resolution Scale',
            value: _resolutionScale,
            min: 10,
            max: 200,
            softMax: 100,
            isInt: true,
            suffix: '%',
            defaultValue: 100,
            onChanged: (double v) => setState(() => _resolutionScale = v),
          ),
          BuiNumberSlider(
            label: 'PNG Compression',
            value: _compression,
            min: 0,
            max: 100,
            isInt: true,
            suffix: '%',
            defaultValue: 15,
            onChanged: (double v) => setState(() => _compression = v),
          ),
        ],
      ),
    );
  }
}

class _VectorFieldVerticalDemo extends StatefulWidget {
  const _VectorFieldVerticalDemo();

  @override
  State<_VectorFieldVerticalDemo> createState() =>
      _VectorFieldVerticalDemoState();
}

class _VectorFieldVerticalDemoState extends State<_VectorFieldVerticalDemo> {
  List<double> _location = <double>[0.0, -2.5, 1.2];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Hold Alt while scrubbing any axis to adjust all 3 together',
      child: BuiVectorField(
        label: 'Location',
        values: _location,
        suffix: ' m',
        defaultValues: const <double>[0.0, 0.0, 0.0],
        onChanged: (List<double> next) => setState(() => _location = next),
      ),
    );
  }
}

class _VectorFieldHorizontalDemo extends StatefulWidget {
  const _VectorFieldHorizontalDemo();

  @override
  State<_VectorFieldHorizontalDemo> createState() =>
      _VectorFieldHorizontalDemoState();
}

class _VectorFieldHorizontalDemoState
    extends State<_VectorFieldHorizontalDemo> {
  List<double> _scale = <double>[1.0, 1.0, 1.0];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiVectorField(
        label: 'Scale',
        values: _scale,
        vertical: false,
        slider: true,
        min: 0.0,
        max: 4.0,
        defaultValues: const <double>[1.0, 1.0, 1.0],
        onChanged: (List<double> next) => setState(() => _scale = next),
      ),
    );
  }
}

class _VectorField4dDemo extends StatefulWidget {
  const _VectorField4dDemo();

  @override
  State<_VectorField4dDemo> createState() => _VectorField4dDemoState();
}

class _VectorField4dDemoState extends State<_VectorField4dDemo> {
  List<double> _quat = <double>[1.0, 0.0, 0.0, 0.0];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiVectorField(
        label: 'Rotation Quaternion',
        axes: 'WXYZ',
        values: _quat,
        min: -1.0,
        max: 1.0,
        slider: true,
        defaultValues: const <double>[1.0, 0.0, 0.0, 0.0],
        onChanged: (List<double> next) => setState(() => _quat = next),
      ),
    );
  }
}
