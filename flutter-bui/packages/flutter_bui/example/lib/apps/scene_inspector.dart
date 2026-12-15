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

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

class _SceneObjectState {
  _SceneObjectState({
    required this.name,
    required this.type,
    required this.faces,
    required this.location,
    required this.rotation,
    required this.scale,
    required this.baseColor,
    required this.metallic,
    required this.roughness,
  });

  final String name;
  final String type;
  final int faces;
  List<double> location;
  List<double> rotation;
  List<double> scale;
  Color baseColor;
  double metallic;
  double roughness;
}

/// Scene Object Transform, Material, Live Frame-Time Scope, and Blender Widget
/// State Comparison Matrix (`examples/site/imgui_inspector.cpp`,
/// `examples/site/imgui_inspector.py`, & `examples/imgui_blender_compare.cpp`).
class SceneInspectorApp extends StatefulWidget {
  const SceneInspectorApp({super.key});

  @override
  State<SceneInspectorApp> createState() => _SceneInspectorAppState();
}

class _SceneInspectorAppState extends State<SceneInspectorApp>
    with SingleTickerProviderStateMixin {
  static const List<String> _renderEngines = <String>[
    'Cycles',
    'EEVEE',
    'Workbench',
  ];

  static const List<String> _compareComboItems = <String>[
    'Alpha',
    'Beta',
    'Gamma',
  ];

  late final List<_SceneObjectState> _objects;
  Ticker? _scopeTicker;

  int _selectedObjectIndex = 2; // Robot Arm default (`selected = 2`)
  int _engineIndex = 0;
  double _samples = 128;
  bool _denoise = true;
  bool _softShadows = true;
  double _renderProgress = 0.62;
  String _renderStatus = 'Rendering 62%';

  // Frame-time histogram scope state
  bool _rgbScope = true;
  bool _animateScope = false;
  double _scopePhase = 0.0;
  Duration _lastTick = Duration.zero;

  // Blender Widget State Matrix (`imgui_blender_compare.cpp` shared state)
  bool _matrixCheck1 = true;
  bool _matrixCheck2 = false;
  double _matrixNumber = 0.500;
  double _matrixSlider = 0.250;
  List<double> _matrixVec = <double>[1.0, 0.0, 2.5];
  String _matrixText = 'Edit me';
  int _matrixCombo = 0;
  int _matrixRadio = 0;
  Color _matrixColor = const Color(0xFF4772B3);
  int _buttonPressCount = 0;

  @override
  void initState() {
    super.initState();
    _objects = <_SceneObjectState>[
      _SceneObjectState(
        name: 'Camera',
        type: 'CAMERA',
        faces: 1,
        location: <double>[7.358, -6.925, 4.958],
        rotation: <double>[63.6, 0.0, 46.7],
        scale: <double>[1.0, 1.0, 1.0],
        baseColor: const Color(0xFF3D3D3D),
        metallic: 0.20,
        roughness: 0.55,
      ),
      _SceneObjectState(
        name: 'Key Light',
        type: 'LIGHT',
        faces: 1,
        location: <double>[4.076, 1.005, 5.904],
        rotation: <double>[37.3, 3.2, 106.9],
        scale: <double>[1.0, 1.0, 1.0],
        baseColor: const Color(0xFFFFE5B4),
        metallic: 0.0,
        roughness: 0.15,
      ),
      _SceneObjectState(
        name: 'Robot Arm',
        type: 'MESH',
        faces: 48210,
        location: <double>[0.0, 1.25, 0.40],
        rotation: <double>[0.0, 0.0, 90.0],
        scale: <double>[1.0, 1.0, 1.0],
        baseColor: const Color(0xFFCC542E),
        metallic: 0.90,
        roughness: 0.35,
      ),
      _SceneObjectState(
        name: 'Floor',
        type: 'MESH',
        faces: 2,
        location: <double>[0.0, 0.0, 0.0],
        rotation: <double>[0.0, 0.0, 0.0],
        scale: <double>[10.0, 10.0, 1.0],
        baseColor: const Color(0xFF4A4E54),
        metallic: 0.10,
        roughness: 0.72,
      ),
      _SceneObjectState(
        name: 'Backdrop',
        type: 'MESH',
        faces: 512,
        location: <double>[0.0, 4.5, 2.2],
        rotation: <double>[90.0, 0.0, 0.0],
        scale: <double>[8.0, 4.5, 1.0],
        baseColor: const Color(0xFF2D3A4B),
        metallic: 0.05,
        roughness: 0.85,
      ),
    ];
    _scopeTicker = createTicker(_onScopeTick);
  }

  @override
  void dispose() {
    _scopeTicker?.dispose();
    super.dispose();
  }

  void _onScopeTick(Duration elapsed) {
    final dtSec = _lastTick == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _lastTick = elapsed;
    setState(() {
      _scopePhase = (_scopePhase + dtSec * 1.8) % (math.pi * 2.0);
    });
  }

  void _setAnimateScope(bool active) {
    if (_animateScope == active) return;
    setState(() {
      _animateScope = active;
      _lastTick = Duration.zero;
    });
    if (active) {
      _scopeTicker?.start();
    } else {
      _scopeTicker?.stop();
    }
  }

  static String _formatInt(int value) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  /// Generates 90 frame-time histogram samples (`16.6 + 2.5 * sin(...)` from
  /// `imgui_inspector.cpp`), either 1-channel luma or 3-channel RGB pass breakdown.
  List<double> _computeHistogramBins() {
    const sampleCount = 90;
    if (!_rgbScope) {
      return List<double>.generate(sampleCount, (int i) {
        final spike = ((i + (_scopePhase * 8.0).round()) % 17 == 0) ? 6.0 : 0.0;
        final ms = 16.6 + 2.5 * math.sin(i * 0.45 + _scopePhase) + spike;
        return (ms / 30.0).clamp(0.05, 1.0);
      }, growable: false);
    }

    final bins = List<double>.filled(sampleCount * 3, 0.0);
    for (var i = 0; i < sampleCount; i++) {
      final t = i * 0.35 + _scopePhase;
      final spike = ((i + (_scopePhase * 6.0).round()) % 17 == 0) ? 0.24 : 0.0;
      // Red: BVH / Shader eval, Green: Raster / Viewport, Blue: OptiX Denoise
      final r = (0.52 + 0.22 * math.sin(t) + spike).clamp(0.04, 1.0);
      final g = (0.44 + 0.18 * math.cos(t * 0.8 + 0.9)).clamp(0.04, 1.0);
      final b = _denoise
          ? (0.30 + 0.20 * math.sin(t * 1.3 + 2.1)).clamp(0.04, 1.0)
          : 0.06;
      bins[i * 3] = r;
      bins[i * 3 + 1] = g;
      bins[i * 3 + 2] = b;
    }
    return bins;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final obj = _objects[_selectedObjectIndex];

    final leftPane = _buildInspectorPane(context, theme, metrics, obj);
    final rightPane = _buildComparisonMatrixPane(context, theme, metrics);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final splitter = BuiSplitter(
          axis: Axis.horizontal,
          initialRatio: 0.54,
          minExtent: 260.0 * metrics.scale,
          first: leftPane,
          second: rightPane,
        );
        if (constraints.hasBoundedHeight) {
          return splitter;
        }
        return SizedBox(height: 620.0 * metrics.scale, child: splitter);
      },
    );
  }

  Widget _buildInspectorPane(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
    _SceneObjectState obj,
  ) {
    final bins = _computeHistogramBins();

    return BuiScrollView(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: BuiColumn(
        spacing: 8.0 * metrics.scale,
        children: <Widget>[
          // Scene Objects Table (`imgui_inspector.cpp`)
          BuiPanel(
            title: 'Scene Objects (${_objects.length})',
            icon: BuiIcons.sceneData,
            children: <Widget>[
              SizedBox(
                height: 152.0 * metrics.scale,
                child: BuiDataTable(
                  rowCount: _objects.length,
                  showRowNumbers: false,
                  selectedRows: <int>{_selectedObjectIndex},
                  onSelectionChanged: (Set<int> sel) {
                    if (sel.isNotEmpty) {
                      setState(() => _selectedObjectIndex = sel.first);
                    }
                  },
                  columns: <BuiTableColumn>[
                    BuiTableColumn(
                      id: 'object',
                      title: 'Object',
                      width: 150,
                      pinned: true,
                      cellText: (int r) => _objects[r].name,
                    ),
                    BuiTableColumn(
                      id: 'type',
                      title: 'Type',
                      width: 100,
                      cellText: (int r) => _objects[r].type,
                    ),
                    BuiTableColumn(
                      id: 'faces',
                      title: 'Faces',
                      width: 100,
                      numeric: true,
                      cellText: (int r) => _formatInt(_objects[r].faces),
                      numericSortExtractor: (int r) =>
                          _objects[r].faces.toDouble(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Collapsible Inspector Panels (`Ctrl+Click` solo-expand via BuiPanelGroup)
          BuiPanelGroup(
            children: <Widget>[
              BuiPanel(
                title: 'Transform — ${obj.name}',
                icon: BuiIcons.view3d,
                children: <Widget>[
                  const BuiLabel(
                    text:
                        'Hold Alt while scrubbing X/Y/Z to link all axes; Ctrl+Alt+C/V copies/pastes vectors.',
                    dim: true,
                  ),
                  BuiSplit(
                    factor: 0.32,
                    left: const BuiLabel(
                      text: 'Location',
                      align: TextAlign.right,
                    ),
                    right: BuiVectorField(
                      axes: 'XYZ',
                      values: obj.location,
                      step: 0.1,
                      precision: 3,
                      suffix: ' m',
                      defaultValues: const <double>[0.0, 0.0, 0.0],
                      tooltip: 'Object World Location (m). Hold Alt to link.',
                      onChanged: (List<double> next) {
                        setState(() => obj.location = next);
                      },
                    ),
                  ),
                  BuiSplit(
                    factor: 0.32,
                    left: const BuiLabel(
                      text: 'Rotation',
                      align: TextAlign.right,
                    ),
                    right: BuiVectorField(
                      axes: 'XYZ',
                      values: obj.rotation,
                      step: 10.0,
                      precision: 1,
                      suffix: ' deg',
                      defaultValues: const <double>[0.0, 0.0, 0.0],
                      tooltip: 'Euler XYZ Rotation (deg). Hold Alt to link.',
                      onChanged: (List<double> next) {
                        setState(() => obj.rotation = next);
                      },
                    ),
                  ),
                  BuiSplit(
                    factor: 0.32,
                    left: const BuiLabel(text: 'Scale', align: TextAlign.right),
                    right: BuiVectorField(
                      axes: 'XYZ',
                      values: obj.scale,
                      step: 0.1,
                      precision: 3,
                      defaultValues: const <double>[1.0, 1.0, 1.0],
                      tooltip: 'Object XYZ Scale. Hold Alt for uniform scale.',
                      onChanged: (List<double> next) {
                        setState(() => obj.scale = next);
                      },
                    ),
                  ),
                  BuiRow(
                    align: true,
                    children: <Widget>[
                      BuiButton(
                        text: 'Clear Location',
                        onPressed: () {
                          setState(() {
                            obj.location = <double>[0.0, 0.0, 0.0];
                          });
                        },
                      ),
                      BuiButton(
                        text: 'Clear Rotation',
                        onPressed: () {
                          setState(() {
                            obj.rotation = <double>[0.0, 0.0, 0.0];
                          });
                        },
                      ),
                      BuiButton(
                        text: 'Unit Scale',
                        onPressed: () {
                          setState(() {
                            obj.scale = <double>[1.0, 1.0, 1.0];
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              BuiPanel(
                title: 'Material — Principled BSDF',
                icon: BuiIcons.nodeMaterial,
                children: <Widget>[
                  BuiSplit(
                    factor: 0.34,
                    left: const BuiLabel(
                      text: 'Base Color',
                      align: TextAlign.right,
                    ),
                    right: BuiColorSwatch(
                      color: obj.baseColor,
                      defaultColor: const Color(0xFFCC542E),
                      tooltip: 'Click to open HSV wheel & RGBA color picker',
                      onChanged: (Color next) {
                        setState(() => obj.baseColor = next);
                      },
                    ),
                  ),
                  BuiSplit(
                    factor: 0.34,
                    left: const BuiLabel(
                      text: 'Metallic',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberSlider(
                      value: obj.metallic,
                      min: 0.0,
                      max: 1.0,
                      softMin: 0.0,
                      softMax: 1.0,
                      step: 1.0,
                      precision: 3,
                      defaultValue: 0.90,
                      onChanged: (double v) {
                        setState(() => obj.metallic = v);
                      },
                    ),
                  ),
                  BuiSplit(
                    factor: 0.34,
                    left: const BuiLabel(
                      text: 'Roughness',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberSlider(
                      value: obj.roughness,
                      min: 0.0,
                      max: 1.0,
                      softMin: 0.0,
                      softMax: 1.0,
                      step: 1.0,
                      precision: 3,
                      defaultValue: 0.35,
                      onChanged: (double v) {
                        setState(() => obj.roughness = v);
                      },
                    ),
                  ),
                ],
              ),
              BuiPanel(
                title: 'Render & Frame-Time Histogram',
                icon: BuiIcons.renderStill,
                children: <Widget>[
                  BuiSplit(
                    factor: 0.34,
                    left: const BuiLabel(
                      text: 'Engine',
                      align: TextAlign.right,
                    ),
                    right: BuiDropdown(
                      items: _renderEngines,
                      value: _engineIndex,
                      onChanged: (int v) => setState(() => _engineIndex = v),
                    ),
                  ),
                  BuiSplit(
                    factor: 0.34,
                    left: const BuiLabel(
                      text: 'Samples',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberSlider(
                      value: _samples,
                      min: 1,
                      max: 4096,
                      softMin: 1,
                      softMax: 4096,
                      step: 16,
                      isInt: true,
                      defaultValue: 128,
                      onChanged: (double v) => setState(() => _samples = v),
                    ),
                  ),
                  BuiRow(
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Denoise',
                        value: _denoise,
                        onChanged: (bool v) => setState(() => _denoise = v),
                      ),
                      BuiCheckbox(
                        label: 'Soft Shadows',
                        value: _softShadows,
                        onChanged: (bool v) => setState(() => _softShadows = v),
                      ),
                    ],
                  ),
                  BuiProgressBar(value: _renderProgress, text: _renderStatus),
                  const BuiSeparator(),
                  BuiRow(
                    children: <Widget>[
                      BuiEnumRow(
                        items: const <String>['1-Ch Luma', '3-Ch RGB'],
                        value: _rgbScope ? 1 : 0,
                        onChanged: (int idx) {
                          setState(() => _rgbScope = idx == 1);
                        },
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: BuiToggle(
                          label: _animateScope ? 'Live 60fps' : 'Animate',
                          icon: _animateScope ? BuiIcons.pause : BuiIcons.play,
                          value: _animateScope,
                          onChanged: _setAnimateScope,
                        ),
                      ),
                    ],
                  ),
                  BuiNumberSlider(
                    label: 'Scrub Phase',
                    value: _scopePhase,
                    min: 0.0,
                    max: math.pi * 2.0,
                    softMin: 0.0,
                    softMax: math.pi * 2.0,
                    step: 5.0,
                    precision: 2,
                    suffix: ' rad',
                    defaultValue: 0.0,
                    onChanged: (double v) => setState(() => _scopePhase = v),
                  ),
                  BuiHistogram(
                    bins: bins,
                    channels: _rgbScope ? 3 : 1,
                    heightUnits: 4.8,
                  ),
                  BuiRow(
                    children: <Widget>[
                      BuiButton(
                        text: 'Render Image',
                        icon: BuiIcons.renderStill,
                        activeDefault: true,
                        onPressed: () {
                          setState(() {
                            _renderProgress = 1.0;
                            _renderStatus =
                                'Complete · ${_renderEngines[_engineIndex]} (${_samples.round()} samples)';
                          });
                        },
                      ),
                      BuiButton(
                        text: 'Cancel',
                        icon: BuiIcons.x,
                        onPressed: () {
                          setState(() {
                            _renderProgress = 0.0;
                            _renderStatus = 'Cancelled';
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonMatrixPane(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    return BuiScrollView(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: BuiColumn(
        spacing: 8.0 * metrics.scale,
        children: <Widget>[
          const BuiBox(
            children: <Widget>[
              BuiLabel(
                text: 'Blender Widget State & Stitch Matrix',
                icon: BuiIcons.preferences,
                bold: true,
              ),
              BuiLabel(
                text:
                    'Mirrors examples/imgui_blender_compare.cpp — comparing interactive controls (left) against disabled/stitched counterparts (right) bound to identical state.',
                dim: true,
              ),
            ],
          ),
          BuiRow(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10.0 * metrics.scale,
            children: <Widget>[
              // Column A: Enabled & Aligned Controls
              BuiPanel(
                title: 'Enabled & Aligned',
                icon: BuiIcons.unlocked,
                children: <Widget>[
                  BuiColumn(
                    align: true,
                    heading: 'Sweep Checkboxes',
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Checkbox',
                        value: _matrixCheck1,
                        onChanged: (bool v) =>
                            setState(() => _matrixCheck1 = v),
                      ),
                      BuiCheckbox(
                        label: 'Option',
                        value: _matrixCheck2,
                        onChanged: (bool v) =>
                            setState(() => _matrixCheck2 = v),
                      ),
                    ],
                  ),
                  BuiColumn(
                    align: true,
                    heading: 'Stitched Numbers (align: true)',
                    children: <Widget>[
                      BuiNumberField(
                        label: 'Number',
                        value: _matrixNumber,
                        step: 0.1,
                        precision: 3,
                        defaultValue: 0.5,
                        onChanged: (double v) =>
                            setState(() => _matrixNumber = v),
                      ),
                      BuiNumberSlider(
                        label: 'Slider',
                        value: _matrixSlider,
                        min: 0.0,
                        max: 1.0,
                        softMin: 0.0,
                        softMax: 1.0,
                        step: 1.0,
                        precision: 3,
                        defaultValue: 0.25,
                        onChanged: (double v) =>
                            setState(() => _matrixSlider = v),
                      ),
                    ],
                  ),
                  BuiVectorField(
                    values: _matrixVec,
                    axes: 'XYZ',
                    vertical: false,
                    step: 0.1,
                    precision: 2,
                    defaultValues: const <double>[1.0, 0.0, 2.5],
                    onChanged: (List<double> v) =>
                        setState(() => _matrixVec = v),
                  ),
                  BuiTextField(
                    value: _matrixText,
                    live: true,
                    onChanged: (String v) => setState(() => _matrixText = v),
                  ),
                  BuiRow(
                    align: true,
                    children: <Widget>[
                      BuiRadio<int>(
                        label: 'One',
                        value: 0,
                        groupValue: _matrixRadio,
                        onChanged: (int v) => setState(() => _matrixRadio = v),
                      ),
                      BuiRadio<int>(
                        label: 'Two',
                        value: 1,
                        groupValue: _matrixRadio,
                        onChanged: (int v) => setState(() => _matrixRadio = v),
                      ),
                    ],
                  ),
                  BuiButton(
                    text: _buttonPressCount == 0
                        ? 'Button'
                        : 'Button ($_buttonPressCount)',
                    onPressed: () => setState(() => _buttonPressCount++),
                  ),
                  BuiDropdown(
                    items: _compareComboItems,
                    value: _matrixCombo,
                    onChanged: (int v) => setState(() => _matrixCombo = v),
                  ),
                  BuiProgressBar(
                    value: _matrixSlider,
                    text: '${(_matrixSlider * 100).round()}%',
                  ),
                  BuiColorSwatch(
                    color: _matrixColor,
                    defaultColor: const Color(0xFF4772B3),
                    onChanged: (Color c) => setState(() => _matrixColor = c),
                  ),
                ],
              ),
              // Column B: Disabled State Mirror (`enabled: false`)
              BuiPanel(
                title: 'Disabled State Mirror',
                icon: BuiIcons.locked,
                children: <Widget>[
                  BuiColumn(
                    enabled: false,
                    heading: 'Disabled Scope (50% Alpha)',
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Checkbox',
                        value: _matrixCheck1,
                        onChanged: (_) {},
                      ),
                      BuiCheckbox(
                        label: 'Option',
                        value: _matrixCheck2,
                        onChanged: (_) {},
                      ),
                      BuiNumberField(
                        label: 'Number',
                        value: _matrixNumber,
                        precision: 3,
                        onChanged: (_) {},
                      ),
                      BuiNumberSlider(
                        label: 'Slider',
                        value: _matrixSlider,
                        min: 0.0,
                        max: 1.0,
                        precision: 3,
                        onChanged: (_) {},
                      ),
                      BuiVectorField(
                        values: _matrixVec,
                        axes: 'XYZ',
                        vertical: false,
                        precision: 2,
                        onChanged: (_) {},
                      ),
                      BuiTextField(value: _matrixText, onChanged: (_) {}),
                      BuiRow(
                        align: true,
                        children: <Widget>[
                          BuiRadio<int>(
                            label: 'One',
                            value: 0,
                            groupValue: _matrixRadio,
                            onChanged: (_) {},
                          ),
                          BuiRadio<int>(
                            label: 'Two',
                            value: 1,
                            groupValue: _matrixRadio,
                            onChanged: (_) {},
                          ),
                        ],
                      ),
                      BuiButton(text: 'Disabled Button', onPressed: () {}),
                      BuiDropdown(
                        items: _compareComboItems,
                        value: _matrixCombo,
                        onChanged: (_) {},
                      ),
                      BuiProgressBar(
                        value: _matrixSlider,
                        text: '${(_matrixSlider * 100).round()}%',
                      ),
                      BuiColorSwatch(color: _matrixColor, onChanged: (_) {}),
                    ],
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
