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

import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

/// Available workspace presets in the interactive BUI Panels Showcase App.
enum BuiPanelsPreset {
  ide(
    id: 'ide',
    label: 'IDE Workbench',
    shortLabel: 'IDE',
    subtitle:
        'Explorer, guarded editor tabs, outline, terminal & floating notes',
    icon: BuiIcons.fileScript,
    defaultNavigationMode: BuiNavigationMode.docked,
  ),
  basic(
    id: 'basic',
    label: 'Basic Splits',
    shortLabel: 'Basic',
    subtitle:
        'Upstream basic.rs: stage/side allow rules, singleton outline & overlay canvas',
    icon: BuiIcons.workspace,
    defaultNavigationMode: BuiNavigationMode.docked,
  ),
  studio(
    id: 'studio',
    label: 'Studio 3D Layout',
    shortLabel: 'Studio 3D',
    subtitle:
        'Blender-style 3D viewport, shader nodes, outliner, timeline & floating properties',
    icon: BuiIcons.view3d,
    defaultNavigationMode: BuiNavigationMode.docked,
  ),
  freeNav(
    id: 'free-nav',
    label: 'Free Navigation Canvas',
    shortLabel: 'Free Nav',
    subtitle:
        'Spatial free-camera pan, Ctrl+scroll zoom, overview & framing history',
    icon: BuiIcons.viewPan,
    defaultNavigationMode: BuiNavigationMode.free,
  );

  const BuiPanelsPreset({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.subtitle,
    required this.icon,
    required this.defaultNavigationMode,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String subtitle;
  final BuiIconData icon;
  final BuiNavigationMode defaultNavigationMode;
}

/// Sample source file shown in the IDE Workbench preset.
class ShowcaseSourceFile {
  const ShowcaseSourceFile({
    required this.path,
    required this.name,
    required this.language,
    required this.lines,
    this.initiallyDirty = false,
  });

  final String path;
  final String name;
  final String language;
  final List<String> lines;
  final bool initiallyDirty;
}

/// Built-in files for the IDE Workbench explorer and code editor tabs.
const List<ShowcaseSourceFile> kShowcaseSourceFiles = <ShowcaseSourceFile>[
  ShowcaseSourceFile(
    path: 'lib/main.dart',
    name: 'main.dart',
    language: 'Dart',
    initiallyDirty: true,
    lines: <String>[
      "import 'package:flutter/widgets.dart';",
      "import 'package:flutter_bui/flutter_bui.dart';",
      "import 'package:flutter_bui_panels/flutter_bui_panels.dart';",
      '',
      'void main() {',
      '  final doc = BuiLayoutBuilder.createDocument(',
      '    root: BuiLayoutBuilder.row(',
      '      weights: const [1.0, 2.8, 1.1],',
      '      children: [',
      "        BuiLayoutBuilder.panel(id: 'left', views: [",
      "          BuiLayoutBuilder.view('files', id: 'files'),",
      "          BuiLayoutBuilder.view('search', id: 'search'),",
      '        ]),',
      '        BuiLayoutBuilder.stage(',
      "          child: BuiLayoutBuilder.panel(id: 'docs', views: [",
      "            BuiLayoutBuilder.view('editor', id: 'main.dart'),",
      '          ]),',
      '        ),',
      '      ],',
      '    ),',
      '  );',
      '  runApp(BuiApp(home: BuiPanelWorkspace(controller: ctrl)));',
      '}',
    ],
  ),
  ShowcaseSourceFile(
    path: 'lib/workspace.dart',
    name: 'workspace.dart',
    language: 'Dart',
    lines: <String>[
      '// Fractal dockable workspace controller with close guards.',
      'class IdeDocumentController {',
      '  IdeDocumentController(this.workspace);',
      '',
      '  final BuiPanelWorkspaceController workspace;',
      '',
      '  void openBuffer(String path) {',
      '    workspace.openView(',
      "      'editor',",
      '      options: BuiOpenViewOptions(',
      "        params: <String, Object?>{'path': path},",
      '        placement: const BuiPlacementStage(),',
      '        reuse: BuiViewReuse.params,',
      '      ),',
      '    );',
      '  }',
      '',
      '  void toggleOverview() => workspace.toggleOverview();',
      '}',
    ],
  ),
  ShowcaseSourceFile(
    path: 'lib/theme.dart',
    name: 'theme.dart',
    language: 'Dart',
    lines: <String>[
      '// Blender 5.x Dark & Light theme token bridge.',
      'BuiPanelPalette resolvePalette(BuildContext context) {',
      '  final buiTheme = BuiScope.themeOf(context);',
      '  return BuiPanelPalette.fromTheme(buiTheme);',
      '}',
      '',
      'const double kDefaultSplitGap = 6.0;',
      'const double kDefaultTabbarHeight = 32.0;',
      'const List<double> kShiftDividerSnaps = [',
      '  0.25, 1.0 / 3.0, 0.5, 2.0 / 3.0, 0.75,',
      '];',
    ],
  ),
  ShowcaseSourceFile(
    path: 'lib/camera.dart',
    name: 'camera.dart',
    language: 'Dart',
    lines: <String>[
      '// Spatial free-camera spring & momentum navigation.',
      'void focusRegion(BuiPanelWorkspaceController ctrl, String id) {',
      '  ctrl.setNavigationMode(BuiNavigationMode.free);',
      '  ctrl.framePanel(id);',
      '}',
      '',
      'void zoomViewport(BuiPanelWorkspaceController ctrl) {',
      '  ctrl.zoomCamera(0.85, 640.0, 400.0);',
      '}',
    ],
  ),
  ShowcaseSourceFile(
    path: 'test/panels_test.dart',
    name: 'panels_test.dart',
    language: 'Dart',
    lines: <String>[
      "import 'package:flutter_test/flutter_test.dart';",
      "import 'package:flutter_bui_panels/flutter_bui_panels.dart';",
      '',
      'void main() {',
      "  test('layout JSON round-trips cleanly', () {",
      '    final doc = BuiLayoutBuilder.createDocument();',
      '    final json = doc.toJsonString();',
      '    expect(BuiLayoutDocument.fromJsonString(json), doc);',
      '  });',
      '}',
    ],
  ),
  ShowcaseSourceFile(
    path: 'src/c.ts',
    name: 'c.ts',
    language: 'TypeScript',
    lines: <String>[
      '// Opened dynamically from Open View or Terminal action.',
      'export interface PanelMetrics {',
      '  readonly width: number;',
      '  readonly height: number;',
      '  readonly scale: number;',
      '}',
      '',
      'export function snapRatio(ratio: number): number {',
      '  const stops = [0.25, 1 / 3, 0.5, 2 / 3, 0.75];',
      '  return stops.reduce((a, b) =>',
      '    Math.abs(b - ratio) < Math.abs(a - ratio) ? b : a',
      '  );',
      '}',
    ],
  ),
];

/// Descriptor for an entry in the top toolbar's "Open View" dropdown.
class OpenableViewSpec {
  const OpenableViewSpec({
    required this.type,
    required this.label,
    required this.icon,
    this.title,
    this.params,
    this.placement,
  });

  final String type;
  final String label;
  final BuiIconData icon;
  final String? title;
  final Object? params;
  final BuiPanelPlacement? placement;
}

/// Builds the default [BuiLayoutDocument] for [preset].
BuiLayoutDocument buildPresetDocument(
  BuiPanelsPreset preset, {
  bool includeFloatingPalette = true,
}) {
  switch (preset) {
    case BuiPanelsPreset.ide:
      return BuiLayoutBuilder.createDocument(
        version: '2',
        root: BuiLayoutBuilder.row(
          id: 'ide-root',
          weights: const <double>[1.05, 2.75, 1.15],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.column(
              id: 'ide-left-col',
              weights: const <double>[1.65, 1.0],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.panel(
                  id: 'left',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view('files', id: 'files', title: 'Files'),
                    BuiLayoutBuilder.view(
                      'search',
                      id: 'search',
                      title: 'Search',
                    ),
                  ],
                ),
                BuiLayoutBuilder.panel(
                  id: 'outline-panel',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'outline',
                      id: 'outline',
                      title: 'Outline',
                    ),
                    BuiLayoutBuilder.view(
                      'locked',
                      id: 'locked',
                      title: 'Locked',
                    ),
                  ],
                ),
              ],
            ),
            BuiLayoutBuilder.column(
              id: 'ide-center-col',
              weights: const <double>[2.35, 1.0],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.stage(
                  id: 'stage',
                  child: BuiLayoutBuilder.panel(
                    id: 'docs',
                    views: <BuiViewSpec>[
                      BuiLayoutBuilder.view(
                        'editor',
                        id: 'lib/main.dart',
                        title: 'main.dart',
                        params: const <String, Object?>{
                          'path': 'lib/main.dart',
                          'name': 'main.dart',
                        },
                      ),
                      BuiLayoutBuilder.view(
                        'editor',
                        id: 'lib/workspace.dart',
                        title: 'workspace.dart',
                        params: const <String, Object?>{
                          'path': 'lib/workspace.dart',
                          'name': 'workspace.dart',
                        },
                      ),
                      BuiLayoutBuilder.view(
                        'editor',
                        id: 'lib/theme.dart',
                        title: 'theme.dart',
                        params: const <String, Object?>{
                          'path': 'lib/theme.dart',
                          'name': 'theme.dart',
                        },
                      ),
                    ],
                  ),
                ),
                BuiLayoutBuilder.panel(
                  id: 'bottom',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'terminal',
                      id: 'terminal',
                      title: 'Terminal',
                    ),
                    BuiLayoutBuilder.view(
                      'problems',
                      id: 'problems',
                      title: 'Diagnostics',
                    ),
                  ],
                ),
              ],
            ),
            BuiLayoutBuilder.panel(
              id: 'right',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view(
                  'inspector',
                  id: 'inspector',
                  title: 'Inspector',
                ),
                BuiLayoutBuilder.view(
                  'shortcuts',
                  id: 'shortcuts',
                  title: 'Keymap',
                ),
              ],
            ),
          ],
        ),
        floating: <BuiFloatSpec>[
          if (includeFloatingPalette)
            BuiLayoutBuilder.float(
              layer: BuiFloatingLayer.overlay,
              rect: const BuiPanelRect(x: 0.56, y: 0.52, w: 0.28, h: 0.34),
              panel: BuiLayoutBuilder.panel(
                id: 'notes-float',
                views: <BuiViewSpec>[
                  BuiLayoutBuilder.view(
                    'notes',
                    id: 'notes',
                    title: 'Command & Notes',
                  ),
                ],
              ),
            ),
        ],
      );

    case BuiPanelsPreset.basic:
      // Faithful recreation of BUI/addons/bui-panels/examples/basic.rs
      return BuiLayoutBuilder.createDocument(
        version: '1',
        root: BuiLayoutBuilder.row(
          id: 'basic-root',
          weights: const <double>[1.0, 2.8, 1.2],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.panel(
              id: 'left',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view('files', id: 'files', title: 'Files'),
                BuiLayoutBuilder.view('search', id: 'search', title: 'Search'),
              ],
            ),
            BuiLayoutBuilder.stage(
              id: 'stage',
              child: BuiLayoutBuilder.panel(
                id: 'docs',
                views: <BuiViewSpec>[
                  BuiLayoutBuilder.view(
                    'basic-editor',
                    id: 'a',
                    params: const <String, Object?>{'name': 'a.ts'},
                  ),
                  BuiLayoutBuilder.view(
                    'basic-editor',
                    id: 'b',
                    params: const <String, Object?>{'name': 'b.ts'},
                  ),
                  BuiLayoutBuilder.view(
                    'basic-editor',
                    id: 'new',
                    params: const <String, Object?>{'name': 'new.ts'},
                  ),
                ],
              ),
            ),
            BuiLayoutBuilder.column(
              id: 'basic-right-col',
              weights: const <double>[1.2, 1.0],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.panel(
                  id: 'right',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'basic-outline',
                      id: 'outline',
                      title: 'Outline',
                    ),
                    BuiLayoutBuilder.view(
                      'locked',
                      id: 'locked',
                      title: 'Locked',
                    ),
                  ],
                ),
                BuiLayoutBuilder.panel(
                  id: 'tools',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view('map', id: 'map', title: 'Map'),
                    BuiLayoutBuilder.view(
                      'canvas',
                      id: 'canvas',
                      title: 'Canvas',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

    case BuiPanelsPreset.studio:
      return BuiLayoutBuilder.createDocument(
        version: '1',
        root: BuiLayoutBuilder.row(
          id: 'studio-root',
          weights: const <double>[1.0, 2.85, 1.15],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.column(
              id: 'studio-left',
              weights: const <double>[1.3, 1.0],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.panel(
                  id: 'outliner-panel',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'outliner',
                      id: 'scene-outliner',
                      title: 'Outliner',
                    ),
                    BuiLayoutBuilder.view(
                      'assets',
                      id: 'asset-shelf',
                      title: 'Assets',
                    ),
                  ],
                ),
                BuiLayoutBuilder.panel(
                  id: 'layers-panel',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'render-log',
                      id: 'render-log',
                      title: 'Render Log',
                    ),
                  ],
                ),
              ],
            ),
            BuiLayoutBuilder.column(
              id: 'studio-center',
              weights: const <double>[2.6, 1.0],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.stage(
                  id: 'stage',
                  child: BuiLayoutBuilder.row(
                    id: 'studio-stage-split',
                    weights: const <double>[1.65, 1.0],
                    children: <BuiLayoutSpec>[
                      BuiLayoutBuilder.panel(
                        id: 'viewport-panel',
                        views: <BuiViewSpec>[
                          BuiLayoutBuilder.view(
                            'viewport3d',
                            id: 'viewport-3d',
                            title: '3D Viewport',
                          ),
                          BuiLayoutBuilder.view(
                            'uv-editor',
                            id: 'uv-editor',
                            title: 'UV Editor',
                          ),
                        ],
                      ),
                      BuiLayoutBuilder.panel(
                        id: 'shader-panel',
                        views: <BuiViewSpec>[
                          BuiLayoutBuilder.view(
                            'shader-nodes',
                            id: 'shader-nodes',
                            title: 'Shader Nodes',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                BuiLayoutBuilder.panel(
                  id: 'timeline-panel',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'timeline',
                      id: 'timeline',
                      title: 'Timeline',
                    ),
                    BuiLayoutBuilder.view(
                      'terminal',
                      id: 'studio-console',
                      title: 'Python Console',
                    ),
                  ],
                ),
              ],
            ),
            BuiLayoutBuilder.panel(
              id: 'properties-panel',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view(
                  'studio-properties',
                  id: 'studio-properties',
                  title: 'Properties',
                ),
                BuiLayoutBuilder.view(
                  'inspector',
                  id: 'studio-inspector',
                  title: 'Workspace',
                ),
              ],
            ),
          ],
        ),
        floating: <BuiFloatSpec>[
          BuiLayoutBuilder.float(
            layer: BuiFloatingLayer.overlay,
            rect: const BuiPanelRect(x: 0.42, y: 0.54, w: 0.28, h: 0.31),
            panel: BuiLayoutBuilder.panel(
              id: 'floating-props',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view(
                  'quick-tools',
                  id: 'quick-tools',
                  title: 'Quick Properties',
                ),
              ],
            ),
          ),
        ],
      );

    case BuiPanelsPreset.freeNav:
      return BuiLayoutBuilder.createDocument(
        version: '1',
        root: BuiLayoutBuilder.column(
          id: 'freenav-root',
          weights: const <double>[1.25, 1.0],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.row(
              id: 'freenav-top',
              weights: const <double>[1.05, 1.75, 1.05],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.panel(
                  id: 'nav-hub',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'camera-hub',
                      id: 'camera-hub',
                      title: 'Camera Controls',
                    ),
                  ],
                ),
                BuiLayoutBuilder.stage(
                  id: 'stage',
                  child: BuiLayoutBuilder.panel(
                    id: 'canvas-stage',
                    views: <BuiViewSpec>[
                      BuiLayoutBuilder.view(
                        'fractal-stage',
                        id: 'fractal-stage',
                        title: 'Spatial Stage',
                      ),
                      BuiLayoutBuilder.view(
                        'viewport3d',
                        id: 'free-viewport',
                        title: '3D Reference',
                      ),
                    ],
                  ),
                ),
                BuiLayoutBuilder.panel(
                  id: 'nav-telemetry',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'inspector',
                      id: 'camera-telemetry',
                      title: 'Camera Telemetry',
                    ),
                  ],
                ),
              ],
            ),
            BuiLayoutBuilder.row(
              id: 'freenav-bottom',
              weights: const <double>[1.2, 1.2, 1.2],
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.panel(
                  id: 'zone-alpha',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'zone-card',
                      id: 'zone-alpha-view',
                      title: 'Zone A · Layout Tree',
                      params: const <String, Object?>{
                        'zone': 'A',
                        'subtitle': 'Split weights & normalized world space',
                        'accentIndex': 0,
                      },
                    ),
                  ],
                ),
                BuiLayoutBuilder.panel(
                  id: 'zone-beta',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'zone-card',
                      id: 'zone-beta-view',
                      title: 'Zone B · Spring Camera',
                      params: const <String, Object?>{
                        'zone': 'B',
                        'subtitle': 'Critically damped pan, zoom & framing',
                        'accentIndex': 1,
                      },
                    ),
                  ],
                ),
                BuiLayoutBuilder.panel(
                  id: 'zone-gamma',
                  views: <BuiViewSpec>[
                    BuiLayoutBuilder.view(
                      'zone-card',
                      id: 'zone-gamma-view',
                      title: 'Zone C · Directional Focus',
                      params: const <String, Object?>{
                        'zone': 'C',
                        'subtitle': '2D geometric left/right/up/down jumps',
                        'accentIndex': 2,
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        floating: <BuiFloatSpec>[
          BuiLayoutBuilder.float(
            layer: BuiFloatingLayer.overlay,
            rect: const BuiPanelRect(x: 0.68, y: 0.58, w: 0.29, h: 0.35),
            panel: BuiLayoutBuilder.panel(
              id: 'minimap-float',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view(
                  'minimap',
                  id: 'camera-minimap',
                  title: 'World Minimap',
                ),
              ],
            ),
          ),
        ],
      );
  }
}

/// Views offered in the top toolbar's "Open View" dropdown menu.
List<OpenableViewSpec> openableViewsForPreset(BuiPanelsPreset preset) {
  switch (preset) {
    case BuiPanelsPreset.ide:
      return const <OpenableViewSpec>[
        OpenableViewSpec(
          type: 'editor',
          label: 'Open src/c.ts (Stage)',
          icon: BuiIcons.fileText,
          title: 'c.ts',
          params: <String, Object?>{'path': 'src/c.ts', 'name': 'c.ts'},
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'editor',
          label: 'Open lib/camera.dart (Stage)',
          icon: BuiIcons.fileScript,
          title: 'camera.dart',
          params: <String, Object?>{
            'path': 'lib/camera.dart',
            'name': 'camera.dart',
          },
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'notes',
          label: 'Floating Command & Notes',
          icon: BuiIcons.window,
          title: 'Command & Notes',
          placement: BuiPlacementFloat(),
        ),
        OpenableViewSpec(
          type: 'terminal',
          label: 'New Terminal',
          icon: BuiIcons.console,
          title: 'Terminal',
          placement: BuiPlacementSide(),
        ),
        OpenableViewSpec(
          type: 'inspector',
          label: 'Workspace Inspector',
          icon: BuiIcons.properties,
          title: 'Inspector',
          placement: BuiPlacementSide(),
        ),
      ];
    case BuiPanelsPreset.basic:
      return const <OpenableViewSpec>[
        OpenableViewSpec(
          type: 'basic-editor',
          label: 'Editor Tab (Stage)',
          icon: BuiIcons.fileText,
          params: <String, Object?>{'name': 'extra.ts'},
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'basic-outline',
          label: 'Outline (Singleton)',
          icon: BuiIcons.outliner,
          title: 'Outline',
        ),
        OpenableViewSpec(
          type: 'map',
          label: 'Map (Min 480x320)',
          icon: BuiIcons.grid,
          title: 'Map',
          placement: BuiPlacementSide(),
        ),
        OpenableViewSpec(
          type: 'canvas',
          label: 'Canvas (Overlay Tabbar)',
          icon: BuiIcons.imageData,
          title: 'Canvas',
          placement: BuiPlacementFloat(),
        ),
      ];
    case BuiPanelsPreset.studio:
      return const <OpenableViewSpec>[
        OpenableViewSpec(
          type: 'viewport3d',
          label: '3D Viewport (Stage)',
          icon: BuiIcons.view3d,
          title: '3D Viewport',
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'shader-nodes',
          label: 'Shader Node Editor',
          icon: BuiIcons.nodetree,
          title: 'Shader Nodes',
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'quick-tools',
          label: 'Floating Quick Properties',
          icon: BuiIcons.properties,
          title: 'Quick Properties',
          placement: BuiPlacementFloat(),
        ),
        OpenableViewSpec(
          type: 'timeline',
          label: 'Timeline',
          icon: BuiIcons.time,
          title: 'Timeline',
          placement: BuiPlacementSide(),
        ),
      ];
    case BuiPanelsPreset.freeNav:
      return const <OpenableViewSpec>[
        OpenableViewSpec(
          type: 'fractal-stage',
          label: 'Spatial Stage Tab',
          icon: BuiIcons.viewPan,
          title: 'Spatial Stage',
          placement: BuiPlacementStage(),
        ),
        OpenableViewSpec(
          type: 'minimap',
          label: 'Floating World Minimap',
          icon: BuiIcons.grid,
          title: 'World Minimap',
          placement: BuiPlacementFloat(),
        ),
        OpenableViewSpec(
          type: 'zone-card',
          label: 'New Spatial Zone',
          icon: BuiIcons.workspace,
          title: 'Zone D · Custom',
          params: <String, Object?>{
            'zone': 'D',
            'subtitle': 'Dynamically added pane in free camera space',
            'accentIndex': 0,
          },
          placement: BuiPlacementSide(),
        ),
      ];
  }
}
