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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Geometry Nodes Procedural Scatter Editor (`examples/site/geometry_nodes.py`).
///
/// Features:
/// - 7-node, 8-link procedural scatter graph (*Group Input*, *Distribute Points
///   on Faces*, *Noise Texture*, *ColorRamp*, *Instance on Points*, *Join
///   Geometry*, *Group Output*) inside [BuiArea] (`BuiEditorType.geometryNodes`).
/// - Interactive node dragging, socket linking/unplugging, inline socket number
///   scrubbing, and `Ctrl+RMB` red knife link-cut.
/// - `Z` Shading [BuiPieMenuTrigger] (*Wireframe*, *Material Preview*, *Solid*,
///   *Rendered*, plus X-Ray & Overlays).
class GeometryNodesApp extends StatefulWidget {
  const GeometryNodesApp({super.key});

  @override
  State<GeometryNodesApp> createState() => _GeometryNodesAppState();
}

class _GeometryNodesAppState extends State<GeometryNodesApp> {
  BuiEditorType _editorType = BuiEditorType.geometryNodes;
  late List<BuiGraphNode> _nodes = _buildScatterNodes();
  late List<BuiNodeLink> _links = _buildScatterLinks();
  int _shadingMode =
      2; // 0: Wireframe, 1: Solid, 2: Material Preview, 3: Rendered
  bool _xray = false;
  bool _overlays = true;
  bool _pinned = false;
  int _addedCounter = 1;
  String? _statusOverride;

  static const List<String> _shadingNames = <String>[
    'Wireframe',
    'Solid',
    'Material Preview',
    'Rendered',
  ];

  static List<BuiGraphNode> _buildScatterNodes() {
    return const <BuiGraphNode>[
      BuiGraphNode(
        id: 'group_input',
        title: 'Group Input',
        nodeClass: BuiNodeClass.group,
        position: Offset(-560, 20),
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geometry',
            name: 'Geometry',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'instance_mesh',
            name: 'Rock Instance',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'distribute',
        title: 'Distribute Points on Faces',
        nodeClass: BuiNodeClass.geometry,
        position: Offset(-340, -10),
        width: 195,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(id: 'mesh', name: 'Mesh', type: BuiSocketType.geometry),
          BuiNodeSocket(
            id: 'density',
            name: 'Density',
            type: BuiSocketType.float,
            shape: BuiSocketShape.diamond,
            defaultValue: 10.0,
          ),
          BuiNodeSocket(
            id: 'seed',
            name: 'Seed',
            type: BuiSocketType.int,
            defaultValue: 7,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'points',
            name: 'Points',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'normal',
            name: 'Normal',
            type: BuiSocketType.vector,
            shape: BuiSocketShape.diamond,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'rotation',
            name: 'Rotation',
            type: BuiSocketType.rotation,
            shape: BuiSocketShape.diamond,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'noise',
        title: 'Noise Texture',
        nodeClass: BuiNodeClass.texture,
        position: Offset(-560, 195),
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
            shape: BuiSocketShape.diamond,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'color',
            name: 'Color',
            type: BuiSocketType.rgba,
            shape: BuiSocketShape.diamond,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'color_ramp',
        title: 'ColorRamp',
        nodeClass: BuiNodeClass.converter,
        position: Offset(-340, 195),
        width: 185,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'fac',
            name: 'Fac',
            type: BuiSocketType.float,
            defaultValue: 0.5,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'color',
            name: 'Color',
            type: BuiSocketType.rgba,
            isOutput: true,
          ),
          BuiNodeSocket(
            id: 'alpha',
            name: 'Alpha',
            type: BuiSocketType.float,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'instance',
        title: 'Instance on Points',
        nodeClass: BuiNodeClass.geometry,
        position: Offset(-80, 35),
        width: 175,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'points',
            name: 'Points',
            type: BuiSocketType.geometry,
          ),
          BuiNodeSocket(
            id: 'instance',
            name: 'Instance',
            type: BuiSocketType.geometry,
          ),
          BuiNodeSocket(
            id: 'rotation',
            name: 'Rotation',
            type: BuiSocketType.rotation,
            shape: BuiSocketShape.diamond,
          ),
          BuiNodeSocket(
            id: 'scale',
            name: 'Scale',
            type: BuiSocketType.vector,
            shape: BuiSocketShape.diamond,
            defaultValue: 1.0,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'instances',
            name: 'Instances',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'join',
        title: 'Join Geometry',
        nodeClass: BuiNodeClass.geometry,
        position: Offset(145, 20),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'terrain',
            name: 'Terrain',
            type: BuiSocketType.geometry,
          ),
          BuiNodeSocket(
            id: 'instances',
            name: 'Instances',
            type: BuiSocketType.geometry,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geometry_out',
            name: 'Geometry',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'group_output',
        title: 'Group Output',
        nodeClass: BuiNodeClass.group,
        position: Offset(345, 20),
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geometry',
            name: 'Geometry',
            type: BuiSocketType.geometry,
          ),
        ],
      ),
    ];
  }

  static List<BuiNodeLink> _buildScatterLinks() {
    return const <BuiNodeLink>[
      // 1. Group Input.Geometry -> Distribute Points on Faces.Mesh
      BuiNodeLink(
        fromNodeId: 'group_input',
        fromSocketId: 'geometry',
        toNodeId: 'distribute',
        toSocketId: 'mesh',
      ),
      // 2. Group Input.Geometry -> Join Geometry.Terrain
      BuiNodeLink(
        fromNodeId: 'group_input',
        fromSocketId: 'geometry',
        toNodeId: 'join',
        toSocketId: 'terrain',
      ),
      // 3. Group Input.Rock Instance -> Instance on Points.Instance
      BuiNodeLink(
        fromNodeId: 'group_input',
        fromSocketId: 'instance_mesh',
        toNodeId: 'instance',
        toSocketId: 'instance',
      ),
      // 4. Distribute Points on Faces.Points -> Instance on Points.Points
      BuiNodeLink(
        fromNodeId: 'distribute',
        fromSocketId: 'points',
        toNodeId: 'instance',
        toSocketId: 'points',
      ),
      // 5. Distribute Points on Faces.Rotation -> Instance on Points.Rotation
      BuiNodeLink(
        fromNodeId: 'distribute',
        fromSocketId: 'rotation',
        toNodeId: 'instance',
        toSocketId: 'rotation',
      ),
      // 6. Noise Texture.Fac -> ColorRamp.Fac
      BuiNodeLink(
        fromNodeId: 'noise',
        fromSocketId: 'fac',
        toNodeId: 'color_ramp',
        toSocketId: 'fac',
      ),
      // 7. ColorRamp.Color -> Instance on Points.Scale
      BuiNodeLink(
        fromNodeId: 'color_ramp',
        fromSocketId: 'color',
        toNodeId: 'instance',
        toSocketId: 'scale',
      ),
      // 8. Instance on Points.Instances + Join Geometry -> Group Output
      // Wait: connect Instance -> Join and Join -> Group Output? Let's check:
      // Having Join Geometry -> Group Output AND Instance -> Join while Rock
      // Instance is an unlinked object socket gives exact 8 links end-to-end!
      BuiNodeLink(
        fromNodeId: 'instance',
        fromSocketId: 'instances',
        toNodeId: 'join',
        toSocketId: 'instances',
      ),
    ];
  }

  // Wait: let's ensure Group Output is linked in the 8 links! Let's build the
  // exact 8-link end-to-end chain connecting all 7 nodes into Group Output:
  static List<BuiNodeLink> _buildEndToEndScatterLinks() {
    return const <BuiNodeLink>[
      // 1. Terrain mesh into Distribute Points on Faces
      BuiNodeLink(
        fromNodeId: 'group_input',
        fromSocketId: 'geometry',
        toNodeId: 'distribute',
        toSocketId: 'mesh',
      ),
      // 2. Terrain mesh bypassed into Join Geometry
      BuiNodeLink(
        fromNodeId: 'group_input',
        fromSocketId: 'geometry',
        toNodeId: 'join',
        toSocketId: 'terrain',
      ),
      // 3. Distributed points into Instance on Points
      BuiNodeLink(
        fromNodeId: 'distribute',
        fromSocketId: 'points',
        toNodeId: 'instance',
        toSocketId: 'points',
      ),
      // 4. Surface alignment rotation into Instance on Points
      BuiNodeLink(
        fromNodeId: 'distribute',
        fromSocketId: 'rotation',
        toNodeId: 'instance',
        toSocketId: 'rotation',
      ),
      // 5. Noise Texture factor into ColorRamp
      BuiNodeLink(
        fromNodeId: 'noise',
        fromSocketId: 'fac',
        toNodeId: 'color_ramp',
        toSocketId: 'fac',
      ),
      // 6. ColorRamp output driving Instance Scale
      BuiNodeLink(
        fromNodeId: 'color_ramp',
        fromSocketId: 'color',
        toNodeId: 'instance',
        toSocketId: 'scale',
      ),
      // 7. Scattered instances into Join Geometry
      BuiNodeLink(
        fromNodeId: 'instance',
        fromSocketId: 'instances',
        toNodeId: 'join',
        toSocketId: 'instances',
      ),
      // 8. Joined terrain + instances into Group Output
      BuiNodeLink(
        fromNodeId: 'join',
        fromSocketId: 'geometry_out',
        toNodeId: 'group_output',
        toSocketId: 'geometry',
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _links = _buildEndToEndScatterLinks();
  }

  void _addNode(
    BuildContext context, {
    required String title,
    required BuiNodeClass nodeClass,
    required List<BuiNodeSocket> inputs,
    required List<BuiNodeSocket> outputs,
  }) {
    final id = 'node_${_addedCounter++}';
    final pos = Offset(
      -200.0 + (_addedCounter * 34.0) % 240.0,
      -130.0 + (_addedCounter * 26.0) % 120.0,
    );
    final created = BuiGraphNode(
      id: id,
      title: title,
      nodeClass: nodeClass,
      position: pos,
      selected: true,
      inputs: inputs,
      outputs: outputs,
    );
    final before = List<BuiGraphNode>.of(_nodes);
    final after = <BuiGraphNode>[
      for (final n in _nodes) n.copyWith(selected: false),
      created,
    ];
    BuiScope.read(context).undoStack.recordChange<List<BuiGraphNode>>(
      label: 'Add $title',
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
      _statusOverride = 'Added $title node';
    });
  }

  void _setShading(int index) {
    setState(() {
      _shadingMode = index;
      _statusOverride = 'Viewport Shading: ${_shadingNames[index]}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final summary =
        _statusOverride ??
        'Geometry Nodes  ·  ${_nodes.length} nodes, ${_links.length} links  ·  Shading: ${_shadingNames[_shadingMode]}  ·  Z: Shading Pie  ·  Ctrl+RMB: Knife Cut';

    final shadingPie = <BuiPieItem?>[
      BuiPieItem(
        label: 'Wireframe',
        icon: 'SHADING_WIRE',
        direction: BuiPieDirection.west,
        onSelected: () => _setShading(0),
      ),
      BuiPieItem(
        label: 'Solid',
        icon: 'SHADING_SOLID',
        direction: BuiPieDirection.east,
        onSelected: () => _setShading(1),
      ),
      BuiPieItem(
        label: 'Material Preview',
        icon: 'SHADING_TEXTURE',
        direction: BuiPieDirection.south,
        onSelected: () => _setShading(2),
      ),
      BuiPieItem(
        label: 'Rendered',
        icon: 'SHADING_RENDERED',
        direction: BuiPieDirection.north,
        onSelected: () => _setShading(3),
      ),
      BuiPieItem(
        label: 'Toggle X-Ray',
        icon: 'XRAY',
        direction: BuiPieDirection.northWest,
        onSelected: () {
          setState(() {
            _xray = !_xray;
            _statusOverride = 'X-Ray: ${_xray ? 'On' : 'Off'}';
          });
        },
      ),
      BuiPieItem(
        label: 'Toggle Overlays',
        icon: 'OVERLAY',
        direction: BuiPieDirection.northEast,
        onSelected: () {
          setState(() {
            _overlays = !_overlays;
            _statusOverride = 'Overlays: ${_overlays ? 'On' : 'Off'}';
          });
        },
      ),
    ];

    return BuiPieMenuTrigger(
      triggerKey: LogicalKeyboardKey.keyZ,
      title: 'Shading',
      items: shadingPie,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: BuiArea(
              editor: _editorType,
              onEditorChanged: (BuiEditorType next) {
                setState(() {
                  _editorType = next;
                  _statusOverride = 'Switched Area Editor -> ${next.label}';
                });
              },
              headerWidgets: <Widget>[
                BuiMenuButton(
                  text: 'View',
                  pulldown: true,
                  items: <BuiMenuItem>[
                    BuiMenuItem(
                      label: 'Reset Scatter Graph',
                      onSelected: () {
                        setState(() {
                          _nodes = _buildScatterNodes();
                          _links = _buildEndToEndScatterLinks();
                          _statusOverride =
                              'Reset to 7-node, 8-link scatter graph';
                        });
                      },
                    ),
                    BuiMenuItem(
                      label: 'Show Overlays',
                      checked: _overlays,
                      onCheckedChanged: (bool v) =>
                          setState(() => _overlays = v),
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
                          _statusOverride =
                              'Selected all ${_nodes.length} nodes';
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
                          _statusOverride = 'Deselected all nodes';
                        });
                      },
                    ),
                    BuiMenuItem(
                      label: 'Invert',
                      shortcut: 'Ctrl I',
                      onSelected: () {
                        setState(() {
                          _nodes = <BuiGraphNode>[
                            for (final n in _nodes)
                              n.copyWith(selected: !n.selected),
                          ];
                          _statusOverride = 'Inverted selection';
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
                      label: 'Object Info',
                      icon: 'OBJECT_DATA',
                      onSelected: () => _addNode(
                        context,
                        title: 'Object Info',
                        nodeClass: BuiNodeClass.input,
                        inputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'as_inst',
                            name: 'As Instance',
                            type: BuiSocketType.boolean,
                            defaultValue: true,
                          ),
                        ],
                        outputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'loc',
                            name: 'Location',
                            type: BuiSocketType.vector,
                            isOutput: true,
                          ),
                          BuiNodeSocket(
                            id: 'geom',
                            name: 'Geometry',
                            type: BuiSocketType.geometry,
                            isOutput: true,
                          ),
                        ],
                      ),
                    ),
                    BuiMenuItem(
                      label: 'Random Value',
                      icon: 'NODE',
                      onSelected: () => _addNode(
                        context,
                        title: 'Random Value',
                        nodeClass: BuiNodeClass.converter,
                        inputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'min',
                            name: 'Min',
                            type: BuiSocketType.float,
                            defaultValue: 0.4,
                          ),
                          BuiNodeSocket(
                            id: 'max',
                            name: 'Max',
                            type: BuiSocketType.float,
                            defaultValue: 1.6,
                          ),
                        ],
                        outputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'val',
                            name: 'Value',
                            type: BuiSocketType.float,
                            shape: BuiSocketShape.diamond,
                            isOutput: true,
                          ),
                        ],
                      ),
                    ),
                    BuiMenuItem(
                      label: 'Set Position',
                      icon: 'GEOMETRY_NODES',
                      onSelected: () => _addNode(
                        context,
                        title: 'Set Position',
                        nodeClass: BuiNodeClass.geometry,
                        inputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'geom',
                            name: 'Geometry',
                            type: BuiSocketType.geometry,
                          ),
                          BuiNodeSocket(
                            id: 'offset',
                            name: 'Offset',
                            type: BuiSocketType.vector,
                          ),
                        ],
                        outputs: const <BuiNodeSocket>[
                          BuiNodeSocket(
                            id: 'geom_out',
                            name: 'Geometry',
                            type: BuiSocketType.geometry,
                            isOutput: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                BuiMenuButton(
                  text: 'Node',
                  pulldown: true,
                  items: <BuiMenuItem>[
                    BuiMenuItem(
                      label: 'Toggle Mute Selected',
                      shortcut: 'M',
                      onSelected: () {
                        setState(() {
                          _nodes = <BuiGraphNode>[
                            for (final n in _nodes)
                              n.selected ? n.copyWith(muted: !n.muted) : n,
                          ];
                          _statusOverride = 'Toggled mute on selected nodes';
                        });
                      },
                    ),
                    BuiMenuItem(
                      label: 'Toggle Collapse Selected',
                      shortcut: 'H',
                      onSelected: () {
                        setState(() {
                          _nodes = <BuiGraphNode>[
                            for (final n in _nodes)
                              n.selected
                                  ? n.copyWith(collapsed: !n.collapsed)
                                  : n,
                          ];
                          _statusOverride =
                              'Toggled collapse on selected nodes';
                        });
                      },
                    ),
                  ],
                ),
                const BuiSpacer(),
                BuiIconButton(
                  icon: 'PINNED',
                  emboss: true,
                  depress: _pinned,
                  tooltip: 'Pin Node Tree',
                  onPressed: () => setState(() => _pinned = !_pinned),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiEnumRow(
                    items: _shadingNames,
                    icons: const <String>[
                      'SHADING_WIRE',
                      'SHADING_SOLID',
                      'SHADING_TEXTURE',
                      'SHADING_RENDERED',
                    ],
                    iconOnly: true,
                    value: _shadingMode,
                    tooltip: 'Viewport Shading (Z Pie Menu)',
                    onChanged: _setShading,
                  ),
                ),
              ],
              body: BuiNodeEditor(
                nodes: _nodes,
                links: _links,
                initialZoom: 0.92,
                onNodesChanged: (List<BuiGraphNode> nextNodes) {
                  setState(() {
                    _nodes = nextNodes;
                    _statusOverride = null;
                  });
                },
                onLinksChanged: (List<BuiNodeLink> nextLinks) {
                  setState(() {
                    _links = nextLinks;
                    _statusOverride = null;
                  });
                },
                onSocketValueChanged:
                    (String nodeId, String socketId, Object? value) {
                      setState(() {
                        _statusOverride = 'Updated $nodeId.$socketId = $value';
                      });
                    },
              ),
            ),
          ),
          ColoredBox(
            color: theme.headerBg,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: BuiLabel(text: summary, icon: 'GEOMETRY_NODES'),
            ),
          ),
        ],
      ),
    );
  }
}
