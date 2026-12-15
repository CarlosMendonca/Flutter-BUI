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

final List<PlaygroundRoute> nodesRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/nodes/bui-node-editor/shader-graph',
    group: 'Nodes',
    widgetName: 'BuiNodeEditor',
    title: 'Principled Shader Node Graph',
    builder: (BuildContext context) => const _NodeEditorShaderDemo(),
  ),
  PlaygroundRoute(
    path: '/nodes/bui-node-editor/geometry-nodes',
    group: 'Nodes',
    widgetName: 'BuiNodeEditor',
    title: 'Geometry Nodes Pipeline',
    builder: (BuildContext context) => const _NodeEditorGeometryDemo(),
  ),
];

class _NodeEditorShaderDemo extends StatefulWidget {
  const _NodeEditorShaderDemo();

  @override
  State<_NodeEditorShaderDemo> createState() => _NodeEditorShaderDemoState();
}

class _NodeEditorShaderDemoState extends State<_NodeEditorShaderDemo> {
  late List<BuiGraphNode> _nodes;
  late List<BuiNodeLink> _links;

  @override
  void initState() {
    super.initState();
    _nodes = const <BuiGraphNode>[
      BuiGraphNode(
        id: 'noise',
        title: 'Noise Texture',
        nodeClass: BuiNodeClass.texture,
        position: Offset(24, 56),
        width: 150,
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
        id: 'bsdf',
        title: 'Principled BSDF',
        nodeClass: BuiNodeClass.shader,
        position: Offset(220, 32),
        width: 175,
        selected: true,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'base',
            name: 'Base Color',
            type: BuiSocketType.rgba,
            defaultValue: Color(0xFF4772B3),
          ),
          BuiNodeSocket(
            id: 'metal',
            name: 'Metallic',
            type: BuiSocketType.float,
            defaultValue: 0.25,
          ),
          BuiNodeSocket(
            id: 'rough',
            name: 'Roughness',
            type: BuiSocketType.float,
            defaultValue: 0.35,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'bsdf_out',
            name: 'BSDF',
            type: BuiSocketType.shader,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'out',
        title: 'Material Output',
        nodeClass: BuiNodeClass.output,
        position: Offset(440, 68),
        width: 145,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'surface',
            name: 'Surface',
            type: BuiSocketType.shader,
          ),
        ],
      ),
    ];
    _links = const <BuiNodeLink>[
      BuiNodeLink(
        fromNodeId: 'noise',
        fromSocketId: 'fac',
        toNodeId: 'bsdf',
        toSocketId: 'rough',
      ),
      BuiNodeLink(
        fromNodeId: 'bsdf',
        fromSocketId: 'bsdf_out',
        toNodeId: 'out',
        toSocketId: 'surface',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: BuiNodeEditor(
        nodes: _nodes,
        links: _links,
        initialZoom: 0.9,
        onNodesChanged: (List<BuiGraphNode> n) => setState(() => _nodes = n),
        onLinksChanged: (List<BuiNodeLink> l) => setState(() => _links = l),
      ),
    );
  }
}

class _NodeEditorGeometryDemo extends StatefulWidget {
  const _NodeEditorGeometryDemo();

  @override
  State<_NodeEditorGeometryDemo> createState() =>
      _NodeEditorGeometryDemoState();
}

class _NodeEditorGeometryDemoState extends State<_NodeEditorGeometryDemo> {
  late List<BuiGraphNode> _nodes;
  late List<BuiNodeLink> _links;

  @override
  void initState() {
    super.initState();
    _nodes = const <BuiGraphNode>[
      BuiGraphNode(
        id: 'gin',
        title: 'Group Input',
        nodeClass: BuiNodeClass.input,
        position: Offset(24, 70),
        width: 140,
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geo',
            name: 'Geometry',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'subdiv',
        title: 'Subdivide Mesh',
        nodeClass: BuiNodeClass.geometry,
        position: Offset(210, 52),
        width: 165,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(id: 'mesh', name: 'Mesh', type: BuiSocketType.geometry),
          BuiNodeSocket(
            id: 'level',
            name: 'Level',
            type: BuiSocketType.int,
            defaultValue: 2,
          ),
        ],
        outputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'mesh_out',
            name: 'Mesh',
            type: BuiSocketType.geometry,
            isOutput: true,
          ),
        ],
      ),
      BuiGraphNode(
        id: 'gout',
        title: 'Group Output',
        nodeClass: BuiNodeClass.output,
        position: Offset(425, 70),
        width: 140,
        inputs: <BuiNodeSocket>[
          BuiNodeSocket(
            id: 'geo_in',
            name: 'Geometry',
            type: BuiSocketType.geometry,
          ),
        ],
      ),
    ];
    _links = const <BuiNodeLink>[
      BuiNodeLink(
        fromNodeId: 'gin',
        fromSocketId: 'geo',
        toNodeId: 'subdiv',
        toSocketId: 'mesh',
      ),
      BuiNodeLink(
        fromNodeId: 'subdiv',
        fromSocketId: 'mesh_out',
        toNodeId: 'gout',
        toSocketId: 'geo_in',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: EdgeInsets.zero,
      child: BuiNodeEditor(
        nodes: _nodes,
        links: _links,
        initialZoom: 0.9,
        noodleCurving: 6.0,
        onNodesChanged: (List<BuiGraphNode> n) => setState(() => _nodes = n),
        onLinksChanged: (List<BuiNodeLink> l) => setState(() => _links = l),
      ),
    );
  }
}
