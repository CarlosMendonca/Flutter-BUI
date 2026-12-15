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

import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';

/// Security-hardened Blender image & SVG display widget.
///
/// Supports:
/// - Raster [ImageProvider]s ([provider]), bundled assets ([assetPath]), or raw
///   encoded [bytes], decoded via [ResizeImage.resizeIfNeeded] bounded to
///   `min(layoutPx * dpr, 4096)` to prevent decompression-bomb OOMs.
/// - Vector [svgString] inputs sanitized by [sanitizeSvg] (stripping DTDs,
///   `<!ENTITY>`, `<script>`, `<foreignObject>`, `<xi:include>`,
///   `<sodipodi:namedview>` / `</sodipodi:namedview>`, inline `on*` handlers,
///   and external/javascript `href`s) before rendering via `flutter_svg`.
/// - Optional Blender alpha checkerboard backdrop ([showCheckerboard]), error
///   placeholder (`BuiIcons.imageData`), reduced-motion respect via
///   `BuiScope.animationsEnabledOf`, and full `Semantics`.
class BuiImage extends StatelessWidget {
  const BuiImage({
    super.key,
    this.provider,
    this.assetPath,
    this.assetPackage,
    this.bytes,
    this.svgString,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.showCheckerboard = false,
    this.borderRadius = 0.0,
    this.tintColor,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.placeholderBuilder,
    this.errorBuilder,
  });

  /// Convenience constructor for sanitized inline SVG XML.
  const BuiImage.svg(
    String svg, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.showCheckerboard = false,
    this.borderRadius = 0.0,
    this.tintColor,
    this.semanticLabel,
    this.placeholderBuilder,
    this.errorBuilder,
  }) : svgString = svg,
       provider = null,
       assetPath = null,
       assetPackage = null,
       bytes = null,
       filterQuality = FilterQuality.medium;

  /// Convenience constructor for in-memory raster image bytes.
  const BuiImage.memory(
    Uint8List imageBytes, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.showCheckerboard = false,
    this.borderRadius = 0.0,
    this.tintColor,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.placeholderBuilder,
    this.errorBuilder,
  }) : bytes = imageBytes,
       provider = null,
       assetPath = null,
       assetPackage = null,
       svgString = null;

  /// Convenience constructor for bundled asset images.
  const BuiImage.asset(
    String asset, {
    super.key,
    this.assetPackage,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.showCheckerboard = false,
    this.borderRadius = 0.0,
    this.tintColor,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.placeholderBuilder,
    this.errorBuilder,
  }) : assetPath = asset,
       provider = null,
       bytes = null,
       svgString = null;

  /// Maximum decoded raster pixel edge (`4096px`) guarding against image bombs.
  static const int maxDecodeDimension = 4096;

  /// Maximum accepted SVG input length (`4 MiB`) guarding against XML DoS.
  static const int maxSvgCharacters = 4 * 1024 * 1024;

  final ImageProvider<Object>? provider;
  final String? assetPath;
  final String? assetPackage;
  final Uint8List? bytes;
  final String? svgString;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final bool showCheckerboard;
  final double borderRadius;
  final Color? tintColor;
  final FilterQuality filterQuality;
  final String? semanticLabel;
  final WidgetBuilder? placeholderBuilder;
  final WidgetBuilder? errorBuilder;

  static final RegExp _doctypeWithSubsetRe = RegExp(
    r'<!DOCTYPE\b[^>\[]*(\[[\s\S]*?\])?\s*>',
    caseSensitive: false,
  );
  static final RegExp _entityDeclRe = RegExp(
    r'<!ENTITY\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _xmlStylesheetPiRe = RegExp(
    r'<\?xml-stylesheet\b[\s\S]*?\?>',
    caseSensitive: false,
  );
  static final RegExp _dangerousBlockTagsRe = RegExp(
    r'<\s*(script|foreignObject|iframe|object|embed|xi:include)\b[^>]*>[\s\S]*?<\s*/\s*\1\s*>',
    caseSensitive: false,
  );
  static final RegExp _dangerousSelfClosingTagsRe = RegExp(
    r'<\s*(script|foreignObject|iframe|object|embed|xi:include)\b[^>]*/\s*>',
    caseSensitive: false,
  );
  static final RegExp _sodipodiBlockRe = RegExp(
    r'<\s*sodipodi:namedview\b[^>]*>[\s\S]*?<\s*/\s*sodipodi:namedview\s*>',
    caseSensitive: false,
  );
  static final RegExp _sodipodiLooseTagRe = RegExp(
    r'</?\s*sodipodi:[a-zA-Z0-9_-]+\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _inlineEventAttrRe = RegExp(
    r'''\s+on[a-zA-Z0-9_-]+\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)''',
    caseSensitive: false,
  );
  static final RegExp _externalHrefAttrRe = RegExp(
    r'''\s+(?:xlink:)?href\s*=\s*("([^"]*)"|'([^']*)')''',
    caseSensitive: false,
  );
  static final RegExp _svgRootCheckRe = RegExp(
    r'<\s*svg\b',
    caseSensitive: false,
  );

  static const int _maxSanitizedSvgCacheEntries = 32;
  static const int _maxCacheableSvgLength = 128 * 1024;
  static final LinkedHashMap<String, String?> _sanitizedSvgCache =
      LinkedHashMap<String, String?>();

  /// Sanitizes untrusted SVG XML before passing to `SvgPicture.string`:
  /// - Rejects `\x00` null bytes and oversized payloads (`> 4 MiB`).
  /// - Strips `<!DOCTYPE ...>`, `<!ENTITY ...>`, and `<?xml-stylesheet ...?>`
  ///   to block XXE and Billion-Laughs entity expansion.
  /// - Strips `<script>`, `<foreignObject>`, `<iframe>`, `<object>`, `<embed>`,
  ///   and `<xi:include>` elements.
  /// - Strips `<sodipodi:namedview>` / `</sodipodi:namedview>` metadata tags.
  /// - Strips inline `on*=` event attributes and non-fragment (`http:`,
  ///   `https:`, `javascript:`, `file:`, `data:text/html`) `href` values.
  ///
  /// Results for inputs up to 128 KiB are memoized in a bounded LRU cache so
  /// widget rebuilds do not re-run the regex passes.
  ///
  /// Returns `null` if the resulting markup is empty or lacks an `<svg>` root.
  static String? sanitizeSvg(String rawSvg) {
    if (rawSvg.isEmpty ||
        rawSvg.length > maxSvgCharacters ||
        rawSvg.contains('\x00')) {
      return null;
    }

    if (_sanitizedSvgCache.containsKey(rawSvg)) {
      final cached = _sanitizedSvgCache.remove(rawSvg);
      _sanitizedSvgCache[rawSvg] = cached;
      return cached;
    }

    var cleaned = rawSvg
        .replaceAll(_doctypeWithSubsetRe, '')
        .replaceAll(_entityDeclRe, '')
        .replaceAll(_xmlStylesheetPiRe, '')
        .replaceAll(_sodipodiBlockRe, '')
        .replaceAll(_sodipodiLooseTagRe, '');

    // Iteratively strip nested dangerous blocks (`<script>`, `<foreignObject>`, etc.).
    for (var pass = 0; pass < 3; pass++) {
      final prev = cleaned;
      cleaned = cleaned
          .replaceAll(_dangerousBlockTagsRe, '')
          .replaceAll(_dangerousSelfClosingTagsRe, '');
      if (cleaned == prev) break;
    }

    cleaned = cleaned.replaceAll(_inlineEventAttrRe, '');

    cleaned = cleaned.replaceAllMapped(_externalHrefAttrRe, (Match m) {
      final val = (m.group(2) ?? m.group(3) ?? '').trim();
      if (val.startsWith('#')) {
        return m.group(0)!;
      }
      final lower = val.toLowerCase();
      if (lower.startsWith('data:image/png;base64,') ||
          lower.startsWith('data:image/jpeg;base64,') ||
          lower.startsWith('data:image/webp;base64,')) {
        return m.group(0)!;
      }
      return '';
    });

    final result = _svgRootCheckRe.hasMatch(cleaned) ? cleaned : null;
    if (rawSvg.length <= _maxCacheableSvgLength) {
      if (_sanitizedSvgCache.length >= _maxSanitizedSvgCacheEntries) {
        _sanitizedSvgCache.remove(_sanitizedSvgCache.keys.first);
      }
      _sanitizedSvgCache[rawSvg] = result;
    }
    return result;
  }

  ImageProvider<Object>? _resolveBaseProvider() {
    if (provider != null) return provider;
    if (bytes != null && bytes!.isNotEmpty) {
      return MemoryImage(bytes!);
    }
    if (assetPath != null && assetPath!.isNotEmpty) {
      return AssetImage(assetPath!, package: assetPackage);
    }
    return null;
  }

  int _boundedTargetPixels(
    double? explicitExtent,
    double maxConstraint,
    double dpr,
  ) {
    final logical =
        explicitExtent ??
        (maxConstraint.isFinite && maxConstraint > 0 ? maxConstraint : null);
    if (logical == null) {
      return maxDecodeDimension;
    }
    final physical = (logical * dpr).ceil();
    return physical.clamp(1, maxDecodeDimension);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final animationsEnabled = BuiScope.animationsEnabledOf(context);

    Widget content = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (svgString != null) {
          final sanitized = sanitizeSvg(svgString!);
          if (sanitized == null) {
            return _buildErrorFallback(context, theme, metrics);
          }
          return SvgPicture.string(
            sanitized,
            width: width,
            height: height,
            fit: fit,
            alignment: alignment,
            colorFilter: tintColor != null
                ? ColorFilter.mode(tintColor!, BlendMode.srcIn)
                : null,
            placeholderBuilder: placeholderBuilder,
            errorBuilder: (BuildContext ctx, Object _, StackTrace _) =>
                _buildErrorFallback(ctx, theme, metrics),
          );
        }

        final baseProvider = _resolveBaseProvider();
        if (baseProvider == null) {
          return _buildErrorFallback(context, theme, metrics);
        }

        final dpr =
            View.maybeOf(context)?.devicePixelRatio ??
            MediaQuery.maybeDevicePixelRatioOf(context) ??
            1.0;

        final hasExplicitOrTightW =
            width != null ||
            (constraints.hasBoundedWidth && constraints.maxWidth > 0);
        final hasExplicitOrTightH =
            height != null ||
            (constraints.hasBoundedHeight && constraints.maxHeight > 0);

        int? cacheWidth;
        int? cacheHeight;
        if (hasExplicitOrTightW && !hasExplicitOrTightH) {
          cacheWidth = _boundedTargetPixels(width, constraints.maxWidth, dpr);
        } else if (!hasExplicitOrTightW && hasExplicitOrTightH) {
          cacheHeight = _boundedTargetPixels(
            height,
            constraints.maxHeight,
            dpr,
          );
        } else if (hasExplicitOrTightW && hasExplicitOrTightH) {
          // Bound the larger target axis while preserving native aspect ratio.
          final targetW = _boundedTargetPixels(
            width,
            constraints.maxWidth,
            dpr,
          );
          final targetH = _boundedTargetPixels(
            height,
            constraints.maxHeight,
            dpr,
          );
          if (targetW >= targetH) {
            cacheWidth = targetW;
          } else {
            cacheHeight = targetH;
          }
        } else {
          // Unbounded on both axes: still cap at maxDecodeDimension (4096) to prevent OOM!
          cacheWidth = maxDecodeDimension;
        }

        final boundedProvider = ResizeImage.resizeIfNeeded(
          cacheWidth,
          cacheHeight,
          baseProvider,
        );

        return Image(
          image: boundedProvider,
          width: width,
          height: height,
          fit: fit,
          alignment: alignment,
          color: tintColor,
          colorBlendMode: tintColor != null ? BlendMode.srcIn : null,
          filterQuality: filterQuality,
          gaplessPlayback: true,
          frameBuilder:
              (
                BuildContext ctx,
                Widget child,
                int? frame,
                bool wasSynchronouslyLoaded,
              ) {
                if (wasSynchronouslyLoaded || !animationsEnabled) {
                  return child;
                }
                if (frame == null) {
                  return placeholderBuilder?.call(ctx) ??
                      const SizedBox.shrink();
                }
                return child;
              },
          errorBuilder: (BuildContext ctx, Object _, StackTrace? _) =>
              _buildErrorFallback(ctx, theme, metrics),
        );
      },
    );

    if (showCheckerboard) {
      content = CustomPaint(
        painter: _CheckerboardBackdropPainter(scale: metrics.scale),
        child: content,
      );
    }

    if (borderRadius > 0.0) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius * metrics.scale),
        child: content,
      );
    }

    if (width != null || height != null) {
      content = SizedBox(width: width, height: height, child: content);
    }

    return Semantics(
      image: true,
      label: semanticLabel ?? 'Image',
      child: content,
    );
  }

  Widget _buildErrorFallback(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    if (errorBuilder != null) {
      return errorBuilder!(context);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.box.inner,
        border: Border.all(color: theme.box.outline, width: metrics.px),
      ),
      child: Center(
        child: BuiIcon(
          BuiIcons.imageData,
          size: math.max(16.0, 24.0 * metrics.scale),
          opacity: 0.65,
        ),
      ),
    );
  }
}

class _CheckerboardBackdropPainter extends CustomPainter {
  const _CheckerboardBackdropPainter({required this.scale});

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    BuiWidgetPainter.paintCheckerboard(canvas, Offset.zero & size, scale);
  }

  @override
  bool shouldRepaint(_CheckerboardBackdropPainter oldDelegate) =>
      oldDelegate.scale != scale;
}
