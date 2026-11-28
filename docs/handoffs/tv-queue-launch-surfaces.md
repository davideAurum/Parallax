# TV queue: the Connections row still waits on one check (2026-11-27)

Goal `youtube-playback`, stage 2, lane `tv-queue`, milestone M4. Each piece adds a
way for a skin to start Windows PowerShell, and the suite's checks deliberately
list those. The user approved the changes to two tests. One piece is wired; the
other is blocked by a third check that was not part of that approval.

## Wired: resume on Media load

`Media.ini` (not Setup or Queue) declares the inert host `MeasureMediaTvResume`,
above `[Variables]` so `MeasureMediaHeader` stays the last measure.
`MediaLifecycle.lua` resumes the worker through it only when the intent file reads
`PARALLAX_TV_INTENT_V1|1` and there is no stop barrier.
`Modules/Media/test_skin_contract.py` allows that third host for Media.ini only.

## Blocked: the Connections TV row

- **Ready:** [tv-queue-connections-row.patch](tv-queue-connections-row.patch)
  (`git apply` it from the repository root) holds the panel change *and* the
  approved `Test-Connections.ps1` change (the three TV launch lines, a second
  `Plugin=RunCommand`, the TV row's strings in the text-fit list and a stand-in
  pairing file so Start and Forget are shown). The controller,
  `Modules/Connections/TvConnections.lua`, is already bundled.
- **Blocker:** `tools/Test-Parallax.ps1` fails on the patched panel: *One-shot
  PowerShell actions must run through a State=Hide RunCommand measure; only the
  deliberately visible Connect flow may launch directly.* **Pair** is a visible
  console like Sign in (`-NoExit ... -Command "Pair"`), but the rule excepts only
  `-Command Connect`. Staging runs this check, so `Test-Connections.ps1` and
  packaging fail with it too.
- **Needs a decision:** whether that rule may also except the Pair console, for
  example only that exact action in `Connections\Connections.ini`. It is a check
  change nobody has approved yet.
- **Measured in a throwaway copy** with that rule also accepting `Pair`:
  `Test-Connections.ps1` passes at all three layouts (the *Pair console open*
  line was shortened first, as it clipped at the two narrow ones).
- **After applying:** run `Test-Connections.ps1`, `Test-TvLua.ps1` and
  `Test-Parallax.ps1`, then update the docs that say the row is not wired. The
  panel's `MeterStatus` line still says only Sign in and Disconnect change
  anything (`Connections.lua`); with the row it needs rewording.

Until then pair, start, stop and forget the TV worker from Windows PowerShell. The
drawer reads its snapshot regardless.
