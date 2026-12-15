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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Full Blender 6-tab component showcase (`examples/components_demo.py`).
///
/// Features:
/// - Top [BuiMenuBar] (*File*, *Edit*, *Render*, *Window*, *Help*) with nested
///   submenus, checkable items, keyboard shortcut labels, and Undo/Redo wired
///   directly to [BuiScope]'s [BuiUndoStack].
/// - `Q` [BuiPieMenuTrigger] Quick Favorites / Mode radial pie menu.
/// - 6-page [BuiSideTabs]: *Object*, *Modifiers*, *Material*, *Outliner*,
///   *Preferences*, and *Geometry Nodes* ([BuiArea] + [BuiNodeEditor]).
/// - Bottom [BuiProgressBar] and live status readout [BuiLabel].
class ComponentsDemoApp extends StatefulWidget {
  const ComponentsDemoApp({super.key});

  @override
  State<ComponentsDemoApp> createState() => _ComponentsDemoAppState();
}

class _ComponentsDemoAppState extends State<ComponentsDemoApp> {
  // Navigation & footer state
  int _activeTab = 0;
  double _progress = 0.25;
  String _status = 'Q: pie menu · right-click values · drag panel grips';

  // Menu state
  bool _autoSave = true;
  bool _lockObjectModes = false;

  // 1. Object page state
  final List<String> _objectNames = <String>[
    'Cube',
    'Camera',
    'Light',
    'Suzanne',
  ];
  String? _activeObject = 'Cube';
  bool _objectFakeUser = false;
  List<double> _location = <double>[0.0, 1.25, 0.0];
  List<double> _rotation = <double>[0.0, 0.0, 90.0];
  double _uniformScale = 1.0;
  int _modeIndex = 0;
  final Map<String, bool> _keyframes = <String, bool>{
    'scale': false,
    'mode': false,
    'motionSteps': false,
    'displayAs': false,
    'vpColor': false,
    'shading': false,
    'subdivVp': true,
    'subdivRender': false,
    'baseColor': false,
    'emission': false,
    'metallic': false,
    'roughness': false,
    'ior': false,
  };
  bool _selectable = true;
  bool _showInViewports = true;
  bool _showInRenders = true;
  final List<bool> _rayVisibility = <bool>[
    true, // Camera
    true, // Diffuse
    true, // Glossy
    true, // Transmission
    false, // Volume Scatter
    true, // Shadow
  ];
  bool _shadowCatcher = false;
  bool _holdout = false;
  bool _motionBlur = true;
  double _motionBlurSteps = 1.0;
  int _displayAsIndex = 3; // Textured
  Color _viewportColor = const Color.fromRGBO(71, 115, 179, 1.0);
  int _shadingIndex = 1; // Smooth
  bool _axisX = false;
  bool _axisY = true;
  bool _axisZ = false;
  List<String> _objectPanelOrder = <String>[
    'transform',
    'visibility',
    'viewport',
  ];

  // 2. Modifiers page state
  int _subdivAlgo = 0;
  double _levelsViewport = 1.0;
  double _levelsRender = 2.0;
  bool _optimalDisplay = true;
  List<BuiColorStop> _rampStops = const <BuiColorStop>[
    BuiColorStop(position: 0.0, color: Color.fromRGBO(13, 13, 51, 1.0)),
    BuiColorStop(position: 0.45, color: Color.fromRGBO(230, 77, 26, 1.0)),
    BuiColorStop(position: 1.0, color: Color.fromRGBO(255, 242, 153, 1.0)),
  ];
  BuiRampInterpolation _rampInterpolation = BuiRampInterpolation.ease;
  Map<int, List<Offset>> _curveChannels = <int, List<Offset>>{
    0: const <Offset>[
      Offset(0.0, 0.0),
      Offset(0.3, 0.18),
      Offset(0.7, 0.85),
      Offset(1.0, 1.0),
    ],
    1: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
    2: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
    3: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
  };
  final List<String> _modifierPanelOrder = <String>['subdiv', 'ramp', 'curves'];

  // 3. Material page state
  final List<String> _materialNames = <String>['Material', 'Metal', 'Glass'];
  String? _activeMaterial = 'Material';
  bool _materialFakeUser = true;
  int _selectedTileIndex = 0;
  Color _baseColor = const Color.fromRGBO(204, 51, 38, 1.0);
  Color _emissionColor = const Color.fromRGBO(255, 153, 51, 0.5);
  double _metallic = 0.0;
  double _roughness = 0.5;
  double _ior = 1.45;
  (double, double, double) _normalVector = (0.3, 0.5, 0.8);
  late final List<double> _histogramBins = _buildHistogramBins();

  // 4. Outliner page state
  String _treeFilter = '';
  String? _selectedTreeId = 'cube';
  late List<BuiTreeItem> _treeRoots = _buildInitialSceneTree();
  List<String> _uiListItems = <String>[
    'Cube',
    'Camera',
    'Light',
    'Suzanne',
    'Plane',
    'Cylinder',
    'Empty',
    'Torus',
  ];
  int _selectedUiListIndex = 0;

  // 5. Preferences page state
  String _searchHotkey = 'F3';
  String _renderHotkey = 'F12';
  int _emulateIndex = 0;
  String _fontsPath = '//fonts/';
  String _texturesPath = '//textures/';
  String _tempDir = '';
  String _addonSearch = '';
  late final List<bool> _addonEnabled = List<bool>.generate(
    24,
    (int i) => i % 3 == 0,
  );
  bool _showGizmos = true;
  bool _showOverlays = true;
  double _viewportOpacity = 0.8;
  int _prefsSubTab = 0;
  double _uiScaleSlider = 1.0;
  int _fontHinting = 0;
  final BuiMemoryFileSystemProvider _prefsFs = BuiMemoryFileSystemProvider();

  // 6. Geometry Nodes page state
  BuiEditorType _areaEditor = BuiEditorType.geometryNodes;
  late List<BuiGraphNode> _nodes = _buildInitialNodes();
  late List<BuiNodeLink> _links = _buildInitialLinks();
  int _spawnedNodeCounter = 1;

  static const List<String> _modes = <String>[
    'Object Mode',
    'Edit Mode',
    'Sculpt Mode',
    'Vertex Paint',
    'Weight Paint',
    'Texture Paint',
  ];

  static const List<String> _modeIcons = <String>[
    'OBJECT_DATAMODE',
    'EDITMODE_HLT',
    'SCULPTMODE_HLT',
    'BRUSH_DATA',
    'BRUSH_DATA',
    'TEXTURE',
  ];

  static const List<String> _rayLabels = <String>[
    'Camera',
    'Diffuse',
    'Glossy',
    'Transmission',
    'Volume Scatter',
    'Shadow',
  ];

  static List<double> _buildHistogramBins() {
    final bins = <double>[];
    for (var i = 0; i < 48; i++) {
      final t = i / 47.0;
      final r =
          0.25 + 0.7 * t * (1.0 - t) * 4.0 * (math.sin(t * 7.0)).abs() * 0.5;
      final g = 0.2 + 0.6 * math.pow(1.0 - (t - 0.45).abs() * 2.0, 2.0);
      final b = 0.15 + 0.5 * t * t;
      bins
        ..add(r)
        ..add(g)
        ..add(b);
    }
    return bins;
  }

  static List<BuiTreeItem> _buildInitialSceneTree() {
    BuiTreeItem meshObject(String id, String name) {
      return BuiTreeItem(
        id: id,
        label: name,
        icon: 'OBJECT_DATA',
        expanded: false,
        flags: const <String, bool>{
          'hide': false,
          'select': false,
          'render': false,
        },
        children: <BuiTreeItem>[
          BuiTreeItem(id: '${id}_mesh', label: '$name Mesh', icon: 'MESH_DATA'),
          BuiTreeItem(id: '${id}_mat', label: 'Material', icon: 'MATERIAL'),
        ],
      );
    }

    return <BuiTreeItem>[
      BuiTreeItem(
        id: 'scene_collection',
        label: 'Scene Collection',
        icon: 'SCENE_DATA',
        expanded: true,
        children: <BuiTreeItem>[
          const BuiTreeItem(
            id: 'camera',
            label: 'Camera',
            icon: 'CAMERA_DATA',
            flags: <String, bool>{
              'hide': false,
              'select': false,
              'render': false,
            },
          ),
          const BuiTreeItem(
            id: 'light',
            label: 'Light',
            icon: 'LIGHT',
            flags: <String, bool>{
              'hide': false,
              'select': false,
              'render': false,
            },
          ),
          BuiTreeItem(
            id: 'props',
            label: 'Props',
            icon: 'OUTLINER_COLLECTION',
            expanded: true,
            flags: const <String, bool>{
              'hide': false,
              'select': false,
              'render': false,
            },
            children: <BuiTreeItem>[
              meshObject('cube', 'Cube'),
              meshObject('suzanne', 'Suzanne'),
              meshObject('plane', 'Plane'),
            ],
          ),
        ],
      ),
    ];
  }

  static List<BuiGraphNode> _buildInitialNodes() {
    return const <BuiGraphNode>[
      BuiGraphNode(
        id: 'grp_in',
        title: 'Group Input',
        nodeClass: BuiNodeClass.group,
        position: Offset(-420, 0),
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geom_out',
            name: 'Geometry',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'noise',
        title: 'Noise Texture',
        nodeClass: BuiNodeClass.texture,
        position: Offset(-420, 130),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'scale',
            name: 'Scale',
            type: BuiSocketType.float,
            defaultValue: 5.0,
          ),
          BuiNodeSocket(
            id: 'detail',
            name: 'Detail',
            type: BuiSocketType.float,
            defaultValue: 2.0,
          ),
          BuiNodeSocket(
            id: 'roughness',
            name: 'Roughness',
            type: BuiSocketType.float,
            defaultValue: 0.5,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'fac',
            name: 'Fac',
            type: BuiSocketType.float,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'color',
            name: 'Color',
            type: BuiSocketType.rgba,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'combine',
        title: 'Combine XYZ',
        nodeClass: BuiNodeClass.converter,
        position: Offset(-220, 165),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'x',
            name: 'X',
            type: BuiSocketType.float,
            defaultValue: 0.0,
          ),
          BuiNodeSocket(
            id: 'y',
            name: 'Y',
            type: BuiSocketType.float,
            defaultValue: 0.0,
          ),
          BuiNodeSocket(
            id: 'z',
            name: 'Z',
            type: BuiSocketType.float,
            defaultValue: 0.0,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'vec',
            name: 'Vector',
            type: BuiSocketType.vector,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'setpos',
        title: 'Set Position',
        nodeClass: BuiNodeClass.geometry,
        position: Offset(-20, 10),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geom_in',
            name: 'Geometry',
            type: BuiSocketType.geometry,
          ),
          BuiNodeSocket(
            id: 'offset',
            name: 'Offset',
            type: BuiSocketType.vector,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geom_out',
            name: 'Geometry',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'grp_out',
        title: 'Group Output',
        nodeClass: BuiNodeClass.group,
        position: Offset(190, 10),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geom_in',
            name: 'Geometry',
            type: BuiSocketType.geometry,
          ),
        ],
      ),
    ];
  }

  static List<BuiNodeLink> _buildInitialLinks() {
    return const <BuiNodeLink>[
      BuiNodeLink(
        fromNodeId: 'grp_in',
        fromSocketId: 'geom_out',
        toNodeId: 'setpos',
        toSocketId: 'geom_in',
      ),
      BuiNodeLink(
        fromNodeId: 'noise',
        fromSocketId: 'fac',
        toNodeId: 'combine',
        toSocketId: 'z',
      ),
      BuiNodeLink(
        fromNodeId: 'combine',
        fromSocketId: 'vec',
        toNodeId: 'setpos',
        toSocketId: 'offset',
      ),
      BuiNodeLink(
        fromNodeId: 'setpos',
        fromSocketId: 'geom_out',
        toNodeId: 'grp_out',
        toSocketId: 'geom_in',
      ),
    ];
  }

  void _say(String message) {
    setState(() => _status = message);
  }

  Widget _prop(String label, Widget control, {String? keyframeId}) {
    final Widget right = keyframeId != null
        ? BuiRow(
            children: <Widget>[
              control,
              BuiDecorator(
                value: _keyframes[keyframeId] ?? false,
                tooltip: 'Animate property',
                onChanged: (bool v) {
                  setState(() {
                    _keyframes[keyframeId] = v;
                    _status = v
                        ? 'Inserted keyframe on $label'
                        : 'Cleared keyframe on $label';
                  });
                },
              ),
            ],
          )
        : control;
    return BuiSplit(
      factor: 0.4,
      left: BuiLabel(text: label, align: TextAlign.right),
      right: right,
    );
  }

  // ---------------------------------------------------------------------------
  // Page 1: Object
  // ---------------------------------------------------------------------------

  Widget _buildObjectPage(BuildContext context) {
    final panelsById = <String, Widget>{
      'transform': BuiPanel(
        key: const ValueKey<String>('obj_transform'),
        title: 'Transform',
        icon: 'OBJECT_DATA',
        children: <Widget>[
          BuiVectorField(
            label: 'Location',
            values: _location,
            axes: 'XYZ',
            suffix: ' m',
            step: 0.1,
            defaultValues: const <double>[0.0, 1.25, 0.0],
            tooltip:
                'Location of the object\nAlt+drag edits X, Y and Z together',
            onChanged: (List<double> next) {
              setState(() {
                _location = next;
                _status =
                    'Location: (${next[0].toStringAsFixed(2)}, ${next[1].toStringAsFixed(2)}, ${next[2].toStringAsFixed(2)}) m';
              });
            },
          ),
          BuiVectorField(
            label: 'Rotation',
            values: _rotation,
            axes: 'XYZ',
            suffix: '°',
            step: 5.0,
            defaultValues: const <double>[0.0, 0.0, 90.0],
            tooltip: 'Rotation in degrees',
            onChanged: (List<double> next) {
              setState(() {
                _rotation = next;
                _status =
                    'Rotation: (${next[0].toStringAsFixed(1)}°, ${next[1].toStringAsFixed(1)}°, ${next[2].toStringAsFixed(1)}°)';
              });
            },
          ),
          _prop(
            'Scale',
            BuiNumberSlider(
              value: _uniformScale,
              min: 0.0,
              max: 4.0,
              step: 0.1,
              defaultValue: 1.0,
              tooltip: 'Uniform scale',
              onChanged: (double v) {
                setState(() {
                  _uniformScale = v;
                  _progress = (v / 4.0).clamp(0.0, 1.0);
                  _status = 'Uniform Scale: ${v.toStringAsFixed(2)}';
                });
              },
            ),
            keyframeId: 'scale',
          ),
          _prop(
            'Mode',
            BuiDropdown(
              items: _modes,
              icons: _modeIcons,
              value: _modeIndex,
              defaultValue: 0,
              tooltip: 'Interaction mode',
              onChanged: (int idx) {
                setState(() {
                  _modeIndex = idx;
                  _status = 'Mode: ${_modes[idx]}';
                });
              },
            ),
            keyframeId: 'mode',
          ),
        ],
      ),
      'visibility': BuiPanel(
        key: const ValueKey<String>('obj_visibility'),
        title: 'Visibility',
        children: <Widget>[
          BuiRow(
            align: true,
            children: <Widget>[
              BuiToggle(
                value: _selectable,
                icon: 'RESTRICT_SELECT_OFF',
                tooltip: 'Selectable',
                onChanged: (bool v) => setState(() => _selectable = v),
              ),
              BuiToggle(
                value: _showInViewports,
                icon: 'HIDE_OFF',
                tooltip: 'Show in viewports',
                onChanged: (bool v) => setState(() => _showInViewports = v),
              ),
              BuiToggle(
                value: _showInRenders,
                icon: 'RESTRICT_RENDER_OFF',
                tooltip: 'Show in renders',
                onChanged: (bool v) => setState(() => _showInRenders = v),
              ),
            ],
          ),
          BuiGrid(
            columns: 2,
            children: <Widget>[
              for (var i = 0; i < _rayLabels.length; i++)
                BuiCheckbox(
                  label: _rayLabels[i],
                  value: _rayVisibility[i],
                  onChanged: (bool v) {
                    setState(() => _rayVisibility[i] = v);
                  },
                ),
            ],
          ),
          BuiPanel(
            title: 'Mask',
            children: <Widget>[
              BuiCheckbox(
                label: 'Shadow Catcher',
                value: _shadowCatcher,
                onChanged: (bool v) => setState(() => _shadowCatcher = v),
              ),
              BuiCheckbox(
                label: 'Holdout',
                value: _holdout,
                onChanged: (bool v) => setState(() => _holdout = v),
              ),
            ],
          ),
          BuiPanel(
            title: 'Motion Blur',
            headerWidgets: <Widget>[
              BuiCheckbox(
                value: _motionBlur,
                onChanged: (bool v) => setState(() => _motionBlur = v),
              ),
            ],
            children: <Widget>[
              _prop(
                'Steps',
                BuiNumberField(
                  value: _motionBlurSteps,
                  min: 1,
                  max: 7,
                  isInt: true,
                  enabled: _motionBlur,
                  onChanged: (double v) => setState(() => _motionBlurSteps = v),
                ),
                keyframeId: 'motionSteps',
              ),
            ],
          ),
        ],
      ),
      'viewport': BuiPanel(
        key: const ValueKey<String>('obj_viewport'),
        title: 'Viewport Display',
        defaultCollapsed: true,
        children: <Widget>[
          _prop(
            'Display As',
            BuiEnumRow(
              items: const <String>['Bounds', 'Wire', 'Solid', 'Textured'],
              icons: const <String>[
                'MESH_CUBE',
                'SHADING_WIRE',
                'SHADING_SOLID',
                'SHADING_TEXTURE',
              ],
              iconOnly: true,
              value: _displayAsIndex,
              onChanged: (int v) => setState(() => _displayAsIndex = v),
            ),
            keyframeId: 'displayAs',
          ),
          _prop(
            'Color',
            BuiColorSwatch(
              color: _viewportColor,
              tooltip: 'Viewport display color',
              onChanged: (Color c) => setState(() => _viewportColor = c),
            ),
            keyframeId: 'vpColor',
          ),
          _prop(
            'Shading',
            BuiEnumRow(
              items: const <String>['Flat', 'Smooth', 'Auto'],
              value: _shadingIndex,
              onChanged: (int v) => setState(() => _shadingIndex = v),
            ),
            keyframeId: 'shading',
          ),
          BuiRow(
            align: true,
            children: <Widget>[
              BuiToggle(
                label: 'X',
                value: _axisX,
                onChanged: (bool v) => setState(() => _axisX = v),
              ),
              BuiToggle(
                label: 'Y',
                value: _axisY,
                onChanged: (bool v) => setState(() => _axisY = v),
              ),
              BuiToggle(
                label: 'Z',
                value: _axisZ,
                onChanged: (bool v) => setState(() => _axisZ = v),
              ),
            ],
          ),
        ],
      ),
    };

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiIdSelector(
            items: _objectNames,
            value: _activeObject,
            icon: 'OBJECT_DATA',
            fakeUser: _objectFakeUser,
            userCount: 2,
            onChanged: (String? next) {
              setState(() {
                if (next != null &&
                    next.isNotEmpty &&
                    !_objectNames.contains(next)) {
                  final oldIdx = _activeObject != null
                      ? _objectNames.indexOf(_activeObject!)
                      : -1;
                  if (oldIdx >= 0) {
                    _objectNames[oldIdx] = next;
                  } else {
                    _objectNames.add(next);
                  }
                }
                _activeObject = next;
                _status = next != null
                    ? 'Active Object: $next'
                    : 'Unlinked Object datablock';
              });
            },
            onNew: () {
              final created = BuiIdSelector.nextDuplicateName(
                'Object',
                _objectNames,
              );
              setState(() {
                _objectNames.add(created);
                _activeObject = created;
                _status = 'Created $created';
              });
            },
            onDuplicate: (String dup) {
              setState(() {
                if (!_objectNames.contains(dup)) {
                  _objectNames.add(dup);
                }
                _activeObject = dup;
                _status = 'Duplicated Object -> $dup';
              });
            },
            onUnlink: () {
              setState(() {
                _activeObject = null;
                _status = 'Unlinked Object datablock';
              });
            },
            onFakeUserChanged: (bool v) => setState(() => _objectFakeUser = v),
          ),
          BuiPanelGroup(
            onReorder: (int oldIndex, int newIndex) {
              final prev = List<String>.of(_objectPanelOrder);
              final moved = List<String>.of(_objectPanelOrder);
              final item = moved.removeAt(oldIndex);
              moved.insert(newIndex, item);
              BuiScope.read(context).undoStack.recordChange<List<String>>(
                label: 'Reorder Object Panels',
                before: prev,
                after: moved,
                apply: (List<String> order) {
                  if (mounted) {
                    setState(() => _objectPanelOrder = List<String>.of(order));
                  }
                },
              );
              setState(() => _objectPanelOrder = moved);
            },
            children: <Widget>[
              for (final id in _objectPanelOrder) panelsById[id]!,
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 2: Modifiers
  // ---------------------------------------------------------------------------

  Widget _buildModifiersPage(BuildContext context) {
    final panelsById = <String, Widget>{
      'subdiv': BuiPanel(
        key: const ValueKey<String>('mod_subdiv'),
        title: 'Subdivision',
        icon: 'MODIFIER',
        children: <Widget>[
          BuiEnumRow(
            items: const <String>['Catmull-Clark', 'Simple'],
            value: _subdivAlgo,
            onChanged: (int v) => setState(() => _subdivAlgo = v),
          ),
          _prop(
            'Levels Viewport',
            BuiNumberField(
              value: _levelsViewport,
              min: 0,
              max: 6,
              isInt: true,
              onChanged: (double v) => setState(() => _levelsViewport = v),
            ),
            keyframeId: 'subdivVp',
          ),
          _prop(
            'Render',
            BuiNumberField(
              value: _levelsRender,
              min: 0,
              max: 6,
              isInt: true,
              onChanged: (double v) => setState(() => _levelsRender = v),
            ),
            keyframeId: 'subdivRender',
          ),
          BuiCheckbox(
            label: 'Optimal Display',
            value: _optimalDisplay,
            onChanged: (bool v) => setState(() => _optimalDisplay = v),
          ),
        ],
      ),
      'ramp': BuiPanel(
        key: const ValueKey<String>('mod_ramp'),
        title: 'Color Ramp',
        icon: 'TEXTURE',
        children: <Widget>[
          BuiColorRamp(
            stops: _rampStops,
            interpolation: _rampInterpolation,
            onChanged: (List<BuiColorStop> next) {
              setState(() => _rampStops = next);
            },
            onInterpolationChanged: (BuiRampInterpolation mode) {
              setState(() {
                _rampInterpolation = mode;
                _status = 'ColorRamp interpolation: ${mode.displayName}';
              });
            },
          ),
        ],
      ),
      'curves': BuiPanel(
        key: const ValueKey<String>('mod_curves'),
        title: 'RGB Curves',
        icon: 'CURVE_DATA',
        children: <Widget>[
          BuiCurveMapping(
            channels: const <String>['C', 'R', 'G', 'B'],
            channelPoints: _curveChannels,
            onChannelsChanged: (Map<int, List<Offset>> next) {
              setState(() => _curveChannels = next);
            },
          ),
        ],
      ),
    };

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiButton(
                text: 'Add Modifier',
                icon: 'ADD',
                onPressed: () {
                  setState(() {
                    _levelsViewport = (_levelsViewport + 1.0).clamp(0.0, 6.0);
                    _status =
                        'Subdivision Viewport Levels -> ${_levelsViewport.round()}';
                  });
                },
              ),
              BuiIconButton(
                icon: 'PREFERENCES',
                tooltip: 'Modifier options',
                onPressed: () => _say('Modifier stack options'),
              ),
            ],
          ),
          BuiPanelGroup(
            onReorder: (int oldIndex, int newIndex) {
              setState(() {
                final item = _modifierPanelOrder.removeAt(oldIndex);
                _modifierPanelOrder.insert(newIndex, item);
              });
            },
            children: <Widget>[
              for (final id in _modifierPanelOrder) panelsById[id]!,
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 3: Material
  // ---------------------------------------------------------------------------

  Widget _buildMaterialPage() {
    const previewTiles = <BuiGridItem>[
      BuiGridItem(
        label: 'Metal',
        previewColor: Color.fromRGBO(179, 184, 191, 1.0),
      ),
      BuiGridItem(
        label: 'Gold',
        previewColor: Color.fromRGBO(242, 191, 77, 1.0),
      ),
      BuiGridItem(
        label: 'Glass',
        previewColor: Color.fromRGBO(153, 217, 242, 0.85),
      ),
      BuiGridItem(
        label: 'Rubber',
        previewColor: Color.fromRGBO(38, 38, 38, 1.0),
      ),
      BuiGridItem(
        label: 'Emission',
        previewColor: Color.fromRGBO(255, 128, 51, 1.0),
      ),
      BuiGridItem(
        label: 'Wood',
        previewColor: Color.fromRGBO(128, 77, 38, 1.0),
      ),
      BuiGridItem(label: 'World', icon: 'WORLD'),
      BuiGridItem(label: 'Node', icon: 'NODE'),
    ];

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiIdSelector(
            items: _materialNames,
            value: _activeMaterial,
            icon: 'MATERIAL',
            fakeUser: _materialFakeUser,
            onChanged: (String? next) {
              setState(() {
                if (next != null &&
                    next.isNotEmpty &&
                    !_materialNames.contains(next)) {
                  _materialNames.add(next);
                }
                _activeMaterial = next;
                _status = next != null
                    ? 'Material: $next'
                    : 'Unlinked material';
              });
            },
            onNew: () {
              final next = BuiIdSelector.nextDuplicateName(
                'Material',
                _materialNames,
              );
              setState(() {
                _materialNames.add(next);
                _activeMaterial = next;
              });
            },
            onDuplicate: (String dup) {
              setState(() {
                _materialNames.add(dup);
                _activeMaterial = dup;
              });
            },
            onUnlink: () => setState(() => _activeMaterial = null),
            onFakeUserChanged: (bool v) =>
                setState(() => _materialFakeUser = v),
          ),
          BuiPanel(
            title: 'Preview',
            children: <Widget>[
              BuiGridView(
                items: previewTiles,
                selectedIndex: _selectedTileIndex,
                tileUnits: 3.6,
                rows: 2.2,
                onSelected: (int idx) {
                  final tile = previewTiles[idx];
                  setState(() {
                    _selectedTileIndex = idx;
                    if (tile.previewColor != null) {
                      _baseColor = tile.previewColor!;
                    }
                    _status = 'Selected preset: ${tile.label}';
                  });
                },
              ),
            ],
          ),
          BuiPanel(
            title: 'Surface',
            icon: 'MATERIAL',
            children: <Widget>[
              _prop(
                'Base Color',
                BuiColorSwatch(
                  color: _baseColor,
                  onChanged: (Color c) => setState(() => _baseColor = c),
                ),
                keyframeId: 'baseColor',
              ),
              _prop(
                'Emission',
                BuiColorSwatch(
                  color: _emissionColor,
                  pickerMode: BuiColorPickerMode.square,
                  tooltip: 'Square picker (SV + Hue)',
                  onChanged: (Color c) => setState(() => _emissionColor = c),
                ),
                keyframeId: 'emission',
              ),
              _prop(
                'Metallic',
                BuiNumberSlider(
                  value: _metallic,
                  min: 0.0,
                  max: 1.0,
                  step: 0.05,
                  onChanged: (double v) => setState(() => _metallic = v),
                ),
                keyframeId: 'metallic',
              ),
              _prop(
                'Roughness',
                BuiNumberSlider(
                  value: _roughness,
                  min: 0.0,
                  max: 1.0,
                  step: 0.05,
                  onChanged: (double v) => setState(() => _roughness = v),
                ),
                keyframeId: 'roughness',
              ),
              _prop(
                'IOR',
                BuiNumberField(
                  value: _ior,
                  min: 1.0,
                  max: 4.0,
                  step: 0.01,
                  onChanged: (double v) => setState(() => _ior = v),
                ),
                keyframeId: 'ior',
              ),
            ],
          ),
          BuiPanel(
            title: 'Normal',
            children: <Widget>[
              BuiRow(
                children: <Widget>[
                  BuiWeighted(
                    weight: 0,
                    child: BuiNormalBall(
                      normal: _normalVector,
                      onChanged: ((double, double, double) next) {
                        setState(() => _normalVector = next);
                      },
                    ),
                  ),
                  BuiWeighted(
                    weight: 2,
                    child: BuiColumn(
                      children: <Widget>[
                        const BuiLabel(text: 'Drag the ball to aim'),
                        const BuiLabel(text: 'the light direction.'),
                        BuiLabel(
                          text:
                              '(${_normalVector.$1.toStringAsFixed(2)}, ${_normalVector.$2.toStringAsFixed(2)}, ${_normalVector.$3.toStringAsFixed(2)})',
                          dim: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          BuiPanel(
            title: 'Histogram',
            children: <Widget>[BuiHistogram(bins: _histogramBins, channels: 3)],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 4: Outliner
  // ---------------------------------------------------------------------------

  Iterable<BuiTreeItem> _flattenTree(List<BuiTreeItem> items) sync* {
    for (final it in items) {
      yield it;
      yield* _flattenTree(it.children);
    }
  }

  List<BuiTreeItem> _updateTreeItemById(
    List<BuiTreeItem> nodes,
    String targetId,
    BuiTreeItem Function(BuiTreeItem current) transform,
  ) {
    return <BuiTreeItem>[
      for (final node in nodes)
        if (node.id == targetId)
          transform(node)
        else
          node.copyWith(
            children: _updateTreeItemById(node.children, targetId, transform),
          ),
    ];
  }

  Widget _buildOutlinerPage(BuildContext context) {
    final query = _treeFilter.trim().toLowerCase();
    final displayedRoots = query.isEmpty
        ? _treeRoots
        : _flattenTree(_treeRoots)
              .where((BuiTreeItem it) => it.label.toLowerCase().contains(query))
              .map(
                (BuiTreeItem it) =>
                    it.copyWith(children: const <BuiTreeItem>[]),
              )
              .toList(growable: false);

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiSearchField(
            value: _treeFilter,
            placeholder: 'Filter Outliner',
            tooltip: 'Filter the tree',
            onChanged: (String v) => setState(() => _treeFilter = v),
          ),
          BuiTreeView(
            roots: displayedRoots,
            selectedId: _selectedTreeId,
            rows: 9,
            columns: const <BuiTreeColumn>[
              BuiTreeColumn.hide,
              BuiTreeColumn.select,
              BuiTreeColumn.render,
            ],
            onSelected: (BuiTreeItem item) {
              setState(() {
                _selectedTreeId = item.id;
                _status = 'Selected ${item.label}';
              });
            },
            onColumnToggle: (BuiTreeItem item, String colKey, bool val) {
              setState(() {
                _treeRoots = _updateTreeItemById(_treeRoots, item.id, (cur) {
                  final nextFlags = Map<String, bool>.of(cur.flags);
                  nextFlags[colKey] = val;
                  return cur.copyWith(flags: nextFlags);
                });
                _status = '${item.label}: $colKey = $val';
              });
            },
            onRename: (BuiTreeItem item, String newLabel) {
              setState(() {
                _treeRoots = _updateTreeItemById(
                  _treeRoots,
                  item.id,
                  (cur) => cur.copyWith(label: newLabel),
                );
                _status = 'Renamed to $newLabel';
              });
            },
          ),
          BuiPanel(
            title: 'UI List',
            children: <Widget>[
              BuiListView(
                items: _uiListItems,
                selectedIndex: _selectedUiListIndex,
                rows: 5,
                icons: List<Object?>.filled(_uiListItems.length, 'OBJECT_DATA'),
                onSelected: (int idx) {
                  setState(() {
                    _selectedUiListIndex = idx;
                    _status = 'UIList selected: ${_uiListItems[idx]}';
                  });
                },
                onRename: (int idx, String newName) {
                  setState(() {
                    _uiListItems[idx] = newName;
                    _status = 'UIList renamed item to $newName';
                  });
                },
              ),
              BuiRow(
                children: <Widget>[
                  BuiIconButton(
                    icon: 'ADD',
                    emboss: true,
                    tooltip: 'Add Object',
                    onPressed: () {
                      final before = List<String>.of(_uiListItems);
                      final added =
                          'Object.${_uiListItems.length.toString().padLeft(3, '0')}';
                      final after = <String>[..._uiListItems, added];
                      BuiScope.read(
                        context,
                      ).undoStack.recordChange<List<String>>(
                        label: 'Add UIList Item',
                        before: before,
                        after: after,
                        apply: (List<String> list) {
                          if (mounted) {
                            setState(
                              () => _uiListItems = List<String>.of(list),
                            );
                          }
                        },
                      );
                      setState(() {
                        _uiListItems = after;
                        _selectedUiListIndex = after.length - 1;
                        _status = 'Added $added';
                      });
                    },
                  ),
                  BuiIconButton(
                    icon: 'REMOVE',
                    emboss: true,
                    tooltip: 'Remove Last Object',
                    enabled: _uiListItems.isNotEmpty,
                    onPressed: () {
                      if (_uiListItems.isEmpty) return;
                      final before = List<String>.of(_uiListItems);
                      final after = _uiListItems.sublist(
                        0,
                        _uiListItems.length - 1,
                      );
                      BuiScope.read(
                        context,
                      ).undoStack.recordChange<List<String>>(
                        label: 'Remove UIList Item',
                        before: before,
                        after: after,
                        apply: (List<String> list) {
                          if (mounted) {
                            setState(
                              () => _uiListItems = List<String>.of(list),
                            );
                          }
                        },
                      );
                      setState(() {
                        _uiListItems = after;
                        if (_selectedUiListIndex >= after.length) {
                          _selectedUiListIndex = after.length - 1;
                        }
                        _status = 'Removed item (${after.length} remaining)';
                      });
                    },
                  ),
                  const BuiSpacer(),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 5: Preferences
  // ---------------------------------------------------------------------------

  Future<void> _browseDirectory(
    BuildContext context, {
    required String title,
    required ValueChanged<String> onPicked,
  }) async {
    final chosen = await BuiFileDialog.selectDirectory(
      context,
      provider: _prefsFs,
      title: title,
    );
    if (chosen != null && mounted) {
      onPicked(chosen);
    }
  }

  Widget _buildPrefsPage(BuildContext context) {
    final addonFilter = _addonSearch.trim().toLowerCase();

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiPanel(
            title: 'Input',
            icon: 'PREFERENCES',
            children: <Widget>[
              _prop(
                'Search',
                BuiHotkeyField(
                  value: _searchHotkey,
                  onChanged: (String v) => setState(() => _searchHotkey = v),
                ),
              ),
              _prop(
                'Render',
                BuiHotkeyField(
                  value: _renderHotkey,
                  onChanged: (String v) => setState(() => _renderHotkey = v),
                ),
              ),
              _prop(
                'Emulate',
                BuiEnumRow(
                  items: const <String>['Off', '3 Button', 'Numpad'],
                  vertical: true,
                  value: _emulateIndex,
                  onChanged: (int v) => setState(() => _emulateIndex = v),
                ),
              ),
            ],
          ),
          BuiPanel(
            title: 'File Paths',
            children: <Widget>[
              _prop(
                'Fonts',
                BuiPathField(
                  value: _fontsPath,
                  directory: true,
                  onChanged: (String v) => setState(() => _fontsPath = v),
                  onBrowse: () {
                    unawaited(
                      _browseDirectory(
                        context,
                        title: 'Select Fonts Directory',
                        onPicked: (String p) => setState(() => _fontsPath = p),
                      ),
                    );
                  },
                ),
              ),
              _prop(
                'Textures',
                BuiPathField(
                  value: _texturesPath,
                  directory: true,
                  onChanged: (String v) => setState(() => _texturesPath = v),
                  onBrowse: () {
                    unawaited(
                      _browseDirectory(
                        context,
                        title: 'Select Textures Directory',
                        onPicked: (String p) =>
                            setState(() => _texturesPath = p),
                      ),
                    );
                  },
                ),
              ),
              _prop(
                'Temp',
                BuiTextField(
                  value: _tempDir,
                  placeholder: 'Temporary directory',
                  onChanged: (String v) => setState(() => _tempDir = v),
                ),
              ),
            ],
          ),
          BuiPanel(
            title: 'Add-ons',
            children: <Widget>[
              BuiSearchField(
                value: _addonSearch,
                placeholder: 'Search Add-ons',
                onChanged: (String v) => setState(() => _addonSearch = v),
              ),
              BuiScrollView(
                rows: 5,
                child: BuiColumn(
                  children: <Widget>[
                    for (var i = 0; i < 24; i++)
                      if (addonFilter.isEmpty ||
                          'add-on ${i.toString().padLeft(2, '0')}'.contains(
                            addonFilter,
                          ))
                        BuiCheckbox(
                          label: 'Add-on ${i.toString().padLeft(2, '0')}',
                          value: _addonEnabled[i],
                          onChanged: (bool v) =>
                              setState(() => _addonEnabled[i] = v),
                        ),
                  ],
                ),
              ),
            ],
          ),
          BuiPanel(
            title: 'Interface',
            children: <Widget>[
              BuiPopover(
                text: 'Viewport Options',
                icon: 'PREFERENCES',
                width: 240,
                childBuilder: (BuildContext popoverContext) {
                  return StatefulBuilder(
                    builder: (BuildContext ctx, StateSetter setPopoverState) {
                      return BuiColumn(
                        padding: const EdgeInsets.all(8),
                        spacing: 6,
                        children: <Widget>[
                          BuiCheckbox(
                            label: 'Show Gizmos',
                            value: _showGizmos,
                            onChanged: (bool v) {
                              setState(() => _showGizmos = v);
                              setPopoverState(() {});
                            },
                          ),
                          BuiCheckbox(
                            label: 'Show Overlays',
                            value: _showOverlays,
                            onChanged: (bool v) {
                              setState(() => _showOverlays = v);
                              setPopoverState(() {});
                            },
                          ),
                          BuiNumberSlider(
                            label: 'Opacity',
                            value: _viewportOpacity,
                            min: 0.0,
                            max: 1.0,
                            step: 0.05,
                            onChanged: (double v) {
                              setState(() => _viewportOpacity = v);
                              setPopoverState(() {});
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              BuiTabs(
                current: _prefsSubTab,
                onChanged: (int idx) => setState(() => _prefsSubTab = idx),
                tabs: <BuiTab>[
                  BuiTab(
                    label: 'Resolution',
                    content: BuiBox(
                      children: <Widget>[
                        _prop(
                          'Scale',
                          BuiNumberSlider(
                            value: _uiScaleSlider,
                            min: 0.75,
                            max: 1.5,
                            step: 0.05,
                            defaultValue: 1.0,
                            onChanged: (double v) {
                              setState(() => _uiScaleSlider = v);
                              BuiScope.read(context).setScale(v);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  BuiTab(
                    label: 'Text',
                    content: BuiBox(
                      children: <Widget>[
                        _prop(
                          'Hinting',
                          BuiDropdown(
                            items: const <String>[
                              'Auto',
                              'None',
                              'Slight',
                              'Full',
                            ],
                            value: _fontHinting,
                            onChanged: (int v) =>
                                setState(() => _fontHinting = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              BuiRow(
                children: <Widget>[
                  BuiButton(
                    text: 'Save Preferences',
                    icon: 'FILE',
                    onPressed: () => _say('Preferences saved'),
                  ),
                  const BuiButton(text: 'Disabled', enabled: false),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page 6: Geometry Nodes
  // ---------------------------------------------------------------------------

  void _spawnDemoNode(BuildContext context, {required bool isMix}) {
    final id = 'added_${_spawnedNodeCounter++}';
    final offset = Offset(
      -120.0 + (_spawnedNodeCounter * 28.0) % 160.0,
      -120.0 + (_spawnedNodeCounter * 22.0) % 90.0,
    );
    final newNode = isMix
        ? BuiGraphNode(
            id: id,
            title: 'Mix',
            nodeClass: BuiNodeClass.color,
            position: offset,
            inputs: const <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'fac',
                name: 'Factor',
                type: BuiSocketType.float,
                defaultValue: 0.5,
              ),
              BuiNodeSocket(
                id: 'a',
                name: 'A',
                type: BuiSocketType.rgba,
                defaultValue: Color(0xFF4772B3),
              ),
              BuiNodeSocket(
                id: 'b',
                name: 'B',
                type: BuiSocketType.rgba,
                defaultValue: Color(0xFFE6A23C),
              ),
            ],
            outputs: const <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'res',
                name: 'Result',
                type: BuiSocketType.rgba,
                isOutput: true,
              ),
            ],
          )
        : BuiGraphNode(
            id: id,
            title: 'Math',
            nodeClass: BuiNodeClass.converter,
            position: offset,
            inputs: const <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'v1',
                name: 'Value',
                type: BuiSocketType.float,
                defaultValue: 0.5,
              ),
              BuiNodeSocket(
                id: 'v2',
                name: 'Value',
                type: BuiSocketType.float,
                defaultValue: 1.0,
              ),
            ],
            outputs: const <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'val',
                name: 'Value',
                type: BuiSocketType.float,
                isOutput: true,
              ),
            ],
          );

    final before = List<BuiGraphNode>.of(_nodes);
    final after = <BuiGraphNode>[..._nodes, newNode];
    BuiScope.read(context).undoStack.recordChange<List<BuiGraphNode>>(
      label: 'Add ${newNode.title} Node',
      before: before,
      after: after,
      apply: (List<BuiGraphNode> list) {
        if (mounted) {
          setState(() => _nodes = List<BuiGraphNode>.of(list));
        }
      },
    );
    setState(() {
      _nodes = after;
      _status = 'Added ${newNode.title} node (${after.length} nodes)';
    });
  }

  Widget _buildNodesPage(BuildContext context) {
    return BuiArea(
      editor: _areaEditor,
      onEditorChanged: (BuiEditorType next) {
        setState(() {
          _areaEditor = next;
          _status = 'Editor: ${next.label}';
        });
      },
      headerWidgets: <Widget>[
        BuiMenuButton(
          text: 'View',
          pulldown: true,
          items: <BuiMenuItem>[
            BuiMenuItem(
              label: 'Reset Graph',
              onSelected: () {
                setState(() {
                  _nodes = _buildInitialNodes();
                  _links = _buildInitialLinks();
                  _status = 'Reset Geometry Nodes graph';
                });
              },
            ),
          ],
        ),
        BuiMenuButton(
          text: 'Select',
          pulldown: true,
          items: <BuiMenuItem>[
            BuiMenuItem(
              label: 'All',
              shortcut: 'A',
              onSelected: () {
                setState(() {
                  _nodes = <BuiGraphNode>[
                    for (final n in _nodes) n.copyWith(selected: true),
                  ];
                  _status = 'Selected all ${_nodes.length} nodes';
                });
              },
            ),
            BuiMenuItem(
              label: 'None',
              shortcut: 'Alt A',
              onSelected: () {
                setState(() {
                  _nodes = <BuiGraphNode>[
                    for (final n in _nodes) n.copyWith(selected: false),
                  ];
                  _status = 'Cleared node selection';
                });
              },
            ),
          ],
        ),
        BuiMenuButton(
          text: 'Add',
          pulldown: true,
          items: <BuiMenuItem>[
            BuiMenuItem(
              label: 'Math',
              icon: 'NODE',
              onSelected: () => _spawnDemoNode(context, isMix: false),
            ),
            BuiMenuItem(
              label: 'Mix',
              icon: 'MATERIAL',
              onSelected: () => _spawnDemoNode(context, isMix: true),
            ),
          ],
        ),
        const BuiSpacer(),
      ],
      body: BuiNodeEditor(
        nodes: _nodes,
        links: _links,
        onNodesChanged: (List<BuiGraphNode> nextNodes) {
          setState(() => _nodes = nextNodes);
        },
        onLinksChanged: (List<BuiNodeLink> nextLinks) {
          setState(() {
            _links = nextLinks;
            _status = '${nextLinks.length} links';
          });
        },
        onSocketValueChanged: (String nodeId, String socketId, Object? val) {
          setState(() {
            _status = '$nodeId.$socketId = $val';
          });
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top MenuBar & Root Build
  // ---------------------------------------------------------------------------

  BuiMenuBar _buildMenuBar(BuildContext context) {
    final scope = BuiScope.read(context);
    final recentItems = <BuiMenuItem>[
      for (final name in const <String>['robot', 'forest', 'studio'])
        BuiMenuItem(
          label: '/projects/$name.blend',
          icon: 'FILE',
          onSelected: () => _say('Opened /projects/$name.blend'),
        ),
    ];

    return BuiMenuBar(
      menus: <(String, List<BuiMenuItem>)>[
        (
          'File',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'New',
              icon: 'FILE',
              shortcut: 'Ctrl N',
              onSelected: () => _say('New file'),
            ),
            BuiMenuItem(
              label: 'Open...',
              icon: 'FILE_FOLDER',
              shortcut: 'Ctrl O',
              onSelected: () => _say('Open file...'),
            ),
            BuiMenuItem(
              label: 'Open Recent',
              shortcut: 'Shift Ctrl O',
              submenu: recentItems,
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Save',
              icon: 'FILE',
              shortcut: 'Ctrl S',
              onSelected: () => _say('Saved project'),
            ),
            BuiMenuItem(
              label: 'Save As...',
              shortcut: 'Shift Ctrl S',
              onSelected: () => _say('Save As...'),
            ),
            BuiMenuItem(
              label: 'Auto Save',
              checked: _autoSave,
              onCheckedChanged: (bool next) {
                setState(() {
                  _autoSave = next;
                  _status = 'Auto Save: ${next ? 'On' : 'Off'}';
                });
              },
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Import',
              icon: 'IMPORT',
              submenu: <BuiMenuItem>[
                BuiMenuItem(
                  label: 'glTF 2.0 (.glb/.gltf)',
                  onSelected: () => _say('Import glTF 2.0'),
                ),
                BuiMenuItem(
                  label: 'FBX (.fbx)',
                  onSelected: () => _say('Import FBX'),
                ),
                BuiMenuItem(
                  label: 'Wavefront (.obj)',
                  onSelected: () => _say('Import OBJ'),
                ),
              ],
            ),
            BuiMenuItem(
              label: 'Export',
              icon: 'EXPORT',
              submenu: <BuiMenuItem>[
                BuiMenuItem(
                  label: 'glTF 2.0 (.glb/.gltf)',
                  onSelected: () => _say('Export glTF 2.0'),
                ),
                BuiMenuItem(
                  label: 'Universal Scene Description (.usdc)',
                  onSelected: () => _say('Export USD'),
                ),
              ],
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Quit',
              shortcut: 'Ctrl Q',
              onSelected: () => _say('Quit requested'),
            ),
          ],
        ),
        (
          'Edit',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Undo',
              icon: 'LOOP_BACK',
              shortcut: 'Ctrl Z',
              enabled: scope.undoStack.canUndo,
              onSelected: () {
                final label = scope.undoStack.lastUndoLabel;
                if (scope.undoStack.undo()) {
                  _say('Undid: ${label ?? 'action'}');
                }
              },
            ),
            BuiMenuItem(
              label: 'Redo',
              icon: 'LOOP_FORWARDS',
              shortcut: 'Shift Ctrl Z',
              enabled: scope.undoStack.canRedo,
              onSelected: () {
                final label = scope.undoStack.lastRedoLabel;
                if (scope.undoStack.redo()) {
                  _say('Redid: ${label ?? 'action'}');
                }
              },
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Lock Object Modes',
              checked: _lockObjectModes,
              onCheckedChanged: (bool next) {
                setState(() => _lockObjectModes = next);
              },
            ),
            BuiMenuItem(
              label: 'Preferences...',
              icon: 'PREFERENCES',
              onSelected: () {
                setState(() {
                  _activeTab = 4;
                  _status = 'Opened Preferences tab';
                });
              },
            ),
          ],
        ),
        (
          'Render',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Render Image',
              icon: 'RENDER_STILL',
              shortcut: 'F12',
              onSelected: () {
                setState(() {
                  _progress = 1.0;
                  _status = 'Rendered still frame (100%)';
                });
              },
            ),
            BuiMenuItem(
              label: 'Render Animation',
              icon: 'RENDER_ANIMATION',
              shortcut: 'Ctrl F12',
              onSelected: () {
                setState(() {
                  _progress = 0.65;
                  _status = 'Rendering animation sequence...';
                });
              },
            ),
            const BuiMenuItem(
              label: 'View Render',
              shortcut: 'F11',
              enabled: false,
            ),
          ],
        ),
        (
          'Window',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Blender Dark Theme',
              onSelected: () {
                scope.setTheme(BuiThemeData.dark());
                _say('Theme: Blender Dark');
              },
            ),
            BuiMenuItem(
              label: 'Blender Light Theme',
              onSelected: () {
                scope.setTheme(BuiThemeData.light());
                _say('Theme: Blender Light');
              },
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Reset UI Scale (1.0x)',
              onSelected: () {
                setState(() => _uiScaleSlider = 1.0);
                scope.setScale(1.0);
                _say('UI Scale reset to 1.0x');
              },
            ),
          ],
        ),
        (
          'Help',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Manual',
              icon: 'HELP',
              onSelected: () => _say('Blender BUI Manual'),
            ),
            BuiMenuItem(
              label: 'Report a Bug',
              icon: 'ERROR',
              onSelected: () => _say('Bug tracker ready'),
            ),
          ],
        ),
      ],
      trailing: <Widget>[
        BuiIconButton(
          icon: 'PLAY',
          tooltip: 'Play animation',
          onPressed: () => _say('Playback started (24 fps)'),
        ),
        BuiIconButton(
          icon: 'SEARCH',
          tooltip: 'Search (F3)',
          onPressed: () => _say('Operator Search ($_searchHotkey)'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);

    final pieItems = <BuiPieItem?>[
      for (var i = 0; i < _modes.length; i++)
        BuiPieItem(
          label: _modes[i],
          icon: _modeIcons[i],
          onSelected: () {
            setState(() {
              _modeIndex = i;
              _status = 'Quick Favorites -> ${_modes[i]}';
            });
          },
        ),
      BuiPieItem(
        label: 'Render Image',
        icon: 'RENDER_STILL',
        onSelected: () {
          setState(() {
            _progress = 1.0;
            _status = 'Quick Favorites -> Render Image';
          });
        },
      ),
      BuiPieItem(
        label: 'Save File',
        icon: 'FILE',
        onSelected: () => _say('Quick Favorites -> Saved'),
      ),
    ];

    return BuiPieMenuTrigger(
      triggerKey: LogicalKeyboardKey.keyQ,
      title: 'Quick Favorites',
      items: pieItems,
      child: ListenableBuilder(
        listenable: scope.undoStack,
        builder: (BuildContext context, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildMenuBar(context),
              Expanded(
                child: BuiSideTabs(
                  current: _activeTab,
                  onChanged: (int next) {
                    setState(() => _activeTab = next);
                  },
                  tabs: <BuiSideTab?>[
                    BuiSideTab(
                      icon: 'OBJECT_DATA',
                      tooltip: 'Object',
                      content: _buildObjectPage(context),
                    ),
                    BuiSideTab(
                      icon: 'MODIFIER',
                      tooltip: 'Modifiers',
                      content: _buildModifiersPage(context),
                    ),
                    BuiSideTab(
                      icon: 'MATERIAL',
                      tooltip: 'Material',
                      content: _buildMaterialPage(),
                    ),
                    BuiSideTab(
                      icon: 'OUTLINER',
                      tooltip: 'Outliner',
                      content: _buildOutlinerPage(context),
                    ),
                    BuiSideTab(
                      icon: 'PREFERENCES',
                      tooltip: 'Preferences',
                      content: _buildPrefsPage(context),
                    ),
                    BuiSideTab(
                      icon: 'GEOMETRY_NODES',
                      tooltip: 'Geometry Nodes',
                      content: _buildNodesPage(context),
                    ),
                  ],
                ),
              ),
              ColoredBox(
                color: theme.headerBg,
                child: BuiColumn(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  spacing: 4,
                  children: <Widget>[
                    BuiProgressBar(
                      value: _progress,
                      text: 'Rendering ${(_progress * 100).round()}%',
                    ),
                    BuiLabel(text: _status, icon: 'INFO'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
