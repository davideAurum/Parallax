# Plan: live video on Media's cover (2026-11-27)

Evidence: [video-cover trial](video-cover.md). The user approved building
**stage 1** ([built](#stage-1-built-2026-11-27)); later stages are not started.

## What the user would get

With **Video cover** turned on and a YouTube video in Chrome's picture-in-picture
(PiP) window, Media's cover shows the video, whole, inside its rounded square.
Close PiP, or minimize it (which sends the video
back to its tab), and the thumbnail returns. Opening PiP stays a manual step, and the PiP
window stays on screen (it can be dragged almost off it).

## Decisions proposed

| Question | Proposal | Other choice |
| --- | --- | --- |
| What draws it | A Windows PowerShell 5.1 worker that compiles the trial's C# at start (`Add-Type`). No shipped binary and no install, like Media's other helpers. | A Rainmeter plugin: draws on the skin's own window, so no following or ordering. Needs Visual Studio Build Tools and two new DLLs to maintain. |
| Default | Off. | On. |
| Which videos | Only while Media's current player is YouTube. A PiP of something else is not mirrored. | Any PiP window. |
| Layout | Two columns only. The one-column cover is 36 px, too small for video. | Both. |
| Timing | Now. The user said on 2026-11-27 they did not intend a feature freeze (the note in `UNRELEASED.md` and the roadmap dates from 2026-10-28). | After the beta. |

Cost to expect: the helper's window code used under 1% of one core. A PowerShell
host would add memory (a guess: 60 to 100 MB, against 26 MB measured for the
trial's program). Drawing the video raised `dwm.exe` by roughly 5 to 10% of one
core with a full browser window; PiP's own cost was not isolated.

## Stages

Each ends with a check; stop if it fails.

1. **Worker.** `Modules/Media/VideoCover/`: provider script from
   `VideoCoverHelper.cs`, one instance per Media config, exits with Rainmeter
   (`ProviderOwner.psm1`) or when the skin window goes. Check: it starts and
   leaves nothing running after Rainmeter quits; measure its memory and load. If
   memory is unacceptable, return to the plugin choice.
2. **Media tells it where.** Media writes the cover's position, size, corner
   radius, colors and "may show" to a state file on load and when they change.
   "May show" covers the player being YouTube, the Idle pause and the layout.
   Check: geometry tests at both scales and every drawer arrangement.
3. **Setting and lifecycle.** `MediaVideoCover=0` in `User/Media.inc`, a Media
   settings row, start on load only when on, stop when turned off. Check: off
   means no process and no change; upgrades keep the value.
4. **Behaviour pass**, by hand with the user: looks, dragging, clicking the skin,
   windows crossing it, closing PiP, browser minimized, skin hidden or faded,
   two monitors with different scaling, sleep and wake, and the laptop's discrete
   GPU on battery.
5. **Ship.** Docs, the Dependencies section (Chrome or Edge with PiP), packaging
   manifest, `UNRELEASED.md`.

## Stage 1 built (2026-11-27)

`Modules/Media/VideoCover/`: `VideoCoverProvider.ps1` (`Run`, `Stop`) compiles
`VideoCoverWindow.cs.txt` at start. Nothing in Media starts it, and the files are
not in the packaging allowlist, so no release or developer copy contains them yet.
The cover's place is still passed by hand.

`tests/Test-VideoCoverProvider.ps1` (10 checks, 0 failures, no visible window)
covers: giving up with no skin window, one worker per config, Stop, leaving when
the owning process or the skin window goes, and not starting for a gone owner.
The owner and the skin were stand-ins; quitting a real Rainmeter is untested.

| Idle worker | Measured |
| --- | --- |
| CPU | 0.16% of one core over 10 s (0.47% before the tick was slowed to 1 s while nothing shows) |
| Memory | 87 MB working set, 72 MB private |
| Running Source and Queue helpers, for comparison | 50 and 53 MB working set, 71 and 83 MB private |

Memory is in line with Media's other helpers, so the script host stays. Not yet
run with a picture showing; `Stop` sent before the worker has started up is lost,
which stage 3's start/stop handling has to cover.

### With picture-in-picture, 60 s over the developer copy

The worker held Rainmeter's real owner lease; a script watched it from outside.

| Case | Result |
| --- | --- |
| Appeared | 1.1 s into the watch, with PiP already open. |
| Window order and place | Never behind the panel or off its 4 px offset (114 looks). |
| Stop | Ended it; exit 0, nothing left running. |
| Load while showing | 0.53% of one core; 91 MB working set, 74 MB private. |
| Picture changing | **Only 10 of 113 looks**, against 53 of 53 for the trial helper. Whether the video was paused or still is not known. |

The panel was not dragged and PiP was not closed.

Follow-up the same evening, read-only: the user said the video was playing. The
PiP window itself (786x442, in front) then changed in **0 of 57** looks over
30 s, while Windows reported Chrome as Playing a video about 1 h 56 min long.
So the source was not moving at that later time, which points to a still or
rarely changing picture rather than a fault in the worker. This is not proof for
the earlier minute: the PiP window was not measured alongside the cover.

**Explanation of the low reading:** the user then confirmed the PiP picture was
visibly moving, and that it was a feature film on YouTube. Read from the window
(`PrintWindow`) it was entirely black, and neither that nor the screen read
changed in 20 s: what copy protection (DRM) looks like to a program (inferred,
not confirmed from Chrome). An earlier version of this note went on to expect a
black cover. **That was wrong:** in a later run with a purchased film the user
saw the movie on the cover ([below](#with-a-purchased-film-60-s)). So the low
reading measured what a program can read, not what was on screen. Readings of a
protected video therefore cannot verify the cover; only looking can. The user
believes the earlier film, a free one, showed on the cover too, and that only
the program reading was black. That fits every measurement; nobody watched the
cover for it at the time.

### With an ordinary video, both windows measured

| Case | Result |
| --- | --- |
| Cover while PiP was open | **Changed in 93 of 93 looks**, as did the PiP window in the same samples. |
| Window order and place | Never behind the panel or off its place (94 looks). |
| PiP **minimized** by the user (54 s in; first recorded as closed) | The video left the cover. The user then saw that minimize **sends the video back to the Chrome tab**: it ends PiP (Chrome keeps a hidden, empty-handed window). Showing the thumbnail again is then expected. To get the window out of the way and keep the video on the cover, drag it almost off screen instead. |
| Load while showing | 0.24% of one core; 91 MB working set, 74 MB private. |

So the earlier low reading came from how that film reads to a program, not
from the worker. Still
untested: dragging the panel, quitting a real Rainmeter, and how it looks to
the user.

## Stage 2 built (2026-11-27)

With `MediaVideoCover=1` (default `0` in `Media.ini`; no setting yet), Media
loads `VideoCoverWriter.lua`, which writes `VideoCover/VideoCoverState.inc` only
when something changes: `show|x|y|size|radius|fill`, read from where
`MeterCoverPlaceholder` was actually drawn. `show` is 0 under the Idle pause, in
one column, and unless the player is YouTube with a title. The worker now reads
that file (once a second, only after it changes) in place of the hand-given
numbers, and redraws when the place or color changes. The developer copy ignores
the file when comparing.

Checked: worker tests 24 of 24 (parsing and rejection of bad values, the shipped
state covering nothing, lifecycle); `test_skin_contract.py` 39 of 39, with one
new test for the gate; `test_idle_freeze_contract.py`; static validation (0
errors, 0 warnings); `Test-ParallaxVariants`. `Test-DevMode` fails at "no
hard-coded release config name is left in the copy" (4 found) both here and on
untouched `main`, so its later assertions did not run.

**Not verified:** `VideoCoverWriter.lua` inside Rainmeter (nothing here runs Lua
outside it), so the numbers it writes, the fill color's format and a scaled
display are untested.

### With a purchased film, 60 s

The user's own purchase, playing in PiP. The worker was given the place through a
temporary state file.

| Case | Result |
| --- | --- |
| Worker | Appeared after 1.2 s; never behind the panel or off its place; stopped cleanly. 0.29% of one core, 91 MB. |
| Read by a program | Nearly all black: at most 162 sampled points of the PiP window were not. |
| Changes | PiP window and cover each changed in the same 7 of 105 looks (a few seconds, probably text or controls over the picture). |
| What the user saw on the cover | **The movie.** Windows displays it in the thumbnail although programs read it as black. |

### Stage 2 inside Rainmeter, developer copy

The copy was synced with `MediaVideoCover=1` added to its `User/Media.inc`.
Media wrote `1|4|4|168|10|25,25,25,255` by itself, the same place measured by hand
earlier. A 5-minute worker run read that file:

| Case | Result |
| --- | --- |
| PiP opened (4 min 26 s in) | The video appeared at Media's place. |
| Spectrum drawer closed and reopened (panel 391, 186, 391 px high) | Stayed on the cover. |
| Panel dragged for about 6 s | Back on the cover once it stopped. While moving, 9 of 68 samples read off the cover (the worker looks 10 times a second, and the two windows were read one after the other). |
| Window order | Never behind the panel. |
| Stop | Exit 0. |

The user has not said how the drag looked. A change that moves the cover within
the panel (spectrum above, one column) and a scaled display are untested. After
this run the zoom choice was synced, and Media wrote the seven-field state with
zoom 0.

## User feedback after stage 2 (2026-11-27): stage 3 on hold

The user is not sure this is the right way to build it, though it does what was
asked and may be worth keeping as a first level. Seen by the user: it reads as a
copy of the PiP window laid over the cover; dragging Media leaves the video
trailing behind, which looks bad, gives away the second window and suggests an
inefficient mechanism. The functionality they had in mind is still to be
clarified.

## Direction chosen: a Rainmeter plugin (2026-11-27)

Asked what they had in mind, the user chose **truly part of Media**. That means a
plugin that draws the PiP thumbnail on Media's own window, replacing the worker,
the state file and the following. PiP is still required. Not started.

1. **Tools.** The user installs Visual Studio Build Tools (C++ workload):
   `winget` id `Microsoft.VisualStudio.BuildTools`. The official Rainmeter plugin
   SDK's header and library are also needed. Neither is installed or downloaded.
2. **Prove it first**, in an isolated Rainmeter: a thumbnail registered from
   inside Rainmeter on a skin window shows, survives repaints, and moves with a
   drag. Only the trial's own layered window has been tried. Stop if it fails.
3. **Media.** A measure in `VideoCover1.inc` passes the cover meter's place, the
   YouTube gate, the zoom choice and the Idle pause to the plugin.
4. **Behaviour and shipping**, as stages 4 and 5 above, plus 32- and 64-bit DLLs
   in `packaging/Plugins` and the user's approval to bundle them (`AGENTS.md`).

### Steps 1 and 2 done: it works from inside Rainmeter

The user installed Visual Studio Build Tools 2026 (18.12.1, MSVC 14.52, Windows
SDK 10.0.26100). The SDK files were **not** needed: the plugin looks its three
Rainmeter functions up in the running `Rainmeter.dll`. Trial code:
`tools/trials/video-cover/plugin/` (`Build.ps1`, x64, builds cleanly at `/W4`).

`Test-Plugin.ps1`, in a separate Rainmeter 4.5.28 with its own settings folder
(the installed one was left running and untouched), with an animated stand-in
window:

| Check | Result |
| --- | --- |
| Draws on the skin's own window, across repaints | Pass (changed 8 of 8 looks). |
| Moves with the window | Pass: already there 50 ms after a programmatic move. |
| Keeps updating at the new place | Pass (8 of 8). |
| Source window closes | Picture removed. |
| Rainmeter afterwards | Still running. |

Not covered: a drag by hand, Chrome's PiP window, transparency, a scaled
display, refresh and unload, 32-bit.

### Step 3 done: wired into Media (off by default)

`VideoCover1.inc` (loaded when `MediaVideoCover=1`) has the plugin measure, which
reads the cover meter's own place and size, the player name, the zoom choice, the
two-column layout and the Idle pause, and a backing meter shown while a video is
drawn so the thumbnail cannot show around it. A zoomed picture is inset about
3 px to stay inside the rounded corners. **The stage 1 and 2 worker, state file
and writer are removed**; the sections above about them are history.

Checked: plugin test 6 of 6 in a separate Rainmeter (now also: nothing drawn for
another player), `test_skin_contract.py` 40 of 40, idle contract, repaint rule,
variants, static validation. With the user's approval the 64-bit DLL was copied
to their Rainmeter `Plugins` folder and the developer copy synced: Rainmeter kept
running and loaded the plugin. To remove it, delete
`ParallaxVideoCover.dll` there after unloading the developer copy's Media.

**Not yet seen:** the video in the real Media skin.

**To decide:** the Idle pause ends the video, because watching involves no input.
It follows the earlier decision that playback does not hold off Idle pause.

Known limits to expect: the thumbnail is drawn over the skin's content, so the
plugin cannot round its corners (zoomed pictures may need to be inset), and the
skin's transparency and fading have to be matched by hand.

## Without picture-in-picture: finding the video (2026-11-27)

The user asked to drop the PiP step. Taking YouTube's video data directly was
ruled out (downloading is against YouTube's terms; an embedded player is a second
playback needing at least 200x200 px; copying frames from an extension is heavy).
That leaves mirroring the Chrome window cropped to the video.

`tools/trials/video-cover/Find-VideoRect.ps1` (user approved; read-only):
Windows UI Automation **does give the video's rectangle.** In a 956x1039 Chrome
window the `html5-main-video` element read as 925x520 (16:9) inside it, found on
the second walk (749 elements, 0.8 s, after the first walk switched Chrome's
accessibility on). Reading the remembered element again took 0.2 ms. One reading
only: following scroll, resize, theater, fullscreen and tab switches is untried,
as are the cost to Chrome of accessibility, Edge and other window sizes.

## Lighter option asked for: animated preview and click to open (2026-11-27)

Investigated, not built. The user asked for a much lighter cover that plays a
small GIF-like preview and, when clicked, brings up the video where it plays.

**Preview.** Real moving previews need signed links found only in YouTube's pages.
Still frames from three points in a video are served at fixed, undocumented
addresses on the thumbnail host (checked by `HEAD` request, nothing downloaded,
two well-known videos): `i.ytimg.com/vi/<id>/mq1.jpg` .. `mq3.jpg` (320x180;
`mq1` seen for both), `maxres1..3` (1280x720, missing on one old video), `1..3`
and `hq1..3` (4:3). Cycling three of them is a slideshow, not motion. The id is in
the player plugin's `CoverWebAddress`. Built-in measures can fetch and cycle them
(`WebParser` download, image meter): no plugin, capture or PiP, about 25 KB per
video, and unaffected by minimizing, other tabs, protection or casting.

**Click.** The player plugin has no command to raise the browser. A one-shot
script (or our plugin) started by the click could bring the YouTube window
forward; if YouTube is not the front tab, selecting the tab through UI Automation
is possible in principle and untried.

## Three-frame preview built (2026-11-27)

The user asked to see it. `MediaCoverPreview=1` (default 0, no setting yet) loads
`VideoPreview/VideoPreview1.inc` and `VideoPreview.lua`: the id from the player
plugin's cover address, `mq1`..`mq3.jpg` fetched once per video with `WebParser`,
cycled once a second over the cover while a YouTube video plays; paused, the
normal cover. No click action yet.

Checked: `test_skin_contract.py` 41 of 41, idle contract, static validation,
variants, repaint rule. In the developer copy (live video switched off there):
the three frames downloaded and the cover area cycled through 3 distinct
pictures. Untried: pause, a change of video, a video without frames, one column.

**Fade added** at the user's request: each frame holds 1 s and the next comes in
over 0.4 s (two image meters; the script runs every tick and redraws only while
fading). It needs the fast tick, so with Title animation off the picture just
changes. In the developer copy 27 distinct pictures were seen in 6 s of looks, in
bursts about a second apart. Load not measured. The user then asked for it to be
faster: now 0.6 s per frame with a 0.25 s fade (not yet seen).

### Moving previews

The user expects these hold what they really want. Two kinds exist, both only
behind **signed** addresses found in YouTube's own page data (the unsigned form
returns 404, checked): an animated WebP of a few seconds (`an_webp`, listed for
some videos in recommendation lists), and **storyboards**, sprite sheets of stills
every few seconds through the whole video (the seek-bar previews). Reading them
needs something inside the browser, such as an extension passing on data the page
already has; fetching YouTube's pages ourselves is automated access its terms do
not allow. Storyboards could show the part now playing. Rainmeter is not known to
animate WebP; sprite sheets it can crop. Not tried.

### Storyboard trial extension

`tools/trials/video-cover/storyboard-extension/` (unpacked, `activeTab` and
`scripting` only; nothing installed yet): its popup reads the storyboard
description from the tab it is opened on and draws two cover-sized squares, one
following the playback position and one looping six pictures from there. It does
not talk to Rainmeter; it is only to judge whether the pictures are good enough.
`storyboard-test.js` checks the decoding on synthetic data. **Not run against a
real page yet.** Live streams are not handled. If it is wanted, a channel from
the browser to Media is the next problem, and any extension would also have to be
distributed.

First look by the user: the loop is much better than following the position, but
both are very choppy in the popup. The popup then got a choice of pace (0.25 to
2 s per picture) and a cross-fade, not yet judged. The choppiness comes from the
source (stills seconds of video apart); the cover cannot make it smoother.

## A music video with a looping picture, in the YouTube app (2026-11-27)

The user asked to look at what was playing (the title is not recorded): a 45 min
music mix over one animated picture, in the **YouTube web app** installed from
Chrome (its own window, no tabs).

- **Telling the kind apart:** the three preview frames, taken from across the
  video, were nearly identical (average difference 4.4 of 255, at most 0.3% of
  cells clearly different; two were the same). Real footage would differ widely.
  That is a cheap signal, seen on this one video only; a static talking head or
  slides could look the same. Rainmeter cannot compare pictures by itself.
- **Motion:** about 12% of the window moved often in 30 s (small effects).
- **Mirroring:** `Find-VideoRect.ps1` read the video's rectangle in the app window
  (1019x573). With an app window there is no tab to switch away to, which removes
  the largest objection to mirroring without PiP. Minimized would still freeze.
  Not yet built: the plugin cropping to that rectangle and following it.

## Built: live mirror of the YouTube app's video (2026-11-27)

The user asked for it. The plugin's source is now the picture-in-picture window
when open, otherwise the video inside the YouTube **web app** window (Chrome app
id `agimnkijcamfeangaknmldooml`; ordinary tabs are never used). `Follower.h`
reads the video element's rectangle through UI Automation on its own thread (2 s
call limit), every 0.2 s; the measure now updates every tick. Nothing is drawn
while the window is minimized or the video is more than half out of view.

| Check | Result |
| --- | --- |
| `Test-Plugin.ps1`, separate Rainmeter | 12 of 12: only the element is drawn and it moves; followed after moving and resizing; gone when minimized or closed; back after restore. |
| Real YouTube app, separate Rainmeter | Cropped exactly to the video, both whole and zoomed (one picture of the test panel viewed, then deleted). It kept changing. The test Rainmeter used 2 to 3% of one core. |

Known: two measures on one skin drawing the same window showed only one (Media
has one). The player controls appear in the mirror while YouTube shows them, and a
scrolled video may include the page's top bar. Untried: in the developer copy,
the mini player, home-page hover previews (which use the same element class),
Edge's version of the app, and 32-bit.

### Ordinary browser tabs (2026-11-28)

The user confirmed the app mirror shows, then: most people watch on the web page,
not the app. The plugin now also takes the video from an ordinary browser window,
only while its title is a named YouTube page (`<video> - YouTube - Google Chrome`,
or Edge's form). The title is checked on every update and by the follower thread,
which does not read the page otherwise, so another tab is not mirrored (up to one
update may pass; with Title animation off an update is 1 s). Order: PiP, app,
browser tab. `Test-Plugin.ps1` 14 of 14, including the title changing and
returning. The user then confirmed a real Chrome tab shows on the cover;
and that switching to another tab stops the mirror, with the three-frame preview
taking its place. Also untried: Edge, non-English title
formats, and the cost of Chrome accessibility with large pages.

**Dragging the source window (user report, 2026-11-28):** the cover showed
other parts of the window, late. The video's rectangle was kept in screen
coordinates and converted against the window's current place. It is now kept
relative to the window and not re-read while the window is moving. New test: 20
moves, looked at straight after each, always the element and no page (15 of 15
in all). The user then confirmed on their own YouTube window that the cover stays
on the video while it is dragged.

## Risks

- **Position drift.** Anything that moves the cover without telling the worker
  leaves the video in the wrong place.
- **PiP is found by its English window title.** Other languages need their names,
  or another way to recognise it. Edge is untried.
- **Skin transparency, hover fading and "hide" settings** will not apply to the
  video by themselves.
- **Security software** may question a script that compiles code at start.
  Untested.
- **Protected films** showed on the cover in the one run looked at (this laptop,
  its 100% screen). Other films, services and screens are untried.
- Media's files may also be changed by the TV queue work; merge one before
  starting the other.
