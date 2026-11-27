// Runs in the page's own JavaScript world, only when asked, to read what the page's DOM does not
// show: the player's list order and the page data's autoplay video. Read-only; every name below
// is from memory and unverified. Replies synchronously with a JSON string.
(function () {
  'use strict';

  const label = (t) => (t && (t.simpleText || (t.runs || []).map((r) => r.text).join(''))) || null;

  function playerApi(errors) {
    try {
      const p = document.getElementById('movie_player');
      if (!p || typeof p.getVideoData !== 'function') return null;
      const call = (name) => (typeof p[name] === 'function' ? p[name]() : null);
      return {
        videoId: (call('getVideoData') || {}).video_id || null,
        playlist: call('getPlaylist') || [],
        index: call('getPlaylistIndex'),
        listId: call('getPlaylistId')
      };
    } catch (e) {
      errors.push('playerApi: ' + e.name);
      return null;
    }
  }

  // The page data can be left over from an earlier video, so it counts only when it names this one.
  function pageData(videoId, errors) {
    const sources = {
      'ytd-page-manager': () => document.querySelector('ytd-page-manager').getCurrentData().response,
      'ytd-app': () => document.querySelector('ytd-app').data.response,
      ytInitialData: () => window.ytInitialData
    };
    let stale = null;
    for (const [from, read] of Object.entries(sources)) {
      try {
        const data = read();
        if (!data || !data.contents) continue;
        const results = data.contents.twoColumnWatchNextResults || {};
        const own = ((data.currentVideoEndpoint || {}).watchEndpoint || {}).videoId;
        const overlay = ((((data.playerOverlays || {}).playerOverlayRenderer || {}).autoplay || {}).playerOverlayAutoplayRenderer) || {};
        const sets = (((results.autoplay || {}).autoplay || {}).sets) || [];
        const auto = ((((sets[0] || {}).autoplayVideo || {}).watchEndpoint) || {}).videoId;
        const found = {
          from,
          matchesCurrent: Boolean(videoId && own === videoId),
          autoplayVideoId: overlay.videoId || auto || null,
          autoplayTitle: overlay.videoId ? label(overlay.videoTitle) : null
        };
        if (found.matchesCurrent) return found;
        stale = stale || found;
      } catch (e) {
        // A TypeError only means this source does not exist here.
        if (!(e instanceof TypeError)) errors.push(from + ': ' + e.name);
      }
    }
    return stale;
  }

  document.addEventListener('plx-upnext-ask', () => {
    const errors = [];
    const player = playerApi(errors);
    const videoId = new URLSearchParams(location.search).get('v') || (player && player.videoId);
    document.dispatchEvent(new CustomEvent('plx-upnext-answer', {
      detail: JSON.stringify({ playerApi: player, pageData: pageData(videoId, errors), errors })
    }));
  });
})();
