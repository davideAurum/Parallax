# Live gate: Media's player card on the TV (goal youtube-playback, stage 3)

Run later, together with the user, in the developer copy (ParallaxDev). The dev
copy is updated only by the coordinating session, from integration/dev (which also
carries the video-cover trial); nobody else syncs it. Not run by the builder:
every check below is unverified until then. Needs the stage 2 TV worker paired
and running (Connections > TV, or `TvQueue\TvProvider.ps1 -Command Start`), and
the user's go-ahead before any command reaches the TV.

Write down what happened, not titles or device names.

## Card follows what plays

1. Nothing playing on this PC, a video playing in the TV's YouTube app: the card
   shows the TV within about 2 s. Header *Media Player: TV*, the video's title,
   its channel, *On the TV*, the thumbnail, the progress bar and time moving.
2. Start something on this PC: the card switches to this PC. Pause it: the card
   stays on this PC while the TV is paused or idle; it moves to the TV only when
   the TV plays.
3. Queue drawer open: it shows the same screen as the card (TV rows with the TV,
   Spotify or the YouTube line with this PC), switching in the same second.
4. Stop the worker (Connections > TV > Stop): the card leaves the TV within one
   update, never showing a stale title.

## TV controls from the card

5. Play/pause on the card pauses the TV once; the card keeps showing the TV
   (paused art, header *TV paused*). Press again: it plays.
6. Next on the card skips once on the TV; the new title, channel and thumbnail
   follow within a few seconds.
7. Previous, shuffle and repeat are grey with the TV shown, and a click does
   nothing on the TV or on this PC.
8. Two quick presses send two requests at most (the worker log with
   `-Diagnostics` shows one `command` line per press, never a repeat).

## Next and Previous on a Chrome cast (this PC's casting tab)

9. Cast a YouTube video from Chrome on this PC to the TV. The card shows this
   PC's casting tab (this PC wins); note whether its title appears at once or
   only after the tab is seen moving (the cast is recognised only that way).
10. Next on the card: does the TV skip? Previous: does it go back? Record both.
    If either fails, stop and ask the user before anything else is tried (a cast
    key is the agreed fallback, built only if needed).
11. Pause from the card while casting: does the TV pause, and does the card show
    paused within about 20 s?

## While casting, and the spectrum drawer

12. During the cast (step 9), open the queue drawer: it says *Up next is not
    available while casting* once the tab is seen moving. Note how long that took,
    and what it said before (a cast is not detectable until then).
13. Open the spectrum drawer during the cast with nothing else playing here: it
    says *Audio is on the TV* instead of *Idle - quiet*. Pause the cast: note when
    it returns to *Idle - quiet* (a paused cast reads as a paused tab).
14. With the card showing the TV (not a cast), the spectrum drawer also says
    *Audio is on the TV*; play something on this PC and the bars return.
15. With TV rows in the queue drawer, the Playlists tab is still there; opening it
    says *Playlists are not supported for YouTube yet* inside the tab, and nothing
    starts on the TV or in Spotify.
