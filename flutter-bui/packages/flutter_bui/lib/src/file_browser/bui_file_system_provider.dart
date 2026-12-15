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

import 'package:path/path.dart' as p;

import '../icons/bui_icons_data.g.dart';
import 'bui_file_models.dart';
import 'bui_local_fs_stub.dart'
    if (dart.library.io) 'bui_local_fs_io.dart'
    as local_fs;

/// Sanitized, stack-trace-free exception raised when a directory cannot be read.
class BuiFileSystemAccessException implements Exception {
  const BuiFileSystemAccessException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstract filesystem backend for [BuiFileBrowser].
///
/// Defaults to [BuiMemoryFileSystemProvider] for zero-disk-exposure safety in
/// Web, sandboxed environments, and widget tests; opt into
/// [BuiLocalFileSystemProvider] for canonicalized local disk access.
abstract class BuiFileSystemProvider {
  const BuiFileSystemProvider();

  String get rootDirectory;
  String get initialDirectory;
  String get pathSeparator;

  String normalizePath(String rawPath);
  String? parentDirectoryOf(String dirPath);
  String joinPath(String dirPath, String name);

  Future<List<BuiFileEntry>> listDirectory(String dirPath);
  Future<bool> directoryExists(String dirPath);
  Future<bool> fileExists(String filePath);
  Future<bool> createDirectory(String dirPath, String folderName);
  Future<bool> renameEntry(String dirPath, String oldName, String newName);

  Future<List<BuiFilePlace>> getVolumes();
  Future<List<BuiFilePlace>> getSystemPlaces();
  List<BuiFilePlace> get defaultBookmarks;
}

/// Conditional `dart:io` filesystem provider canonicalizing all paths via
/// `package:path`, rejecting `\x00` null bytes, enforcing optional
/// [sandboxRoot] directory boundaries, and never invoking external processes.
class BuiLocalFileSystemProvider extends BuiFileSystemProvider {
  factory BuiLocalFileSystemProvider({
    String? sandboxRoot,
    String? initialPath,
  }) {
    return BuiLocalFileSystemProvider._(
      local_fs.createPlatformLocalFileSystem(
        sandboxRoot: sandboxRoot,
        initialPath: initialPath,
      ),
    );
  }

  const BuiLocalFileSystemProvider._(this._delegate);

  final BuiFileSystemProvider _delegate;

  @override
  String get rootDirectory => _delegate.rootDirectory;

  @override
  String get initialDirectory => _delegate.initialDirectory;

  @override
  String get pathSeparator => _delegate.pathSeparator;

  @override
  String normalizePath(String rawPath) => _delegate.normalizePath(rawPath);

  @override
  String? parentDirectoryOf(String dirPath) =>
      _delegate.parentDirectoryOf(dirPath);

  @override
  String joinPath(String dirPath, String name) =>
      _delegate.joinPath(dirPath, name);

  @override
  Future<List<BuiFileEntry>> listDirectory(String dirPath) =>
      _delegate.listDirectory(dirPath);

  @override
  Future<bool> directoryExists(String dirPath) =>
      _delegate.directoryExists(dirPath);

  @override
  Future<bool> fileExists(String filePath) => _delegate.fileExists(filePath);

  @override
  Future<bool> createDirectory(String dirPath, String folderName) =>
      _delegate.createDirectory(dirPath, folderName);

  @override
  Future<bool> renameEntry(String dirPath, String oldName, String newName) =>
      _delegate.renameEntry(dirPath, oldName, newName);

  @override
  Future<List<BuiFilePlace>> getVolumes() => _delegate.getVolumes();

  @override
  Future<List<BuiFilePlace>> getSystemPlaces() => _delegate.getSystemPlaces();

  @override
  List<BuiFilePlace> get defaultBookmarks => _delegate.defaultBookmarks;
}

class _MemoryNode {
  _MemoryNode.dir(this.modified) : isDir = true;
  _MemoryNode.file(this.size, this.modified) : isDir = false;

  final bool isDir;
  int size = 0;
  DateTime modified;
}

/// Safe, zero-disk-exposure in-memory Blender project filesystem pre-populated
/// with realistic `.blend`, `.gltf`, `.png`, `.exr`, `.mp4`, and `.py` assets.
class BuiMemoryFileSystemProvider extends BuiFileSystemProvider {
  BuiMemoryFileSystemProvider({
    String? initialDirectory,
    DateTime? referenceTime,
    bool seedDemoProject = true,
  }) : _now = referenceTime ?? DateTime(2026, 4, 15, 14, 30) {
    _nodes['/'] = _MemoryNode.dir(_now);
    if (seedDemoProject) {
      _seedBlenderProject();
    }
    final target = initialDirectory != null
        ? normalizePath(initialDirectory)
        : '/Projects/StudioShort';
    if (_nodes[target]?.isDir ?? false) {
      _initialDir = target;
    } else {
      _ensureDir(target);
      _initialDir = target;
    }
  }

  static final p.Context _posix = p.posix;

  final DateTime _now;
  final Map<String, _MemoryNode> _nodes = <String, _MemoryNode>{};
  late final String _initialDir;

  static bool _hasUnsafeChars(String s) {
    if (s.isEmpty || s.length > 4096) return true;
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c == 0 || c < 0x20) return true;
    }
    return false;
  }

  static bool _isValidName(String name) {
    if (_hasUnsafeChars(name)) return false;
    if (name == '.' || name == '..') return false;
    if (name.contains('/') || name.contains(r'\')) return false;
    return _posix.basename(name) == name;
  }

  void _ensureDir(String rawPath, [DateTime? mtime]) {
    final clean = normalizePath(rawPath);
    final segments = _posix.split(clean);
    var cur = '/';
    _nodes.putIfAbsent('/', () => _MemoryNode.dir(mtime ?? _now));
    for (final seg in segments) {
      if (seg == '/' || seg.isEmpty) continue;
      cur = _posix.join(cur, seg);
      _nodes.putIfAbsent(cur, () => _MemoryNode.dir(mtime ?? _now));
    }
  }

  /// Adds or updates a virtual file inside the in-memory filesystem.
  void putFile(String filePath, {int size = 1024, DateTime? modified}) {
    if (_hasUnsafeChars(filePath)) return;
    final clean = normalizePath(filePath);
    if (clean == '/') return;
    _ensureDir(_posix.dirname(clean), modified);
    _nodes[clean] = _MemoryNode.file(size, modified ?? _now);
  }

  /// Adds a virtual directory inside the in-memory filesystem.
  void putDirectory(String dirPath, {DateTime? modified}) {
    if (_hasUnsafeChars(dirPath)) return;
    _ensureDir(dirPath, modified);
  }

  void _seedBlenderProject() {
    final today = _now;
    final yesterday = _now.subtract(const Duration(days: 1, hours: 2));
    final lastWeek = _now.subtract(const Duration(days: 6, hours: 4));

    _ensureDir('/Projects/StudioShort/Assets', today);
    _ensureDir('/Projects/StudioShort/Renders', today);
    _ensureDir('/Projects/StudioShort/Textures', yesterday);
    _ensureDir('/Projects/StudioShort/Scripts', lastWeek);
    _ensureDir('/Projects/Archive', lastWeek);
    _ensureDir('/Home/Desktop', today);
    _ensureDir('/Home/Documents', yesterday);
    _ensureDir('/Home/Downloads', today);

    // Root StudioShort files
    putFile(
      '/Projects/StudioShort/studio_lighting_main.blend',
      size: 18450000,
      modified: today,
    );
    putFile(
      '/Projects/StudioShort/scene_layout_v12.blend',
      size: 42810000,
      modified: today.subtract(const Duration(hours: 1, minutes: 15)),
    );
    putFile(
      '/Projects/StudioShort/scene_layout_v12.blend1',
      size: 42790000,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/storyboard_notes.md',
      size: 14200,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/audio_scratch_mix.wav',
      size: 8240000,
      modified: lastWeek,
    );
    putFile(
      '/Projects/StudioShort/.blender_project',
      size: 640,
      modified: lastWeek,
    );

    // Assets/
    putFile(
      '/Projects/StudioShort/Assets/character_rig_v04.blend',
      size: 64200000,
      modified: today,
    );
    putFile(
      '/Projects/StudioShort/Assets/prop_crate_modular.gltf',
      size: 4120000,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/Assets/environment_courtyard.fbx',
      size: 29800000,
      modified: lastWeek,
    );
    putFile(
      '/Projects/StudioShort/Assets/hero_suzanne_subd.obj',
      size: 3150000,
      modified: lastWeek,
    );
    putFile(
      '/Projects/StudioShort/Assets/.asset_catalog.json',
      size: 2480,
      modified: yesterday,
    );

    // Renders/
    putFile(
      '/Projects/StudioShort/Renders/shot_010_beauty.exr',
      size: 96400000,
      modified: today,
    );
    putFile(
      '/Projects/StudioShort/Renders/shot_010_preview.png',
      size: 5420000,
      modified: today,
    );
    putFile(
      '/Projects/StudioShort/Renders/turntable_cycles_1080p.mp4',
      size: 24600000,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/Renders/compositor_cryptomatte.exr',
      size: 112000000,
      modified: yesterday,
    );

    // Textures/
    putFile(
      '/Projects/StudioShort/Textures/albedo_painted_4k.png',
      size: 19200000,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/Textures/roughness_4k.png',
      size: 9800000,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/Textures/normal_opengl_4k.exr',
      size: 38400000,
      modified: lastWeek,
    );
    putFile(
      '/Projects/StudioShort/Textures/studio_softbox_2k.hdr',
      size: 16500000,
      modified: lastWeek,
    );

    // Scripts/
    putFile(
      '/Projects/StudioShort/Scripts/batch_cycles_render.py',
      size: 6840,
      modified: today,
    );
    putFile(
      '/Projects/StudioShort/Scripts/rig_picker_panel.py',
      size: 12450,
      modified: yesterday,
    );
    putFile(
      '/Projects/StudioShort/Scripts/export_gltf_pipeline.py',
      size: 9120,
      modified: lastWeek,
    );

    // Archive/ & Home/
    putFile(
      '/Projects/Archive/lookdev_ball_v01.blend',
      size: 11300000,
      modified: lastWeek,
    );
    putFile(
      '/Home/Documents/production_schedule.csv',
      size: 4820,
      modified: yesterday,
    );
  }

  @override
  String get rootDirectory => '/';

  @override
  String get initialDirectory => _initialDir;

  @override
  String get pathSeparator => '/';

  @override
  String normalizePath(String rawPath) {
    if (_hasUnsafeChars(rawPath)) return _initialDir;
    final forward = rawPath.replaceAll(r'\', '/').trim();
    if (forward.isEmpty) return _initialDir;
    final abs = forward.startsWith('/')
        ? forward
        : _posix.join(_initialDir, forward);
    final normalized = _posix.normalize(abs);
    if (!normalized.startsWith('/')) return '/';
    if (normalized.length > 1 && normalized.endsWith('/')) {
      return normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  @override
  String? parentDirectoryOf(String dirPath) {
    final clean = normalizePath(dirPath);
    if (clean == '/') return null;
    final parent = _posix.dirname(clean);
    return parent == clean ? null : parent;
  }

  @override
  String joinPath(String dirPath, String name) {
    if (!_isValidName(name)) return normalizePath(dirPath);
    final cleanDir = normalizePath(dirPath);
    return _posix.normalize(_posix.join(cleanDir, _posix.basename(name)));
  }

  @override
  Future<bool> directoryExists(String dirPath) async {
    if (_hasUnsafeChars(dirPath)) return false;
    final clean = normalizePath(dirPath);
    final node = _nodes[clean];
    return node != null && node.isDir;
  }

  @override
  Future<bool> fileExists(String filePath) async {
    if (_hasUnsafeChars(filePath)) return false;
    final clean = normalizePath(filePath);
    final node = _nodes[clean];
    return node != null && !node.isDir;
  }

  @override
  Future<List<BuiFileEntry>> listDirectory(String dirPath) async {
    if (_hasUnsafeChars(dirPath)) {
      throw const BuiFileSystemAccessException('Cannot open directory');
    }
    final clean = normalizePath(dirPath);
    final dirNode = _nodes[clean];
    if (dirNode == null || !dirNode.isDir) {
      throw const BuiFileSystemAccessException('Cannot open directory');
    }

    final result = <BuiFileEntry>[];
    final parent = parentDirectoryOf(clean);
    if (parent != null) {
      result.add(
        BuiFileEntry(name: '..', path: parent, kind: BuiFileEntryKind.parent),
      );
    }

    final prefix = clean == '/' ? '/' : '$clean/';
    for (final mapEntry in _nodes.entries) {
      final path = mapEntry.key;
      if (path == clean || !path.startsWith(prefix)) continue;
      final rest = path.substring(prefix.length);
      if (rest.isEmpty || rest.contains('/')) continue;
      final node = mapEntry.value;
      result.add(
        BuiFileEntry(
          name: rest,
          path: path,
          kind: node.isDir ? BuiFileEntryKind.directory : BuiFileEntryKind.file,
          size: node.size,
          modified: node.modified,
          isHidden: rest.startsWith('.'),
        ),
      );
    }
    return result;
  }

  @override
  Future<bool> createDirectory(String dirPath, String folderName) async {
    if (!_isValidName(folderName)) return false;
    final cleanDir = normalizePath(dirPath);
    final parentNode = _nodes[cleanDir];
    if (parentNode == null || !parentNode.isDir) return false;
    final target = joinPath(cleanDir, folderName);
    if (_nodes.containsKey(target)) return false;
    _nodes[target] = _MemoryNode.dir(DateTime.now());
    return true;
  }

  @override
  Future<bool> renameEntry(
    String dirPath,
    String oldName,
    String newName,
  ) async {
    if (!_isValidName(oldName) || !_isValidName(newName)) return false;
    if (oldName == newName) return false;
    final cleanDir = normalizePath(dirPath);
    final src = joinPath(cleanDir, oldName);
    final dst = joinPath(cleanDir, newName);
    final existing = _nodes[src];
    if (existing == null || _nodes.containsKey(dst)) return false;

    if (existing.isDir) {
      final srcPrefix = '$src/';
      final toMove = <String>[
        for (final k in _nodes.keys)
          if (k == src || k.startsWith(srcPrefix)) k,
      ];
      for (final oldKey in toMove) {
        final movedNode = _nodes.remove(oldKey)!;
        final nextKey = oldKey == src
            ? dst
            : '$dst/${oldKey.substring(srcPrefix.length)}';
        _nodes[nextKey] = movedNode;
      }
    } else {
      _nodes.remove(src);
      _nodes[dst] = existing;
    }
    return true;
  }

  @override
  Future<List<BuiFilePlace>> getVolumes() async => const <BuiFilePlace>[
    BuiFilePlace(label: 'System /', path: '/', icon: BuiIcons.diskDrive),
    BuiFilePlace(
      label: 'Studio NAS',
      path: '/Projects',
      icon: BuiIcons.networkDrive,
    ),
  ];

  @override
  Future<List<BuiFilePlace>> getSystemPlaces() async => const <BuiFilePlace>[
    BuiFilePlace(label: 'Home', path: '/Home', icon: BuiIcons.home),
    BuiFilePlace(
      label: 'Desktop',
      path: '/Home/Desktop',
      icon: BuiIcons.desktop,
    ),
    BuiFilePlace(
      label: 'Documents',
      path: '/Home/Documents',
      icon: BuiIcons.documents,
    ),
    BuiFilePlace(
      label: 'Downloads',
      path: '/Home/Downloads',
      icon: BuiIcons.importIcon,
    ),
  ];

  @override
  List<BuiFilePlace> get defaultBookmarks => const <BuiFilePlace>[
    BuiFilePlace(
      label: 'StudioShort',
      path: '/Projects/StudioShort',
      icon: BuiIcons.bookmarks,
    ),
    BuiFilePlace(
      label: 'Assets',
      path: '/Projects/StudioShort/Assets',
      icon: BuiIcons.assetManager,
    ),
    BuiFilePlace(
      label: 'Renders',
      path: '/Projects/StudioShort/Renders',
      icon: BuiIcons.renderResult,
    ),
  ];
}
