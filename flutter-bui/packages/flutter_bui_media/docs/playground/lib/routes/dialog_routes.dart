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

class _PresetOption {
  const _PresetOption({
    required this.shortLabel,
    required this.group,
    required this.samplePath,
  });

  final String shortLabel;
  final BuiFileTypeGroup group;
  final String samplePath;
}

const List<_PresetOption> _presetOptions = <_PresetOption>[
  _PresetOption(
    shortLabel: 'Blender',
    group: BuiFileTypeGroup.blenderFiles,
    samplePath: '/studio/shots/sh042_layout_v05.blend',
  ),
  _PresetOption(
    shortLabel: '3D Assets',
    group: BuiFileTypeGroup.threeDAssets,
    samplePath: '/studio/assets/hero_rig.usdc',
  ),
  _PresetOption(
    shortLabel: 'Images',
    group: BuiFileTypeGroup.images,
    samplePath: '/studio/textures/studio_hdri_4k.exr',
  ),
  _PresetOption(
    shortLabel: 'Videos',
    group: BuiFileTypeGroup.videos,
    samplePath: '/studio/dailies/SH042_Cycles_Turntable_v03.mp4',
  ),
  _PresetOption(
    shortLabel: 'Python',
    group: BuiFileTypeGroup.pythonScripts,
    samplePath: '/studio/scripts/batch_render_passes.py',
  ),
];

class _DialogEvent {
  const _DialogEvent({
    required this.method,
    required this.result,
    required this.icon,
  });

  final String method;
  final String result;
  final BuiIconData icon;
}

/// Route `/dialogs/workbench`: Interactive workbench for `openFile`,
/// `openFiles`, `saveFile`, and `selectDirectory` with Simulated & Live modes.
class DialogWorkbenchRoute extends StatefulWidget {
  const DialogWorkbenchRoute({super.key});

  @override
  State<DialogWorkbenchRoute> createState() => _DialogWorkbenchRouteState();
}

class _DialogWorkbenchRouteState extends State<DialogWorkbenchRoute> {
  int _modeIndex = 0; // 0 = Simulated Studio, 1 = Live OS/Browser Picker
  int _presetIndex = 0;
  bool _canCreateDirectories = true;
  String _lastCall = 'Ready — pick any dialog method below';
  final List<_DialogEvent> _log = <_DialogEvent>[
    const _DialogEvent(
      method: 'Ready',
      result: 'Sanitization active (trims args & strips \\x00)',
      icon: BuiIcons.filebrowser,
    ),
  ];

  bool get _isSimulated => _modeIndex == 0;
  _PresetOption get _activePreset => _presetOptions[_presetIndex];

  void _appendLog(String method, String result, BuiIconData icon) {
    _lastCall = '$method -> $result';
    _log.insert(0, _DialogEvent(method: method, result: result, icon: icon));
    if (_log.length > 4) {
      _log.removeLast();
    }
  }

  Future<void> _runOpenFile() async {
    final preset = _activePreset;
    if (_isSimulated) {
      setState(() {
        _appendLog(
          'openFile(${preset.group.label})',
          preset.samplePath,
          BuiIcons.fileFolder,
        );
      });
      return;
    }
    final path = await BuiNativeFileDialog.openFile(
      typeGroups: <BuiFileTypeGroup>[preset.group],
      confirmButtonText: 'Open ${preset.shortLabel}',
    );
    if (!mounted) return;
    setState(() {
      _appendLog(
        'openFile(${preset.group.label})',
        path ?? 'null (cancelled)',
        BuiIcons.fileFolder,
      );
    });
  }

  Future<void> _runOpenFiles() async {
    final preset = _activePreset;
    if (_isSimulated) {
      setState(() {
        _appendLog(
          'openFiles(${preset.group.label})',
          '2 files selected (${preset.samplePath}, +1)',
          BuiIcons.importIcon,
        );
      });
      return;
    }
    final paths = await BuiNativeFileDialog.openFiles(
      typeGroups: <BuiFileTypeGroup>[preset.group],
      confirmButtonText: 'Import ${preset.shortLabel}',
    );
    if (!mounted) return;
    setState(() {
      _appendLog(
        'openFiles(${preset.group.label})',
        paths.isEmpty
            ? '[] (cancelled)'
            : '${paths.length} file(s): ${paths.first}',
        BuiIcons.importIcon,
      );
    });
  }

  Future<void> _runSaveFile() async {
    final preset = _activePreset;
    final ext = preset.group.extensions.first;
    final suggested = 'studio_export.$ext';
    if (_isSimulated) {
      setState(() {
        _appendLog(
          'saveFile($suggested)',
          '/studio/exports/$suggested',
          BuiIcons.exportIcon,
        );
      });
      return;
    }
    final path = await BuiNativeFileDialog.saveFile(
      typeGroups: <BuiFileTypeGroup>[preset.group],
      suggestedName: suggested,
      confirmButtonText: 'Save Export',
      canCreateDirectories: _canCreateDirectories,
    );
    if (!mounted) return;
    setState(() {
      _appendLog(
        'saveFile($suggested)',
        path ?? 'null (cancelled or unsupported)',
        BuiIcons.exportIcon,
      );
    });
  }

  Future<void> _runSelectDirectory() async {
    if (_isSimulated) {
      setState(() {
        _appendLog(
          'selectDirectory()',
          '/studio/renders/sh042_dailies/',
          BuiIcons.fileFolder,
        );
      });
      return;
    }
    final dir = await BuiNativeFileDialog.selectDirectory(
      confirmButtonText: 'Select Render Folder',
      canCreateDirectories: _canCreateDirectories,
    );
    if (!mounted) return;
    setState(() {
      _appendLog(
        'selectDirectory()',
        dir ?? 'null (cancelled or unsupported on Web)',
        BuiIcons.fileFolder,
      );
    });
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
            BuiRow(
              spacing: 8.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 2,
                  child: BuiEnumRow(
                    items: const <String>['Simulated Studio', 'Live Picker'],
                    value: _modeIndex,
                    onChanged: (int v) => setState(() => _modeIndex = v),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiCheckbox(
                    label: 'canCreateDirectories',
                    value: _canCreateDirectories,
                    onChanged: (bool v) =>
                        setState(() => _canCreateDirectories = v),
                  ),
                ),
              ],
            ),
            BuiEnumRow(
              items: <String>[for (final p in _presetOptions) p.shortLabel],
              value: _presetIndex,
              onChanged: (int idx) => setState(() => _presetIndex = idx),
            ),
            BuiRow(
              spacing: 6.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'openFile',
                    icon: BuiIcons.fileFolder,
                    activeDefault: true,
                    onPressed: () => unawaited(_runOpenFile()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'openFiles',
                    icon: BuiIcons.importIcon,
                    onPressed: () => unawaited(_runOpenFiles()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'saveFile',
                    icon: BuiIcons.exportIcon,
                    onPressed: () => unawaited(_runSaveFile()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'selectDirectory',
                    icon: BuiIcons.filebrowser,
                    onPressed: () => unawaited(_runSelectDirectory()),
                  ),
                ),
              ],
            ),
            BuiPanel(
              title: 'Dialog Result & Activity Log',
              icon: BuiIcons.filebrowser,
              children: <Widget>[
                PlaygroundKeyValueRow(
                  label: 'Active Filter',
                  value:
                      '${_activePreset.group.label} (${_activePreset.group.extensions.map((String e) => '.$e').join(', ')})',
                  highlight: true,
                ),
                PlaygroundKeyValueRow(label: 'Last Result', value: _lastCall),
                const BuiSeparator(),
                for (final entry in _log)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.0 * s),
                    child: Row(
                      children: <Widget>[
                        BuiIcon(entry.icon, size: metrics.iconSize * 0.9),
                        SizedBox(width: 6.0 * s),
                        Text(
                          '${entry.method}: ',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: theme.brightness == Brightness.dark
                                ? theme.textHi
                                : theme.text,
                            fontSizeOverride: 11.0 * s,
                            bold: true,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            entry.result,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: theme.text.withValues(alpha: 0.85),
                              fontSizeOverride: 11.0 * s,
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
}

/// Route `/dialogs/workflow`: End-to-end media review bar pairing
/// `BuiNativeFileDialog` actions with `BuiVideoPlayerController` & `BuiVideo`.
class DialogWorkflowRoute extends StatefulWidget {
  const DialogWorkflowRoute({super.key});

  @override
  State<DialogWorkflowRoute> createState() => _DialogWorkflowRouteState();
}

class _DialogWorkflowRouteState extends State<DialogWorkflowRoute> {
  late final BuiVideoPlayerController _controller;
  String _activeClipPath = 'SH042_Cycles_Turntable_v03.mp4 (fallback preview)';
  String _exportDestination = '/renders/sh042/cycles_turntable_review.mp4';

  @override
  void initState() {
    super.initState();
    _controller = BuiVideoPlayerController(
      looping: true,
      initialVolume: 0.8,
      fallbackTitle: 'SH042_Cycles_Turntable_v03.mp4',
    )..addListener(_onChanged);
    unawaited(_controller.seek(const Duration(milliseconds: 3600)));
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

  Future<void> _pickVideo() async {
    final chosen = await BuiNativeFileDialog.openFile(
      typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
      confirmButtonText: 'Open Video',
    );
    if (!mounted) return;
    if (chosen != null) {
      setState(() => _activeClipPath = chosen);
      await _controller.open(chosen, play: true);
    } else {
      setState(
        () => _activeClipPath = 'Cancelled openFile(BuiFileTypeGroup.videos)',
      );
    }
  }

  Future<void> _simulateSampleLoad() async {
    const sample = '/renders/sh018/shaderball_lookdev.mov';
    setState(() => _activeClipPath = sample);
    await _controller.open(sample, play: false);
  }

  Future<void> _pickSaveTarget() async {
    final dest = await BuiNativeFileDialog.saveFile(
      typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
      suggestedName: 'cycles_turntable_review.mp4',
      confirmButtonText: 'Save Render',
    );
    if (!mounted) return;
    setState(() {
      _exportDestination =
          dest ?? '/renders/sh042/cycles_turntable_review.mp4 (unchanged)';
    });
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
                semanticLabel: 'Media dialog workflow video preview',
              ),
            ),
            SizedBox(height: 8.0 * s),
            BuiRow(
              spacing: 6.0 * s,
              children: <Widget>[
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'Open Video...',
                    icon: BuiIcons.fileMovie,
                    activeDefault: true,
                    onPressed: () => unawaited(_pickVideo()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'Load Sample',
                    icon: BuiIcons.sequence,
                    onPressed: () => unawaited(_simulateSampleLoad()),
                  ),
                ),
                BuiWeighted(
                  weight: 1,
                  child: BuiButton(
                    text: 'Save Render...',
                    icon: BuiIcons.exportIcon,
                    onPressed: () => unawaited(_pickSaveTarget()),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.0 * s),
            PlaygroundKeyValueRow(
              label: 'Loaded Clip',
              value: _activeClipPath,
              highlight: true,
            ),
            PlaygroundKeyValueRow(
              label: 'Export Target',
              value: _exportDestination,
            ),
          ],
        ),
      ),
    );
  }
}
