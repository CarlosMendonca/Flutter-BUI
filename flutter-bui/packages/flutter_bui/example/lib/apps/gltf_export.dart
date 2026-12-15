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

/// Blender glTF 2.0 Export configuration & embedded/modal `BuiFileBrowser` /
/// `BuiFileDialog.saveFile` workflow (`examples/site/tk_export.py` &
/// `tk_syntax_demo.py`).
class GltfExportApp extends StatefulWidget {
  const GltfExportApp({super.key});

  @override
  State<GltfExportApp> createState() => _GltfExportAppState();
}

class _GltfExportAppState extends State<GltfExportApp> {
  static const List<String> _formats = <String>[
    'glTF Binary (.glb)',
    'glTF Separate (.gltf + .bin + textures)',
    'glTF Embedded (.gltf)',
  ];

  static const List<String> _forwardAxes = <String>[
    '-Z Forward (glTF Standard)',
    '+Z Forward',
    '-Y Forward',
    '+Y Forward',
    '+X Forward',
  ];

  static const List<BuiFileFilterGroup> _gltfFilters = <BuiFileFilterGroup>[
    BuiFileFilterGroup(
      label: 'glTF 2.0 (*.glb, *.gltf)',
      patterns: <String>['*.glb', '*.gltf'],
    ),
    BuiFileFilterGroup(
      label: 'glTF Binary (*.glb)',
      patterns: <String>['*.glb'],
    ),
    BuiFileFilterGroup(label: 'All Files (*)', patterns: <String>['*']),
  ];

  late final BuiMemoryFileSystemProvider _fsProvider;
  int _browserEpoch = 0;

  String _outputPath = '/Projects/StudioShort/Exports/robot_arm.glb';
  String _currentDirectory = '/Projects/StudioShort/Exports';
  int _formatIndex = 0;

  // Include
  bool _includeSelected = true;
  bool _includeVisible = false;
  bool _includeActiveCollection = false;
  bool _includeCustomProps = true;
  bool _includeCameras = false;
  bool _includeLights = true;

  // Transform
  bool _yUp = true;
  int _forwardAxisIndex = 0;
  double _exportScale = 1.0;

  // Geometry & Compression
  bool _applyModifiers = true;
  bool _exportUvs = true;
  bool _exportNormals = true;
  bool _exportTangents = false;
  bool _exportVertexColors = true;
  final List<String> _uvMaps = <String>[
    'UVMap',
    'Lightmap_UV',
    'Decal_Channel',
  ];
  int _activeUvIndex = 0;
  bool _dracoEnabled = true;
  int _dracoLevel = 6;
  int _quantPositionBits = 14;

  // Animation
  bool _exportAnimations = true;
  bool _exportShapeKeys = true;
  bool _exportSkinning = true;
  double _samplingRate = 24.0;

  int _exportCount = 0;
  String _statusMessage =
      'Ready — 3 objects · 48,210 triangles queued for glTF 2.0 export';

  @override
  void initState() {
    super.initState();
    _fsProvider = BuiMemoryFileSystemProvider(
      initialDirectory: '/Projects/StudioShort/Exports',
    );
    _seedExportFiles();
  }

  void _seedExportFiles() {
    _fsProvider
      ..putDirectory('/Projects/StudioShort/Exports')
      ..putFile('/Projects/StudioShort/Exports/robot_arm.glb', size: 2485120)
      ..putFile(
        '/Projects/StudioShort/Exports/environment_kit.gltf',
        size: 184320,
      )
      ..putFile(
        '/Projects/StudioShort/Exports/hero_prop_draco.glb',
        size: 912400,
      );
  }

  String get _expectedExtension => _formatIndex == 0 ? '.glb' : '.gltf';

  String _fileNameFromPath(String fullPath) {
    final normalized = _fsProvider.normalizePath(fullPath);
    final slash = normalized.lastIndexOf('/');
    if (slash < 0 || slash == normalized.length - 1) {
      return 'robot_arm$_expectedExtension';
    }
    return normalized.substring(slash + 1);
  }

  String _directoryFromPath(String fullPath) {
    final normalized = _fsProvider.normalizePath(fullPath);
    final slash = normalized.lastIndexOf('/');
    if (slash <= 0) return '/';
    return normalized.substring(0, slash);
  }

  String _enforceFormatExtension(String rawPath, int formatIdx) {
    final ext = formatIdx == 0 ? '.glb' : '.gltf';
    final clean = _fsProvider.normalizePath(rawPath);
    if (clean.toLowerCase().endsWith('.glb')) {
      return '${clean.substring(0, clean.length - 4)}$ext';
    }
    if (clean.toLowerCase().endsWith('.gltf')) {
      return '${clean.substring(0, clean.length - 5)}$ext';
    }
    return '$clean$ext';
  }

  int _estimatedSizeBytes() {
    var bytes = _includeSelected ? 2480000 : 5120000;
    if (_applyModifiers) bytes = (bytes * 1.35).round();
    if (_exportTangents) bytes += 320000;
    if (_exportAnimations) bytes += 410000;
    if (_dracoEnabled) {
      final ratio = (0.68 - _dracoLevel * 0.035).clamp(0.25, 0.75);
      bytes = (bytes * ratio).round();
    }
    return bytes;
  }

  static String _formatMegabytes(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(2)} MB';
  }

  Future<void> _browseWithModalDialog() async {
    final chosen = await BuiFileDialog.saveFile(
      context,
      provider: _fsProvider,
      initialDirectory: _directoryFromPath(_outputPath),
      initialFileName: _fileNameFromPath(_outputPath),
      filters: _gltfFilters,
      title: 'Export glTF 2.0 Destination',
    );
    if (!mounted || chosen == null) return;
    final aligned = _enforceFormatExtension(chosen, _formatIndex);
    setState(() {
      _outputPath = aligned;
      _currentDirectory = _directoryFromPath(aligned);
      _browserEpoch++;
      _statusMessage = 'Selected destination via modal dialog: $aligned';
    });
  }

  void _executeExport([String? targetOverride]) {
    final rawTarget = targetOverride ?? _outputPath;
    final finalPath = _enforceFormatExtension(rawTarget, _formatIndex);
    final bytes = _estimatedSizeBytes();

    _fsProvider.putFile(
      finalPath,
      size: bytes,
      modified: DateTime(2026, 4, 15, 16, 10 + _exportCount),
    );
    if (_formatIndex == 1 && finalPath.endsWith('.gltf')) {
      final binPath = '${finalPath.substring(0, finalPath.length - 5)}.bin';
      _fsProvider.putFile(
        binPath,
        size: (bytes * 0.85).round(),
        modified: DateTime(2026, 4, 15, 16, 10 + _exportCount),
      );
    }

    setState(() {
      _exportCount++;
      _outputPath = finalPath;
      _currentDirectory = _directoryFromPath(finalPath);
      _browserEpoch++;
      _statusMessage =
          'Exported #$_exportCount -> $finalPath (${_formatMegabytes(bytes)}, '
          '${_dracoEnabled ? "Draco L$_dracoLevel" : "Uncompressed"})';
    });
  }

  @override
  Widget build(BuildContext context) {
    final estBytes = _estimatedSizeBytes();
    final objectCount = _includeSelected ? 3 : 11;
    final triCount = _applyModifiers ? '48,210' : '12,480';

    return BuiArea(
      editor: BuiEditorType.fileBrowser,
      headerWidgets: <Widget>[
        const BuiLabel(
          text: 'Blender glTF 2.0 Exporter',
          icon: 'EXPORT',
          bold: true,
        ),
        BuiButton(
          text: 'Save File Dialog...',
          icon: 'FILE_FOLDER',
          tooltip: 'Open modal BuiFileDialog.saveFile overlay',
          onPressed: _browseWithModalDialog,
        ),
        const BuiSpacer(),
        BuiLabel(
          text:
              '$objectCount objects · $triCount tris · ~${_formatMegabytes(estBytes)}',
          dim: true,
        ),
      ],
      body: BuiColumn(
        spacing: 6,
        padding: const EdgeInsets.all(8),
        children: <Widget>[
          BuiBox(
            child: BuiRow(
              spacing: 8,
              children: <Widget>[
                BuiPathField(
                  label: 'Export Path',
                  value: _outputPath,
                  defaultValue: '/Projects/StudioShort/Exports/robot_arm.glb',
                  onBrowse: _browseWithModalDialog,
                  onChanged: (String next) {
                    if (next.trim().isEmpty) return;
                    final normalized = _fsProvider.normalizePath(next);
                    setState(() {
                      _outputPath = normalized;
                      _currentDirectory = _directoryFromPath(normalized);
                    });
                  },
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiButton(
                    text: 'Export glTF 2.0',
                    icon: 'EXPORT',
                    activeDefault: true,
                    onPressed: _executeExport,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: BuiSplitter(
              initialRatio: 0.54,
              minExtent: 240,
              first: BuiFileBrowser(
                key: ValueKey<int>(_browserEpoch),
                mode: BuiFileDialogMode.saveFile,
                provider: _fsProvider,
                initialDirectory: _currentDirectory,
                initialFileName: _fileNameFromPath(_outputPath),
                filters: _gltfFilters,
                confirmLabel: 'Export glTF 2.0',
                onDirectoryChanged: (String dir) {
                  setState(() {
                    _currentDirectory = dir;
                  });
                },
                onSelectionChanged: (List<BuiFileEntry> entries) {
                  if (entries.isEmpty) return;
                  final first = entries.first;
                  if (!first.isDirectory) {
                    setState(() {
                      _outputPath = first.path;
                    });
                  }
                },
                onConfirm: (List<String> paths) {
                  if (paths.isNotEmpty) {
                    _executeExport(paths.first);
                  }
                },
                onCancel: () {
                  setState(() {
                    _statusMessage = 'Export cancelled';
                  });
                },
              ),
              second: BuiScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: BuiColumn(
                  spacing: 6,
                  children: <Widget>[
                    BuiSplit(
                      factor: 0.34,
                      left: const BuiLabel(
                        text: 'Format',
                        align: TextAlign.right,
                      ),
                      right: BuiDropdown(
                        items: _formats,
                        value: _formatIndex,
                        onChanged: (int idx) {
                          setState(() {
                            _formatIndex = idx;
                            _outputPath = _enforceFormatExtension(
                              _outputPath,
                              idx,
                            );
                            _browserEpoch++;
                            _statusMessage = 'Format set to ${_formats[idx]}';
                          });
                        },
                      ),
                    ),
                    BuiPanel(
                      title: 'Include',
                      icon: 'OUTLINER_COLLECTION',
                      children: <Widget>[
                        BuiCheckbox(
                          label: 'Selected Objects',
                          value: _includeSelected,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _includeSelected = v),
                        ),
                        BuiCheckbox(
                          label: 'Visible Objects',
                          value: _includeVisible,
                          onChanged: (bool v) =>
                              setState(() => _includeVisible = v),
                        ),
                        BuiCheckbox(
                          label: 'Active Collection Only',
                          value: _includeActiveCollection,
                          onChanged: (bool v) =>
                              setState(() => _includeActiveCollection = v),
                        ),
                        const BuiSeparator(line: true),
                        BuiCheckbox(
                          label: 'Custom Properties',
                          value: _includeCustomProps,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _includeCustomProps = v),
                        ),
                        BuiCheckbox(
                          label: 'Cameras',
                          value: _includeCameras,
                          onChanged: (bool v) =>
                              setState(() => _includeCameras = v),
                        ),
                        BuiCheckbox(
                          label: 'Punctual Lights (KHR_lights_punctual)',
                          value: _includeLights,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _includeLights = v),
                        ),
                      ],
                    ),
                    BuiPanel(
                      title: 'Transform',
                      icon: 'ORIENTATION_GLOBAL',
                      children: <Widget>[
                        BuiCheckbox(
                          label: '+Y Up',
                          value: _yUp,
                          defaultValue: true,
                          onChanged: (bool v) => setState(() => _yUp = v),
                        ),
                        BuiSplit(
                          factor: 0.36,
                          left: const BuiLabel(
                            text: 'Forward',
                            align: TextAlign.right,
                          ),
                          right: BuiDropdown(
                            items: _forwardAxes,
                            value: _forwardAxisIndex,
                            enabled: !_yUp,
                            onChanged: (int v) =>
                                setState(() => _forwardAxisIndex = v),
                          ),
                        ),
                        BuiSplit(
                          factor: 0.36,
                          left: const BuiLabel(
                            text: 'Scale',
                            align: TextAlign.right,
                          ),
                          right: BuiNumberField(
                            value: _exportScale,
                            min: 0.001,
                            max: 1000.0,
                            step: 1.0,
                            precision: 3,
                            defaultValue: 1.0,
                            onChanged: (double v) =>
                                setState(() => _exportScale = v),
                          ),
                        ),
                      ],
                    ),
                    BuiPanel(
                      title: 'Geometry',
                      icon: 'MESH_DATA',
                      children: <Widget>[
                        BuiCheckbox(
                          label: 'Apply Modifiers',
                          value: _applyModifiers,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _applyModifiers = v),
                        ),
                        BuiCheckbox(
                          label: 'UVs',
                          value: _exportUvs,
                          defaultValue: true,
                          onChanged: (bool v) => setState(() => _exportUvs = v),
                        ),
                        BuiCheckbox(
                          label: 'Normals',
                          value: _exportNormals,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _exportNormals = v),
                        ),
                        BuiCheckbox(
                          label: 'Tangents',
                          value: _exportTangents,
                          onChanged: (bool v) =>
                              setState(() => _exportTangents = v),
                        ),
                        BuiCheckbox(
                          label: 'Vertex Colors',
                          value: _exportVertexColors,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _exportVertexColors = v),
                        ),
                        if (_exportUvs)
                          BuiListView(
                            items: _uvMaps,
                            selectedIndex: _activeUvIndex,
                            rows: 3.2,
                            filterable: false,
                            sortable: false,
                            icons: List<Object?>.filled(
                              _uvMaps.length,
                              'GROUP_UVS',
                            ),
                            onSelected: (int idx) =>
                                setState(() => _activeUvIndex = idx),
                            onRename: (int idx, String next) {
                              if (idx < 0 ||
                                  idx >= _uvMaps.length ||
                                  next.trim().isEmpty) {
                                return;
                              }
                              setState(() => _uvMaps[idx] = next.trim());
                            },
                          ),
                      ],
                    ),
                    BuiPanel(
                      title: 'Compression (KHR_draco_mesh_compression)',
                      icon: 'MOD_DECIM',
                      children: <Widget>[
                        BuiCheckbox(
                          label: 'Enable Draco Mesh Compression',
                          value: _dracoEnabled,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _dracoEnabled = v),
                        ),
                        BuiNumberSlider(
                          label: 'Compression Level',
                          value: _dracoLevel.toDouble(),
                          min: 0,
                          max: 10,
                          isInt: true,
                          defaultValue: 6,
                          enabled: _dracoEnabled,
                          onChanged: (double v) =>
                              setState(() => _dracoLevel = v.round()),
                        ),
                        BuiSplit(
                          factor: 0.48,
                          left: const BuiLabel(
                            text: 'Quantize Position',
                            align: TextAlign.right,
                          ),
                          right: BuiNumberField(
                            value: _quantPositionBits.toDouble(),
                            min: 8,
                            max: 24,
                            isInt: true,
                            suffix: ' bits',
                            defaultValue: 14,
                            enabled: _dracoEnabled,
                            onChanged: (double v) =>
                                setState(() => _quantPositionBits = v.round()),
                          ),
                        ),
                      ],
                    ),
                    BuiPanel(
                      title: 'Animation',
                      icon: 'ANIM',
                      defaultCollapsed: true,
                      children: <Widget>[
                        BuiCheckbox(
                          label: 'Export Animations',
                          value: _exportAnimations,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _exportAnimations = v),
                        ),
                        BuiCheckbox(
                          label: 'Shape Keys (Morph Targets)',
                          value: _exportShapeKeys,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _exportShapeKeys = v),
                        ),
                        BuiCheckbox(
                          label: 'Skinning & Armature Influences',
                          value: _exportSkinning,
                          defaultValue: true,
                          onChanged: (bool v) =>
                              setState(() => _exportSkinning = v),
                        ),
                        BuiSplit(
                          factor: 0.45,
                          left: const BuiLabel(
                            text: 'Sampling Rate',
                            align: TextAlign.right,
                          ),
                          right: BuiNumberField(
                            value: _samplingRate,
                            min: 1.0,
                            max: 120.0,
                            step: 1.0,
                            precision: 1,
                            suffix: ' fps',
                            defaultValue: 24.0,
                            enabled: _exportAnimations,
                            onChanged: (double v) =>
                                setState(() => _samplingRate = v),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          BuiBox(
            child: BuiRow(
              children: <Widget>[
                BuiLabel(text: _statusMessage, icon: 'CHECKMARK', dim: true),
                BuiWeighted(
                  weight: 0,
                  child: BuiLabel(
                    text: 'Exports written: $_exportCount',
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
