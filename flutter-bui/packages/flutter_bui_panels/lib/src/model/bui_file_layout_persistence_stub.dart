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

import 'bui_layout_persistence.dart';
import 'bui_layout_types.dart';

/// Web/non-IO stub for [BuiFileLayoutPersistence] that degrades gracefully
/// to an in-memory store when `dart:io` is unavailable.
class BuiFileLayoutPersistence implements BuiLayoutPersistence {
  BuiFileLayoutPersistence({required this.path, this.pretty = false});

  final String path;
  final bool pretty;
  final BuiMemoryLayoutPersistence _fallback = BuiMemoryLayoutPersistence();

  @override
  Future<BuiLayoutDocument?> load({String? expectedVersion}) =>
      _fallback.load(expectedVersion: expectedVersion);

  @override
  Future<void> save(BuiLayoutDocument document) => _fallback.save(document);

  @override
  Future<void> clear() => _fallback.clear();
}
