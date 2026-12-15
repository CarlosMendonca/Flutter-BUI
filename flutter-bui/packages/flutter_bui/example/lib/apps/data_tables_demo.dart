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

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

enum _InvoiceStatus { success, processing, pending, failed }

class _InvoiceRow {
  _InvoiceRow({
    required this.id,
    required this.status,
    required this.maskedEmail,
    required this.maskedMethod,
    required this.amountUsd,
  });

  final String id;
  _InvoiceStatus status;
  final String maskedEmail;
  final String maskedMethod;
  final double amountUsd;
}

/// Two-tab ([BuiTabs]) data table showcase (`site_data_table.rs` &
/// `site_shadcn_table.rs`):
/// - Tab 1: **1,000,000-row** procedural Geometry Spreadsheet [BuiDataTable]
///   with `O(1)` lazy closures, pinned `Vertex ID` column, typed numeric sort,
///   search filter, and instant row jump.
/// - Tab 2: Studio Payments & Invoices table with row selection checkboxes,
///   status pills, masked PII fields, live search, and per-row actions menu.
class DataTablesDemoApp extends StatefulWidget {
  const DataTablesDemoApp({super.key});

  @override
  State<DataTablesDemoApp> createState() => _DataTablesDemoAppState();
}

class _DataTablesDemoAppState extends State<DataTablesDemoApp> {
  static const int _totalVertices = 1000000;

  static const List<String> _materials = <String>[
    'Brushed_Steel',
    'Car_Paint',
    'Rough_Oak',
    'Glass_IOR145',
    'Gold_Foil',
    'Subsurface_Wax',
    'Carbon_Weave',
    'Emissive_Neon',
  ];

  static const List<String> _materialFilterOptions = <String>[
    'All Materials (1,000,000)',
    'Brushed_Steel (125,000)',
    'Car_Paint (125,000)',
    'Rough_Oak (125,000)',
    'Glass_IOR145 (125,000)',
    'Gold_Foil (125,000)',
    'Subsurface_Wax (125,000)',
    'Carbon_Weave (125,000)',
    'Emissive_Neon (125,000)',
  ];

  static const List<String> _invoiceStatusFilters = <String>[
    'All',
    'Success',
    'Processing',
    'Pending',
    'Failed',
  ];

  int _activeTab = 0;

  // --- Tab 1: 1,000,000-row Geometry Spreadsheet state ---
  int _materialFilterIndex = 0;
  String _committedVertexFilter = '';
  double _jumpTargetInput = 500000.0;
  int _jumpStartVertex = 0;
  int _jumpGeneration = 0;
  Set<int> _selectedGeoRows = <int>{0};

  // --- Tab 2: Payments & Invoices state ---
  late final List<_InvoiceRow> _invoices;
  String _invoiceSearch = '';
  int _invoiceStatusFilter = 0;
  Set<int> _selectedInvoiceRows = <int>{0, 2};
  String _lastInvoiceAction = 'Ready — 96 studio invoices loaded.';

  @override
  void initState() {
    super.initState();
    _invoices = _buildSyntheticInvoices();
  }

  static List<_InvoiceRow> _buildSyntheticInvoices() {
    const handles = <String>[
      'ke***99@studio.example',
      'ab***45@render.example',
      'mo***44@fxhouse.example',
      'si***22@vfx.example',
      'ca***08@pipeline.example',
      'el***71@lighting.example',
      'no***19@lookdev.example',
      'ta***63@rigging.example',
    ];
    const methods = <String>[
      'Visa •••• 4242',
      'ACH •••• 8810',
      'Wire •••• 1094',
      'Mastercard •••• 5519',
    ];
    const statuses = <_InvoiceStatus>[
      _InvoiceStatus.success,
      _InvoiceStatus.success,
      _InvoiceStatus.processing,
      _InvoiceStatus.success,
      _InvoiceStatus.pending,
      _InvoiceStatus.failed,
    ];

    return List<_InvoiceRow>.generate(96, (int i) {
      final h = _hash32(i + 101);
      final cents = 4500 + (h % 245000);
      return _InvoiceRow(
        id: 'INV-${(2026001 + i)}',
        status: statuses[i % statuses.length],
        maskedEmail: handles[i % handles.length],
        maskedMethod: methods[(h >> 4) % methods.length],
        amountUsd: cents / 100.0,
      );
    });
  }

  // Deterministic O(1) integer hash (32-bit Murmur-style avalanche) so every
  // vertex attribute is computed on demand with zero heap allocations.
  static int _hash32(int x) {
    var h = (x ^ 0x9E3779B9) & 0x7FFFFFFF;
    h = ((h ^ (h >> 15)) * 0x2C1B3C6D) & 0x7FFFFFFF;
    h = ((h ^ (h >> 12)) * 0x297A2D39) & 0x7FFFFFFF;
    return (h ^ (h >> 15)) & 0x7FFFFFFF;
  }

  static double _posX(int vtx) {
    final u = (vtx % 1000) / 999.0;
    final v = (vtx ~/ 1000) / 999.0;
    final angle = u * math.pi * 2.0;
    final r = 2.4 + 0.75 * math.cos(v * math.pi * 2.0);
    return r * math.cos(angle);
  }

  static double _posY(int vtx) {
    final u = (vtx % 1000) / 999.0;
    final v = (vtx ~/ 1000) / 999.0;
    final angle = u * math.pi * 2.0;
    final r = 2.4 + 0.75 * math.cos(v * math.pi * 2.0);
    return r * math.sin(angle);
  }

  static double _posZ(int vtx) {
    final v = (vtx ~/ 1000) / 999.0;
    return 0.75 * math.sin(v * math.pi * 2.0);
  }

  static double _normalZ(int vtx) {
    final v = (vtx ~/ 1000) / 999.0;
    return math.sin(v * math.pi * 2.0);
  }

  static double _uvU(int vtx) => (vtx % 1000) / 999.0;

  static String _materialOf(int vtx) => _materials[vtx & 7];

  static double _creaseOf(int vtx) => ((_hash32(vtx) % 101) / 100.0);

  int _effectiveGeoRowCount() {
    if (_materialFilterIndex == 0) {
      return math.max(0, _totalVertices - _jumpStartVertex);
    }
    final matIdx = _materialFilterIndex - 1;
    final firstAfterJump = _jumpStartVertex <= matIdx
        ? matIdx
        : _jumpStartVertex + ((matIdx - (_jumpStartVertex & 7)) & 7);
    if (firstAfterJump >= _totalVertices) return 0;
    return ((_totalVertices - 1 - firstAfterJump) ~/ 8) + 1;
  }

  int _vertexIdForRow(int rowIndex) {
    if (_materialFilterIndex == 0) {
      return _jumpStartVertex + rowIndex;
    }
    final matIdx = _materialFilterIndex - 1;
    final firstAfterJump = _jumpStartVertex <= matIdx
        ? matIdx
        : _jumpStartVertex + ((matIdx - (_jumpStartVertex & 7)) & 7);
    return firstAfterJump + rowIndex * 8;
  }

  void _jumpToVertex(int rawTarget) {
    final clamped = rawTarget.clamp(0, _totalVertices - 1);
    setState(() {
      _jumpTargetInput = clamped.toDouble();
      _jumpStartVertex = clamped;
      _jumpGeneration++;
      _selectedGeoRows = <int>{0};
    });
  }

  Widget _buildGeometrySpreadsheetTab(BuiThemeData theme, BuiMetrics metrics) {
    final rowCount = _effectiveGeoRowCount();

    final columns = <BuiTableColumn>[
      BuiTableColumn(
        id: 'vtx_id',
        title: 'Vertex ID',
        width: 108.0,
        pinned: true,
        numeric: true,
        cellText: (int r) => '${_vertexIdForRow(r)}',
        numericSortExtractor: (int r) => _vertexIdForRow(r).toDouble(),
      ),
      BuiTableColumn(
        id: 'pos_x',
        title: 'Pos X',
        width: 96.0,
        numeric: true,
        cellText: (int r) =>
            '${_posX(_vertexIdForRow(r)).toStringAsFixed(3)} m',
        numericSortExtractor: (int r) => _posX(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'pos_y',
        title: 'Pos Y',
        width: 96.0,
        numeric: true,
        cellText: (int r) =>
            '${_posY(_vertexIdForRow(r)).toStringAsFixed(3)} m',
        numericSortExtractor: (int r) => _posY(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'pos_z',
        title: 'Pos Z',
        width: 96.0,
        numeric: true,
        cellText: (int r) =>
            '${_posZ(_vertexIdForRow(r)).toStringAsFixed(3)} m',
        numericSortExtractor: (int r) => _posZ(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'norm_z',
        title: 'Normal Z',
        width: 92.0,
        numeric: true,
        cellText: (int r) => _normalZ(_vertexIdForRow(r)).toStringAsFixed(3),
        numericSortExtractor: (int r) => _normalZ(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'uv_u',
        title: 'UV.u',
        width: 82.0,
        numeric: true,
        cellText: (int r) => _uvU(_vertexIdForRow(r)).toStringAsFixed(3),
        numericSortExtractor: (int r) => _uvU(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'material',
        title: 'Material',
        width: 138.0,
        cellText: (int r) => _materialOf(_vertexIdForRow(r)),
      ),
      BuiTableColumn(
        id: 'crease',
        title: 'Crease',
        width: 84.0,
        numeric: true,
        cellText: (int r) => _creaseOf(_vertexIdForRow(r)).toStringAsFixed(2),
        numericSortExtractor: (int r) => _creaseOf(_vertexIdForRow(r)),
      ),
    ];

    final activeRow = _selectedGeoRows.isEmpty ? -1 : _selectedGeoRows.first;
    final activeVertexSummary = (activeRow >= 0 && activeRow < rowCount)
        ? () {
            final v = _vertexIdForRow(activeRow);
            return 'Active vtx #$v · (${_posX(v).toStringAsFixed(2)}, '
                '${_posY(v).toStringAsFixed(2)}, ${_posZ(v).toStringAsFixed(2)}) · '
                '${_materialOf(v)}';
          }()
        : 'Click any row to inspect torus mesh vertex attributes';

    return Padding(
      padding: EdgeInsets.all(metrics.panelBodyInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiRow(
            spacing: metrics.columnSpace,
            children: <Widget>[
              BuiWeighted(
                weight: 0,
                child: SizedBox(
                  width: 196.0 * metrics.scale,
                  child: BuiDropdown(
                    items: _materialFilterOptions,
                    value: _materialFilterIndex,
                    onChanged: (int v) => setState(() {
                      _materialFilterIndex = v;
                      _selectedGeoRows = <int>{0};
                    }),
                    tooltip: 'O(1) procedural material slot slice',
                  ),
                ),
              ),
              BuiWeighted(
                weight: 1,
                child: BuiTextField(
                  value: _committedVertexFilter,
                  placeholder:
                      'Search substring & press Enter (e.g. 500000 or Foil)…',
                  icon: BuiIcons.viewzoom,
                  live: false,
                  clearable: true,
                  onChanged: (String q) =>
                      setState(() => _committedVertexFilter = q),
                  tooltip:
                      'Commits substring filter across active spreadsheet range',
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: SizedBox(
                  width: 138.0 * metrics.scale,
                  child: BuiNumberField(
                    label: 'Row #',
                    value: _jumpTargetInput,
                    min: 0.0,
                    max: (_totalVertices - 1).toDouble(),
                    step: 1000.0,
                    isInt: true,
                    onChanged: (double v) =>
                        setState(() => _jumpTargetInput = v),
                  ),
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: 'Jump',
                  icon: BuiIcons.forward,
                  activeDefault: true,
                  onPressed: () => _jumpToVertex(_jumpTargetInput.round()),
                  tooltip: 'Jump viewport directly to target Vertex ID',
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      text: '0',
                      depress: _jumpStartVertex == 0,
                      onPressed: () => _jumpToVertex(0),
                      tooltip: 'Show full 1,000,000-vertex range from #0',
                    ),
                    BuiButton(
                      text: '250k',
                      depress: _jumpStartVertex == 250000,
                      onPressed: () => _jumpToVertex(250000),
                    ),
                    BuiButton(
                      text: '500k',
                      depress: _jumpStartVertex == 500000,
                      onPressed: () => _jumpToVertex(500000),
                    ),
                    BuiButton(
                      text: '999,980',
                      depress: _jumpStartVertex == 999980,
                      onPressed: () => _jumpToVertex(999980),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.spaceY * 1.5),
          Expanded(
            child: BuiBox(
              padding: EdgeInsets.zero,
              children: <Widget>[
                Expanded(
                  child: BuiDataTable(
                    key: ValueKey<int>(_jumpGeneration),
                    rowCount: rowCount,
                    columns: columns,
                    filterQuery: _committedVertexFilter,
                    selectedRows: _selectedGeoRows,
                    onSelectionChanged: (Set<int> sel) =>
                        setState(() => _selectedGeoRows = sel),
                    semanticLabel:
                        '1,000,000-Row Procedural Geometry Spreadsheet',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.spaceY * 1.2),
          BuiRow(
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiLabel(
                  text:
                      'Total Mesh Domain: 1,000,000 vertices · '
                      'Window: #$rowCount rows from vtx #$_jumpStartVertex · '
                      'Selected: ${_selectedGeoRows.length}',
                  icon: BuiIcons.geometryNodes,
                  dim: true,
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiLabel(text: activeVertexSummary, bold: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<_InvoiceRow> _visibleInvoices() {
    return <_InvoiceRow>[
      for (final inv in _invoices)
        if (_matchesInvoiceStatus(inv.status)) inv,
    ];
  }

  bool _matchesInvoiceStatus(_InvoiceStatus status) {
    switch (_invoiceStatusFilter) {
      case 1:
        return status == _InvoiceStatus.success;
      case 2:
        return status == _InvoiceStatus.processing;
      case 3:
        return status == _InvoiceStatus.pending;
      case 4:
        return status == _InvoiceStatus.failed;
      default:
        return true;
    }
  }

  static String _invoiceStatusText(_InvoiceStatus status) {
    switch (status) {
      case _InvoiceStatus.success:
        return 'Success';
      case _InvoiceStatus.processing:
        return 'Processing';
      case _InvoiceStatus.pending:
        return 'Pending';
      case _InvoiceStatus.failed:
        return 'Failed';
    }
  }

  static Color _invoiceStatusColor(_InvoiceStatus status) {
    switch (status) {
      case _InvoiceStatus.success:
        return const Color(0xFF2E8B57);
      case _InvoiceStatus.processing:
        return const Color(0xFF4772B3);
      case _InvoiceStatus.pending:
        return const Color(0xFFD69E2E);
      case _InvoiceStatus.failed:
        return const Color(0xFFD83B01);
    }
  }

  Widget _buildInvoicesTab(BuiThemeData theme, BuiMetrics metrics) {
    final visible = _visibleInvoices();

    double selectedSubtotal = 0.0;
    for (final idx in _selectedInvoiceRows) {
      if (idx >= 0 && idx < visible.length) {
        selectedSubtotal += visible[idx].amountUsd;
      }
    }

    final columns = <BuiTableColumn>[
      BuiTableColumn(
        id: 'select',
        title: 'Sel',
        width: 50.0,
        minWidth: 44.0,
        pinned: true,
        sortable: false,
        resizable: false,
        cellText: (int r) => _selectedInvoiceRows.contains(r) ? 'x' : '',
        cellBuilder: (BuildContext ctx, int r) {
          final isChecked = _selectedInvoiceRows.contains(r);
          return Center(
            child: BuiCheckbox(
              value: isChecked,
              onChanged: (bool next) {
                setState(() {
                  final copy = Set<int>.of(_selectedInvoiceRows);
                  if (next) {
                    copy.add(r);
                  } else {
                    copy.remove(r);
                  }
                  _selectedInvoiceRows = copy;
                });
              },
            ),
          );
        },
      ),
      BuiTableColumn(
        id: 'inv_id',
        title: 'Invoice ID',
        width: 112.0,
        pinned: true,
        cellText: (int r) => visible[r].id,
      ),
      BuiTableColumn(
        id: 'status',
        title: 'Status',
        width: 118.0,
        cellText: (int r) => _invoiceStatusText(visible[r].status),
        cellBuilder: (BuildContext ctx, int r) {
          final st = visible[r].status;
          final color = _invoiceStatusColor(st);
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.0 * metrics.scale),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 6.0 * metrics.scale,
                  vertical: 1.5 * metrics.scale,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(3.0 * metrics.scale),
                  border: Border.all(color: color.withValues(alpha: 0.65)),
                ),
                child: Text(
                  _invoiceStatusText(st),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: theme.textHi,
                    fontSizeOverride: 10.0 * metrics.scale,
                    bold: true,
                  ),
                ),
              ),
            ),
          );
        },
      ),
      BuiTableColumn(
        id: 'email',
        title: 'Billing Contact (Masked)',
        width: 196.0,
        cellText: (int r) => visible[r].maskedEmail,
      ),
      BuiTableColumn(
        id: 'method',
        title: 'Payment Method',
        width: 152.0,
        cellText: (int r) => visible[r].maskedMethod,
      ),
      BuiTableColumn(
        id: 'amount',
        title: 'Amount (USD)',
        width: 116.0,
        numeric: true,
        cellText: (int r) => '\$${visible[r].amountUsd.toStringAsFixed(2)}',
        numericSortExtractor: (int r) => visible[r].amountUsd,
      ),
      BuiTableColumn(
        id: 'actions',
        title: 'Actions',
        width: 96.0,
        sortable: false,
        resizable: false,
        cellText: (_) => 'Actions',
        cellBuilder: (BuildContext ctx, int r) {
          final row = visible[r];
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 4.0 * metrics.scale,
              vertical: 1.0 * metrics.scale,
            ),
            child: BuiMenuButton(
              text: '•••',
              showChevron: false,
              emboss: false,
              menuTitle: row.id,
              items: <BuiMenuItem>[
                BuiMenuItem(
                  label: 'Mark Paid (Success)',
                  icon: BuiIcons.checkmark,
                  onSelected: () => setState(() {
                    row.status = _InvoiceStatus.success;
                    _lastInvoiceAction = 'Marked ${row.id} as Success.';
                  }),
                ),
                BuiMenuItem(
                  label: 'Queue Processing',
                  icon: BuiIcons.fileRefresh,
                  onSelected: () => setState(() {
                    row.status = _InvoiceStatus.processing;
                    _lastInvoiceAction = 'Queued ${row.id} for Processing.';
                  }),
                ),
                const BuiMenuItem.separator(),
                BuiMenuItem(
                  label: 'Flag Failed / Hold',
                  icon: BuiIcons.x,
                  onSelected: () => setState(() {
                    row.status = _InvoiceStatus.failed;
                    _lastInvoiceAction =
                        'Flagged ${row.id} for billing review.';
                  }),
                ),
              ],
            ),
          );
        },
      ),
    ];

    return Padding(
      padding: EdgeInsets.all(metrics.panelBodyInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiRow(
            spacing: metrics.columnSpace,
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiSearchField(
                  value: _invoiceSearch,
                  placeholder:
                      'Filter invoices by ID, masked email, or method…',
                  onChanged: (String q) => setState(() => _invoiceSearch = q),
                ),
              ),
              BuiWeighted(
                weight: 1,
                child: BuiEnumRow(
                  items: _invoiceStatusFilters,
                  value: _invoiceStatusFilter,
                  onChanged: (int v) => setState(() {
                    _invoiceStatusFilter = v;
                    _selectedInvoiceRows = <int>{};
                  }),
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      text: 'Select All',
                      onPressed: () => setState(() {
                        _selectedInvoiceRows = Set<int>.from(
                          List<int>.generate(visible.length, (int i) => i),
                        );
                      }),
                    ),
                    BuiButton(
                      text: 'Clear',
                      enabled: _selectedInvoiceRows.isNotEmpty,
                      onPressed: () =>
                          setState(() => _selectedInvoiceRows = <int>{}),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.spaceY * 1.5),
          Expanded(
            child: BuiBox(
              padding: EdgeInsets.zero,
              children: <Widget>[
                Expanded(
                  child: BuiDataTable(
                    rowCount: visible.length,
                    rowHeight: 24.0,
                    showRowNumbers: false,
                    columns: columns,
                    filterQuery: _invoiceSearch,
                    selectedRows: _selectedInvoiceRows,
                    onSelectionChanged: (Set<int> next) =>
                        setState(() => _selectedInvoiceRows = next),
                    semanticLabel: 'Studio Payments and Invoices Data Table',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.spaceY * 1.2),
          BuiRow(
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiLabel(
                  text: _lastInvoiceAction,
                  icon: BuiIcons.info,
                  dim: true,
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiLabel(
                  text:
                      '${_selectedInvoiceRows.length} of ${visible.length} '
                      'selected · Subtotal \$${selectedSubtotal.toStringAsFixed(2)}',
                  bold: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return ColoredBox(
      color: theme.regionBg,
      child: BuiTabs(
        current: _activeTab,
        onChanged: (int idx) => setState(() => _activeTab = idx),
        tabs: <BuiTab>[
          BuiTab(
            label: 'Geometry Spreadsheet (1,000,000 Rows)',
            icon: BuiIcons.spreadsheet,
            content: _buildGeometrySpreadsheetTab(theme, metrics),
          ),
          BuiTab(
            label: 'Payments & Invoices',
            icon: BuiIcons.preset,
            content: _buildInvoicesTab(theme, metrics),
          ),
        ],
      ),
    );
  }
}
