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

import 'dart:ui' show Color;

import 'package:meta/meta.dart';

import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../theme/bui_theme_data.dart';

/// Operation mode of [BuiFileBrowser] and [BuiFileDialog] (`FBMode` in `kit_filebrowser_intern.h`).
enum BuiFileDialogMode {
  /// Select a single existing file (`FB_MODE_OPEN`, `multiple = false`).
  openFile,

  /// Select one or more existing files (`FB_MODE_OPEN`, `multiple = true`).
  openFiles,

  /// Choose a destination file path, prompting overwrite confirmation when existing (`FB_MODE_SAVE`).
  saveFile,

  /// Choose a directory path (`FB_MODE_DIRECTORY`).
  selectDirectory,
}

/// Display layout mode of [BuiFileBrowser] (`FILE_VERTICALDISPLAY`,
/// `FILE_HORIZONTALDISPLAY`, `FILE_IMGDISPLAY` in Blender `filesel.cc`).
enum BuiFileViewMode {
  /// Detailed vertical list with clickable `Name`, `Date Modified`, and `Size` columns.
  verticalList,

  /// Compact multi-column horizontal flow (`SHORTDISPLAY`).
  horizontalColumns,

  /// Responsive icon/preview cards with file-type badges (`IMGDISPLAY`).
  thumbnails,
}

/// Sort column in [BuiFileBrowser] (`FBSort` in `kit_filebrowser_intern.h`).
enum BuiFileSortColumn { name, modified, size }

/// Entry kind in a [BuiFileBrowser] listing (`FBKind` in `kit_filebrowser_intern.h`).
enum BuiFileEntryKind { file, directory, parent }

/// Sidebar bookmark/volume/system location (`FBPlace` in `kit_fsmenu.c`).
@immutable
class BuiFilePlace {
  const BuiFilePlace({
    required this.label,
    required this.path,
    required this.icon,
  });

  final String label;
  final String path;
  final BuiIconData icon;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiFilePlace &&
          other.label == label &&
          other.path == path &&
          other.icon == icon);

  @override
  int get hashCode => Object.hash(label, path, icon);
}

/// Glob filter preset for [BuiFileBrowser] (`FBFilter` in `kit_filelist.c`).
@immutable
class BuiFileFilterGroup {
  const BuiFileFilterGroup({required this.label, required this.patterns});

  final String label;

  /// Case-insensitive glob or extension patterns (e.g. `['*.blend', '*.gltf']` or `['.png']`).
  final List<String> patterns;

  bool matches(String fileName) {
    if (patterns.isEmpty) return true;
    for (final raw in patterns) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || trimmed == '*' || trimmed == '*.*') return true;
      final pat = trimmed.startsWith('.') ? '*$trimmed' : trimmed;
      if (BuiFileEntry.globMatch(pat, fileName)) {
        return true;
      }
    }
    return false;
  }
}

/// Immutable directory entry in [BuiFileBrowser] (`FBEntry` in `kit_filelist.c`).
@immutable
class BuiFileEntry {
  const BuiFileEntry({
    required this.name,
    required this.path,
    required this.kind,
    this.size = 0,
    this.modified,
    this.isHidden = false,
    this.isLink = false,
  });

  final String name;
  final String path;
  final BuiFileEntryKind kind;
  final int size;
  final DateTime? modified;
  final bool isHidden;
  final bool isLink;

  bool get isDirectory =>
      kind == BuiFileEntryKind.directory || kind == BuiFileEntryKind.parent;

  /// Lowercase dot-prefixed file extension (e.g. `'.blend'`, `'.png'`), or `''`.
  String get extension {
    if (kind != BuiFileEntryKind.file) return '';
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot).toLowerCase();
  }

  static const Set<String> _scriptExts = <String>{'.py'};
  static const Set<String> _textExts = <String>{
    '.txt',
    '.glsl',
    '.osl',
    '.data',
    '.ini',
    '.toml',
    '.md',
    '.json',
    '.c',
    '.h',
    '.cc',
    '.hh',
    '.cpp',
    '.rs',
    '.dart',
    '.js',
    '.ts',
    '.css',
    '.html',
    '.xml',
    '.yaml',
    '.yml',
    '.csv',
    '.log',
    '.cfg',
  };
  static const Set<String> _fontExts = <String>{
    '.ttf',
    '.pfb',
    '.otf',
    '.woff',
    '.woff2',
  };
  static const Set<String> _archiveExts = <String>{
    '.zip',
    '.tar',
    '.gz',
    '.xz',
    '.bz2',
    '.7z',
    '.zst',
  };
  static const Set<String> _threeDExts = <String>{
    '.abc',
    '.usd',
    '.usda',
    '.usdc',
    '.usdz',
    '.obj',
    '.mtl',
    '.3ds',
    '.fbx',
    '.glb',
    '.gltf',
    '.svg',
    '.pdf',
    '.ply',
    '.stl',
  };
  static const Set<String> _imageExts = <String>{
    '.png',
    '.tga',
    '.bmp',
    '.jpg',
    '.jpeg',
    '.sgi',
    '.rgb',
    '.rgba',
    '.tif',
    '.tiff',
    '.tx',
    '.jp2',
    '.j2c',
    '.hdr',
    '.dds',
    '.dpx',
    '.cin',
    '.exr',
    '.psd',
    '.webp',
    '.avif',
    '.gif',
  };
  static const Set<String> _movieExts = <String>{
    '.avi',
    '.flc',
    '.mov',
    '.movie',
    '.mp4',
    '.m4v',
    '.m2v',
    '.m2t',
    '.m2ts',
    '.mts',
    '.wmv',
    '.ogv',
    '.ogg',
    '.r3d',
    '.dv',
    '.mpeg',
    '.mpg',
    '.mkv',
    '.flv',
    '.mxf',
    '.webm',
  };
  static const Set<String> _audioExts = <String>{
    '.wav',
    '.mp2',
    '.mp3',
    '.ac3',
    '.aac',
    '.flac',
    '.wma',
    '.eac3',
    '.aif',
    '.aiff',
    '.m4a',
    '.mka',
    '.opus',
  };

  /// Exact port of `ED_file_extension_icon` (`kit_filelist.c`).
  BuiIconData get icon {
    switch (kind) {
      case BuiFileEntryKind.parent:
        return BuiIcons.fileParent;
      case BuiFileEntryKind.directory:
        return isLink ? BuiIcons.folderRedirect : BuiIcons.fileFolder;
      case BuiFileEntryKind.file:
        final ext = extension;
        if (ext.isEmpty) return BuiIcons.fileBlank;
        if (ext == '.blend') return BuiIcons.fileBlend;
        if (ext.startsWith('.blend') && ext.length > 6) {
          final tail = ext.codeUnitAt(6);
          if (tail >= 0x30 && tail <= 0x39) return BuiIcons.fileBackup;
        }
        if (_scriptExts.contains(ext)) return BuiIcons.fileScript;
        if (_textExts.contains(ext)) return BuiIcons.fileText;
        if (_fontExts.contains(ext)) return BuiIcons.fileFont;
        if (ext == '.vdb') return BuiIcons.fileVolume;
        if (_archiveExts.contains(ext)) return BuiIcons.fileArchive;
        if (_threeDExts.contains(ext)) return BuiIcons.file3d;
        if (_imageExts.contains(ext)) return BuiIcons.fileImage;
        if (_movieExts.contains(ext)) return BuiIcons.fileMovie;
        if (_audioExts.contains(ext)) return BuiIcons.fileSound;
        return BuiIcons.fileBlank;
    }
  }

  /// Large icon variant used by [BuiFileViewMode.thumbnails].
  BuiIconData get largeIcon {
    switch (kind) {
      case BuiFileEntryKind.parent:
        return BuiIcons.fileParentLarge;
      case BuiFileEntryKind.directory:
        return BuiIcons.fileFolderLarge;
      case BuiFileEntryKind.file:
        final base = icon;
        return base == BuiIcons.fileBlank ? BuiIcons.fileLarge : base;
    }
  }

  /// Short uppercase badge text displayed on thumbnail cards.
  String get badgeLabel {
    switch (kind) {
      case BuiFileEntryKind.parent:
        return 'UP';
      case BuiFileEntryKind.directory:
        return 'DIR';
      case BuiFileEntryKind.file:
        final ext = extension;
        if (ext.isEmpty) return 'FILE';
        final raw = ext.substring(1).toUpperCase();
        return raw.length > 5 ? raw.substring(0, 5) : raw;
    }
  }

  /// Semantic accent color for thumbnail file-type badges.
  Color badgeColor(BuiThemeData theme) {
    switch (kind) {
      case BuiFileEntryKind.parent:
        return theme.fileText.withValues(alpha: 0.45);
      case BuiFileEntryKind.directory:
        return const Color(0xFFC7953B);
      case BuiFileEntryKind.file:
        final ext = extension;
        if (ext == '.blend') return const Color(0xFFE67E22);
        if (ext.startsWith('.blend')) return const Color(0xFF9E6B3B);
        if (_imageExts.contains(ext)) return const Color(0xFF2EA074);
        if (_movieExts.contains(ext)) return const Color(0xFF8E5CC9);
        if (_scriptExts.contains(ext)) return const Color(0xFF3D82C4);
        if (_threeDExts.contains(ext)) return const Color(0xFF2FA3B5);
        if (_audioExts.contains(ext)) return const Color(0xFFD16B86);
        return theme.fileText.withValues(alpha: 0.45);
    }
  }

  bool get isImageFile => _imageExts.contains(extension);
  bool get isMovieFile => _movieExts.contains(extension);
  bool get isBlendFile => extension == '.blend';
  bool get isScriptFile => _scriptExts.contains(extension);

  /// Formats byte counts matching Blender's `BLI_str_format_byte_unit` (base 10).
  String formatSize() {
    if (kind != BuiFileEntryKind.file) return '';
    if (size < 1000) return '$size B';
    if (size < 1000 * 1000) {
      final kb = size / 1000.0;
      return kb >= 100 ? '${kb.round()} KB' : '${kb.toStringAsFixed(1)} KB';
    }
    if (size < 1000 * 1000 * 1000) {
      final mb = size / (1000.0 * 1000.0);
      return mb >= 100 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
    }
    final gb = size / (1000.0 * 1000.0 * 1000.0);
    return '${gb.toStringAsFixed(2)} GB';
  }

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats modification time matching `format_datetime` in `kit_filelist.c`.
  String formatModified({DateTime? now}) {
    if (kind == BuiFileEntryKind.parent || modified == null) return '';
    final dt = modified!.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final entryDay = DateTime(dt.year, dt.month, dt.day);
    if (entryDay == todayStart) {
      return 'Today $hh:$mm';
    }
    if (entryDay == yesterdayStart) {
      return 'Yesterday $hh:$mm';
    }
    final dd = dt.day.toString().padLeft(2, '0');
    final mon = _months[(dt.month - 1).clamp(0, 11)];
    return '$dd $mon ${dt.year} $hh:$mm';
  }

  /// Natural case-insensitive comparator matching Blender's `BLI_strcasecmp_natural`.
  static int compareNatural(String a, String b) {
    var ia = 0;
    var ib = 0;
    final na = a.length;
    final nb = b.length;

    bool isDigit(int c) => c >= 0x30 && c <= 0x39;
    int fold(int c) => (c >= 0x41 && c <= 0x5A) ? (c + 32) : c;

    while (ia < na && ib < nb) {
      final ca = a.codeUnitAt(ia);
      final cb = b.codeUnitAt(ib);
      if (isDigit(ca) && isDigit(cb)) {
        var za = ia;
        while (za < na && a.codeUnitAt(za) == 0x30) {
          za++;
        }
        var zb = ib;
        while (zb < nb && b.codeUnitAt(zb) == 0x30) {
          zb++;
        }
        var ea = za;
        while (ea < na && isDigit(a.codeUnitAt(ea))) {
          ea++;
        }
        var eb = zb;
        while (eb < nb && isDigit(b.codeUnitAt(eb))) {
          eb++;
        }
        final digitsA = ea - za;
        final digitsB = eb - zb;
        if (digitsA != digitsB) {
          return digitsA.compareTo(digitsB);
        }
        for (var k = 0; k < digitsA; k++) {
          final da = a.codeUnitAt(za + k);
          final db = b.codeUnitAt(zb + k);
          if (da != db) return da.compareTo(db);
        }
        final spanA = ea - ia;
        final spanB = eb - ib;
        if (spanA != spanB) {
          return spanB.compareTo(spanA);
        }
        ia = ea;
        ib = eb;
        continue;
      }
      final fa = fold(ca);
      final fb = fold(cb);
      if (fa != fb) return fa.compareTo(fb);
      ia++;
      ib++;
    }
    if (na != nb) return na.compareTo(nb);
    return a.compareTo(b);
  }

  /// Portable case-insensitive `fnmatch` glob matcher (`*`, `?`, `[abc]`, `[!a-z]`)
  /// ported from `kit_filelist.c`.
  static bool globMatch(String pattern, String text) {
    int fold(int c) => (c >= 0x41 && c <= 0x5A) ? (c + 32) : c;

    var pIdx = 0;
    var sIdx = 0;
    var starIdx = -1;
    var retryIdx = 0;
    final pLen = pattern.length;
    final sLen = text.length;

    while (sIdx < sLen) {
      final cs = fold(text.codeUnitAt(sIdx));
      if (pIdx < pLen && pattern.codeUnitAt(pIdx) == 0x2A) {
        // '*'
        starIdx = pIdx++;
        retryIdx = sIdx;
      } else if (pIdx < pLen &&
          (pattern.codeUnitAt(pIdx) == 0x3F ||
              fold(pattern.codeUnitAt(pIdx)) == cs) &&
          pattern.codeUnitAt(pIdx) != 0x5B) {
        pIdx++;
        sIdx++;
      } else if (pIdx < pLen && pattern.codeUnitAt(pIdx) == 0x5B) {
        // '[...]' character class
        var q = pIdx + 1;
        final negate =
            q < pLen &&
            (pattern.codeUnitAt(q) == 0x21 || pattern.codeUnitAt(q) == 0x5E);
        if (negate) q++;
        final first = q;
        var matched = false;
        while (q < pLen && (pattern.codeUnitAt(q) != 0x5D || q == first)) {
          final lo = fold(pattern.codeUnitAt(q));
          var hi = lo;
          if (q + 2 < pLen &&
              pattern.codeUnitAt(q + 1) == 0x2D &&
              pattern.codeUnitAt(q + 2) != 0x5D) {
            hi = fold(pattern.codeUnitAt(q + 2));
            q += 2;
          }
          if (lo <= cs && cs <= hi) matched = true;
          q++;
        }
        if (q < pLen && pattern.codeUnitAt(q) == 0x5D) {
          if (matched != negate) {
            pIdx = q + 1;
            sIdx++;
            continue;
          }
        } else if (cs == 0x5B) {
          pIdx++;
          sIdx++;
          continue;
        }
        if (starIdx >= 0) {
          pIdx = starIdx + 1;
          sIdx = ++retryIdx;
        } else {
          return false;
        }
      } else if (starIdx >= 0) {
        pIdx = starIdx + 1;
        sIdx = ++retryIdx;
      } else {
        return false;
      }
    }

    while (pIdx < pLen && pattern.codeUnitAt(pIdx) == 0x2A) {
      pIdx++;
    }
    return pIdx == pLen;
  }
}
