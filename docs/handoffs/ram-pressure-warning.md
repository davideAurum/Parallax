# RAM Meter: warn when memory is becoming a limit (brief, not started)

Raised 2026-11-28. Deliberately kept out of the YouTube integration work.
Paste the prompt below into a new, standalone session.

## What was seen

During heavy parallel work on the maintainer's Windows 11 laptop, free memory
was about 1.5 to 1.9 GB and the processor about 79 % busy. The largest memory
users were the many Claude sessions and Chrome. RAM Meter showed the usage but
gave no obvious sign that memory might now be limiting the computer. Not
investigated: total installed memory, what the meter shows at that level, and
whether the slowness was caused by memory at all.

## Prompt

> Design, then propose, a clear warning in Parallax's RAM Meter for when memory
> is becoming a limit for the computer. Do not build before the design is agreed.
>
> Start with `AGENTS.md`, `docs/modules/RAM.md`, `docs/APPEARANCE.md` and the
> "After 1.0" section of `docs/ROADMAP.md`: warning thresholds were frozen out
> of the beta on 2026-10-28, so first ask whether this one is wanted now.
>
> Questions to answer with evidence: what signals "limiting" honestly (free or
> available memory, commit charge near its limit, paging activity), which of
> these Rainmeter can read with built-in measures, what level and duration
> should trigger it so brief spikes do not, and how it looks at every scale.
> No fabricated telemetry and no repeated process launches for polling.
>
> Context: heavy building work with parallel lanes (each its own session,
> worktree and branch) may be running on this machine, plus a separate review
> session on the plugin repository. Work on your own branch from `main`. Do not
> sync the developer copy or send commands to the running Rainmeter: while the
> parallel work lasts, only its integrator session does that. Heavy test runs
> add to the memory and processor load being studied, so say when a reading was
> taken under that load. Ask the user for something only when they can do it,
> and give a visible control for anything they should try.
