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

const String _kStudioSvg = '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <polygon points="60,12 106,38 106,84 60,108 14,84 14,38" fill="#4772B3" fill-opacity="0.32" stroke="#5E8FD6" stroke-width="3"/>
  <polyline points="14,38 60,64 106,38" fill="none" stroke="#E6E6E6" stroke-width="2.5"/>
  <line x1="60" y1="64" x2="60" y2="108" stroke="#E6E6E6" stroke-width="2.5"/>
  <circle cx="60" cy="64" r="6" fill="#F2C94C"/>
</svg>
''';

final List<PlaygroundRoute> mediaCanvasRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/media-and-canvas/bui-image/sanitized-svg',
    group: 'Media & Canvas',
    widgetName: 'BuiImage',
    title: 'Sanitized Inline SVG Viewer',
    builder: (BuildContext context) => const _ImageSvgDemo(),
  ),
  PlaygroundRoute(
    path: '/media-and-canvas/bui-image/checkerboard-tint',
    group: 'Media & Canvas',
    widgetName: 'BuiImage',
    title: 'Alpha Checkerboard & Tint',
    builder: (BuildContext context) => const _ImageCheckerboardDemo(),
  ),
  PlaygroundRoute(
    path: '/media-and-canvas/bui-video/procedural-transport',
    group: 'Media & Canvas',
    widgetName: 'BuiVideo',
    title: 'Procedural Cycles Turntable & Transport',
    builder: (BuildContext context) => const _VideoTransportDemo(),
  ),
  PlaygroundRoute(
    path: '/media-and-canvas/bui-video/frameless-preview',
    group: 'Media & Canvas',
    widgetName: 'BuiVideo',
    title: 'Frameless Viewport Monitor',
    builder: (BuildContext context) => const _VideoFramelessDemo(),
  ),
  PlaygroundRoute(
    path: '/media-and-canvas/bui-canvas/interactive-shapes',
    group: 'Media & Canvas',
    widgetName: 'BuiCanvas',
    title: 'Draggable Retained-Mode Shapes',
    builder: (BuildContext context) => const _CanvasShapesDemo(),
  ),
  PlaygroundRoute(
    path: '/media-and-canvas/bui-canvas/blueprint-grid',
    group: 'Media & Canvas',
    widgetName: 'BuiCanvas',
    title: 'Grid & Dashed Vector Overlay',
    builder: (BuildContext context) => const _CanvasGridDemo(),
  ),
];

class _ImageSvgDemo extends StatelessWidget {
  const _ImageSvgDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      status:
          'BuiImage.svg sanitizes DTDs, scripts, and foreignObject tags before rendering',
      child: Center(
        child: BuiImage.svg(
          _kStudioSvg,
          width: 140,
          height: 140,
          borderRadius: 6,
          semanticLabel: 'Isometric studio cube wireframe',
        ),
      ),
    );
  }
}

class _ImageCheckerboardDemo extends StatefulWidget {
  const _ImageCheckerboardDemo();

  @override
  State<_ImageCheckerboardDemo> createState() => _ImageCheckerboardDemoState();
}

class _ImageCheckerboardDemoState extends State<_ImageCheckerboardDemo> {
  bool _checkerboard = true;
  bool _tinted = false;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiCheckbox(
                label: 'Alpha Checkerboard',
                value: _checkerboard,
                onChanged: (bool v) => setState(() => _checkerboard = v),
              ),
              BuiCheckbox(
                label: 'Amber Tint',
                value: _tinted,
                onChanged: (bool v) => setState(() => _tinted = v),
              ),
            ],
          ),
          Center(
            child: BuiImage.svg(
              _kStudioSvg,
              width: 132,
              height: 132,
              showCheckerboard: _checkerboard,
              borderRadius: 6,
              tintColor: _tinted ? const Color(0xFFD69E2E) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoTransportDemo extends StatefulWidget {
  const _VideoTransportDemo();

  @override
  State<_VideoTransportDemo> createState() => _VideoTransportDemoState();
}

class _VideoTransportDemoState extends State<_VideoTransportDemo> {
  late final BuiProceduralVideoController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiProceduralVideoController(
      title: 'Cycles Turntable Preview',
      duration: const Duration(seconds: 12),
      autoPlay: false,
      looping: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiVideo(
        controller: _controller,
        showControls: true,
        semanticLabel: 'Procedural Cycles Turntable',
      ),
    );
  }
}

class _VideoFramelessDemo extends StatefulWidget {
  const _VideoFramelessDemo();

  @override
  State<_VideoFramelessDemo> createState() => _VideoFramelessDemoState();
}

class _VideoFramelessDemoState extends State<_VideoFramelessDemo> {
  late final BuiProceduralVideoController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiProceduralVideoController(
      title: 'Monitor Feed (No Transport Bar)',
      duration: const Duration(seconds: 8),
      autoPlay: false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: Column(
        children: <Widget>[
          Expanded(
            child: BuiVideo(
              controller: _controller,
              showControls: false,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          BuiRow(
            children: <Widget>[
              BuiButton(
                text: 'Play / Pause',
                icon: BuiIcons.play,
                onPressed: () => _controller.togglePlayPause(),
              ),
              BuiButton(
                text: 'Jump to 50%',
                onPressed: () => _controller.seekTo(const Duration(seconds: 4)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CanvasShapesDemo extends StatefulWidget {
  const _CanvasShapesDemo();

  @override
  State<_CanvasShapesDemo> createState() => _CanvasShapesDemoState();
}

class _CanvasShapesDemoState extends State<_CanvasShapesDemo> {
  late final BuiCanvasController _controller;
  String _status = 'Drag any shape across the retained-mode BuiCanvas';

  @override
  void initState() {
    super.initState();
    _controller = BuiCanvasController();
    _controller.addItem(
      BuiCanvasItem(
        id: 1,
        shape: BuiCanvasShapeType.roundRect,
        bounds: const Rect.fromLTWH(36, 40, 120, 68),
        cornerRadius: 8,
        fillColor: const Color(0xCC4772B3),
        strokeColor: const Color(0xFFE6E6E6),
        strokeWidth: 1.5,
      ),
    );
    _controller.addItem(
      BuiCanvasItem(
        id: 2,
        shape: BuiCanvasShapeType.oval,
        bounds: const Rect.fromLTWH(210, 62, 86, 86),
        fillColor: const Color(0xCCD69E2E),
        strokeColor: const Color(0xFFFFFFFF),
        strokeWidth: 1.5,
      ),
    );
    _controller.addItem(
      BuiCanvasItem(
        id: 3,
        shape: BuiCanvasShapeType.text,
        bounds: const Rect.fromLTWH(46, 64, 100, 24),
        text: 'Drag Me',
        fontSize: 13,
        fillColor: const Color(0xFFFFFFFF),
        zIndex: 2,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: BuiCanvas(
              controller: _controller,
              showGrid: true,
              onItemDrag: (BuiCanvasItem item, Offset pos, Offset delta) {
                if (item.bounds != null) {
                  _controller.addItem(
                    item.copyWith(bounds: item.bounds!.shift(delta)),
                  );
                  setState(
                    () => _status =
                        'Moved item #${item.id} (${item.shape.name}) to (${pos.dx.round()}, ${pos.dy.round()})',
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 6),
          BuiLabel(text: _status, icon: BuiIcons.info, dim: true),
        ],
      ),
    );
  }
}

class _CanvasGridDemo extends StatefulWidget {
  const _CanvasGridDemo();

  @override
  State<_CanvasGridDemo> createState() => _CanvasGridDemoState();
}

class _CanvasGridDemoState extends State<_CanvasGridDemo> {
  late final BuiCanvasController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiCanvasController();
    _controller.addItem(
      BuiCanvasItem(
        id: 1,
        shape: BuiCanvasShapeType.polyline,
        points: const <Offset>[
          Offset(30, 140),
          Offset(110, 60),
          Offset(210, 120),
          Offset(320, 45),
        ],
        strokeColor: const Color(0xFF5E8FD6),
        strokeWidth: 2.2,
        dashPattern: const <double>[6, 4],
      ),
    );
    _controller.addItem(
      BuiCanvasItem(
        id: 2,
        shape: BuiCanvasShapeType.polygon,
        points: const <Offset>[
          Offset(150, 130),
          Offset(220, 150),
          Offset(195, 195),
          Offset(135, 180),
        ],
        fillColor: const Color(0x552E8B57),
        strokeColor: const Color(0xFF2E8B57),
        strokeWidth: 1.5,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      child: BuiCanvas(
        controller: _controller,
        showGrid: true,
        borderRadius: 6,
      ),
    );
  }
}
