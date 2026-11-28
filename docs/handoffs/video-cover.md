# Handoff: can Media's cover mirror the video? (2026-11-27)

**Status: preliminary. The browser trial has not run yet**, so there is no final
go/no-go. Casts to a TV are out of scope (the picture exists only on the TV).

## Leaning so far

A live mirror looks possible but with real limits; do not build it until the
on-screen trials below answer them. A cheap still-thumbnail change is available
either way.

## Actually tried

| Check | Result |
| --- | --- |
| Compiler for a separate helper window | `Run-Trial.ps1 -BuildOnly` builds with the `csc.exe` that ships with Windows. Nothing installed. |
| Native DLL export, as a Rainmeter plugin needs | `Test-ExportProbe.ps1`: inbox `ilasm.exe` built a DLL whose export returned 42 under Windows PowerShell. Rainmeter was not involved and this is not a plugin. |
| Compilers present | No Visual Studio, MSVC, Windows SDK, CMake, Rust or GCC. .NET SDK 10.0.404 and .NET Framework `csc`/`ilasm` are present. |
| Rainmeter's skin windows (read-only) | Layered windows (`WS_EX_LAYERED`), not topmost. Rainmeter 4.5.28. |
| Saved cover files (size only) | The player's `cover.png` was 300x300 at the time; what it was playing was not checked, so YouTube's size is unverified. |

### Test-window trial (our own animated window, run twice, user approved)

| Case | Result |
| --- | --- |
| Thumbnail on a layered window, as Rainmeter's skins are | Registers and shows, also over fully transparent pixels and across 20 repaints. |
| Source covered, or mostly offscreen | Keeps updating. |
| Source minimized | Picture stays on screen but is frozen. |
| Source resized | Follows after the crop is applied again. |
| Square cover, 16:9 source | Both centre crop and letterbox draw and update; the look was not inspected. |
| Load | `dwm.exe` rose about 3% of one core and under 1% GPU with two 300 px thumbnails of a 10 fps source. One 8 s sample each on a desktop in use, so rough. |

This is an ordinary window. A browser may stop drawing when covered, so these
rows say nothing yet about YouTube.

## Read in sources, not tried

- A DWM thumbnail needs a destination window **owned by the calling process**
  ([DwmRegisterThumbnail](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/nf-dwmapi-dwmregisterthumbnail)).
  So the choices are a plugin inside Rainmeter (draws on the skin window itself)
  or a helper program that floats its own window over the cover (no plugin).
- Chrome stops drawing windows it considers fully covered. Its fix for
  thumbnails covers only the taskbar preview and Alt+Tab
  ([Chromium 40724610](https://issues.chromium.org/issues/40724610)), so a
  third-party thumbnail of a covered browser would likely freeze.
- A thumbnail shows the window, not the video: after a tab switch the cover
  would show whatever page is then in front. This is a privacy cost.
- The WebNowPlaying extension sends the largest thumbnail YouTube lists, with
  the URL's query removed
  ([YouTube adapter](https://github.com/keifufu/WebNowPlaying/blob/main/src/extension/content/injected/sites/YouTube.ts));
  the plugin saves the downloaded bytes unchanged. Media shows it with
  `PreserveAspectRatio=2`, so a 16:9 image loses 44% of its width.

## The three candidates

1. **Live window preview.** Open. The picture-in-picture (PiP) window is the
   promising source: it holds only the video, so nothing needs cropping or
   following, and it survives tab switches. Its costs: the user must open it and
   it stays visible on screen. Cropping an ordinary browser window needs the
   video's position inside the page, which nothing Media reads provides; fixed
   fractions break when the layout changes (theater, scroll, ads, sidebar).
2. **Frames from a browser extension.** Not recommended, not tried. It needs our
   own extension plus a local channel, writes or decodes every frame, and hidden
   tabs are throttled. Rainmeter is not a video renderer.
3. **Still thumbnail.** Low cost. "Sharper" is unlikely to matter at the cover's
   size; showing the whole 16:9 frame (`PreserveAspectRatio=1`, bars above and
   below) for video players is the visible change. YouTube images that carry
   their own bars are possible and unverified.

## What a plugin would need on this machine

- **Normal route:** Visual Studio Build Tools (C++ workload and Windows SDK), a
  multi-gigabyte install the user would have to approve, then 32- and 64-bit
  DLLs bundled like the other plugins.
- **No-install route:** hand-written IL assembled by `ilasm` (export proven
  above). Feasible for something this small, but hard to maintain.
- C# Native AOT would also need the MSVC linker and a package download.

## Unverified

A real browser or Rainmeter skin window: behaviour covered, minimized, resized
and restored; CPU/GPU cost with real video; PiP window detection; DRM video (a black
picture is likely); effect on this hybrid laptop's discrete GPU; Edge and
Firefox.

## Trial code

[`tools/trials/video-cover/`](../../tools/trials/video-cover/): `Run-Trial.ps1`
(`synthetic`, `browser`, `pip`; each opens windows) and `Test-ExportProbe.ps1`.
No images are saved and no window titles are printed.
