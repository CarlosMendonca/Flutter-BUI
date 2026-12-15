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

import 'dart:io';

import 'package:path/path.dart' as p;

import '../icons/bui_icons_data.g.dart';
import 'bui_file_models.dart';
import 'bui_file_system_provider.dart';

BuiFileSystemProvider createPlatformLocalFileSystem({
  String? sandboxRoot,
  String? initialPath,
}) {
  return _IoLocalFileSystemProvider(
    sandboxRoot: sandboxRoot,
    initialPath: initialPath,
  );
}

Future<List<BuiFileEntry>> platformListDirectory(
  String dirPath, {
  String? sandboxRoot,
}) {
  return _IoLocalFileSystemProvider(
    sandboxRoot: sandboxRoot,
  ).listDirectory(dirPath);
}

class _IoLocalFileSystemProvider extends BuiFileSystemProvider {
  _IoLocalFileSystemProvider({String? sandboxRoot, String? initialPath})
    : _canonicalSandboxRoot = _sanitizeAndCanonicalizeRoot(sandboxRoot) {
    final fallbackRoot = _canonicalSandboxRoot ?? _safeCurrentDir();
    _initialDir = _resolveAllowedDirectory(initialPath) ?? fallbackRoot;
  }

  static const int _maxPathLength = 4096;

  final String? _canonicalSandboxRoot;
  late final String _initialDir;

  static bool _hasUnsafeChars(String input) {
    if (input.isEmpty || input.length > _maxPathLength) return true;
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code == 0 || code < 0x20) return true;
    }
    return false;
  }

  static bool _isValidSingleName(String name) {
    if (_hasUnsafeChars(name)) return false;
    if (name == '.' || name == '..') return false;
    if (name.contains('/') || name.contains(r'\')) return false;
    return p.basename(name) == name;
  }

  static String? _resolveRealPath(String rawPath) {
    if (_hasUnsafeChars(rawPath)) return null;
    var current = p.normalize(p.absolute(rawPath));
    final pending = <String>[];
    while (true) {
      try {
        final resolved = File(current).resolveSymbolicLinksSync();
        if (pending.isEmpty) return p.normalize(resolved);
        return p.normalize(p.joinAll(<String>[resolved, ...pending.reversed]));
      } on FileSystemException {
        // Only walk up to parent when the leaf genuinely does not exist.
        // Broken symlinks, symlink loops, and unreadable ancestors are rejected.
        try {
          if (FileSystemEntity.typeSync(current, followLinks: false) !=
              FileSystemEntityType.notFound) {
            return null;
          }
        } on FileSystemException {
          return null;
        }
        final parent = p.dirname(current);
        if (parent == current) return null;
        pending.add(p.basename(current));
        current = parent;
      }
    }
  }

  static String? _sanitizeAndCanonicalizeRoot(String? rawRoot) {
    if (rawRoot == null || rawRoot.trim().isEmpty) return null;
    if (_hasUnsafeChars(rawRoot)) return null;
    return _resolveRealPath(rawRoot) ?? p.normalize(p.absolute(rawRoot));
  }

  static String _safeCurrentDir() {
    try {
      final path = Directory.current.path;
      return _resolveRealPath(path) ?? p.normalize(p.absolute(path));
    } on Object {
      return p.separator;
    }
  }

  bool _isWithinSandbox(String canonicalCandidate) {
    final root = _canonicalSandboxRoot;
    if (root == null) return true;
    return p.equals(root, canonicalCandidate) ||
        p.isWithin(root, canonicalCandidate);
  }

  String? _canonicalizeAllowed(String rawPath) {
    if (_hasUnsafeChars(rawPath)) return null;
    try {
      final resolved = _resolveRealPath(rawPath);
      if (resolved == null) return null;
      return _isWithinSandbox(resolved) ? resolved : null;
    } on Object {
      return null;
    }
  }

  String? _resolveAllowedDirectory(String? rawDir) {
    if (rawDir == null) return null;
    final canonical = _canonicalizeAllowed(rawDir);
    if (canonical == null) return null;
    try {
      if (FileSystemEntity.isDirectorySync(canonical)) {
        return canonical;
      }
    } on FileSystemException {
      return null;
    }
    return null;
  }

  @override
  String get rootDirectory =>
      _canonicalSandboxRoot ?? p.rootPrefix(_initialDir);

  @override
  String get initialDirectory => _initialDir;

  @override
  String get pathSeparator => p.separator;

  @override
  String normalizePath(String rawPath) {
    if (_hasUnsafeChars(rawPath)) return _initialDir;
    final candidate = p.isAbsolute(rawPath)
        ? rawPath
        : p.join(_initialDir, rawPath);
    return _canonicalizeAllowed(candidate) ?? _initialDir;
  }

  @override
  String? parentDirectoryOf(String dirPath) {
    final clean = _canonicalizeAllowed(dirPath);
    if (clean == null) return null;
    if (_canonicalSandboxRoot != null &&
        p.equals(clean, _canonicalSandboxRoot)) {
      return null;
    }
    final parent = p.dirname(clean);
    if (parent == clean) return null;
    return _isWithinSandbox(parent) ? parent : null;
  }

  @override
  String joinPath(String dirPath, String name) {
    if (!_isValidSingleName(name)) {
      return normalizePath(dirPath);
    }
    final base = _canonicalizeAllowed(dirPath) ?? _initialDir;
    final joined = _canonicalizeAllowed(p.join(base, p.basename(name)));
    return joined ?? base;
  }

  @override
  Future<bool> directoryExists(String dirPath) async {
    final clean = _canonicalizeAllowed(dirPath);
    if (clean == null) return false;
    try {
      return await Directory(clean).exists();
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<bool> fileExists(String filePath) async {
    if (_hasUnsafeChars(filePath)) return false;
    final baseName = p.basename(filePath);
    if (!_isValidSingleName(baseName)) return false;
    final clean = _canonicalizeAllowed(filePath);
    if (clean == null) return false;
    try {
      return await File(clean).exists();
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<List<BuiFileEntry>> listDirectory(String dirPath) async {
    final clean = _canonicalizeAllowed(dirPath);
    if (clean == null) {
      throw const BuiFileSystemAccessException('Cannot open directory');
    }
    final entries = <BuiFileEntry>[];
    final parent = parentDirectoryOf(clean);
    if (parent != null) {
      entries.add(
        BuiFileEntry(name: '..', path: parent, kind: BuiFileEntryKind.parent),
      );
    }

    try {
      final dir = Directory(clean);
      if (!await dir.exists()) {
        throw const BuiFileSystemAccessException('Cannot open directory');
      }
      await for (final entity in dir.list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (name.isEmpty || _hasUnsafeChars(name)) continue;
        try {
          final isLink = entity is Link;
          var isDir = false;
          if (isLink) {
            final resolvedLink = _canonicalizeAllowed(entity.path);
            if (resolvedLink == null) {
              continue;
            }
            try {
              isDir = await Directory(resolvedLink).exists();
            } on FileSystemException {
              isDir = false;
            }
          }
          final stat = await entity.stat();
          if (!isLink) {
            isDir = stat.type == FileSystemEntityType.directory;
          }
          entries.add(
            BuiFileEntry(
              name: name,
              path: p.join(clean, name),
              kind: isDir ? BuiFileEntryKind.directory : BuiFileEntryKind.file,
              size: isDir ? 0 : stat.size,
              modified: stat.modified,
              isHidden: name.startsWith('.'),
              isLink: isLink,
            ),
          );
        } on FileSystemException {
          // Skip unreadable individual entries cleanly without leaking OS details.
        }
      }
    } on BuiFileSystemAccessException {
      rethrow;
    } on FileSystemException {
      throw const BuiFileSystemAccessException('Cannot open directory');
    }

    return entries;
  }

  @override
  Future<bool> createDirectory(String dirPath, String folderName) async {
    if (!_isValidSingleName(folderName)) return false;
    final cleanDir = _canonicalizeAllowed(dirPath);
    if (cleanDir == null) return false;
    final target = _canonicalizeAllowed(
      p.join(cleanDir, p.basename(folderName)),
    );
    if (target == null) return false;
    try {
      if (await FileSystemEntity.type(target, followLinks: false) !=
          FileSystemEntityType.notFound) {
        return false;
      }
      final dir = Directory(target);
      await dir.create();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<bool> renameEntry(
    String dirPath,
    String oldName,
    String newName,
  ) async {
    if (!_isValidSingleName(oldName) || !_isValidSingleName(newName)) {
      return false;
    }
    if (oldName == newName) return false;
    final cleanDir = _canonicalizeAllowed(dirPath);
    if (cleanDir == null) return false;
    final srcPath = _canonicalizeAllowed(p.join(cleanDir, p.basename(oldName)));
    final dstPath = _canonicalizeAllowed(p.join(cleanDir, p.basename(newName)));
    if (srcPath == null || dstPath == null) {
      return false;
    }
    try {
      if (await FileSystemEntity.type(dstPath, followLinks: false) !=
          FileSystemEntityType.notFound) {
        return false;
      }
      final srcType = await FileSystemEntity.type(srcPath, followLinks: false);
      if (srcType == FileSystemEntityType.directory) {
        await Directory(srcPath).rename(dstPath);
        return true;
      }
      if (srcType == FileSystemEntityType.file) {
        await File(srcPath).rename(dstPath);
        return true;
      }
      return false;
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<List<BuiFilePlace>> getVolumes() async {
    if (_canonicalSandboxRoot != null) {
      return <BuiFilePlace>[
        BuiFilePlace(
          label: p.basename(_canonicalSandboxRoot).isEmpty
              ? _canonicalSandboxRoot
              : p.basename(_canonicalSandboxRoot),
          path: _canonicalSandboxRoot,
          icon: BuiIcons.diskDrive,
        ),
      ];
    }
    if (Platform.isWindows) {
      final drives = <BuiFilePlace>[];
      for (var code = 0x43; code <= 0x5A; code++) {
        final letter = String.fromCharCode(code);
        final root = '$letter:\\';
        try {
          if (Directory(root).existsSync()) {
            drives.add(
              BuiFilePlace(
                label: '$letter:',
                path: root,
                icon: BuiIcons.diskDrive,
              ),
            );
          }
        } on FileSystemException {
          // Ignore unavailable drive letters.
        }
      }
      if (drives.isNotEmpty) return drives;
    }
    return const <BuiFilePlace>[
      BuiFilePlace(label: 'System Root', path: '/', icon: BuiIcons.diskDrive),
    ];
  }

  @override
  Future<List<BuiFilePlace>> getSystemPlaces() async {
    if (_canonicalSandboxRoot != null) {
      return const <BuiFilePlace>[];
    }
    final places = <BuiFilePlace>[];
    final env = Platform.environment;
    final rawHome = env['HOME'] ?? env['USERPROFILE'];
    if (rawHome != null && !_hasUnsafeChars(rawHome)) {
      final home = _resolveAllowedDirectory(rawHome);
      if (home != null) {
        places.add(
          BuiFilePlace(label: 'Home', path: home, icon: BuiIcons.home),
        );
        final candidates = <(String, BuiFilePlace Function(String))>[
          (
            'Desktop',
            (path) => BuiFilePlace(
              label: 'Desktop',
              path: path,
              icon: BuiIcons.desktop,
            ),
          ),
          (
            'Documents',
            (path) => BuiFilePlace(
              label: 'Documents',
              path: path,
              icon: BuiIcons.documents,
            ),
          ),
          (
            'Downloads',
            (path) => BuiFilePlace(
              label: 'Downloads',
              path: path,
              icon: BuiIcons.importIcon,
            ),
          ),
        ];
        for (final candidate in candidates) {
          final resolved = _resolveAllowedDirectory(p.join(home, candidate.$1));
          if (resolved != null) {
            places.add(candidate.$2(resolved));
          }
        }
      }
    }
    return places;
  }

  @override
  List<BuiFilePlace> get defaultBookmarks => <BuiFilePlace>[
    BuiFilePlace(
      label: p.basename(_initialDir).isEmpty
          ? _initialDir
          : p.basename(_initialDir),
      path: _initialDir,
      icon: BuiIcons.bookmarks,
    ),
  ];
}
