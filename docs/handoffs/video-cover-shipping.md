# Plan: shipping the video cover (2026-11-28)

The user asked for a shipping plan after confirming, on their own PC: live video
from a Chrome tab and the YouTube app, steady while dragged, and falling back to
the preview when the tab changes. History and evidence:
[video-cover-plan.md](video-cover-plan.md). **Nothing below is started.**

## What would ship

| Part | Default | Needs |
| --- | --- | --- |
| Whole thumbnail, and the **Cover** choice (Whole / Zoomed) | On | Nothing new. Ready after normal checks. |
| **Live video** (`MediaVideoCover`) | Off | Our `ParallaxVideoCover` plugin bundled; Chrome. |
| **Three-frame preview** (`MediaCoverPreview`) | Off | Network access to `i.ytimg.com`. Has no settings row yet. |

The first row has no risk of its own and could ship by itself.

## Decisions for the owner, in order

1. **One release or two?** **Decided 2026-11-28: two.** The whole thumbnail and
   cover choice in the next release; live video and preview later, marked
   experimental like the Spotify queue. The first part is mixed into this branch's
   history with the video work, so it needs its own branch from `main`.
2. **Bundle our plugin?** `AGENTS.md` requires an explicit approval. It would be
   the first binary of our own in the package: unsigned, so security software may
   object (untested). Our code is MIT like the repository; it uses no plugin SDK
   source, only functions looked up in `Rainmeter.dll`.
3. **Keep the preview?** It is the fallback when live video cannot draw, but it
   adds downloads from undocumented addresses and a second switch.
4. **Idle pause.** It ends the video, because watching involves no input
   (`IdlePauseMinutes` is 0, off, by default).

## Work

1. **Finish the plugin.** Move it out of `tools/trials/`; add a version resource
   (the packager checks it); build 32- and 64-bit; a build script that a release
   can reproduce; clear message when the plugin is missing (the settings panel
   has one).
2. **Package.** `packaging/Plugins/ParallaxVideoCover/<version>/32bit|64bit`, a
   README with hashes, a licence under `@Resources/Licenses`, `NOTICE.txt`,
   `release.json`, `AGENTS.md` exception, packaging tests.
3. **Settings.** A preview row if it is kept. Media settings is already 982 px
   expanded, taller than some screens: give it the short-screen scroll the other
   tall panels have.
4. **Clean up.** Remove the trial programs, the storyboard extension and the
   older notes' dead ends from the branch before it is merged. Merge order with
   the TV work is the integrator's call.
5. **Say what it does.** README and `DEPENDENCIES.md`: live video reads Chrome's
   page layout through Windows accessibility (which switches that support on) and
   shows part of another window on the desktop; the preview downloads from
   YouTube. It uses undocumented page and image details that can change.

## Checks before calling it ready

- Both architectures load; missing plugin behaves cleanly.
- The second computer, a second screen with different scaling, 100% to 200%.
- Edge (untried; its window titles and app id differ), and a non-English Chrome
  (picture-in-picture is found by its English title).
- Fullscreen, theater, mini player, Shorts, home-page hover previews (same page
  element class), a protected film, a live stream.
- Chrome's own load with accessibility on and a large page; battery, and whether
  it wakes the laptop's discrete GPU.
- Skin transparency, hover fading, click-through and hidden skins.
- Refresh, unload and Rainmeter exit, repeatedly; no leftover threads or crashes.
- Upgrade keeps the two settings; the Media native suites, run as a set.

## Known limits to publish

Minimized windows freeze, so the fallback shows. Only Chrome-family browsers;
Firefox is untried and probably will not work. YouTube's playback controls appear
in the mirror while they are on screen. Another tab can show for up to one update
before the mirror stops (1 s with Title animation off).
