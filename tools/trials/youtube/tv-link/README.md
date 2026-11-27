# TV link and speaker trial

Throwaway trial scripts: what does a TV paired with **Link with TV code**
(YouTube's unofficial Lounge API) and a Google Cast speaker or display report,
and what does it obey? Nothing here ships and no skin uses it.

**Status:** the TV-code pairing, the watcher and the speaker probe have had first
live runs (goal log `youtube-playback`: a TV's own app reports through the pairing;
a Chrome cast disconnects it but is readable over local Cast). The cast-session
pairing (`Pair-Cast.ps1`, `-Cast`) has **not** run against a device or YouTube.

## Dependencies

Windows PowerShell 5.1 and the .NET Framework that comes with Windows. No
installs, downloads or plugins. The TV scripts need internet access to
`www.youtube.com`; the speaker probe needs to be on the speaker's network.

## Where data goes

Everything is under `%LOCALAPPDATA%\Parallax\Trials\YouTube\`, never in the repo:

- `pairing.json`: TV name, and the screen id and token encrypted for your
  Windows account.
- `cast-pairing.json`: the same for a cast session, named by the device's
  address.
- `logs\*.jsonl`: one line per event. Tokens, session and device ids, account
  fields and tracking values are replaced with `[redacted]`. Video and playlist
  ids, device names and (with `-Titles`) video titles are kept, so the logs show
  what you watched. Redaction goes by field name, so look through a log before
  sharing it: an unknown field could carry something private.

## Run order

Open **Windows PowerShell** in this folder, and once per window:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
```

### 0. Optional self-check (nothing leaves this PC)

```powershell
.\Test-Offline.ps1
```

### 1. Pair (once)

On the TV: YouTube app > Settings > **Link with TV code**. Then:

```powershell
.\Pair-Tv.ps1
```

Type the code when asked. Watch for `Paired with '<your TV>'`. The TV may show
a "device connected" notice, now and each time a script connects.

### 2. M1: what the TV reports

Watch the TV's own app first. Start the watcher, then on the TV remote: play a
video, pause, resume, seek, skip to another video.

```powershell
.\Watch-Tv.ps1 -Label tv-app -Titles
```

Ctrl+C stops it and prints every event name with its field names. Then the
cast: cast a YouTube tab from Chrome to the TV and do the same.

```powershell
.\Watch-Tv.ps1 -Label cast -Titles
```

Note for each: does `nowPlaying` or `onStateChange` appear, with the right
`videoId`, `state`, `currentTime` and `duration`? Do pause and seek on the TV
remote show up, and how late? Is anything reported while a cast was started
before the watcher? `-Titles` asks `www.youtube.com` for each video's title
(public oEmbed; sends only the video id); leave it off to skip that.

### 3. M2: up next

Keep a watcher running and play, one after another: a **playlist**, a **Mix**,
a **single video** with autoplay on, and the same with autoplay off. Then add a
video to the queue from your phone.

```powershell
.\Watch-Tv.ps1 -Label upnext
```

Look for `autoplayUpNext`, `listId` and `currentIndex` in `nowPlaying`, and any
event listing several video ids (for example `playlistModified` or
`nowPlayingPlaylist`; these names are guesses).

### 4. M2: commands (each changes what the TV does)

Leave a watcher running in one window. In a second window (repeat the
`Set-ExecutionPolicy` line), run one at a time, only when you are ready:

```powershell
.\Send-TvCommand.ps1 pause
.\Send-TvCommand.ps1 play
.\Send-TvCommand.ps1 next
.\Send-TvCommand.ps1 start-playlist -Playlist "<playlist address or id>"
```

If the playlist does not start, add the first video's 11-character id:
`-VideoId <id>`. Try `start-playlist` while a video plays and again with the TV
app idle. For each, note: did the TV obey, how fast, and did anything change
when the script disconnected a moment later? `HTTP 200` only means YouTube
accepted the request. Nothing is retried.

### 5. M3: speaker or display (read-only)

Start YouTube on the speaker or display (cast or by voice), then:

```powershell
.\Probe-Speaker.ps1 -Discover
.\Probe-Speaker.ps1 -Name "<name from the list>"
```

If discovery finds nothing, use the address from the Google Home app:
`.\Probe-Speaker.ps1 -Address <ip>`. Run it while playing, paused and idle.
Look for the app's `displayName`/`statusText`, and under `Media status`
`playerState`, `currentTime`, `media.contentId`, `media.metadata.title`.

The probe sends only Cast `CONNECT`, `GET_STATUS` and the heartbeat `PONG`. The
connection is encrypted but the device's certificate is not checked.

### 6. A cast: read up next through the cast app

Start a YouTube cast from Chrome to the TV or display, then (with its address
from `Probe-Speaker.ps1 -Discover` or the Google Home app):

```powershell
.\Pair-Cast.ps1 -Address <ip>
.\Watch-Tv.ps1 -Cast -Label cast-session -Titles
```

`Pair-Cast.ps1` connects to the YouTube app that is already running, sends
`getMdxSessionStatus`, takes the `screenId` from the answer and asks
`www.youtube.com` for a token for it. It never launches an app, plays, pauses or
changes volume; if YouTube is not running it says so and stops. It prints no id
or token, only whether this screen is the same one as the TV-code pairing.

Watch for:

- `(no TV screen is in this session)`: the screen id did not lead to the cast.
- `up next: current index N (from 0) of M` and the next three ids with titles:
  compare them with what the TV or Chrome shows as up next. It is printed when
  the screen sends a list of ids (`mdxExpandedReceiverVideoIdList`) and the list,
  or the place in it, changes. The TV's own app prints it too.
- Whether the cast keeps playing normally when the watcher connects and stops.

Then, each only when you are ready, with the watcher running (each **changes the
cast**):

```powershell
.\Send-TvCommand.ps1 pause -Cast
.\Send-TvCommand.ps1 play -Cast
.\Send-TvCommand.ps1 next -Cast
.\Send-TvCommand.ps1 start-playlist -Playlist "<playlist address or id>" -Cast
```

Also stop the cast, start another, and run `Watch-Tv.ps1 -Cast` without pairing
again: this shows whether the screen id outlives a cast session. If no screen
answers, run `Pair-Cast.ps1` again.

### 7. Afterwards

```powershell
.\Pair-Tv.ps1 -Forget
```

deletes both stored pairings (`.\Pair-Cast.ps1 -Forget` deletes only the cast
one). On the TV, **Unlink all devices** removes the link
there (it unlinks every linked device). Delete the `logs` folder when the
write-up is done.

## What is checked, and what is not

`Test-Offline.ps1` covers, with made-up data: that the scripts parse, Lounge
framing split at every position, redaction, both encrypted pairing files, finding
up next in an id list, request building, mDNS and Cast protobuf parsing, and,
against stand-in servers on 127.0.0.1, connect, streaming, command and
disconnect, the Cast TLS exchange, and asking for the screen id (including that
nothing further is sent when YouTube is not running).

Unverified until run for real:

- YouTube documents none of the Lounge API and can change it at any time. Any
  endpoint, parameter or event not seen in a live run is a guess.
- Token refresh and the disconnect request.
- The whole cast-session pairing: whether the app answers `getMdxSessionStatus`,
  whether its screen id gets a token, what that session reports and obeys, and
  how long the id stays valid.
- That a bad or cut-off stream recovers, and that Ctrl+C during a quiet wait
  disconnects cleanly.
- Whether events carry a title (the sources read suggest they do not).
- mDNS on this network (Windows Firewall may block the replies), and any real
  Cast device. A speaker group or a YouTube app that offers no media namespace
  would report only the receiver status.

The screen id is a credential: it can be used to control that screen. Asking the
cast app for it was approved for this trial (goal log `youtube-playback-11`).
The speaker probe itself never asks for it.

## Sources

The code here is original. These were read for protocol facts only (endpoint,
parameter, field and message names); no code was copied.

| Source | License | Used for |
|---|---|---|
| [pyytlounge](https://github.com/FabioGNR/pyytlounge) (`wrapper.py`, `events.py`, `models.py`) | GPL-3.0 | Pairing, bind, long poll, framing, commands, event fields, state numbers |
| [casttube](https://github.com/ur1katz/casttube) | MIT | Token request, bind, `setPlaylist` fields |
| [yt-cast-receiver](https://github.com/patrickkfkan/yt-cast-receiver) (`Message.ts`, `Playlist.ts`) | MIT per its README; GitHub detects no license file | What a screen sends and reads |
| [pychromecast](https://github.com/home-assistant-libs/pychromecast) (`controllers/youtube.py`) | MIT | `getMdxSessionStatus`, `mdxSessionStatus`, where `screenId` sits |
| [node-castv2](https://github.com/thibauts/node-castv2) README | MIT | Cast framing, `CastMessage` fields |
| [Cast media messages](https://developers.google.com/cast/docs/media/messages) | Google developer documentation | `GET_STATUS`, media status |
| RFC 6762 / 6763 | IETF | mDNS query and records |

pyytlounge is GPL-3.0: anything built later from this trial must likewise be
written independently of its code.
