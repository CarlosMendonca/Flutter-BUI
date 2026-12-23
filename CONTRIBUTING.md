# How to Contribute

## Experimental Status & Automated Maintenance

This project is strictly an experiment in using **Gemini models** to port an existing library (upstream [BUI](https://github.com/ppmpreetham/BUI)) to native Dart and Flutter, and **comes with no guarantees or warranties**.

Pull requests and contributions may be accepted on a **best-effort basis**. Maintenance, pull request reviews, testing, and issue triage are **automated with the help of Gemini models**.

## Community & Licensing

- **Be respectful and constructive:** Keep issues, discussions, and pull request reviews welcoming, focused on technical merit, and respectful of everyone's time.
- **GPL-3.0-or-later contributions:** By submitting a pull request to this personal open-source project, you agree that your contributions are licensed under the project's [GNU General Public License v3.0 or later](LICENSE) (`GPL-3.0-or-later`).

## Contribution Process

### Code reviews

All submissions, including submissions by project members, require review. We
use GitHub pull requests for this purpose. Consult [GitHub
Help](https://docs.github.com/en/pull-requests) for more information on using
pull requests.

### Commit messages

All commits in this repository follow [Conventional Commits
1.0.0](https://www.conventionalcommits.org/) (`<type>(<scope>): <description>`).
See [`AGENTS.md`](AGENTS.md) for the full list of commit types, architectural
invariants, and upstream `BUI` submodule sync instructions.

### License headers & verification

- All newly added source files should include the standard `Copyright <year>
  Carlos Mendonça` and `SPDX-License-Identifier: GPL-3.0-or-later` license header.
- Provision toolchains via either [`mise`](mise.toml) (`mise exec -- ...`) or a
  Nix development shell:
  - **`devenv shell`** ([`devenv.nix`](devenv.nix) + [`devenv.yaml`](devenv.yaml)):
    provides Flutter, Go, Hugo, Linux desktop/GStreamer libraries, and workspace
    scripts (`verify`, `test-all`, `docs-check`, `docs-stage`, `docs-serve`,
    `build-media-linux`).
  - **`nix develop`** ([`flake.nix`](flake.nix)): standard `pkgs.mkShell`
    environment without `devenv`, where `flutter` and `dart` can be invoked
    directly without `mise exec --`.
- Before opening a pull request, run `verify` inside `devenv shell` or run
  `dart format`, `flutter analyze`, and `flutter test` across all packages in
  `flutter-bui/`:

```bash
cd flutter-bui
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
