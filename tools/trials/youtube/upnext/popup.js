// Shows the current reading, refreshed every 2 s while the popup is open. Page text is only ever
// written with textContent.
(function () {
  'use strict';
  const el = (id) => document.getElementById(id);
  let reading = null;

  const name = (item) => item.title || (item.videoId ? 'video ' + item.videoId + ' (no title read)' : 'unreadable item');

  function line(text) {
    const li = document.createElement('li');
    li.textContent = text;
    return li;
  }

  function show(source, detail, current, items, notes) {
    el('source').textContent = source;
    el('detail').textContent = detail;
    el('now').textContent = current ? 'Now: ' + name(current) : '';
    el('list').replaceChildren(...items.map((item) => {
      const li = line(name(item) + (item.unplayable ? ' (unplayable)' : ''));
      if (item.channel) {
        const channel = document.createElement('div');
        channel.className = 'channel';
        channel.textContent = item.channel;
        li.append(channel);
      }
      return li;
    }));
    el('notes').replaceChildren(...notes.map(line));
  }

  async function refresh() {
    let answer = null;
    try {
      const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
      answer = await chrome.tabs.sendMessage(tab.id, { type: 'plx-upnext-read' });
    } catch (e) {
      answer = null;
    }
    if (!answer || answer.error) {
      reading = null;
      el('copy').disabled = true;
      show('unavailable', answer ? 'reading failed: ' + answer.error
        : 'Open a www.youtube.com tab. If one is open, reload it after loading the extension.', null, [], []);
      return;
    }
    reading = answer;
    el('copy').disabled = false;
    const r = answer.result;
    show(r.source, r.detail + (r.confirmed === true ? ' - the Next button agrees' : ''), r.current, r.items, r.notes);
  }

  el('copy').addEventListener('click', async () => {
    if (!reading) return;
    const text = globalThis.PlxUpNext.buildReport({
      version: chrome.runtime.getManifest().version,
      chrome: (/Chrome\/(\d+)/.exec(navigator.userAgent) || [])[1] || null,
      snapshot: reading.snapshot,
      result: reading.result,
      history: reading.history
    }, el('titles').checked);
    el('report').value = text;
    el('report').hidden = false;
    try {
      await navigator.clipboard.writeText(text);
      el('copied').textContent = 'Copied. The same text is below if you want to check it first.';
    } catch (e) {
      el('report').select();
      el('copied').textContent = 'Could not copy; the text below is selected, press Ctrl+C.';
    }
  });

  refresh();
  setInterval(refresh, 2000);
})();
