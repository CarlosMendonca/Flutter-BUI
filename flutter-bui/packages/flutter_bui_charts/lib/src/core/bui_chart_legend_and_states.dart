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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import 'bui_chart_format.dart';
import 'bui_chart_theme.dart';

/// Legend display layout (`LegendMode` in `addons/bui-charts/src/legend.rs`).
enum BuiLegendMode { list, table, hidden }

/// Legend dock side (`LegendPlacement` in `legend.rs`).
enum BuiLegendPlacement { bottom, right }

/// Legend sort target (`LegendSort` in `legend.rs`).
@immutable
class BuiLegendSort {
  const BuiLegendSort.name() : calc = null;
  const BuiLegendSort.calc(BuiCalc this.calc);

  final BuiCalc? calc;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is BuiLegendSort && other.calc == calc);

  @override
  int get hashCode => calc.hashCode;
}

/// Interactive chart legend configuration (`Legend` in `src/legend.rs`).
@immutable
class BuiLegendConfig {
  const BuiLegendConfig({
    this.mode = BuiLegendMode.list,
    this.placement = BuiLegendPlacement.bottom,
    this.calcs = const BuiCalcSet.empty(),
    this.sortBy,
    this.sortDesc = false,
    this.width,
    this.limit,
    this.wrap = false,
  });

  const BuiLegendConfig.list({
    this.placement = BuiLegendPlacement.bottom,
    this.calcs = const BuiCalcSet.empty(),
    this.sortBy,
    this.sortDesc = false,
    this.width,
    this.limit,
    this.wrap = false,
  }) : mode = BuiLegendMode.list;

  const BuiLegendConfig.table({
    this.placement = BuiLegendPlacement.bottom,
    this.calcs = const BuiCalcSet.empty(),
    this.sortBy,
    this.sortDesc = false,
    this.width,
    this.limit,
    this.wrap = false,
  }) : mode = BuiLegendMode.table;

  const BuiLegendConfig.hidden()
    : mode = BuiLegendMode.hidden,
      placement = BuiLegendPlacement.bottom,
      calcs = const BuiCalcSet.empty(),
      sortBy = null,
      sortDesc = false,
      width = null,
      limit = null,
      wrap = false;

  final BuiLegendMode mode;
  final BuiLegendPlacement placement;
  final BuiCalcSet calcs;
  final BuiLegendSort? sortBy;
  final bool sortDesc;
  final double? width;
  final int? limit;
  final bool wrap;

  bool get isVisible => mode != BuiLegendMode.hidden;
  bool get isOnRight => placement == BuiLegendPlacement.right;
}

/// Raw series entry supplied to [BuiChartLegend] (`legend::Entry`).
@immutable
class BuiLegendSeriesEntry {
  const BuiLegendSeriesEntry({
    required this.index,
    required this.name,
    required this.color,
    this.hidden = false,
    this.values = const <double>[],
    this.formatValue,
  });

  final int index;
  final String name;
  final Color color;
  final bool hidden;
  final List<double> values;
  final String Function(double value)? formatValue;
}

@immutable
class _ResolvedLegendItem {
  const _ResolvedLegendItem({
    required this.index,
    required this.name,
    required this.color,
    required this.disabled,
    required this.calcs,
    required this.sortKey,
  });

  final int index;
  final String name;
  final Color color;
  final bool disabled;
  final List<(String, String)> calcs;
  final double sortKey;
}

/// Interactive chart legend widget (`legend_panel` in `addons/bui-charts/src/legend.rs`).
class BuiChartLegend extends StatelessWidget {
  const BuiChartLegend({
    super.key,
    required this.config,
    required this.entries,
    this.onToggleSeries,
  });

  final BuiLegendConfig config;
  final List<BuiLegendSeriesEntry> entries;
  final void Function(int index, {required bool append})? onToggleSeries;

  List<_ResolvedLegendItem> _resolveItems() {
    final calcList = config.calcs.toList();
    final resolved = <_ResolvedLegendItem>[];
    for (final entry in entries) {
      final formattedCalcs = <(String, String)>[];
      for (final calc in calcList) {
        final raw = calc.apply(entry.values);
        final formatted = raw == null
            ? '-'
            : (entry.formatValue != null
                  ? entry.formatValue!(raw)
                  : BuiChartFormat.trimmed(raw));
        formattedCalcs.add((calc.label, formatted));
      }
      var sortKey = 0.0;
      if (config.sortBy?.calc != null) {
        sortKey =
            config.sortBy!.calc!.apply(entry.values) ?? double.negativeInfinity;
      }
      resolved.add(
        _ResolvedLegendItem(
          index: entry.index,
          name: entry.name,
          color: entry.color,
          disabled: entry.hidden,
          calcs: formattedCalcs,
          sortKey: sortKey,
        ),
      );
    }

    if (config.sortBy != null) {
      if (config.sortBy!.calc != null) {
        resolved.sort(
          (_ResolvedLegendItem a, _ResolvedLegendItem b) =>
              a.sortKey.compareTo(b.sortKey),
        );
      } else {
        resolved.sort(
          (_ResolvedLegendItem a, _ResolvedLegendItem b) =>
              a.name.compareTo(b.name),
        );
      }
      if (config.sortDesc) {
        final rev = resolved.reversed.toList(growable: false);
        resolved
          ..clear()
          ..addAll(rev);
      }
    }

    if (config.limit != null && resolved.length > config.limit!) {
      return resolved.sublist(0, config.limit!);
    }
    return resolved;
  }

  @override
  Widget build(BuildContext context) {
    if (!config.isVisible || entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final items = _resolveItems();
    final stacked = config.isOnRight || config.mode == BuiLegendMode.table;
    final fontSize = 11.0 * scale * metrics.textScale;

    final textStyle =
        BuiTypography.style(
          metrics: metrics,
          color: chartTheme.frame.foreground,
          fontSizeOverride: fontSize,
        ).copyWith(
          fontFeatures: const <FontFeature>[
            FontFeature.tabularFigures(),
            FontFeature.disable('kern'),
          ],
        );
    final mutedStyle = textStyle.copyWith(
      color: chartTheme.frame.mutedForeground,
    );

    Widget content;
    if (!stacked) {
      content = Wrap(
        spacing: 14.0 * scale,
        runSpacing: 4.0 * scale,
        children: <Widget>[
          for (final item in items)
            _buildLegendRow(
              item: item,
              stacked: false,
              textStyle: textStyle,
              mutedStyle: mutedStyle,
              scale: scale,
            ),
        ],
      );
    } else {
      final calcHeaders = config.mode == BuiLegendMode.table
          ? config.calcs.toList()
          : const <BuiCalc>[];
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (calcHeaders.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 3.0 * scale),
              child: Row(
                children: <Widget>[
                  const Expanded(child: SizedBox.shrink()),
                  for (final calc in calcHeaders)
                    SizedBox(
                      width: 60.0 * scale,
                      child: Text(
                        calc.label,
                        textAlign: TextAlign.right,
                        style: mutedStyle,
                      ),
                    ),
                ],
              ),
            ),
          for (final item in items)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 1.5 * scale),
              child: _buildLegendRow(
                item: item,
                stacked: true,
                textStyle: textStyle,
                mutedStyle: mutedStyle,
                scale: scale,
              ),
            ),
        ],
      );
    }

    final padded = Padding(
      padding: EdgeInsets.all(6.0 * scale),
      child: content,
    );

    if (config.isOnRight && config.width != null) {
      return SizedBox(width: config.width! * scale, child: padded);
    }
    return padded;
  }

  Widget _buildLegendRow({
    required _ResolvedLegendItem item,
    required bool stacked,
    required TextStyle textStyle,
    required TextStyle mutedStyle,
    required double scale,
  }) {
    final pill = Container(
      width: 14.0 * scale,
      height: 4.0 * scale,
      decoration: BoxDecoration(
        color: item.color,
        borderRadius: BorderRadius.circular(2.0 * scale),
      ),
    );

    final labelWidget = Text(
      item.name,
      maxLines: (!stacked || config.wrap) ? null : 1,
      overflow: (!stacked || config.wrap) ? null : TextOverflow.ellipsis,
      style: textStyle,
    );

    final rowChildren = <Widget>[
      pill,
      SizedBox(width: 6.0 * scale),
      if (stacked) Expanded(child: labelWidget) else labelWidget,
      for (final calc in item.calcs)
        if (config.mode == BuiLegendMode.table)
          SizedBox(
            width: 60.0 * scale,
            child: Text(calc.$2, textAlign: TextAlign.right, style: textStyle),
          )
        else ...<Widget>[
          SizedBox(width: 4.0 * scale),
          Text('${calc.$1} ${calc.$2}', style: mutedStyle),
        ],
    ];

    final row = Opacity(
      opacity: item.disabled ? 0.4 : 1.0,
      child: Row(
        mainAxisSize: stacked ? MainAxisSize.max : MainAxisSize.min,
        children: rowChildren,
      ),
    );

    if (onToggleSeries == null) return row;

    return Semantics(
      button: true,
      toggled: !item.disabled,
      label: 'Series ${item.name}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final hw = HardwareKeyboard.instance;
            final append = hw.isControlPressed || hw.isMetaPressed;
            onToggleSeries!(item.index, append: append);
          },
          child: row,
        ),
      ),
    );
  }
}

/// Centered muted message used for empty charts (`"No data"`, `"No data found in response"`).
class BuiChartEmptyState extends StatelessWidget {
  const BuiChartEmptyState({super.key, this.message = 'No data'});

  final String message;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Semantics(
      label: message,
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: BuiTypography.style(
            metrics: chartTheme.metrics,
            color: chartTheme.frame.mutedForeground,
            fontSizeOverride: 12.0 * chartTheme.metrics.scale,
          ),
        ),
      ),
    );
  }
}

/// Centered error/validation state (`"Values must be in ascending order"`, etc.).
class BuiChartErrorState extends StatelessWidget {
  const BuiChartErrorState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;
    return Semantics(
      label: 'Chart warning: $message',
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            BuiChartControlIcon(
              name: BuiChartControlIconName.triangleAlert,
              color: chartTheme.frame.warning,
              size: 15.0 * scale,
            ),
            SizedBox(width: 6.0 * scale),
            Flexible(
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.mutedForeground,
                  fontSizeOverride: 12.0 * scale,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// All 22 stroke control icons ported from `addons/bui-charts/src/icon.rs`.
enum BuiChartControlIconName {
  arrowDown,
  arrowLeft,
  arrowRight,
  arrowUp,
  check,
  chevronDown,
  chevronLeft,
  chevronRight,
  chevronUp,
  chevronsUpDown,
  circleAlert,
  circleCheck,
  close,
  copy,
  ellipsisVertical,
  externalLink,
  maximize,
  minimize,
  minus,
  plus,
  search,
  triangleAlert,
}

/// Renders one of BUI Charts' 22 crisp 24×24 vector stroke icons (`icon.rs`).
class BuiChartControlIcon extends StatelessWidget {
  const BuiChartControlIcon({
    super.key,
    required this.name,
    required this.color,
    this.size = 14.0,
  });

  final BuiChartControlIconName name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ControlIconPainter(name: name, color: color),
      ),
    );
  }
}

class _ControlIconPainter extends CustomPainter {
  const _ControlIconPainter({required this.name, required this.color});

  final BuiChartControlIconName name;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0 || color.a <= 0) return;
    final k = side / 24.0;
    final ox = (size.width - side) * 0.5;
    final oy = (size.height - side) * 0.5;
    final strokeW = math.max(1.0, 2.0 * k);

    Offset at(double x, double y) => Offset(ox + x * k, oy + y * k);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void poly(List<(double, double)> pts, {bool closed = false}) {
      final path = Path();
      for (var i = 0; i < pts.length; i++) {
        final p = at(pts[i].$1, pts[i].$2);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      if (closed) path.close();
      canvas.drawPath(path, strokePaint);
    }

    void dot(double x, double y) {
      canvas.drawCircle(at(x, y), strokeW * 0.75, Paint()..color = color);
    }

    switch (name) {
      case BuiChartControlIconName.arrowDown:
        poly(const <(double, double)>[(12, 5), (12, 19)]);
        poly(const <(double, double)>[(19, 12), (12, 19), (5, 12)]);
      case BuiChartControlIconName.arrowUp:
        poly(const <(double, double)>[(12, 19), (12, 5)]);
        poly(const <(double, double)>[(5, 12), (12, 5), (19, 12)]);
      case BuiChartControlIconName.arrowLeft:
        poly(const <(double, double)>[(19, 12), (5, 12)]);
        poly(const <(double, double)>[(12, 19), (5, 12), (12, 5)]);
      case BuiChartControlIconName.arrowRight:
        poly(const <(double, double)>[(5, 12), (19, 12)]);
        poly(const <(double, double)>[(12, 5), (19, 12), (12, 19)]);
      case BuiChartControlIconName.check:
        poly(const <(double, double)>[(20, 6), (9, 17), (4, 12)]);
      case BuiChartControlIconName.chevronDown:
        poly(const <(double, double)>[(6, 9), (12, 15), (18, 9)]);
      case BuiChartControlIconName.chevronUp:
        poly(const <(double, double)>[(18, 15), (12, 9), (6, 15)]);
      case BuiChartControlIconName.chevronLeft:
        poly(const <(double, double)>[(15, 18), (9, 12), (15, 6)]);
      case BuiChartControlIconName.chevronRight:
        poly(const <(double, double)>[(9, 18), (15, 12), (9, 6)]);
      case BuiChartControlIconName.chevronsUpDown:
        poly(const <(double, double)>[(7, 15), (12, 20), (17, 15)]);
        poly(const <(double, double)>[(7, 9), (12, 4), (17, 9)]);
      case BuiChartControlIconName.circleAlert:
        canvas.drawCircle(at(12, 12), 10 * k, strokePaint);
        poly(const <(double, double)>[(12, 8), (12, 12)]);
        dot(12, 16);
      case BuiChartControlIconName.circleCheck:
        canvas.drawCircle(at(12, 12), 10 * k, strokePaint);
        poly(const <(double, double)>[(9, 12), (11, 14), (15, 10)]);
      case BuiChartControlIconName.close:
        poly(const <(double, double)>[(18, 6), (6, 18)]);
        poly(const <(double, double)>[(6, 6), (18, 18)]);
      case BuiChartControlIconName.copy:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(ox + 8 * k, oy + 8 * k, 14 * k, 14 * k),
            Radius.circular(2 * k),
          ),
          strokePaint,
        );
        poly(const <(double, double)>[
          (4, 16),
          (2, 16),
          (2, 2),
          (16, 2),
          (16, 4),
        ]);
      case BuiChartControlIconName.ellipsisVertical:
        dot(12, 5);
        dot(12, 12);
        dot(12, 19);
      case BuiChartControlIconName.externalLink:
        poly(const <(double, double)>[(15, 3), (21, 3), (21, 9)]);
        poly(const <(double, double)>[(10, 14), (21, 3)]);
        poly(const <(double, double)>[
          (18, 13),
          (18, 21),
          (3, 21),
          (3, 6),
          (11, 6),
        ]);
      case BuiChartControlIconName.maximize:
        poly(const <(double, double)>[(8, 3), (3, 3), (3, 8)]);
        poly(const <(double, double)>[(21, 8), (21, 3), (16, 3)]);
        poly(const <(double, double)>[(3, 16), (3, 21), (8, 21)]);
        poly(const <(double, double)>[(16, 21), (21, 21), (21, 16)]);
      case BuiChartControlIconName.minimize:
        poly(const <(double, double)>[(8, 3), (8, 8), (3, 8)]);
        poly(const <(double, double)>[(21, 8), (16, 8), (16, 3)]);
        poly(const <(double, double)>[(3, 16), (8, 16), (8, 21)]);
        poly(const <(double, double)>[(16, 21), (16, 16), (21, 16)]);
      case BuiChartControlIconName.minus:
        poly(const <(double, double)>[(5, 12), (19, 12)]);
      case BuiChartControlIconName.plus:
        poly(const <(double, double)>[(5, 12), (19, 12)]);
        poly(const <(double, double)>[(12, 5), (12, 19)]);
      case BuiChartControlIconName.search:
        canvas.drawCircle(at(11, 11), 8 * k, strokePaint);
        poly(const <(double, double)>[(21, 21), (16.65, 16.65)]);
      case BuiChartControlIconName.triangleAlert:
        poly(const <(double, double)>[
          (12, 3),
          (22, 20),
          (2, 20),
        ], closed: true);
        poly(const <(double, double)>[(12, 9), (12, 13)]);
        dot(12, 17);
    }
  }

  @override
  bool shouldRepaint(_ControlIconPainter oldDelegate) =>
      oldDelegate.name != name || oldDelegate.color != color;
}
