# VPN module: a separate utility, off by default (brief, not started)

Raised 2026-12-24 while planning the Network meter's steady panel. Paste the
prompt below into a new, standalone session.

## The idea

VPN information gets its own module, separate from the Network meter, and off by
default. It needs its own discussion before anything is built.

The steady panel work does not cover it. There, a VPN that is the active adapter
is planned to show only as **Other connection**, with Windows' name for the
adapter.

Not investigated: what a user wants to see about a VPN, and what Windows and
Rainmeter can report about one.

## Prompt

> Discuss with me, then propose, a separate Parallax module for VPN information,
> off by default. Do not build before the design is agreed.
>
> Start with `AGENTS.md`, `docs/ARCHITECTURE.md`, `docs/APPEARANCE.md`,
> `docs/modules/Network.md` and the "After 1.0" section of `docs/ROADMAP.md`.
> Features were frozen for the beta on 2026-10-28, so first ask whether this is
> wanted now.
>
> First ask me what I want to see and do with it. Then answer with evidence:
> how a VPN can be told apart from other adapters on Windows, including split
> tunnels and VPNs that add no adapter of their own; which of that Rainmeter can
> read with built-in measures; what would need a helper or an outside request;
> what the module shows when no VPN is installed or connected; and how it relates
> to the Network meter's "Other connection" state.
>
> No fabricated telemetry, no repeated process launches for polling, and no
> credentials or VPN configuration stored or distributed.
