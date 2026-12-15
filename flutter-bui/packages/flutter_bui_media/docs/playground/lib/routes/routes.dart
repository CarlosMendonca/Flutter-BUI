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

import 'package:bui_playground_shared/bui_playground_shared.dart';
import 'package:flutter/widgets.dart';

import 'dialog_routes.dart';
import 'file_type_routes.dart';
import 'video_routes.dart';

/// All component preview routes registered by the `flutter_bui_media`
/// documentation playground.
final List<PlaygroundRouteSpec> kMediaPlaygroundRoutes = <PlaygroundRouteSpec>[
  PlaygroundRouteSpec(
    route: '/video/fallback',
    group: 'Video Playback',
    title: 'Procedural Fallback Preview',
    subtitle: 'Automatic BuiProceduralVideoController fallback & BoxFit modes.',
    keywords: const <String>['video', 'fallback', 'procedural', 'turntable'],
    builder: (BuildContext context) => const VideoFallbackRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/video/transport',
    group: 'Video Playback',
    title: 'Transport & Volume Controls',
    subtitle: 'play, pause, seek, setLooping, setVolume, and setMuted.',
    keywords: const <String>['video', 'play', 'pause', 'seek', 'volume'],
    builder: (BuildContext context) => const VideoTransportRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/video/sources',
    group: 'Video Playback',
    title: 'Network, Asset & File Routing',
    subtitle: 'open(), openAsset(), URI classification, and input validation.',
    keywords: const <String>['video', 'source', 'asset', 'uri', 'file'],
    builder: (BuildContext context) => const VideoSourcesRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/dialogs/workbench',
    group: 'Native Dialogs',
    title: 'Native File Dialog Workbench',
    subtitle: 'openFile, openFiles, saveFile, and selectDirectory tester.',
    keywords: const <String>['dialog', 'file', 'picker', 'directory'],
    builder: (BuildContext context) => const DialogWorkbenchRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/dialogs/workflow',
    group: 'Native Dialogs',
    title: 'Media Open & Export Workflow',
    subtitle: 'End-to-end BuiNativeFileDialog + BuiVideoPlayerController bar.',
    keywords: const <String>['dialog', 'workflow', 'export', 'video'],
    builder: (BuildContext context) => const DialogWorkflowRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/file-types/presets',
    group: 'Native Dialogs',
    title: 'Studio File-Type Presets',
    subtitle: 'Inspect all 5 built-in BuiFileTypeGroup presets & XTypeGroup.',
    keywords: const <String>['preset', 'blend', 'filter', 'xtypegroup'],
    builder: (BuildContext context) => const FileTypePresetsRoute(),
  ),
  PlaygroundRouteSpec(
    route: '/file-types/custom',
    group: 'Native Dialogs',
    title: 'Custom Filter Normalization',
    subtitle: 'Dot stripping, whitespace trimming, MIME types, and Apple UTIs.',
    keywords: const <String>['filter', 'mime', 'uti', 'extension'],
    builder: (BuildContext context) => const FileTypeCustomRoute(),
  ),
];
