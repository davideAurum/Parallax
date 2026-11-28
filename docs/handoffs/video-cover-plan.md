# Plan: live video on Media's cover (2026-11-27)

Evidence: [video-cover trial](video-cover.md). **Planned, not built.** The user
asked for this plan; building has not been approved.

## What the user would get

With **Video cover** turned on and a YouTube video in Chrome's picture-in-picture
(PiP) window, Media's cover shows the video, whole, inside its rounded square.
Close PiP and the thumbnail returns. Opening PiP stays a manual step, and the PiP
window stays on screen (it can be dragged almost off it).

## Decisions proposed

| Question | Proposal | Other choice |
| --- | --- | --- |
| What draws it | A Windows PowerShell 5.1 worker that compiles the trial's C# at start (`Add-Type`). No shipped binary and no install, like Media's other helpers. | A Rainmeter plugin: draws on the skin's own window, so no following or ordering. Needs Visual Studio Build Tools and two new DLLs to maintain. |
| Default | Off. | On. |
| Which videos | Only while Media's current player is YouTube. A PiP of something else is not mirrored. | Any PiP window. |
| Layout | Two columns only. The one-column cover is 36 px, too small for video. | Both. |
| Timing | After `0.2.0-beta.1`: features are [frozen](../UNRELEASED.md#open-before-020-beta1) until then. | Lift the freeze for this. |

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

## Risks

- **Position drift.** Anything that moves the cover without telling the worker
  leaves the video in the wrong place.
- **PiP is found by its English window title.** Other languages need their names,
  or another way to recognise it. Edge is untried.
- **Skin transparency, hover fading and "hide" settings** will not apply to the
  video by themselves.
- **Security software** may question a script that compiles code at start.
  Untested.
- **DRM video** would likely show black.
- Media's files may also be changed by the TV queue work; merge one before
  starting the other.
