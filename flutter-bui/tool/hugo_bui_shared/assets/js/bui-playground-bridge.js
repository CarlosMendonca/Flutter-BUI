/*
 * Copyright 2026 Carlos Mendonça
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

(() => {
  'use strict';

  const ORIGIN = window.location.origin;
  const FALLBACK_REVEAL_MS = 10000;

  /** Tracks all mounted iframe entries for theme sync & ready handshake. */
  const mountedEntries = [];

  function getTheme() {
    return document.documentElement.classList.contains('dark') ? 'dark' : 'light';
  }

  function prefersReducedMotion() {
    return (
      typeof window.matchMedia === 'function' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches
    );
  }

  function normalizeRoute(route) {
    if (!route) return '/';
    const trimmed = String(route).trim();
    if (!trimmed) return '/';
    return trimmed.startsWith('/') ? trimmed : `/${trimmed}`;
  }

  /**
   * Resolves a playground baseUrl against window.location.href and rejects any
   * cross-origin URL so iframes and fullscreen links stay strictly same-origin.
   */
  function resolveSameOriginUrl(baseUrl) {
    const raw = String(baseUrl || 'playground/').split('#')[0];
    try {
      const resolved = new URL(raw, window.location.href);
      if (ORIGIN !== 'null' && resolved.origin !== ORIGIN) {
        console.warn('[bui-playground-bridge] Blocked cross-origin playground URL:', raw);
        return null;
      }
      return resolved;
    } catch (_) {
      console.warn('[bui-playground-bridge] Invalid playground URL:', raw);
      return null;
    }
  }

  function buildPlaygroundUrl(baseUrl, route, theme, embed) {
    const resolved = resolveSameOriginUrl(baseUrl);
    if (!resolved) return null;
    if (embed) {
      resolved.searchParams.set('embed', '1');
    } else {
      resolved.searchParams.delete('embed');
    }
    resolved.searchParams.set('theme', theme);
    resolved.hash = normalizeRoute(route);
    return `${resolved.pathname}${resolved.search}${resolved.hash}`;
  }

  function postToFrame(iframe, payload) {
    if (!iframe || !iframe.contentWindow) return;
    if (ORIGIN === 'null') return;
    try {
      iframe.contentWindow.postMessage(payload, ORIGIN);
    } catch (_) {
      // Ignore cross-origin or detached iframe errors during navigation.
    }
  }

  /** Reveals the iframe and hides the loading spinner without marking handshake complete. */
  function revealFrame(entry) {
    if (entry.revealed) return;
    entry.revealed = true;
    if (entry.fallbackTimer !== null) {
      window.clearTimeout(entry.fallbackTimer);
      entry.fallbackTimer = null;
    }
    entry.frame.classList.remove('is-idle');
    entry.frame.classList.add('is-ready');
  }

  /**
   * Called ONLY on a genuine same-origin `{ type: 'bui-ready' }` message from the
   * playground iframe. Always re-syncs current theme and active route even if the
   * spinner fallback timer already revealed the iframe during a slow WASM load.
   */
  function handleHandshakeReady(entry) {
    entry.handshakeReady = true;
    revealFrame(entry);
    postToFrame(entry.iframe, { type: 'bui-theme', theme: getTheme() });
    const targetRoute = entry.pendingRoute || entry.route;
    entry.pendingRoute = null;
    if (targetRoute) {
      postToFrame(entry.iframe, { type: 'bui-navigate', route: targetRoute });
    }
  }

  function mountIframe(entry) {
    if (entry.mounted) return;
    const url = buildPlaygroundUrl(entry.baseUrl, entry.route, getTheme(), true);
    if (!url) return;

    entry.mounted = true;
    entry.frame.classList.remove('is-idle');
    entry.frame.classList.remove('is-ready');

    entry.iframe.addEventListener(
      'load',
      () => {
        if (entry.revealed || entry.handshakeReady) return;
        entry.fallbackTimer = window.setTimeout(() => {
          revealFrame(entry);
        }, FALLBACK_REVEAL_MS);
      },
      { once: true }
    );

    entry.iframe.src = url;
    mountedEntries.push(entry);
  }

  function updateFullscreenLinks(theme) {
    for (const link of document.querySelectorAll('[data-bui-fullscreen]')) {
      const baseUrl = link.getAttribute('data-base-url') || 'playground/';
      const route = link.getAttribute('data-route') || '/';
      const url = buildPlaygroundUrl(baseUrl, route, theme, false);
      if (url) {
        link.setAttribute('href', url);
      }
    }
  }

  function updateThemeBadges(theme) {
    const label = theme === 'dark' ? 'Dark' : 'Light';
    for (const badge of document.querySelectorAll('[data-bui-theme-badge]')) {
      badge.textContent = label;
    }
  }

  /** Syncs hero/preview images carrying data-dark-src & data-light-src with Hextra's theme. */
  function updateThemeImages(theme) {
    const attr = theme === 'dark' ? 'data-dark-src' : 'data-light-src';
    for (const img of document.querySelectorAll('img[data-dark-src][data-light-src]')) {
      const targetSrc = img.getAttribute(attr);
      if (targetSrc && img.getAttribute('src') !== targetSrc) {
        img.setAttribute('src', targetSrc);
      }
    }
  }

  function broadcastTheme() {
    const theme = getTheme();
    updateThemeBadges(theme);
    updateThemeImages(theme);
    updateFullscreenLinks(theme);
    for (const entry of mountedEntries) {
      if (entry.handshakeReady) {
        postToFrame(entry.iframe, { type: 'bui-theme', theme });
      }
    }
  }

  /** Observe Hextra dark/light class toggles on <html>. */
  function initThemeObserver() {
    let lastTheme = getTheme();
    updateThemeBadges(lastTheme);
    updateThemeImages(lastTheme);
    updateFullscreenLinks(lastTheme);

    if (typeof MutationObserver === 'undefined') return;
    const observer = new MutationObserver(() => {
      const nextTheme = getTheme();
      if (nextTheme !== lastTheme) {
        lastTheme = nextTheme;
        broadcastTheme();
      }
    });
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['class']
    });
  }

  /** Listen for { type: 'bui-ready' } messages from mounted playground iframes. */
  function initReadyListener() {
    window.addEventListener('message', (event) => {
      if (ORIGIN === 'null' || event.origin !== ORIGIN) return;
      const data = event.data;
      if (!data || typeof data !== 'object' || data.type !== 'bui-ready') return;

      for (const entry of mountedEntries) {
        if (entry.iframe.contentWindow === event.source) {
          handleHandshakeReady(entry);
          break;
        }
      }
    });
  }

  /** Lazily mount auto-mode frames as they approach the viewport. */
  let autoObserver = null;
  function scheduleAutoMount(entry) {
    if (typeof IntersectionObserver === 'undefined') {
      mountIframe(entry);
      return;
    }
    if (!autoObserver) {
      autoObserver = new IntersectionObserver(
        (observations) => {
          for (const obs of observations) {
            if (!obs.isIntersecting) continue;
            const targetEntry = obs.target.__buiEntry;
            autoObserver.unobserve(obs.target);
            if (targetEntry) {
              mountIframe(targetEntry);
            }
          }
        },
        { rootMargin: '240px 0px' }
      );
    }
    entry.frame.__buiEntry = entry;
    autoObserver.observe(entry.frame);
  }

  /** Wire Preview | Code WAI-ARIA tablist and click/auto mount on .bui-preview-card. */
  function initPreviewCards() {
    for (const card of document.querySelectorAll('[data-bui-preview]')) {
      setupPreviewCard(card);
    }
  }

  function setupPreviewCard(card) {
    const frame = card.querySelector('.bui-iframe-frame');
    const iframe = card.querySelector('iframe');
    if (!frame || !iframe) return;

    const entry = {
      frame,
      iframe,
      baseUrl: card.getAttribute('data-base-url') || 'playground/',
      route: normalizeRoute(card.getAttribute('data-route') || '/'),
      mounted: false,
      revealed: false,
      handshakeReady: false,
      pendingRoute: null,
      fallbackTimer: null
    };

    const lazyMode = (card.getAttribute('data-lazy') || 'auto').toLowerCase();
    const launchBtn = card.querySelector('[data-bui-launch]');
    if (lazyMode === 'click') {
      frame.classList.add('is-idle');
      if (launchBtn) {
        launchBtn.addEventListener('click', () => mountIframe(entry));
      }
    } else {
      scheduleAutoMount(entry);
    }

    // Wire WAI-ARIA Preview | Code tablist.
    const tablist = card.querySelector('[role="tablist"]');
    const tabButtons = Array.from(card.querySelectorAll('[data-bui-tab]'));
    const previewPane = card.querySelector('[data-bui-pane="preview"]');
    const codePane = card.querySelector('[data-bui-pane="code"]');

    function selectTab(btn, moveFocus) {
      const target = btn.getAttribute('data-bui-tab');
      for (const tab of tabButtons) {
        const isSelected = tab === btn;
        tab.setAttribute('aria-selected', isSelected ? 'true' : 'false');
        tab.setAttribute('tabindex', isSelected ? '0' : '-1');
      }
      if (previewPane) previewPane.hidden = target !== 'preview';
      if (codePane) codePane.hidden = target !== 'code';
      if (moveFocus) {
        btn.focus();
      }
    }

    for (const btn of tabButtons) {
      btn.addEventListener('click', () => selectTab(btn, false));
    }

    if (tablist && tabButtons.length > 1) {
      tablist.addEventListener('keydown', (ev) => {
        const currentIdx = tabButtons.indexOf(document.activeElement);
        if (currentIdx === -1) return;
        let nextIdx = -1;
        if (ev.key === 'ArrowRight') {
          nextIdx = (currentIdx + 1) % tabButtons.length;
        } else if (ev.key === 'ArrowLeft') {
          nextIdx = (currentIdx - 1 + tabButtons.length) % tabButtons.length;
        } else if (ev.key === 'Home') {
          nextIdx = 0;
        } else if (ev.key === 'End') {
          nextIdx = tabButtons.length - 1;
        }
        if (nextIdx !== -1) {
          ev.preventDefault();
          selectTab(tabButtons[nextIdx], true);
        }
      });
    }
  }

  /** Wire shared interactive .bui-stage + .bui-variant-card accordions. */
  function initStages() {
    const seenStageIds = new Set();
    let duplicateCounter = 0;
    for (const stage of document.querySelectorAll('[data-bui-stage]')) {
      let stageId = stage.getAttribute('data-stage-id') || stage.id || 'live-stage';
      if (seenStageIds.has(stageId)) {
        duplicateCounter += 1;
        const fallbackId = `${stageId}-${duplicateCounter}`;
        console.warn(
          `[bui-playground-bridge] Duplicate stage id "${stageId}" detected; isolating duplicate as "${fallbackId}".`
        );
        stageId = fallbackId;
        stage.setAttribute('data-stage-id', stageId);
      }
      seenStageIds.add(stageId);
      setupStage(stage, stageId);
    }
  }

  function setupStage(stage, stageId) {
    const frame = stage.querySelector('.bui-iframe-frame');
    const iframe = stage.querySelector('iframe');
    if (!frame || !iframe) return;

    const prevBtn = stage.querySelector('[data-bui-prev]');
    const nextBtn = stage.querySelector('[data-bui-next]');
    const counterEl = stage.querySelector('[data-bui-counter]');
    const titleEl = stage.querySelector('[data-bui-stage-title]');
    const subtitleEl = stage.querySelector('[data-bui-stage-subtitle]');
    const fullscreenLink = stage.querySelector('[data-bui-fullscreen]');
    const launchBtn = stage.querySelector('[data-bui-launch]');

    const baseUrl = stage.getAttribute('data-base-url') || 'playground/';
    let initialRoute = normalizeRoute(stage.getAttribute('data-route') || '/');

    const variants = [];
    for (const node of document.querySelectorAll('[data-bui-variant]')) {
      if ((node.getAttribute('data-stage') || 'live-stage') === stageId) {
        variants.push({
          el: node,
          runBtn: node.querySelector('[data-bui-run]'),
          index: node.getAttribute('data-index') || String(variants.length + 1),
          title: node.getAttribute('data-title') || '',
          subtitle: node.getAttribute('data-subtitle') || '',
          route: normalizeRoute(node.getAttribute('data-route') || initialRoute)
        });
      }
    }

    let activeIndex = 0;
    if (variants.length > 0) {
      const matched = variants.findIndex((v) => v.route === initialRoute);
      if (matched !== -1) {
        activeIndex = matched;
      }
      initialRoute = variants[activeIndex].route;
    }

    const entry = {
      frame,
      iframe,
      baseUrl,
      route: initialRoute,
      mounted: false,
      revealed: false,
      handshakeReady: false,
      pendingRoute: null,
      fallbackTimer: null
    };

    function setDisabledSafely(button, shouldDisable, fallbackFocusTarget) {
      if (!button) return;
      if (shouldDisable && document.activeElement === button && fallbackFocusTarget && !fallbackFocusTarget.disabled) {
        fallbackFocusTarget.focus();
      }
      button.disabled = shouldDisable;
    }

    function applyVariant(idx, options = {}) {
      if (variants.length === 0) {
        if (counterEl) counterEl.textContent = '1 / 1';
        setDisabledSafely(prevBtn, true, fullscreenLink);
        setDisabledSafely(nextBtn, true, fullscreenLink);
        return;
      }

      const clamped = Math.max(0, Math.min(variants.length - 1, idx));
      activeIndex = clamped;

      const v = variants[activeIndex];
      entry.route = v.route;

      if (counterEl) counterEl.textContent = `${activeIndex + 1} / ${variants.length}`;
      if (titleEl && v.title) titleEl.textContent = v.title;
      if (subtitleEl) subtitleEl.textContent = v.subtitle || '';

      const atStart = activeIndex <= 0;
      const atEnd = activeIndex >= variants.length - 1;
      setDisabledSafely(prevBtn, atStart, atEnd ? fullscreenLink : nextBtn);
      setDisabledSafely(nextBtn, atEnd, atStart ? fullscreenLink : prevBtn);

      if (fullscreenLink) {
        fullscreenLink.setAttribute('data-route', v.route);
        const url = buildPlaygroundUrl(baseUrl, v.route, getTheme(), false);
        if (url) {
          fullscreenLink.setAttribute('href', url);
        }
      }

      for (let m = 0; m < variants.length; m += 1) {
        const isActive = m === activeIndex;
        variants[m].el.classList.toggle('is-active', isActive);
        if (variants[m].runBtn) {
          variants[m].runBtn.setAttribute('aria-pressed', isActive ? 'true' : 'false');
        }
      }

      if (options.navigate) {
        if (!entry.mounted) {
          mountIframe(entry);
        } else if (entry.handshakeReady) {
          postToFrame(entry.iframe, { type: 'bui-navigate', route: v.route });
        } else {
          entry.pendingRoute = v.route;
        }
      }

      if (options.scrollIntoView) {
        const rect = stage.getBoundingClientRect();
        const inView = rect.top >= 0 && rect.bottom <= window.innerHeight;
        if (!inView) {
          stage.scrollIntoView({
            behavior: prefersReducedMotion() ? 'auto' : 'smooth',
            block: 'nearest'
          });
        }
      }
    }

    if (prevBtn) {
      prevBtn.addEventListener('click', () => {
        applyVariant(activeIndex - 1, { navigate: true });
      });
    }
    if (nextBtn) {
      nextBtn.addEventListener('click', () => {
        applyVariant(activeIndex + 1, { navigate: true });
      });
    }

    const toolbar = stage.querySelector('.bui-stage-toolbar');
    if (toolbar) {
      toolbar.addEventListener('keydown', (ev) => {
        if (ev.key === 'ArrowLeft' && activeIndex > 0) {
          ev.preventDefault();
          applyVariant(activeIndex - 1, { navigate: true });
        } else if (ev.key === 'ArrowRight' && activeIndex < variants.length - 1) {
          ev.preventDefault();
          applyVariant(activeIndex + 1, { navigate: true });
        }
      });
    }

    for (let vIdx = 0; vIdx < variants.length; vIdx += 1) {
      const runBtn = variants[vIdx].runBtn;
      if (runBtn) {
        runBtn.addEventListener('click', (ev) => {
          ev.preventDefault();
          ev.stopPropagation();
          applyVariant(vIdx, { navigate: true, scrollIntoView: true });
        });
      }
    }

    // Initialize stage metadata before mounting.
    applyVariant(activeIndex, { navigate: false });

    const lazyMode = (stage.getAttribute('data-lazy') || 'auto').toLowerCase();
    if (lazyMode === 'click') {
      frame.classList.add('is-idle');
      if (launchBtn) {
        launchBtn.addEventListener('click', () => mountIframe(entry));
      }
    } else {
      scheduleAutoMount(entry);
    }
  }

  function init() {
    initThemeObserver();
    initReadyListener();
    initPreviewCards();
    initStages();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init, { once: true });
  } else {
    init();
  }
})();
