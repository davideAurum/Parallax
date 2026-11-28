// Follows YouTube's in-page navigation, keeps a short in-memory change history, and answers the popup.
(function () {
  'use strict';
  const { collect, evaluate, signature } = globalThis.PlxUpNext;
  const nav = { start: 0, finish: 0, navigating: false, since: 0 };
  const history = [];
  let lastSignature = null;

  // Event names are YouTube's own and unverified; the report counts how often they fire.
  document.addEventListener('yt-navigate-start', () => {
    nav.start += 1;
    nav.navigating = true;
    nav.since = Date.now();
  });
  document.addEventListener('yt-navigate-finish', () => {
    nav.finish += 1;
    nav.navigating = false;
  });

  function probe() {
    let answer = null;
    const listen = (event) => {
      try { answer = JSON.parse(event.detail); } catch (e) { answer = null; }
    };
    document.addEventListener('plx-upnext-answer', listen);
    document.dispatchEvent(new CustomEvent('plx-upnext-ask'));
    document.removeEventListener('plx-upnext-answer', listen);
    return answer;
  }

  function read() {
    // A missed "finish" event must not leave the page "changing" forever.
    if (nav.navigating && Date.now() - nav.since > 10000) nav.navigating = false;
    const snapshot = collect(document, location, probe(), nav);
    return { snapshot, result: evaluate(snapshot) };
  }

  function remember(reading) {
    const { result, snapshot } = reading;
    const now = signature(result);
    if (now === lastSignature || snapshot.page.navigating) return;
    lastSignature = now;
    history.push({
      at: Date.now(),
      hidden: snapshot.page.hidden,
      source: result.source,
      current: result.current && result.current.videoId,
      next: result.items[0] ? result.items[0].videoId : null,
      count: result.items.length
    });
    if (history.length > 15) history.shift();
  }

  // Shows in the report whether the list keeps updating while the tab is in the background.
  setInterval(() => {
    try { remember(read()); } catch (e) { /* the popup path reports errors */ }
  }, 5000);

  chrome.runtime.onMessage.addListener((message, sender, reply) => {
    if (sender.id !== chrome.runtime.id || !message || message.type !== 'plx-upnext-read') return;
    try {
      const reading = read();
      remember(reading);
      reading.history = history.map((h) => Object.assign({}, h, { secondsAgo: Math.round((Date.now() - h.at) / 1000) }));
      reply(reading);
    } catch (e) {
      reply({ error: String(e && e.message) });
    }
  });
})();
