// Pure logic: no DOM, no chrome APIs. Loaded as a content script, by the popup, and by node tests.
(function (root) {
  'use strict';

  function parseVideoRef(href) {
    const none = { videoId: null, listId: null };
    if (!href) return none;
    let url;
    try { url = new URL(href, 'https://www.youtube.com'); } catch (e) { return none; }
    if (url.hostname !== 'www.youtube.com' || url.pathname !== '/watch') return none;
    return { videoId: url.searchParams.get('v') || null, listId: url.searchParams.get('list') || null };
  }

  const unavailable = (reason) =>
    ({ source: 'unavailable', detail: reason, current: null, items: [], notes: [], confirmed: null, playerOrder: null });

  // The English "Queue" heading has been seen; the TLPQ/TLGG list ids are unverified.
  function listKind(listId, title) {
    if (/^(TLPQ|TLGG)/.test(listId || '') || title === 'Queue') return 'queue';
    if (/^RD/.test(listId || '')) return 'mix';
    return 'playlist';
  }

  function currentIndex(items, currentId) {
    const selected = [];
    const matching = [];
    items.forEach((item, i) => {
      if (item.selected) selected.push(i);
      if (currentId && item.videoId === currentId) matching.push(i);
    });
    if (selected.length === 1) {
      const id = items[selected[0]].videoId;
      if (currentId && id && id !== currentId) {
        return {
          reason: 'the highlighted item is not the playing video (the panel may be out of date)',
          playingAt: matching.length === 1 ? matching[0] : undefined
        };
      }
      return { index: selected[0] };
    }
    if (selected.length > 1) {
      const both = selected.filter((i) => matching.includes(i));
      return both.length === 1 ? { index: both[0] } : { reason: 'more than one item is highlighted' };
    }
    return matching.length === 1 ? { index: matching[0] } : { reason: 'could not tell which item in the list is playing' };
  }

  const firstPlayable = (items) => items.find((i) => i.videoId && !i.unplayable);

  // A drag in the queue can leave the highlight on the wrong row. The playing video's own row is
  // used instead only when the Next button names the video that follows it.
  function confirmedRow(snapshot, items, at) {
    if (at === undefined) return false;
    const after = firstPlayable(items.slice(at + 1));
    return Boolean(after && (snapshot.nextButton || {}).videoId === after.videoId);
  }

  // Whether the panel's items appear in the same relative order in the player's own list.
  function compareOrder(items, playlist) {
    if (!Array.isArray(playlist) || playlist.length === 0) return null;
    const ids = items.map((i) => i.videoId).filter((id) => id && playlist.includes(id));
    if (ids.length < 2) return null;
    let from = 0;
    for (const id of ids) {
      const at = playlist.indexOf(id, from);
      if (at < 0) return 'different';
      from = at + 1;
    }
    return 'same';
  }

  // What the page itself says comes next when no list decides it.
  function suggestion(snapshot, currentId) {
    const button = snapshot.nextButton || {};
    const data = snapshot.pageData || {};
    const fromButton = button.videoId && button.videoId !== currentId ? button : null;
    const fromData = data.matchesCurrent && data.autoplayVideoId && data.autoplayVideoId !== currentId ? data : null;
    if (!fromButton && !fromData) return null;
    const videoId = fromButton ? fromButton.videoId : fromData.autoplayVideoId;
    const title = (fromButton && fromButton.title) ||
      (fromData && fromData.autoplayVideoId === videoId ? fromData.autoplayTitle : null) || null;
    return {
      item: { videoId, title, channel: null },
      via: fromButton ? 'the Next button' : 'page data',
      disagree: Boolean(fromButton && fromData && fromButton.videoId !== fromData.autoplayVideoId)
    };
  }

  function autoplayNotes(snapshot, next) {
    const notes = [];
    if (snapshot.autoplayOn === false) notes.push('Autoplay is off: this plays only if you press Next.');
    else if (snapshot.autoplayOn !== true) notes.push('The autoplay switch could not be read.');
    if (next.disagree) notes.push('The Next button and the page data name different videos; showing the Next button.');
    return notes;
  }

  function fromPanel(snapshot, panel, index, currentId) {
    const kind = listKind(panel.listId || (snapshot.page || {}).listId, panel.title);
    const upcoming = panel.items.slice(index + 1);
    const button = snapshot.nextButton || {};
    const result = {
      source: kind === 'queue' ? 'queue' : 'playlist panel', detail: kind + ' (' + panel.where + ')',
      current: panel.items[index], items: upcoming, notes: [],
      confirmed: null, playerOrder: compareOrder(panel.items, (snapshot.playerApi || {}).playlist)
    };
    if (result.playerOrder === 'different') result.notes.push("The player's own list is in a different order from the panel.");

    // null: looked for the switch and did not find it. Mixes and queues are assumed to have none.
    if (kind === 'playlist' && panel.shuffle === null) {
      result.notes.push('The shuffle switch could not be read; if shuffle is on, this order is wrong.');
    }

    const first = firstPlayable(upcoming);
    if (first) {
      if (button.videoId) {
        result.confirmed = button.videoId === first.videoId;
        if (!result.confirmed) result.notes.push('The Next button points elsewhere, so this order may not be what plays.');
      }
      return result;
    }

    const next = suggestion(snapshot, currentId);
    if (!next) {
      result.items = [];
      result.notes.push('Last item of the list; what follows could not be read.');
      return result;
    }
    const inList = panel.items.find((i) => i.videoId === next.item.videoId);
    if (inList) {
      result.items = [inList];
      result.notes.push('End of the list: the Next button goes back into it (loop).');
      return result;
    }
    return Object.assign(result, {
      source: 'autoplay',
      detail: 'after the last item of the ' + kind + ', from ' + next.via,
      items: [next.item],
      notes: result.notes.concat(autoplayNotes(snapshot, next))
    });
  }

  function decide(snapshot) {
    const page = snapshot.page || {};
    const player = snapshot.playerApi || {};
    if (page.navigating) return unavailable('the page is changing');
    if (page.isShorts) return unavailable('Shorts are not covered');

    const currentId = page.videoId || player.videoId || null;
    const usable = (snapshot.panels || []).filter((p) =>
      p.visible && p.items.length > 0 &&
      !(p.where === 'watch' && page.listId && p.listId && p.listId !== page.listId));
    const rank = (p) => (page.listId && p.listId === page.listId ? 0 : p.where === (page.isWatch ? 'watch' : 'miniplayer') ? 1 : 2);
    usable.sort((a, b) => rank(a) - rank(b));

    // With shuffle on, the panel, the player's list and the Next button all kept the unshuffled
    // order while other videos played, so none of them can be shown or used as a cross-check.
    if (usable.some((p) => p.shuffle === true)) return unavailable('shuffle is on: the page does not show what plays next');

    let reason = null;
    for (const panel of usable) {
      const found = currentIndex(panel.items, currentId);
      if (found.index !== undefined) return fromPanel(snapshot, panel, found.index, currentId);
      if (confirmedRow(snapshot, panel.items, found.playingAt)) {
        const result = fromPanel(snapshot, panel, found.playingAt, currentId);
        result.notes.push('The highlight is on another row; the list is placed by the playing video.');
        return result;
      }
      reason = reason || found.reason;
    }
    if (reason) return unavailable(reason);

    if (!currentId) return unavailable('no video is open or playing');
    if (page.listId) return unavailable('this video is in a list, but no list panel could be read');

    const playlist = player.playlist || [];
    const at = playlist.indexOf(currentId);
    if (at >= 0 && at < playlist.length - 1) return unavailable('the player holds a list that no visible panel shows');
    if (!page.isWatch) return unavailable('not a watch page, and no miniplayer list is shown');

    const next = suggestion(snapshot, currentId);
    if (!next) return unavailable('neither the Next button nor the page data named a video');
    return {
      source: 'autoplay', detail: 'single video, from ' + next.via,
      current: { videoId: currentId, title: snapshot.currentTitle || null },
      items: [next.item], notes: autoplayNotes(snapshot, next), confirmed: null, playerOrder: null
    };
  }

  function evaluate(snapshot) {
    const result = decide(snapshot);
    if (snapshot.adShowing) result.notes.push('An ad is playing; readings may differ until it ends.');
    return result;
  }

  // Changes when what would be shown changes; used for the in-memory change history.
  function signature(result) {
    return [result.source, result.current && result.current.videoId, result.items.slice(0, 20).map((i) => i.videoId).join(',')].join('|');
  }

  // Diagnostic text. Without includeTitles it carries no video ids, titles, channels or list ids:
  // ids become aliases (v1, v2, ...) so orders can still be compared.
  function buildReport(data, includeTitles) {
    const aliases = new Map();
    const alias = (id) => {
      if (!id) return null;
      if (!aliases.has(id)) aliases.set(id, 'v' + (aliases.size + 1));
      return aliases.get(id);
    };
    const listPrefix = (id) => (id ? id.slice(0, /^(RD|TL)/.test(id) ? 4 : 2) + '...' : null);
    const item = (i) => {
      if (!i) return null;
      const out = { v: alias(i.videoId) };
      if (i.selected) out.selected = true;
      if (i.unplayable) out.unplayable = true;
      out.hasTitle = Boolean(i.title);
      if (includeTitles) { out.title = i.title || null; out.channel = i.channel || null; }
      return out;
    };
    const s = data.snapshot;
    const r = data.result;
    const page = s.page || {};
    const report = {
      tool: 'parallax-upnext-trial ' + (data.version || '?'),
      chrome: data.chrome || null,
      titlesIncluded: Boolean(includeTitles),
      result: {
        source: r.source, detail: r.detail, confirmedByNextButton: r.confirmed, playerOrder: r.playerOrder,
        notes: r.notes, current: item(r.current), upcomingCount: r.items.length, upcoming: r.items.slice(0, 30).map(item)
      },
      page: {
        kind: page.isWatch ? 'watch' : page.isShorts ? 'shorts' : 'other',
        current: alias(page.videoId), list: listPrefix(page.listId), navigating: Boolean(page.navigating),
        hidden: Boolean(page.hidden), navigationsSeen: page.navigations || { start: 0, finish: 0 }
      },
      panels: (s.panels || []).map((p) => {
        const out = {
          where: p.where, visible: p.visible, list: listPrefix(p.listId), position: p.positionText,
          headingIsQueue: p.title === 'Queue', itemCount: p.items.length, shuffle: p.shuffle, toggles: p.toggles,
          selectedAt: p.items.map((i, n) => (i.selected ? n : -1)).filter((n) => n >= 0),
          first: p.items.slice(0, 5).map(item), childTags: p.childTags
        };
        if (includeTitles) out.heading = p.title;
        return out;
      }),
      nextButton: s.nextButton && {
        present: s.nextButton.present, visible: s.nextButton.visible, hasHref: s.nextButton.hasHref,
        v: alias(s.nextButton.videoId), hasTitle: Boolean(s.nextButton.title), attributes: s.nextButton.attributes,
        title: includeTitles ? s.nextButton.title : undefined
      },
      autoplayOn: s.autoplayOn,
      adShowing: s.adShowing,
      cast: { localVideoSrc: s.localVideoSrc, remoteShown: s.remoteShown },
      playerApi: s.playerApi && {
        current: alias(s.playerApi.videoId), index: s.playerApi.index, list: listPrefix(s.playerApi.listId),
        length: (s.playerApi.playlist || []).length, ordered: (s.playerApi.playlist || []).slice(0, 30).map(alias)
      },
      pageData: s.pageData && {
        from: s.pageData.from, matchesCurrent: s.pageData.matchesCurrent, autoplay: alias(s.pageData.autoplayVideoId),
        title: includeTitles ? s.pageData.autoplayTitle : undefined
      },
      census: s.census,
      changes: (data.history || []).map((h) => ({
        secondsAgo: h.secondsAgo, hidden: h.hidden, source: h.source, current: alias(h.current), next: alias(h.next), count: h.count
      })),
      errors: s.errors
    };
    return JSON.stringify(report, null, 1);
  }

  const api = { parseVideoRef, evaluate, signature, buildReport };
  root.PlxUpNext = Object.assign(root.PlxUpNext || {}, api);
  if (typeof module !== 'undefined') module.exports = api;
})(typeof globalThis !== 'undefined' ? globalThis : this);
