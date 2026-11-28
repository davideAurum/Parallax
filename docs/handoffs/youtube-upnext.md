# YouTube Up next: trial write-up

Goal `youtube-playback`, stage 1, lane `upnext-trial`. Live runs of 2026-11-27,
Chrome 158 on this PC. **Go for local playback with shuffle off, with
conditions; no up next with shuffle on or during a Chrome cast.** See
[Decision](#decision).

Trial code and steps: [tools/trials/youtube/upnext](../../tools/trials/youtube/upnext/README.md).

## What the trial reads

| Need | First source | Fallback or cross-check |
| --- | --- | --- |
| Playlist, Mix, queue | `ytd-playlist-panel-renderer` items, in displayed order | Player's Next button and `getPlaylist()` order; a disagreement is shown |
| Single video, end of a list | Player's Next button link and tooltip | `playerOverlays` autoplay entry in the page data, only if it names the playing video |
| Autoplay on or off | `.ytp-autonav-toggle-button` `aria-checked` | none |
| Page changes | `yt-navigate-start` / `yt-navigate-finish`, re-reading the DOM on demand | none |
| Which row is playing | The highlighted row | If the highlight is on another video, the playing video's own row, only when the Next button names the video after it; otherwise `unavailable` |
| Shuffle | A header button with `aria-pressed`, picked by an English "Shuffle" label | on: `unavailable`; not found on a playlist: a warning |

The names were written from memory; the results below say what has been seen to
work. Not covered: Shorts, YouTube Music, `m.youtube.com`, embedded players, the
TV's own app (the TV lane's question).

## Observed lists (M1)

Not casting. The last column matters: only two cases were read by the extension
itself. The others were page reads equivalent to the extension's, made by the
main session in the user's Chrome while he watched; neither the popup nor the
shipped decision rules were what read them.

| Case | What was seen | Read by |
| --- | --- | --- |
| Mix | From the playlist panel: 25 entries, 24 upcoming, with titles and channels. The player's own order was the same and the Next button named the first upcoming entry. No errors. | the extension |
| Last video of a playlist | Source `autoplay`, one upcoming video from the Next button, matching the page data. | the extension |
| Playlist, second video (panel says 17, lists 16) | Panel, player order and Next button agreed. | equivalent page reads |
| Same playlist after pressing Next | The list moved on correctly. | equivalent page reads |
| Single video, autoplay on | Next button and page data named the same video, and that video played when the song ended. It was **not** the top of the right-hand column. | equivalent page reads |

What this means for the product:

- **After the last video, say so.** The user did not expect an entry there. It
  must read as "after the playlist (autoplay)", not as part of the playlist. The
  trial popup says this only in the line under its `autoplay` heading.
- **The right-hand column is not Up next.** Use the Next button for a single
  video.
- **Do not count by the panel's position text.** It said 17 with 16 listed and a
  message row, probably one unavailable video hidden (not confirmed).
- Mixes are what the user listens to most, and a local Mix read correctly.

The user accepted these page reads in place of popup checks for the mid-playlist,
song-change and single-video parts of M1. A track change within a Mix was not
shown.

## Shuffle and queue edits (M2)

Not casting. Both were page reads in the user's Chrome while he watched, made by
the main session; the extension's popup and decision rules did not read them.

**Shuffle: the page's up next is wrong.** With shuffle on (its button had
`aria-pressed="true"`), the panel, the player's `getPlaylist()` order and the
Next button all kept the unshuffled order. Two presses of Next played other
videos:

| Predicted | Played |
| --- | --- |
| item 3 | item 15 |
| item 16 | item 12 |

The three sources agreeing with each other is therefore no evidence while shuffle
is on. Shuffle was turned off again afterwards.

**Queue editing: right, apart from the highlight.**

| Step | What was seen |
| --- | --- |
| Add two videos to the queue | The panel was headed `Queue`; order and Next button right. |
| Drag to reorder | Panel order and Next button right, but **the highlight moved to the wrong row**. |
| Remove | Right. |
| Press Next | The predicted queued video played. |

The temporary queue was discarded with the tab. A reader that trusts only the
highlight would report `unavailable` after a drag; match by the playing video too.

**Trial extension 0.1.1** was changed to match: shuffle on reads `unavailable`,
and a contradicted highlight is replaced by the playing video's row only when the
Next button confirms it (so not on the last row). **Neither change has been run
against YouTube.** Finding the shuffle button by its label is a guess; the report
lists each header toggle's state so a miss can be seen.

## Getting the list to Rainmeter

Rainmeter's Lua cannot receive from a browser, so any route ends the same way as
the Spotify queue: a helper writes a small, size-bounded snapshot file under
`%LOCALAPPDATA%\Parallax\Media\` and a passive Lua reader shows it. AGENTS.md
rules out launching a process per poll or per update.

| Route | How it works | Install cost | Privacy and security | Notes |
| --- | --- | --- | --- | --- |
| **A. Native messaging, one long-lived port** (`connectNative`) | The extension's service worker opens a port; Chrome starts the helper once and sends it messages over stdin. | `nativeMessaging` permission; a host manifest file and an `HKCU\Software\Google\Chrome\NativeMessagingHosts\<name>` registry value; removal must delete both. | No open port. The host manifest's `allowed_origins` limits it to the named extension. The worker must check each sender and the helper must bound what it writes. | One process per connection, kept while the port is open; an open port keeps the worker alive (Chrome 105+). If the helper dies, reconnect with backoff, not in a tight loop. |
| A'. `sendNativeMessage` | One message at a time. | as A | as A | **Ruled out:** Chrome starts a new process for every message. |
| **B. Loopback HTTP** | A helper listens on `127.0.0.1`; the service worker posts each change. | A `http://127.0.0.1/*` host permission; no registry. The helper is started like Media's existing ones (explicit Start, saved intent, owner lease). | A listening port that other local programs and web pages can try to reach: needs an `Origin` check and a shared token, so also a pairing step. | One long-lived helper. A port clash needs a visible error. |
| C. Loopback WebSocket | As B with one connection. | as B | as B | More helper code than B. Traffic keeps the worker alive (Chrome 116+). |
| D. `chrome.downloads` writes a file | The extension saves the list as a download. | `downloads` permission; no helper or registry. | Viewing data lands in Downloads and the download history. | Poor fit; not recommended. |
| E. Through WebNowPlaying | Reuse the extension and plugin already installed. | none | as today | No known way to carry a list without changing both third-party projects (unverified). |

Every route also needs the extension installed. For this trial that is **Load
unpacked** with Developer mode. For stage 4 it still has to be decided whether
that is acceptable or whether to publish through the Chrome Web Store, which
brings an account and a review (not researched here).

Privacy in every route: titles and channels of what you watch would be written
to disk. Keep only the current list, outside the repository and the skin folder,
clear it on Stop and when the tab closes, and send nothing off this PC.

**Provisional leaning, not a decision:** A, because it opens no port and needs no
token. Its price is the registry value, which the user must approve and which
needs an explicit setup and removal action in Media. B is the choice if the
registry change is unwanted.

Chrome facts used above:
[native messaging](https://developer.chrome.com/docs/extensions/develop/concepts/native-messaging)
and
[service worker lifetime](https://developer.chrome.com/docs/extensions/develop/concepts/service-workers/lifecycle),
read 2026-11-27. Not checked: whether a PowerShell helper works well as a native
host (it would need a wrapper script and binary stdin), whether it shows a
console window, how an unpacked extension's id stays fixed for
`allowed_origins`, and whether a non-admin helper can listen on `127.0.0.1` with
.NET's HTTP listener.

The user has approved building the extension plus a small local helper. **Which
route is not decided:** ask at stage 4, since A needs an `HKCU` registry value.

## Casting from Chrome (M2)

The user's observations during Chrome casts of the same day. Where a "list" is
named in the second case, it is the Mix list from an earlier extension report.
Whether the popup reads anything on a casting tab was not recorded.

- **First cast:** the TV showed no up-next list. The Chrome page showed one, but
  it was not what the TV was playing from.
- **A stale tab reconnected to the TV**, in order:
  1. The TV played the list's second entry.
  2. After Next in the tab, the TV played the third entry. The user then said the
     tab had moved on and the TV followed only once he pressed play again, so
     this match included a manual resync.
  3. A song ended untouched: the TV started the next listed entry, and the tab
     did not advance.
  4. At the following change, untouched, the TV played the Mix's first song
     instead of the listed next entry.

The page and the TV drift apart, so the page's list cannot be shown as the TV's
up next. **User decision:** a Chrome cast shows what is playing and the
controls, with no queue; the goal's primary endpoint was reworded to allow it.

## Checked and not checked (M2)

| Item | State |
| --- | --- |
| Extension loads with no permissions and produces its report | seen working (Mix, end of playlist) |
| Panel items, Next button, player order, page data | seen to agree, as in the M1 table |
| Casting tab | the user's observations above; not a popup reading |
| Add to queue, drag to reorder, remove | page reads: right; highlight wrong after the drag |
| Shuffle | page reads: **the page's order is wrong** |
| The extension's own handling of shuffle and of the stale highlight | offline tests only; **not run live** |
| Queue list ids (`TLPQ`/`TLGG`) | **not checked**; the `Queue` heading was seen |
| Loop | **not checked** |
| Ads | **not checked** |
| List changes while the tab is in the background | **not checked** |
| Miniplayer, Autoplay off | **not checked** |
| The in-page navigation events and the autoplay switch selector | **not checked** (no result records them) |
| Detecting from the page that it is casting | **not checked** |
| Native messaging or loopback delivery | not built or tried; documentation only |

The page-script probe ran and agreed with the page, but in every case seen the
panel or the Next button already had the answer. Stage 4 can start without it
and add it back only if a case needs it.

## Decision

**Go** for stage 4's Up next on **local playback with shuffle off**: playlist,
Mix, queue and single video. **No-go** for Up next from the page **with shuffle
on** or during a Chrome cast.

This go is weaker than the draft's own bar, which asked for a background-tab
answer first. It rests on one Mix and one playlist end read by the extension,
plus equivalent page reads (the queue only that way), on one PC. Conditions for
stage 4:

1. **First, the background tab.** Music usually plays in a tab that is not in
   front. If the page stops updating its list there, revisit this go before
   building a helper.
2. **Detect shuffle and show no up next.** Test the detection live, including with
   the miniplayer. Where a playlist's shuffle state cannot be read, show
   `unavailable` (the trial only warns, so that a wrong guess at the button does
   not hide everything during testing).
3. **Show no queue while casting.** The helper path needs a tested way to know
   (the report records the remote overlay and whether the local video has a
   source; neither has been checked on a casting tab).
4. **Do not rely on the highlight alone.** Place the list by the playing video,
   confirmed as above, and test it after a drag.
5. Before shipping: ads and loop checked. Until then, show `unavailable` where the
   reading cannot be confirmed.
6. Ask the user for the delivery route, and for how the extension is installed.
