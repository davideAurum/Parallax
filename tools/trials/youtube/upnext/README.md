# Trial: reading YouTube's Up next

Throwaway Chrome extension for the `youtube-playback` goal, stage 1. It answers
one question: can an extension read what the watch page will play next? Nothing
here ships, and nothing connects to Rainmeter. Results go in
[youtube-upnext.md](../../../../docs/handoffs/youtube-upnext.md).

**Only partly tried against YouTube.** The names in it were written from memory;
the [write-up](../../../../docs/handoffs/youtube-upnext.md#checked-and-not-checked-m2)
says what has been seen to work and what has not. Where something reads
`unavailable` or looks wrong, the report is how it gets fixed.

## What it can access

- It runs on `https://www.youtube.com/*` only. It declares no `permissions` or
  `host_permissions`. Chrome still says it can read and change data on that site.
- It makes no network requests and stores nothing. It keeps the last 15 list
  changes in the tab's memory until the tab is reloaded or closed.
- `probe-main.js` runs inside YouTube's own page script context, because the
  player's list order and the page data are not visible from outside it. It only
  reads, and only when asked.

## Load it

Needs Chrome 111 or later.

1. Open `chrome://extensions`.
2. Turn on **Developer mode** (top right).
3. Choose **Load unpacked** and select this folder (the one with
   `manifest.json`).
4. **Reload every YouTube tab** that was already open.
5. Pin **Parallax trial: YouTube Up next** from the puzzle-piece menu.

To remove it, use **Remove** on `chrome://extensions`. After a code change, use
the reload arrow there, then reload the YouTube tab.

## Reading the popup

Click the icon while a YouTube tab is in front. The heading is where the list
came from:

| Heading | Meaning |
| --- | --- |
| `playlist panel` | The list beside the video (a playlist or a Mix; the line below says which). |
| `queue` | The temporary queue made with **Add to queue**. |
| `autoplay` | One video: what the page suggests playing next. |
| `unavailable` | It could not tell, or shuffle is on (the page then does not show what plays next). The line below says why. |

It refreshes every 2 seconds while open. **Copy report** copies a diagnostic to
paste back into the chat. By default it has no titles, channels, video ids or
playlist ids: videos appear as `v1`, `v2`, ..., and playlist ids are cut to a
two or four letter prefix. Tick **include titles and channels** only if asked,
and do not save reports in the repository.

## What to try

For each, compare the popup with what YouTube shows, then paste the report with
one line saying what you did and what was wrong, if anything. After clicking
around, do not reload the page: in-page navigation is part of the test.

First round (milestone M1):

1. **Playlist.** Play one of your playlists from the middle. Does the list match
   the panel, starting with the next video? Skip ahead once and check again.
2. **Mix.** Start a Mix and check the same way.
3. **Single video.** Open a video that is not in a list, with the player's
   Autoplay switch on. Does the one entry match the player's Next button (hover
   it)? Let it play to the end: did that video start? Then try with Autoplay off.

Second round (milestone M2):

4. **Add to queue.** On a single video, use a suggestion's menu, **Add to
   queue**, twice. Then remove one or drag to reorder. After a drag the list
   should still start after the playing video. Also try it during a playlist, if
   YouTube offers it there.
5. **Miniplayer.** With a queue or playlist playing, go to the YouTube home page
   so the small player appears, and open the popup.
6. **Shuffle.** Turn shuffle on in a playlist: the popup should read
   `unavailable` and say shuffle is on. Turn it off again: the list should come
   back with no warning about the shuffle switch. Try loop on the last video too.
7. **Background tab.** Leave a playlist or Mix to advance at least once while
   another tab is in front, then come back and copy the report straight away.
8. **Cast tab.** Cast a playlist from the YouTube player's Cast button to the TV.
   Open the popup on that tab, then check again after the TV moves to the next
   video.

## Offline checks

```
node --test tools/trials/youtube/upnext/tests/upnext.test.js tools/trials/youtube/upnext/tests/wiring.test.js
```

Hand-made data and a stubbed page: they cover the decision rules, the report's
redaction and the wiring between the scripts. They cannot show that any selector
matches YouTube or that Chrome loads the extension.
