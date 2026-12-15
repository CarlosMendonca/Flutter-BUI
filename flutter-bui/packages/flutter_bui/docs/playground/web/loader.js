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

(() => {
  try {
    const params = new URLSearchParams(window.location.search);
    if (params.get('theme') === 'light') {
      document.documentElement.setAttribute('data-theme', 'light');
    }
  } catch (_) {}

  const hideLoader = () => {
    const el = document.getElementById('bui-loader');
    if (!el || el.classList.contains('is-hidden')) return;
    el.classList.add('is-hidden');
    window.setTimeout(() => {
      if (el.parentNode) el.parentNode.removeChild(el);
    }, 200);
  };

  window.addEventListener('flutter-first-frame', hideLoader, { once: true });
  window.addEventListener('bui-playground-ready', hideLoader, { once: true });
})();
