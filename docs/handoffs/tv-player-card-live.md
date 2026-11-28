# Live gate: Media's player card on the TV (goal youtube-playback, stage 3)

Run later, together with the user, in the developer copy (ParallaxDev). The dev
copy is updated only by the coordinating session, from integration/dev (which also
carries the video-cover trial); nobody else syncs it. Not run by the builder:
every check below is unverified until then. Needs the stage 2 TV worker paired
and running (Connections > TV > Start), and the user's go-ahead before any
command reaches the TV. The cast steps (16 on) need instead Connections > Casts >
Turn on, with or without the TV row paired.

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

## Casts followed on the TV

Lane `tv-cast-link`. The cast lines of the earlier run (old steps 9 to 13) were
not tried; this section replaces steps 9 to 12 for a cast with casts on, and
keeps them for casts off. Every control below is a visible button; nothing needs
a file, variable or command. Restriction: commands reach the TV only once the
user says it is ready (goal rule), so steps that press Next, Play or Pause wait
for that go-ahead.

16. **Turn on.** Open **Connections** (Global Settings > **Connections**, or
    Media settings > **Spotify sign-in: Connections**). Under **YouTube on the TV**, row **Casts** reads *Off* with a
    **Turn on** button. Click **Turn on**: the row says *Turning casts on...*,
    then *Looking*, then *On* (TV found) or *No TV found*. Record which, and how
    long it took. Works without the TV row being paired; try once with it paired.
17. **Cast from Chrome** to the TV (YouTube in Chrome, the Cast button). The Casts
    row reads *Following* within a few seconds; Media's card shows the TV's title,
    channel, thumbnail and moving time (header *Media Player: TV*), and the drawer
    says *Up next is not available while casting*.
18. **The failed case: the TV advancing on its own.** Let the first video end. The
    TV moves to the next one; the card follows the TV (new title, channel and
    thumbnail within about 5 s), not the Chrome tab, even though the tab stays on
    the old title and reads paused.
19. **Next from Media** (the card's Next button, after the go-ahead): the TV skips
    once and the card shows the new video within about 5 s. Record whether the
    Chrome tab follows (it need not).
20. **Play/pause from Media** (after the go-ahead): the TV pauses, the card shows
    paused within about 5 s; press again and it plays. Previous stays grey.
21. **This PC still wins.** Play something else on this PC (Spotify, a local
    video): the card switches to this PC. Pause it: the card returns to the
    playing cast. Then close the casting Chrome tab: the card stays on the cast.
22. **Stop casting** (Chrome's Cast button > Stop): the card leaves the cast within
    about 5 s and follows the normal rules (the TV app if it plays, else this PC);
    the Casts row reads *On*.
23. **Cast again** (a new cast session): the row reaches *Following* again and
    Next still works (the cast key may differ per cast; it is asked again).
24. **Spectrum drawer during the cast** (old step 13): it says *Audio is on the
    TV*; record when it changes after a pause on the TV.
24a. **A cast from a phone** to this TV (casts on, nothing playing here): the
    card shows it (a followed cast counts as the TV, with or without a casting tab
    here). Record whether that is wanted.
25. **TV app with casts on:** play in the TV's own YouTube app (no cast). The card
    shows the TV app with its up next (the TV row), and the Casts row reads *On*
    or *TV app*, never *Following*. Record which.
26. **Turn off**, then **Forget**: **Turn off** makes the row read *Off* and the
    card stop following a cast within about 2 s. **Forget** asks (*Forget?*), the
    second click removes the cast key; the row reads *Off* and **Forget**
    disappears.
27. **After an update** (M6): with the TV worker running, let the coordinating session
    update the developer copy (or install a newer release), then load Media's player
    once (Media's context menu > Refresh skin). The TV worker restarts by
    itself (the card shows the channel and thumbnail fields without pressing Stop
    and Start). Pressing Stop on the TV row first keeps it stopped.

Not covered by tests, to note here: the time to find the TV, whether the TV pushes
media status (else the card trails by up to 5 s), whether the Casts row's texts fit
at the narrowest layout, and the TV's notice when the worker binds for a command.
