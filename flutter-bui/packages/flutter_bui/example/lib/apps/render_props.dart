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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Cycles Render & Output Properties Editor (`examples/site/render_props.py`).
///
/// Features:
/// - Top [BuiMenuBar] + `Q` Mode [BuiPieMenuTrigger].
/// - [BuiSideTabs] (*Render*, *Output*, *View Layer*, *World*).
/// - Render Engine dropdown (`Cycles` / `EEVEE` / `Workbench`), Device
///   segmented [BuiEnumRow] (`CPU` / `GPU Compute`).
/// - Collapsible *Sampling* -> nested *Viewport* & *Render* sub-panels with
///   [BuiNumberField], [BuiNumberSlider], [BuiCheckbox], and [BuiDecorator]
///   keyframe diamonds.
/// - *Light Paths* and *Color Management* (`AgX`, Look dropdown, Exposure &
///   Gamma sliders, and RGB [BuiCurveMapping]).
class RenderPropsApp extends StatefulWidget {
  const RenderPropsApp({super.key});

  @override
  State<RenderPropsApp> createState() => _RenderPropsAppState();
}

class _RenderPropsAppState extends State<RenderPropsApp> {
  int _activeTab = 0;
  double _renderProgress = 0.62;
  String _statusText = 'Rendering frame 42 / 120  ·  Time 00:01:37';

  // Render tab state
  int _renderEngine = 0; // Cycles
  int _deviceIndex = 1; // GPU Compute
  bool _viewportDenoiseEnabled = true;
  double _vpNoiseThreshold = 0.1;
  double _vpMaxSamples = 1024;
  bool _renderDenoiseEnabled = true;
  double _renderNoiseThreshold = 0.01;
  double _renderMaxSamples = 4096;
  double _timeLimitSeconds = 0.0;
  int _denoiserIndex = 0; // OpenImageDenoise

  double _bouncesTotal = 12;
  double _bouncesDiffuse = 4;
  double _bouncesGlossy = 4;
  double _bouncesTransmission = 12;
  bool _causticsReflective = true;
  bool _causticsRefractive = true;

  int _viewTransform = 0; // AgX
  int _lookIndex = 0; // Medium High Contrast
  double _exposure = 0.35;
  double _gamma = 1.0;
  Color _worldBackground = const Color.fromRGBO(41, 97, 158, 1.0);
  bool _useCurves = true;
  Map<int, List<Offset>> _cmCurves = <int, List<Offset>>{
    0: const <Offset>[
      Offset(0.0, 0.0),
      Offset(0.25, 0.20),
      Offset(0.75, 0.84),
      Offset(1.0, 1.0),
    ],
    1: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
    2: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
    3: const <Offset>[Offset(0.0, 0.0), Offset(1.0, 1.0)],
  };

  // Output tab state
  List<double> _resolution = <double>[1920, 1080];
  double _resolutionScale = 100;
  int _frameRateIndex = 0; // 24 fps
  double _frameStart = 1;
  double _frameEnd = 120;
  double _frameStep = 1;
  String _outputDirectory = '/Projects/StudioShort/Renders/';
  int _fileFormatIndex = 0; // PNG
  int _colorChannels = 2; // RGBA
  int _colorDepth = 1; // 16-bit
  bool _overwrite = true;
  bool _placeholders = false;
  final BuiMemoryFileSystemProvider _fsProvider = BuiMemoryFileSystemProvider();

  // View Layer tab state
  bool _useForRendering = true;
  bool _passCombined = true;
  bool _passZ = true;
  bool _passMist = false;
  bool _passNormal = true;
  bool _passAO = false;
  bool _passEmission = true;

  // World tab state
  int _surfaceShader = 0;
  double _worldStrength = 1.0;
  bool _ambientOcclusion = false;

  // Keyframe decorator diamonds
  final Map<String, bool> _keyframes = <String, bool>{
    'vpNoise': false,
    'vpSamples': false,
    'renNoise': false,
    'renSamples': true,
    'timeLimit': false,
    'denoise': false,
    'lpTotal': false,
    'lpDiffuse': false,
    'lpGlossy': false,
    'lpTrans': false,
    'cmView': false,
    'cmLook': false,
    'cmExposure': true,
    'cmGamma': false,
    'cmBg': false,
    'outScale': false,
    'outFps': false,
    'outStart': false,
    'outEnd': false,
    'outStep': false,
    'outFmt': false,
    'worldColor': false,
    'worldStrength': true,
  };

  void _say(String msg) {
    setState(() => _statusText = msg);
  }

  Widget _prop(String label, Widget control, {String? keyframeId}) {
    final Widget right = keyframeId != null
        ? BuiRow(
            children: <Widget>[
              control,
              BuiDecorator(
                value: _keyframes[keyframeId] ?? false,
                tooltip: 'Animate $label',
                onChanged: (bool next) {
                  setState(() {
                    _keyframes[keyframeId] = next;
                    _statusText = next
                        ? 'Keyframed $label at frame 42'
                        : 'Removed keyframe from $label';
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

  Widget _buildRenderTab() {
    final isCycles = _renderEngine == 0;

    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiSplit(
            factor: 0.4,
            left: const BuiLabel(text: 'Render Engine', align: TextAlign.right),
            right: BuiDropdown(
              items: const <String>['Cycles', 'EEVEE', 'Workbench'],
              icons: const <String>[
                'SHADING_RENDERED',
                'SHADING_TEXTURE',
                'SHADING_SOLID',
              ],
              value: _renderEngine,
              onChanged: (int v) {
                const names = <String>['Cycles', 'EEVEE', 'Workbench'];
                setState(() {
                  _renderEngine = v;
                  _statusText = 'Render Engine: ${names[v]}';
                });
              },
            ),
          ),
          if (isCycles)
            _prop(
              'Device',
              BuiEnumRow(
                items: const <String>['CPU', 'GPU Compute'],
                value: _deviceIndex,
                onChanged: (int v) {
                  setState(() {
                    _deviceIndex = v;
                    _statusText =
                        'Cycles Device: ${v == 0 ? 'CPU' : 'GPU Compute'}';
                  });
                },
              ),
            ),
          BuiPanelGroup(
            children: <Widget>[
              BuiPanel(
                title: 'Sampling',
                icon: 'RENDER_STILL',
                children: <Widget>[
                  BuiPanel(
                    title: 'Viewport',
                    headerWidgets: <Widget>[
                      BuiCheckbox(
                        value: _viewportDenoiseEnabled,
                        tooltip: 'Enable Viewport Adaptive Sampling',
                        onChanged: (bool v) =>
                            setState(() => _viewportDenoiseEnabled = v),
                      ),
                    ],
                    children: <Widget>[
                      _prop(
                        'Noise Threshold',
                        BuiNumberSlider(
                          value: _vpNoiseThreshold,
                          min: 0.0,
                          max: 1.0,
                          step: 0.01,
                          enabled: _viewportDenoiseEnabled,
                          onChanged: (double v) =>
                              setState(() => _vpNoiseThreshold = v),
                        ),
                        keyframeId: 'vpNoise',
                      ),
                      _prop(
                        'Max Samples',
                        BuiNumberField(
                          value: _vpMaxSamples,
                          min: 1,
                          max: 65536,
                          isInt: true,
                          onChanged: (double v) =>
                              setState(() => _vpMaxSamples = v),
                        ),
                        keyframeId: 'vpSamples',
                      ),
                    ],
                  ),
                  BuiPanel(
                    title: 'Render',
                    headerWidgets: <Widget>[
                      BuiCheckbox(
                        value: _renderDenoiseEnabled,
                        tooltip: 'Enable Render Adaptive Sampling',
                        onChanged: (bool v) =>
                            setState(() => _renderDenoiseEnabled = v),
                      ),
                    ],
                    children: <Widget>[
                      _prop(
                        'Noise Threshold',
                        BuiNumberSlider(
                          value: _renderNoiseThreshold,
                          min: 0.0,
                          max: 1.0,
                          step: 0.001,
                          precision: 4,
                          enabled: _renderDenoiseEnabled,
                          onChanged: (double v) =>
                              setState(() => _renderNoiseThreshold = v),
                        ),
                        keyframeId: 'renNoise',
                      ),
                      _prop(
                        'Max Samples',
                        BuiNumberField(
                          value: _renderMaxSamples,
                          min: 1,
                          max: 65536,
                          isInt: true,
                          onChanged: (double v) =>
                              setState(() => _renderMaxSamples = v),
                        ),
                        keyframeId: 'renSamples',
                      ),
                      _prop(
                        'Time Limit',
                        BuiNumberField(
                          value: _timeLimitSeconds,
                          min: 0,
                          max: 86400,
                          suffix: ' s',
                          onChanged: (double v) =>
                              setState(() => _timeLimitSeconds = v),
                        ),
                        keyframeId: 'timeLimit',
                      ),
                      _prop(
                        'Denoise',
                        BuiDropdown(
                          items: const <String>['OpenImageDenoise', 'OptiX'],
                          value: _denoiserIndex,
                          tooltip: 'Denoise the final render with AI denoising',
                          onChanged: (int v) =>
                              setState(() => _denoiserIndex = v),
                        ),
                        keyframeId: 'denoise',
                      ),
                    ],
                  ),
                ],
              ),
              BuiPanel(
                title: 'Light Paths',
                children: <Widget>[
                  _prop(
                    'Total',
                    BuiNumberField(
                      value: _bouncesTotal,
                      min: 0,
                      max: 1024,
                      isInt: true,
                      onChanged: (double v) =>
                          setState(() => _bouncesTotal = v),
                    ),
                    keyframeId: 'lpTotal',
                  ),
                  _prop(
                    'Diffuse',
                    BuiNumberField(
                      value: _bouncesDiffuse,
                      min: 0,
                      max: 1024,
                      isInt: true,
                      onChanged: (double v) =>
                          setState(() => _bouncesDiffuse = v),
                    ),
                    keyframeId: 'lpDiffuse',
                  ),
                  _prop(
                    'Glossy',
                    BuiNumberField(
                      value: _bouncesGlossy,
                      min: 0,
                      max: 1024,
                      isInt: true,
                      onChanged: (double v) =>
                          setState(() => _bouncesGlossy = v),
                    ),
                    keyframeId: 'lpGlossy',
                  ),
                  _prop(
                    'Transmission',
                    BuiNumberField(
                      value: _bouncesTransmission,
                      min: 0,
                      max: 1024,
                      isInt: true,
                      onChanged: (double v) =>
                          setState(() => _bouncesTransmission = v),
                    ),
                    keyframeId: 'lpTrans',
                  ),
                  BuiRow(
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Caustics Reflective',
                        value: _causticsReflective,
                        onChanged: (bool v) =>
                            setState(() => _causticsReflective = v),
                      ),
                      BuiCheckbox(
                        label: 'Refractive',
                        value: _causticsRefractive,
                        onChanged: (bool v) =>
                            setState(() => _causticsRefractive = v),
                      ),
                    ],
                  ),
                ],
              ),
              BuiPanel(
                title: 'Color Management',
                children: <Widget>[
                  _prop(
                    'View Transform',
                    BuiDropdown(
                      items: const <String>[
                        'AgX',
                        'Filmic',
                        'Standard',
                        'Khronos PBR Neutral',
                        'Raw',
                      ],
                      value: _viewTransform,
                      onChanged: (int v) => setState(() => _viewTransform = v),
                    ),
                    keyframeId: 'cmView',
                  ),
                  _prop(
                    'Look',
                    BuiDropdown(
                      items: const <String>[
                        'Medium High Contrast',
                        'None',
                        'Low Contrast',
                        'Base Contrast',
                        'High Contrast',
                        'Punchy',
                      ],
                      value: _lookIndex,
                      onChanged: (int v) => setState(() => _lookIndex = v),
                    ),
                    keyframeId: 'cmLook',
                  ),
                  _prop(
                    'Exposure',
                    BuiNumberSlider(
                      value: _exposure,
                      min: -10.0,
                      max: 10.0,
                      step: 0.05,
                      defaultValue: 0.0,
                      onChanged: (double v) => setState(() => _exposure = v),
                    ),
                    keyframeId: 'cmExposure',
                  ),
                  _prop(
                    'Gamma',
                    BuiNumberSlider(
                      value: _gamma,
                      min: 0.0,
                      max: 5.0,
                      step: 0.05,
                      defaultValue: 1.0,
                      onChanged: (double v) => setState(() => _gamma = v),
                    ),
                    keyframeId: 'cmGamma',
                  ),
                  _prop(
                    'Background',
                    BuiColorSwatch(
                      color: _worldBackground,
                      tooltip: 'World background color',
                      onChanged: (Color c) =>
                          setState(() => _worldBackground = c),
                    ),
                    keyframeId: 'cmBg',
                  ),
                  BuiCheckbox(
                    label: 'Use Curves',
                    value: _useCurves,
                    onChanged: (bool v) => setState(() => _useCurves = v),
                  ),
                  if (_useCurves)
                    BuiCurveMapping(
                      channels: const <String>['C', 'R', 'G', 'B'],
                      channelPoints: _cmCurves,
                      onChannelsChanged: (Map<int, List<Offset>> next) {
                        setState(() => _cmCurves = next);
                      },
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutputTab(BuildContext context) {
    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiPanel(
            title: 'Format',
            icon: 'OUTPUT',
            children: <Widget>[
              BuiVectorField(
                label: 'Resolution',
                values: _resolution,
                axes: 'XY',
                suffix: ' px',
                step: 1,
                min: 4,
                max: 16384,
                isInt: true,
                onChanged: (List<double> next) {
                  setState(() => _resolution = next);
                },
              ),
              _prop(
                'Scale',
                BuiNumberSlider(
                  value: _resolutionScale,
                  min: 1,
                  max: 100,
                  step: 1,
                  isInt: true,
                  suffix: ' %',
                  onChanged: (double v) => setState(() => _resolutionScale = v),
                ),
                keyframeId: 'outScale',
              ),
              _prop(
                'Frame Rate',
                BuiDropdown(
                  items: const <String>['24 fps', '25 fps', '30 fps', '60 fps'],
                  value: _frameRateIndex,
                  onChanged: (int v) => setState(() => _frameRateIndex = v),
                ),
                keyframeId: 'outFps',
              ),
            ],
          ),
          BuiPanel(
            title: 'Frame Range',
            children: <Widget>[
              _prop(
                'Frame Start',
                BuiNumberField(
                  value: _frameStart,
                  min: 0,
                  max: 100000,
                  isInt: true,
                  onChanged: (double v) => setState(() => _frameStart = v),
                ),
                keyframeId: 'outStart',
              ),
              _prop(
                'End',
                BuiNumberField(
                  value: _frameEnd,
                  min: 1,
                  max: 100000,
                  isInt: true,
                  onChanged: (double v) => setState(() => _frameEnd = v),
                ),
                keyframeId: 'outEnd',
              ),
              _prop(
                'Step',
                BuiNumberField(
                  value: _frameStep,
                  min: 1,
                  max: 100,
                  isInt: true,
                  onChanged: (double v) => setState(() => _frameStep = v),
                ),
                keyframeId: 'outStep',
              ),
            ],
          ),
          BuiPanel(
            title: 'Output',
            children: <Widget>[
              BuiPathField(
                value: _outputDirectory,
                directory: true,
                onChanged: (String v) => setState(() => _outputDirectory = v),
                onBrowse: () {
                  unawaited(
                    BuiFileDialog.selectDirectory(
                      context,
                      provider: _fsProvider,
                      initialDirectory: '/Projects/StudioShort/Renders',
                      title: 'Select Output Directory',
                    ).then((String? chosen) {
                      if (chosen != null && mounted) {
                        setState(() => _outputDirectory = chosen);
                      }
                    }),
                  );
                },
              ),
              _prop(
                'File Format',
                BuiDropdown(
                  items: const <String>[
                    'PNG',
                    'OpenEXR',
                    'JPEG',
                    'FFmpeg Video',
                  ],
                  value: _fileFormatIndex,
                  onChanged: (int v) => setState(() => _fileFormatIndex = v),
                ),
                keyframeId: 'outFmt',
              ),
              _prop(
                'Color',
                BuiEnumRow(
                  items: const <String>['BW', 'RGB', 'RGBA'],
                  value: _colorChannels,
                  onChanged: (int v) => setState(() => _colorChannels = v),
                ),
              ),
              _prop(
                'Color Depth',
                BuiEnumRow(
                  items: const <String>['8', '16'],
                  value: _colorDepth,
                  onChanged: (int v) => setState(() => _colorDepth = v),
                ),
              ),
              BuiRow(
                children: <Widget>[
                  BuiCheckbox(
                    label: 'Overwrite',
                    value: _overwrite,
                    onChanged: (bool v) => setState(() => _overwrite = v),
                  ),
                  BuiCheckbox(
                    label: 'Placeholders',
                    value: _placeholders,
                    onChanged: (bool v) => setState(() => _placeholders = v),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViewLayerTab() {
    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiPanel(
            title: 'View Layer',
            icon: 'RENDERLAYERS',
            children: <Widget>[
              BuiCheckbox(
                label: 'Use for Rendering',
                value: _useForRendering,
                onChanged: (bool v) => setState(() => _useForRendering = v),
              ),
              BuiPanel(
                title: 'Passes — Data',
                children: <Widget>[
                  BuiGrid(
                    columns: 2,
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Combined',
                        value: _passCombined,
                        onChanged: (bool v) =>
                            setState(() => _passCombined = v),
                      ),
                      BuiCheckbox(
                        label: 'Z Depth',
                        value: _passZ,
                        onChanged: (bool v) => setState(() => _passZ = v),
                      ),
                      BuiCheckbox(
                        label: 'Mist',
                        value: _passMist,
                        onChanged: (bool v) => setState(() => _passMist = v),
                      ),
                      BuiCheckbox(
                        label: 'Normal',
                        value: _passNormal,
                        onChanged: (bool v) => setState(() => _passNormal = v),
                      ),
                    ],
                  ),
                ],
              ),
              BuiPanel(
                title: 'Passes — Light',
                children: <Widget>[
                  BuiRow(
                    children: <Widget>[
                      BuiCheckbox(
                        label: 'Ambient Occlusion',
                        value: _passAO,
                        onChanged: (bool v) => setState(() => _passAO = v),
                      ),
                      BuiCheckbox(
                        label: 'Emission',
                        value: _passEmission,
                        onChanged: (bool v) =>
                            setState(() => _passEmission = v),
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

  Widget _buildWorldTab() {
    return BuiScrollView(
      padding: const EdgeInsets.all(8),
      child: BuiColumn(
        spacing: 6,
        children: <Widget>[
          BuiPanel(
            title: 'Surface',
            icon: 'WORLD',
            children: <Widget>[
              _prop(
                'Surface',
                BuiDropdown(
                  items: const <String>[
                    'Background',
                    'Sky Texture',
                    'Environment Texture',
                  ],
                  value: _surfaceShader,
                  onChanged: (int v) => setState(() => _surfaceShader = v),
                ),
              ),
              _prop(
                'Color',
                BuiColorSwatch(
                  color: _worldBackground,
                  onChanged: (Color c) => setState(() => _worldBackground = c),
                ),
                keyframeId: 'worldColor',
              ),
              _prop(
                'Strength',
                BuiNumberSlider(
                  value: _worldStrength,
                  min: 0.0,
                  max: 10.0,
                  step: 0.1,
                  onChanged: (double v) => setState(() => _worldStrength = v),
                ),
                keyframeId: 'worldStrength',
              ),
              BuiCheckbox(
                label: 'Fast GI / Ambient Occlusion',
                value: _ambientOcclusion,
                onChanged: (bool v) => setState(() => _ambientOcclusion = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  BuiMenuBar _buildMenuBar(BuildContext context) {
    final scope = BuiScope.read(context);
    return BuiMenuBar(
      menus: <(String, List<BuiMenuItem>)>[
        (
          'File',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'New',
              icon: 'FILE',
              shortcut: 'Ctrl N',
              onSelected: () => _say('New scene initialized'),
            ),
            BuiMenuItem(
              label: 'Open...',
              icon: 'FILE_FOLDER',
              shortcut: 'Ctrl O',
              onSelected: () => _say('Opened scene'),
            ),
            BuiMenuItem(
              label: 'Open Recent',
              shortcut: 'Shift Ctrl O',
              submenu: <BuiMenuItem>[
                BuiMenuItem(
                  label: 'robot_arm.blend',
                  onSelected: () => _say('Opened robot_arm.blend'),
                ),
                BuiMenuItem(
                  label: 'forest.blend',
                  onSelected: () => _say('Opened forest.blend'),
                ),
              ],
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Save',
              icon: 'FILE',
              shortcut: 'Ctrl S',
              onSelected: () => _say('Saved blend file'),
            ),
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
                  label: 'Universal Scene Description',
                  onSelected: () => _say('Export USD'),
                ),
              ],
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
              onSelected: () => scope.undoStack.undo(),
            ),
            BuiMenuItem(
              label: 'Redo',
              icon: 'LOOP_FORWARDS',
              shortcut: 'Shift Ctrl Z',
              enabled: scope.undoStack.canRedo,
              onSelected: () => scope.undoStack.redo(),
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Preferences...',
              icon: 'PREFERENCES',
              onSelected: () => _say('Preferences'),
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
                  _renderProgress = 1.0;
                  _statusText =
                      'Path Tracing Complete (${_renderMaxSamples.round()}/${_renderMaxSamples.round()})';
                });
              },
            ),
            BuiMenuItem(
              label: 'Render Animation',
              icon: 'RENDER_ANIMATION',
              shortcut: 'Ctrl F12',
              onSelected: () {
                setState(() {
                  _renderProgress = 0.62;
                  _statusText =
                      'Rendering frame 42 / ${_frameEnd.round()}  ·  Time 00:01:37';
                });
              },
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'View Render',
              shortcut: 'F11',
              onSelected: () => _say('Viewing Render Result'),
            ),
          ],
        ),
        (
          'Window',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'New Window',
              onSelected: () => _say('New Window'),
            ),
            BuiMenuItem(
              label: 'Toggle Fullscreen',
              onSelected: () => _say('Toggled Fullscreen'),
            ),
          ],
        ),
        (
          'Help',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Manual',
              icon: 'HELP',
              onSelected: () => _say('Cycles Render Manual'),
            ),
          ],
        ),
      ],
      trailing: <Widget>[
        BuiIconButton(
          icon: 'PLAY',
          tooltip: 'Play animation',
          onPressed: () => _say('Playing timeline...'),
        ),
        BuiIconButton(
          icon: 'SEARCH',
          tooltip: 'Search (F3)',
          onPressed: () => _say('Search Operators (F3)'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final currentSample = (_renderProgress * _renderMaxSamples).round();

    final modePie = <BuiPieItem>[
      BuiPieItem(
        label: 'Object Mode',
        icon: 'OBJECT_DATAMODE',
        onSelected: () => _say('Object Mode'),
      ),
      BuiPieItem(
        label: 'Edit Mode',
        icon: 'EDITMODE_HLT',
        onSelected: () => _say('Edit Mode'),
      ),
      BuiPieItem(
        label: 'Sculpt Mode',
        icon: 'SCULPTMODE_HLT',
        onSelected: () => _say('Sculpt Mode'),
      ),
      BuiPieItem(
        label: 'Vertex Paint',
        icon: 'VPAINT_HLT',
        onSelected: () => _say('Vertex Paint'),
      ),
      BuiPieItem(
        label: 'Weight Paint',
        icon: 'WPAINT_HLT',
        onSelected: () => _say('Weight Paint'),
      ),
      BuiPieItem(
        label: 'Texture Paint',
        icon: 'TPAINT_HLT',
        onSelected: () => _say('Texture Paint'),
      ),
      BuiPieItem(
        label: 'Pose Mode',
        icon: 'POSE_HLT',
        onSelected: () => _say('Pose Mode'),
      ),
      BuiPieItem(
        label: 'Draw Mode',
        icon: 'GREASEPENCIL',
        onSelected: () => _say('Draw Mode'),
      ),
    ];

    return BuiPieMenuTrigger(
      triggerKey: LogicalKeyboardKey.keyQ,
      title: 'Mode',
      items: modePie,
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
                  onChanged: (int next) => setState(() => _activeTab = next),
                  tabs: <BuiSideTab?>[
                    BuiSideTab(
                      icon: 'SCENE',
                      tooltip: 'Render',
                      content: _buildRenderTab(),
                    ),
                    BuiSideTab(
                      icon: 'OUTPUT',
                      tooltip: 'Output',
                      content: _buildOutputTab(context),
                    ),
                    BuiSideTab(
                      icon: 'RENDERLAYERS',
                      tooltip: 'View Layer',
                      content: _buildViewLayerTab(),
                    ),
                    BuiSideTab(
                      icon: 'WORLD',
                      tooltip: 'World',
                      content: _buildWorldTab(),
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
                      value: _renderProgress,
                      text:
                          'Path Tracing Sample $currentSample/${_renderMaxSamples.round()}',
                    ),
                    BuiLabel(text: _statusText, icon: 'INFO'),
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
