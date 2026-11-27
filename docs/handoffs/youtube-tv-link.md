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
