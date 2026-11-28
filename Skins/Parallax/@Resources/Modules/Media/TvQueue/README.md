# Optional TV queue (YouTube on the TV)

Goal `youtube-playback`, stage 2. Media's drawer reads the snapshot (`QueueReader.lua`). Loading Media's player resumes a worker you started earlier and did not stop. The Connections row is prepared but not wired: one static check still rejects its Pair button (`docs/handoffs/tv-queue-launch-surfaces.md`), so for now pair and control the worker from Windows PowerShell (below). Nothing touches the network until a TV is paired or the worker is started.

Media's queue drawer is to show the up next of YouTube playing in the **TV's own
app**, Mixes included. The TV is reached through YouTube's unofficial Lounge
remote-control API, paired by the TV's **Link with TV code**. The API is
undocumented and can change without notice; everything read is parsed
defensively and shown as an honest state when it is missing. A Chrome cast is
a different screen and gives no up next (see
[the trial write-up](../../../../../../docs/handoffs/youtube-tv-link.md)).

Written for Parallax from protocol facts recorded in that write-up. No code from
GPL projects (pyytlounge) and none of the trial code was shipped as is.

## Files

| File | What it does |
|---|---|
| `TvLounge.psm1` | Protocol: stream framing, session ids, request shapes, merging partial events into one player picture, up next from the id list, HTTP and the long poll. Import touches nothing. |
| `TvStore.psm1` | Disk: the private data folder, the DPAPI-sealed pairing, the snapshot, the request file, control files and the opt-in diagnostics log. Import touches nothing. |
| `TvProvider.ps1` | The opt-in worker and its commands (below). One long-lived process holds one remote session for both the TV's events and the commands sent to it. |
| `tests/` | Offline tests and a stand-in server on 127.0.0.1. Never packaged. |

Runtime: Windows PowerShell 5.1 and the .NET Framework that comes with Windows.
No downloads, plugins or helpers.

## Data

Everything is in `%LOCALAPPDATA%\Parallax\Media\YouTube`, a folder only the
current Windows user can open (protected DACL, owner-only, no links along the
path, never inside a skin folder):

- `pairing.dpapi`: the TV's name, screen id and token, sealed together with
  DPAPI for this Windows account. The screen id and token can control the TV.
  They are never written anywhere else, logged or put in a snapshot.
- `tv.snapshot`: what Media's reader shows (format below). Titles only, no ids.
- `tv.request`: one pending request from a control process to the worker.
- `enabled.intent`, `stop.request`, `launch.id`: worker lifecycle.
- `events.log` (and `events.old.log`): only with diagnostics switched on. Event
  and field names, state numbers, list lengths and HTTP statuses; no ids,
  titles, tokens or addresses.

## Up next

The TV's `nowPlaying` event carries `mdxExpandedReceiverVideoIdList`, a list of
video ids including the current one; up next is what follows the current video
in it, at most 20 rows. The latest list always wins: a Mix's list grows (25 or 50,
then about 100) and its next entry can change while it settles. A list of only the
current video (seen once live) or one without the current video is **not known
yet**, never an empty queue. The last listed video has nothing listed after it.

Events are partial: `onStateChange` has no video id, some `nowPlaying` events
carry only a list id, and the duration is 0 while loading. Each event changes only
what it carries. Player states seen live: 3 loading, 1 playing, 2 paused, 0 the
end of a video (not buffering), -1 around starts and reconnects.

## Snapshot `PARALLAX_TV_V1`

ASCII lines, `key=value`, in this order: `state`, `observed`, `valid_until`,
`retry_at`, `play`, `position_ms`, `position_at_ms`, `duration_ms`, `upnext`,
`list`, `total`, `count`, `notice`, `current_title`, then `title1`..`titleN`
(N = count, at most 20).

- `state`: `not_paired`, `connecting`, `ready`, `no_screen` (the TV's YouTube app
  is not in the session: off or closed), `offline`, `pair_again`, `error`,
  `stopped`. Only `ready` carries anything about what plays.
- `observed`: unix seconds when the rows were read; a row is named by its number
  and this time. `valid_until`: the worker rewrites the snapshot at least this
  often; later than this the worker is gone.
- `play`: `playing`, `paused`, `loading`, `ended`, `idle`, `cued`, `ad`,
  `unknown`. The position is `position_ms` at `position_at_ms` (unix ms);
  a reader advances it itself while playing.
- `upnext`: `known` (rows follow), `unknown` (not known yet), `end` (nothing listed
  after the current video), `none` (nothing loaded). `list`: `list` when the TV names the list it plays from, else
  `none`. It never says Mix or playlist: the list id does not tell them apart (a Mix in the live gate had an id the `RD` prefix rule reads as a playlist). `total`: entries after the current one.
- `notice`: outcome of the last request, shown once: `sent` (YouTube accepted it,
  which is not proof the TV obeyed), `failed`, `queue_changed`, `not_connected`.
- Titles are UTF-8 as hex. An empty title is not known (yet).

## Requests

`tv.request` holds `PARALLAX_TV_REQUEST_V1|<kind>|<row>|<observed>|<created>`:
`refresh`, `pause`, `play`, `next`, or `jump` with a row and the snapshot's
observed time. It is consumed once and dropped when older than 15 seconds. A
request is sent once and never resent.

## Worker

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\TvProvider.ps1 -Command Pair
```

- `Pair [-Code n] [-NoStart] [-Diagnostics]`: sends the code from the TV's
  **Link with TV code** to YouTube, seals the answer, and starts the worker.
- `Start [-Diagnostics]`, `Stop`: the user's switch. Stop leaves a barrier that
  `Resume` (Media's player loading) never lifts.
- `Resume`: starts the worker only when the user started it before, it was not
  stopped, and a TV is paired. Otherwise it reads nothing and creates nothing.
- `Forget`: stops the worker and removes the pairing and diagnostics.
- `Send -Action refresh|pause|play|next` or `-Action jump -Row n -Observed t`:
  hands one request to the running worker; no network of its own.
- `Status`: states and counts only.

The worker binds a session (renewing a refused token once, then asking to pair
again), asks what is playing (`getNowPlaying`, which changes nothing), and keeps
one long poll open, stepping every quarter second to take requests and notice
Stop. Commands go on that same session, once each. When the screen leaves
(`loungeScreenDisconnected`) it rejoins after at least 10 s; failures in a row
wait 5, 10, 20 ... up to 300 s. Titles come from public oEmbed, one lookup per
pass, only for the current video and the shown rows, remembered in memory only.
A worker started from Rainmeter exits with it (`ProviderOwner.psm1`); one started from a shell runs until Stop. It never
launches a process to poll.

A jump sends `setPlaylist` with the clicked video, its index in the TV's list,
and the list id when known, otherwise the id list itself. In the live gate (2026-11-27, one TV, a Mix) the TV obeyed and the list kept its order after the jump.

## In Media's drawer

`Queue\QueueReader.lua` reads `tv.snapshot` in Media.ini's drawer only
(`TvQueue=1` in `Common.inc`; Setup and the standalone Queue never do):

- **This PC wins.** While Media's shown state is playing, the drawer is as before
  (Spotify's queue). YouTube playing on this PC (a player name containing YouTube,
  which also covers a Chrome tab casting to the TV) shows one line, *YouTube up next
  is not available yet*.
- With nothing playing here and a ready, unexpired TV snapshot with something
  loaded, the rows are the TV's up next. The note says *On the TV* (or *TV 1-5 of
  N* while scrolling); untitled rows say *Title unavailable*. A list not known yet,
  and the last listed video, are one line each. Any other TV state leaves the drawer
  as it was.
- No Mix or playlist label: the list id does not tell them apart.
- No Playlists tab for YouTube (until the playlists stage).
- A row click writes `tv.request` (`jump`, the row's place and the snapshot's
  observed time); the row says *Starting* until new rows or a notice arrive. The
  Refresh icon writes `refresh`. The worker sends the command; the reader never
  launches anything.

## Tests

From this folder, with Windows PowerShell 5.1 as a normal user:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-TvCore.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-TvWorker.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-TvLua.ps1      # drawer, Connections TV controller, resume; needs an installed Rainmeter, runs its own isolated instance
```

All data is made up; HTTP goes only to a stand-in on 127.0.0.1. The tests do not
show that the real API behaves the same: the live gate script is
`tools/trials/youtube/tv-queue/Gate-TvQueue.ps1`.
