// Shows two cover-sized squares from the current video's storyboard. Nothing is
// stored or sent anywhere; the pictures load from the same host the page uses.
'use strict';

const status = document.getElementById('status');
const sheets = new Map();
let tab, level, info, loopStep = 0;
let shown = null, next = null, changed = 0;

// Runs inside the page, where the player can be asked directly.
function readPlayer() {
  const player = document.getElementById('movie_player');
  const response = player && player.getPlayerResponse && player.getPlayerResponse();
  if (!response) return null;
  const boards = response.storyboards || {};
  return {
    spec: boards.playerStoryboardSpecRenderer ? boards.playerStoryboardSpecRenderer.spec : null,
    live: Boolean(boards.playerLiveStoryboardSpecRenderer),
    time: player.getCurrentTime(),
    duration: player.getDuration()
  };
}

async function ask() {
  const [result] = await chrome.scripting.executeScript({ target: { tabId: tab.id }, world: 'MAIN', func: readPlayer });
  return result && result.result;
}

function sheet(url) {
  if (!sheets.has(url)) {
    const image = new Image();
    image.onerror = () => { status.textContent = 'A preview picture could not be loaded.'; };
    image.src = url;
    sheets.set(url, image);
  }
  return sheets.get(url);
}

// alpha below 1 lays the picture over what is already there (the cross-fade).
function draw(id, frame, alpha = 1) {
  const canvas = document.getElementById(id);
  const context = canvas.getContext('2d');
  const where = Storyboard.locate(level, frame);
  const image = sheet(where.url);
  if (!image.complete || !image.naturalWidth) return;
  let { x, y } = where, width = level.width, height = level.height;
  let left = 0, top = 0, w = canvas.width, h = canvas.height;
  if (document.getElementById('zoom').checked) {
    const edge = Math.min(width, height);
    x += (width - edge) / 2; y += (height - edge) / 2; width = height = edge;
  } else {
    h = Math.round(w * height / width);
    if (h > canvas.height) { h = canvas.height; w = Math.round(h * width / height); }
    left = (canvas.width - w) / 2; top = (canvas.height - h) / 2;
  }
  // No fill while fading: filling at part strength would dim the old picture
  // before the new one covers it, and blink dark between pictures.
  if (alpha === 1) {
    context.fillStyle = '#191919';
    context.fillRect(0, 0, canvas.width, canvas.height);
  }
  context.globalAlpha = alpha;
  context.drawImage(image, x, y, width, height, left, top, w, h);
  context.globalAlpha = 1;
}

// The loop: six pictures starting at the current one. With fading, each new one
// comes in over the last half of its time or less (at most 0.4 s).
function animate(time) {
  const pace = Number(document.getElementById('pace').value);
  if (next === null || time - changed >= pace) {
    shown = next;
    const first = Storyboard.frameAt(level, info.time, info.duration);
    next = Math.min(level.count - 1, first + loopStep);
    loopStep = (loopStep + 1) % 6;
    changed = time;
  }
  const fade = Math.min(400, pace / 2);
  const part = document.getElementById('fade').checked && shown !== null ? Math.min(1, (time - changed) / fade) : 1;
  if (part < 1) draw('loop', shown);
  draw('loop', next, part);
  requestAnimationFrame(animate);
}

async function start() {
  [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  info = await ask();
  if (!info) { status.textContent = 'Open this on a YouTube video page.'; return; }
  level = Storyboard.best(Storyboard.parse(info.spec));
  if (!level) {
    status.textContent = info.live ? 'A live stream: its previews work differently and are not handled.' : 'This video has no previews.';
    return;
  }
  const every = level.interval > 0 ? level.interval / 1000 : info.duration / level.count;
  status.textContent = `Pictures ${level.width}x${level.height}, one every ${Math.round(every * 10) / 10} s of video.`;
  setInterval(async () => {
    const latest = await ask();
    if (latest) info = latest;
  }, 1000);
  setInterval(() => draw('now', Storyboard.frameAt(level, info.time, info.duration)), 250);
  requestAnimationFrame(animate);
}

start().catch(error => { status.textContent = 'Could not read this page: ' + error.message; });
