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

final List<PlaygroundRoute> textRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/text/bui-text-field/basic',
    group: 'Text',
    widgetName: 'BuiTextField',
    title: 'Commit on Enter / Esc Cancel',
    builder: (BuildContext context) => const _TextFieldBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-text-field/live-and-clearable',
    group: 'Text',
    widgetName: 'BuiTextField',
    title: 'Live Mode & Clear Button',
    builder: (BuildContext context) => const _TextFieldLiveDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-text-field/password',
    group: 'Text',
    widgetName: 'BuiTextField',
    title: 'Obscured Password Field',
    builder: (BuildContext context) => const _TextFieldPasswordDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-search-field/live-filter',
    group: 'Text',
    widgetName: 'BuiSearchField',
    title: 'Live Fuzzy Filter',
    builder: (BuildContext context) => const _SearchFieldLiveDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-search-field/submit-only',
    group: 'Text',
    widgetName: 'BuiSearchField',
    title: 'Submit-Triggered Search',
    builder: (BuildContext context) => const _SearchFieldSubmitDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-hotkey-field/basic',
    group: 'Text',
    widgetName: 'BuiHotkeyField',
    title: 'Shortcut Capture',
    builder: (BuildContext context) => const _HotkeyFieldBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-hotkey-field/keymap-list',
    group: 'Text',
    widgetName: 'BuiHotkeyField',
    title: 'Keymap Preferences Table',
    builder: (BuildContext context) => const _HotkeyFieldKeymapDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-text-area/editable-script',
    group: 'Text',
    widgetName: 'BuiTextArea',
    title: 'Multi-Line Editor',
    builder: (BuildContext context) => const _TextAreaEditableDemo(),
  ),
  PlaygroundRoute(
    path: '/text/bui-text-area/readonly-spans',
    group: 'Text',
    widgetName: 'BuiTextArea',
    title: 'Read-Only Rich Log Spans',
    builder: (BuildContext context) => const _TextAreaSpansDemo(),
  ),
];

class _TextFieldBasicDemo extends StatefulWidget {
  const _TextFieldBasicDemo();

  @override
  State<_TextFieldBasicDemo> createState() => _TextFieldBasicDemoState();
}

class _TextFieldBasicDemoState extends State<_TextFieldBasicDemo> {
  String _name = 'Cube.001';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Committed value: "$_name" (press Esc to revert while editing)',
      child: BuiTextField(
        label: 'Object Name',
        icon: BuiIcons.meshCube,
        value: _name,
        placeholder: 'Enter object name…',
        onChanged: (String v) => setState(() => _name = v),
      ),
    );
  }
}

class _TextFieldLiveDemo extends StatefulWidget {
  const _TextFieldLiveDemo();

  @override
  State<_TextFieldLiveDemo> createState() => _TextFieldLiveDemoState();
}

class _TextFieldLiveDemoState extends State<_TextFieldLiveDemo> {
  String _tag = 'hero_prop';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Live keystroke value: "$_tag" (${_tag.length} chars)',
      child: BuiTextField(
        label: 'Asset Tag',
        icon: BuiIcons.filter,
        value: _tag,
        live: true,
        clearable: true,
        placeholder: 'Type to update immediately…',
        onChanged: (String v) => setState(() => _tag = v),
      ),
    );
  }
}

class _TextFieldPasswordDemo extends StatefulWidget {
  const _TextFieldPasswordDemo();

  @override
  State<_TextFieldPasswordDemo> createState() => _TextFieldPasswordDemoState();
}

class _TextFieldPasswordDemoState extends State<_TextFieldPasswordDemo> {
  String _token = 'render-farm-secret';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Hover Ctrl+C copy is automatically blocked for password fields',
      child: BuiTextField(
        label: 'API Token',
        icon: BuiIcons.locked,
        value: _token,
        password: true,
        live: true,
        onChanged: (String v) => setState(() => _token = v),
      ),
    );
  }
}

class _SearchFieldLiveDemo extends StatefulWidget {
  const _SearchFieldLiveDemo();

  @override
  State<_SearchFieldLiveDemo> createState() => _SearchFieldLiveDemoState();
}

class _SearchFieldLiveDemoState extends State<_SearchFieldLiveDemo> {
  String _query = '';
  static const List<String> _modifiers = <String>[
    'Subdivision Surface',
    'Bevel',
    'Boolean',
    'Solidify',
    'Mirror',
    'Array',
    'Geometry Nodes',
    'Weighted Normal',
  ];

  @override
  Widget build(BuildContext context) {
    final search = BuiStringSearch<String>();
    for (final mod in _modifiers) {
      search.add(mod, mod);
    }
    final results = _query.trim().isEmpty ? _modifiers : search.query(_query);

    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiSearchField(
            value: _query,
            placeholder: 'Filter modifiers (try "subd" or "bvel")…',
            onChanged: (String v) => setState(() => _query = v),
          ),
          BuiBox(
            children: results.isEmpty
                ? const <Widget>[
                    BuiLabel(text: 'No matching modifiers', dim: true),
                  ]
                : <Widget>[
                    for (final item in results)
                      BuiLabel(text: item, icon: BuiIcons.modifier),
                  ],
          ),
        ],
      ),
    );
  }
}

class _SearchFieldSubmitDemo extends StatefulWidget {
  const _SearchFieldSubmitDemo();

  @override
  State<_SearchFieldSubmitDemo> createState() => _SearchFieldSubmitDemoState();
}

class _SearchFieldSubmitDemoState extends State<_SearchFieldSubmitDemo> {
  String _value = '';
  String _lastSubmitted = '(press Enter to run query)';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: 'Last submitted query: $_lastSubmitted',
      child: BuiSearchField(
        value: _value,
        live: false,
        placeholder: 'Search datablocks & press Enter…',
        onChanged: (String v) => setState(() => _value = v),
        onSubmitted: (String v) => setState(() => _lastSubmitted = '"$v"'),
      ),
    );
  }
}

class _HotkeyFieldBasicDemo extends StatefulWidget {
  const _HotkeyFieldBasicDemo();

  @override
  State<_HotkeyFieldBasicDemo> createState() => _HotkeyFieldBasicDemoState();
}

class _HotkeyFieldBasicDemoState extends State<_HotkeyFieldBasicDemo> {
  String _shortcut = 'Ctrl Shift A';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status:
          'Click button, press any key combo (Backspace clears, Esc cancels)',
      child: BuiHotkeyField(
        label: 'Add Mesh Menu',
        value: _shortcut,
        onChanged: (String next) => setState(() => _shortcut = next),
      ),
    );
  }
}

class _HotkeyFieldKeymapDemo extends StatefulWidget {
  const _HotkeyFieldKeymapDemo();

  @override
  State<_HotkeyFieldKeymapDemo> createState() => _HotkeyFieldKeymapDemoState();
}

class _HotkeyFieldKeymapDemoState extends State<_HotkeyFieldKeymapDemo> {
  String _renderKey = 'F12';
  String _saveKey = 'Ctrl S';
  String _pieKey = 'Q';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiHotkeyField(
            label: 'Render Image',
            value: _renderKey,
            onChanged: (String v) => setState(() => _renderKey = v),
          ),
          BuiHotkeyField(
            label: 'Save File',
            value: _saveKey,
            onChanged: (String v) => setState(() => _saveKey = v),
          ),
          BuiHotkeyField(
            label: 'Shading Pie Menu',
            value: _pieKey,
            onChanged: (String v) => setState(() => _pieKey = v),
          ),
        ],
      ),
    );
  }
}

class _TextAreaEditableDemo extends StatefulWidget {
  const _TextAreaEditableDemo();

  @override
  State<_TextAreaEditableDemo> createState() => _TextAreaEditableDemoState();
}

class _TextAreaEditableDemoState extends State<_TextAreaEditableDemo> {
  String _notes =
      '# Camera Rig Notes\n'
      'Focal Length: 50 mm\n'
      'F-Stop: 2.8\n'
      'Keyframe ease on frame 48.';

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      status: '${_notes.split('\n').length} lines · ${_notes.length} chars',
      child: BuiTextArea(
        value: _notes,
        rows: 5,
        placeholder: 'Write scene notes…',
        onChanged: (String v) => setState(() => _notes = v),
      ),
    );
  }
}

class _TextAreaSpansDemo extends StatelessWidget {
  const _TextAreaSpansDemo();

  @override
  Widget build(BuildContext context) {
    return const PlaygroundCard(
      child: BuiTextArea(
        readOnly: true,
        rows: 5,
        spans: <TextSpan>[
          TextSpan(
            text: '[INFO] ',
            style: TextStyle(
              color: Color(0xFF5E8FD6),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: 'Cycles initialized on GPU device #0\n'),
          TextSpan(
            text: '[WARN] ',
            style: TextStyle(
              color: Color(0xFFD69E2E),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: 'Clamping indirect glossy samples to 10.0\n'),
          TextSpan(
            text: '[DONE] ',
            style: TextStyle(
              color: Color(0xFF2E8B57),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: 'Frame 0042 rendered in 00:01.84'),
        ],
      ),
    );
  }
}
