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
