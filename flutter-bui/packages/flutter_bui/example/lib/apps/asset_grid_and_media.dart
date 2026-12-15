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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

enum _AssetCategory { material, hdri, mesh }

class _StudioAsset {
  const _StudioAsset({
    required this.name,
    required this.category,
    required this.subtitle,
    required this.previewColor,
    required this.icon,
    required this.hexAccent,
  });

  final String name;
  final _AssetCategory category;
  final String subtitle;
  final Color previewColor;
  final Object icon;
  final String hexAccent;
}

/// Studio Asset Browser & Media Player (`site_grid.rs`, `site_animation.rs`, &
/// `bench/apps/components_app.py`) combining [BuiGridView], [BuiImage]
/// (checkerboard alpha preview + sanitized inline SVG badge), [BuiVideo] driven
/// by [BuiProceduralVideoController] + [BuiFileDialog.openFile], and an
/// interactive [BuiPanel] animation & benchmark stress slider.
class AssetGridAndMediaApp extends StatefulWidget {
  const AssetGridAndMediaApp({super.key});

  @override
  State<AssetGridAndMediaApp> createState() => _AssetGridAndMediaAppState();
}

class _AssetGridAndMediaAppState extends State<AssetGridAndMediaApp> {
  static const List<String> _categoryLabels = <String>[
    'All',
    'Materials',
    'HDRIs',
    'Meshes',
  ];

  static const List<_StudioAsset> _allAssets = <_StudioAsset>[
    _StudioAsset(
      name: 'Brushed Steel',
      category: _AssetCategory.material,
      subtitle: 'Metallic 1.0 · Rough 0.24',
      previewColor: Color(0xFF8E97A4),
      icon: BuiIcons.nodeMaterial,
      hexAccent: '#8E97A4',
    ),
    _StudioAsset(
      name: 'Car Paint Red',
      category: _AssetCategory.material,
      subtitle: 'Clearcoat 1.0 · Flake',
      previewColor: Color(0xFFC83745),
      icon: BuiIcons.nodeMaterial,
      hexAccent: '#C83745',
    ),
    _StudioAsset(
      name: 'Rough Oak',
      category: _AssetCategory.material,
      subtitle: '4K UDIM · Bump 0.4',
      previewColor: Color(0xFF9C6B43),
      icon: BuiIcons.nodeMaterial,
      hexAccent: '#9C6B43',
    ),
    _StudioAsset(
      name: 'Frosted Glass',
      category: _AssetCategory.material,
      subtitle: 'IOR 1.45 · Alpha 0.58',
      previewColor: Color(0x949AD0F5),
      icon: BuiIcons.shadingRendered,
      hexAccent: '#9AD0F5',
    ),
    _StudioAsset(
      name: 'Carrara Marble',
      category: _AssetCategory.material,
      subtitle: 'SSS 0.15 · Rough 0.12',
      previewColor: Color(0xFFDADDE2),
      icon: BuiIcons.nodeMaterial,
      hexAccent: '#DADDE2',
    ),
    _StudioAsset(
      name: 'Cyber Neon',
      category: _AssetCategory.material,
      subtitle: 'Emission 12.0 W/m²',
      previewColor: Color(0xFF2AD4B8),
      icon: BuiIcons.lightSun,
      hexAccent: '#2AD4B8',
    ),
    _StudioAsset(
      name: 'Deep Ocean',
      category: _AssetCategory.material,
      subtitle: 'Volume Scatter · Alpha 0.72',
      previewColor: Color(0xB826659C),
      icon: BuiIcons.world,
      hexAccent: '#26659C',
    ),
    _StudioAsset(
      name: '24K Gold Foil',
      category: _AssetCategory.material,
      subtitle: 'Conductor IOR · Rough 0.08',
      previewColor: Color(0xFFD9A441),
      icon: BuiIcons.nodeMaterial,
      hexAccent: '#D9A441',
    ),
    _StudioAsset(
      name: 'Studio Loft 8K',
      category: _AssetCategory.hdri,
      subtitle: '32-bit EXR · 14 EV',
      previewColor: Color(0xFF6B88B8),
      icon: BuiIcons.world,
      hexAccent: '#6B88B8',
    ),
    _StudioAsset(
      name: 'Sunset Quarry 8K',
      category: _AssetCategory.hdri,
      subtitle: '32-bit EXR · Warm Key',
      previewColor: Color(0xFFD9824C),
      icon: BuiIcons.lightSun,
      hexAccent: '#D9824C',
    ),
    _StudioAsset(
      name: 'Robot Arm Hero',
      category: _AssetCategory.mesh,
      subtitle: '48,210 tris · Rigged',
      previewColor: Color(0xFF5D7FA3),
      icon: BuiIcons.meshCube,
      hexAccent: '#5D7FA3',
    ),
    _StudioAsset(
      name: 'Suzanne Subdiv',
      category: _AssetCategory.mesh,
      subtitle: 'Catmull-Clark Lv2',
      previewColor: Color(0xFF7B68B8),
      icon: BuiIcons.meshMonkey,
      hexAccent: '#7B68B8',
    ),
  ];

  static const String _studioBadgeSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 132 28">
  <rect x="1" y="1" width="130" height="26" rx="5" fill="#23364C" stroke="#4772B3" stroke-width="1.5"/>
  <circle cx="15" cy="14" r="6" fill="#2E8B57"/>
  <path d="M12 14.2 L14.1 16.4 L18.3 11.8" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
  <text x="27" y="18" fill="#E8F0FA" font-size="11" font-family="sans-serif" font-weight="bold">SVG SANITIZED</text>
</svg>
''';

  // Asset grid controls
  int _categoryFilter = 0;
  String _searchQuery = '';
  double _tileUnits = 4.4;
  int _selectedGridIndex =
      3; // Default to Frosted Glass to highlight alpha preview!
  bool _showCheckerboard = true;
  double _svgAlphaOpacity = 0.68;

  // Media player state (`flutter_bui` built-in procedural video & file dialog)
  late BuiProceduralVideoController _videoController;
  late final BuiMemoryFileSystemProvider _mediaFsProvider;
  bool _previewHighContrastMode = false;
  String _loadedMediaLabel =
      'Cycles_Turntable_v03.mp4 (built-in 60 fps procedural preview)';

  // Interactive Panel Animation & Benchmark Stress state (`site_animation.rs`, `components_app.py`)
  bool _imagePanelCollapsed = false;
  bool _videoPanelCollapsed = false;
  bool _benchPanelCollapsed = false;
  String _materialNodeName = 'Principled BSDF';
  bool _castShadows = true;
  double _shaderStrength = 0.72;
  double _stressWidgetCount = 12.0;
  late final List<double> _stressValues;
  late final List<bool> _stressFlags;

  @override
  void initState() {
    super.initState();
    _videoController = BuiProceduralVideoController(
      title: 'Cycles_Turntable_v03.mp4',
      fps: 60.0,
      looping: true,
      autoPlay: false,
    );
    _mediaFsProvider =
        BuiMemoryFileSystemProvider(initialDirectory: '/studio/renders')
          ..putFile('/studio/renders/Cycles_Turntable_v03.mp4', size: 48200000)
          ..putFile('/studio/renders/ShaderBall_Lookdev.mov', size: 64100000)
          ..putFile(
            '/studio/renders/Volumetric_Cloud_Pass.mkv',
            size: 91500000,
          );
    _stressValues = List<double>.generate(
      64,
      (int i) => ((i * 17) % 101) / 100.0,
    );
    _stressFlags = List<bool>.generate(64, (int i) => i.isEven);
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  List<_StudioAsset> _filteredAssets() {
    final q = _searchQuery.trim().toLowerCase();
    return <_StudioAsset>[
      for (final a in _allAssets)
        if (_matchesCategory(a.category) &&
            (q.isEmpty ||
                a.name.toLowerCase().contains(q) ||
                a.subtitle.toLowerCase().contains(q)))
          a,
    ];
  }

  bool _matchesCategory(_AssetCategory cat) {
    switch (_categoryFilter) {
      case 1:
        return cat == _AssetCategory.material;
      case 2:
        return cat == _AssetCategory.hdri;
      case 3:
        return cat == _AssetCategory.mesh;
      default:
        return true;
    }
  }

  static String _sanitizeBasename(String fullPath) {
    final normalized = fullPath.replaceAll('\\', '/');
    final rawBase = normalized.split('/').last;
    final cleaned = rawBase.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    if (cleaned.isEmpty) return 'video_clip';
    return cleaned.length > 64 ? '${cleaned.substring(0, 61)}…' : cleaned;
  }

  Future<void> _handleOpenVideoFile(BuildContext context) async {
    final pickedPath = await BuiFileDialog.openFile(
      context,
      provider: _mediaFsProvider,
      initialDirectory: '/studio/renders',
      title: 'Open Studio Dailies Video',
      filters: const <BuiFileFilterGroup>[
        BuiFileFilterGroup(
          label: 'Video Files',
          patterns: <String>[
            '*.mp4',
            '*.mov',
            '*.mkv',
            '*.webm',
            '*.avi',
            '*.mxf',
          ],
        ),
        BuiFileFilterGroup(label: 'All Files', patterns: <String>['*']),
      ],
    );
    if (!mounted || pickedPath == null || pickedPath.isEmpty) return;
    final safeName = _sanitizeBasename(pickedPath);
    final oldController = _videoController;
    final nextController = BuiProceduralVideoController(
      title: safeName,
      fps: 60.0,
      looping: oldController.isLooping,
      initialVolume: oldController.volume,
      autoPlay: true,
    );
    setState(() {
      _videoController = nextController;
      _previewHighContrastMode = false;
      _loadedMediaLabel = 'Loaded: $safeName';
    });
    oldController.dispose();
  }

  String _buildShaderPreviewSvg(_StudioAsset asset, double alpha) {
    final op = alpha.clamp(0.15, 1.0).toStringAsFixed(2);
    return '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 180 110">
  <defs>
    <radialGradient id="orb" cx="38%" cy="32%" r="62%">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.95"/>
      <stop offset="48%" stop-color="${asset.hexAccent}" stop-opacity="$op"/>
      <stop offset="100%" stop-color="#141820" stop-opacity="$op"/>
    </radialGradient>
  </defs>
  <ellipse cx="90" cy="94" rx="46" ry="9" fill="#000000" fill-opacity="0.38"/>
  <circle cx="90" cy="52" r="40" fill="url(#orb)" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="1.5"/>
  <ellipse cx="75" cy="36" rx="13" ry="7" transform="rotate(-24 75 36)" fill="#FFFFFF" fill-opacity="0.55"/>
</svg>
''';
  }

  void _setAllPanelsCollapsed(bool collapsed) {
    setState(() {
      _imagePanelCollapsed = collapsed;
      _videoPanelCollapsed = collapsed;
      _benchPanelCollapsed = collapsed;
    });
  }

  Widget _buildLeftAssetBrowser(
    List<_StudioAsset> visibleAssets,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final clampedIndex = visibleAssets.isEmpty
        ? -1
        : _selectedGridIndex.clamp(0, visibleAssets.length - 1);

    final gridItems = <BuiGridItem>[
      for (final a in visibleAssets)
        BuiGridItem(
          label: a.name,
          subtitle: a.subtitle,
          previewColor: a.previewColor,
          icon: a.icon,
          data: a,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BuiRow(
          spacing: metrics.columnSpace,
          children: <Widget>[
            BuiWeighted(
              weight: 1,
              child: BuiEnumRow(
                items: _categoryLabels,
                value: _categoryFilter,
                onChanged: (int v) => setState(() {
                  _categoryFilter = v;
                  _selectedGridIndex = 0;
                }),
              ),
            ),
            BuiWeighted(
              weight: 0,
              child: SizedBox(
                width: 148.0 * metrics.scale,
                child: BuiNumberSlider(
                  label: 'Tile',
                  value: _tileUnits,
                  min: 3.4,
                  max: 6.4,
                  step: 10.0,
                  precision: 1,
                  defaultValue: 4.4,
                  onChanged: (double v) => setState(() => _tileUnits = v),
                  tooltip: 'Adjust BuiGridView thumbnail size in Blender units',
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: metrics.spaceY * 1.5),
        BuiSearchField(
          value: _searchQuery,
          placeholder: 'Search studio materials, 8K HDRIs, & meshes…',
          onChanged: (String q) => setState(() {
            _searchQuery = q;
            _selectedGridIndex = 0;
          }),
        ),
        SizedBox(height: metrics.spaceY * 1.5),
        Expanded(
          child: BuiGridView(
            items: gridItems,
            selectedIndex: clampedIndex,
            tileUnits: _tileUnits,
            onSelected: (int idx) => setState(() => _selectedGridIndex = idx),
            onActivate: (int idx) => setState(() {
              _selectedGridIndex = idx;
              _materialNodeName = visibleAssets[idx].name;
            }),
            semanticLabel: 'Studio Asset Browser Thumbnail Grid',
          ),
        ),
        SizedBox(height: metrics.spaceY * 1.2),
        BuiLabel(
          text: visibleAssets.isEmpty
              ? 'No assets match "$_searchQuery".'
              : 'Showing ${visibleAssets.length} of ${_allAssets.length} assets · '
                    'Double-click tile to assign to active shader node.',
          icon: BuiIcons.assetManager,
          dim: true,
        ),
      ],
    );
  }

  Widget _buildImagePreviewPanel(_StudioAsset activeAsset, BuiMetrics metrics) {
    return BuiPanel(
      title: 'BuiImage · Alpha Checkerboard & Sanitized SVG',
      icon: BuiIcons.fileImage,
      collapsed: _imagePanelCollapsed,
      onToggle: (bool c) => setState(() => _imagePanelCollapsed = c),
      children: <Widget>[
        BuiRow(
          children: <Widget>[
            BuiWeighted(
              weight: 1,
              child: BuiColumn(
                children: <Widget>[
                  BuiLabel(text: activeAsset.name, bold: true),
                  BuiLabel(text: activeAsset.subtitle, dim: true),
                ],
              ),
            ),
            BuiWeighted(
              weight: 0,
              child: BuiImage.svg(
                _studioBadgeSvg,
                width: 126.0 * metrics.scale,
                height: 26.0 * metrics.scale,
                semanticLabel: 'Sanitized Inline SVG Verification Badge',
              ),
            ),
          ],
        ),
        SizedBox(
          height: 112.0 * metrics.scale,
          child: BuiImage.svg(
            _buildShaderPreviewSvg(activeAsset, _svgAlphaOpacity),
            showCheckerboard: _showCheckerboard,
            borderRadius: 4.0 * metrics.scale,
            fit: BoxFit.contain,
            semanticLabel: 'Shader orb preview over Blender alpha checkerboard',
          ),
        ),
        BuiRow(
          children: <Widget>[
            BuiCheckbox(
              label: 'Alpha Checkerboard',
              value: _showCheckerboard,
              onChanged: (bool v) => setState(() => _showCheckerboard = v),
            ),
            BuiNumberSlider(
              label: 'Orb Alpha',
              value: _svgAlphaOpacity,
              min: 0.15,
              max: 1.0,
              step: 5.0,
              precision: 2,
              defaultValue: 0.68,
              onChanged: (double v) => setState(() => _svgAlphaOpacity = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMediaPlayerPanel(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    return BuiPanel(
      title: 'BuiVideo & BuiProceduralVideoController',
      icon: BuiIcons.fileMovie,
      collapsed: _videoPanelCollapsed,
      onToggle: (bool c) => setState(() => _videoPanelCollapsed = c),
      children: <Widget>[
        ListenableBuilder(
          listenable: _videoController,
          builder: (BuildContext ctx, _) {
            final modeLabel = _previewHighContrastMode
                ? 'Active Engine: Standalone BuiVideo Turntable (Auto-Managed)'
                : 'Active Engine: BuiProceduralVideoController (60 fps VSync)';
            final badgeColor = _previewHighContrastMode
                ? const Color(0xFFD69E2E)
                : const Color(0xFF2E8B57);

            return BuiBox(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.spaceX * 2.0,
                vertical: metrics.spaceY * 1.2,
              ),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 8.0 * metrics.scale,
                      height: 8.0 * metrics.scale,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 6.0 * metrics.scale),
                    Expanded(
                      child: Text(
                        modeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.textHi,
                          bold: true,
                        ),
                      ),
                    ),
                  ],
                ),
                BuiLabel(text: _loadedMediaLabel, dim: true),
              ],
            );
          },
        ),
        BuiRow(
          children: <Widget>[
            BuiWeighted(
              weight: 1,
              child: BuiButton(
                text: 'Open Video File…',
                icon: BuiIcons.fileFolder,
                activeDefault: true,
                onPressed: () {
                  unawaited(_handleOpenVideoFile(context));
                },
                tooltip:
                    'Open modal BuiFileDialog video picker (for hardware playback, see flutter_bui_media)',
              ),
            ),
            BuiWeighted(
              weight: 0,
              child: BuiToggle(
                label: 'Cycles Turntable Demo',
                icon: BuiIcons.shadingRendered,
                value: _previewHighContrastMode,
                onChanged: (bool v) =>
                    setState(() => _previewHighContrastMode = v),
                tooltip:
                    'Switch between controlled clip preview and BuiVideo self-managed turntable',
              ),
            ),
          ],
        ),
        BuiVideo(
          controller: _previewHighContrastMode ? null : _videoController,
          height: 184.0 * metrics.scale,
          fps: 60.0,
          autoPlay: _previewHighContrastMode,
          semanticLabel: 'Studio Review Media Player',
        ),
      ],
    );
  }

  Widget _buildBenchmarkStressPanel(BuiMetrics metrics) {
    final count = _stressWidgetCount.round().clamp(1, 64);

    return BuiPanel(
      title: 'Panel Animation & Benchmark Stress (${count}x Live Controls)',
      icon: BuiIcons.preferences,
      collapsed: _benchPanelCollapsed,
      onToggle: (bool c) => setState(() => _benchPanelCollapsed = c),
      children: <Widget>[
        BuiRow(
          align: true,
          children: <Widget>[
            BuiButton(
              text: 'Expand All Panels',
              icon: BuiIcons.triaDown,
              onPressed: () => _setAllPanelsCollapsed(false),
              tooltip: 'Animate all panels open (0.30s sqrt(t) curve)',
            ),
            BuiButton(
              text: 'Collapse All Panels',
              icon: BuiIcons.triaRight,
              onPressed: () => _setAllPanelsCollapsed(true),
              tooltip:
                  'Animate all panels closed (or Ctrl+Click any header to solo)',
            ),
          ],
        ),
        BuiTextField(
          label: 'Node',
          value: _materialNodeName,
          icon: BuiIcons.nodeMaterial,
          live: true,
          onChanged: (String v) => setState(() => _materialNodeName = v),
        ),
        BuiRow(
          children: <Widget>[
            BuiCheckbox(
              label: 'Cast Shadows',
              value: _castShadows,
              onChanged: (bool v) => setState(() => _castShadows = v),
            ),
            BuiNumberSlider(
              label: 'Strength',
              value: _shaderStrength,
              min: 0.0,
              max: 1.0,
              step: 5.0,
              precision: 2,
              onChanged: (double v) => setState(() => _shaderStrength = v),
            ),
          ],
        ),
        const BuiSeparator(),
        BuiNumberSlider(
          label: 'Stress Controls',
          value: _stressWidgetCount,
          min: 2.0,
          max: 64.0,
          step: 100.0,
          isInt: true,
          defaultValue: 12.0,
          onChanged: (double v) => setState(() => _stressWidgetCount = v),
          tooltip:
              'Dynamically mount up to 64 interactive Blender controls inside this animated panel',
        ),
        BuiColumn(
          align: true,
          children: <Widget>[
            for (var i = 0; i < count; i++)
              BuiRow(
                children: <Widget>[
                  BuiWeighted(
                    weight: 0,
                    child: BuiCheckbox(
                      label: 'Ch ${i + 1}',
                      value: _stressFlags[i],
                      onChanged: (bool next) =>
                          setState(() => _stressFlags[i] = next),
                    ),
                  ),
                  BuiWeighted(
                    weight: 1,
                    child: BuiNumberSlider(
                      label: 'Weight #${i + 1}',
                      value: _stressValues[i],
                      min: 0.0,
                      max: 1.0,
                      step: 5.0,
                      precision: 2,
                      enabled: _stressFlags[i],
                      onChanged: (double next) =>
                          setState(() => _stressValues[i] = next),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final visibleAssets = _filteredAssets();
    final activeAsset = visibleAssets.isNotEmpty
        ? visibleAssets[_selectedGridIndex.clamp(0, visibleAssets.length - 1)]
        : _allAssets.first;

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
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
              children: <Widget>[
                const BuiWeighted(
                  weight: 0,
                  child: BuiLabel(
                    text: 'Studio Asset Browser & Media Workbench',
                    icon: BuiIcons.assetManager,
                    bold: true,
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiLabel(
                    text:
                        'Selected: ${activeAsset.name} (${activeAsset.subtitle})',
                    align: TextAlign.right,
                    dim: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(metrics.panelBodyInset),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: _buildLeftAssetBrowser(
                      visibleAssets,
                      theme,
                      metrics,
                    ),
                  ),
                  SizedBox(width: metrics.columnSpace * 1.4),
                  Expanded(
                    flex: 6,
                    child: BuiScrollView(
                      child: BuiPanelGroup(
                        children: <Widget>[
                          _buildImagePreviewPanel(activeAsset, metrics),
                          _buildMediaPlayerPanel(context, theme, metrics),
                          _buildBenchmarkStressPanel(metrics),
                        ],
                      ),
                    ),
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
