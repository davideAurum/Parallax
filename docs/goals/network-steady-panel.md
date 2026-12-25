# A Network meter that stays the same height on any connection (2026-12-25)

Goal: the Network meter shows the same network and internet information on any
connection, with a this-PC block and bar that swap between Wi-Fi and Ethernet,
at one height for both. Reached.

## On main

Lands as one commit (the repository is public).

- Twelve rows in two boxes, internet then this PC, at one and two columns.
- Public IP, provider and ping, off until switched on in Network settings.
- A speed test row: a click opens speedtest.net and keeps the peak download and
  upload the meter sees for 90 seconds.
- The Connections panel lists the outside lookups and the speed test.

## Not built

- Choosing the test site, automatic tests, a history of results, VPN details
  (brief in [the VPN handoff](../handoffs/vpn-module.md)).

## Not tried live

- A real Ethernet cable. Equal height was checked with simulated connections.

## Decisions

- Network and internet rows are separate boxes from this PC's rows.
- Two columns and a browser-based speed test; VPN is its own module.
- A feature added during the beta freeze, as an exception.

## Follow-ups

- `Run-UnifiedSmoke` can time out before all its reports arrive on a busy
  computer; the cause is not established.
