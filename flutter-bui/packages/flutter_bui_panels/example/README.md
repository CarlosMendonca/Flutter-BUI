# BUI Panels Interactive Showcase (`flutter_bui_panels_example`)

Interactive desktop & web showcase application for **`flutter_bui_panels`**, recreating upstream `basic.rs`, `ide.rs`, and the [`https://bui.preetham.top/panels`](https://bui.preetham.top/panels) playground in 100% pure Dart/Flutter inside native Blender 5.x chrome:

- **4 Interactive Workspace Presets**:
  - **IDE Workbench** (`ide.rs` parity) — Files & Search sidebar (`allow.stage: false`), Stage code editor tabs with interactive dirty close-guard & dot badges, singleton Outline with symbol accessory, non-closable Locked tab, live event Terminal, Workspace Inspector, and a floating Command & Notes palette.
  - **Basic Splits** (`basic.rs` parity) — Stage/side placement rules, singleton Outline (`3 symbols`), non-closable Locked view, exclusive-gesture `Map` (`480x320` min size), and overlay tab-bar `Canvas`.
  - **Studio 3D Layout** — Multi-pane Blender-style 3D Viewport, Shader Node graph, Outliner, Timeline, Properties controls, and a floating Quick Properties window.
  - **Free Navigation Canvas** — Spatial free-camera playground with pan, `Ctrl+scroll` zoom, bird's-eye Overview, world minimap, and golden-ratio fractal stage.
- **Persistent Blender Toolbar**:
  - Preset switcher, **Docked / Free** navigation toggle, **Frame**, **Overview**, **Back / Forward** history, **Open View** dropdown, **Hidden Panels** restore menu, **JSON Layout** inspect/copy/import/reset modal, **Dark / Light** theme toggle, **UI Scale** (`0.85x – 1.50x`), and **Desktop / Accessible** focus mode.

## Running

```bash
flutter run -d linux
```

## License

**GPL-3.0-or-later** (see [`../LICENSE`](../LICENSE)). Upstream `bui-panels` / `zopra-panels` / Trellis attributions are listed in [`../THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md).

## Disclaimer

This project is an independent open-source implementation and is not affiliated with, endorsed by, or sponsored by the Blender Foundation. "Blender" is a registered trademark of the Blender Foundation.
