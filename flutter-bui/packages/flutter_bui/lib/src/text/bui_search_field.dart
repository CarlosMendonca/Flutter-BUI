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

import '../icons/bui_icons_data.g.dart';
import 'bui_text_field.dart';

/// Blender live search box featuring a leading `BuiIcons.viewzoom` magnifier
/// and a clickable trailing `BuiIcons.x` clear button when non-empty.
class BuiSearchField extends StatelessWidget {
  const BuiSearchField({
    super.key,
    this.value = '',
    this.placeholder = 'Search',
    this.live = true,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.tooltip,
  });

  final String value;
  final String placeholder;
  final bool live;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return BuiTextField(
      value: value,
      placeholder: placeholder,
      icon: BuiIcons.viewzoom,
      live: live,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      tooltip: tooltip,
      clearable: true,
    );
  }
}
