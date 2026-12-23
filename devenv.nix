# Copyright 2026 Carlos Mendonça
#
# SPDX-License-Identifier: GPL-3.0-or-later
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

{ pkgs, lib, ... }:
let
  gstPackages = with pkgs.gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    # gst-vaapi was removed in GStreamer 1.28; gst-plugins-bad provides the
    # modern gst-va VA-API hardware decoder.
    gst-plugins-bad
    gst-plugins-ugly
    gst-libav
  ];

  # devenv's `packages` list does not run pkgs.mkShell's buildInputs pkg-config
  # setup hook, so .dev outputs must be exposed in PKG_CONFIG_PATH explicitly.
  pkgConfigPackages = map lib.getDev (
    with pkgs;
    [
      gtk3
      glib
      pango
      cairo
      gdk-pixbuf
      harfbuzz
      at-spi2-core
      libepoxy
      libglvnd
      libx11
      gst_all_1.gstreamer
      gst_all_1.gst-plugins-base
    ]
  );

  runtimeLibraries =
    with pkgs;
    [
      gtk3
      glib
      libepoxy
      # Provides libX11 for bui_pointer_lock_io.dart FFI cursor warping.
      libx11
    ]
    ++ gstPackages;

  # GTK3's native file chooser (`file_selector_linux`) aborts on NixOS unless
  # compiled GSettings schemas and standard icon themes are visible via
  # XDG_DATA_DIRS.
  gtkDataDirs = lib.concatStringsSep ":" [
    "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
    "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
    "${pkgs.hicolor-icon-theme}/share"
    "${pkgs.adwaita-icon-theme}/share"
  ];
in
{
  packages =
    (with pkgs; [
      flutter
      go
      hugo
    ])
    ++ lib.optionals pkgs.stdenv.isLinux (
      with pkgs;
      [
        cmake
        ninja
        clang
        pkg-config
        gtk3
        gsettings-desktop-schemas
        hicolor-icon-theme
        adwaita-icon-theme
        libepoxy
        libx11
        # xvfb-run pulls in Xvfb internally (avoiding the deprecated xorg.* set).
        xvfb-run
      ]
      ++ gstPackages
    );

  env = lib.optionalAttrs pkgs.stdenv.isLinux {
    PKG_CONFIG_PATH = lib.makeSearchPath "lib/pkgconfig" pkgConfigPackages;
    GST_PLUGIN_SYSTEM_PATH_1_0 = lib.makeSearchPath "lib/gstreamer-1.0" gstPackages;
    LD_LIBRARY_PATH = lib.makeLibraryPath runtimeLibraries;
  };

  # Prepend Nix store GSettings schema and icon theme directories while
  # preserving any host XDG_DATA_DIRS (unlike `env.XDG_DATA_DIRS`, which
  # overwrites the host value).
  enterShell = lib.optionalString pkgs.stdenv.isLinux ''
    export XDG_DATA_DIRS="${gtkDataDirs}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
  '';

  scripts = {
    verify.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui"
      flutter pub get
      dart format --output=none --set-exit-if-changed tool packages
      dart analyze tool
      dart test tool/test
      (cd tool/bui_playground_shared && flutter pub get && flutter analyze && flutter test)
      for dir in \
        packages/flutter_bui \
        packages/flutter_bui/example \
        packages/flutter_bui_media \
        packages/flutter_bui_media/example \
        packages/flutter_bui_charts \
        packages/flutter_bui_charts/example \
        packages/flutter_bui_panels \
        packages/flutter_bui_panels/example; do
        (cd "$dir" && flutter analyze && flutter test)
      done
      dart run tool/docs.dart check
    '';

    test-all.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui"
      flutter pub get
      dart test tool/test
      for dir in \
        tool/bui_playground_shared \
        packages/flutter_bui \
        packages/flutter_bui/example \
        packages/flutter_bui_media \
        packages/flutter_bui_media/example \
        packages/flutter_bui_charts \
        packages/flutter_bui_charts/example \
        packages/flutter_bui_panels \
        packages/flutter_bui_panels/example; do
        (cd "$dir" && flutter test)
      done
    '';

    docs-check.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui"
      dart run tool/docs.dart check "$@"
    '';

    docs-stage.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui"
      dart run tool/docs.dart stage-all "$@"
    '';

    docs-serve.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui"
      dart run tool/docs.dart serve "$@"
    '';

    build-media-linux.exec = ''
      set -euo pipefail
      cd "$DEVENV_ROOT/flutter-bui/packages/flutter_bui_media/example"
      flutter build linux --debug
    '';
  };
}
