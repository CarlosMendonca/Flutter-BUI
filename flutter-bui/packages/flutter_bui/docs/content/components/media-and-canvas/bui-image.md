---
title: BuiImage
weight: 1
description: "BuiImage displays bounded raster images and security-sanitized SVG markup with optional alpha checkerboard backdrop and error fallback."
---

`BuiImage` displays raster images (`provider`, `.asset`, `.memory`) decoded through `ResizeImage.resizeIfNeeded` (capped at `4096px` to block decompression bombs) as well as inline SVGs (`.svg`) passed through `BuiImage.sanitizeSvg` (stripping DTDs, `<!ENTITY>`, `<script>`, `<foreignObject>`, inline `on*` handlers, and external `href`s).

## Blender Interaction Parity

- Optional Blender alpha checkerboard (`showCheckerboard: true`) for inspecting transparent textures and sprites.
- Renders `BuiIcons.imageData` gracefully on decode error or custom `errorBuilder`.

## Variations

### Sanitized Inline SVG Viewer

Render crisp vector diagrams safely with `BuiImage.svg(...)`.

{{< flutter-preview route="/media-and-canvas/bui-image/sanitized-svg" height="230px" title="BuiImage — Sanitized Inline SVG Viewer" mode="auto" >}}
```dart
const BuiImage.svg(
  studioCubeSvg,
  width: 140,
  height: 140,
  borderRadius: 6,
  semanticLabel: 'Isometric studio cube wireframe',
);
```
{{< /flutter-preview >}}

### Alpha Checkerboard & Tint

Toggle Blender's transparency checkerboard backdrop and color tinting live.

{{< flutter-preview route="/media-and-canvas/bui-image/checkerboard-tint" height="250px" title="BuiImage — Alpha Checkerboard & Tint" mode="click" >}}
```dart
BuiImage.svg(
  studioCubeSvg,
  width: 132,
  height: 132,
  showCheckerboard: checkerboard,
  borderRadius: 6,
  tintColor: tinted ? const Color(0xFFD69E2E) : null,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `provider` | `ImageProvider<Object>?` | `null` | Generic Flutter `ImageProvider` source. |
| `assetPath` | `String?` | `null` | Asset path (or positional argument to `BuiImage.asset`). |
| `assetPackage` | `String?` | `null` | Optional package name for asset resolution. |
| `bytes` | `Uint8List?` | `null` | Encoded raster bytes (or positional argument to `BuiImage.memory`). |
| `svgString` | `String?` | `null` | Raw SVG XML sanitized before rendering (positional in `BuiImage.svg`). |
| `width` | `double?` | `null` | Optional explicit width. |
| `height` | `double?` | `null` | Optional explicit height. |
| `fit` | `BoxFit` | `BoxFit.contain` | How the image is inscribed into its box. |
| `alignment` | `AlignmentGeometry` | `Alignment.center` | Image alignment inside bounds. |
| `showCheckerboard` | `bool` | `false` | Paints Blender's alpha checkerboard behind transparent areas. |
| `borderRadius` | `double` | `0.0` | Corner clipping radius in logical pixels. |
| `tintColor` | `Color?` | `null` | Optional color tint applied to the image/SVG. |
| `filterQuality` | `FilterQuality` | `FilterQuality.medium` | Raster sampling filter quality. |
| `semanticLabel` | `String?` | `null` | Accessibility description. |
| `placeholderBuilder` | `WidgetBuilder?` | `null` | Custom builder shown while loading. |
| `errorBuilder` | `WidgetBuilder?` | `null` | Custom builder shown on image load failure. |
