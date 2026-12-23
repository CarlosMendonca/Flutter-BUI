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

{
  description = "Development shell for Flutter-BUI (Dart/Flutter workspace, Hugo docs, and Linux desktop/GStreamer deps)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];

      forAllSystems =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            pkgs = import nixpkgs {
              inherit system;
            };
          }
        );
    in
    {
      devShells = forAllSystems (
        { pkgs }:
        let
          inherit (pkgs) lib;
          isLinux = pkgs.stdenv.isLinux;

          gstPackages = with pkgs.gst_all_1; [
            gstreamer
            gst-plugins-base
            gst-plugins-good
            # gst-vaapi was removed in GStreamer 1.28; gst-plugins-bad provides
            # the modern gst-va VA-API hardware decoder.
            gst-plugins-bad
            gst-plugins-ugly
            gst-libav
          ];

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

          gstPluginPath = lib.makeSearchPath "lib/gstreamer-1.0" gstPackages;
          runtimeLibraryPath = lib.makeLibraryPath runtimeLibraries;
          # GTK3's native file chooser (`file_selector_linux`) aborts on NixOS
          # unless compiled GSettings schemas and standard icon themes are
          # visible via XDG_DATA_DIRS.
          gtkDataDirs = lib.concatStringsSep ":" [
            "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
            "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
            "${pkgs.hicolor-icon-theme}/share"
            "${pkgs.adwaita-icon-theme}/share"
          ];
        in
        {
          default = pkgs.mkShell {
            name = "flutter-bui-dev";

            nativeBuildInputs =
              (with pkgs; [
                flutter
                go
                hugo
              ])
              ++ lib.optionals isLinux (
                with pkgs;
                [
                  cmake
                  ninja
                  clang
                  pkg-config
                  # xvfb-run pulls in Xvfb internally (avoiding the deprecated
                  # xorg.* package set).
                  xvfb-run
                ]
              );

            buildInputs = lib.optionals isLinux (
              with pkgs;
              [
                gtk3
                gsettings-desktop-schemas
                hicolor-icon-theme
                adwaita-icon-theme
                libepoxy
                libx11
              ]
              ++ gstPackages
            );

            shellHook = lib.optionalString isLinux ''
              export GST_PLUGIN_SYSTEM_PATH_1_0="${gstPluginPath}''${GST_PLUGIN_SYSTEM_PATH_1_0:+:$GST_PLUGIN_SYSTEM_PATH_1_0}"
              export LD_LIBRARY_PATH="${runtimeLibraryPath}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
              export XDG_DATA_DIRS="${gtkDataDirs}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
            '';
          };
        }
      );
    };
}
