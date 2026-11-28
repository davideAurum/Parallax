# YouTube on the TV: link trial results (2026-11-27)

Trial lane `tv-link-trial`, goal `youtube-playback`, stage 1. Tools:
[`tools/trials/youtube/tv-link/`](../../tools/trials/youtube/tv-link/README.md).
Nothing here ships and no skin changed.

Everything under "observed" rests on live runs done on 2026-11-27 by the main
session and the user, against **one** smart TV on the home network, read back
from the goal log and the local trial logs. It is one evening on one device, not
a statement about other TVs or app versions. No titles, ids, addresses or device
names are recorded here.

Three routes were tried:

| Route | How it connects |
|---|---|
| A. TV-code pairing | YouTube's unofficial Lounge API, paired by **Link with TV code**; sees the TV's own YouTube app |
| B. Local Cast read | Cast v2 on the LAN (mDNS, TLS, `GET_STATUS`), no sign-in; sees a cast from Chrome |
| C. Cast-session pairing | Lounge API again, with the screen id asked from the running cast app |

## Observed: what is playing

### A. TV-code pairing, the TV's own app

- Pairing by TV code worked.
- Events carried the video id, state, position and duration (`nowPlaying`,
  `onStateChange`). Pause, resume, seek and skipping to another video on the TV
  were reported.
- States seen: `3` loading, `1` playing, `2` paused, `0` at the end of a video,
  `-1` around starts and reconnects.
- No event carried a title. A title looked up by video id on YouTube's public
  oEmbed worked.
- Events are partial. `onStateChange` has no video id, some `nowPlaying` events
  carried only a list id, and `duration` was `0` while loading.
- No regular position updates were seen: position arrived with changes.
- The screen sent `loungeScreenDisconnected` several times while the TV was in
  use and could be joined again afterwards. The causes were not recorded.

### A. TV-code pairing during a Chrome cast

- **Does not work.** The paired screen disconnected when the cast was tried.
  Reconnecting listed only the trial's own client: no screen and no Chrome
  sender.

### B. Local Cast read during a Chrome cast

- mDNS discovery found the TV from this PC.
- The running app was YouTube (`233637DE`), offering the `cast.media` and
  `youtube.mdx` namespaces among others.
- Media status gave player state (`PLAYING`, `PAUSED`), position, duration, the
  video id, **title, subtitle and artwork**, a queue id and a current index, and
  the supported-commands flags.
- It gave no queue items.
- Only one-off reads were made. The queue id stayed a temporary queue id even
  after a playlist had been started.

### C. Cast-session pairing during a Chrome cast

- The cast app answered `getMdxSessionStatus` with a screen id, and that id got a
  Lounge token. Its screen is **not** the one paired by TV code.
- Events carried video id, state, position, duration and a queue id. Pause, seek,
  the end of a video and the automatic move to the next one were reported.
- In one run `nowPlaying` repeated about every 20 s while playing.
- No titles. `autoplayMode` was `UNSUPPORTED`.
- Playback continued after the trial's scripts connected and disconnected.

## Observed: up next

### A. The TV's own app

- `nowPlaying` carries `mdxExpandedReceiverVideoIdList`, a comma-separated list
  of video ids containing the current one. There was no `currentIndex`; the place
  is found by looking the current video id up.
- The entry after the current one was the video that played next in both
  automatic changes in the logs, and it matched the TV's own up next the one time
  the user compared them. The queue then was, the user thinks, not one of his own
  mixes or playlists.
- **A Mix gives a list too**, about 100 ids once settled. In the first seconds it
  grows (25 or 50, then 51 or 100), and the entry after the current one changed
  between those versions. Take the latest list and expect it to move.
- Which queue a list belonged to cannot be told from the events: the queue id
  stayed the same throughout the Mix test.
- One earlier reading, about a minute after the Mix was started by command, had a
  list of **1** (only the current video). Cause unknown.
- `autoplayUpNext` arrived with no data, except around that same reading, where
  it named one video.
- Ids only: titles need the lookup.

### B and C. A Chrome cast

- **No up next was found.** Local Cast status has only the current index. The
  cast-session pairing sent no id list, on connect or after a track change.
- A `getPlaylist` request sent on connect (tried from a scratch copy only; it is
  not in the committed scripts) answered HTTP 200 and brought nothing.
- `autoplayUpNext` was empty here too.
- The user saw no up-next list on the TV during the first cast. The Chrome page
  showed one, but it was not what the TV played from. What the TV picked were
  songs he knows, following on sensibly.
- A later cast of a Mix, from a stale tab the user had reconnected to the TV
  (observed with the `upnext-trial` lane, which reads the Chrome page):
  - For a while the TV followed the page's Mix order: its second and third
    entries, and once the listed next on its own after a song ended.
  - The tab and the TV drifted apart: Next moved the tab but not the TV until the
    user pressed play again, and the tab did not advance when the TV did.
  - Then, untouched, the TV played the Mix's first song instead of the listed
    next.
- So the Chrome page's list cannot be relied on for a cast either.

## Observed: commands

### The TV's own app (TV-code pairing)

Sent after pairing the TV by code again (why that was needed is not recorded).
Effects are what the user saw on the TV; the watcher did not report them.

| Command | Result |
|---|---|
| `setPlaylist` with a **Mix** id and a video id | Obeyed: the Mix's first song played |
| `pause` | Obeyed |
| `play` | **Unclear:** the user saw the TV on the Mix's first song instead of resuming the paused one (see below) |
| `next` | Obeyed: the TV went to the video the id list named first after the current one |

- About the odd `play`: the log shows the screen already reporting that later
  song when the `play` script connected, about 0.1 s **before** it sent `play`.
  So the move had happened by then.
- **Hypothesis (the user's, not tested):** the paused song had been started on
  its own rather than from a Mix, so on pause the TV stopped it and autoplayed
  another queue. The timing partly fits: the later song's position (92.9 s at
  19:23:06) puts its start near 19:21:33, if it played without interruption,
  about 6 s after `pause` was sent and well before `play`. The queue id did not
  change. If this is right, the list read just before the pause belonged to a
  single song, not to a Mix.
- An earlier round of `pause`, `play` and `next` in the same sitting was cut off
  by a disconnect. No effect was observed and what reached the TV is not recorded.
- Only a Mix was started this way, not an ordinary playlist.
- **The watcher stopped receiving events after a command from the separate sender
  script.** This happened in the cast runs too. Guess: the sender's own
  connection displaces the watcher's (both scripts also present the same remote
  id). Not tested.

### A Chrome cast (cast-session pairing)

Sent when the user approved. Effects were checked with local Cast status, not by
the HTTP answer.

| Command | Result |
|---|---|
| `setPlaylist` (public playlist, its last video) | Obeyed: switched to that video; `hasNext` false |
| `setPlaylist` (same playlist, its first video) | Obeyed: that video, index 0 |
| `next`, twice | Obeyed: the playlist page's second and third videos, index 1 then 2 |
| `pause` | Obeyed |
| `play` | Obeyed |

- Each effect was there at the first status read, about 10 s after the command
  (under 30 s for the first). Latency was not measured.
- Both `setPlaylist` runs sent a video id as well as the playlist id. Starting
  from a playlist id alone was **not** tried.
- With shuffle off, the first three videos of that one public playlist played in
  the playlist page's order. That is three videos of one playlist, no more.
- Starting the playlist's last video reported **index 16** (counted from 0),
  while a read of the playlist page found 16 videos, so 15 was expected. That
  read drops duplicate videos, which could explain it (a guess). **Unexplained.**

## Not verified

- Speaker or display: **skipped by the user's decision**; speakers are untested.
  Discovery found only the TV.
- `play` on the TV's own app: it has no clean test.
- On the TV's own app: starting an ordinary playlist, and any command's effect as
  reported by events rather than seen by the user.
- Starting a Mix over the cast-session pairing; starting a Mix or playlist
  without a video id; private playlists; shuffle and loop; playlist order past
  three videos; queue edits from a phone.
- Mixes beyond one sitting on the TV's own app (the user listens to Mixes more
  than anything else, goal log `youtube-playback-20`).
- The TV app's up next for the user's own playlists, and with autoplay off.
- Whether the cast-session screen id and token survive stopping and restarting a
  cast, or a TV restart.
- Token refresh, and how long the TV-code pairing lasts, over days.
- Local Cast over a long-lived connection (pushed status updates).
- Recovery after the PC sleeps or the network drops.
- What the casting Chrome tab shows or does while another client sends commands.

## Go or no-go

| Route | Now playing | Up next | Controls | Decision |
|---|---|---|---|---|
| A. TV-code pairing, TV's own app | Yes (titles by lookup) | Yes, from the id list, Mixes included | Start a Mix, `next`, `pause` yes; `play` unclear | **Go.** Check `play` again before relying on it. |
| A during a Chrome cast | No | No | No | **No-go.** |
| B. Local Cast read | Yes, with title | No | Not tried | **Go** for a cast's now playing: read-only, no credentials. |
| C. Cast-session pairing | Yes (titles by lookup) | No | Yes | **Go** for controls, subject to the open decision below. **No queue.** |
| Speaker or display | - | - | - | **No result.** Leave out of stage 2. |

**Overall: go for stage 2.** The TV's own app gets a queue, Mixes included. A
Chrome cast shows what is playing and its controls, **with no queue**: Lounge
sends no list, local Cast has only the index, and the Chrome page's list does not
reliably match what the TV plays.

**Decided by the user** (goal log `youtube-playback-29`): casts show what is
playing and controls with no queue, and the goal's primary endpoint is reworded
to allow it.

**Still open:** may shipped Media ask the cast app for its screen id and store it?
The approval so far (goal log `youtube-playback-11`) covers this trial. Without
it, a cast can still be read through route B, but the controls tried here are not
available.

## What stage 2 needs

- **One long-lived worker.** A Lounge session is a long poll. AGENTS.md rules out
  repeated shell or process launches for polling, so: one opt-in, explicitly
  started worker (the Spotify queue provider is the existing pattern) that holds
  the connection, writes a snapshot Rainmeter reads and takes commands by request
  file. It must rejoin after `loungeScreenDisconnected` with backoff, merge
  partial events, advance the position itself between events and keep the latest
  id list.
- **One connection for events and commands.** In the trial, a command from a
  second script left the watcher without events (cause is a guess), so the worker
  sends commands on the session it listens on. That this fixes it is untested.
- **A moving queue.** A new list settles over a few seconds, and one reading had
  only the current video: treat a very short list as not yet known, not as an
  empty queue.
- **Choosing the route.** The TV's own app and a cast are different screens. The
  worker has to notice which one is live; local Cast status can say whether a
  cast is running. A cast's screen id may have to be asked again each time.
- **Titles.** Lounge events have none: look each new id up on YouTube's public
  oEmbed, cache it, and show an honest placeholder when there is no answer. Up
  next needs only the entries shown. Local Cast status already has the current
  title.
- **Credentials.** Screen ids and tokens can control the screen. Keep them
  encrypted for the Windows account (the trial uses DPAPI), outside the skin
  folder and the repo, never in logs or snapshots, with a Forget action. None of
  them is ever distributed.
- **Privacy.** Video ids and titles show what was watched; keep caches local and
  deletable.
- **Honest states.** The API is undocumented and can change without notice: show
  not paired, TV off, disconnected and up next unavailable, never a guess.
- **Independent code.** [pyytlounge](https://github.com/FabioGNR/pyytlounge) is
  GPL-3.0. The trial was written from protocol facts without copying it, and the
  shipped version must be too. The trial README lists the sources and licenses.
- **Dependencies.** When it ships, record it in Media's module document and
  `docs/DEPENDENCIES.md`. The trial adds nothing to the suite.
