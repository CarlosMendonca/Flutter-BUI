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

final List<PlaygroundRoute> buttonsRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/buttons/bui-button/variants',
    group: 'Buttons',
    widgetName: 'BuiButton',
    title: 'Standard, Active Default & Flat',
    builder: (BuildContext context) => const _ButtonVariantsDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-button/stitched-toolbar',
    group: 'Buttons',
    widgetName: 'BuiButton',
    title: 'Stitched Operator Toolbar',
    builder: (BuildContext context) => const _ButtonToolbarDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-icon-button/flat-toolbar',
    group: 'Buttons',
    widgetName: 'BuiIconButton',
    title: 'Flat Header Icon Strip',
    builder: (BuildContext context) => const _IconButtonFlatDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-icon-button/embossed-depressed',
    group: 'Buttons',
    widgetName: 'BuiIconButton',
    title: 'Embossed & Depressed States',
    builder: (BuildContext context) => const _IconButtonEmbossedDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-popover/shading-settings',
    group: 'Buttons',
    widgetName: 'BuiPopover',
    title: 'Interactive Popover Panel',
    builder: (BuildContext context) => const _PopoverBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-popover/flat-header-popover',
    group: 'Buttons',
    widgetName: 'BuiPopover',
    title: 'Flat Area-Header Popover',
    builder: (BuildContext context) => const _PopoverHeaderDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-label/styles',
    group: 'Buttons',
    widgetName: 'BuiLabel',
    title: 'Regular, Bold, Dim & Icons',
    builder: (BuildContext context) => const _LabelStylesDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-label/alignment-and-colors',
    group: 'Buttons',
    widgetName: 'BuiLabel',
    title: 'Alignment & Status Colors',
    builder: (BuildContext context) => const _LabelColorsDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-progress-bar/determinate',
    group: 'Buttons',
    widgetName: 'BuiProgressBar',
    title: 'Determinate Render Progress',
    builder: (BuildContext context) => const _ProgressDeterminateDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-progress-bar/indeterminate',
    group: 'Buttons',
    widgetName: 'BuiProgressBar',
    title: 'Indeterminate & Custom Labels',
    builder: (BuildContext context) => const _ProgressIndeterminateDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-meter/thresholds',
    group: 'Buttons',
    widgetName: 'BuiMeter',
    title: 'Optimal / Suboptimal / Critical',
    builder: (BuildContext context) => const _MeterThresholdsDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-meter/high-optimum',
    group: 'Buttons',
    widgetName: 'BuiMeter',
    title: 'High-Optimum Telemetry Gauge',
    builder: (BuildContext context) => const _MeterHighOptimumDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-separator/horizontal-rules',
    group: 'Buttons',
    widgetName: 'BuiSeparator',
    title: 'Horizontal Rules & Factors',
    builder: (BuildContext context) => const _SeparatorHorizontalDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-separator/vertical-bar',
    group: 'Buttons',
    widgetName: 'BuiSeparator',
    title: 'Vertical Header Divider',
    builder: (BuildContext context) => const _SeparatorVerticalDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-spacer/flexible-alignment',
    group: 'Buttons',
    widgetName: 'BuiSpacer',
    title: 'Flexible Row & Header Push',
    builder: (BuildContext context) => const _SpacerFlexibleDemo(),
  ),
  PlaygroundRoute(
    path: '/buttons/bui-spacer/fixed-gaps',
    group: 'Buttons',
    widgetName: 'BuiSpacer',
    title: 'Fixed Width & Height Gaps',
    builder: (BuildContext context) => const _SpacerFixedDemo(),
  ),
];

class _ButtonVariantsDemo extends StatefulWidget {
  const _ButtonVariantsDemo();

  @override
  State<_ButtonVariantsDemo> createState() => _ButtonVariantsDemoState();
}

class _ButtonVariantsDemoState extends State<_ButtonVariantsDemo> {
  String _lastAction = 'Click any button';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _lastAction,
      child: BuiColumn(
        children: <Widget>[
          BuiButton(
            text: 'Render Image',
            icon: BuiIcons.renderStill,
            activeDefault: true,
            onPressed: () =>
                setState(() => _lastAction = 'Triggered: Render Image'),
          ),
          BuiRow(
            children: <Widget>[
              BuiButton(
                text: 'Standard',
                icon: BuiIcons.add,
                onPressed: () =>
                    setState(() => _lastAction = 'Triggered: Standard'),
              ),
              BuiButton(
                text: 'Latched',
                depress: true,
                onPressed: () =>
                    setState(() => _lastAction = 'Triggered: Latched'),
              ),
              BuiButton(
                text: 'Flat',
                emboss: false,
                onPressed: () =>
                    setState(() => _lastAction = 'Triggered: Flat'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ButtonToolbarDemo extends StatefulWidget {
  const _ButtonToolbarDemo();

  @override
  State<_ButtonToolbarDemo> createState() => _ButtonToolbarDemoState();
}

class _ButtonToolbarDemoState extends State<_ButtonToolbarDemo> {
  int _active = 0;
  static const List<String> _ops = <String>[
    'Select',
    'Move',
    'Rotate',
    'Scale',
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Active tool: ${_ops[_active]}',
      child: BuiRow(
        align: true,
        children: <Widget>[
          for (var i = 0; i < _ops.length; i++)
            BuiButton(
              text: _ops[i],
              depress: _active == i,
              onPressed: () => setState(() => _active = i),
            ),
        ],
      ),
    );
  }
}

class _IconButtonFlatDemo extends StatefulWidget {
  const _IconButtonFlatDemo();

  @override
  State<_IconButtonFlatDemo> createState() => _IconButtonFlatDemoState();
}

class _IconButtonFlatDemoState extends State<_IconButtonFlatDemo> {
  String _last = 'Hover icons for tooltips or click';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _last,
      child: BuiAreaHeader(
        children: <Widget>[
          const BuiLabel(text: 'Asset Actions', bold: true),
          const BuiSpacer(),
          BuiIconButton(
            icon: BuiIcons.add,
            tooltip: 'Add Slot',
            onPressed: () => setState(() => _last = 'Clicked Add Slot'),
          ),
          BuiIconButton(
            icon: BuiIcons.duplicate,
            tooltip: 'Duplicate',
            onPressed: () => setState(() => _last = 'Clicked Duplicate'),
          ),
          BuiIconButton(
            icon: BuiIcons.fileRefresh,
            tooltip: 'Reload',
            onPressed: () => setState(() => _last = 'Clicked Reload'),
          ),
          BuiIconButton(
            icon: BuiIcons.trash,
            tooltip: 'Delete',
            onPressed: () => setState(() => _last = 'Clicked Delete'),
          ),
        ],
      ),
    );
  }
}

class _IconButtonEmbossedDemo extends StatefulWidget {
  const _IconButtonEmbossedDemo();

  @override
  State<_IconButtonEmbossedDemo> createState() =>
      _IconButtonEmbossedDemoState();
}

class _IconButtonEmbossedDemoState extends State<_IconButtonEmbossedDemo> {
  bool _pinned = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Pinned: $_pinned',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          BuiIconButton(
            icon: BuiIcons.home,
            emboss: true,
            tooltip: 'Home',
            onPressed: () {},
          ),
          const SizedBox(width: 6),
          BuiIconButton(
            icon: _pinned ? BuiIcons.pinned : BuiIcons.unpinned,
            emboss: true,
            depress: _pinned,
            tooltip: 'Toggle Pin',
            onPressed: () => setState(() => _pinned = !_pinned),
          ),
          const SizedBox(width: 6),
          const BuiIconButton(
            icon: BuiIcons.locked,
            emboss: true,
            enabled: false,
            tooltip: 'Disabled Icon Button',
          ),
        ],
      ),
    );
  }
}

class _PopoverBasicDemo extends StatefulWidget {
  const _PopoverBasicDemo();

  @override
  State<_PopoverBasicDemo> createState() => _PopoverBasicDemoState();
}

class _PopoverBasicDemoState extends State<_PopoverBasicDemo> {
  double _cavity = 0.65;
  bool _backface = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Cavity: ${_cavity.toStringAsFixed(2)} · Backface Culling: $_backface',
      child: Center(
        child: BuiPopover(
          text: 'Viewport Shading',
          icon: BuiIcons.shadingSolid,
          width: 240,
          childBuilder: (BuildContext context) => StatefulBuilder(
            builder: (BuildContext context, StateSetter setLocal) {
              return BuiColumn(
                heading: 'Shading Options',
                children: <Widget>[
                  BuiNumberSlider(
                    label: 'Cavity Ridge',
                    value: _cavity,
                    onChanged: (double v) {
                      setLocal(() {});
                      setState(() => _cavity = v);
                    },
                  ),
                  BuiCheckbox(
                    label: 'Backface Culling',
                    value: _backface,
                    onChanged: (bool v) {
                      setLocal(() {});
                      setState(() => _backface = v);
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PopoverHeaderDemo extends StatefulWidget {
  const _PopoverHeaderDemo();

  @override
  State<_PopoverHeaderDemo> createState() => _PopoverHeaderDemoState();
}

class _PopoverHeaderDemoState extends State<_PopoverHeaderDemo> {
  bool _grid = true;
  bool _axes = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiAreaHeader(
        children: <Widget>[
          const BuiLabel(text: '3D Viewport', icon: BuiIcons.view3d),
          const BuiSpacer(),
          BuiPopover(
            text: 'Overlays',
            icon: BuiIcons.overlay,
            emboss: false,
            width: 210,
            childBuilder: (BuildContext context) => StatefulBuilder(
              builder: (BuildContext context, StateSetter setLocal) =>
                  BuiColumn(
                    heading: 'Guides',
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Floor Grid',
                        value: _grid,
                        onChanged: (bool v) {
                          setLocal(() {});
                          setState(() => _grid = v);
                        },
                      ),
                      BuiCheckbox(
                        label: 'World Axes',
                        value: _axes,
                        onChanged: (bool v) {
                          setLocal(() {});
                          setState(() => _axes = v);
                        },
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

class _LabelStylesDemo extends StatelessWidget {
  const _LabelStylesDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiLabel(text: 'Standard Blender UI Label'),
          BuiLabel(
            text: 'Bold Section Heading',
            icon: BuiIcons.sceneData,
            bold: true,
          ),
          BuiLabel(
            text: 'Dimmed secondary metadata (55% alpha)',
            icon: BuiIcons.info,
            dim: true,
          ),
        ],
      ),
    );
  }
}

class _LabelColorsDemo extends StatelessWidget {
  const _LabelColorsDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiBox(
        children: <Widget>[
          BuiLabel(text: 'Left Aligned', align: TextAlign.left),
          BuiLabel(
            text: 'Center Aligned Accent',
            align: TextAlign.center,
            color: Color(0xFF5E8FD6),
            bold: true,
          ),
          BuiLabel(
            text: 'Right Aligned Warning',
            align: TextAlign.right,
            color: Color(0xFFD69E2E),
          ),
        ],
      ),
    );
  }
}

class _ProgressDeterminateDemo extends StatefulWidget {
  const _ProgressDeterminateDemo();

  @override
  State<_ProgressDeterminateDemo> createState() =>
      _ProgressDeterminateDemoState();
}

class _ProgressDeterminateDemoState extends State<_ProgressDeterminateDemo> {
  double _progress = 0.68;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiProgressBar(value: _progress),
          BuiProgressBar(
            value: _progress,
            text: 'Baking Lightmap (${(_progress * 128).round()} / 128)',
          ),
          BuiNumberSlider(
            label: 'Simulate Progress',
            value: _progress,
            onChanged: (double v) => setState(() => _progress = v),
          ),
        ],
      ),
    );
  }
}

class _ProgressIndeterminateDemo extends StatelessWidget {
  const _ProgressIndeterminateDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiProgressBar(
            value: 0.0,
            indeterminate: true,
            text: 'Compiling Shaders…',
          ),
          BuiProgressBar(value: 0.42, text: ''),
        ],
      ),
    );
  }
}

class _MeterThresholdsDemo extends StatefulWidget {
  const _MeterThresholdsDemo();

  @override
  State<_MeterThresholdsDemo> createState() => _MeterThresholdsDemoState();
}

class _MeterThresholdsDemoState extends State<_MeterThresholdsDemo> {
  double _vram = 0.72;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          const BuiMeter(
            value: 0.35,
            low: 0.5,
            high: 0.8,
            optimum: 0.2,
            text: 'CPU Load 35% (Optimal)',
          ),
          BuiMeter(
            value: _vram,
            low: 0.5,
            high: 0.8,
            optimum: 0.2,
            text: 'VRAM ${(16 * _vram).toStringAsFixed(1)} / 16 GB',
          ),
          const BuiMeter(
            value: 0.92,
            low: 0.5,
            high: 0.8,
            optimum: 0.2,
            text: 'Thermal 92% (Critical)',
          ),
          BuiNumberSlider(
            label: 'VRAM Usage',
            value: _vram,
            onChanged: (double v) => setState(() => _vram = v),
          ),
        ],
      ),
    );
  }
}

class _MeterHighOptimumDemo extends StatelessWidget {
  const _MeterHighOptimumDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiMeter(
            value: 94,
            min: 0,
            max: 100,
            low: 40,
            high: 75,
            optimum: 95,
            text: 'Cache Hit Rate: 94%',
          ),
          BuiMeter(
            value: 58,
            min: 0,
            max: 100,
            low: 40,
            high: 75,
            optimum: 95,
            text: 'Frame Budget Margin: 58%',
          ),
          BuiMeter(
            value: 22,
            min: 0,
            max: 100,
            low: 40,
            high: 75,
            optimum: 95,
            text: 'Battery Reserve: 22%',
          ),
        ],
      ),
    );
  }
}

class _SeparatorHorizontalDemo extends StatelessWidget {
  const _SeparatorHorizontalDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiBox(
        children: <Widget>[
          BuiLabel(text: 'Top Group', bold: true),
          BuiSeparator(factor: 0.5, line: true),
          BuiLabel(text: 'Middle Group (1.0u blank spacer below)'),
          BuiSeparator(factor: 1.0, line: false),
          BuiLabel(text: 'Bottom Group', dim: true),
        ],
      ),
    );
  }
}

class _SeparatorVerticalDemo extends StatelessWidget {
  const _SeparatorVerticalDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiAreaHeader(
        children: <Widget>[
          BuiButton(text: 'Object Mode', onPressed: () {}),
          const BuiSeparator(vertical: true, line: true),
          BuiIconButton(icon: BuiIcons.shadingWire, onPressed: () {}),
          BuiIconButton(icon: BuiIcons.shadingSolid, onPressed: () {}),
          const BuiSeparator(vertical: true, line: true),
          BuiIconButton(icon: BuiIcons.overlay, onPressed: () {}),
        ],
      ),
    );
  }
}

class _SpacerFlexibleDemo extends StatelessWidget {
  const _SpacerFlexibleDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiAreaHeader(
        children: <Widget>[
          const BuiLabel(text: 'Left Title', icon: BuiIcons.sceneData),
          const BuiSpacer(),
          BuiButton(text: 'Export', icon: BuiIcons.fileTick, onPressed: () {}),
        ],
      ),
    );
  }
}

class _SpacerFixedDemo extends StatelessWidget {
  const _SpacerFixedDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiButton(text: 'A', onPressed: () {}),
              const BuiSpacer(width: 24),
              BuiButton(text: 'B (24px gap)', onPressed: () {}),
            ],
          ),
          const BuiSpacer(height: 16),
          BuiButton(text: 'Below 16px Fixed Gap', onPressed: () {}),
        ],
      ),
    );
  }
}
