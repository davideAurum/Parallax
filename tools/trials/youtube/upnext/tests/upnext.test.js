// Offline checks on hand-made data: node --test tools/trials/youtube/upnext/tests/upnext.test.js
// They check the decision logic and that the code runs, not that the selectors match YouTube.
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { parseVideoRef, evaluate, buildReport } = require('../extract.js');
const { collect } = require('../collect.js');

const item = (videoId, extra) => Object.assign(
  { videoId, title: 'Title ' + videoId, channel: 'Channel ' + videoId, selected: false, unplayable: false }, extra);
const panel = (ids, selected, extra) => Object.assign({
  where: 'watch', visible: true, listId: 'PLexample000', title: 'Made up list', positionText: null,
  items: ids.map((id) => item(id, { selected: id === selected }))
}, extra);
const snap = (extra) => Object.assign({
  page: { isWatch: true, videoId: 'aaa', listId: 'PLexample000' }, panels: [], nextButton: { videoId: null },
  autoplayOn: true, playerApi: null, pageData: null
}, extra);
const single = (extra) => snap(Object.assign({ page: { isWatch: true, videoId: 'aaa', listId: null } }, extra));
const ids = (r) => r.items.map((i) => i.videoId);

test('parseVideoRef accepts watch links only', () => {
  assert.deepStrictEqual(parseVideoRef('/watch?v=aaa&list=PLx&index=2'), { videoId: 'aaa', listId: 'PLx' });
  assert.strictEqual(parseVideoRef('/shorts/aaa').videoId, null);
  assert.strictEqual(parseVideoRef('https://example.com/watch?v=aaa').videoId, null);
  assert.strictEqual(parseVideoRef(null).videoId, null);
});

test('playlist: items after the current one, in displayed order', () => {
  const r = evaluate(snap({ panels: [panel(['zzz', 'aaa', 'ccc', 'bbb'], 'aaa')], nextButton: { videoId: 'ccc' } }));
  assert.strictEqual(r.source, 'playlist panel');
  assert.deepStrictEqual(ids(r), ['ccc', 'bbb']);
  assert.strictEqual(r.confirmed, true);
});

test('mix and queue are told apart by list id', () => {
  const mix = evaluate(snap({
    page: { isWatch: true, videoId: 'aaa', listId: 'RDaaa' }, panels: [panel(['aaa', 'bbb'], 'aaa', { listId: 'RDaaa' })]
  }));
  assert.match(mix.detail, /^mix/);
  const queue = evaluate(single({ panels: [panel(['aaa', 'bbb'], 'aaa', { listId: 'TLPQxyz' })] }));
  assert.strictEqual(queue.source, 'queue');
});

test('Next button or player order disagreeing is reported, not hidden', () => {
  const r = evaluate(snap({
    panels: [panel(['aaa', 'bbb', 'ccc'], 'aaa')], nextButton: { videoId: 'ccc' },
    playerApi: { playlist: ['aaa', 'ccc', 'bbb'] }
  }));
  assert.strictEqual(r.confirmed, false);
  assert.strictEqual(r.playerOrder, 'different');
  assert.strictEqual(r.notes.length, 2);
});

test('unavailable rather than guessing', () => {
  const unavailable = (name, s) => assert.strictEqual(evaluate(s).source, 'unavailable', name);
  unavailable('stale highlight', snap({ panels: [panel(['bbb', 'aaa'], 'bbb')] }));
  unavailable('list URL, no panel', snap({ nextButton: { videoId: 'bbb' } }));
  unavailable('hidden panel', snap({ panels: [panel(['aaa', 'bbb'], 'aaa', { visible: false })], nextButton: { videoId: 'bbb' } }));
  unavailable('panel from another list', snap({ panels: [panel(['aaa', 'bbb'], 'aaa', { listId: 'PLother' })] }));
  unavailable('mid navigation', snap({ page: { isWatch: true, videoId: 'aaa', navigating: true } }));
  unavailable('shorts', snap({ page: { isShorts: true } }));
  unavailable('no video', snap({ page: { isWatch: false } }));
  unavailable('unshown player list', single({ nextButton: { videoId: 'bbb' }, playerApi: { playlist: ['aaa', 'ccc'] } }));
  unavailable('nothing named', single({}));
});

test('single video: autoplay from the Next button, then from matching page data', () => {
  const button = evaluate(single({ nextButton: { videoId: 'bbb', title: 'B' } }));
  assert.strictEqual(button.source, 'autoplay');
  assert.deepStrictEqual(ids(button), ['bbb']);
  const data = evaluate(single({ pageData: { matchesCurrent: true, autoplayVideoId: 'ccc', autoplayTitle: 'C' } }));
  assert.deepStrictEqual(ids(data), ['ccc']);
  assert.match(data.detail, /page data/);
  const stale = single({ pageData: { matchesCurrent: false, autoplayVideoId: 'ccc' } });
  assert.strictEqual(evaluate(stale).source, 'unavailable');
  const off = evaluate(single({ nextButton: { videoId: 'bbb' }, autoplayOn: false }));
  assert.match(off.notes[0], /Autoplay is off/);
});

test('last item: autoplay, or back into the list when looping', () => {
  const end = (next) => snap({
    page: { isWatch: true, videoId: 'bbb', listId: 'PLexample000' },
    panels: [panel(['aaa', 'bbb'], 'bbb')], nextButton: { videoId: next }
  });
  assert.strictEqual(evaluate(end('qqq')).source, 'autoplay');
  const loop = evaluate(end('aaa'));
  assert.strictEqual(loop.source, 'playlist panel');
  assert.deepStrictEqual(ids(loop), ['aaa']);
});

test('miniplayer list on another page uses the player video id', () => {
  const r = evaluate(snap({
    page: { isWatch: false }, playerApi: { videoId: 'aaa', playlist: [] },
    panels: [panel(['aaa', 'bbb'], null, { where: 'miniplayer' })]
  }));
  assert.deepStrictEqual(ids(r), ['bbb']);
});

test('report carries no ids, titles, channels or list ids unless asked', () => {
  const snapshot = snap({
    panels: [panel(['SECRETaaa', 'SECRETbbb'], 'SECRETaaa', { listId: 'PLSECRETLIST', title: 'SECRET list name' })],
    page: { isWatch: true, videoId: 'SECRETaaa', listId: 'PLSECRETLIST' },
    nextButton: { videoId: 'SECRETbbb', title: 'SECRET next' },
    playerApi: { videoId: 'SECRETaaa', playlist: ['SECRETaaa', 'SECRETbbb'], listId: 'PLSECRETLIST' },
    pageData: { matchesCurrent: true, autoplayVideoId: 'SECRETccc', autoplayTitle: 'SECRET auto' }
  });
  const data = {
    snapshot, result: evaluate(snapshot), history: [{ current: 'SECRETaaa', next: 'SECRETbbb', secondsAgo: 1 }]
  };
  const redacted = buildReport(data, false);
  assert.doesNotMatch(redacted, /SECRET|Title |Channel /);
  assert.strictEqual(JSON.parse(redacted).result.upcoming[0].v, JSON.parse(redacted).nextButton.v);
  assert.match(buildReport(data, true), /Title SECRETbbb/);
});

// A stand-in element answering exact selector strings, to run collect() without a browser.
function fake(attributes, matches, textContent) {
  return {
    tagName: 'X-FAKE', textContent: textContent || '', children: [],
    attributes: Object.keys(attributes).map((n) => ({ name: n })),
    getAttribute: (n) => (n in attributes ? attributes[n] : null),
    hasAttribute: (n) => n in attributes,
    querySelectorAll: (s) => matches[s] || [],
    querySelector: (s) => (matches[s] || [])[0] || null,
    closest: () => null,
    getClientRects: () => [1]
  };
}

test('collect reads a hand-made page into a snapshot evaluate() accepts', () => {
  const row = (id, selected) => fake(selected ? { selected: '' } : {}, {
    'a#wc-endpoint': [fake({ href: '/watch?v=' + id + '&list=PLexample000' }, {})],
    '#video-title': [fake({}, {}, ' Title ' + id + ' ')],
    '#byline': [fake({}, {}, 'Channel')]
  });
  const doc = fake({}, {
    'ytd-playlist-panel-renderer': [fake({}, { 'ytd-playlist-panel-video-renderer': [row('aaa', true), row('bbb')] })],
    '.ytp-next-button': [fake({ href: 'https://www.youtube.com/watch?v=bbb', 'data-tooltip-text': 'Title bbb' }, {})],
    '.ytp-autonav-toggle-button': [fake({ 'aria-checked': 'false' }, {})]
  });
  const snapshot = collect(doc, { href: 'https://www.youtube.com/watch?v=aaa&list=PLexample000' }, null, null);
  assert.deepStrictEqual(snapshot.errors, ['probe: no answer']);
  assert.strictEqual(snapshot.autoplayOn, false);
  assert.strictEqual(snapshot.panels[0].listId, 'PLexample000');
  assert.strictEqual(snapshot.panels[0].items[1].title, 'Title bbb');
  const r = evaluate(snapshot);
  assert.deepStrictEqual(ids(r), ['bbb']);
  assert.strictEqual(r.confirmed, true);
  assert.doesNotThrow(() => buildReport({ snapshot, result: r, history: [] }, false));
});

test('shuffle on: no up next, even when the Next button agrees with the panel', () => {
  const shuffled = (extra) => snap(Object.assign({
    panels: [panel(['aaa', 'bbb', 'ccc'], 'aaa', { shuffle: true })],
    nextButton: { videoId: 'bbb' }, playerApi: { playlist: ['aaa', 'bbb', 'ccc'] }
  }, extra));
  const r = evaluate(shuffled());
  assert.strictEqual(r.source, 'unavailable');
  assert.match(r.detail, /shuffle/);
  assert.deepStrictEqual(r.items, []);
  const off = shuffled({ panels: [panel(['aaa', 'bbb'], 'aaa', { shuffle: false })] });
  assert.deepStrictEqual(ids(evaluate(off)), ['bbb']);
  const unread = shuffled({ panels: [panel(['aaa', 'bbb'], 'aaa', { shuffle: null })] });
  assert.match(evaluate(unread).notes.join(' '), /shuffle switch could not be read/);
});

test('highlight on the wrong row: placed by the playing video only if the Next button confirms', () => {
  const dragged = (next, order) => snap({
    page: { isWatch: true, videoId: 'aaa', listId: null },
    panels: [panel(order || ['aaa', 'bbb', 'ccc'], 'ccc', { listId: 'TLPQxyz' })], nextButton: { videoId: next }
  });
  const r = evaluate(dragged('bbb'));
  assert.strictEqual(r.source, 'queue');
  assert.strictEqual(r.current.videoId, 'aaa');
  assert.deepStrictEqual(ids(r), ['bbb', 'ccc']);
  assert.match(r.notes.join(' '), /highlight is on another row/);
  assert.strictEqual(evaluate(dragged('ccc')).source, 'unavailable');
  assert.strictEqual(evaluate(dragged(null)).source, 'unavailable');
  assert.strictEqual(evaluate(dragged('bbb', ['aaa', 'bbb', 'aaa', 'ccc'])).source, 'unavailable');
});

test('collect reads the shuffle switch without keeping its label', () => {
  const toggle = (label, pressed) => fake({ 'aria-label': label, 'aria-pressed': pressed }, {});
  const read = (buttons) => collect(
    fake({}, { 'ytd-playlist-panel-renderer': [fake({}, { 'button[aria-pressed]': buttons })] }),
    { href: 'https://www.youtube.com/watch?v=aaa' }, null, null).panels[0];
  assert.strictEqual(read([toggle('Shuffle playlist', 'true')]).shuffle, true);
  assert.strictEqual(read([toggle('Shuffle playlist', 'false'), toggle('Other', 'true')]).shuffle, false);
  const unknown = read([toggle('Other', 'true')]);
  assert.strictEqual(unknown.shuffle, null);
  assert.deepStrictEqual(unknown.toggles, [{ shuffle: false, pressed: true }]);
});
