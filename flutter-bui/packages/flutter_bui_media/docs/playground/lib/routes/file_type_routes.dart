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
import 'package:flutter_bui_media/flutter_bui_media.dart';

import 'shared_chrome.dart';

class _PresetDescriptor {
  const _PresetDescriptor({
    required this.constantName,
    required this.shortLabel,
    required this.icon,
    required this.description,
    required this.group,
  });

  final String constantName;
  final String shortLabel;
  final BuiIconData icon;
  final String description;
  final BuiFileTypeGroup group;
}

const List<_PresetDescriptor> _allPresets = <_PresetDescriptor>[
  _PresetDescriptor(
    constantName: 'BuiFileTypeGroup.blenderFiles',
    shortLabel: 'blenderFiles',
    icon: BuiIcons.fileBlend,
    description: 'Native Blender project files and automatic backup saves.',
    group: BuiFileTypeGroup.blenderFiles,
  ),
  _PresetDescriptor(
    constantName: 'BuiFileTypeGroup.threeDAssets',
    shortLabel: 'threeDAssets',
    icon: BuiIcons.file3d,
    description:
        'Interchange scenes and meshes (glTF, FBX, OBJ, USD, Alembic, STL, PLY).',
    group: BuiFileTypeGroup.threeDAssets,
  ),
  _PresetDescriptor(
    constantName: 'BuiFileTypeGroup.images',
    shortLabel: 'images',
    icon: BuiIcons.fileImage,
    description: 'Studio raster, floating-point HDR, and OpenEXR textures.',
    group: BuiFileTypeGroup.images,
  ),
  _PresetDescriptor(
    constantName: 'BuiFileTypeGroup.videos',
    shortLabel: 'videos',
    icon: BuiIcons.fileMovie,
    description: 'Production video containers and editorial review formats.',
    group: BuiFileTypeGroup.videos,
  ),
  _PresetDescriptor(
    constantName: 'BuiFileTypeGroup.pythonScripts',
    shortLabel: 'pythonScripts',
    icon: BuiIcons.fileScript,
    description: 'Pipeline automation and Blender Python scripts.',
    group: BuiFileTypeGroup.pythonScripts,
  ),
];

/// Route `/file-types/presets`: Live inspector for all 5 built-in
/// `BuiFileTypeGroup` studio presets and their `toXTypeGroup()` output.
class FileTypePresetsRoute extends StatefulWidget {
  const FileTypePresetsRoute({super.key});

  @override
  State<FileTypePresetsRoute> createState() => _FileTypePresetsRouteState();
}

class _FileTypePresetsRouteState extends State<FileTypePresetsRoute> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;
    final desc = _allPresets[_selected];
    final xGroup = desc.group.toXTypeGroup();
    final exts = xGroup.extensions ?? const <String>[];

    return ColoredBox(
      color: theme.regionBg,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(10.0 * s),
        child: BuiColumn(
          spacing: 8.0 * s,
          children: <Widget>[
            BuiEnumRow(
              items: <String>[for (final p in _allPresets) p.shortLabel],
              value: _selected,
              onChanged: (int v) => setState(() => _selected = v),
            ),
            BuiPanel(
              title: desc.constantName,
              icon: desc.icon,
              children: <Widget>[
                BuiLabel(text: desc.description, dim: true),
                const BuiSeparator(),
                PlaygroundKeyValueRow(
                  label: 'group.label',
                  value: "'${desc.group.label}'",
                  highlight: true,
                ),
                PlaygroundKeyValueRow(
                  label: 'Extension Count',
                  value: '${exts.length} normalized extension(s)',
                ),
                PlaygroundKeyValueRow(
                  label: 'XTypeGroup.exts',
                  value: exts.join(', '),
                ),
                PlaygroundKeyValueRow(
                  label: 'mimeTypes',
                  value: xGroup.mimeTypes?.join(', ') ?? 'null (omitted)',
                ),
                PlaygroundKeyValueRow(
                  label: 'UTIs (Apple)',
                  value:
                      xGroup.uniformTypeIdentifiers?.join(', ') ??
                      'null (omitted)',
                ),
                SizedBox(height: 6.0 * s),
                Wrap(
                  spacing: 6.0 * s,
                  runSpacing: 6.0 * s,
                  children: <Widget>[
                    for (final ext in exts)
                      PlaygroundBadge(text: '.$ext', accent: ext == exts.first),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Route `/file-types/custom`: Interactive custom `BuiFileTypeGroup` builder
/// demonstrating `toXTypeGroup()` normalization of leading dots, whitespace,
/// MIME types, and Apple UTIs.
class FileTypeCustomRoute extends StatefulWidget {
  const FileTypeCustomRoute({super.key});

  @override
  State<FileTypeCustomRoute> createState() => _FileTypeCustomRouteState();
}

class _FileTypeCustomRouteState extends State<FileTypeCustomRoute> {
  String _label = 'OpenEXR & HDR Passes';
  String _rawExtensions = '.exr,  hdr , .cxr,   , tiff';
  bool _includeMimeTypes = true;
  bool _includeUtis = true;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;

    final rawList = _rawExtensions.split(',');
    final customGroup = BuiFileTypeGroup(
      label: _label.trim().isEmpty ? 'Custom Files' : _label.trim(),
      extensions: rawList,
      mimeTypes: _includeMimeTypes
          ? const <String>['image/x-exr', 'image/vnd.radiance']
          : const <String>[],
      uniformTypeIdentifiers: _includeUtis
          ? const <String>['com.ilm.openexr-image', 'public.image']
          : const <String>[],
    );
    final xGroup = customGroup.toXTypeGroup();
    final normalized = xGroup.extensions ?? const <String>[];

    return ColoredBox(
      color: theme.regionBg,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(10.0 * s),
        child: BuiColumn(
          spacing: 8.0 * s,
          children: <Widget>[
            BuiPanel(
              title: 'Custom BuiFileTypeGroup Input',
              icon: BuiIcons.filter,
              children: <Widget>[
                BuiTextField(
                  label: 'Label',
                  value: _label,
                  live: true,
                  onChanged: (String v) => setState(() => _label = v),
                ),
                BuiTextField(
                  label: 'Raw Extensions',
                  value: _rawExtensions,
                  placeholder: 'Comma-separated, e.g. .exr, hdr, .mp4',
                  live: true,
                  onChanged: (String v) => setState(() => _rawExtensions = v),
                ),
                BuiRow(
                  spacing: 8.0 * s,
                  children: <Widget>[
                    BuiWeighted(
                      weight: 1,
                      child: BuiCheckbox(
                        label: 'Attach MIME Types',
                        value: _includeMimeTypes,
                        onChanged: (bool v) =>
                            setState(() => _includeMimeTypes = v),
                      ),
                    ),
                    BuiWeighted(
                      weight: 1,
                      child: BuiCheckbox(
                        label: 'Attach Apple UTIs',
                        value: _includeUtis,
                        onChanged: (bool v) => setState(() => _includeUtis = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            BuiPanel(
              title: 'Normalized toXTypeGroup() Output',
              icon: BuiIcons.checkmark,
              children: <Widget>[
                PlaygroundKeyValueRow(
                  label: 'XTypeGroup.label',
                  value: "'${xGroup.label}'",
                  highlight: true,
                ),
                PlaygroundKeyValueRow(
                  label: 'extensions',
                  value: normalized.isEmpty
                      ? 'null (empty list mapped to null)'
                      : normalized.toString(),
                ),
                PlaygroundKeyValueRow(
                  label: 'mimeTypes',
                  value: xGroup.mimeTypes?.toString() ?? 'null',
                ),
                PlaygroundKeyValueRow(
                  label: 'UTIs',
                  value: xGroup.uniformTypeIdentifiers?.toString() ?? 'null',
                ),
                if (normalized.isNotEmpty) ...<Widget>[
                  SizedBox(height: 4.0 * s),
                  Wrap(
                    spacing: 6.0 * s,
                    runSpacing: 6.0 * s,
                    children: <Widget>[
                      for (final ext in normalized)
                        PlaygroundBadge(text: ext, accent: true),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
