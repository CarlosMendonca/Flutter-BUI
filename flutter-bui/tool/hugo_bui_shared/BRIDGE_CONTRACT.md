# Flutter-BUI Hugo Shared Module & Playground Bridge Contract

This document defines the exact integration contract between each package's Hugo/Hextra site (`packages/<pkg>/docs/`), the shared Hugo module (`flutter-bui/tool/hugo_bui_shared/`), the shared Dart playground runtime (`flutter-bui/tool/bui_playground_shared/`), and each package's Flutter Web playground (`packages/<pkg>/docs/playground/`).

---

## 1. Hugo Module Import (`docs/go.mod` & `docs/hugo.yaml`)

Each package's `packages/<pkg>/docs/go.mod` imports `hugo_bui_shared` via a local `replace` directive and pins Hextra `v0.13.0`:

```go
module github.com/CarlosMendonca/Flutter-BUI/packages/<pkg>/docs

go 1.26

require (
	github.com/CarlosMendonca/Flutter-BUI/tool/hugo_bui_shared v0.0.0
	github.com/imfing/hextra v0.13.0 // indirect
)

replace github.com/CarlosMendonca/Flutter-BUI/tool/hugo_bui_shared => ../../../tool/hugo_bui_shared
```

In `packages/<pkg>/docs/hugo.yaml`, list `hugo_bui_shared` **before** `hextra` so shared layouts, shortcodes, CSS, and JS override Hextra defaults:

```yaml
module:
  hugoVersion:
    extended: true
    min: "0.146.0"
  imports:
    - path: github.com/CarlosMendonca/Flutter-BUI/tool/hugo_bui_shared
    - path: github.com/imfing/hextra

markup:
  goldmark:
    renderer:
      unsafe: true
  highlight:
    noClasses: false
```

`hugo_bui_shared` automatically provides:
- `assets/css/custom.css` (Blender 5.x `#4772B3` palette, `:focus-visible` outlines, scrollable parameter tables, `.site-btn`, `.bui-preview-card`, `.bui-stage`, `.bui-variant-card`, `@media (pointer: coarse)` touch targets, and `@media (prefers-reduced-motion: reduce)`)
- `assets/js/bui-playground-bridge.js` (loaded automatically by `layouts/_partials/custom/head-end.html`)
- `layouts/404.html`, `layouts/robots.txt`, `layouts/_partials/custom/footer.html`

---

## 2. Shortcode Signatures

### `action-button`
```markdown
{{< action-button href="guides/getting-started/" label="Get Started" variant="primary" >}}
{{< action-button href="https://github.com/CarlosMendonca/Flutter-BUI" label="GitHub" variant="secondary" >}}
```
- `href` (required; build fails via `errorf` if omitted): relative path (passed through `relURL`) or `http(s)://` URL (opens in `_blank`).
- `label` (required; `text` also accepted as fallback): button label.
- `variant`: strictly `"primary"` | `"secondary"` (default `"secondary"`; invalid values fail build via `errorf`).

### `flutter-preview`
Standalone Preview | Code card with WAI-ARIA tablist keyboard navigation (`ArrowLeft`/`ArrowRight`/`Home`/`End`) and optional click-to-mount guard (use `mode="click"` when a page has >2 standalone previews so browsers do not exceed WebGL context limits):
```markdown
{{< flutter-preview route="/buttons/basic" height="320px" title="Action Buttons" mode="auto" >}}
```dart
BuiButton(text: 'Render', onPressed: () {});
```
{{< /flutter-preview >}}
```
- `route` (default `"/"`), `height` (default `"340px"`, validated via regex + `safeCSS`), `title` (default `"Live Preview"`), `mode` (`"auto"` | `"click"`, default `"auto"`), `playground` (default `"playground/"`).

### `flutter-stage` + `flutter-variant`
Single shared interactive stage paired with collapsible variant accordions (ideal for multi-variant widget or chart pages without multiplying CanvasKit iframes). The `▶ Run` button is rendered as a sibling outside `<summary>` with `aria-pressed` state so there are zero nested interactive controls:
```markdown
{{< flutter-stage id="xy-stage" route="/xy/line" height="480px" title="XY & Trend Charts" >}}

{{< flutter-variant stage="xy-stage" index="01" title="Smooth Trend" subtitle="Spline interpolation over BuiDataset" route="/trend/smooth" open="true" >}}
```dart
BuiTrend(
  data: dataset,
  interpolation: BuiTrendInterpolation.smooth,
);
```
{{< /flutter-variant >}}

{{< flutter-variant stage="xy-stage" index="02" title="XY Scatter & Line" subtitle="Multi-series Cartesian plot" route="/xy/scatter" >}}
```dart
BuiXyChart(
  data: dataset,
  show: BuiXyShowMode.pointsAndLines,
);
```
{{< /flutter-variant >}}
```
- `flutter-stage`: `id` (default `"live-stage"`), `route` (initial route), `height` (default `"480px"`, validated via regex + `safeCSS`), `title` (default `"Interactive Preview"`), `subtitle` (optional), `mode` (`"auto"` | `"click"`, default `"auto"`).
- `flutter-variant`: `stage` (default `"live-stage"`), `index` (e.g. `"01"`), `title`, `subtitle` (optional), `route`, `open` (`"true"` | `"false"`, default `"false"`).

### Theme-Aware Hero Images (`data-dark-src` / `data-light-src`)
Any `<img>` element carrying both `data-dark-src` and `data-light-src` attributes is automatically kept in sync by `bui-playground-bridge.js` whenever Hextra toggles `<html class="dark">`:
```html
<img
  src="images/demo-dark.webp"
  data-dark-src="images/demo-dark.webp"
  data-light-src="images/demo-light.webp"
  alt="Package preview"
>
```

---

## 3. Shared Dart Playground Runtime (`tool/bui_playground_shared`)

All four package playgrounds (`packages/*/docs/playground/`) share the private package `flutter-bui/tool/bui_playground_shared/` (`package:bui_playground_shared/bui_playground_shared.dart`):

- **`PlaygroundLaunchConfig`**: Parses `?embed=1&theme=dark|light#/<route>` cleanly and normalizes routes.
- **`PlaygroundBridge`** (conditional import `bridge_stub.dart` / `bridge_web.dart` via `if (dart.library.js_interop)`):
  - 100% testable under `flutter test` on the Dart VM.
  - Verifies `event.origin == window.location.origin && event.origin != 'null'` before dispatching `bui-theme` and `bui-navigate`.
  - Guards double-`attach()`, listens to `window.onHashChange` for back/forward navigation, and only mutates `window.location.hash` when `!embedded` so embedded iframes never pollute the host page's browser history.
  - Guards `parent != window` and wraps `postMessage` in `try/catch` inside `notifyReady()`.
  - Implements the `flutter/flutter#155265` window `blur` unfocus workaround (`FocusManager.instance.primaryFocus?.unfocus()`).
- **`PlaygroundRouteSpec`** & **`BuiPlaygroundApp`**: Renders either a minimal frameless embedded surface (`embed=1`) or a full searchable standalone catalog shell with a Dark/Light theme toggle.

### Initial Iframe URL
`bui-playground-bridge.js` validates that the resolved `baseUrl` is strictly same-origin (`resolved.origin === window.location.origin`) and constructs iframe URLs as:
```text
<base-url>?embed=1&theme=<dark|light>#<normalized-route>
```

### `postMessage` Protocol (Same-Origin Verified)
All messages MUST verify `event.origin === window.location.origin` (and reject `'null'` origins).

| Direction | Payload | Purpose |
| :--- | :--- | :--- |
| Playground → Host | `{ type: 'bui-ready' }` | Sent in `WidgetsBinding.instance.addPostFrameCallback` after the first frame paints. Reveals the iframe and **always** triggers a fresh `bui-theme` + active-route `bui-navigate` sync (even if the 10 s visual spinner fallback already revealed the iframe during a slow WASM load). |
| Host → Playground | `{ type: 'bui-theme', theme: 'dark' \| 'light' }` | Live theme synchronization when the user toggles Hextra's dark/light switch. |
| Host → Playground | `{ type: 'bui-navigate', route: '/...' }` | Instant in-place route switch driven by `.bui-stage` Prev / Next / Variant **Run** buttons (zero iframe reload). |

---

## 4. Build, Serve & Verification Commands

Run from `flutter-bui/` (always via `mise exec --`):

```bash
# Build a single playground for local hugo server (/playground/)
mise exec -- dart run tool/docs.dart build-playground flutter_bui --base-href-prefix ""

# Build + live-serve one package's Hugo site locally
mise exec -- dart run tool/docs.dart serve flutter_bui --port 1313

# Stage all 4 playgrounds + 4 Hugo sites + hub landing page + root 404.html locally
mise exec -- dart run tool/docs.dart stage-all --port 8080

# Run full docs verification gate (shared playground tests, Hugo strict build, playground analyze/test, License & hygiene check)
mise exec -- dart run tool/docs.dart check
```
