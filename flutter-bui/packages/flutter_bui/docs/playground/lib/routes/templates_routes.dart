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

final List<PlaygroundRoute> templatesRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/templates/bui-id-selector/linked-datablock',
    group: 'Templates',
    widgetName: 'BuiIdSelector',
    title: 'Linked Material Datablock Bar',
    builder: (BuildContext context) => const _IdSelectorLinkedDemo(),
  ),
  PlaygroundRoute(
    path: '/templates/bui-id-selector/unlinked-new',
    group: 'Templates',
    widgetName: 'BuiIdSelector',
    title: 'Unlinked State (+ New)',
    builder: (BuildContext context) => const _IdSelectorUnlinkedDemo(),
  ),
  PlaygroundRoute(
    path: '/templates/bui-path-field/file-path',
    group: 'Templates',
    widgetName: 'BuiPathField',
    title: 'Image Texture File Path',
    builder: (BuildContext context) => const _PathFieldFileDemo(),
  ),
  PlaygroundRoute(
    path: '/templates/bui-path-field/directory-output',
    group: 'Templates',
    widgetName: 'BuiPathField',
    title: 'Render Output Directory Path',
    builder: (BuildContext context) => const _PathFieldDirDemo(),
  ),
];

class _IdSelectorLinkedDemo extends StatefulWidget {
  const _IdSelectorLinkedDemo();

  @override
  State<_IdSelectorLinkedDemo> createState() => _IdSelectorLinkedDemoState();
}

class _IdSelectorLinkedDemoState extends State<_IdSelectorLinkedDemo> {
  final List<String> _materials = <String>[
    'Principled_Chrome',
    'Brushed_Aluminum',
    'Clear_Glass',
  ];
  String? _active = 'Principled_Chrome';
  bool _fakeUser = true;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Active: ${_active ?? '(unlinked)'} · Fake User: $_fakeUser',
      child: BuiIdSelector(
        items: _materials,
        value: _active,
        icon: BuiIcons.materialData,
        fakeUser: _fakeUser,
        userCount: 3,
        onChanged: (String? next) => setState(() => _active = next),
        onFakeUserChanged: (bool f) => setState(() => _fakeUser = f),
        onDuplicate: (String copyName) {
          setState(() {
            _materials.add(copyName);
            _active = copyName;
          });
        },
        onNew: () {
          final created = BuiIdSelector.nextDuplicateName(
            'Material',
            _materials,
          );
          setState(() {
            _materials.add(created);
            _active = created;
          });
        },
        onUnlink: () => setState(() => _active = null),
      ),
    );
  }
}

class _IdSelectorUnlinkedDemo extends StatefulWidget {
  const _IdSelectorUnlinkedDemo();

  @override
  State<_IdSelectorUnlinkedDemo> createState() =>
      _IdSelectorUnlinkedDemoState();
}

class _IdSelectorUnlinkedDemoState extends State<_IdSelectorUnlinkedDemo> {
  final List<String> _worlds = <String>['Studio_HDRI', 'Night_Sky'];
  String? _active;

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _active == null
          ? 'Click "+ New" or the browse icon to link a World datablock'
          : 'Linked World: $_active',
      child: BuiIdSelector(
        items: _worlds,
        value: _active,
        icon: BuiIcons.world,
        newLabel: 'New World',
        onChanged: (String? next) => setState(() => _active = next),
        onNew: () {
          final created = BuiIdSelector.nextDuplicateName('World', _worlds);
          setState(() {
            _worlds.add(created);
            _active = created;
          });
        },
        onUnlink: () => setState(() => _active = null),
      ),
    );
  }
}

class _PathFieldFileDemo extends StatefulWidget {
  const _PathFieldFileDemo();

  @override
  State<_PathFieldFileDemo> createState() => _PathFieldFileDemoState();
}

class _PathFieldFileDemoState extends State<_PathFieldFileDemo> {
  String _path = '//textures/albedo_4k.exr';
  String _note = 'Edit path inline or click the folder button';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: _note,
      child: BuiPathField(
        label: 'Texture',
        value: _path,
        placeholder: '//textures/image.png',
        defaultValue: '//textures/albedo_4k.exr',
        onChanged: (String v) => setState(() {
          _path = v;
          _note = 'Updated path: $v';
        }),
        onBrowse: () => setState(() {
          _path = '//textures/roughness_4k.exr';
          _note = 'Browse callback selected roughness_4k.exr';
        }),
      ),
    );
  }
}

class _PathFieldDirDemo extends StatefulWidget {
  const _PathFieldDirDemo();

  @override
  State<_PathFieldDirDemo> createState() => _PathFieldDirDemoState();
}

class _PathFieldDirDemoState extends State<_PathFieldDirDemo> {
  String _outDir = '/tmp/renders/';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Output folder: $_outDir',
      child: BuiPathField(
        label: 'Output',
        value: _outDir,
        directory: true,
        placeholder: '/tmp/',
        onChanged: (String v) => setState(() => _outDir = v),
        onBrowse: () =>
            setState(() => _outDir = '/Projects/StudioShort/Renders/'),
      ),
    );
  }
}
