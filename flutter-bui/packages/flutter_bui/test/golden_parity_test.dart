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

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildBlenderShowcaseSheet({
  required GlobalKey boundaryKey,
  required BuiThemeData theme,
}) {
  return BuiApp(
    theme: theme,
    scale: 1.0,
    animationsEnabled: false,
    home: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: boundaryKey,
        child: ColoredBox(
          color: theme.regionBg,
          child: SizedBox(
            width: 960,
            height: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // 1. BuiMenuBar
                BuiMenuBar(
                  menus: <(String, List<BuiMenuItem>)>[
                    (
                      'File',
                      <BuiMenuItem>[
                        BuiMenuItem(label: 'New', onSelected: () {}),
                        BuiMenuItem(label: 'Open...', onSelected: () {}),
                      ],
                    ),
                    (
                      'Edit',
                      <BuiMenuItem>[
                        BuiMenuItem(label: 'Undo', onSelected: () {}),
                      ],
                    ),
                    (
                      'Render',
                      <BuiMenuItem>[
                        BuiMenuItem(label: 'Render Image', onSelected: () {}),
                      ],
                    ),
                    (
                      'Window',
                      <BuiMenuItem>[
                        BuiMenuItem(
                          label: 'Toggle Fullscreen',
                          onSelected: () {},
                        ),
                      ],
                    ),
                    (
                      'Help',
                      <BuiMenuItem>[
                        BuiMenuItem(label: 'Manual', onSelected: () {}),
                      ],
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // Left Column: Panel + Stitched NumberFields & NumberSliders + VectorField + Choices + Swatch + NormalBall + ListView
                        SizedBox(
                          width: 284,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              // 2. BuiPanel
                              BuiPanel(
                                title: 'Transform & Shading',
                                icon: BuiIcons.objectData,
                                children: <Widget>[
                                  // 3. BuiColumn(align: true) stitched BuiNumberFields + BuiNumberSliders
                                  BuiColumn(
                                    align: true,
                                    children: <Widget>[
                                      BuiNumberField(
                                        label: 'Samples',
                                        value: 128,
                                        min: 1,
                                        max: 4096,
                                        isInt: true,
                                        onChanged: (_) {},
                                      ),
                                      BuiNumberField(
                                        label: 'Bounces',
                                        value: 12,
                                        min: 0,
                                        max: 64,
                                        isInt: true,
                                        onChanged: (_) {},
                                      ),
                                      BuiNumberSlider(
                                        label: 'Roughness',
                                        value: 0.35,
                                        min: 0.0,
                                        max: 1.0,
                                        onChanged: (_) {},
                                      ),
                                      BuiNumberSlider(
                                        label: 'Metallic',
                                        value: 0.80,
                                        min: 0.0,
                                        max: 1.0,
                                        onChanged: (_) {},
                                      ),
                                    ],
                                  ),
                                  // 4. BuiVectorField
                                  BuiVectorField(
                                    label: 'Location',
                                    axes: 'XYZ',
                                    values: const <double>[1.25, -0.50, 2.00],
                                    suffix: ' m',
                                    onChanged: (_) {},
                                  ),
                                  BuiRow(
                                    children: <Widget>[
                                      // 5. BuiCheckbox
                                      BuiCheckbox(
                                        label: 'Motion Blur',
                                        value: true,
                                        onChanged: (_) {},
                                      ),
                                      // 6. BuiToggle
                                      BuiToggle(
                                        label: 'Denoise',
                                        icon: BuiIcons.shadingRendered,
                                        value: true,
                                        onChanged: (_) {},
                                      ),
                                    ],
                                  ),
                                  // 7. BuiEnumRow
                                  BuiEnumRow(
                                    items: const <String>[
                                      'Solid',
                                      'Material',
                                      'Rendered',
                                    ],
                                    value: 2,
                                    onChanged: (_) {},
                                  ),
                                  // 8. BuiDropdown
                                  BuiDropdown(
                                    label: 'Engine',
                                    items: const <String>[
                                      'EEVEE Next',
                                      'Cycles',
                                      'Workbench',
                                    ],
                                    value: 1,
                                    onChanged: (_) {},
                                  ),
                                  // 9. BuiColorSwatch
                                  BuiColorSwatch(
                                    label: 'Base Color',
                                    color: const Color(0xFF4C8BF5),
                                    onChanged: (_) {},
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              BuiPanel(
                                title: 'Lighting & Render Layers',
                                icon: BuiIcons.lightSun,
                                children: <Widget>[
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      // 12. BuiNormalBall
                                      BuiNormalBall(
                                        label: 'Sun Dir',
                                        normal: const (0.36, 0.42, 0.83),
                                        sizeUnits: 3.6,
                                        onChanged: (_) {},
                                      ),
                                      const SizedBox(width: 8),
                                      // 13. BuiListView
                                      Expanded(
                                        child: BuiListView(
                                          items: const <String>[
                                            'ViewLayer',
                                            'Cryptomatte',
                                            'AO Pass',
                                            'Mist Pass',
                                          ],
                                          icons: const <Object?>[
                                            BuiIcons.renderlayers,
                                            BuiIcons.renderlayers,
                                            BuiIcons.renderlayers,
                                            BuiIcons.renderlayers,
                                          ],
                                          selectedIndex: 0,
                                          rows: 3.4,
                                          resizable: false,
                                          onSelected: (_) {},
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Center Column: ColorRamp + CurveMapping + Outliner TreeView
                        SizedBox(
                          width: 300,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              BuiPanel(
                                title: 'Color Ramp & Tone Curve',
                                icon: BuiIcons.color,
                                children: <Widget>[
                                  // 10. BuiColorRamp
                                  BuiColorRamp(
                                    interpolation: BuiRampInterpolation.ease,
                                    stops: const <BuiColorStop>[
                                      BuiColorStop(
                                        position: 0.0,
                                        color: Color(0xFF14213D),
                                      ),
                                      BuiColorStop(
                                        position: 0.52,
                                        color: Color(0xFFFCA311),
                                      ),
                                      BuiColorStop(
                                        position: 1.0,
                                        color: Color(0xFFFFFFFF),
                                      ),
                                    ],
                                    onChanged: (_) {},
                                  ),
                                  // 11. BuiCurveMapping
                                  BuiCurveMapping(
                                    heightUnits: 6.2,
                                    points: const <Offset>[
                                      Offset(0.0, 0.0),
                                      Offset(0.28, 0.16),
                                      Offset(0.72, 0.84),
                                      Offset(1.0, 1.0),
                                    ],
                                    onPointsChanged: (_) {},
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              BuiPanel(
                                title: 'Scene Outliner',
                                icon: BuiIcons.outliner,
                                children: <Widget>[
                                  // 14. BuiTreeView
                                  BuiTreeView(
                                    rows: 6.6,
                                    selectedId: 'suzanne',
                                    onSelected: (_) {},
                                    onColumnToggle: (_, _, _) {},
                                    roots: const <BuiTreeItem>[
                                      BuiTreeItem(
                                        id: 'scene_col',
                                        label: 'Scene Collection',
                                        icon: BuiIcons.outlinerCollection,
                                        children: <BuiTreeItem>[
                                          BuiTreeItem(
                                            id: 'studio_rig',
                                            label: 'Studio Rig',
                                            icon: BuiIcons.outlinerCollection,
                                            children: <BuiTreeItem>[
                                              BuiTreeItem(
                                                id: 'cam',
                                                label: 'Camera.Main',
                                                icon: BuiIcons.cameraData,
                                              ),
                                              BuiTreeItem(
                                                id: 'key_light',
                                                label: 'KeyLight.Area',
                                                icon: BuiIcons.lightArea,
                                              ),
                                            ],
                                          ),
                                          BuiTreeItem(
                                            id: 'suzanne',
                                            label: 'Suzanne',
                                            icon: BuiIcons.meshMonkey,
                                          ),
                                          BuiTreeItem(
                                            id: 'backdrop',
                                            label: 'Backdrop',
                                            icon: BuiIcons.meshPlane,
                                            flags: <String, bool>{'hide': true},
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Right Column: Shader BuiNodeEditor
                        Expanded(
                          child: BuiPanel(
                            title: 'Shader Node Editor',
                            icon: BuiIcons.nodetree,
                            children: <Widget>[
                              // 15. BuiNodeEditor
                              SizedBox(
                                height: 616,
                                child: BuiNodeEditor(
                                  initialPan: const Offset(14, 24),
                                  initialZoom: 0.92,
                                  onNodesChanged: (_) {},
                                  onLinksChanged: (_) {},
                                  nodes: const <BuiGraphNode>[
                                    BuiGraphNode(
                                      id: 'fresnel',
                                      title: 'Fresnel',
                                      nodeClass: BuiNodeClass.input,
                                      position: Offset(8, 28),
                                      width: 132,
                                      inputs: <BuiNodeSocket>[
                                        BuiNodeSocket(
                                          id: 'ior',
                                          name: 'IOR',
                                          type: BuiSocketType.float,
                                          defaultValue: 1.45,
                                        ),
                                      ],
                                      outputs: <BuiNodeSocket>[
                                        BuiNodeSocket(
                                          id: 'fac',
                                          name: 'Fac',
                                          type: BuiSocketType.float,
                                          isOutput: true,
                                        ),
                                      ],
                                    ),
                                    BuiGraphNode(
                                      id: 'principled',
                                      title: 'Principled BSDF',
                                      nodeClass: BuiNodeClass.shader,
                                      position: Offset(164, 18),
                                      width: 152,
                                      selected: true,
                                      inputs: <BuiNodeSocket>[
                                        BuiNodeSocket(
                                          id: 'base_color',
                                          name: 'Base Color',
                                          type: BuiSocketType.rgba,
                                          defaultValue: Color(0xFF4C8BF5),
                                        ),
                                        BuiNodeSocket(
                                          id: 'metallic',
                                          name: 'Metallic',
                                          type: BuiSocketType.float,
                                          defaultValue: 0.80,
                                        ),
                                        BuiNodeSocket(
                                          id: 'roughness',
                                          name: 'Roughness',
                                          type: BuiSocketType.float,
                                          defaultValue: 0.35,
                                        ),
                                      ],
                                      outputs: <BuiNodeSocket>[
                                        BuiNodeSocket(
                                          id: 'bsdf',
                                          name: 'BSDF',
                                          type: BuiSocketType.shader,
                                          isOutput: true,
                                        ),
                                      ],
                                    ),
                                  ],
                                  links: const <BuiNodeLink>[
                                    BuiNodeLink(
                                      fromNodeId: 'fresnel',
                                      fromSocketId: 'fac',
                                      toNodeId: 'principled',
                                      toSocketId: 'roughness',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final fontBytes = File('assets/fonts/InterVariable.ttf').readAsBytesSync();
    final pkgFontLoader = FontLoader('packages/flutter_bui/InterVariable')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
    await pkgFontLoader.load();

    final localFontLoader = FontLoader('InterVariable')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
    await localFontLoader.load();

    final iconBytes = File('assets/icons/bui_icons.bin').readAsBytesSync();
    BuiIconCache.instance.injectPackBytes(iconBytes);
    await BuiIconCache.instance.ensureLoaded();
  });

  testWidgets(
    'Golden Parity: 960x720 Blender Dark showcase sheet renders crisp glyphs, icons, stitched controls, ramps, curves, views, and node editor',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sheetKey = GlobalKey();
      await tester.pumpWidget(
        _buildBlenderShowcaseSheet(
          boundaryKey: sheetKey,
          theme: BuiThemeData.dark(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(sheetKey),
        matchesGoldenFile('goldens/blender_dark_sheet.png'),
      );
    },
  );

  testWidgets(
    'Golden Parity: 960x720 Blender Light showcase sheet renders crisp glyphs, icons, stitched controls, ramps, curves, views, and node editor',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sheetKey = GlobalKey();
      await tester.pumpWidget(
        _buildBlenderShowcaseSheet(
          boundaryKey: sheetKey,
          theme: BuiThemeData.light(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(sheetKey),
        matchesGoldenFile('goldens/blender_light_sheet.png'),
      );
    },
  );
}
