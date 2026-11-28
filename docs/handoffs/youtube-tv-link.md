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
  of video ids (50 to 150 seen) containing the current one. There was no
  `currentIndex`; the place is found by looking the current video id up.
- The entry after the current one was the video that played next in both
  automatic changes in the logs, and it matched the TV's own up next the one time
  the user compared them.
- The list is extended in the first seconds after a video starts, and the entry
  after the current one can differ between the first, shorter list and a later
  one. Take the latest list.
- `autoplayUpNext` arrived with no data every time.
- Ids only: titles need the lookup.
- The queue seen was, the user thinks, not one of his own mixes or playlists.

### B and C. A Chrome cast

- **No up next was found.** Local Cast status has only the current index. The
  cast-session pairing sent no id list, on connect or after a track change.
- A `getPlaylist` request sent on connect (tried from a scratch copy only; it is
  not in the committed scripts) answered HTTP 200 and brought nothing.
- `autoplayUpNext` was empty here too.
- The user saw no up-next list on the TV during the cast. The Chrome page shows
  one, but it is not what the TV plays from, so reading that page would show a
  wrong queue for a cast. What the TV picked were songs he knows, following on
  sensibly.

## Observed: commands

Sent over the **cast-session pairing** only, each when the user approved. Effects
were checked with local Cast status, not by the HTTP answer.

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
- **No command was sent to the TV's own app** through the TV-code pairing.

## Not verified

- **Mixes, which matter most:** the user listens to them more than anything else
  and they must be covered (goal log `youtube-playback-20`). No Mix appears in
  any trial log. Untested: whether a Mix can be started on the TV or a cast, and
  what is reported while one plays (id list, current index, up next).
- Speaker or display: **skipped by the user's decision**; speakers are untested.
  Discovery found only the TV.
- Any command to the TV's own app (route A).
- Starting a playlist without a video id; private playlists; shuffle and loop;
  playlist order past three videos; queue edits from a phone.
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
| A. TV-code pairing, TV's own app | Yes (titles by lookup) | Yes, from the id list | Not tried | **Go** for now playing and up next. Controls need a live check first. |
| A during a Chrome cast | No | No | No | **No-go.** |
| B. Local Cast read | Yes, with title | No | Not tried | **Go** for a cast's now playing: read-only, no credentials. |
| C. Cast-session pairing | Yes (titles by lookup) | No | Yes | **Go** for controls and starting a playlist, subject to decision 2 below. **No-go** for up next. |
| Speaker or display | - | - | - | **No result.** Leave out of stage 2. |

**Overall: go for stage 2**, with one limit: Queue can show a real up next only
for the TV's own app. For a Chrome cast it has to say up next is unavailable.
The goal's primary endpoint names a cast from Chrome, so its wording needs to
allow for that.

**The go does not cover Mixes.** Every "yes" above comes from other queues. Test
a Mix on routes A and C before stage 2 relies on it: starting one (with the Mix
address and a video id) and watching what is reported as it plays.

Needs the user before stage 2 ships anything:

1. Accept "unavailable" for up next during a Chrome cast.
2. Allow shipped Media to ask the cast app for its screen id and store it. The
   approval so far (goal log `youtube-playback-11`) covers this trial.

## What stage 2 needs

- **One long-lived worker.** A Lounge session is a long poll. AGENTS.md rules out
  repeated shell or process launches for polling, so: one opt-in, explicitly
  started worker (the Spotify queue provider is the existing pattern) that holds
  the connection, writes a snapshot Rainmeter reads and takes commands by request
  file. It must rejoin after `loungeScreenDisconnected` with backoff, merge
  partial events, advance the position itself between events and keep the latest
  id list.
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
