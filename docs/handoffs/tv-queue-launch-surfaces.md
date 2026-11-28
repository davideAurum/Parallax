# TV queue: launch surfaces, both wired (2026-11-27)

Goal `youtube-playback`, stage 2, lane `tv-queue`, milestone M4. Each piece adds a
way for a skin to start Windows PowerShell, and the suite's checks deliberately
list those. The user approved each check change; nothing is waiting here.

## Resume on Media load

`Media.ini` (not Setup or Queue) declares the inert host `MeasureMediaTvResume`,
above `[Variables]` so `MeasureMediaHeader` stays the last measure.
`MediaLifecycle.lua` resumes the worker through it only when the intent file reads
`PARALLAX_TV_INTENT_V1|1` and there is no stop barrier.
`Modules/Media/test_skin_contract.py` allows that third host for Media.ini only.

## Connections TV row

`Connections.ini` has the *YouTube on the TV* section ([Connections](../CONNECTIONS.md#youtube-on-the-tv)).
Its launches are the **Pair** console and the dormant `MeasureTvControl` host.

- `Test-Connections.ps1` lists those three launch lines exactly and allows two
  `Plugin=RunCommand` hosts.
- `tools/Test-Parallax.ps1` excepts the Pair console only as the whole action
  value, as `LeftMouseUpAction` of `MeterTvPair`, in `Connections\Connections.ini`.
  The Connect exception is unchanged. Changing the button's action means changing
  that check too.

## Unverified

The resume on a live Media load; the row on a live desktop; Pair, Start, Stop and
Forget run from the row.
