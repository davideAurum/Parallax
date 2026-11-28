# TV queue: two launch surfaces waiting for review (2026-11-27)

Goal `youtube-playback`, stage 2, lane `tv-queue`, milestone M4. Both pieces are
built and tested, but each adds a way for a skin to start Windows PowerShell, and
the suite's own tests deliberately list every such launch. The lane may not change
existing tests, so both are left for review. Nothing in the shipped skin uses
them yet; until then the TV worker is paired and started from Windows PowerShell.

## 1. The Connections TV row

- **Ready:** `Modules/Connections/TvConnections.lua` (bundled, tested by
  `Media/TvQueue/tests/TvConnectionsSuite.luatest` through `Test-TvLua.ps1`) and the
  panel change in [tv-queue-connections-row.patch](tv-queue-connections-row.patch)
  (`git apply` it from the repository root). The patch adds a *YouTube on the TV*
  section (TV app row, detail line, Pair, Start/Stop, Forget), the script measure
  `MeasureTvConnections`, one dormant RunCommand host `MeasureTvControl`, and grows
  `PanelHeight` from 318 to 416 (the status line moves to 390).
- **New launches:** a click on **Pair** opens
  `powershell.exe ... -NoExit -File "#@#Modules\Media\TvQueue\TvProvider.ps1" -Command "Pair"`
  (a visible console that asks for the TV code); `MeasureTvControl` runs
  `TvProvider.ps1 -Command "Start"|"Stop"|"Forget" -Quiet` hidden, once per click,
  with one of three fixed command lines set by the controller.
- **Tests to change:** `Modules/Connections/tests/Test-Connections.ps1` lists the
  allowed launch lines (add the three above: the host's `Program`, its default
  `Parameter`, and the Pair action) and says only the Disconnect host is a plugin
  (allow two). Its text-fit list could add the TV row's strings. After applying,
  run `Test-Connections.ps1`, `Test-TvLua.ps1`, `Test-Parallax.ps1`.

## 2. Resume on Media load

- **Ready:** `MediaLifecycle.lua` already resumes the TV worker from Media.ini when
  the view declares a host named `MeasureMediaTvResume`, its intent file reads
  `PARALLAX_TV_INTENT_V1|1` and there is no stop barrier (tested by
  `TvLifecycleSuite.luatest`). No view declares the host, so today it does nothing.
- **To wire:** declare in Media.ini only (not Setup or Queue, which never show the
  TV) a host shaped exactly like the two in `Lifecycle.inc`:

  ```ini
  [MeasureMediaTvResume]
  Measure=Plugin
  Plugin=RunCommand
  State=Hide
  OutputType=UTF8
  Timeout=15000
  UpdateDivider=-1
  DynamicVariables=1
  ```

- **Tests to change:** `Modules/Media/test_skin_contract.py` allows only
  `RESUME_HOSTS = ('MeasureMediaSourceResume', 'MeasureMediaQueueResume')` as
  RunCommand hosts in Media.ini (the RunCommand allowlist in
  `test_settings_persistence_and_no_provider_launch_in_actions` and
  `assert_inert_resume_hosts`). It needs the third host allowed for Media.ini.
  Then run `test_skin_contract.py`, `Test-MediaLifecycle.ps1` and `Test-TvLua.ps1`.

Without either, the TV queue still works once the worker runs: the drawer reads its
snapshot regardless. After a Rainmeter restart the worker stays off until started
again (it exits with the Rainmeter that started it).
