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

final List<PlaygroundRoute> virtualizedRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/virtualized/bui-data-table/million-row-spreadsheet',
    group: 'Virtualized',
    widgetName: 'BuiDataTable',
    title: '1,000,000-Row Geometry Spreadsheet',
    builder: (BuildContext context) => const _DataTableMillionDemo(),
  ),
  PlaygroundRoute(
    path: '/virtualized/bui-data-table/filterable-pinned',
    group: 'Virtualized',
    widgetName: 'BuiDataTable',
    title: 'Pinned Column & Live Filter',
    builder: (BuildContext context) => const _DataTableFilterDemo(),
  ),
  PlaygroundRoute(
    path: '/virtualized/bui-virtual-list/ten-million-rows',
    group: 'Virtualized',
    widgetName: 'BuiVirtualList',
    title: '10,000,000-Row Fenwick List',
    builder: (BuildContext context) => const _VirtualListTenMillionDemo(),
  ),
  PlaygroundRoute(
    path: '/virtualized/bui-virtual-list/sticky-log-tail',
    group: 'Virtualized',
    widgetName: 'BuiVirtualList',
    title: 'Sticky-Bottom Render Log Tail',
    builder: (BuildContext context) => const _VirtualListLogDemo(),
  ),
  PlaygroundRoute(
    path: '/virtualized/bui-chat-list/streaming-assistant',
    group: 'Virtualized',
    widgetName: 'BuiChatList',
    title: 'Streaming Transcript & Jump-to-Latest',
    builder: (BuildContext context) => const _ChatListStreamingDemo(),
  ),
  PlaygroundRoute(
    path: '/virtualized/bui-chat-list/procedural-feed',
    group: 'Virtualized',
    widgetName: 'BuiChatList',
    title: 'Procedural 100k-Message Feed',
    builder: (BuildContext context) => const _ChatListProceduralDemo(),
  ),
];

class _DataTableMillionDemo extends StatefulWidget {
  const _DataTableMillionDemo();

  @override
  State<_DataTableMillionDemo> createState() => _DataTableMillionDemoState();
}

class _DataTableMillionDemoState extends State<_DataTableMillionDemo> {
  Set<int> _selected = <int>{0};

  static final List<BuiTableColumn> _columns = <BuiTableColumn>[
    BuiTableColumn(
      title: 'Vertex',
      width: 110,
      pinned: true,
      cellText: (int row) => 'v_${row.toString().padLeft(7, '0')}',
    ),
    BuiTableColumn(
      title: 'Position X',
      width: 100,
      numeric: true,
      cellText: (int row) =>
          (((row * 37) % 1000) / 100.0 - 5.0).toStringAsFixed(3),
      numericSortExtractor: (int row) => ((row * 37) % 1000) / 100.0 - 5.0,
    ),
    BuiTableColumn(
      title: 'Position Y',
      width: 100,
      numeric: true,
      cellText: (int row) =>
          (((row * 73) % 1000) / 100.0 - 5.0).toStringAsFixed(3),
      numericSortExtractor: (int row) => ((row * 73) % 1000) / 100.0 - 5.0,
    ),
    BuiTableColumn(
      title: 'Weight',
      width: 90,
      numeric: true,
      cellText: (int row) => ((row % 101) / 100.0).toStringAsFixed(2),
      numericSortExtractor: (int row) => (row % 101) / 100.0,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: BuiDataTable(
        rowCount: 1000000,
        columns: _columns,
        selectedRows: _selected,
        onSelectionChanged: (Set<int> next) => setState(() => _selected = next),
      ),
    );
  }
}

class _DataTableFilterDemo extends StatefulWidget {
  const _DataTableFilterDemo();

  @override
  State<_DataTableFilterDemo> createState() => _DataTableFilterDemoState();
}

class _DataTableFilterDemoState extends State<_DataTableFilterDemo> {
  String _query = '';
  static const List<String> _types = <String>[
    'Mesh',
    'Light',
    'Camera',
    'Curve',
  ];

  late final List<BuiTableColumn> _columns = <BuiTableColumn>[
    BuiTableColumn(
      title: 'Datablock',
      width: 140,
      pinned: true,
      cellText: (int row) =>
          '${_types[row % _types.length]}_${row.toString().padLeft(4, '0')}',
    ),
    BuiTableColumn(
      title: 'Type',
      width: 90,
      cellText: (int row) => _types[row % _types.length],
    ),
    BuiTableColumn(
      title: 'Users',
      width: 72,
      numeric: true,
      cellText: (int row) => '${(row % 7) + 1}',
      numericSortExtractor: (int row) => ((row % 7) + 1).toDouble(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        children: <Widget>[
          BuiSearchField(
            value: _query,
            placeholder: 'Filter rows (e.g. "Light" or "0042")…',
            onChanged: (String v) => setState(() => _query = v),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: BuiDataTable(
              rowCount: 2500,
              columns: _columns,
              filterQuery: _query,
            ),
          ),
        ],
      ),
    );
  }
}

class _VirtualListTenMillionDemo extends StatefulWidget {
  const _VirtualListTenMillionDemo();

  @override
  State<_VirtualListTenMillionDemo> createState() =>
      _VirtualListTenMillionDemoState();
}

class _VirtualListTenMillionDemoState
    extends State<_VirtualListTenMillionDemo> {
  final BuiVirtualListController _controller = BuiVirtualListController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiButton(
                text: 'Jump #0',
                onPressed: () => _controller.jumpToIndex(0),
              ),
              BuiButton(
                text: 'Jump #5,000,000',
                onPressed: () => _controller.jumpToIndex(5000000),
              ),
              BuiButton(
                text: 'Jump End',
                onPressed: () => _controller.jumpToBottom(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.box.inner,
                border: Border.all(color: theme.panelOutline),
                borderRadius: BorderRadius.circular(4),
              ),
              child: BuiVirtualList(
                controller: _controller,
                itemCount: 10000000,
                estimatedItemHeight: 28,
                itemBuilder: (BuildContext context, int index) {
                  final tall = index % 5 == 0;
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: tall ? 8 : 4,
                    ),
                    color: index.isEven
                        ? theme.fileRowAlternate
                        : const Color(0x00000000),
                    child: BuiLabel(
                      text:
                          'Row #${index + 1} · ${tall ? 'Variable-height detailed trace entry' : 'Compact frame event'}',
                      icon: tall ? BuiIcons.console : BuiIcons.info,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VirtualListLogDemo extends StatefulWidget {
  const _VirtualListLogDemo();

  @override
  State<_VirtualListLogDemo> createState() => _VirtualListLogDemoState();
}

class _VirtualListLogDemoState extends State<_VirtualListLogDemo> {
  final BuiVirtualListController _controller = BuiVirtualListController();
  final List<String> _lines = List<String>.generate(
    40,
    (int i) => 'Frame ${i + 1}: Path tracing sample batch completed',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiButton(
                text: 'Append Log Line',
                icon: BuiIcons.add,
                onPressed: () => setState(
                  () => _lines.add(
                    'Frame ${_lines.length + 1}: Denoised tile flushed to EXR',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: BuiVirtualList(
              controller: _controller,
              itemCount: _lines.length,
              stickyBottom: true,
              estimatedItemHeight: 24,
              itemBuilder: (BuildContext context, int i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: BuiLabel(text: _lines[i], icon: BuiIcons.console),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatListStreamingDemo extends StatefulWidget {
  const _ChatListStreamingDemo();

  @override
  State<_ChatListStreamingDemo> createState() => _ChatListStreamingDemoState();
}

class _ChatListStreamingDemoState extends State<_ChatListStreamingDemo> {
  final List<BuiChatMessage> _messages = <BuiChatMessage>[
    const BuiChatMessage(
      id: '1',
      sender: 'Artist',
      content: 'Can you summarize the active Cycles render settings?',
      isUser: true,
    ),
    const BuiChatMessage(
      id: '2',
      sender: 'Studio Assistant',
      badge: 'GPU',
      content:
          'Active scene uses Cycles with 128 samples, AgX view transform, and adaptive sampling threshold 0.01.',
    ),
    const BuiChatMessage(
      id: '3',
      sender: 'Artist',
      content: 'Add a subtle filmic contrast boost for the hero shot.',
      isUser: true,
    ),
    const BuiChatMessage(
      id: '4',
      sender: 'Studio Assistant',
      badge: 'Live',
      isStreaming: true,
      content:
          'Applied Medium High Contrast look preset and increased key light exposure by +0.35 EV.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: Column(
        children: <Widget>[
          Expanded(child: BuiChatList(messages: _messages, stickyBottom: true)),
          const SizedBox(height: 6),
          BuiButton(
            text: 'Append Reply',
            icon: BuiIcons.add,
            onPressed: () {
              final nextId = _messages.length + 1;
              setState(() {
                _messages.add(
                  BuiChatMessage(
                    id: '$nextId',
                    sender: 'Studio Assistant',
                    content:
                        'Checkpoint #$nextId: Verified shader compilation with 0 warnings.',
                  ),
                );
              });
            },
          ),
        ],
      ),
    );
  }
}

class _ChatListProceduralDemo extends StatelessWidget {
  const _ChatListProceduralDemo();

  @override
  Widget build(BuildContext context) {
    return PlaygroundViewport(
      padding: const EdgeInsets.all(6),
      child: BuiChatList(
        itemCount: 100000,
        stickyBottom: true,
        estimatedItemHeight: 46,
        itemBuilder: (BuildContext context, int index) {
          final isUser = index.isOdd;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: BuiBox(
              child: BuiLabel(
                text: isUser
                    ? 'User #$index: Inspecting render node telemetry'
                    : 'Worker #$index: Tile rendered in 14.2 ms',
                icon: isUser ? BuiIcons.info : BuiIcons.console,
              ),
            ),
          );
        },
      ),
    );
  }
}
