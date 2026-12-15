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
import 'package:flutter_bui_media/flutter_bui_media.dart';

import 'shared_chrome.dart';

class _TurntablePreset {
  const _TurntablePreset({
    required this.label,
    required this.title,
    required this.size,
    required this.duration,
    required this.seekTo,
  });

  final String label;
  final String title;
  final Size size;
  final Duration duration;
  final Duration seekTo;
}

const List<_TurntablePreset> _turntablePresets = <_TurntablePreset>[
  _TurntablePreset(
    label: 'SH042 1080p',
    title: 'SH042_Cycles_Turntable_v03.mp4',
    size: Size(1920, 1080),
    duration: Duration(seconds: 12),
    seekTo: Duration(milliseconds: 3200),
  ),
  _TurntablePreset(
    label: 'SH018 4K',
    title: 'SH018_ShaderBall_Lookdev.mov',
    size: Size(3840, 2160),
    duration: Duration(seconds: 16),
    seekTo: Duration(milliseconds: 6400),
  ),
  _TurntablePreset(
    label: 'SH091 Scope',
    title: 'SH091_Volumetric_Cloud_Pass.mkv',
    size: Size(2560, 1080),
    duration: Duration(seconds: 10),
    seekTo: Duration(milliseconds: 4800),
  ),
];

/// Route `/video/fallback`: Demonstrates `BuiVideoPlayerController` procedural
/// fallback configuration, `BoxFit` modes, and runtime fallback inspection.
class VideoFallbackRoute extends StatefulWidget {
  const VideoFallbackRoute({super.key});

  @override
  State<VideoFallbackRoute> createState() => _VideoFallbackRouteState();
}

class _VideoFallbackRouteState extends State<VideoFallbackRoute> {
  int _presetIndex = 0;
  int _fitIndex = 0;
  late BuiVideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _createController(_turntablePresets[_presetIndex]);
  }

  BuiVideoPlayerController _createController(_TurntablePreset preset) {
    final ctrl = BuiVideoPlayerController(
      looping: true,
      initialVolume: 0.8,
      fallbackDuration: preset.duration,
      fallbackVideoSize: preset.size,
      fallbackTitle: preset.title,
      fallbackFps: 60.0,
    )..addListener(_onChanged);
    unawaited(ctrl.seekTo(preset.seekTo));
    return ctrl;
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _selectPreset(int index) {
    if (index == _presetIndex) return;
    final old = _controller;
    final next = _createController(_turntablePresets[index]);
    setState(() {
      _presetIndex = index;
      _controller = next;
    });
    old
      ..removeListener(_onChanged)
      ..dispose();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;
    final size = _controller.videoSize;

    return ColoredBox(
      color: theme.regionBg,
      child: Padding(
        padding: EdgeInsets.all(10.0 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 6.0 * s,
              runSpacing: 6.0 * s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                PlaygroundBadge(
                  text: _controller.isUsingFallback
                      ? 'isUsingFallback: true'
                      : 'Native VideoPlayerPlatform',
                  accent: true,
                ),
                PlaygroundBadge(
                  text: '${size.width.round()}×${size.height.round()} · 60 fps',
                ),
                PlaygroundBadge(
                  text:
                      '${formatTimecode(_controller.position)} / ${formatTimecode(_controller.duration)}',
                ),
              ],
            ),
            SizedBox(height: 8.0 * s),
            Expanded(
              child: BuiVideo(
                controller: _controller,
                fit: _fitIndex == 0 ? BoxFit.contain : BoxFit.cover,
                fps: 60.0,
                semanticLabel: 'Procedural fallback preview',
              ),
            ),
            SizedBox(height: 8.0 * s),
            BuiRow(
              spacing: 8.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 2,
                  child: BuiEnumRow(
                    items: <String>[for (final p in _turntablePresets) p.label],
                    value: _presetIndex,
                    onChanged: _selectPreset,
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiEnumRow(
                    items: const <String>['Contain', 'Cover'],
                    value: _fitIndex,
                    onChanged: (int v) => setState(() => _fitIndex = v),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Route `/video/transport`: Interactive transport, seeking, loop, volume, and
/// mute controls driving `BuiVideoPlayerController`.
class VideoTransportRoute extends StatefulWidget {
  const VideoTransportRoute({super.key});

  @override
  State<VideoTransportRoute> createState() => _VideoTransportRouteState();
}

class _VideoTransportRouteState extends State<VideoTransportRoute> {
  late final BuiVideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiVideoPlayerController(
      looping: true,
      initialVolume: 0.75,
      fallbackDuration: const Duration(seconds: 12),
      fallbackTitle: 'Transport & Audio Test Reel',
    )..addListener(_onChanged);
    unawaited(_controller.seek(const Duration(seconds: 3)));
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;

    return ColoredBox(
      color: theme.regionBg,
      child: Padding(
        padding: EdgeInsets.all(10.0 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: BuiVideo(
                controller: _controller,
                fps: 60.0,
                semanticLabel: 'Transport controls video preview',
              ),
            ),
            SizedBox(height: 8.0 * s),
            BuiRow(
              spacing: 6.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: _controller.isPlaying ? 'Pause' : 'Play',
                    icon: _controller.isPlaying
                        ? BuiIcons.pause
                        : BuiIcons.play,
                    activeDefault: true,
                    onPressed: () => unawaited(_controller.togglePlayPause()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: '00:00',
                    icon: BuiIcons.loopBack,
                    onPressed: () => unawaited(_controller.seek(Duration.zero)),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: '+2s',
                    icon: BuiIcons.ff,
                    onPressed: () {
                      final next =
                          _controller.position + const Duration(seconds: 2);
                      final target = next > _controller.duration
                          ? _controller.duration
                          : next;
                      unawaited(_controller.seekTo(target));
                    },
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiToggle(
                    label: 'Loop',
                    icon: BuiIcons.loopForwards,
                    value: _controller.isLooping,
                    onChanged: (bool loop) =>
                        unawaited(_controller.setLooping(loop)),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.0 * s),
            BuiRow(
              spacing: 6.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 1,
                  child: BuiToggle(
                    label: _controller.isMuted ? 'Muted' : 'Audio On',
                    icon: _controller.isMuted
                        ? BuiIcons.muteIpoOn
                        : BuiIcons.speaker,
                    value: _controller.isMuted,
                    onChanged: (bool muted) =>
                        unawaited(_controller.setMuted(muted)),
                  ),
                ),
                BuiWeighted(
                  weight: 2,
                  child: BuiNumberSlider(
                    label: 'Volume',
                    value: _controller.volume * 100.0,
                    min: 0.0,
                    max: 100.0,
                    step: 100.0,
                    precision: 0,
                    suffix: '%',
                    defaultValue: 75.0,
                    onChanged: (double v) =>
                        unawaited(_controller.setVolume(v / 100.0)),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.0 * s),
            Wrap(
              spacing: 6.0 * s,
              runSpacing: 4.0 * s,
              children: <Widget>[
                PlaygroundBadge(
                  text: _controller.isPlaying ? 'Playing' : 'Paused',
                  accent: _controller.isPlaying,
                ),
                PlaygroundBadge(
                  text: 'Pos ${formatTimecode(_controller.position)}',
                ),
                PlaygroundBadge(
                  text: 'Vol ${(_controller.volume * 100).round()}%',
                ),
                PlaygroundBadge(
                  text: 'isMuted: ${_controller.isMuted}',
                  warning: _controller.isMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleSource {
  const _SampleSource({
    required this.label,
    required this.uri,
    required this.kind,
    this.isAssetCall = false,
  });

  final String label;
  final String uri;
  final String kind;
  final bool isAssetCall;
}

const List<_SampleSource> _sampleSources = <_SampleSource>[
  _SampleSource(
    label: 'HTTPS URL',
    uri: 'https://example.com/dailies/turntable.mp4',
    kind: 'DataSourceType.network',
  ),
  _SampleSource(
    label: 'Asset URI',
    uri: 'assets/clips/turntable.mp4',
    kind: 'DataSourceType.asset',
    isAssetCall: true,
  ),
  _SampleSource(
    label: 'Local File',
    uri: '/renders/sh042/turntable_v03.mp4',
    kind: 'DataSourceType.file (IO) / Fallback (Web)',
  ),
  _SampleSource(
    label: 'Invalid (\\x00)',
    uri: 'bad\x00source.mp4',
    kind: 'Rejected by input sanitizer',
  ),
];

/// Route `/video/sources`: Tests `open()` and `openAsset()` source routing,
/// sanitization, and graceful fallback inspection.
class VideoSourcesRoute extends StatefulWidget {
  const VideoSourcesRoute({super.key});

  @override
  State<VideoSourcesRoute> createState() => _VideoSourcesRouteState();
}

class _VideoSourcesRouteState extends State<VideoSourcesRoute> {
  late final BuiVideoPlayerController _controller;
  int _selectedSample = 0;
  String _customSource = _sampleSources.first.uri;
  String _lastRouteKind = _sampleSources.first.kind;

  @override
  void initState() {
    super.initState();
    _controller = BuiVideoPlayerController(
      looping: true,
      initialVolume: 0.8,
      fallbackTitle: 'Source Routing & Fallback Preview',
    )..addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  String _classifyDisplay(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || RegExp(r'[\x00-\x1F\x7F]').hasMatch(trimmed)) {
      return 'Invalid (empty or control character)';
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('blob:') ||
        lower.startsWith('data:')) {
      return 'DataSourceType.network';
    }
    if (lower.startsWith('asset:')) {
      return 'DataSourceType.asset';
    }
    return 'DataSourceType.file (IO) / Fallback (Web)';
  }

  Future<void> _openSelectedSample(int index) async {
    final sample = _sampleSources[index];
    setState(() {
      _selectedSample = index;
      _customSource = sample.uri.replaceAll('\x00', r'\x00');
      _lastRouteKind = sample.kind;
    });
    if (sample.isAssetCall) {
      await _controller.openAsset(sample.uri, play: false);
    } else {
      await _controller.open(sample.uri, play: false);
    }
  }

  Future<void> _openCustom() async {
    final raw = _customSource.replaceAll(r'\x00', '\x00');
    setState(() {
      _lastRouteKind = _classifyDisplay(raw);
    });
    await _controller.open(raw, play: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;

    return ColoredBox(
      color: theme.regionBg,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(10.0 * s),
        child: BuiColumn(
          spacing: 8.0 * s,
          children: <Widget>[
            SizedBox(
              height: 176.0 * s,
              child: BuiVideo(
                controller: _controller,
                fps: 60.0,
                semanticLabel: 'Source routing video surface',
              ),
            ),
            BuiEnumRow(
              items: <String>[for (final src in _sampleSources) src.label],
              value: _selectedSample,
              onChanged: (int idx) => unawaited(_openSelectedSample(idx)),
            ),
            BuiRow(
              spacing: 6.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 3,
                  child: BuiTextField(
                    value: _customSource,
                    placeholder: 'Enter https://, asset:, or file path…',
                    live: true,
                    onChanged: (String v) => setState(() => _customSource = v),
                    onSubmitted: (_) => unawaited(_openCustom()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'open()',
                    icon: BuiIcons.fileMovie,
                    activeDefault: true,
                    onPressed: () => unawaited(_openCustom()),
                  ),
                ),
              ],
            ),
            BuiPanel(
              title: 'Controller Routing Diagnostics',
              icon: BuiIcons.info,
              children: <Widget>[
                PlaygroundKeyValueRow(
                  label: 'Classified Route',
                  value: _lastRouteKind,
                  highlight: true,
                ),
                PlaygroundKeyValueRow(
                  label: 'currentSource',
                  value:
                      _controller.currentSource ?? '(none — initial fallback)',
                ),
                PlaygroundKeyValueRow(
                  label: 'isUsingFallback',
                  value:
                      '${_controller.isUsingFallback}  (isInitialized: ${_controller.isInitialized})',
                ),
                PlaygroundKeyValueRow(
                  label: 'lastError',
                  value: _controller.lastError ?? '(null)',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
