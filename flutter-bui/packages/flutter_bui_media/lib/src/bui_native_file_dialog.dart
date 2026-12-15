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

import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Typed file-filter group for [BuiNativeFileDialog] wrapping `XTypeGroup` from
/// `package:file_selector`.
@immutable
class BuiFileTypeGroup {
  /// Creates an immutable file-filter group with a human-readable [label] and
  /// optional [extensions], [mimeTypes], and Apple [uniformTypeIdentifiers].
  const BuiFileTypeGroup({
    required this.label,
    this.extensions = const <String>[],
    this.mimeTypes = const <String>[],
    this.uniformTypeIdentifiers = const <String>[],
  });

  /// Preset for `.blend` & `.blend1` project files.
  static const BuiFileTypeGroup blenderFiles = BuiFileTypeGroup(
    label: 'Blender Files',
    extensions: <String>['blend', 'blend1'],
  );

  /// Preset for 3D interchange formats (`.gltf`, `.glb`, `.fbx`, `.obj`, `.usd`, `.abc`).
  static const BuiFileTypeGroup threeDAssets = BuiFileTypeGroup(
    label: '3D Assets',
    extensions: <String>[
      'gltf',
      'glb',
      'fbx',
      'obj',
      'usd',
      'usda',
      'usdc',
      'abc',
      'stl',
      'ply',
    ],
  );

  /// Preset for studio raster & HDR image formats.
  static const BuiFileTypeGroup images = BuiFileTypeGroup(
    label: 'Images',
    extensions: <String>[
      'png',
      'jpg',
      'jpeg',
      'exr',
      'hdr',
      'webp',
      'tif',
      'tiff',
      'tga',
      'bmp',
    ],
  );

  /// Preset for video & container formats.
  static const BuiFileTypeGroup videos = BuiFileTypeGroup(
    label: 'Video Files',
    extensions: <String>['mp4', 'mov', 'mkv', 'webm', 'avi', 'mxf'],
  );

  /// Preset for Python automation scripts (`.py`).
  static const BuiFileTypeGroup pythonScripts = BuiFileTypeGroup(
    label: 'Python Scripts',
    extensions: <String>['py'],
  );

  /// Human-readable filter label displayed in the native OS file picker.
  final String label;

  /// Extensions with or without leading dots (e.g. `'blend'` or `'.blend'`).
  final List<String> extensions;

  /// Optional MIME types used by Web, Android, and Linux portals (e.g.
  /// `'video/mp4'`).
  final List<String> mimeTypes;

  /// Optional Apple Uniform Type Identifiers used on macOS and iOS (e.g.
  /// `'public.movie'`).
  final List<String> uniformTypeIdentifiers;

  /// Converts this filter specification to a `package:file_selector`
  /// [fs.XTypeGroup], trimming whitespace, stripping leading `.` prefixes from
  /// [extensions], dropping blank entries, and mapping empty lists to `null`.
  fs.XTypeGroup toXTypeGroup() {
    final normalizedExts = <String>[
      for (final raw in extensions)
        if (raw.trim().isNotEmpty)
          raw.trim().startsWith('.') ? raw.trim().substring(1) : raw.trim(),
    ];
    return fs.XTypeGroup(
      label: label,
      extensions: normalizedExts.isEmpty ? null : normalizedExts,
      mimeTypes: mimeTypes.isEmpty ? null : mimeTypes,
      uniformTypeIdentifiers: uniformTypeIdentifiers.isEmpty
          ? null
          : uniformTypeIdentifiers,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BuiFileTypeGroup &&
        other.label == label &&
        listEquals(other.extensions, extensions) &&
        listEquals(other.mimeTypes, mimeTypes) &&
        listEquals(other.uniformTypeIdentifiers, uniformTypeIdentifiers);
  }

  @override
  int get hashCode => Object.hash(
    label,
    Object.hashAll(extensions),
    Object.hashAll(mimeTypes),
    Object.hashAll(uniformTypeIdentifiers),
  );

  @override
  String toString() =>
      'BuiFileTypeGroup(label: $label, extensions: $extensions, '
      'mimeTypes: $mimeTypes, '
      'uniformTypeIdentifiers: $uniformTypeIdentifiers)';
}

/// One-line OS-native file & directory dialog wrapper backed by
/// `package:file_selector`.
abstract final class BuiNativeFileDialog {
  static String? _sanitizeOptionalArg(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.contains('\x00')) return null;
    return trimmed;
  }

  static String? _sanitizeReturnedPath(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty || rawPath.contains('\x00')) {
      return null;
    }
    return rawPath;
  }

  static List<fs.XTypeGroup> _mapGroups(List<BuiFileTypeGroup> groups) =>
      <fs.XTypeGroup>[for (final g in groups) g.toXTypeGroup()];

  /// Opens the OS-native single-file picker and returns the chosen path (or
  /// `null` if cancelled).
  static Future<String?> openFile({
    List<BuiFileTypeGroup> typeGroups = const <BuiFileTypeGroup>[],
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    try {
      final file = await fs.openFile(
        acceptedTypeGroups: _mapGroups(typeGroups),
        initialDirectory: _sanitizeOptionalArg(initialDirectory),
        confirmButtonText: _sanitizeOptionalArg(confirmButtonText),
      );
      return _sanitizeReturnedPath(file?.path);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnimplementedError {
      return null;
    } on UnsupportedError {
      return null;
    }
  }

  /// Opens the OS-native multi-file picker and returns the chosen paths (empty
  /// if cancelled).
  static Future<List<String>> openFiles({
    List<BuiFileTypeGroup> typeGroups = const <BuiFileTypeGroup>[],
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    try {
      final files = await fs.openFiles(
        acceptedTypeGroups: _mapGroups(typeGroups),
        initialDirectory: _sanitizeOptionalArg(initialDirectory),
        confirmButtonText: _sanitizeOptionalArg(confirmButtonText),
      );
      return <String>[
        for (final f in files)
          if (_sanitizeReturnedPath(f.path) != null) f.path,
      ];
    } on MissingPluginException {
      return const <String>[];
    } on PlatformException {
      return const <String>[];
    } on UnimplementedError {
      return const <String>[];
    } on UnsupportedError {
      return const <String>[];
    }
  }

  /// Opens the OS-native save-file dialog and returns the destination path (or
  /// `null` if cancelled).
  static Future<String?> saveFile({
    List<BuiFileTypeGroup> typeGroups = const <BuiFileTypeGroup>[],
    String? initialDirectory,
    String? suggestedName,
    String? confirmButtonText,
    bool? canCreateDirectories,
  }) async {
    try {
      final location = await fs.getSaveLocation(
        acceptedTypeGroups: _mapGroups(typeGroups),
        initialDirectory: _sanitizeOptionalArg(initialDirectory),
        suggestedName: _sanitizeOptionalArg(suggestedName),
        confirmButtonText: _sanitizeOptionalArg(confirmButtonText),
        canCreateDirectories: canCreateDirectories,
      );
      return _sanitizeReturnedPath(location?.path);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnimplementedError {
      return null;
    } on UnsupportedError {
      return null;
    }
  }

  /// Opens the OS-native directory picker and returns the chosen directory path
  /// (or `null` if cancelled).
  static Future<String?> selectDirectory({
    String? initialDirectory,
    String? confirmButtonText,
    bool? canCreateDirectories,
  }) async {
    try {
      final dir = await fs.getDirectoryPath(
        initialDirectory: _sanitizeOptionalArg(initialDirectory),
        confirmButtonText: _sanitizeOptionalArg(confirmButtonText),
        canCreateDirectories: canCreateDirectories,
      );
      return _sanitizeReturnedPath(dir);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnimplementedError {
      return null;
    } on UnsupportedError {
      return null;
    }
  }
}
