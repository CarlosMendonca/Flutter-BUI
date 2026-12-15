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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Split workspace combining a Camera Properties inspector with a collapsible
/// Blender `N`-panel [BuiSidebar] hosting a Studio Account, Shortcut Capture,
/// and Export Animation form (`forms.rs`, `site_components.rs`, `site_styled.rs`).
class FormsAndCameraApp extends StatefulWidget {
  const FormsAndCameraApp({super.key});

  @override
  State<FormsAndCameraApp> createState() => _FormsAndCameraAppState();
}

class _FormsAndCameraAppState extends State<FormsAndCameraApp> {
  static const List<String> _cameraNames = <String>[
    'Camera.Main',
    'Camera.CloseUp',
    'Camera.Turntable',
  ];

  static const List<String> _lensTypes = <String>[
    'Perspective',
    'Orthographic',
    'Panoramic',
  ];

  static const List<String> _sensorFits = <String>[
    'Auto',
    'Horizontal',
    'Vertical',
  ];

  static const List<String> _containers = <String>[
    'MPEG-4 (.mp4)',
    'Matroska (.mkv)',
    'QuickTime (.mov)',
  ];

  // Camera Properties state
  int _activeCameraIndex = 0;
  int _lensTypeIndex = 0;
  double _focalLengthMm = 50.0;
  double _orthoScale = 6.0;
  int _sensorFitIndex = 0;
  double _sensorWidthMm = 36.0;
  double _shiftX = 0.0;
  double _shiftY = 0.08;
  double _clipStartM = 0.1;
  double _clipEndM = 1000.0;

  bool _dofEnabled = true;
  String _focusObject = 'Robot Arm';
  double _focusDistanceM = 4.2;
  double _fStop = 2.8;
  double _apertureBlades = 6.0;
  double _bladeRotationDeg = 15.0;

  double _passepartout = 0.85;
  double _cameraDisplaySize = 1.0;
  bool _showLimits = true;
  bool _showMist = false;
  Color _guideColor = const Color(0xFFE6A23C);

  // N-Panel Sidebar state
  int _sidebarTabIndex = 0;
  bool _sidebarClosed = false;

  // Studio Account & Policy state (token starts empty & is never logged)
  String _studioHandle = 'blender-studio-west';
  String _projectCode = 'HERO_SHOT_040';
  String _syntheticApiToken = '';
  int _renderTier = 1; // 0: Indie, 1: Studio, 2: Enterprise
  bool _autoSyncCloud = true;
  bool _lockCameraToView = false;
  bool _safeAreasOverlay = true;
  bool _scopeReadAssets = true;
  bool _scopeSubmitJobs = true;
  double _tokenTtlHours = 8.0;

  // Shortcut capture state
  String _hkRenderStill = 'F12';
  String _hkRenderAnim = 'Ctrl F12';
  String _hkToggleSidebar = 'N';
  String _hkFrameCamera = 'Home';

  // Export Animation form state (`form_page.rs`)
  String _exportOutputName = 'turntable_shot_v03';
  int _containerIndex = 0;
  double _fps = 24.0;
  double _quality = 72.0;
  int _audioCodec = 0; // 0: AAC, 1: FLAC, 2: None
  bool _burnInMetadata = false;

  String _statusMessage = 'Active camera: Camera.Main (50.0 mm, f/2.8)';

  double get _horizontalFovDeg {
    if (_lensTypeIndex == 1) return 0.0;
    final radians = 2.0 * math.atan(_sensorWidthMm / (2.0 * _focalLengthMm));
    return radians * 180.0 / math.pi;
  }

  void _resetCameraDefaults() {
    setState(() {
      _lensTypeIndex = 0;
      _focalLengthMm = 50.0;
      _orthoScale = 6.0;
      _sensorFitIndex = 0;
      _sensorWidthMm = 36.0;
      _shiftX = 0.0;
      _shiftY = 0.08;
      _clipStartM = 0.1;
      _clipEndM = 1000.0;
      _dofEnabled = true;
      _focusObject = 'Robot Arm';
      _focusDistanceM = 4.2;
      _fStop = 2.8;
      _apertureBlades = 6.0;
      _bladeRotationDeg = 15.0;
      _passepartout = 0.85;
      _cameraDisplaySize = 1.0;
      _showLimits = true;
      _showMist = false;
      _guideColor = const Color(0xFFE6A23C);
      _statusMessage = 'Reset camera properties to Blender 50 mm defaults.';
    });
  }

  void _resetShortcuts() {
    setState(() {
      _hkRenderStill = 'F12';
      _hkRenderAnim = 'Ctrl F12';
      _hkToggleSidebar = 'N';
      _hkFrameCamera = 'Home';
      _statusMessage = 'Restored default studio keymap bindings.';
    });
  }

  Widget _propRow(String label, Widget control) {
    return BuiSplit(
      factor: 0.38,
      left: BuiLabel(text: label, align: TextAlign.right),
      right: control,
    );
  }

  Widget _buildTopBar(BuiThemeData theme, BuiMetrics metrics) {
    final fovSummary = _lensTypeIndex == 1
        ? 'Ortho Scale ${_orthoScale.toStringAsFixed(2)} m'
        : 'FOV ${_horizontalFovDeg.toStringAsFixed(1)}° · f/${_fStop.toStringAsFixed(1)}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.panelBodyInset,
        vertical: metrics.spaceY * 1.5,
      ),
      decoration: BoxDecoration(
        color: theme.headerBg,
        border: Border(
          bottom: BorderSide(color: theme.panelOutline, width: 1.0),
        ),
      ),
      child: BuiRow(
        spacing: metrics.columnSpace,
        children: <Widget>[
          const BuiWeighted(
            weight: 0,
            child: BuiLabel(
              text: 'Camera & Studio Forms',
              icon: BuiIcons.cameraData,
              bold: true,
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: SizedBox(
              width: 170.0 * metrics.scale,
              child: BuiDropdown(
                items: _cameraNames,
                value: _activeCameraIndex,
                onChanged: (int v) => setState(() {
                  _activeCameraIndex = v;
                  _statusMessage =
                      'Switched active camera to ${_cameraNames[v]}.';
                }),
                tooltip: 'Select active scene camera',
              ),
            ),
          ),
          BuiWeighted(weight: 1, child: BuiLabel(text: fovSummary, dim: true)),
          BuiWeighted(
            weight: 0,
            child: BuiToggle(
              label: 'Safe Areas',
              icon: BuiIcons.viewCamera,
              value: _safeAreasOverlay,
              onChanged: (bool v) => setState(() => _safeAreasOverlay = v),
              tooltip: 'Toggle SMPTE action/title safe guides',
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: BuiToggle(
              label: 'N-Sidebar',
              icon: BuiIcons.properties,
              value: !_sidebarClosed,
              onChanged: (bool open) => setState(() => _sidebarClosed = !open),
              tooltip: 'Show or collapse the right-hand N-panel sidebar',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewportPreview(BuiThemeData theme, BuiMetrics metrics) {
    return BuiBox(
      padding: EdgeInsets.all(metrics.spaceY * 1.5),
      children: <Widget>[
        SizedBox(
          height: 132.0 * metrics.scale,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3.0 * metrics.scale),
            child: CustomPaint(
              painter: _CameraFrustumPainter(
                focalLengthMm: _focalLengthMm,
                sensorWidthMm: _sensorWidthMm,
                isOrtho: _lensTypeIndex == 1,
                orthoScale: _orthoScale,
                shiftX: _shiftX,
                shiftY: _shiftY,
                passepartout: _passepartout,
                dofEnabled: _dofEnabled,
                fStop: _fStop,
                blades: _apertureBlades.round(),
                bladeRotationDeg: _bladeRotationDeg,
                safeAreas: _safeAreasOverlay,
                lockToView: _lockCameraToView,
                guideColor: _guideColor,
                cameraName: _cameraNames[_activeCameraIndex],
                theme: theme,
                scale: metrics.scale,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCameraInspector(BuiThemeData theme, BuiMetrics metrics) {
    return BuiScrollView(
      padding: EdgeInsets.all(metrics.panelBodyInset),
      child: BuiPanelGroup(
        children: <Widget>[
          _buildViewportPreview(theme, metrics),
          BuiPanel(
            title: 'Lens',
            icon: BuiIcons.cameraData,
            children: <Widget>[
              _propRow(
                'Type',
                BuiDropdown(
                  items: _lensTypes,
                  value: _lensTypeIndex,
                  onChanged: (int v) => setState(() => _lensTypeIndex = v),
                ),
              ),
              if (_lensTypeIndex == 1)
                _propRow(
                  'Orthographic Scale',
                  BuiNumberField(
                    value: _orthoScale,
                    min: 0.01,
                    max: 1000.0,
                    step: 1.0,
                    precision: 2,
                    suffix: ' m',
                    defaultValue: 6.0,
                    onChanged: (double v) => setState(() => _orthoScale = v),
                  ),
                )
              else
                _propRow(
                  'Focal Length',
                  BuiNumberField(
                    value: _focalLengthMm,
                    min: 1.0,
                    max: 5000.0,
                    softMin: 12.0,
                    softMax: 250.0,
                    step: 10.0,
                    precision: 1,
                    suffix: ' mm',
                    defaultValue: 50.0,
                    onChanged: (double v) => setState(() => _focalLengthMm = v),
                  ),
                ),
              _propRow(
                'Sensor Fit',
                BuiDropdown(
                  items: _sensorFits,
                  value: _sensorFitIndex,
                  onChanged: (int v) => setState(() => _sensorFitIndex = v),
                ),
              ),
              _propRow(
                'Sensor Width',
                BuiNumberField(
                  value: _sensorWidthMm,
                  min: 1.0,
                  max: 100.0,
                  step: 5.0,
                  precision: 1,
                  suffix: ' mm',
                  defaultValue: 36.0,
                  onChanged: (double v) => setState(() => _sensorWidthMm = v),
                ),
              ),
              _propRow(
                'Shift X / Y',
                BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiNumberField(
                      label: 'X',
                      value: _shiftX,
                      min: -2.0,
                      max: 2.0,
                      step: 0.1,
                      precision: 3,
                      defaultValue: 0.0,
                      onChanged: (double v) => setState(() => _shiftX = v),
                    ),
                    BuiNumberField(
                      label: 'Y',
                      value: _shiftY,
                      min: -2.0,
                      max: 2.0,
                      step: 0.1,
                      precision: 3,
                      defaultValue: 0.08,
                      onChanged: (double v) => setState(() => _shiftY = v),
                    ),
                  ],
                ),
              ),
              _propRow(
                'Clip Start / End',
                BuiColumn(
                  align: true,
                  children: <Widget>[
                    BuiNumberField(
                      label: 'Start',
                      value: _clipStartM,
                      min: 0.001,
                      max: 100.0,
                      step: 0.5,
                      precision: 3,
                      suffix: ' m',
                      defaultValue: 0.1,
                      onChanged: (double v) => setState(() => _clipStartM = v),
                    ),
                    BuiNumberField(
                      label: 'End',
                      value: _clipEndM,
                      min: 1.0,
                      max: 100000.0,
                      step: 100.0,
                      precision: 1,
                      suffix: ' m',
                      defaultValue: 1000.0,
                      onChanged: (double v) => setState(() => _clipEndM = v),
                    ),
                  ],
                ),
              ),
            ],
          ),
          BuiPanel(
            title: 'Depth of Field',
            icon: BuiIcons.shadingRendered,
            headerWidgets: <Widget>[
              BuiCheckbox(
                value: _dofEnabled,
                onChanged: (bool v) => setState(() => _dofEnabled = v),
                tooltip: 'Enable optical depth of field',
              ),
            ],
            children: <Widget>[
              BuiColumn(
                enabled: _dofEnabled,
                children: <Widget>[
                  _propRow(
                    'Focus Object',
                    BuiTextField(
                      value: _focusObject,
                      placeholder: 'Target object name',
                      icon: BuiIcons.meshCube,
                      live: true,
                      onChanged: (String v) => setState(() => _focusObject = v),
                    ),
                  ),
                  _propRow(
                    'Focus Distance',
                    BuiNumberField(
                      value: _focusDistanceM,
                      min: 0.05,
                      max: 500.0,
                      step: 1.0,
                      precision: 2,
                      suffix: ' m',
                      defaultValue: 4.2,
                      onChanged: (double v) =>
                          setState(() => _focusDistanceM = v),
                    ),
                  ),
                  _propRow(
                    'F-Stop',
                    BuiNumberSlider(
                      value: _fStop,
                      min: 0.1,
                      max: 32.0,
                      softMin: 0.8,
                      softMax: 16.0,
                      step: 10.0,
                      precision: 1,
                      defaultValue: 2.8,
                      onChanged: (double v) => setState(() => _fStop = v),
                    ),
                  ),
                  _propRow(
                    'Aperture Blades',
                    BuiNumberField(
                      value: _apertureBlades,
                      min: 0,
                      max: 16,
                      step: 1.0,
                      isInt: true,
                      defaultValue: 6.0,
                      onChanged: (double v) =>
                          setState(() => _apertureBlades = v),
                    ),
                  ),
                  _propRow(
                    'Blade Rotation',
                    BuiNumberSlider(
                      value: _bladeRotationDeg,
                      min: -180.0,
                      max: 180.0,
                      step: 100.0,
                      precision: 1,
                      suffix: '°',
                      defaultValue: 15.0,
                      onChanged: (double v) =>
                          setState(() => _bladeRotationDeg = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
          BuiPanel(
            title: 'Viewport Display',
            icon: BuiIcons.viewCamera,
            children: <Widget>[
              _propRow(
                'Passepartout',
                BuiNumberSlider(
                  value: _passepartout,
                  min: 0.0,
                  max: 1.0,
                  step: 5.0,
                  precision: 2,
                  defaultValue: 0.85,
                  onChanged: (double v) => setState(() => _passepartout = v),
                ),
              ),
              _propRow(
                'Frustum Size',
                BuiNumberSlider(
                  value: _cameraDisplaySize,
                  min: 0.1,
                  max: 10.0,
                  step: 10.0,
                  precision: 2,
                  suffix: ' m',
                  defaultValue: 1.0,
                  onChanged: (double v) =>
                      setState(() => _cameraDisplaySize = v),
                ),
              ),
              _propRow(
                'Guide Color',
                BuiColorSwatch(
                  color: _guideColor,
                  defaultColor: const Color(0xFFE6A23C),
                  onChanged: (Color c) => setState(() => _guideColor = c),
                ),
              ),
              BuiRow(
                children: <Widget>[
                  BuiCheckbox(
                    label: 'Show Limits',
                    value: _showLimits,
                    onChanged: (bool v) => setState(() => _showLimits = v),
                  ),
                  BuiCheckbox(
                    label: 'Show Mist',
                    value: _showMist,
                    onChanged: (bool v) => setState(() => _showMist = v),
                  ),
                ],
              ),
              BuiRow(
                align: true,
                children: <Widget>[
                  BuiButton(
                    text: 'Set Active Camera',
                    icon: BuiIcons.checkmark,
                    activeDefault: true,
                    onPressed: () => setState(() {
                      _statusMessage =
                          'Pinned ${_cameraNames[_activeCameraIndex]} '
                          '(${_focalLengthMm.toStringAsFixed(1)} mm) as scene camera.';
                    }),
                  ),
                  BuiButton(
                    text: 'Reset Defaults',
                    icon: BuiIcons.loopBack,
                    onPressed: _resetCameraDefaults,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTab(BuiMetrics metrics) {
    final tokenStateLabel = _syntheticApiToken.isEmpty
        ? 'No API token entered (masked input ready)'
        : 'Masked token staged (${_syntheticApiToken.length} chars, never logged)';

    return BuiPanel(
      title: 'Studio Account & Access',
      icon: BuiIcons.user,
      children: <Widget>[
        const BuiLabel(text: 'Studio Handle (live):', dim: true),
        BuiTextField(
          value: _studioHandle,
          placeholder: 'studio-org-handle',
          icon: BuiIcons.world,
          live: true,
          clearable: true,
          onChanged: (String v) => setState(() => _studioHandle = v),
        ),
        const BuiLabel(text: 'Project Code (live):', dim: true),
        BuiTextField(
          value: _projectCode,
          placeholder: 'SHOT_CODE',
          icon: BuiIcons.sceneData,
          live: true,
          onChanged: (String v) => setState(() => _projectCode = v),
        ),
        const BuiLabel(text: 'Farm API Token (password):', dim: true),
        BuiTextField(
          value: _syntheticApiToken,
          placeholder: 'Enter synthetic token…',
          icon: BuiIcons.locked,
          password: true,
          live: true,
          clearable: true,
          onChanged: (String v) => setState(() => _syntheticApiToken = v),
          tooltip: 'Masked password field (copy disabled)',
        ),
        BuiLabel(text: tokenStateLabel, dim: true),
        const BuiSeparator(),
        const BuiLabel(text: 'Render Farm Tier:', bold: true),
        BuiRadio<int>(
          value: 0,
          groupValue: _renderTier,
          label: 'Indie (2 GPU Nodes)',
          onChanged: (int v) => setState(() => _renderTier = v),
        ),
        BuiRadio<int>(
          value: 1,
          groupValue: _renderTier,
          label: 'Studio (16 GPU Nodes)',
          onChanged: (int v) => setState(() => _renderTier = v),
        ),
        BuiRadio<int>(
          value: 2,
          groupValue: _renderTier,
          label: 'Enterprise Burst (64 Nodes)',
          onChanged: (int v) => setState(() => _renderTier = v),
        ),
        const BuiSeparator(),
        BuiRow(
          align: true,
          children: <Widget>[
            BuiToggle(
              label: 'Auto-Sync',
              value: _autoSyncCloud,
              onChanged: (bool v) => setState(() => _autoSyncCloud = v),
            ),
            BuiToggle(
              label: 'Lock View',
              value: _lockCameraToView,
              onChanged: (bool v) => setState(() => _lockCameraToView = v),
            ),
          ],
        ),
        BuiPopover(
          text: 'Token Policy & Scopes…',
          icon: BuiIcons.preferences,
          width: 240.0 * metrics.scale,
          childBuilder: (BuildContext popoverCtx) {
            return StatefulBuilder(
              builder: (BuildContext ctx, StateSetter setPopoverState) {
                return BuiColumn(
                  children: <Widget>[
                    const BuiLabel(text: 'Session Token Policy', bold: true),
                    BuiCheckbox(
                      label: 'Read Shared Asset Vault',
                      value: _scopeReadAssets,
                      onChanged: (bool v) {
                        setState(() => _scopeReadAssets = v);
                        setPopoverState(() {});
                      },
                    ),
                    BuiCheckbox(
                      label: 'Submit Render Farm Jobs',
                      value: _scopeSubmitJobs,
                      onChanged: (bool v) {
                        setState(() => _scopeSubmitJobs = v);
                        setPopoverState(() {});
                      },
                    ),
                    BuiNumberSlider(
                      label: 'Session TTL',
                      value: _tokenTtlHours,
                      min: 1.0,
                      max: 24.0,
                      step: 100.0,
                      isInt: true,
                      suffix: ' h',
                      onChanged: (double v) {
                        setState(() => _tokenTtlHours = v);
                        setPopoverState(() {});
                      },
                    ),
                    BuiButton(
                      text: 'Clear Staged Token',
                      icon: BuiIcons.trash,
                      enabled: _syntheticApiToken.isNotEmpty,
                      onPressed: () {
                        setState(() {
                          _syntheticApiToken = '';
                          _statusMessage = 'Cleared staged studio token.';
                        });
                        setPopoverState(() {});
                      },
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildShortcutsTab() {
    return BuiPanel(
      title: 'Keymap Shortcut Capture',
      icon: BuiIcons.action,
      children: <Widget>[
        const BuiLabel(
          text: 'Click any hotkey slot and press a key chord (Esc cancels):',
          dim: true,
        ),
        const BuiLabel(text: 'Render Still Image:'),
        BuiHotkeyField(
          label: 'Render',
          value: _hkRenderStill,
          onChanged: (String v) => setState(() {
            _hkRenderStill = v;
            _statusMessage = 'Bound Render Still Image to $v.';
          }),
        ),
        const BuiLabel(text: 'Render Animation:'),
        BuiHotkeyField(
          label: 'Anim',
          value: _hkRenderAnim,
          onChanged: (String v) => setState(() {
            _hkRenderAnim = v;
            _statusMessage = 'Bound Render Animation to $v.';
          }),
        ),
        const BuiLabel(text: 'Toggle N-Sidebar:'),
        BuiHotkeyField(
          label: 'Sidebar',
          value: _hkToggleSidebar,
          onChanged: (String v) => setState(() {
            _hkToggleSidebar = v;
            _statusMessage = 'Bound Toggle N-Sidebar to $v.';
          }),
        ),
        const BuiLabel(text: 'Frame Camera Bounds:'),
        BuiHotkeyField(
          label: 'Frame',
          value: _hkFrameCamera,
          onChanged: (String v) => setState(() {
            _hkFrameCamera = v;
            _statusMessage = 'Bound Frame Camera Bounds to $v.';
          }),
        ),
        const BuiSeparator(),
        BuiButton(
          text: 'Restore Default Keymap',
          icon: BuiIcons.loopBack,
          onPressed: _resetShortcuts,
        ),
      ],
    );
  }

  Widget _buildExportTab() {
    return BuiPanel(
      title: 'Export Animation',
      icon: BuiIcons.renderAnimation,
      children: <Widget>[
        const BuiLabel(text: 'Output Clip Name:', dim: true),
        BuiTextField(
          value: _exportOutputName,
          placeholder: 'render_output',
          icon: BuiIcons.fileMovie,
          live: true,
          onChanged: (String v) => setState(() => _exportOutputName = v),
        ),
        const BuiLabel(text: 'Container:', dim: true),
        BuiDropdown(
          items: _containers,
          value: _containerIndex,
          onChanged: (int v) => setState(() => _containerIndex = v),
        ),
        BuiNumberField(
          label: 'Frame Rate',
          value: _fps,
          min: 1.0,
          max: 120.0,
          step: 1.0,
          isInt: true,
          suffix: ' fps',
          defaultValue: 24.0,
          onChanged: (double v) => setState(() => _fps = v),
        ),
        BuiNumberSlider(
          label: 'Quality',
          value: _quality,
          min: 1.0,
          max: 100.0,
          step: 100.0,
          isInt: true,
          suffix: '%',
          defaultValue: 72.0,
          onChanged: (double v) => setState(() => _quality = v),
        ),
        const BuiLabel(text: 'Audio Track:', bold: true),
        BuiRadio<int>(
          value: 0,
          groupValue: _audioCodec,
          label: 'AAC 320 kbps',
          onChanged: (int v) => setState(() => _audioCodec = v),
        ),
        BuiRadio<int>(
          value: 1,
          groupValue: _audioCodec,
          label: 'FLAC Lossless',
          onChanged: (int v) => setState(() => _audioCodec = v),
        ),
        BuiRadio<int>(
          value: 2,
          groupValue: _audioCodec,
          label: 'No Audio',
          onChanged: (int v) => setState(() => _audioCodec = v),
        ),
        BuiCheckbox(
          label: 'Burn-in Camera Metadata',
          value: _burnInMetadata,
          onChanged: (bool v) => setState(() => _burnInMetadata = v),
        ),
        BuiProgressBar(
          value: _quality / 100.0,
          text: 'Bitrate Budget ${_quality.round()}%',
        ),
        BuiButton(
          text: 'Queue Export Job',
          icon: BuiIcons.exportIcon,
          activeDefault: true,
          onPressed: () => setState(() {
            _statusMessage =
                'Queued "$_exportOutputName" (${_containers[_containerIndex]}, '
                '${_fps.round()} fps @ ${_quality.round()}%).';
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopBar(theme, metrics),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: _buildCameraInspector(theme, metrics)),
                Container(width: 1.0, color: theme.panelOutline),
                BuiSidebar(
                  drawerWidth: 272.0,
                  current: _sidebarTabIndex,
                  onChanged: (int idx) =>
                      setState(() => _sidebarTabIndex = idx),
                  closed: _sidebarClosed,
                  onClosedChanged: (bool closed) =>
                      setState(() => _sidebarClosed = closed),
                  tabs: <BuiSidebarTab>[
                    BuiSidebarTab(
                      label: 'Account',
                      tooltip: 'Studio Account, Token & Tier',
                      panels: <Widget>[_buildAccountTab(metrics)],
                    ),
                    BuiSidebarTab(
                      label: 'Shortcuts',
                      tooltip: 'Interactive Keymap Shortcut Capture',
                      panels: <Widget>[_buildShortcutsTab()],
                    ),
                    BuiSidebarTab(
                      label: 'Export',
                      tooltip: 'Export Animation Preset Form',
                      panels: <Widget>[_buildExportTab()],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.panelBodyInset,
              vertical: metrics.spaceY,
            ),
            decoration: BoxDecoration(
              color: theme.headerBg,
              border: Border(
                top: BorderSide(color: theme.panelOutline, width: 1.0),
              ),
            ),
            child: BuiRow(
              children: <Widget>[
                BuiWeighted(
                  weight: 1,
                  child: BuiLabel(
                    text: _statusMessage,
                    icon: BuiIcons.info,
                    dim: true,
                  ),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiLabel(
                    text: 'Handle: @$_studioHandle · Tier #${_renderTier + 1}',
                    dim: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraFrustumPainter extends CustomPainter {
  const _CameraFrustumPainter({
    required this.focalLengthMm,
    required this.sensorWidthMm,
    required this.isOrtho,
    required this.orthoScale,
    required this.shiftX,
    required this.shiftY,
    required this.passepartout,
    required this.dofEnabled,
    required this.fStop,
    required this.blades,
    required this.bladeRotationDeg,
    required this.safeAreas,
    required this.lockToView,
    required this.guideColor,
    required this.cameraName,
    required this.theme,
    required this.scale,
  });

  final double focalLengthMm;
  final double sensorWidthMm;
  final bool isOrtho;
  final double orthoScale;
  final double shiftX;
  final double shiftY;
  final double passepartout;
  final bool dofEnabled;
  final double fStop;
  final int blades;
  final double bladeRotationDeg;
  final bool safeAreas;
  final bool lockToView;
  final Color guideColor;
  final String cameraName;
  final BuiThemeData theme;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    canvas.drawRect(fullRect, Paint()..color = const Color(0xFF181818));

    // Subtle horizon & perspective floor grid
    final gridPaint = Paint()
      ..color = const Color(0xFF2B2B2B)
      ..strokeWidth = 1.0;
    final horizonY = size.height * 0.54;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      gridPaint,
    );
    for (var i = -5; i <= 5; i++) {
      final topX = size.width * 0.5 + i * 16.0 * scale;
      final botX = size.width * 0.5 + i * 54.0 * scale;
      canvas.drawLine(
        Offset(topX, horizonY),
        Offset(botX, size.height),
        gridPaint,
      );
    }

    // Camera frame zoom factor derived from focal length or ortho scale
    final zoom = isOrtho
        ? (6.0 / orthoScale.clamp(0.5, 30.0)).clamp(0.45, 0.92)
        : (focalLengthMm / (sensorWidthMm * 2.1)).clamp(0.42, 0.88);
    final frameH = size.height * zoom.clamp(0.45, 0.84);
    final frameW = math.min(size.width * 0.84, frameH * (16.0 / 9.0));
    final dx = (shiftX.clamp(-0.5, 0.5)) * size.width * 0.22;
    final dy = (-shiftY.clamp(-0.5, 0.5)) * size.height * 0.22;
    final frameCenter = Offset(size.width * 0.5 + dx, size.height * 0.5 + dy);
    final frameRect = Rect.fromCenter(
      center: frameCenter,
      width: frameW,
      height: frameH,
    );

    // Passepartout mask outside camera gate
    final maskPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(fullRect)
      ..addRect(frameRect);
    canvas.drawPath(
      maskPath,
      Paint()
        ..color = const Color(
          0xFF090909,
        ).withValues(alpha: passepartout.clamp(0.0, 1.0) * 0.92),
    );

    // Camera gate border (red dashed look when Lock Camera to View is active)
    final borderColor = lockToView ? const Color(0xFFE05252) : guideColor;
    canvas.drawRect(
      frameRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * scale
        ..color = borderColor,
    );

    // Safe areas + rule of thirds
    if (safeAreas) {
      final safeRect = Rect.fromCenter(
        center: frameCenter,
        width: frameW * 0.9,
        height: frameH * 0.9,
      );
      canvas.drawRect(
        safeRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = guideColor.withValues(alpha: 0.38),
      );
      final thirdsPaint = Paint()
        ..strokeWidth = 1.0
        ..color = guideColor.withValues(alpha: 0.22);
      for (var t = 1; t <= 2; t++) {
        final x = frameRect.left + frameRect.width * (t / 3.0);
        final y = frameRect.top + frameRect.height * (t / 3.0);
        canvas.drawLine(
          Offset(x, frameRect.top),
          Offset(x, frameRect.bottom),
          thirdsPaint,
        );
        canvas.drawLine(
          Offset(frameRect.left, y),
          Offset(frameRect.right, y),
          thirdsPaint,
        );
      }
    }

    // Optical aperture iris preview in bottom-right corner of camera gate
    if (dofEnabled) {
      final irisRadius =
          ((16.0 / fStop.clamp(0.8, 32.0)).clamp(0.3, 1.35)) * 12.0 * scale;
      final irisCenter = Offset(
        frameRect.right - 22.0 * scale,
        frameRect.bottom - 20.0 * scale,
      );
      final rotRad = bladeRotationDeg * math.pi / 180.0;
      if (blades >= 3) {
        final poly = Path();
        for (var i = 0; i < blades; i++) {
          final a = rotRad + (i * 2.0 * math.pi / blades);
          final pt = Offset(
            irisCenter.dx + math.cos(a) * irisRadius,
            irisCenter.dy + math.sin(a) * irisRadius,
          );
          if (i == 0) {
            poly.moveTo(pt.dx, pt.dy);
          } else {
            poly.lineTo(pt.dx, pt.dy);
          }
        }
        poly.close();
        canvas.drawPath(
          poly,
          Paint()..color = const Color(0xFF4772B3).withValues(alpha: 0.35),
        );
        canvas.drawPath(
          poly,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * scale
            ..color = const Color(0xFF7CA6E8),
        );
      } else {
        canvas.drawCircle(
          irisCenter,
          irisRadius,
          Paint()..color = const Color(0xFF4772B3).withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          irisCenter,
          irisRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * scale
            ..color = const Color(0xFF7CA6E8),
        );
      }
    }

    // Top-left active camera HUD label
    final hudSpan = TextSpan(
      text: '$cameraName · ${focalLengthMm.toStringAsFixed(0)}mm',
      style: TextStyle(
        color: const Color(0xFFD8D8D8),
        fontSize: 10.5 * scale,
        fontWeight: FontWeight.w600,
      ),
    );
    final tp = TextPainter(text: hudSpan, textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(
      canvas,
      Offset(frameRect.left + 6.0 * scale, frameRect.top + 4.0 * scale),
    );
  }

  @override
  bool shouldRepaint(_CameraFrustumPainter oldDelegate) {
    return oldDelegate.focalLengthMm != focalLengthMm ||
        oldDelegate.sensorWidthMm != sensorWidthMm ||
        oldDelegate.isOrtho != isOrtho ||
        oldDelegate.orthoScale != orthoScale ||
        oldDelegate.shiftX != shiftX ||
        oldDelegate.shiftY != shiftY ||
        oldDelegate.passepartout != passepartout ||
        oldDelegate.dofEnabled != dofEnabled ||
        oldDelegate.fStop != fStop ||
        oldDelegate.blades != blades ||
        oldDelegate.bladeRotationDeg != bladeRotationDeg ||
        oldDelegate.safeAreas != safeAreas ||
        oldDelegate.lockToView != lockToView ||
        oldDelegate.guideColor != guideColor ||
        oldDelegate.cameraName != cameraName ||
        oldDelegate.scale != scale;
  }
}
