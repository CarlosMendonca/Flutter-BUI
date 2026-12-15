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
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../core/bui_scope.dart';
import 'bui_icon_data.dart';
import 'bui_icons_data.g.dart';

/// Resolves an icon reference accepted across all `flutter_bui` APIs:
/// either a typed [BuiIconData] (`BuiIcons.meshCube`), an uppercase Blender
/// icon name (`'MESH_CUBE'`), or an integer BUI icon ID.
BuiIconData? resolveBuiIcon(Object? icon) {
  if (icon == null) return null;
  if (icon is BuiIconData) return icon.name == 'NONE' ? null : icon;
  if (icon is String) {
    final trimmed = icon.trim();
    if (trimmed.isEmpty || trimmed.toUpperCase() == 'NONE') return null;
    return BuiIcons.byName(trimmed);
  }
  if (icon is int) {
    final data = BuiIcons.byId(icon);
    return (data == null || data.name == 'NONE') ? null : data;
  }
  return null;
}

class _BuiSliceBytesLoader extends BytesLoader {
  const _BuiSliceBytesLoader(this.iconId, this.slice);

  final int iconId;
  final ByteData slice;

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      SynchronousFuture<ByteData>(slice);

  @override
  Object cacheKey(BuildContext? context) => iconId;

  @override
  bool operator ==(Object other) =>
      other is _BuiSliceBytesLoader && other.iconId == iconId;

  @override
  int get hashCode => iconId.hashCode;

  @override
  String toString() => '_BuiSliceBytesLoader($iconId)';
}

/// Manages the precompiled `bui_icons.bin` `.vec` pack and a 512-entry LRU
/// cache of decoded [PictureInfo] objects so `CustomPainter`s can draw any of
/// the 787 Blender icons synchronously with zero frame hitching.
class BuiIconCache extends ChangeNotifier {
  BuiIconCache._();

  static final BuiIconCache instance = BuiIconCache._();

  static const int _maxCachedPictures = 512;
  static const String _assetPath =
      'packages/flutter_bui/assets/icons/bui_icons.bin';
  static const String _localFallbackAssetPath = 'assets/icons/bui_icons.bin';

  Uint8List? _packBytes;
  Future<void>? _loadFuture;
  final LinkedHashMap<int, PictureInfo> _lru =
      LinkedHashMap<int, PictureInfo>();
  final Set<int> _loadingIds = <int>{};

  bool get isPackLoaded => _packBytes != null;

  /// Preloads `bui_icons.bin` from [rootBundle] (safe to call multiple times).
  Future<void> ensureLoaded([AssetBundle? bundle]) {
    if (_packBytes != null) return SynchronousFuture<void>(null);
    if (_loadFuture != null) return _loadFuture!;

    final targetBundle = bundle ?? rootBundle;
    _loadFuture = () async {
      try {
        ByteData bd;
        try {
          bd = await targetBundle.load(_assetPath);
        } catch (_) {
          bd = await targetBundle.load(_localFallbackAssetPath);
        }
        // Copy into an owned 8-byte aligned Uint8List buffer.
        final copy = Uint8List(bd.lengthInBytes);
        copy.setRange(
          0,
          bd.lengthInBytes,
          bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
        );
        _packBytes = copy;
        notifyListeners();
      } catch (_) {
        _loadFuture = null;
      }
    }();
    return _loadFuture!;
  }

  /// Injects raw pack bytes directly (useful for deterministic headless golden tests).
  @visibleForTesting
  void injectPackBytes(Uint8List bytes) {
    final aligned = Uint8List(bytes.length)..setAll(0, bytes);
    _packBytes = aligned;
    notifyListeners();
  }

  PictureInfo? getPicture(BuiIconData icon) {
    if (!icon.isSvg) return null;
    final existing = _lru.remove(icon.id);
    if (existing != null) {
      _lru[icon.id] = existing;
      return existing;
    }

    final pack = _packBytes;
    if (pack == null) {
      unawaited(ensureLoaded());
      return null;
    }
    if (icon.packOffset < 0 ||
        icon.packOffset + icon.packLength > pack.length) {
      return null;
    }

    if (_loadingIds.contains(icon.id)) {
      return null;
    }

    final slice = ByteData.sublistView(
      pack,
      icon.packOffset,
      icon.packOffset + icon.packLength,
    );
    _loadingIds.add(icon.id);
    var completedSync = false;
    PictureInfo? decoded;
    vg
        .loadPicture(_BuiSliceBytesLoader(icon.id, slice), null)
        .then(
          (PictureInfo info) {
            _loadingIds.remove(icon.id);
            decoded = info;
            if (_lru.length >= _maxCachedPictures &&
                !_lru.containsKey(icon.id)) {
              final oldestKey = _lru.keys.first;
              _lru.remove(oldestKey)?.picture.dispose();
            }
            _lru[icon.id] = info;
            if (completedSync) {
              notifyListeners();
            }
          },
          onError: (Object _) {
            _loadingIds.remove(icon.id);
          },
        );
    completedSync = true;
    return decoded;
  }
}

/// Direct `Canvas` icon renderer used by both [BuiIcon] and `CustomPainter`
/// controls (`BuiButton`, `BuiDropdown`, `BuiTreeView`, `BuiMenuBar`, etc.).
abstract final class BuiIconPainter {
  /// Paints [icon] centered at [center] with pixel width/height [size].
  ///
  /// Coloring follows `bk_icon` in `kit_draw.c`:
  /// - If [colorOverride] is non-null, uses it (unless `icon.isMultiColor`).
  /// - Otherwise if `icon.defaultTint` is non-null (`kind` 1..8 outliner category
  ///   or explicit procedural tint), uses `icon.defaultTint`.
  /// - Otherwise uses [themeTextColor].
  static void paint(
    Canvas canvas, {
    required BuiIconData icon,
    required Offset center,
    required double size,
    required Color themeTextColor,
    Color? colorOverride,
    double opacity = 1.0,
  }) {
    if (icon.name == 'NONE' || size <= 0 || opacity <= 0) return;

    final baseColor = colorOverride ?? icon.defaultTint ?? themeTextColor;
    final effectiveAlpha = (baseColor.a * opacity).clamp(0.0, 1.0);
    final tintColor = baseColor.withValues(alpha: effectiveAlpha);

    if (icon.isSvg) {
      final picInfo = BuiIconCache.instance.getPicture(icon);
      if (picInfo != null &&
          picInfo.size.width > 0 &&
          picInfo.size.height > 0) {
        final drawSize = size.roundToDouble();
        final left = (center.dx - drawSize * 0.5).roundToDouble();
        final top = (center.dy - drawSize * 0.5).roundToDouble();
        final dstRect = Rect.fromLTWH(left, top, drawSize, drawSize);

        canvas.saveLayer(
          dstRect,
          Paint()
            ..colorFilter = icon.isMultiColor
                ? (effectiveAlpha < 0.999
                      ? ColorFilter.mode(
                          Color.from(
                            alpha: effectiveAlpha,
                            red: 1,
                            green: 1,
                            blue: 1,
                          ),
                          BlendMode.modulate,
                        )
                      : null)
                : ColorFilter.mode(tintColor, BlendMode.srcIn),
        );
        canvas.translate(left, top);
        canvas.scale(
          drawSize / picInfo.size.width,
          drawSize / picInfo.size.height,
        );
        canvas.drawPicture(picInfo.picture);
        canvas.restore();
        return;
      }
    }

    if (icon.proceduralOps.isNotEmpty) {
      _paintProcedural(canvas, icon, center, size, tintColor);
    }
  }

  static void _paintProcedural(
    Canvas canvas,
    BuiIconData icon,
    Offset center,
    double s,
    Color penColor,
  ) {
    final x = center.dx - s * 0.5;
    final y = center.dy - s * 0.5;
    final lw = math.max(1.0, s * 0.085);

    double px(double v) => x + v * s;
    double py(double v) => y + v * s;

    for (final op in icon.proceduralOps) {
      Color c;
      if (op.colorMode == 2) {
        final expCol = Color(op.rgba);
        c = expCol.withValues(alpha: (expCol.a * penColor.a).clamp(0.0, 1.0));
      } else if (op.colorMode == 1) {
        c = penColor.withValues(alpha: (penColor.a * op.k).clamp(0.0, 1.0));
      } else {
        c = penColor;
      }
      final a = op.args;
      switch (op.op) {
        case BuiIconOpcode.line:
          canvas.drawLine(
            Offset(px(a[0]), py(a[1])),
            Offset(px(a[2]), py(a[3])),
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = lw * a[4]
              ..strokeCap = StrokeCap.round,
          );
        case BuiIconOpcode.poly:
          if (op.points.length >= 6) {
            final path = Path()..moveTo(px(op.points[0]), py(op.points[1]));
            for (var i = 2; i + 1 < op.points.length; i += 2) {
              path.lineTo(px(op.points[i]), py(op.points[i + 1]));
            }
            path.close();
            canvas.drawPath(path, Paint()..color = c);
          }
        case BuiIconOpcode.disc:
          canvas.drawCircle(
            Offset(px(a[0]), py(a[1])),
            a[2] * s,
            Paint()..color = c,
          );
        case BuiIconOpcode.ring:
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(px(a[0]), py(a[1])),
              width: a[2] * s * 2.0,
              height: a[3] * s * 2.0,
            ),
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = lw * a[4],
          );
        case BuiIconOpcode.rect:
          canvas.drawRect(
            Rect.fromLTWH(px(a[0]), py(a[1]), a[2] * s, a[3] * s),
            Paint()..color = c,
          );
        case BuiIconOpcode.frame:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(px(a[0]), py(a[1]), a[2] * s, a[3] * s),
              Radius.circular(a[4] * s),
            ),
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = lw * a[5],
          );
        case BuiIconOpcode.box:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(px(a[0]), py(a[1]), a[2] * s, a[3] * s),
              Radius.circular(a[4] * s),
            ),
            Paint()..color = c,
          );
      }
    }
  }
}

/// Standalone widget that renders any of the 787 Blender & BUI icons.
class BuiIcon extends StatelessWidget {
  const BuiIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.opacity = 1.0,
    this.semanticLabel,
  });

  /// Accepts a [BuiIconData] (`BuiIcons.meshCube`) or Blender string (`'MESH_CUBE'`).
  final Object? icon;
  final double? size;
  final Color? color;
  final double opacity;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveBuiIcon(icon);
    final metrics = BuiScope.metricsOf(context);
    final theme = BuiScope.themeOf(context);
    final effectiveSize = size ?? metrics.iconSize;

    if (resolved == null) {
      return SizedBox(width: effectiveSize, height: effectiveSize);
    }

    Widget paintWidget = ListenableBuilder(
      listenable: BuiIconCache.instance,
      builder: (context, _) {
        return CustomPaint(
          size: Size.square(effectiveSize),
          painter: _BuiSingleIconPainter(
            icon: resolved,
            themeTextColor: theme.text,
            colorOverride: color,
            opacity: opacity,
          ),
        );
      },
    );

    if (semanticLabel != null) {
      paintWidget = Semantics(
        label: semanticLabel,
        image: true,
        child: paintWidget,
      );
    }
    return paintWidget;
  }
}

class _BuiSingleIconPainter extends CustomPainter {
  const _BuiSingleIconPainter({
    required this.icon,
    required this.themeTextColor,
    required this.colorOverride,
    required this.opacity,
  });

  final BuiIconData icon;
  final Color themeTextColor;
  final Color? colorOverride;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    BuiIconPainter.paint(
      canvas,
      icon: icon,
      center: size.center(Offset.zero),
      size: math.min(size.width, size.height),
      themeTextColor: themeTextColor,
      colorOverride: colorOverride,
      opacity: opacity,
    );
  }

  @override
  bool shouldRepaint(_BuiSingleIconPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.themeTextColor != themeTextColor ||
      oldDelegate.colorOverride != colorOverride ||
      oldDelegate.opacity != opacity;
}
