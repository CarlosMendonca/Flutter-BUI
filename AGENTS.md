# Engineering & Repository Guidelines (`AGENTS.md`)

## 1. Architecture & Upstream `BUI` Submodule

- **`./BUI` is an upstream reference submodule only:** `./BUI` tracks [`https://github.com/ppmpreetham/BUI.git`](https://github.com/ppmpreetham/BUI.git) at the verified reference commit so C/C++ rendering math (`kit/intern/kit_draw.c`), widget interaction state machines (`kit/intern/kit_widgets.c`), theme presets (`kit/intern/kit_theme_presets.c`), icons (`kit/intern/kit_icons_svg.c`), and upstream Python/C/Rust examples remain locally inspectable.
- **100% Native Dart/Flutter Runtime:** `flutter-bui` must never link against `libbui` via C/C++ FFI. The only permitted `dart:ffi` calls in `flutter_bui` are OS cursor-warping APIs in `packages/flutter_bui/lib/src/core/pointer_lock/bui_pointer_lock_io.dart` (`user32.dll`, `CoreGraphics`, `libgdk-3` / `libX11`), guarded by clean stubs on Web, mobile, Wayland, and `FLUTTER_TEST`.
- **Dart Pub Workspace Layout:** `flutter-bui/` is a Dart Pub Workspace (`flutter_bui_workspace`) containing `packages/flutter_bui`, `packages/flutter_bui/example`, `packages/flutter_bui_media`, `packages/flutter_bui_media/example`, `packages/flutter_bui_charts`, `packages/flutter_bui_charts/example`, `packages/flutter_bui_panels`, and `packages/flutter_bui_panels/example`.
- **Regenerating Extracted Assets When Advancing `./BUI`:**
  1. Advance `./BUI` intentionally (`git -C BUI fetch && git -C BUI checkout <commit>`).
  2. From `flutter-bui/`, run `dart run tool/generate_from_bui.dart ../BUI` to refresh `packages/flutter_bui/assets/fonts/InterVariable.ttf`, `packages/flutter_bui/assets/icons/bui_icons.bin`, `packages/flutter_bui/lib/src/icons/bui_icons_data.g.dart`, and `packages/flutter_bui/lib/src/theme/bui_theme_presets.g.dart`.
  3. Run all verification gates below and commit the submodule bump + regenerated outputs with Conventional Commits.

## 2. Conventional Commits (Mandatory Going Forward)

Every commit MUST use **Conventional Commits** (`<type>(<scope>): <description>`):

- **Format:**
  - Header `<= 72` chars where practical, lowercase `<type>` and `<scope>`, imperative mood, no trailing period.
  - Body explains *why* the change was made and references upstream `BUI` files/functions when porting or fixing parity behavior.
  - Breaking API changes append `!` after `<type>(<scope>)` and include a `BREAKING CHANGE:` footer.
- **Allowed `<type>` values:**
  - `feat`: New widget, interaction mode, theme capability, or example app
  - `fix`: Visual, layout, interaction, accessibility, or platform bug fix
  - `refactor`: Internal restructuring with no behavioral change
  - `perf`: Painting, layout, caching, or virtualization optimization
  - `test`: Unit, widget, golden, accessibility, or security test additions/updates
  - `docs`: README, API doc comments, or architecture guides
  - `build`: `pubspec.yaml`, CMake, asset generator, or platform runner configuration
  - `ci`: GitHub Actions workflows or continuous integration configuration
  - `chore`: Submodule pointer updates, tooling, ignore rules, or workspace maintenance

## 3. Verification Gates Before Committing

Run from `flutter-bui/` using `mise exec --` (or enter `devenv shell` and run `verify`, or enter `nix develop` and run `flutter`/`dart` directly):

```bash
mise exec -- flutter pub get
mise exec -- dart format --output=none --set-exit-if-changed tool packages
mise exec -- dart analyze tool
mise exec -- dart test tool/test
(cd tool/bui_playground_shared && mise exec -- flutter pub get && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui/example && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_media && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_media/example && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_charts && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_charts/example && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_panels && mise exec -- flutter analyze && mise exec -- flutter test)
(cd packages/flutter_bui_panels/example && mise exec -- flutter analyze && mise exec -- flutter test)
mise exec -- dart run tool/docs.dart check
```

## 4. Independent Package Versioning & Publishing (`pub.dev` OIDC)

All four publishable packages (`flutter_bui`, `flutter_bui_media`, `flutter_bui_charts`, `flutter_bui_panels`) are versioned and released independently:

- **Bumping versions (from `flutter-bui/`):**
  ```bash
  mise exec -- dart run tool/docs.dart bump <pkg|all> <patch|minor|major|x.y.z> [--update-dependents]
  ```
  - Companion bumps (`flutter_bui_media`, `flutter_bui_charts`, `flutter_bui_panels`) touch only that package's `pubspec.yaml`, its `example/pubspec.yaml` (`<ver>+1`), and its `docs/playground/pubspec.yaml`.
  - Core `flutter_bui` bumps update dependent `flutter_bui:` constraints only when the new version is incompatible with a dependent's existing semver range (e.g., `0.4.x` -> `0.5.0`) or when `--update-dependents` is passed.
  - `bump all <x.y.z>` sets all 4 packages and cross-package constraints to `<x.y.z>` / `^<x.y.z>`; `bump all <patch|minor|major>` increments each package from its own version.
- **Verification:** Add the matching `## <version>` heading to each bumped package's `CHANGELOG.md`, run `mise exec -- flutter pub get`, and run `mise exec -- dart run tool/docs.dart check` (verifies semver-range compatibility across the workspace, example base versions, and strict per-package changelog matching).
- **Publishing:** Push a per-package release tag `<pkg>-v<version>` (e.g., `flutter_bui-v0.4.2`, `flutter_bui_media-v0.5.0`) to trigger `.github/workflows/publish.yaml`, which validates the tag against `pubspec.yaml` and `CHANGELOG.md`, runs workspace/package checks and `flutter pub publish --dry-run`, then awaits approval in the `pub-dev` GitHub Environment before publishing via `pub.dev` OIDC (`CarlosMendonca/Flutter-BUI`, tag pattern `<pkg>-v{{version}}`, environment `pub-dev`).
