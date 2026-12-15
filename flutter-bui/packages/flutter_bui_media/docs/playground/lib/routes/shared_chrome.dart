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

/// Compact Blender-styled status badge used across playground routes.
class PlaygroundBadge extends StatelessWidget {
  const PlaygroundBadge({
    super.key,
    required this.text,
    this.accent = false,
    this.warning = false,
  });

  final String text;
  final bool accent;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = warning
        ? const Color(0xFFD9822B)
        : theme.toggle.innerSelected;

    final Color bg;
    final Color border;
    final Color fg;
    if (accent || warning) {
      bg = accentColor.withValues(alpha: isDark ? 0.24 : 0.88);
      border = accentColor.withValues(alpha: isDark ? 0.72 : 1.0);
      fg = theme.textHi;
    } else {
      bg = theme.box.inner.withValues(alpha: 0.85);
      border = theme.panelOutline;
      fg = theme.text.withValues(alpha: 0.90);
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.0 * s, vertical: 2.0 * s),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4.0 * s),
        border: Border.all(color: border, width: metrics.px),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: BuiTypography.style(
          metrics: metrics,
          color: fg,
          fontSizeOverride: 10.5 * s,
          bold: accent || warning,
        ),
      ),
    );
  }
}

/// Formats a [Duration] as `mm:ss.ff` at [fps] frames per second.
String formatTimecode(Duration duration, {double fps = 60.0}) {
  final totalMs = duration.inMilliseconds < 0 ? 0 : duration.inMilliseconds;
  final mins = (totalMs ~/ 60000).toString().padLeft(2, '0');
  final secs = ((totalMs % 60000) ~/ 1000).toString().padLeft(2, '0');
  final maxFrame = (fps.round() - 1).clamp(0, 99);
  final frames = (((totalMs % 1000) / 1000.0) * fps)
      .floor()
      .clamp(0, maxFrame)
      .toString()
      .padLeft(2, '0');
  return '$mins:$secs.$frames';
}

/// Monospace-style key/value readout row for inspector panels.
class PlaygroundKeyValueRow extends StatelessWidget {
  const PlaygroundKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final s = metrics.scale;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.0 * s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 112.0 * s,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: metrics,
                color: theme.text.withValues(alpha: 0.72),
                fontSizeOverride: 11.0 * s,
              ),
            ),
          ),
          SizedBox(width: 6.0 * s),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: metrics,
                color: highlight
                    ? theme.toggle.innerSelected
                    : (theme.brightness == Brightness.dark
                          ? theme.textHi
                          : theme.text),
                fontSizeOverride: 11.0 * s,
                bold: highlight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
