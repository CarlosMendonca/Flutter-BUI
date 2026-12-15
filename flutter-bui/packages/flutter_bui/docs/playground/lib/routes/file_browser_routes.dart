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

import 'playground_entry.dart';

final List<PlaygroundRoute> fileBrowserRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/file-browser/bui-file-browser/open-list',
    group: 'File Browser',
    widgetName: 'BuiFileBrowser',
    title: 'In-Memory File Browser (List View)',
    builder: (BuildContext context) => const _FileBrowserOpenDemo(),
  ),
  PlaygroundRoute(
    path: '/file-browser/bui-file-browser/thumbnails-and-save',
    group: 'File Browser',
    widgetName: 'BuiFileBrowser',
    title: 'Thumbnail Grid & Save Mode',
    builder: (BuildContext context) => const _FileBrowserThumbDemo(),
  ),
  PlaygroundRoute(
    path: '/file-browser/bui-file-dialog/open-and-save',
    group: 'File Browser',
    widgetName: 'BuiFileDialog',
    title: 'Modal Open & Save File Dialogs',
    builder: (BuildContext context) => const _FileDialogOpenSaveDemo(),
  ),
  PlaygroundRoute(
    path: '/file-browser/bui-file-dialog/directory-and-multi',
    group: 'File Browser',
    widgetName: 'BuiFileDialog',
    title: 'Multi-Select & Directory Dialogs',
    builder: (BuildContext context) => const _FileDialogMultiDirDemo(),
  ),
];

class _FileBrowserOpenDemo extends StatefulWidget {
  const _FileBrowserOpenDemo();

  @override
  State<_FileBrowserOpenDemo> createState() => _FileBrowserOpenDemoState();
}

class _FileBrowserOpenDemoState extends State<_FileBrowserOpenDemo> {
  final BuiMemoryFileSystemProvider _provider = BuiMemoryFileSystemProvider();
  String _status = 'Select a file in the seeded in-memory Blender project';

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: BuiFileBrowser(
              provider: _provider,
              mode: BuiFileDialogMode.openFile,
              initialViewMode: BuiFileViewMode.verticalList,
              filters: const <BuiFileFilterGroup>[
                BuiFileFilterGroup(label: 'All Files', patterns: <String>['*']),
                BuiFileFilterGroup(
                  label: 'Blender Projects',
                  patterns: <String>['*.blend'],
                ),
                BuiFileFilterGroup(
                  label: 'Images',
                  patterns: <String>['*.png', '*.exr', '*.jpg'],
                ),
              ],
              onConfirm: (List<String> paths) =>
                  setState(() => _status = 'Confirmed: ${paths.join(', ')}'),
              onCancel: () => setState(() => _status = 'Cancelled'),
            ),
          ),
          const SizedBox(height: 6),
          BuiLabel(text: _status, icon: BuiIcons.info, dim: true),
        ],
      ),
    );
  }
}

class _FileBrowserThumbDemo extends StatefulWidget {
  const _FileBrowserThumbDemo();

  @override
  State<_FileBrowserThumbDemo> createState() => _FileBrowserThumbDemoState();
}

class _FileBrowserThumbDemoState extends State<_FileBrowserThumbDemo> {
  final BuiMemoryFileSystemProvider _provider = BuiMemoryFileSystemProvider();
  String _status = 'Save mode prompts inline overwrite confirmation';

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: BuiFileBrowser(
              provider: _provider,
              mode: BuiFileDialogMode.saveFile,
              initialFileName: 'shot_010_final.blend',
              initialViewMode: BuiFileViewMode.thumbnails,
              confirmLabel: 'Save Blend',
              onConfirm: (List<String> paths) =>
                  setState(() => _status = 'Saved to: ${paths.first}'),
            ),
          ),
          const SizedBox(height: 6),
          BuiLabel(text: _status, icon: BuiIcons.fileBlend, dim: true),
        ],
      ),
    );
  }
}

class _FileDialogOpenSaveDemo extends StatefulWidget {
  const _FileDialogOpenSaveDemo();

  @override
  State<_FileDialogOpenSaveDemo> createState() =>
      _FileDialogOpenSaveDemoState();
}

class _FileDialogOpenSaveDemoState extends State<_FileDialogOpenSaveDemo> {
  final BuiMemoryFileSystemProvider _provider = BuiMemoryFileSystemProvider();
  String _result = 'Click a button to open a modal BuiFileDialog';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _result,
      child: BuiRow(
        children: <Widget>[
          BuiButton(
            text: 'Open File…',
            icon: BuiIcons.fileFolder,
            onPressed: () async {
              final path = await BuiFileDialog.openFile(
                context,
                provider: _provider,
                title: 'Open Scene',
              );
              if (!mounted) return;
              setState(() => _result = 'Open result: ${path ?? '(cancelled)'}');
            },
          ),
          BuiButton(
            text: 'Save As…',
            icon: BuiIcons.fileTick,
            onPressed: () async {
              final path = await BuiFileDialog.saveFile(
                context,
                provider: _provider,
                initialFileName: 'scene_v2.blend',
                title: 'Save Scene As',
              );
              if (!mounted) return;
              setState(() => _result = 'Save result: ${path ?? '(cancelled)'}');
            },
          ),
        ],
      ),
    );
  }
}

class _FileDialogMultiDirDemo extends StatefulWidget {
  const _FileDialogMultiDirDemo();

  @override
  State<_FileDialogMultiDirDemo> createState() =>
      _FileDialogMultiDirDemoState();
}

class _FileDialogMultiDirDemoState extends State<_FileDialogMultiDirDemo> {
  final BuiMemoryFileSystemProvider _provider = BuiMemoryFileSystemProvider();
  String _result = 'Choose multiple assets or pick an output directory';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _result,
      child: BuiRow(
        children: <Widget>[
          BuiButton(
            text: 'Open Multiple…',
            icon: BuiIcons.fileImage,
            onPressed: () async {
              final paths = await BuiFileDialog.openFiles(
                context,
                provider: _provider,
                initialViewMode: BuiFileViewMode.thumbnails,
                title: 'Import Textures',
              );
              if (!mounted) return;
              setState(
                () => _result = paths == null
                    ? 'Cancelled'
                    : 'Selected ${paths.length} file(s): ${paths.join(', ')}',
              );
            },
          ),
          BuiButton(
            text: 'Select Folder…',
            icon: BuiIcons.collectionNew,
            onPressed: () async {
              final dir = await BuiFileDialog.selectDirectory(
                context,
                provider: _provider,
                title: 'Render Output Folder',
              );
              if (!mounted) return;
              setState(() => _result = 'Directory: ${dir ?? '(cancelled)'}');
            },
          ),
        ],
      ),
    );
  }
}
