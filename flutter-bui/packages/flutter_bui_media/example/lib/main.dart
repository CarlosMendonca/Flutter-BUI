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

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_media/flutter_bui_media.dart';

void main() {
  final themeParam = Uri.base.queryParameters['theme']?.toLowerCase();
  final initialIsDark = themeParam != 'light';
  runApp(BuiMediaExampleApp(initialIsDark: initialIsDark));
}

class _StudioClip {
  const _StudioClip({
    required this.name,
    required this.codec,
    required this.colorSpace,
    required this.seekPosition,
    required this.duration,
  });

  final String name;
  final String codec;
  final String colorSpace;
  final Duration seekPosition;
  final Duration duration;
}

class _DialogLogEntry {
  const _DialogLogEntry({
    required this.action,
    required this.detail,
    required this.icon,
  });

  final String action;
  final String detail;
  final BuiIconData icon;
}

/// Full-window Blender-styled showcase app demonstrating
/// [BuiVideoPlayerController], [BuiVideo], [BuiProceduralVideoController]
/// fallback on headless/unimplemented runtimes, and [BuiNativeFileDialog]
/// presets.
class BuiMediaExampleApp extends StatefulWidget {
  const BuiMediaExampleApp({super.key, this.initialIsDark = true});

  final bool initialIsDark;

  @override
  State<BuiMediaExampleApp> createState() => _BuiMediaExampleAppState();
}

class _BuiMediaExampleAppState extends State<BuiMediaExampleApp> {
  static const List<_StudioClip> _studioClips = <_StudioClip>[
    _StudioClip(
      name: 'SH042_Cycles_Turntable_v03.mp4',
      codec: 'H.265 / 10-bit 4:2:2',
      colorSpace: 'AgX — Punchy',
      seekPosition: Duration(milliseconds: 3600),
      duration: Duration(seconds: 12),
    ),
    _StudioClip(
      name: 'SH018_ShaderBall_Lookdev.mov',
      codec: 'ProRes 4444 XQ',
      colorSpace: 'Linear Rec.709',
      seekPosition: Duration(milliseconds: 6200),
      duration: Duration(seconds: 12),
    ),
    _StudioClip(
      name: 'SH091_Volumetric_Cloud_Pass.mkv',
      codec: 'FFV1 Lossless',
      colorSpace: 'AgX — High Contrast',
      seekPosition: Duration(milliseconds: 8900),
      duration: Duration(seconds: 12),
    ),
  ];

  static const List<double> _speedOptions = <double>[0.5, 1.0, 1.5, 2.0];
  static const String _defaultSampleUrl =
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  late bool _isDark;
  double _scale = 1.0;
  double _splitRatio = 0.65;
  int _selectedClipIndex = 0;
  int _fitIndex = 0;
  int _speedIndex = 1;
  bool _preferProcedural = false;
  String _networkUrl = _defaultSampleUrl;

  BuiVideoPlayerController? _videoPlayerController;
  late final BuiProceduralVideoController _proceduralController;

  String _selectedFile = 'SH042_Cycles_Turntable_v03.mp4 (studio turntable)';
  String _outputDirectory = '/renders/sh042/dailies_exr/';
  final List<_DialogLogEntry> _dialogLog = <_DialogLogEntry>[
    const _DialogLogEntry(
      action: 'Video Open',
      detail: 'SH042_Cycles_Turntable_v03.mp4 (1920×1080 · 60 fps)',
      icon: BuiIcons.fileMovie,
    ),
    const _DialogLogEntry(
      action: 'Output Dir',
      detail: '/renders/sh042/dailies_exr/',
      icon: BuiIcons.fileFolder,
    ),
    const _DialogLogEntry(
      action: 'Preset Ready',
      detail: '5 BuiFileTypeGroup presets registered',
      icon: BuiIcons.filebrowser,
    ),
  ];

  BuiVideoController get _activeController =>
      (_preferProcedural || _videoPlayerController == null)
      ? _proceduralController
      : _videoPlayerController!;

  @override
  void initState() {
    super.initState();
    _isDark = widget.initialIsDark;

    final initialClip = _studioClips.first;
    _proceduralController = BuiProceduralVideoController(
      duration: initialClip.duration,
      title: initialClip.name,
      fps: 60.0,
      autoPlay: false,
      looping: true,
      initialVolume: 0.8,
    )..addListener(_onControllerChanged);
    unawaited(_proceduralController.seekTo(initialClip.seekPosition));

    final videoPlayer = BuiVideoPlayerController(
      autoPlay: false,
      looping: true,
      initialVolume: 0.8,
      fallbackDuration: initialClip.duration,
      fallbackTitle: initialClip.name,
    )..addListener(_onControllerChanged);
    unawaited(videoPlayer.seekTo(initialClip.seekPosition));
    _videoPlayerController = videoPlayer;
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _proceduralController
      ..removeListener(_onControllerChanged)
      ..dispose();
    final videoPlayer = _videoPlayerController;
    if (videoPlayer != null) {
      videoPlayer
        ..removeListener(_onControllerChanged)
        ..dispose();
    }
    super.dispose();
  }

  void _recordDialog(String action, String detail, BuiIconData icon) {
    _dialogLog.insert(
      0,
      _DialogLogEntry(action: action, detail: detail, icon: icon),
    );
    if (_dialogLog.length > 6) {
      _dialogLog.removeLast();
    }
  }

  static String _basename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final parts = normalized.split('/');
    return parts.isEmpty ? path : parts.last;
  }

  void _selectStudioClip(int index) {
    final clip = _studioClips[index];
    setState(() {
      _selectedClipIndex = index;
      _selectedFile = '${clip.name} (studio turntable)';
      _recordDialog('Clip Loaded', clip.name, BuiIcons.sequence);
    });
    unawaited(_activeController.seekTo(clip.seekPosition));
  }

  void _setPlaybackSpeed(int index) {
    final speed = _speedOptions[index];
    setState(() => _speedIndex = index);
    final videoPlayer = _videoPlayerController;
    if (videoPlayer != null) {
      unawaited(videoPlayer.setPlaybackSpeed(speed));
    }
  }

  Future<void> _loadNetworkUrl([String? overrideUrl]) async {
    final url = (overrideUrl ?? _networkUrl).trim();
    if (url.isEmpty) return;
    setState(() {
      _preferProcedural = false;
      _networkUrl = url;
      _selectedFile = url;
      _recordDialog('Open URL', url, BuiIcons.url);
    });
    final videoPlayer = _videoPlayerController;
    if (videoPlayer != null) {
      await videoPlayer.open(url, play: true);
    }
  }

  Future<void> _openVideoFile() async {
    final path = await BuiNativeFileDialog.openFile(
      typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
      confirmButtonText: 'Open Video',
    );
    if (!mounted) return;
    if (path == null) {
      setState(() {
        _recordDialog(
          'Open Video',
          'Dialog cancelled (BuiFileTypeGroup.videos)',
          BuiIcons.fileMovie,
        );
      });
      return;
    }
    final name = _basename(path);
    setState(() {
      _selectedFile = path;
      _recordDialog('Open Video', name, BuiIcons.fileMovie);
    });
    final videoPlayer = _videoPlayerController;
    if (!_preferProcedural && videoPlayer != null) {
      await videoPlayer.open(path, play: true);
    } else {
      await _proceduralController.seekTo(Duration.zero);
      await _proceduralController.play();
    }
  }

  Future<void> _openTypedPreset({
    required String actionLabel,
    required BuiFileTypeGroup group,
    required BuiIconData icon,
  }) async {
    final path = await BuiNativeFileDialog.openFile(
      typeGroups: <BuiFileTypeGroup>[group],
      confirmButtonText: 'Select ${group.label}',
    );
    if (!mounted) return;
    setState(() {
      if (path != null) {
        _selectedFile = path;
        _recordDialog(actionLabel, _basename(path), icon);
      } else {
        _recordDialog(actionLabel, 'Cancelled (${group.label})', icon);
      }
    });
  }

  Future<void> _openMultipleAssets() async {
    final paths = await BuiNativeFileDialog.openFiles(
      typeGroups: const <BuiFileTypeGroup>[
        BuiFileTypeGroup.videos,
        BuiFileTypeGroup.images,
        BuiFileTypeGroup.threeDAssets,
      ],
      confirmButtonText: 'Import Assets',
    );
    if (!mounted) return;
    setState(() {
      if (paths.isNotEmpty) {
        _selectedFile = '${paths.length} asset(s) queued';
        _recordDialog(
          'Multi-Select',
          '${paths.length} file(s): ${_basename(paths.first)}',
          BuiIcons.importIcon,
        );
      } else {
        _recordDialog(
          'Multi-Select',
          'Cancelled multi-file picker',
          BuiIcons.importIcon,
        );
      }
    });
  }

  Future<void> _saveRenderFile() async {
    final path = await BuiNativeFileDialog.saveFile(
      typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
      suggestedName: 'cycles_turntable_review.mp4',
      confirmButtonText: 'Save Render',
    );
    if (!mounted) return;
    setState(() {
      if (path != null) {
        _selectedFile = 'Export target: $path';
        _recordDialog('Save Render', _basename(path), BuiIcons.exportIcon);
      } else {
        _recordDialog(
          'Save Render',
          'Save dialog cancelled',
          BuiIcons.exportIcon,
        );
      }
    });
  }

  Future<void> _selectOutputDirectory() async {
    final dir = await BuiNativeFileDialog.selectDirectory(
      confirmButtonText: 'Select Render Folder',
    );
    if (!mounted) return;
    setState(() {
      if (dir != null) {
        _outputDirectory = dir;
        _selectedFile = 'Output dir: $dir';
        _recordDialog('Select Folder', dir, BuiIcons.fileFolder);
      } else {
        _recordDialog(
          'Select Folder',
          'Folder picker cancelled',
          BuiIcons.fileFolder,
        );
      }
    });
  }

  String _formatTimecode(Duration d) {
    final totalMs = d.inMilliseconds < 0 ? 0 : d.inMilliseconds;
    final mins = (totalMs ~/ 60000).toString().padLeft(2, '0');
    final secs = ((totalMs % 60000) ~/ 1000).toString().padLeft(2, '0');
    final frames = (((totalMs % 1000) / 1000.0) * 60.0)
        .floor()
        .clamp(0, 59)
        .toString()
        .padLeft(2, '0');
    return '$mins:$secs.$frames';
  }

  String get _backendBadgeText {
    if (_preferProcedural) {
      return 'Procedural Turntable';
    }
    final vp = _videoPlayerController;
    if (vp == null) {
      return 'video_player (Procedural Fallback)';
    }
    if (vp.isUsingFallback) {
      return kIsWeb
          ? 'video_player + Procedural Preview'
          : 'video_player (${vp.backendName})';
    }
    return 'video_player (${vp.backendName})';
  }

  @override
  Widget build(BuildContext context) {
    return BuiApp(
      title: 'BUI Media Showcase',
      theme: _isDark ? BuiThemeData.dark() : BuiThemeData.light(),
      scale: _scale,
      home: Builder(builder: _buildWorkspace),
    );
  }

  Widget _buildWorkspace(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final width = MediaQuery.sizeOf(context).width;

    final viewportPane = _buildViewportPane(context, theme, metrics);
    final inspectorPane = _buildInspectorPane(context, theme, metrics);

    final Widget body;
    if (width >= 820.0) {
      body = BuiSplitter(
        axis: Axis.horizontal,
        ratio: _splitRatio,
        minExtent: 280.0 * metrics.scale,
        onRatioChanged: (double r) {
          setState(() => _splitRatio = r.clamp(0.45, 0.78));
        },
        first: viewportPane,
        second: inspectorPane,
      );
    } else {
      body = SingleChildScrollView(
        padding: EdgeInsets.all(8.0 * metrics.scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(height: 420.0 * metrics.scale, child: viewportPane),
            SizedBox(height: 8.0 * metrics.scale),
            inspectorPane,
          ],
        ),
      );
    }

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopbar(context, theme, metrics),
          Container(height: metrics.px, color: theme.panelOutline),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildTopbar(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final s = metrics.scale;
    final barHeight = (32.0 * s).roundToDouble();

    return ColoredBox(
      color: theme.headerBg,
      child: SizedBox(
        height: barHeight,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 10.0 * s),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: MediaQuery.sizeOf(context).width - 20.0 * s,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    BuiIcon(BuiIcons.blender, size: metrics.iconSize * 1.1),
                    SizedBox(width: 6.0 * s),
                    Text(
                      'flutter_bui_media',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.brightness == Brightness.dark
                            ? theme.textHi
                            : theme.text,
                        bold: true,
                      ),
                    ),
                    SizedBox(width: 8.0 * s),
                    _buildPill(
                      theme: theme,
                      metrics: metrics,
                      text: 'Video Sequencer & Native Dialogs',
                    ),
                    SizedBox(width: 8.0 * s),
                    _buildPill(
                      theme: theme,
                      metrics: metrics,
                      text: _backendBadgeText,
                      accent: true,
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 184.0 * s,
                      child: BuiEnumRow(
                        items: const <String>['video_player', 'Turntable'],
                        value: _preferProcedural ? 1 : 0,
                        onChanged: (int v) {
                          setState(() => _preferProcedural = v == 1);
                        },
                      ),
                    ),
                    SizedBox(width: 8.0 * s),
                    SizedBox(
                      width: 112.0 * s,
                      child: BuiEnumRow(
                        items: const <String>['1.0x', '1.15x'],
                        value: _scale > 1.05 ? 1 : 0,
                        onChanged: (int v) {
                          setState(() => _scale = v == 1 ? 1.15 : 1.0);
                        },
                      ),
                    ),
                    SizedBox(width: 8.0 * s),
                    SizedBox(
                      width: 118.0 * s,
                      child: BuiEnumRow(
                        items: const <String>['Dark', 'Light'],
                        value: _isDark ? 0 : 1,
                        onChanged: (int v) {
                          setState(() => _isDark = v == 0);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required String text,
    bool accent = false,
  }) {
    final s = metrics.scale;
    final accentColor = theme.toggle.innerSelected;
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.0 * s, vertical: 2.0 * s),
      decoration: BoxDecoration(
        color: accent
            ? accentColor.withValues(alpha: isDark ? 0.24 : 0.90)
            : theme.box.inner.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4.0 * s),
        border: Border.all(
          color: accent
              ? accentColor.withValues(alpha: isDark ? 0.70 : 1.0)
              : theme.panelOutline,
          width: metrics.px,
        ),
      ),
      child: Text(
        text,
        style: BuiTypography.style(
          metrics: metrics,
          color: accent ? theme.textHi : theme.text.withValues(alpha: 0.85),
          fontSizeOverride: 10.5 * s,
          bold: accent,
        ),
      ),
    );
  }

  Widget _buildViewportPane(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final s = metrics.scale;
    final ctrl = _activeController;
    final activeClip = _studioClips[_selectedClipIndex];
    final fit = _fitIndex == 0 ? BoxFit.contain : BoxFit.cover;
    final videoSize = ctrl.videoSize;

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Sub-header strip for active shot metadata
          ColoredBox(
            color: theme.panelHeader,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12.0 * s,
                vertical: 6.0 * s,
              ),
              child: Row(
                children: <Widget>[
                  BuiIcon(BuiIcons.sequence, size: metrics.iconSize),
                  SizedBox(width: 6.0 * s),
                  Expanded(
                    child: Text(
                      activeClip.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.brightness == Brightness.dark
                            ? theme.textHi
                            : theme.text,
                        bold: true,
                      ),
                    ),
                  ),
                  _buildPill(
                    theme: theme,
                    metrics: metrics,
                    text:
                        '${videoSize.width.round()}×${videoSize.height.round()}',
                  ),
                  SizedBox(width: 6.0 * s),
                  _buildPill(theme: theme, metrics: metrics, text: '60 fps'),
                  SizedBox(width: 6.0 * s),
                  _buildPill(
                    theme: theme,
                    metrics: metrics,
                    text: activeClip.colorSpace,
                  ),
                ],
              ),
            ),
          ),
          Container(height: metrics.px, color: theme.panelOutline),
          // Primary BuiVideo viewport
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(10.0 * s),
              child: BuiVideo(
                controller: ctrl,
                fit: fit,
                fps: 60.0,
                semanticLabel: 'Studio Review Media Player',
              ),
            ),
          ),
          Container(height: metrics.px, color: theme.panelOutline),
          // Transport & Studio Dailies Strip
          ColoredBox(
            color: theme.panelBack,
            child: Padding(
              padding: EdgeInsets.all(10.0 * s),
              child: BuiColumn(
                spacing: 8.0 * s,
                children: <Widget>[
                  BuiRow(
                    spacing: 8.0 * s,
                    children: <Widget>[
                      BuiWeighted(
                        weight: 0,
                        child: SizedBox(
                          width: 112.0 * s,
                          child: BuiButton(
                            text: ctrl.isPlaying ? 'Pause' : 'Play',
                            icon: ctrl.isPlaying
                                ? BuiIcons.pause
                                : BuiIcons.play,
                            activeDefault: true,
                            onPressed: () {
                              if (ctrl.isPlaying) {
                                unawaited(ctrl.pause());
                              } else {
                                unawaited(ctrl.play());
                              }
                            },
                          ),
                        ),
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: SizedBox(
                          width: 96.0 * s,
                          child: BuiButton(
                            text: 'Restart',
                            icon: BuiIcons.loopBack,
                            onPressed: () =>
                                unawaited(ctrl.seekTo(Duration.zero)),
                          ),
                        ),
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: SizedBox(
                          width: 92.0 * s,
                          child: BuiToggle(
                            label: 'Loop',
                            icon: BuiIcons.loopForwards,
                            value: ctrl.isLooping,
                            onChanged: (bool loop) =>
                                unawaited(ctrl.setLooping(loop)),
                          ),
                        ),
                      ),
                      BuiWeighted(
                        weight: 1,
                        child: BuiNumberSlider(
                          label: 'Volume',
                          value: ctrl.volume * 100.0,
                          min: 0.0,
                          max: 100.0,
                          step: 100.0,
                          precision: 0,
                          suffix: '%',
                          defaultValue: 80.0,
                          onChanged: (double v) =>
                              unawaited(ctrl.setVolume(v / 100.0)),
                        ),
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: SizedBox(
                          width: 144.0 * s,
                          child: BuiEnumRow(
                            items: const <String>['Contain', 'Cover'],
                            value: _fitIndex,
                            onChanged: (int v) => setState(() => _fitIndex = v),
                          ),
                        ),
                      ),
                    ],
                  ),
                  BuiRow(
                    spacing: 8.0 * s,
                    children: <Widget>[
                      const BuiWeighted(
                        weight: 0,
                        child: BuiLabel(
                          text: 'Playback Speed',
                          icon: BuiIcons.time,
                          dim: true,
                        ),
                      ),
                      BuiWeighted(
                        weight: 1,
                        child: BuiEnumRow(
                          items: const <String>['0.5x', '1.0x', '1.5x', '2.0x'],
                          value: _speedIndex,
                          onChanged: _setPlaybackSpeed,
                        ),
                      ),
                    ],
                  ),
                  BuiRow(
                    spacing: 8.0 * s,
                    children: <Widget>[
                      const BuiWeighted(
                        weight: 0,
                        child: BuiLabel(
                          text: 'Studio Dailies',
                          icon: BuiIcons.renderAnimation,
                          dim: true,
                        ),
                      ),
                      BuiWeighted(
                        weight: 1,
                        child: BuiEnumRow(
                          items: const <String>[
                            'SH042 Turntable',
                            'SH018 Shader Ball',
                            'SH091 Volumetric',
                          ],
                          value: _selectedClipIndex,
                          onChanged: _selectStudioClip,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectorPane(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final s = metrics.scale;
    final ctrl = _activeController;
    final vp = _videoPlayerController;
    final activeClip = _studioClips[_selectedClipIndex];

    return ColoredBox(
      color: theme.regionBg,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(10.0 * s),
        child: BuiColumn(
          spacing: 8.0 * s,
          children: <Widget>[
            BuiPanel(
              title: 'Native OS File Dialogs',
              icon: BuiIcons.filebrowser,
              children: <Widget>[
                const BuiLabel(
                  text: 'BuiNativeFileDialog (package:file_selector)',
                  dim: true,
                ),
                BuiRow(
                  spacing: 6.0 * s,
                  children: <Widget>[
                    BuiButton(
                      text: 'Open Video...',
                      icon: BuiIcons.fileMovie,
                      activeDefault: true,
                      onPressed: () => unawaited(_openVideoFile()),
                    ),
                    BuiButton(
                      text: 'Select Folder...',
                      icon: BuiIcons.fileFolder,
                      onPressed: () => unawaited(_selectOutputDirectory()),
                    ),
                  ],
                ),
                BuiRow(
                  spacing: 6.0 * s,
                  children: <Widget>[
                    BuiButton(
                      text: 'Save Render...',
                      icon: BuiIcons.exportIcon,
                      onPressed: () => unawaited(_saveRenderFile()),
                    ),
                    BuiButton(
                      text: 'Multi-Select...',
                      icon: BuiIcons.importIcon,
                      onPressed: () => unawaited(_openMultipleAssets()),
                    ),
                  ],
                ),
                const BuiSeparator(),
                const BuiLabel(
                  text: 'Typed BuiFileTypeGroup Presets',
                  dim: true,
                ),
                BuiRow(
                  spacing: 6.0 * s,
                  children: <Widget>[
                    BuiButton(
                      text: 'Blender (.blend)',
                      icon: BuiIcons.fileBlend,
                      onPressed: () => unawaited(
                        _openTypedPreset(
                          actionLabel: 'Blender File',
                          group: BuiFileTypeGroup.blenderFiles,
                          icon: BuiIcons.fileBlend,
                        ),
                      ),
                    ),
                    BuiButton(
                      text: '3D Assets',
                      icon: BuiIcons.file3d,
                      onPressed: () => unawaited(
                        _openTypedPreset(
                          actionLabel: '3D Asset',
                          group: BuiFileTypeGroup.threeDAssets,
                          icon: BuiIcons.file3d,
                        ),
                      ),
                    ),
                  ],
                ),
                BuiRow(
                  spacing: 6.0 * s,
                  children: <Widget>[
                    BuiButton(
                      text: 'Images / EXR',
                      icon: BuiIcons.fileImage,
                      onPressed: () => unawaited(
                        _openTypedPreset(
                          actionLabel: 'Image File',
                          group: BuiFileTypeGroup.images,
                          icon: BuiIcons.fileImage,
                        ),
                      ),
                    ),
                    BuiButton(
                      text: 'Python (.py)',
                      icon: BuiIcons.fileScript,
                      onPressed: () => unawaited(
                        _openTypedPreset(
                          actionLabel: 'Python Script',
                          group: BuiFileTypeGroup.pythonScripts,
                          icon: BuiIcons.fileScript,
                        ),
                      ),
                    ),
                  ],
                ),
                const BuiSeparator(),
                const BuiLabel(
                  text: 'Network Stream (HTTP / HTTPS / RTSP / RTMP)',
                  dim: true,
                ),
                BuiRow(
                  spacing: 6.0 * s,
                  children: <Widget>[
                    BuiWeighted(
                      weight: 1,
                      child: BuiTextField(
                        value: _networkUrl,
                        placeholder: 'https://... or rtsp://...',
                        icon: BuiIcons.url,
                        live: true,
                        onChanged: (String value) {
                          setState(() => _networkUrl = value);
                        },
                        onSubmitted: (String value) {
                          unawaited(_loadNetworkUrl(value));
                        },
                      ),
                    ),
                    BuiWeighted(
                      weight: 0,
                      child: SizedBox(
                        width: 96.0 * s,
                        child: BuiButton(
                          text: 'Load URL',
                          icon: BuiIcons.world,
                          onPressed: () => unawaited(_loadNetworkUrl()),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            BuiPanel(
              title: 'Playback & Stream Inspector',
              icon: BuiIcons.preferences,
              children: <Widget>[
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Backend',
                  _preferProcedural
                      ? 'Procedural Turntable'
                      : (vp?.backendName ?? 'Procedural Fallback'),
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Native Plugin',
                  (vp?.isNativeBackendRegistered ?? false)
                      ? 'Registered'
                      : 'Not Registered',
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Speed',
                  '${(vp?.playbackSpeed ?? _speedOptions[_speedIndex]).toStringAsFixed(1)}x',
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Error Code',
                  vp?.lastErrorCode ?? 'None',
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Timecode',
                  '${_formatTimecode(ctrl.position)} / ${_formatTimecode(ctrl.duration)}',
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Resolution',
                  '${ctrl.videoSize.width.round()} × ${ctrl.videoSize.height.round()} @ 60 fps',
                ),
                _buildMetadataRow(theme, metrics, 'Codec', activeClip.codec),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Color Space',
                  activeClip.colorSpace,
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'Output Dir',
                  _outputDirectory,
                ),
                _buildMetadataRow(
                  theme,
                  metrics,
                  'URI Guard',
                  'Null-byte & control-char sanitized',
                ),
              ],
            ),
            BuiPanel(
              title: 'Session & Dialog Log',
              icon: BuiIcons.outliner,
              children: <Widget>[
                BuiLabel(text: 'Active: $_selectedFile', icon: BuiIcons.info),
                const BuiSeparator(),
                for (final entry in _dialogLog)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.0 * s,
                      vertical: 5.0 * s,
                    ),
                    decoration: BoxDecoration(
                      color: theme.box.inner.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(4.0 * s),
                      border: Border.all(
                        color: theme.panelOutline.withValues(alpha: 0.65),
                        width: metrics.px,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        BuiIcon(entry.icon, size: metrics.iconSize),
                        SizedBox(width: 6.0 * s),
                        Text(
                          '${entry.action}:',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: theme.brightness == Brightness.dark
                                ? theme.textHi
                                : theme.text,
                            bold: true,
                          ),
                        ),
                        SizedBox(width: 6.0 * s),
                        Expanded(
                          child: Text(
                            entry.detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: theme.text.withValues(alpha: 0.78),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow(
    BuiThemeData theme,
    BuiMetrics metrics,
    String label,
    String value,
  ) {
    final s = metrics.scale;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 92.0 * s,
          child: Text(
            label,
            style: BuiTypography.style(
              metrics: metrics,
              color: theme.text.withValues(alpha: 0.72),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: BuiTypography.style(
              metrics: metrics,
              color: theme.brightness == Brightness.dark
                  ? theme.textHi
                  : theme.text,
              bold: true,
            ),
          ),
        ),
      ],
    );
  }
}
