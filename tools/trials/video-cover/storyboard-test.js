// node tools/trials/video-cover/storyboard-test.js  (synthetic data only)
'use strict';
const assert = require('assert');
const S = require('./storyboard-extension/storyboard.js');

const spec = 'https://i.ytimg.com/sb/AAAAAAAAAAA/storyboard3_L$L/$N.jpg?sqp=x' +
  '|48#27#100#10#10#0#default#s0|80#45#242#10#10#10000#M$M#s1|160#90#242#5#5#10000#M$M#s2';
const levels = S.parse(spec);
assert.strictEqual(levels.length, 3);
const level = S.best(levels);
assert.strictEqual(level.width, 160);
assert.strictEqual(S.frameAt(level, 0, 2420), 0);
assert.strictEqual(S.frameAt(level, 259.9, 2420), 25);
assert.strictEqual(S.frameAt(level, 99999, 2420), 241);
assert.deepStrictEqual(S.locate(level, 0), { url: 'https://i.ytimg.com/sb/AAAAAAAAAAA/storyboard3_L2/M0.jpg?sqp=x&sigh=s2', x: 0, y: 0 });
assert.deepStrictEqual(S.locate(level, 31), { url: 'https://i.ytimg.com/sb/AAAAAAAAAAA/storyboard3_L2/M1.jpg?sqp=x&sigh=s2', x: 160, y: 90 });
// An untimed level is spread over the video.
assert.strictEqual(S.frameAt(levels[0], 50, 100), 50);
for (const bad of [null, '', 'https://example.com/sb/x|160#90#1#1#1#1#M$M#s', 'https://i.ytimg.com/sb/x|160#90#0#5#5#10000#M$M#s', 'https://i.ytimg.com/sb/x|junk'])
  assert.strictEqual(S.best(S.parse(bad)), null, String(bad));
console.log('storyboard decoding: all checks passed');
