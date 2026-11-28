// Decodes YouTube's storyboard description (the seek-bar previews). The format
// is undocumented: anything unexpected yields no result.
(function (root) {
  'use strict';

  // spec: "<address with $L and $N>|w#h#count#cols#rows#interval#name#sigh|..."
  function parse(spec) {
    if (typeof spec !== 'string') return [];
    const parts = spec.split('|');
    const base = parts.shift();
    if (!/^https:\/\/i\d?\.ytimg\.com\/sb\//.test(base || '')) return [];
    const levels = [];
    parts.forEach((part, index) => {
      const f = part.split('#');
      if (f.length < 8) return;
      const [width, height, count, columns, rows, interval] = f.slice(0, 6).map(Number);
      if (!(width > 0 && height > 0 && count > 0 && columns > 0 && rows > 0 && interval >= 0)) return;
      levels.push({ base, index, width, height, count, columns, rows, interval, name: f[6], sigh: f[7] });
    });
    return levels;
  }

  // The largest pictures that are spaced in time.
  function best(levels) {
    const timed = levels.filter(l => l.interval > 0);
    return (timed.length ? timed : levels).slice().sort((a, b) => b.width - a.width)[0] || null;
  }

  function frameAt(level, seconds, duration) {
    const step = level.interval > 0 ? level.interval / 1000 : (duration > 0 ? duration / level.count : 0);
    if (!(step > 0) || !(seconds >= 0)) return 0;
    return Math.min(level.count - 1, Math.floor(seconds / step));
  }

  // Which sheet a frame is on, and where on it.
  function locate(level, frame) {
    const each = level.columns * level.rows;
    const sheet = Math.floor(frame / each);
    const at = frame % each;
    const name = level.name.split('$M').join(String(sheet));
    let url = level.base.split('$L').join(String(level.index)).split('$N').join(name);
    url += (url.includes('?') ? '&' : '?') + 'sigh=' + level.sigh;
    return { url, x: (at % level.columns) * level.width, y: Math.floor(at / level.columns) * level.height };
  }

  const api = { parse, best, frameAt, locate };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Storyboard = api;
})(this);
