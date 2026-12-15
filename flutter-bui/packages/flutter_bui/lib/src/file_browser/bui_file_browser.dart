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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../theme/bui_widget_colors.dart';
import '../typography/bui_typography.dart';
import 'bui_file_models.dart';
import 'bui_file_system_provider.dart';

/// Full Blender File Browser widget (`kit_filebrowser.c` / `space_file`).
///
/// Supports:
/// - Modes: [BuiFileDialogMode.openFile], [BuiFileDialogMode.openFiles],
///   [BuiFileDialogMode.saveFile], [BuiFileDialogMode.selectDirectory].
/// - Display modes: [BuiFileViewMode.verticalList] (clickable `Name`,
///   `Date Modified`, `Size` column headers), [BuiFileViewMode.horizontalColumns]
///   (compact multi-column flow), and [BuiFileViewMode.thumbnails] (cards with
///   semantic file-type badges).
/// - Left sidebar with collapsible *Volumes*, *System*, *Bookmarks* (`+` add /
///   `×` remove), and *Recent* directories.
/// - Top navigation bar with history Back/Forward, Parent (`↑`), Reload,
///   New Folder, editable path bar, view-mode switcher, glob/substring filter,
///   and hidden-files toggle.
/// - Bottom dialog action bar with filename input, filter preset selector,
///   overwrite confirmation prompt in `saveFile` mode, and full Blender keymap.
class BuiFileBrowser extends StatefulWidget {
  const BuiFileBrowser({
    super.key,
    this.mode = BuiFileDialogMode.openFile,
    this.provider,
    this.initialDirectory,
    this.initialFileName = '',
    this.initialViewMode = BuiFileViewMode.verticalList,
    this.initialSortColumn = BuiFileSortColumn.name,
    this.initialSortAscending = true,
    this.initialShowHidden = false,
    this.filters = const <BuiFileFilterGroup>[],
    this.initialFilterIndex = 0,
    this.showSidebar = true,
    this.showActionBar = true,
    this.confirmLabel,
    this.onConfirm,
    this.onCancel,
    this.onDirectoryChanged,
    this.onSelectionChanged,
  });

  /// Dialog selection mode (single open, multi-open, save, or directory pick).
  final BuiFileDialogMode mode;

  /// Filesystem backend; defaults to [BuiMemoryFileSystemProvider] for safe
  /// zero-disk-exposure operation on Web, sandboxes, and tests.
  final BuiFileSystemProvider? provider;

  /// Optional starting directory path (defaults to [BuiFileSystemProvider.initialDirectory]).
  final String? initialDirectory;

  /// Initial filename populated in the bottom filename input field.
  final String initialFileName;

  /// Initial file listing layout (vertical list, horizontal columns, or thumbnails).
  final BuiFileViewMode initialViewMode;

  /// Initial column used to sort directory entries.
  final BuiFileSortColumn initialSortColumn;

  /// Initial sort direction (`true` for ascending, `false` for descending).
  final bool initialSortAscending;

  /// Whether dotfiles/hidden entries are initially visible.
  final bool initialShowHidden;

  /// Optional file-extension filter presets shown in the action bar selector.
  final List<BuiFileFilterGroup> filters;

  /// Zero-based index into [filters] active on initial mount.
  final int initialFilterIndex;

  /// Whether the left sidebar (Volumes, System, Bookmarks, Recent) is visible.
  final bool showSidebar;

  /// Whether the bottom filename input and Confirm/Cancel action bar is visible.
  final bool showActionBar;

  /// Optional custom label for the primary confirm button.
  final String? confirmLabel;

  /// Invoked with the resolved path(s) when the user confirms a selection.
  final ValueChanged<List<String>>? onConfirm;

  /// Invoked when the user cancels the browser dialog (`Escape` or Cancel button).
  final VoidCallback? onCancel;

  /// Invoked whenever the browser navigates to a new active directory.
  final ValueChanged<String>? onDirectoryChanged;

  /// Invoked whenever the active entry selection changes.
  final ValueChanged<List<BuiFileEntry>>? onSelectionChanged;

  @override
  State<BuiFileBrowser> createState() => _BuiFileBrowserState();
}

class _BuiFileBrowserState extends State<BuiFileBrowser> {
  late BuiFileSystemProvider _fs;
  late BuiFileViewMode _viewMode;
  late BuiFileSortColumn _sortColumn;
  late bool _sortAscending;
  late bool _showHidden;
  late int _activeFilterIndex;

  String _currentDir = '/';
  final List<String> _history = <String>[];
  int _historyIndex = -1;

  List<BuiFilePlace> _volumes = const <BuiFilePlace>[];
  List<BuiFilePlace> _systemPlaces = const <BuiFilePlace>[];
  final List<BuiFilePlace> _bookmarks = <BuiFilePlace>[];
  final List<BuiFilePlace> _recentPlaces = <BuiFilePlace>[];

  bool _volumesOpen = true;
  bool _systemOpen = true;
  bool _bookmarksOpen = true;
  bool _recentOpen = true;

  List<BuiFileEntry> _rawEntries = const <BuiFileEntry>[];
  List<BuiFileEntry> _visibleEntries = const <BuiFileEntry>[];
  String? _errorMessage;
  bool _loading = false;
  int _loadEpoch = 0;

  final Set<String> _selectedPaths = <String>{};
  int _activeIndex = -1;
  int _anchorIndex = -1;
  DateTime? _lastClickTime;
  String? _lastClickedPath;

  // Inline rename state (`F2` / `N`)
  String? _renamingPath;
  final TextEditingController _renameController = TextEditingController();
  final FocusNode _renameFocusNode = FocusNode(debugLabel: 'BuiFileRename');

  // Editable path bar, filter bar, and bottom filename bar
  final TextEditingController _pathController = TextEditingController();
  final FocusNode _pathFocusNode = FocusNode(debugLabel: 'BuiFilePath');

  final TextEditingController _filterController = TextEditingController();
  final FocusNode _filterFocusNode = FocusNode(debugLabel: 'BuiFileFilter');
  String _filterQuery = '';

  final TextEditingController _fileNameController = TextEditingController();
  final FocusNode _fileNameFocusNode = FocusNode(debugLabel: 'BuiFileName');

  final FocusNode _rootFocusNode = FocusNode(debugLabel: 'BuiFileBrowserRoot');
  final ScrollController _verticalScroll = ScrollController();
  final ScrollController _thumbnailsScroll = ScrollController();
  final ScrollController _horizontalScroll = ScrollController();
  final ScrollController _sidebarScroll = ScrollController();

  // Resizable column widths in vertical list view (`Date Modified`, `Size`)
  double _modifiedColWidth = 138.0;
  double _sizeColWidth = 86.0;

  // Inline overwrite confirmation state (`saveFile` mode)
  String? _pendingOverwritePath;
  String? _pendingOverwriteName;

  int _trackedInlineEdits = 0;
  BuiScopeController? _scopeRef;

  @override
  void initState() {
    super.initState();
    _fs = widget.provider ?? BuiMemoryFileSystemProvider();
    _viewMode = widget.initialViewMode;
    _sortColumn = widget.initialSortColumn;
    _sortAscending = widget.initialSortAscending;
    _showHidden = widget.initialShowHidden;
    _activeFilterIndex = widget.filters.isEmpty
        ? -1
        : widget.initialFilterIndex.clamp(0, widget.filters.length - 1);
    _fileNameController.text = widget.initialFileName;

    _attachInlineFocusTracking(_pathFocusNode, onBlur: _commitPathBar);
    _attachInlineFocusTracking(_filterFocusNode);
    _attachInlineFocusTracking(_fileNameFocusNode);
    _attachInlineFocusTracking(
      _renameFocusNode,
      onBlur: () => unawaited(_commitInlineRename()),
    );

    _bookmarks.addAll(_fs.defaultBookmarks);
    unawaited(_initSidebarAndDirectory());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopeRef = BuiScope.read(context);
  }

  @override
  void didUpdateWidget(BuiFileBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.provider != oldWidget.provider && widget.provider != null) {
      _fs = widget.provider!;
      _bookmarks
        ..clear()
        ..addAll(_fs.defaultBookmarks);
      _history.clear();
      _historyIndex = -1;
      unawaited(_initSidebarAndDirectory());
    }
  }

  @override
  void dispose() {
    final scope = _scopeRef;
    if (scope != null) {
      while (_trackedInlineEdits > 0) {
        scope.endInlineEdit();
        _trackedInlineEdits--;
      }
    }
    _renameController.dispose();
    _renameFocusNode.dispose();
    _pathController.dispose();
    _pathFocusNode.dispose();
    _filterController.dispose();
    _filterFocusNode.dispose();
    _fileNameController.dispose();
    _fileNameFocusNode.dispose();
    _rootFocusNode.dispose();
    _verticalScroll.dispose();
    _thumbnailsScroll.dispose();
    _horizontalScroll.dispose();
    _sidebarScroll.dispose();
    super.dispose();
  }

  void _attachInlineFocusTracking(FocusNode node, {VoidCallback? onBlur}) {
    var wasFocused = false;
    node.addListener(() {
      if (node.hasFocus == wasFocused) return;
      wasFocused = node.hasFocus;
      final scope = _scopeRef;
      if (wasFocused) {
        _trackedInlineEdits++;
        scope?.beginInlineEdit();
      } else {
        if (_trackedInlineEdits > 0) {
          _trackedInlineEdits--;
          scope?.endInlineEdit();
        }
        onBlur?.call();
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _initSidebarAndDirectory() async {
    final vols = await _fs.getVolumes();
    final sys = await _fs.getSystemPlaces();
    if (!mounted) return;
    setState(() {
      _volumes = vols;
      _systemPlaces = sys;
    });
    final startDir = widget.initialDirectory != null
        ? _fs.normalizePath(widget.initialDirectory!)
        : _fs.initialDirectory;
    await _navigateTo(startDir, recordHistory: true);
  }

  Future<void> _navigateTo(String rawDir, {required bool recordHistory}) async {
    final cleanDir = _fs.normalizePath(rawDir);
    final epoch = ++_loadEpoch;
    setState(() {
      _loading = true;
      _errorMessage = null;
      _pendingOverwritePath = null;
      _pendingOverwriteName = null;
      _renamingPath = null;
    });

    try {
      final entries = await _fs.listDirectory(cleanDir);
      if (!mounted || epoch != _loadEpoch) return;

      if (recordHistory) {
        if (_historyIndex < 0 || _history[_historyIndex] != cleanDir) {
          if (_historyIndex + 1 < _history.length) {
            _history.removeRange(_historyIndex + 1, _history.length);
          }
          _history.add(cleanDir);
          _historyIndex = _history.length - 1;
        }
      }
      _pushRecent(cleanDir);

      setState(() {
        _currentDir = cleanDir;
        _pathController.text = cleanDir;
        _rawEntries = entries;
        _loading = false;
        _selectedPaths.clear();
        _activeIndex = -1;
        _anchorIndex = -1;
        _rebuildVisibleEntries();
      });
      if (_verticalScroll.hasClients) {
        _verticalScroll.jumpTo(0.0);
      }
      if (_horizontalScroll.hasClients) {
        _horizontalScroll.jumpTo(0.0);
      }
      widget.onDirectoryChanged?.call(cleanDir);
      _notifySelectionChanged();
    } on BuiFileSystemAccessException catch (err) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _currentDir = cleanDir;
        _pathController.text = cleanDir;
        _rawEntries = const <BuiFileEntry>[];
        _visibleEntries = const <BuiFileEntry>[];
        _errorMessage = err.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _rawEntries = const <BuiFileEntry>[];
        _visibleEntries = const <BuiFileEntry>[];
        _errorMessage = 'Cannot open directory';
        _loading = false;
      });
    }
  }

  void _pushRecent(String dirPath) {
    final sep = _fs.pathSeparator;
    var label = dirPath;
    if (dirPath != _fs.rootDirectory) {
      final idx = dirPath.lastIndexOf(sep);
      if (idx >= 0 && idx + 1 < dirPath.length) {
        label = dirPath.substring(idx + 1);
      }
    }
    _recentPlaces.removeWhere((p) => p.path == dirPath);
    _recentPlaces.insert(
      0,
      BuiFilePlace(label: label, path: dirPath, icon: BuiIcons.fileFolder),
    );
    if (_recentPlaces.length > 8) {
      _recentPlaces.removeRange(8, _recentPlaces.length);
    }
  }

  void _rebuildVisibleEntries() {
    final query = _filterQuery.trim();
    final hasGlobChars =
        query.contains('*') || query.contains('?') || query.contains('[');
    final queryLower = query.toLowerCase();
    final activeGroup =
        (_activeFilterIndex >= 0 && _activeFilterIndex < widget.filters.length)
        ? widget.filters[_activeFilterIndex]
        : null;

    final filtered = <BuiFileEntry>[];
    for (final entry in _rawEntries) {
      if (entry.kind == BuiFileEntryKind.parent) {
        filtered.add(entry);
        continue;
      }
      if (!_showHidden && entry.isHidden) continue;
      if (widget.mode == BuiFileDialogMode.selectDirectory &&
          entry.kind == BuiFileEntryKind.file) {
        continue;
      }
      if (entry.kind == BuiFileEntryKind.file &&
          activeGroup != null &&
          !activeGroup.matches(entry.name)) {
        continue;
      }
      if (query.isNotEmpty) {
        final matched = hasGlobChars
            ? BuiFileEntry.globMatch(query, entry.name)
            : entry.name.toLowerCase().contains(queryLower);
        if (!matched) continue;
      }
      filtered.add(entry);
    }

    filtered.sort(_compareEntries);
    _visibleEntries = filtered;
    if (_activeIndex >= _visibleEntries.length) {
      _activeIndex = _visibleEntries.length - 1;
    }
  }

  int _compareEntries(BuiFileEntry a, BuiFileEntry b) {
    // '..' always stays first, followed by directories, then files (`kit_filelist.c`).
    if (a.kind == BuiFileEntryKind.parent &&
        b.kind != BuiFileEntryKind.parent) {
      return -1;
    }
    if (b.kind == BuiFileEntryKind.parent &&
        a.kind != BuiFileEntryKind.parent) {
      return 1;
    }
    if (a.isDirectory != b.isDirectory) {
      return a.isDirectory ? -1 : 1;
    }

    int cmp;
    switch (_sortColumn) {
      case BuiFileSortColumn.name:
        cmp = BuiFileEntry.compareNatural(a.name, b.name);
      case BuiFileSortColumn.modified:
        final ma = a.modified?.millisecondsSinceEpoch ?? 0;
        final mb = b.modified?.millisecondsSinceEpoch ?? 0;
        cmp = ma.compareTo(mb);
        if (cmp == 0) cmp = BuiFileEntry.compareNatural(a.name, b.name);
      case BuiFileSortColumn.size:
        cmp = a.size.compareTo(b.size);
        if (cmp == 0) cmp = BuiFileEntry.compareNatural(a.name, b.name);
    }
    return _sortAscending ? cmp : -cmp;
  }

  void _toggleSort(BuiFileSortColumn col) {
    setState(() {
      if (_sortColumn == col) {
        _sortAscending = !_sortAscending;
      } else {
        _sortColumn = col;
        _sortAscending = col == BuiFileSortColumn.name;
      }
      _rebuildVisibleEntries();
    });
  }

  bool get _canGoBack => _historyIndex > 0;
  bool get _canGoForward =>
      _historyIndex >= 0 && _historyIndex + 1 < _history.length;
  bool get _canGoParent => _fs.parentDirectoryOf(_currentDir) != null;

  void _goBack() {
    if (!_canGoBack) return;
    _historyIndex--;
    unawaited(_navigateTo(_history[_historyIndex], recordHistory: false));
  }

  void _goForward() {
    if (!_canGoForward) return;
    _historyIndex++;
    unawaited(_navigateTo(_history[_historyIndex], recordHistory: false));
  }

  void _goParent() {
    final parent = _fs.parentDirectoryOf(_currentDir);
    if (parent != null) {
      unawaited(_navigateTo(parent, recordHistory: true));
    }
  }

  void _reloadDirectory() {
    unawaited(_navigateTo(_currentDir, recordHistory: false));
  }

  void _commitPathBar() {
    final entered = _pathController.text.trim();
    if (entered.isEmpty) {
      _pathController.text = _currentDir;
      return;
    }
    final normalized = _fs.normalizePath(entered);
    if (normalized != _currentDir) {
      unawaited(_navigateTo(normalized, recordHistory: true));
    } else {
      _pathController.text = _currentDir;
    }
  }

  void _addBookmarkForCurrentDir() {
    if (_bookmarks.any((b) => b.path == _currentDir)) return;
    final sep = _fs.pathSeparator;
    var label = _currentDir;
    if (_currentDir != _fs.rootDirectory) {
      final idx = _currentDir.lastIndexOf(sep);
      if (idx >= 0 && idx + 1 < _currentDir.length) {
        label = _currentDir.substring(idx + 1);
      }
    }
    setState(() {
      _bookmarks.add(
        BuiFilePlace(label: label, path: _currentDir, icon: BuiIcons.bookmarks),
      );
    });
  }

  Future<void> _createNewFolder() async {
    final existingNames = <String>{
      for (final e in _rawEntries) e.name.toLowerCase(),
    };
    var candidate = 'untitled';
    var suffix = 1;
    while (existingNames.contains(candidate.toLowerCase())) {
      candidate = 'untitled.${suffix.toString().padLeft(3, '0')}';
      suffix++;
    }
    final created = await _fs.createDirectory(_currentDir, candidate);
    if (!created || !mounted) return;

    await _navigateTo(_currentDir, recordHistory: false);
    if (!mounted) return;

    final createdPath = _fs.joinPath(_currentDir, candidate);
    final idx = _visibleEntries.indexWhere((e) => e.path == createdPath);
    if (idx >= 0) {
      setState(() {
        _selectedPaths
          ..clear()
          ..add(createdPath);
        _activeIndex = idx;
        _anchorIndex = idx;
      });
      _beginInlineRename(_visibleEntries[idx]);
    }
  }

  void _beginInlineRename(BuiFileEntry entry) {
    if (entry.kind == BuiFileEntryKind.parent) return;
    setState(() {
      _renamingPath = entry.path;
      _renameController.text = entry.name;
      _renameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset:
            entry.kind == BuiFileEntryKind.file && entry.extension.isNotEmpty
            ? entry.name.length - entry.extension.length
            : entry.name.length,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _renamingPath != null) {
        _renameFocusNode.requestFocus();
      }
    });
  }

  Future<void> _commitInlineRename() async {
    final renaming = _renamingPath;
    if (renaming == null) return;
    final entry = _rawEntries.where((e) => e.path == renaming).firstOrNull;
    final nextName = _renameController.text.trim();
    setState(() {
      _renamingPath = null;
    });
    if (entry == null || nextName.isEmpty || nextName == entry.name) {
      return;
    }
    final ok = await _fs.renameEntry(_currentDir, entry.name, nextName);
    if (!ok || !mounted) return;
    final newPath = _fs.joinPath(_currentDir, nextName);
    await _navigateTo(_currentDir, recordHistory: false);
    if (!mounted) return;
    final idx = _visibleEntries.indexWhere((e) => e.path == newPath);
    if (idx >= 0) {
      setState(() {
        _selectedPaths
          ..clear()
          ..add(newPath);
        _activeIndex = idx;
        if (entry.kind == BuiFileEntryKind.file) {
          _fileNameController.text = nextName;
        }
      });
    }
  }

  void _cancelInlineRename() {
    setState(() {
      _renamingPath = null;
    });
    _rootFocusNode.requestFocus();
  }

  void _handleEntryClick(int index, {required bool shift, required bool ctrl}) {
    if (index < 0 || index >= _visibleEntries.length) return;
    final entry = _visibleEntries[index];
    final now = DateTime.now();
    final isDoubleClick =
        _lastClickedPath == entry.path &&
        _lastClickTime != null &&
        now.difference(_lastClickTime!) < const Duration(milliseconds: 350);
    _lastClickedPath = entry.path;
    _lastClickTime = now;

    if (isDoubleClick) {
      if (entry.isDirectory) {
        unawaited(_navigateTo(entry.path, recordHistory: true));
      } else if (widget.mode != BuiFileDialogMode.selectDirectory) {
        setState(() {
          _selectedPaths
            ..clear()
            ..add(entry.path);
          _fileNameController.text = entry.name;
        });
        unawaited(_confirmAction());
      }
      return;
    }

    setState(() {
      final allowMulti = widget.mode == BuiFileDialogMode.openFiles;
      if (allowMulti && shift && _anchorIndex >= 0) {
        final lo = math.min(_anchorIndex, index);
        final hi = math.max(_anchorIndex, index);
        if (!ctrl) _selectedPaths.clear();
        for (var i = lo; i <= hi; i++) {
          final item = _visibleEntries[i];
          if (item.kind != BuiFileEntryKind.parent) {
            _selectedPaths.add(item.path);
          }
        }
      } else if (allowMulti && ctrl) {
        if (entry.kind != BuiFileEntryKind.parent) {
          if (!_selectedPaths.remove(entry.path)) {
            _selectedPaths.add(entry.path);
          }
        }
        _anchorIndex = index;
      } else {
        _selectedPaths.clear();
        if (entry.kind != BuiFileEntryKind.parent) {
          _selectedPaths.add(entry.path);
        }
        _anchorIndex = index;
      }
      _activeIndex = index;
      if (entry.kind == BuiFileEntryKind.file) {
        _fileNameController.text = entry.name;
      } else if (widget.mode == BuiFileDialogMode.selectDirectory &&
          entry.kind == BuiFileEntryKind.directory) {
        _fileNameController.text = entry.name;
      }
    });
    _rootFocusNode.requestFocus();
    _notifySelectionChanged();
  }

  void _notifySelectionChanged() {
    final cb = widget.onSelectionChanged;
    if (cb == null) return;
    final selected = <BuiFileEntry>[
      for (final e in _visibleEntries)
        if (_selectedPaths.contains(e.path)) e,
    ];
    cb(selected);
  }

  Future<void> _confirmAction({bool bypassOverwritePrompt = false}) async {
    switch (widget.mode) {
      case BuiFileDialogMode.selectDirectory:
        final selectedDir = _visibleEntries
            .where(
              (e) =>
                  e.kind == BuiFileEntryKind.directory &&
                  _selectedPaths.contains(e.path),
            )
            .firstOrNull;
        final target = selectedDir?.path ?? _currentDir;
        widget.onConfirm?.call(<String>[target]);
      case BuiFileDialogMode.openFiles:
        final files = <String>[
          for (final e in _visibleEntries)
            if (e.kind == BuiFileEntryKind.file &&
                _selectedPaths.contains(e.path))
              e.path,
        ];
        if (files.isEmpty) {
          final typed = _fileNameController.text.trim();
          if (typed.isNotEmpty) {
            final candidate = _fs.joinPath(_currentDir, typed);
            if (await _fs.fileExists(candidate)) {
              files.add(candidate);
            }
          }
        }
        if (files.isNotEmpty) {
          widget.onConfirm?.call(files);
        }
      case BuiFileDialogMode.openFile:
        final selectedFile = _visibleEntries
            .where(
              (e) =>
                  e.kind == BuiFileEntryKind.file &&
                  _selectedPaths.contains(e.path),
            )
            .firstOrNull;
        if (selectedFile != null) {
          widget.onConfirm?.call(<String>[selectedFile.path]);
          return;
        }
        final typed = _fileNameController.text.trim();
        if (typed.isEmpty) return;
        final candidateDir = _fs.joinPath(_currentDir, typed);
        if (await _fs.directoryExists(candidateDir)) {
          await _navigateTo(candidateDir, recordHistory: true);
          return;
        }
        if (await _fs.fileExists(candidateDir)) {
          widget.onConfirm?.call(<String>[candidateDir]);
        }
      case BuiFileDialogMode.saveFile:
        final typed = _fileNameController.text.trim();
        if (typed.isEmpty) return;
        final targetPath = _fs.joinPath(_currentDir, typed);
        if (targetPath == _currentDir) return;
        if (await _fs.directoryExists(targetPath)) {
          await _navigateTo(targetPath, recordHistory: true);
          return;
        }
        if (!bypassOverwritePrompt && await _fs.fileExists(targetPath)) {
          if (!mounted) return;
          setState(() {
            _pendingOverwritePath = targetPath;
            _pendingOverwriteName = typed;
          });
          return;
        }
        setState(() {
          _pendingOverwritePath = null;
          _pendingOverwriteName = null;
        });
        widget.onConfirm?.call(<String>[targetPath]);
    }
  }

  String get _resolvedConfirmLabel {
    if (widget.confirmLabel != null) return widget.confirmLabel!;
    switch (widget.mode) {
      case BuiFileDialogMode.openFile:
      case BuiFileDialogMode.openFiles:
        return 'Open';
      case BuiFileDialogMode.saveFile:
        return 'Save';
      case BuiFileDialogMode.selectDirectory:
        return 'Select Directory';
    }
  }

  void _stepActiveSelection(int delta, {required bool shift}) {
    if (_visibleEntries.isEmpty) return;
    final next = (_activeIndex < 0 ? 0 : _activeIndex + delta).clamp(
      0,
      _visibleEntries.length - 1,
    );
    final entry = _visibleEntries[next];
    setState(() {
      if (widget.mode == BuiFileDialogMode.openFiles &&
          shift &&
          _anchorIndex >= 0) {
        final lo = math.min(_anchorIndex, next);
        final hi = math.max(_anchorIndex, next);
        _selectedPaths.clear();
        for (var i = lo; i <= hi; i++) {
          final item = _visibleEntries[i];
          if (item.kind != BuiFileEntryKind.parent) {
            _selectedPaths.add(item.path);
          }
        }
      } else {
        _selectedPaths.clear();
        if (entry.kind != BuiFileEntryKind.parent) {
          _selectedPaths.add(entry.path);
        }
        _anchorIndex = next;
      }
      _activeIndex = next;
      if (entry.kind == BuiFileEntryKind.file) {
        _fileNameController.text = entry.name;
      }
    });
    _ensureActiveVisible();
    _notifySelectionChanged();
  }

  void _ensureActiveVisible() {
    if (!_verticalScroll.hasClients || _activeIndex < 0) return;
    final scale = BuiScope.metricsOf(context).scale;
    if (_viewMode == BuiFileViewMode.verticalList) {
      final rowH = (20.0 * scale).roundToDouble();
      final itemTop = _activeIndex * rowH;
      final itemBot = itemTop + rowH;
      final viewTop = _verticalScroll.offset;
      final viewBot = viewTop + _verticalScroll.position.viewportDimension;
      if (itemTop < viewTop) {
        _verticalScroll.jumpTo(itemTop);
      } else if (itemBot > viewBot) {
        _verticalScroll.jumpTo(
          math.max(0.0, itemBot - _verticalScroll.position.viewportDimension),
        );
      }
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final hw = HardwareKeyboard.instance;
    final ctrl = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;
    final shift = hw.isShiftPressed;

    // Handle inline overwrite confirmation modal keys first.
    if (_pendingOverwritePath != null) {
      if (key == LogicalKeyboardKey.escape) {
        setState(() {
          _pendingOverwritePath = null;
          _pendingOverwriteName = null;
        });
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        unawaited(_confirmAction(bypassOverwritePrompt: true));
        return KeyEventResult.handled;
      }
      return KeyEventResult.handled;
    }

    // Do not hijack typing when an inline text input has focus.
    if (_pathFocusNode.hasFocus ||
        _filterFocusNode.hasFocus ||
        _fileNameFocusNode.hasFocus ||
        _renameFocusNode.hasFocus) {
      if (_renameFocusNode.hasFocus && key == LogicalKeyboardKey.escape) {
        _cancelInlineRename();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (ctrl && !alt && key == LogicalKeyboardKey.keyF) {
      _filterFocusNode.requestFocus();
      return KeyEventResult.handled;
    }

    if (!ctrl && alt && key == LogicalKeyboardKey.arrowUp) {
      _goParent();
      return KeyEventResult.handled;
    }
    if (!ctrl && !alt && key == LogicalKeyboardKey.backspace) {
      _goParent();
      return KeyEventResult.handled;
    }
    if (!ctrl && alt && key == LogicalKeyboardKey.arrowLeft) {
      _goBack();
      return KeyEventResult.handled;
    }
    if (!ctrl && alt && key == LogicalKeyboardKey.arrowRight) {
      _goForward();
      return KeyEventResult.handled;
    }

    if ((key == LogicalKeyboardKey.keyH && !alt) ||
        (!ctrl && !alt && key == LogicalKeyboardKey.period)) {
      setState(() {
        _showHidden = !_showHidden;
        _rebuildVisibleEntries();
      });
      return KeyEventResult.handled;
    }

    if (!ctrl && !alt && key == LogicalKeyboardKey.keyN) {
      unawaited(_createNewFolder());
      return KeyEventResult.handled;
    }

    if (!ctrl && !alt && key == LogicalKeyboardKey.keyR ||
        key == LogicalKeyboardKey.f5) {
      _reloadDirectory();
      return KeyEventResult.handled;
    }

    if (!ctrl && !alt && key == LogicalKeyboardKey.f2) {
      if (_activeIndex >= 0 && _activeIndex < _visibleEntries.length) {
        _beginInlineRename(_visibleEntries[_activeIndex]);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyA) {
      if (alt) {
        setState(() {
          _selectedPaths.clear();
        });
        _notifySelectionChanged();
        return KeyEventResult.handled;
      }
      if (widget.mode == BuiFileDialogMode.openFiles) {
        setState(() {
          final selectable = _visibleEntries
              .where((e) => e.kind == BuiFileEntryKind.file)
              .toList(growable: false);
          if (_selectedPaths.length == selectable.length) {
            _selectedPaths.clear();
          } else {
            _selectedPaths
              ..clear()
              ..addAll(selectable.map((e) => e.path));
          }
        });
        _notifySelectionChanged();
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _stepActiveSelection(1, shift: shift);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _stepActiveSelection(-1, shift: shift);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home) {
      if (_visibleEntries.isNotEmpty) {
        _stepActiveSelection(-_visibleEntries.length, shift: shift);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.end) {
      if (_visibleEntries.isNotEmpty) {
        _stepActiveSelection(_visibleEntries.length, shift: shift);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown) {
      _stepActiveSelection(12, shift: shift);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageUp) {
      _stepActiveSelection(-12, shift: shift);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_activeIndex >= 0 && _activeIndex < _visibleEntries.length) {
        final active = _visibleEntries[_activeIndex];
        if (active.isDirectory &&
            widget.mode != BuiFileDialogMode.selectDirectory) {
          unawaited(_navigateTo(active.path, recordHistory: true));
          return KeyEventResult.handled;
        }
      }
      unawaited(_confirmAction());
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape) {
      widget.onCancel?.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final dir = Directionality.maybeOf(context) ?? TextDirection.ltr;

    Widget body = Semantics(
      container: true,
      label: 'Blender File Browser',
      child: Focus(
        focusNode: _rootFocusNode,
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapDown: (_) {
            if (!_pathFocusNode.hasFocus &&
                !_filterFocusNode.hasFocus &&
                !_fileNameFocusNode.hasFocus &&
                !_renameFocusNode.hasFocus) {
              _rootFocusNode.requestFocus();
            }
          },
          child: ColoredBox(
            color: theme.fileBack,
            child: Stack(
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildTopNavigationBar(theme, metrics),
                    Container(height: metrics.px, color: theme.panelOutline),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (widget.showSidebar) ...<Widget>[
                            SizedBox(
                              width: (176.0 * metrics.scale).roundToDouble(),
                              child: _buildSidebar(theme, metrics),
                            ),
                            Container(
                              width: metrics.px,
                              color: theme.panelOutline,
                            ),
                          ],
                          Expanded(
                            child: _buildMainListingArea(theme, metrics),
                          ),
                        ],
                      ),
                    ),
                    if (widget.showActionBar) ...<Widget>[
                      Container(height: metrics.px, color: theme.panelOutline),
                      _buildBottomActionBar(theme, metrics),
                    ],
                  ],
                ),
                if (_pendingOverwritePath != null)
                  _buildOverwriteModalOverlay(theme, metrics),
              ],
            ),
          ),
        ),
      ),
    );

    if (Directionality.maybeOf(context) == null) {
      body = Directionality(textDirection: dir, child: body);
    }
    return body;
  }

  // ---------------------------------------------------------------------------
  // Top Navigation Bar
  // ---------------------------------------------------------------------------

  Widget _buildTopNavigationBar(BuiThemeData theme, BuiMetrics metrics) {
    final pad = (6.0 * metrics.scale).roundToDouble();
    final h = metrics.unitDouble + pad * 2;
    return Container(
      height: h,
      color: theme.fileHeader,
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad),
      child: Row(
        children: <Widget>[
          // Stitched navigation group: Back | Forward | Parent | Reload
          _FileIconButton(
            icon: BuiIcons.back,
            tooltip: 'Previous Folder (Alt+Left)',
            enabled: _canGoBack,
            corners: BuiCorners.forHorizontalSegment(0, 4),
            onPressed: _goBack,
          ),
          _FileIconButton(
            icon: BuiIcons.forward,
            tooltip: 'Next Folder (Alt+Right)',
            enabled: _canGoForward,
            corners: BuiCorners.forHorizontalSegment(1, 4),
            onPressed: _goForward,
          ),
          _FileIconButton(
            icon: BuiIcons.fileParent,
            tooltip: 'Parent Directory (Backspace / Alt+Up)',
            enabled: _canGoParent,
            corners: BuiCorners.forHorizontalSegment(2, 4),
            onPressed: _goParent,
          ),
          _FileIconButton(
            icon: BuiIcons.fileRefresh,
            tooltip: 'Refresh File List (R)',
            corners: BuiCorners.forHorizontalSegment(3, 4),
            onPressed: _reloadDirectory,
          ),
          SizedBox(width: metrics.spaceX),
          _FileIconButton(
            icon: BuiIcons.newfolder,
            tooltip: 'Create New Directory (N)',
            onPressed: () => unawaited(_createNewFolder()),
          ),
          SizedBox(width: metrics.spaceX),
          // Editable Directory Path Field
          Expanded(
            flex: 3,
            child: _FileTextInput(
              controller: _pathController,
              focusNode: _pathFocusNode,
              semanticLabel: 'Directory Path',
              hintText: '/',
              onSubmitted: (_) {
                _commitPathBar();
                _rootFocusNode.requestFocus();
              },
            ),
          ),
          SizedBox(width: metrics.spaceX),
          // Stitched Display Mode Switcher: Vertical List | Columns | Thumbnails
          _FileIconButton(
            icon: BuiIcons.longdisplay,
            tooltip: 'Vertical List View',
            selected: _viewMode == BuiFileViewMode.verticalList,
            wcol: theme.radio,
            corners: BuiCorners.forHorizontalSegment(0, 3),
            onPressed: () =>
                setState(() => _viewMode = BuiFileViewMode.verticalList),
          ),
          _FileIconButton(
            icon: BuiIcons.shortdisplay,
            tooltip: 'Horizontal Column View',
            selected: _viewMode == BuiFileViewMode.horizontalColumns,
            wcol: theme.radio,
            corners: BuiCorners.forHorizontalSegment(1, 3),
            onPressed: () =>
                setState(() => _viewMode = BuiFileViewMode.horizontalColumns),
          ),
          _FileIconButton(
            icon: BuiIcons.imgdisplay,
            tooltip: 'Thumbnails View',
            selected: _viewMode == BuiFileViewMode.thumbnails,
            wcol: theme.radio,
            corners: BuiCorners.forHorizontalSegment(2, 3),
            onPressed: () =>
                setState(() => _viewMode = BuiFileViewMode.thumbnails),
          ),
          SizedBox(width: metrics.spaceX),
          // Filter Search Input + Hidden Files Toggle
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 110.0 * metrics.scale,
              maxWidth: 170.0 * metrics.scale,
            ),
            child: _FileTextInput(
              controller: _filterController,
              focusNode: _filterFocusNode,
              semanticLabel: 'Filter Files (Ctrl+F)',
              hintText: 'Filter...',
              leadingIcon: BuiIcons.viewzoom,
              corners: BuiCorners.left,
              showClearButton: _filterQuery.isNotEmpty,
              onChanged: (val) {
                setState(() {
                  _filterQuery = val;
                  _rebuildVisibleEntries();
                });
              },
              onClear: () {
                _filterController.clear();
                setState(() {
                  _filterQuery = '';
                  _rebuildVisibleEntries();
                });
              },
              onSubmitted: (_) => _rootFocusNode.requestFocus(),
            ),
          ),
          _FileIconButton(
            icon: _showHidden ? BuiIcons.hideOff : BuiIcons.hideOn,
            tooltip: 'Show Hidden Files (H / .)',
            selected: _showHidden,
            wcol: theme.toggle,
            corners: BuiCorners.right,
            onPressed: () {
              setState(() {
                _showHidden = !_showHidden;
                _rebuildVisibleEntries();
              });
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Left Sidebar (Volumes, System, Bookmarks, Recent)
  // ---------------------------------------------------------------------------

  Widget _buildSidebar(BuiThemeData theme, BuiMetrics metrics) {
    return ColoredBox(
      color: theme.regionBg,
      child: SingleChildScrollView(
        controller: _sidebarScroll,
        padding: EdgeInsets.all((6.0 * metrics.scale).roundToDouble()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildSidebarSection(
              title: 'Volumes',
              isOpen: _volumesOpen,
              onToggle: () => setState(() => _volumesOpen = !_volumesOpen),
              places: _volumes,
              theme: theme,
              metrics: metrics,
            ),
            SizedBox(height: metrics.spaceY * 2),
            _buildSidebarSection(
              title: 'System',
              isOpen: _systemOpen,
              onToggle: () => setState(() => _systemOpen = !_systemOpen),
              places: _systemPlaces,
              theme: theme,
              metrics: metrics,
            ),
            SizedBox(height: metrics.spaceY * 2),
            _buildSidebarSection(
              title: 'Bookmarks',
              isOpen: _bookmarksOpen,
              onToggle: () => setState(() => _bookmarksOpen = !_bookmarksOpen),
              places: _bookmarks,
              theme: theme,
              metrics: metrics,
              trailingAction: _FileIconButton(
                icon: BuiIcons.add,
                tooltip: 'Bookmark Current Directory',
                emboss: false,
                onPressed: _addBookmarkForCurrentDir,
              ),
              onRemoveAt: (idx) {
                setState(() {
                  _bookmarks.removeAt(idx);
                });
              },
            ),
            SizedBox(height: metrics.spaceY * 2),
            _buildSidebarSection(
              title: 'Recent',
              isOpen: _recentOpen,
              onToggle: () => setState(() => _recentOpen = !_recentOpen),
              places: _recentPlaces,
              theme: theme,
              metrics: metrics,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarSection({
    required String title,
    required bool isOpen,
    required VoidCallback onToggle,
    required List<BuiFilePlace> places,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    Widget? trailingAction,
    ValueChanged<int>? onRemoveAt,
  }) {
    final headerH = (20.0 * metrics.scale).roundToDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                expanded: isOpen,
                label: title,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggle,
                  child: SizedBox(
                    height: headerH,
                    child: CustomPaint(
                      painter: _SidebarSectionHeaderPainter(
                        title: title,
                        isOpen: isOpen,
                        theme: theme,
                        metrics: metrics,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ?trailingAction,
          ],
        ),
        if (isOpen && places.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: metrics.spaceY),
            decoration: BoxDecoration(
              color: theme.box.inner,
              borderRadius: BorderRadius.circular(
                theme.box.roundness * metrics.unit,
              ),
              border: Border.all(color: theme.box.outline, width: metrics.px),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (var i = 0; i < places.length; i++)
                  _SidebarPlaceRow(
                    place: places[i],
                    selected: places[i].path == _currentDir,
                    onTap: () => unawaited(
                      _navigateTo(places[i].path, recordHistory: true),
                    ),
                    onRemove: onRemoveAt != null ? () => onRemoveAt(i) : null,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Main File Listing Area (3 View Modes)
  // ---------------------------------------------------------------------------

  Widget _buildMainListingArea(BuiThemeData theme, BuiMetrics metrics) {
    if (_errorMessage != null) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const BuiIcon(BuiIcons.error, color: Color(0xFFE05252)),
            SizedBox(width: metrics.spaceX * 2),
            Text(
              _errorMessage!,
              style: BuiTypography.style(
                metrics: metrics,
                color: theme.fileText,
              ),
            ),
          ],
        ),
      );
    }

    if (_loading && _visibleEntries.isEmpty) {
      return Center(
        child: Text(
          'Loading...',
          style: BuiTypography.style(
            metrics: metrics,
            color: theme.fileText.withValues(alpha: 0.7),
          ),
        ),
      );
    }

    switch (_viewMode) {
      case BuiFileViewMode.verticalList:
        return _buildVerticalListView(theme, metrics);
      case BuiFileViewMode.horizontalColumns:
        return _buildHorizontalColumnsView(theme, metrics);
      case BuiFileViewMode.thumbnails:
        return _buildThumbnailsView(theme, metrics);
    }
  }

  Widget _buildVerticalListView(BuiThemeData theme, BuiMetrics metrics) {
    final headerH = (22.0 * metrics.scale).roundToDouble();
    final rowH = (20.0 * metrics.scale).roundToDouble();
    final modW = (_modifiedColWidth * metrics.scale).roundToDouble();
    final sizeW = (_sizeColWidth * metrics.scale).roundToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Sticky Sortable Column Headers (`Name | Date Modified | Size`)
        Container(
          height: headerH,
          color: theme.fileHeader,
          child: Row(
            children: <Widget>[
              Expanded(
                child: _ColumnSortHeader(
                  label: 'Name',
                  active: _sortColumn == BuiFileSortColumn.name,
                  ascending: _sortAscending,
                  onTap: () => _toggleSort(BuiFileSortColumn.name),
                ),
              ),
              _ColumnResizeDivider(
                onDragDelta: (dx) {
                  setState(() {
                    _modifiedColWidth = (_modifiedColWidth - dx / metrics.scale)
                        .clamp(90.0, 260.0);
                  });
                },
              ),
              SizedBox(
                width: modW,
                child: _ColumnSortHeader(
                  label: 'Date Modified',
                  active: _sortColumn == BuiFileSortColumn.modified,
                  ascending: _sortAscending,
                  onTap: () => _toggleSort(BuiFileSortColumn.modified),
                ),
              ),
              _ColumnResizeDivider(
                onDragDelta: (dx) {
                  setState(() {
                    _sizeColWidth = (_sizeColWidth - dx / metrics.scale).clamp(
                      64.0,
                      180.0,
                    );
                  });
                },
              ),
              SizedBox(
                width: sizeW,
                child: _ColumnSortHeader(
                  label: 'Size',
                  alignRight: true,
                  active: _sortColumn == BuiFileSortColumn.size,
                  ascending: _sortAscending,
                  onTap: () => _toggleSort(BuiFileSortColumn.size),
                ),
              ),
            ],
          ),
        ),
        Container(height: metrics.px, color: theme.panelOutline),
        Expanded(
          child: Stack(
            children: <Widget>[
              ListView.builder(
                controller: _verticalScroll,
                itemExtent: rowH,
                itemCount: _visibleEntries.length,
                itemBuilder: (BuildContext context, int index) {
                  final entry = _visibleEntries[index];
                  final isSelected = _selectedPaths.contains(entry.path);
                  final isRenaming = _renamingPath == entry.path;
                  return _VerticalFileRow(
                    entry: entry,
                    index: index,
                    selected: isSelected,
                    active: _activeIndex == index,
                    modifiedWidth: modW,
                    sizeWidth: sizeW,
                    renameEditor: isRenaming ? _buildInlineRenameField() : null,
                    onTap: () {
                      final hw = HardwareKeyboard.instance;
                      _handleEntryClick(
                        index,
                        shift: hw.isShiftPressed,
                        ctrl: hw.isControlPressed || hw.isMetaPressed,
                      );
                    },
                  );
                },
              ),
              Positioned(
                top: 2,
                bottom: 2,
                right: 2,
                width: (7.0 * metrics.scale).roundToDouble(),
                child: _FileScrollbarOverlay(controller: _verticalScroll),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalColumnsView(BuiThemeData theme, BuiMetrics metrics) {
    final rowH = (21.0 * metrics.scale).roundToDouble();
    final colW = (210.0 * metrics.scale).roundToDouble();
    final pad = (6.0 * metrics.scale).roundToDouble();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final availH = math.max(rowH, constraints.maxHeight - pad * 2);
        final rowsPerCol = math.max(1, (availH / rowH).floor());
        final colCount = _visibleEntries.isEmpty
            ? 1
            : (_visibleEntries.length + rowsPerCol - 1) ~/ rowsPerCol;

        return Stack(
          children: <Widget>[
            ListView.builder(
              controller: _horizontalScroll,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.all(pad),
              itemExtent: colW,
              itemCount: colCount,
              itemBuilder: (BuildContext context, int colIdx) {
                final start = colIdx * rowsPerCol;
                final end = math.min(
                  _visibleEntries.length,
                  start + rowsPerCol,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var idx = start; idx < end; idx++)
                      SizedBox(
                        height: rowH,
                        child: _CompactColumnFileCell(
                          entry: _visibleEntries[idx],
                          selected: _selectedPaths.contains(
                            _visibleEntries[idx].path,
                          ),
                          active: _activeIndex == idx,
                          renameEditor:
                              _renamingPath == _visibleEntries[idx].path
                              ? _buildInlineRenameField()
                              : null,
                          onTap: () {
                            final hw = HardwareKeyboard.instance;
                            _handleEntryClick(
                              idx,
                              shift: hw.isShiftPressed,
                              ctrl: hw.isControlPressed || hw.isMetaPressed,
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
            Positioned(
              left: 2,
              right: 2,
              bottom: 2,
              height: (7.0 * metrics.scale).roundToDouble(),
              child: _FileScrollbarOverlay(
                controller: _horizontalScroll,
                axis: Axis.horizontal,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildThumbnailsView(BuiThemeData theme, BuiMetrics metrics) {
    final pad = (10.0 * metrics.scale).roundToDouble();
    final gap = (8.0 * metrics.scale).roundToDouble();
    final minCardW = 104.0 * metrics.scale;
    final cardH = (114.0 * metrics.scale).roundToDouble();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final innerW = math.max(minCardW, constraints.maxWidth - pad * 2);
        final crossCount = math.max(
          1,
          ((innerW + gap) / (minCardW + gap)).floor(),
        );

        return Stack(
          children: <Widget>[
            GridView.builder(
              controller: _thumbnailsScroll,
              padding: EdgeInsets.all(pad),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossCount,
                mainAxisSpacing: gap,
                crossAxisSpacing: gap,
                mainAxisExtent: cardH,
              ),
              itemCount: _visibleEntries.length,
              itemBuilder: (BuildContext context, int index) {
                final entry = _visibleEntries[index];
                return _ThumbnailFileCard(
                  entry: entry,
                  selected: _selectedPaths.contains(entry.path),
                  active: _activeIndex == index,
                  renameEditor: _renamingPath == entry.path
                      ? _buildInlineRenameField()
                      : null,
                  onTap: () {
                    final hw = HardwareKeyboard.instance;
                    _handleEntryClick(
                      index,
                      shift: hw.isShiftPressed,
                      ctrl: hw.isControlPressed || hw.isMetaPressed,
                    );
                  },
                );
              },
            ),
            Positioned(
              top: 2,
              bottom: 2,
              right: 2,
              width: (7.0 * metrics.scale).roundToDouble(),
              child: _FileScrollbarOverlay(controller: _thumbnailsScroll),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInlineRenameField() {
    return _FileTextInput(
      controller: _renameController,
      focusNode: _renameFocusNode,
      semanticLabel: 'Rename Entry',
      onSubmitted: (_) => unawaited(_commitInlineRename()),
    );
  }

  // ---------------------------------------------------------------------------
  // Bottom Dialog Action Bar & Overwrite Confirmation Overlay
  // ---------------------------------------------------------------------------

  Widget _buildBottomActionBar(BuiThemeData theme, BuiMetrics metrics) {
    final pad = (6.0 * metrics.scale).roundToDouble();
    final h = metrics.unitDouble + pad * 2;
    final hasFilters =
        widget.filters.isNotEmpty &&
        widget.mode != BuiFileDialogMode.selectDirectory;

    return Container(
      height: h,
      color: theme.fileHeader,
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _FileTextInput(
              controller: _fileNameController,
              focusNode: _fileNameFocusNode,
              semanticLabel: widget.mode == BuiFileDialogMode.selectDirectory
                  ? 'Selected Directory Name'
                  : 'File Name',
              hintText: widget.mode == BuiFileDialogMode.selectDirectory
                  ? 'Current directory'
                  : 'File name...',
              onSubmitted: (_) => unawaited(_confirmAction()),
            ),
          ),
          if (hasFilters) ...<Widget>[
            SizedBox(width: metrics.spaceX),
            _FileActionButton(
              label: widget.filters[_activeFilterIndex].label,
              icon: BuiIcons.filter,
              onPressed: () {
                setState(() {
                  _activeFilterIndex =
                      (_activeFilterIndex + 1) % widget.filters.length;
                  _rebuildVisibleEntries();
                });
              },
            ),
          ],
          SizedBox(width: metrics.spaceX * 1.5),
          _FileActionButton(label: 'Cancel', onPressed: widget.onCancel),
          SizedBox(width: metrics.spaceX),
          _FileActionButton(
            label: _resolvedConfirmLabel,
            isPrimary: true,
            onPressed: () => unawaited(_confirmAction()),
          ),
        ],
      ),
    );
  }

  Widget _buildOverwriteModalOverlay(BuiThemeData theme, BuiMetrics metrics) {
    final rad = theme.menuBack.roundness * metrics.unit;
    final pad = (12.0 * metrics.scale).roundToDouble();

    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x88000000),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 360.0 * metrics.scale),
            child: CustomPaint(
              painter: _ModalBoxShadowPainter(
                radius: rad,
                theme: theme,
                metrics: metrics,
              ),
              child: Container(
                padding: EdgeInsets.all(pad),
                decoration: BoxDecoration(
                  color: theme.menuBack.inner,
                  borderRadius: BorderRadius.circular(rad),
                  border: Border.all(
                    color: theme.menuBack.outline,
                    width: metrics.px,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const BuiIcon(
                          BuiIcons.warningLarge,
                          color: Color(0xFFE68A2E),
                        ),
                        SizedBox(width: metrics.spaceX * 2),
                        Expanded(
                          child: Text(
                            'Overwrite Existing File?',
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: theme.textHi,
                              bold: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: metrics.spaceY * 3),
                    Text(
                      'The file "${_pendingOverwriteName ?? ''}" already exists in this folder. Replace it?',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.menuBack.text,
                      ),
                    ),
                    SizedBox(height: metrics.spaceY * 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        _FileActionButton(
                          label: 'Cancel',
                          onPressed: () {
                            setState(() {
                              _pendingOverwritePath = null;
                              _pendingOverwriteName = null;
                            });
                          },
                        ),
                        SizedBox(width: metrics.spaceX),
                        _FileActionButton(
                          label: 'Overwrite',
                          isDanger: true,
                          onPressed: () => unawaited(
                            _confirmAction(bypassOverwritePrompt: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Internal File Browser Sub-Widgets (Strictly Reusing BuiWidgetPainter / Icons)
// =============================================================================

class _FileIconButton extends StatefulWidget {
  const _FileIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.enabled = true,
    this.selected = false,
    this.emboss = true,
    this.corners = BuiCorners.all,
    this.wcol,
  });

  final BuiIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool selected;
  final bool emboss;
  final int corners;
  final BuiWidgetColors? wcol;

  @override
  State<_FileIconButton> createState() => _FileIconButtonState();
}

class _FileIconButtonState extends State<_FileIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final size = metrics.unitDouble;
    final active = widget.enabled && widget.onPressed != null;

    var state = BuiWidgetState.none;
    if (!active) state |= BuiWidgetState.disabled;
    if (_hovered && active) state |= BuiWidgetState.hovered;
    if (widget.selected || _pressed) state |= BuiWidgetState.selected;

    return Semantics(
      button: true,
      enabled: active,
      selected: widget.selected,
      label: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _hovered = true);
          final ro = context.findRenderObject();
          if (ro is RenderBox && ro.hasSize) {
            final topLeft = ro.localToGlobal(Offset.zero);
            BuiScope.read(context).scheduleTooltip(
              owner: this,
              anchorGlobalRect: topLeft & ro.size,
              text: widget.tooltip,
            );
          }
        },
        onExit: (_) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
          BuiScope.read(context).cancelTooltip(this);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: active ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: active ? () => setState(() => _pressed = false) : null,
          onTapUp: active
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onPressed?.call();
                }
              : null,
          child: SizedBox(
            width: size,
            height: size,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _IconBtnPainter(
                    icon: widget.icon,
                    wcol: widget.wcol ?? theme.tool,
                    theme: theme,
                    metrics: metrics,
                    state: state,
                    corners: widget.corners,
                    emboss: widget.emboss,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _IconBtnPainter extends CustomPainter {
  const _IconBtnPainter({
    required this.icon,
    required this.wcol,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.emboss,
  });

  final BuiIconData icon;
  final BuiWidgetColors wcol;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool emboss;

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      emboss: emboss,
    );
    BuiIconPainter.paint(
      canvas,
      icon: icon,
      center: size.center(Offset.zero),
      size: metrics.iconSize,
      themeTextColor: resolved.text,
      opacity: (state & BuiWidgetState.disabled) != 0 ? 0.45 : 1.0,
    );
  }

  @override
  bool shouldRepaint(_IconBtnPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.corners != corners ||
      oldDelegate.emboss != emboss;
}

class _FileActionButton extends StatefulWidget {
  const _FileActionButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDanger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final BuiIconData? icon;
  final bool isPrimary;
  final bool isDanger;

  @override
  State<_FileActionButton> createState() => _FileActionButtonState();
}

class _FileActionButtonState extends State<_FileActionButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final enabled = widget.onPressed != null;

    var state = BuiWidgetState.none;
    if (!enabled) state |= BuiWidgetState.disabled;
    if (_hovered && enabled) state |= BuiWidgetState.hovered;
    if (_pressed || widget.isPrimary || widget.isDanger) {
      state |= BuiWidgetState.selected;
    }

    final baseWcol = widget.isDanger
        ? theme.tool.copyWith(
            innerSelected: const Color(0xFFB33A3A),
            outlineSelected: const Color(0xFFD9534F),
          )
        : (widget.isPrimary ? theme.radio : theme.tool);

    final textW = BuiTypography.measureWidth(widget.label, metrics: metrics);
    final iconSpace = widget.icon != null
        ? metrics.iconSize + metrics.spaceX
        : 0.0;
    final btnW = math.max(
      68.0 * metrics.scale,
      textW + iconSpace + metrics.padX * 2.4,
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTapUp: enabled
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onPressed?.call();
                }
              : null,
          child: SizedBox(
            width: btnW.roundToDouble(),
            height: metrics.unitDouble,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _ActionBtnPainter(
                    label: widget.label,
                    icon: widget.icon,
                    wcol: baseWcol,
                    theme: theme,
                    metrics: metrics,
                    state: state,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionBtnPainter extends CustomPainter {
  const _ActionBtnPainter({
    required this.label,
    required this.icon,
    required this.wcol,
    required this.theme,
    required this.metrics,
    required this.state,
  });

  final String label;
  final BuiIconData? icon;
  final BuiWidgetColors wcol;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
    );
    var left = metrics.padX;
    if (icon != null) {
      BuiIconPainter.paint(
        canvas,
        icon: icon!,
        center: Offset(left + metrics.iconSize * 0.5, size.height * 0.5),
        size: metrics.iconSize,
        themeTextColor: resolved.text,
      );
      left += metrics.iconSize + metrics.spaceX;
    }
    BuiTypography.paintText(
      canvas,
      label,
      Rect.fromLTRB(left, 0, size.width - metrics.padX, size.height),
      metrics: metrics,
      color: resolved.text,
      align: icon != null ? TextAlign.left : TextAlign.center,
    );
  }

  @override
  bool shouldRepaint(_ActionBtnPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.icon != icon ||
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _FileTextInput extends StatefulWidget {
  const _FileTextInput({
    required this.controller,
    required this.focusNode,
    required this.semanticLabel,
    this.hintText,
    this.leadingIcon,
    this.corners = BuiCorners.all,
    this.showClearButton = false,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String semanticLabel;
  final String? hintText;
  final BuiIconData? leadingIcon;
  final int corners;
  final bool showClearButton;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  State<_FileTextInput> createState() => _FileTextInputState();
}

class _FileTextInputState extends State<_FileTextInput> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focused = widget.focusNode.hasFocus;

    var state = BuiWidgetState.none;
    if (_hovered && !focused) state |= BuiWidgetState.hovered;
    if (focused) state |= BuiWidgetState.selected;

    final textStyle = BuiTypography.style(
      metrics: metrics,
      color: focused ? theme.textfield.textSelected : theme.textfield.text,
    );

    return Semantics(
      textField: true,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.focusNode.requestFocus(),
          child: SizedBox(
            height: metrics.unitDouble,
            child: CustomPaint(
              painter: _TextFieldBgPainter(
                theme: theme,
                metrics: metrics,
                state: state,
                corners: widget.corners,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: metrics.padX * 0.75),
                child: Row(
                  children: <Widget>[
                    if (widget.leadingIcon != null) ...<Widget>[
                      BuiIcon(
                        widget.leadingIcon,
                        size: metrics.iconSize * 0.9,
                        opacity: 0.7,
                      ),
                      SizedBox(width: metrics.spaceX),
                    ],
                    Expanded(
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: <Widget>[
                          if (widget.controller.text.isEmpty &&
                              widget.hintText != null)
                            IgnorePointer(
                              child: Text(
                                widget.hintText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textStyle.copyWith(
                                  color: theme.textfield.text.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                            ),
                          EditableText(
                            controller: widget.controller,
                            focusNode: widget.focusNode,
                            style: textStyle,
                            cursorColor: theme.cursor,
                            backgroundCursorColor: theme.selection,
                            selectionColor: theme.selection,
                            maxLines: 1,
                            onChanged: (String v) {
                              setState(() {});
                              widget.onChanged?.call(v);
                            },
                            onSubmitted: widget.onSubmitted,
                          ),
                        ],
                      ),
                    ),
                    if (widget.showClearButton && widget.onClear != null)
                      GestureDetector(
                        onTap: widget.onClear,
                        child: BuiIcon(
                          BuiIcons.x,
                          size: metrics.iconSize * 0.85,
                          opacity: 0.75,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TextFieldBgPainter extends CustomPainter {
  const _TextFieldBgPainter({
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );
  }

  @override
  bool shouldRepaint(_TextFieldBgPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.corners != corners;
}

class _SidebarSectionHeaderPainter extends CustomPainter {
  const _SidebarSectionHeaderPainter({
    required this.title,
    required this.isOpen,
    required this.theme,
    required this.metrics,
  });

  final String title;
  final bool isOpen;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final iconW = metrics.iconSize;
    BuiWidgetPainter.paintPanelChevron(
      canvas,
      Offset(iconW * 0.5, size.height * 0.5),
      iconW,
      theme.text,
      isOpen ? 1.0 : 0.0,
    );
    BuiTypography.paintText(
      canvas,
      title,
      Rect.fromLTRB(iconW + 2.0, 0, size.width, size.height),
      metrics: metrics,
      color: theme.text,
      bold: true,
    );
  }

  @override
  bool shouldRepaint(_SidebarSectionHeaderPainter oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.isOpen != isOpen ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _SidebarPlaceRow extends StatefulWidget {
  const _SidebarPlaceRow({
    required this.place,
    required this.selected,
    required this.onTap,
    this.onRemove,
  });

  final BuiFilePlace place;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  State<_SidebarPlaceRow> createState() => _SidebarPlaceRowState();
}

class _SidebarPlaceRowState extends State<_SidebarPlaceRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final rowH = (20.0 * metrics.scale).roundToDouble();

    Color bg = const Color(0x00000000);
    if (widget.selected) {
      bg = theme.listItem.innerSelected;
    } else if (_hovered) {
      bg = theme.listItem.innerSelected.withValues(alpha: 0.25);
    }

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.place.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            height: rowH,
            color: bg,
            padding: EdgeInsets.symmetric(horizontal: 6.0 * metrics.scale),
            child: Row(
              children: <Widget>[
                BuiIcon(
                  widget.place.icon,
                  size: metrics.iconSize * 0.9,
                  color: widget.selected ? theme.textHi : theme.text,
                ),
                SizedBox(width: metrics.spaceX * 1.2),
                Expanded(
                  child: Text(
                    widget.place.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: widget.selected ? theme.textHi : theme.text,
                    ),
                  ),
                ),
                if (widget.onRemove != null && _hovered)
                  GestureDetector(
                    onTap: widget.onRemove,
                    child: BuiIcon(
                      BuiIcons.x,
                      size: metrics.iconSize * 0.8,
                      opacity: 0.75,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColumnSortHeader extends StatefulWidget {
  const _ColumnSortHeader({
    required this.label,
    required this.active,
    required this.ascending,
    required this.onTap,
    this.alignRight = false,
  });

  final String label;
  final bool active;
  final bool ascending;
  final VoidCallback onTap;
  final bool alignRight;

  @override
  State<_ColumnSortHeader> createState() => _ColumnSortHeaderState();
}

class _ColumnSortHeaderState extends State<_ColumnSortHeader> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return Semantics(
      button: true,
      selected: widget.active,
      label: 'Sort by ${widget.label}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: ColoredBox(
            color: _hovered
                ? theme.text.withValues(alpha: 0.08)
                : const Color(0x00000000),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: metrics.padX),
              child: Row(
                mainAxisAlignment: widget.alignRight
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: widget.active ? theme.textHi : theme.text,
                        bold: widget.active,
                      ),
                    ),
                  ),
                  if (widget.active) ...<Widget>[
                    SizedBox(width: metrics.spaceX),
                    BuiIcon(
                      widget.ascending ? BuiIcons.triaUp : BuiIcons.triaDown,
                      size: metrics.iconSize * 0.75,
                      color: theme.textHi,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColumnResizeDivider extends StatelessWidget {
  const _ColumnResizeDivider({required this.onDragDelta});

  final ValueChanged<double> onDragDelta;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (DragUpdateDetails d) =>
            onDragDelta(d.delta.dx),
        child: SizedBox(
          width: 7.0 * metrics.scale,
          child: Center(
            child: Container(width: metrics.px, color: theme.panelOutline),
          ),
        ),
      ),
    );
  }
}

class _VerticalFileRow extends StatefulWidget {
  const _VerticalFileRow({
    required this.entry,
    required this.index,
    required this.selected,
    required this.active,
    required this.modifiedWidth,
    required this.sizeWidth,
    required this.onTap,
    this.renameEditor,
  });

  final BuiFileEntry entry;
  final int index;
  final bool selected;
  final bool active;
  final double modifiedWidth;
  final double sizeWidth;
  final VoidCallback onTap;
  final Widget? renameEditor;

  @override
  State<_VerticalFileRow> createState() => _VerticalFileRowState();
}

class _VerticalFileRowState extends State<_VerticalFileRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    Color bg = widget.index.isOdd
        ? theme.fileRowAlternate
        : const Color(0x00000000);
    if (widget.selected) {
      bg = theme.listItem.innerSelected;
    } else if (_hovered) {
      bg = theme.listItem.innerSelected.withValues(alpha: 0.22);
    }

    final textColor = widget.selected ? theme.textHi : theme.fileText;
    final mutedColor = textColor.withValues(alpha: 0.72);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.entry.name} ${widget.entry.formatSize()}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            color: bg,
            padding: EdgeInsets.symmetric(horizontal: metrics.padX),
            child: Row(
              children: <Widget>[
                BuiIcon(widget.entry.icon, size: metrics.iconSize),
                SizedBox(width: metrics.spaceX * 1.5),
                Expanded(
                  child:
                      widget.renameEditor ??
                      Text(
                        widget.entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: textColor,
                        ),
                      ),
                ),
                SizedBox(
                  width: widget.modifiedWidth,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: metrics.padX * 0.5,
                    ),
                    child: Text(
                      widget.entry.formatModified(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: mutedColor,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: widget.sizeWidth,
                  child: Text(
                    widget.entry.formatSize(),
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: mutedColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactColumnFileCell extends StatefulWidget {
  const _CompactColumnFileCell({
    required this.entry,
    required this.selected,
    required this.active,
    required this.onTap,
    this.renameEditor,
  });

  final BuiFileEntry entry;
  final bool selected;
  final bool active;
  final VoidCallback onTap;
  final Widget? renameEditor;

  @override
  State<_CompactColumnFileCell> createState() => _CompactColumnFileCellState();
}

class _CompactColumnFileCellState extends State<_CompactColumnFileCell> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    Color bg = const Color(0x00000000);
    if (widget.selected) {
      bg = theme.listItem.innerSelected;
    } else if (_hovered) {
      bg = theme.listItem.innerSelected.withValues(alpha: 0.22);
    }

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.entry.name,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: metrics.padX * 0.75),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(3.0 * metrics.scale),
            ),
            child: Row(
              children: <Widget>[
                BuiIcon(widget.entry.icon, size: metrics.iconSize),
                SizedBox(width: metrics.spaceX * 1.2),
                Expanded(
                  child:
                      widget.renameEditor ??
                      Text(
                        widget.entry.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: widget.selected
                              ? theme.textHi
                              : theme.fileText,
                        ),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbnailFileCard extends StatefulWidget {
  const _ThumbnailFileCard({
    required this.entry,
    required this.selected,
    required this.active,
    required this.onTap,
    this.renameEditor,
  });

  final BuiFileEntry entry;
  final bool selected;
  final bool active;
  final VoidCallback onTap;
  final Widget? renameEditor;

  @override
  State<_ThumbnailFileCard> createState() => _ThumbnailFileCardState();
}

class _ThumbnailFileCardState extends State<_ThumbnailFileCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final rad = (5.0 * metrics.scale).roundToDouble();

    final cardBg = widget.selected
        ? theme.listItem.innerSelected
        : (_hovered
              ? theme.box.inner.withValues(alpha: 0.92)
              : theme.box.inner.withValues(alpha: 0.55));
    final borderCol = widget.selected
        ? theme.radio.innerSelected
        : (_hovered ? theme.text.withValues(alpha: 0.28) : theme.box.outline);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.entry.name} (${widget.entry.badgeLabel})',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            padding: EdgeInsets.all((5.0 * metrics.scale).roundToDouble()),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(rad),
              border: Border.all(color: borderCol, width: metrics.px),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.fileBack.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(
                        math.max(2.0, rad - 2.0),
                      ),
                    ),
                    child: Stack(
                      children: <Widget>[
                        Center(
                          child: BuiIcon(
                            widget.entry.largeIcon,
                            size: (40.0 * metrics.scale).roundToDouble(),
                          ),
                        ),
                        Positioned(
                          right: 4.0 * metrics.scale,
                          bottom: 4.0 * metrics.scale,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4.0 * metrics.scale,
                              vertical: 1.5 * metrics.scale,
                            ),
                            decoration: BoxDecoration(
                              color: widget.entry.badgeColor(theme),
                              borderRadius: BorderRadius.circular(
                                2.5 * metrics.scale,
                              ),
                            ),
                            child: Text(
                              widget.entry.badgeLabel,
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: const Color(0xFFFFFFFF),
                                bold: true,
                                fontSizeOverride: 8.5 * metrics.scale,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 4.0 * metrics.scale),
                SizedBox(
                  height: (26.0 * metrics.scale).roundToDouble(),
                  child: Center(
                    child:
                        widget.renameEditor ??
                        Text(
                          widget.entry.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: widget.selected
                                ? theme.textHi
                                : theme.fileText,
                            fontSizeOverride: 10.5 * metrics.scale,
                          ),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FileScrollbarOverlay extends StatefulWidget {
  const _FileScrollbarOverlay({
    required this.controller,
    this.axis = Axis.vertical,
  });

  final ScrollController controller;
  final Axis axis;

  @override
  State<_FileScrollbarOverlay> createState() => _FileScrollbarOverlayState();
}

class _FileScrollbarOverlayState extends State<_FileScrollbarOverlay> {
  bool _hovered = false;
  bool _dragging = false;
  double _dragStartPointer = 0.0;
  double _dragStartOffset = 0.0;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        if (widget.controller.positions.length != 1) {
          return const SizedBox.shrink();
        }
        final pos = widget.controller.position;
        if (!pos.hasContentDimensions || pos.maxScrollExtent <= 0.5) {
          return const SizedBox.shrink();
        }
        final viewport = pos.viewportDimension;
        final content = viewport + pos.maxScrollExtent;

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final trackLen = widget.axis == Axis.vertical
                ? constraints.maxHeight
                : constraints.maxWidth;
            if (trackLen <= 8.0) return const SizedBox.shrink();
            final minThumb = math.min(24.0 * metrics.scale, trackLen * 0.5);
            final thumbLen = math.max(
              minThumb,
              trackLen * (viewport / content),
            );
            final availTrack = math.max(1.0, trackLen - thumbLen);
            final frac = (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
            final thumbStart = availTrack * frac;

            return MouseRegion(
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (PointerDownEvent ev) {
                  final p = widget.axis == Axis.vertical
                      ? ev.localPosition.dy
                      : ev.localPosition.dx;
                  if (p < thumbStart || p > thumbStart + thumbLen) {
                    final targetFrac = ((p - thumbLen * 0.5) / availTrack)
                        .clamp(0.0, 1.0);
                    widget.controller.jumpTo(targetFrac * pos.maxScrollExtent);
                  }
                  setState(() {
                    _dragging = true;
                    _dragStartPointer = p;
                    _dragStartOffset = widget.controller.offset;
                  });
                },
                onPointerMove: (PointerMoveEvent ev) {
                  if (!_dragging) return;
                  final p = widget.axis == Axis.vertical
                      ? ev.localPosition.dy
                      : ev.localPosition.dx;
                  final deltaTrack = p - _dragStartPointer;
                  final nextOffset =
                      _dragStartOffset +
                      (deltaTrack / availTrack) * pos.maxScrollExtent;
                  widget.controller.jumpTo(
                    nextOffset.clamp(0.0, pos.maxScrollExtent),
                  );
                },
                onPointerUp: (_) => setState(() => _dragging = false),
                onPointerCancel: (_) => setState(() => _dragging = false),
                child: CustomPaint(
                  painter: _View2dScrollbarPainter(
                    axis: widget.axis,
                    thumbStart: thumbStart,
                    thumbLength: thumbLen,
                    hoveredOrDragging: _hovered || _dragging,
                    theme: theme,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _View2dScrollbarPainter extends CustomPainter {
  const _View2dScrollbarPainter({
    required this.axis,
    required this.thumbStart,
    required this.thumbLength,
    required this.hoveredOrDragging,
    required this.theme,
  });

  final Axis axis;
  final double thumbStart;
  final double thumbLength;
  final bool hoveredOrDragging;
  final BuiThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rad = Radius.circular(
      (axis == Axis.vertical ? size.width : size.height) * 0.5,
    );
    if (hoveredOrDragging && theme.scroll.inner.a > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, rad),
        Paint()..color = theme.scroll.inner,
      );
    }
    final thumbRect = axis == Axis.vertical
        ? Rect.fromLTWH(0, thumbStart, size.width, thumbLength)
        : Rect.fromLTWH(thumbStart, 0, thumbLength, size.height);
    final baseCol = hoveredOrDragging
        ? theme.scroll.innerSelected
        : theme.scroll.item;
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, rad),
      Paint()..color = baseCol,
    );
  }

  @override
  bool shouldRepaint(_View2dScrollbarPainter oldDelegate) =>
      oldDelegate.thumbStart != thumbStart ||
      oldDelegate.thumbLength != thumbLength ||
      oldDelegate.hoveredOrDragging != hoveredOrDragging ||
      oldDelegate.theme != theme;
}

class _ModalBoxShadowPainter extends CustomPainter {
  const _ModalBoxShadowPainter({
    required this.radius,
    required this.theme,
    required this.metrics,
  });

  final double radius;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      Offset.zero & size,
      radius: radius,
      theme: theme,
      metrics: metrics,
    );
  }

  @override
  bool shouldRepaint(_ModalBoxShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
