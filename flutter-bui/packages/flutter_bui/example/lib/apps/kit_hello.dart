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

import 'package:flutter/widgets.dart'
    show BuildContext, EdgeInsets, State, StatefulWidget, TextAlign, Widget;
import 'package:flutter_bui/components.dart';

/// Minimal "Hello BUI" app (`examples/kit_hello.c`) demonstrating unprefixed
/// `package:flutter_bui/components.dart` (`Column`, `Row`, `Panel`,
/// `NumberSlider`, `Button`, `Checkbox`, `Label`) without `material.dart`.
class KitHelloApp extends StatefulWidget {
  const KitHelloApp({super.key});

  @override
  State<KitHelloApp> createState() => _KitHelloAppState();
}

class _KitHelloAppState extends State<KitHelloApp> {
  double _size = 2.5;
  double _rotation = 35.0;
  bool _smoothShading = true;
  bool _wireframeOverlay = false;
  bool _uniformScale = true;
  int _applyCount = 0;
  String _lastAction = 'Ready — adjust Transform controls or press Apply';

  void _recordSize(double next) {
    final before = _size;
    setState(() {
      _size = next;
      _lastAction = 'Size = ${next.toStringAsFixed(2)} m';
    });
    Scope.read(context).undoStack.recordChange<double>(
      label: 'Transform Size',
      before: before,
      after: next,
      coalesceKey: 'hello_size',
      apply: (double v) {
        if (!mounted) return;
        setState(() {
          _size = v;
          _lastAction = 'Size = ${v.toStringAsFixed(2)} m';
        });
      },
    );
  }

  void _recordRotation(double next) {
    final before = _rotation;
    setState(() {
      _rotation = next;
      _lastAction = 'Rotation = ${next.toStringAsFixed(1)}°';
    });
    Scope.read(context).undoStack.recordChange<double>(
      label: 'Transform Rotation',
      before: before,
      after: next,
      coalesceKey: 'hello_rot',
      apply: (double v) {
        if (!mounted) return;
        setState(() {
          _rotation = v;
          _lastAction = 'Rotation = ${v.toStringAsFixed(1)}°';
        });
      },
    );
  }

  void _applyTransform() {
    setState(() {
      _applyCount++;
      _lastAction =
          'Applied Transform #$_applyCount (Size ${_size.toStringAsFixed(2)} m, '
          '${_smoothShading ? "Smooth" : "Flat"})';
    });
  }

  void _resetTransform() {
    setState(() {
      _size = 2.5;
      _rotation = 35.0;
      _smoothShading = true;
      _wireframeOverlay = false;
      _uniformScale = true;
      _lastAction = 'Reset Transform to defaults (2.50 m, 35.0°)';
    });
  }

  @override
  Widget build(BuildContext context) {
    final normalizedSize = (_size / 10.0).clamp(0.0, 1.0);

    return Area(
      editor: EditorType.properties,
      headerWidgets: <Widget>[
        const Label(
          text: 'Hello BUI · Unprefixed components.dart',
          icon: 'BLENDER',
          bold: true,
        ),
        const Spacer(),
        Label(text: 'Applies: $_applyCount', dim: true),
      ],
      body: ScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 8,
          children: <Widget>[
            Panel(
              title: 'Transform',
              icon: 'OBJECT_DATA',
              children: <Widget>[
                NumberSlider(
                  label: 'Size',
                  value: _size,
                  min: 0.0,
                  max: 10.0,
                  precision: 2,
                  suffix: ' m',
                  defaultValue: 2.5,
                  onChanged: _recordSize,
                ),
                Split(
                  factor: 0.4,
                  left: const Label(text: 'Rotation Z', align: TextAlign.right),
                  right: NumberField(
                    value: _rotation,
                    min: -360.0,
                    max: 360.0,
                    step: 5.0,
                    precision: 1,
                    suffix: '°',
                    defaultValue: 35.0,
                    onChanged: _recordRotation,
                  ),
                ),
                Checkbox(
                  label: 'Smooth Shading',
                  value: _smoothShading,
                  defaultValue: true,
                  onChanged: (bool next) {
                    setState(() {
                      _smoothShading = next;
                      _lastAction = next
                          ? 'Enabled Smooth Shading'
                          : 'Flat Shading';
                    });
                  },
                ),
                Checkbox(
                  label: 'Wireframe Overlay',
                  value: _wireframeOverlay,
                  onChanged: (bool next) {
                    setState(() {
                      _wireframeOverlay = next;
                      _lastAction = next
                          ? 'Enabled Wireframe Overlay'
                          : 'Disabled Wireframe Overlay';
                    });
                  },
                ),
                Checkbox(
                  label: 'Lock Uniform Scale',
                  value: _uniformScale,
                  defaultValue: true,
                  onChanged: (bool next) {
                    setState(() {
                      _uniformScale = next;
                    });
                  },
                ),
                const Separator(line: true),
                Row(
                  align: true,
                  children: <Widget>[
                    Button(
                      text: 'Apply',
                      icon: 'CHECKMARK',
                      activeDefault: true,
                      onPressed: _applyTransform,
                    ),
                    Button(
                      text: 'Reset',
                      icon: 'LOOP_BACK',
                      onPressed: _resetTransform,
                    ),
                  ],
                ),
              ],
            ),
            Panel(
              title: 'Live Readout',
              icon: 'INFO',
              children: <Widget>[
                ProgressBar(
                  value: normalizedSize,
                  text: 'Scale Budget: ${(_size * 10).toStringAsFixed(0)}%',
                ),
                Box(
                  child: Column(
                    spacing: 4,
                    children: <Widget>[
                      Label(
                        text:
                            'Mesh: Suzanne · Size ${_size.toStringAsFixed(2)} m · '
                            'Rot ${_rotation.toStringAsFixed(1)}° · '
                            '${_uniformScale ? "Uniform XYZ" : "Free Axes"}',
                      ),
                      Label(text: _lastAction, icon: 'CHECKMARK', dim: true),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
