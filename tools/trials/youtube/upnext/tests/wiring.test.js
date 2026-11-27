// Runs the shipped scripts in a stubbed page and popup, to catch wiring mistakes before a live run.
// Not a browser: it says nothing about Chrome's extension behaviour or YouTube's page.
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const root = path.join(__dirname, '..');
const source = (file) => fs.readFileSync(path.join(root, file), 'utf8');
const manifest = JSON.parse(source('manifest.json'));

function run(context, files) {
  vm.createContext(context);
  for (const file of files) vm.runInContext(source(file), context, { filename: file });
}

test('manifest asks for youtube.com only and no permissions', () => {
  assert.strictEqual(manifest.permissions, undefined);
  assert.strictEqual(manifest.host_permissions, undefined);
  for (const script of manifest.content_scripts) {
    assert.deepStrictEqual(script.matches, ['https://www.youtube.com/*']);
    for (const file of script.js) assert.ok(fs.existsSync(path.join(root, file)), file);
  }
  for (const file of [...manifest.content_scripts.flatMap((s) => s.js), 'popup.js']) {
    assert.doesNotMatch(source(file), /\b(fetch|XMLHttpRequest|WebSocket|sendBeacon)\b/, file);
  }
});

test('popup message reaches the page scripts and renders, with the probe answering', async () => {
  const document = new EventTarget();
  Object.assign(document, {
    visibilityState: 'visible',
    querySelector: () => null,
    querySelectorAll: () => [],
    getElementById: (id) => (id === 'movie_player' ? {
      getVideoData: () => ({ video_id: 'aaa' }), getPlaylist: () => [], getPlaylistIndex: () => -1, getPlaylistId: () => null
    } : null)
  });
  const location = { href: 'https://www.youtube.com/watch?v=aaa', search: '?v=aaa' };
  let listener;
  const page = {
    document, location, URL, URLSearchParams, CustomEvent, setInterval: () => 0,
    window: {
      ytInitialData: {
        contents: {}, currentVideoEndpoint: { watchEndpoint: { videoId: 'aaa' } },
        playerOverlays: { playerOverlayRenderer: { autoplay: { playerOverlayAutoplayRenderer: { videoId: 'bbb', videoTitle: { simpleText: 'B' } } } } }
      }
    },
    chrome: { runtime: { id: 'x', onMessage: { addListener: (f) => { listener = f; } } } }
  };
  const [isolated, main] = manifest.content_scripts;
  run(page, [...main.js, ...isolated.js]);

  let answer;
  listener({ type: 'plx-upnext-read' }, { id: 'x' }, (a) => { answer = a; });
  assert.strictEqual(answer.error, undefined);
  assert.strictEqual(answer.result.source, 'autoplay');
  assert.strictEqual(answer.result.items[0].title, 'B');
  document.dispatchEvent(new CustomEvent('yt-navigate-start'));
  listener({ type: 'plx-upnext-read' }, { id: 'x' }, (a) => { answer = a; });
  assert.strictEqual(answer.result.source, 'unavailable');

  const elements = {};
  const element = () => ({
    textContent: '', value: '', hidden: false, disabled: false, checked: false, children: [], handlers: {},
    replaceChildren(...c) { this.children = c; }, append(c) { this.children.push(c); }, select() {},
    addEventListener(type, f) { this.handlers[type] = f; }
  });
  document.dispatchEvent(new CustomEvent('yt-navigate-finish'));
  let copied = '';
  const popup = {
    URL, setInterval: () => 0,
    document: { getElementById: (id) => (elements[id] = elements[id] || element()), createElement: element },
    navigator: { userAgent: 'Chrome/140.0', clipboard: { writeText: async (t) => { copied = t; } } },
    chrome: {
      runtime: { getManifest: () => manifest },
      tabs: {
        query: async () => [{ id: 1 }],
        sendMessage: async (id, message) => new Promise((done) => listener(message, { id: 'x' }, (a) => done(structuredClone(a))))
      }
    }
  };
  assert.match(source('popup.html'), /extract\.js[\s\S]*popup\.js/);
  run(popup, ['extract.js', 'popup.js']);
  await new Promise((done) => setImmediate(done));
  assert.strictEqual(elements.source.textContent, 'autoplay');
  assert.strictEqual(elements.list.children[0].textContent, 'B');
  await elements.copy.handlers.click();
  assert.strictEqual(JSON.parse(copied).result.source, 'autoplay');
  assert.doesNotMatch(copied, /aaa|bbb/);
});
