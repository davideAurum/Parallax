// Reads the few page elements the trial needs into a plain object. The selectors were written from
// memory and only some have been seen to match (docs/handoffs/youtube-upnext.md); the census in the
// report shows which ones did.
(function (root) {
  'use strict';
  const parseVideoRef = root.PlxUpNext ? root.PlxUpNext.parseVideoRef : require('./extract.js').parseVideoRef;

  const PANEL = 'ytd-playlist-panel-renderer';
  const ITEM = 'ytd-playlist-panel-video-renderer';
  const CENSUS = [
    PANEL, ITEM, 'ytd-playlist-panel-video-wrapper-renderer', 'ytd-miniplayer', 'ytd-watch-flexy',
    'yt-lockup-view-model', 'ytd-compact-video-renderer', 'ytd-compact-autoplay-renderer',
    '.ytp-next-button', '.ytp-autonav-toggle-button', '.html5-video-player', '#movie_player', '.ytp-remote'
  ];

  const text = (el) => (el && el.textContent ? el.textContent.replace(/\s+/g, ' ').trim() : '') || null;
  const shown = (el) => Boolean(el && !el.closest('[hidden]') && el.getClientRects().length > 0);

  function readItem(el) {
    const link = el.querySelector('a#wc-endpoint') || el.querySelector('a[href*="/watch?"]');
    const ref = parseVideoRef(link && link.getAttribute('href'));
    const title = el.querySelector('#video-title');
    return {
      videoId: ref.videoId,
      listId: ref.listId,
      title: text(title) || (title && title.getAttribute('title')) || null,
      channel: text(el.querySelector('#byline')),
      selected: el.hasAttribute('selected'),
      unplayable: el.hasAttribute('unplayable') || !ref.videoId
    };
  }

  // The shuffle switch has been seen to carry aria-pressed; finding it by an English label is a
  // guess. Only booleans leave this function, never the labels.
  function readToggles(el) {
    return Array.from(el.querySelectorAll('button[aria-pressed]'), (button) => ({
      shuffle: /shuffle/i.test(button.getAttribute('aria-label') || button.getAttribute('title') || ''),
      pressed: button.getAttribute('aria-pressed') === 'true'
    }));
  }

  function readPanel(el) {
    const toggles = readToggles(el);
    const shuffles = toggles.filter((t) => t.shuffle);
    // A music video's hidden "counterpart" version sits beside the primary one; skip it.
    const items = Array.from(el.querySelectorAll(ITEM)).filter((i) => !i.closest('#counterpart')).map(readItem);
    const heading = el.querySelector('#header-contents h3 a') || el.querySelector('#header-contents h3') ||
      el.querySelector('h3 .title') || el.querySelector('h3');
    const position = /\d+\s*\/\s*\d+/.exec(text(el.querySelector('#header-contents')) || '');
    const list = el.querySelector('#items');
    const linked = items.find((i) => i.listId);
    return {
      where: el.closest('ytd-miniplayer') ? 'miniplayer' : el.closest('ytd-watch-flexy') ? 'watch' : 'other',
      visible: shown(el),
      listId: linked ? linked.listId : null,
      title: text(heading),
      positionText: position ? position[0] : null,
      shuffle: shuffles.length ? shuffles.some((t) => t.pressed) : null,
      toggles,
      // Tag names only: tells us what the items are called if YouTube renamed them.
      childTags: list ? Array.from(new Set(Array.from(list.children, (c) => c.tagName.toLowerCase()))).slice(0, 10) : null,
      items
    };
  }

  function readNextButton(doc) {
    const buttons = Array.from(doc.querySelectorAll('.ytp-next-button'));
    const el = buttons.find(shown) || buttons[0];
    if (!el) return { present: false, visible: false, hasHref: false, videoId: null, title: null, attributes: [] };
    const href = el.getAttribute('href');
    return {
      present: true,
      visible: shown(el),
      hasHref: Boolean(href),
      videoId: parseVideoRef(href).videoId,
      title: el.getAttribute('data-tooltip-text') || null,
      attributes: Array.from(el.attributes, (a) => a.name)
    };
  }

  function collect(doc, location, probe, nav) {
    const errors = [];
    const attempt = (name, fn, fallback) => {
      try { return fn(); } catch (e) { errors.push(name + ': ' + (e && e.name)); return fallback; }
    };
    const url = new URL(location.href);
    const isWatch = url.pathname === '/watch';
    const ref = parseVideoRef(url.href);
    const toggle = doc.querySelector('.ytp-autonav-toggle-button');
    const checked = toggle && toggle.getAttribute('aria-checked');
    const video = doc.querySelector('.html5-main-video');
    const census = {};
    for (const selector of CENSUS) census[selector] = attempt(selector, () => doc.querySelectorAll(selector).length, null);

    return {
      page: {
        isWatch,
        isShorts: url.pathname.startsWith('/shorts/'),
        videoId: isWatch ? ref.videoId : null,
        listId: isWatch ? ref.listId : null,
        hidden: doc.visibilityState === 'hidden',
        navigating: Boolean(nav && nav.navigating),
        navigations: nav ? { start: nav.start, finish: nav.finish } : { start: 0, finish: 0 }
      },
      currentTitle: attempt('title', () => text(doc.querySelector('ytd-watch-metadata h1')), null),
      panels: attempt('panels', () => Array.from(doc.querySelectorAll(PANEL), readPanel), []),
      nextButton: attempt('nextButton', () => readNextButton(doc), null),
      autoplayOn: checked === 'true' ? true : checked === 'false' ? false : null,
      adShowing: Boolean(doc.querySelector('.html5-video-player.ad-showing')),
      localVideoSrc: Boolean(video && video.getAttribute('src')),
      remoteShown: attempt('remote', () => shown(doc.querySelector('.ytp-remote')), null),
      playerApi: (probe && probe.playerApi) || null,
      pageData: (probe && probe.pageData) || null,
      census,
      errors: errors.concat((probe && probe.errors) || [], probe ? [] : ['probe: no answer'])
    };
  }

  root.PlxUpNext = Object.assign(root.PlxUpNext || {}, { collect });
  if (typeof module !== 'undefined') module.exports = { collect };
})(typeof globalThis !== 'undefined' ? globalThis : this);
