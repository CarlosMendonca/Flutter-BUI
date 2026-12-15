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

import 'bui_layout_types.dart';

/// Pluggable persistence backend for [BuiLayoutDocument] state.
abstract interface class BuiLayoutPersistence {
  /// Loads the persisted document, returning `null` if none exists or if
  /// schema/version checks fail.
  Future<BuiLayoutDocument?> load({String? expectedVersion});

  /// Persists [document].
  Future<void> save(BuiLayoutDocument document);

  /// Clears any persisted document.
  Future<void> clear();
}

/// In-memory [BuiLayoutPersistence] implementation suitable for tests, web
/// demos, and ephemeral sessions.
class BuiMemoryLayoutPersistence implements BuiLayoutPersistence {
  BuiMemoryLayoutPersistence({String? initialJson}) : _json = initialJson;

  String? _json;

  /// Raw JSON string currently stored in memory, or `null` if empty.
  String? get rawJson => _json;

  @override
  Future<BuiLayoutDocument?> load({String? expectedVersion}) async {
    final source = _json;
    if (source == null || source.isEmpty) {
      return null;
    }
    try {
      final doc = BuiLayoutDocument.fromJsonString(source);
      if (doc.schema != BuiLayoutDocument.currentSchema) {
        return null;
      }
      if (expectedVersion != null && doc.version != expectedVersion) {
        return null;
      }
      return doc;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(BuiLayoutDocument document) async {
    _json = document.toJsonString();
  }

  @override
  Future<void> clear() async {
    _json = null;
  }
}
