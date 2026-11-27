# YouTube Up next: trial write-up (draft)

Goal `youtube-playback`, stage 1, lane `upnext-trial`. Draft of 2026-11-27.

**Go/no-go: open.** The trial extension is built but has not been loaded in
Chrome or run against YouTube. Nothing below about YouTube's page is verified.

Trial code and steps: [tools/trials/youtube/upnext](../../tools/trials/youtube/upnext/README.md).

## What the trial reads

| Need | First source | Fallback or cross-check |
| --- | --- | --- |
| Playlist, Mix, queue | `ytd-playlist-panel-renderer` items, in displayed order | Player's Next button and `getPlaylist()` order; a disagreement is shown |
| Single video, end of a list | Player's Next button link and tooltip | `playerOverlays` autoplay entry in the page data, only if it names the playing video |
| Autoplay on or off | `.ytp-autonav-toggle-button` `aria-checked` | none |
| Page changes | `yt-navigate-start` / `yt-navigate-finish`, re-reading the DOM on demand | a highlighted item that is not the playing video reads `unavailable` |

All names are from memory. Not covered: Shorts, YouTube Music, `m.youtube.com`,
embedded players, the TV's own app (the TV lane's question).

## Results

| Case | Result |
| --- | --- |
| M1: playlist | not tried |
| M1: Mix | not tried |
| M1: single video, autoplay on and off | not tried |
| M2: add to queue, remove, reorder | not tried |
| M2: miniplayer | not tried |
| M2: shuffle and loop | not tried |
| M2: list changes in a background tab | not tried |
| M2: casting tab | not tried |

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

## Open questions for the live run

- Do the selectors match, and if not, what does the report's `census` and
  `childTags` show instead?
- Does the panel follow shuffle, queue edits and loop, and does it agree with
  what actually plays?
- Does a background tab update its list, or only once it is in front? This
  decides whether any delivery route can stay current.
- While casting, does the page still hold a correct list?
- Is the page-script probe needed, or is the DOM enough? Drop it if it is.

## Decision

Open. A go needs M1 reading correctly for a playlist, a Mix and a single video,
`unavailable` rather than a wrong list where it fails, and an acceptable answer
for the background-tab case.
