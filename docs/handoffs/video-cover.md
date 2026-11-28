# Handoff: can Media's cover mirror the video? (2026-11-27)

## Verdict

**Technically yes. No-go as a Media feature for now.** Windows can show a live
copy of the browser window in a cover-sized square, but it copies the *window*,
not the video. Cropping to the video is unsolved, and the cover would show other
pages when the tab changes. Casts to a TV are out of scope (the picture exists
only on the TV).

**Done instead:** the square cover now shows the whole 16:9 thumbnail
([Media](../modules/Media.md#whole-cover-2026-11-27)).

**Update, same day: picture-in-picture (PiP) works.** Mirroring Chrome's PiP
window has nothing to crop or follow, and it passed every case tried
([below](#chrome-picture-in-picture-window)). This changes the verdict for a
*PiP* mirror to **worth building, if the user will open PiP**; the browser-window
mirror stays a no-go.

## Actually tried

Surface Laptop Studio, Windows build 26300, Chrome 158.0.8127.88, Rainmeter
4.5.28. The user approved the on-screen runs. Rainmeter was not changed.

### Chrome window playing YouTube

The whole window's centre square in a 300 px always-on-top layered window of the
trial's own. "Updating" means its pixels changed between looks 250 ms apart. It
cannot tell video from other movement on the page, and no image was saved.

| Case | Result |
| --- | --- |
| Window in front | Updating (23/23 looks). |
| Covered by another window | Updating: 8 s once, then 30 s in each of two longer runs (the last with the cover over the window's whole rectangle, invisible borders included). |
| Resized (1920x1032 to 1274x690) | Updating after the crop was applied again. |
| Minimized | **Frozen** on the last picture (0/30). |
| Restored | Updating again; window put back maximized. |
| Load added to `dwm.exe` | About 5 to 10% of one core and 2 points of GPU. Three rough 8 s readings on a desktop in use. The trial program itself stayed near 1% of one core. |

Chromium's own documentation led us to expect a freeze when covered (see below).
It did not happen here. Why is unknown, so another Chrome version or setting
could behave differently.

### Chrome picture-in-picture window

Shown whole (letterboxed) in the same 300 px square. One run.

| Case | Result |
| --- | --- |
| As opened (284x160) | Updating (22/22). |
| Main browser window minimized | Updating (35/38). |
| PiP window covered | Updating (38/38). |
| PiP window pushed off screen, a 4 px sliver left | Updating (30/30). |
| PiP resized to 426x240 | Updating (15/15) after the crop was applied again. |
| Last 30 s, user free to switch tabs | Updating (111/111). Whether a tab was switched was not recorded. |

At its opening size the PiP picture is slightly smaller than the square, so it is
scaled up a little. `dwm.exe` read 21.8% of one core and 3.2% GPU with it, with
no baseline taken in that run.

### Our own animated test window

| Case | Result |
| --- | --- |
| Thumbnail on a layered window, as Rainmeter's skins are | Shows, also over fully transparent pixels and across 20 repaints. |
| Source covered or mostly offscreen | Updating. |
| Source minimized | Frozen. |
| 16:9 source in a square | Centre crop and letterbox both drew; the look was not inspected. |

### Building

| Check | Result |
| --- | --- |
| Separate helper program | Builds with the `csc.exe` that ships with Windows. |
| Native DLL export, as a plugin needs | `Test-ExportProbe.ps1`: the inbox `ilasm.exe` made a DLL whose export returned 42. Not a plugin; Rainmeter was not involved. |
| Compilers present | No Visual Studio, MSVC, Windows SDK, CMake, Rust or GCC. .NET SDK 10.0.404 and .NET Framework `csc`/`ilasm` are present. |

### Thumbnail

With a video playing, the plugin's saved cover was a 1280x720 JPEG (written
minutes after playback started). That is already far more than the cover needs,
so a "sharper" thumbnail would change nothing visible.

## Helper program over the cover

`VideoCoverHelper.cs` (`Start-Helper.ps1`) floats the PiP picture over the cover
of a running Media skin: click-through, not topmost, kept just above the skin,
letterboxed inside the cover's rounded square. Built with the inbox `csc.exe`;
Rainmeter is only looked at. One 120 s run over the developer copy, with the
cover's place given by hand (168 px square, 4 px inside the window, 100% scale,
2 columns).

| Measured | First run, 120 s | After the fix, 30 s |
| --- | --- | --- |
| Moves back above the skin | 1,094 | 1 (the first placing) |
| Ticks behind the skin | not recorded | 0 of 274 |
| Picture on screen changing | not recorded | 53/53 looks |
| Helper's own load | 0.6% of one core, 25 MB | 0.9% of one core, 26 MB |

The re-ordering came from the helper itself: `ShowInTaskbar=false` gave its
window a hidden owner that moved with it. With that removed (and
`SWP_NOOWNERZORDER`) it stays put. The 30 s figure includes the screen hashing.

What it looked like has not been reported by the user. Dragging the skin and
closing PiP happened in neither run, so both are untested.

Left to solve before it could be a feature: the cover's place from Media itself
(layout, scale and drawer change it); starting and stopping with Media; hiding
with the skin; behaviour when the skin is clicked or other windows cross it; and
the picture lagging a dragged skin. A plugin drawing on the skin's own window
would avoid most of this.

## Why no-go

1. **Cropping.** Nothing Media reads says where the video is inside the window.
   The trial showed the middle of the whole window. Fixed fractions would break
   with theater mode, scrolling, the sidebar or a window resize, so "the crop
   follows the video" was **not achieved or tried**.
2. **Tab switches.** A window thumbnail shows whatever the window shows, so the
   cover would display other pages on the desktop. This follows from how
   thumbnails work; it was not separately recorded.
3. **Minimized** means a frozen picture.
4. **New binary to own.** A DWM thumbnail needs a destination window owned by the
   calling process
   ([DwmRegisterThumbnail](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/nf-dwmapi-dwmregisterthumbnail)):
   a Rainmeter plugin, or a helper window floated over the cover that must follow
   the skin's position, layer and visibility.
5. **Looks.** The thumbnail is drawn over the destination's own content, so the
   cover's rounded corners, border and overlays would not apply to it.

## The three candidates

1. **Live window preview.** Works for the whole window; fails on 1 to 3 above.
   The PiP window would remove 1 and 2, at the price of the user opening it and
   it staying visible on screen. Chrome can also open it automatically on some
   sites
   ([Chrome](https://developer.chrome.com/blog/automatic-picture-in-picture-media-playback)).
2. **Frames from a browser extension.** Not tried, not recommended: our own
   extension plus a local channel, an image decoded every frame, and Rainmeter
   is not a video renderer.
3. **Still thumbnail.** Media uses `PreserveAspectRatio=2`, which keeps only the
   middle 56% of a 16:9 image. `PreserveAspectRatio=1` for video players shows
   all of it. YouTube images with bars built in are possible and unchecked.

## What a plugin would need on this machine

- **Normal route:** Visual Studio Build Tools (C++ workload and Windows SDK), a
  multi-gigabyte install needing the user's approval, then 32- and 64-bit DLLs
  bundled like the other plugins.
- **No-install route:** hand-written IL assembled by `ilasm`. Possible for
  something this small, but hard to maintain.
- C# Native AOT would also need the MSVC linker and a package download.

## Read in sources, not tried

- Chrome stops drawing windows it considers fully covered; its exception for
  thumbnails is the taskbar preview and Alt+Tab
  ([Chromium 40724610](https://issues.chromium.org/issues/40724610), 2020).
- The WebNowPlaying extension sends the largest thumbnail YouTube lists, with the
  URL's query removed
  ([YouTube adapter](https://github.com/keifufu/WebNowPlaying/blob/main/src/extension/content/injected/sites/YouTube.ts));
  the plugin saves the download unchanged.

## Unverified

PiP in other browsers or with a non-English Chrome (it is found by its window
title); the thumbnail inside a Rainmeter plugin or on a real skin window;
what the preview looked like to the eye; Edge and Firefox; video fullscreen; a
locked or sleeping screen; DRM video (one purchased film later showed on the cover, see the plan); load on battery
and whether it wakes this laptop's discrete GPU.

## Trial code

[`tools/trials/video-cover/`](../../tools/trials/video-cover/). `Run-Trial.ps1`
modes `synthetic`, `browser`, `cover` and `pip` each open windows; `Test-ExportProbe.ps1` opens none. No images are saved and no window
titles are printed. Not part of any package or release.
