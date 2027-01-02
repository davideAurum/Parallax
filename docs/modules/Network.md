# Network module report

Network and Connection are now one independently loaded utility: `Parallax\Network`, `Network.ini`. It shows adapter identity, addresses, Wi-Fi details, current traffic, a speed test row and one combined history in one panel. Network Settings remains a separate editor. The former Connection entrypoint is a compatibility redirect with no telemetry or visible panel.

This is still a prototype. Installed Rainmeter 4.5.26.3894 supplies the native runtime used for isolated checks. Real transfer/WLAN accuracy, sustained cost and mixed-monitor DPI remain acceptance work. No dependencies were installed, live configuration refreshed or release published for this merge.

## Delivered behavior

The single Network header contains the original three-node icon, the title **Network Meter**, and in its right corner the bar's value: the Wi-Fi signal on Wi-Fi, link use otherwise (`--` when there is none). While the pointer is over the skin a settings gear takes that spot, as on the CPU meter. The header has no `bits`/`bytes` button: the display units are chosen with `NetworkUnits`.

The meter shows the same twelve rows on any connection, in two sections of six, each in its own box:

1. **The network and internet:** Internet, Public IP, Provider, Ping, Gateway, DNS.
2. **This PC:** two connection lines with an icon two rows tall beside them, the adapter name, Local IP with its prefix length (`192.168.1.20/24`), MAC, and the reported receive and transmit link speeds.

At one column the second section sits under the first, with a divider between them. At two columns (`Columns=2`) the sections are the left and right halves, and the meter is 122 logical pixels shorter.

| State | Icon | Line 1 | Line 2 | Bar |
| --- | --- | --- | --- | --- |
| Wi-Fi connected | Signal level | SSID | Generation, band (channel) | Signal |
| Wi-Fi joining | `wifi-cog` | SSID | Pending | `--` |
| Wi-Fi not connected | `wifi-cog` | Wi-Fi | Not connected | `--` |
| Wi-Fi radio known to be off | `wifi-off` | Wi-Fi | Turned off | `--` |
| Wi-Fi with queries off | Full Wi-Fi | Wi-Fi | Details off | `--` |
| Ethernet | `ethernet-port` | Ethernet | Wired | Link use |
| Any other adapter | `network` | Other connection | Its Windows alias | Link use |
| No usable adapter | As Wi-Fi above if the last one was Wi-Fi, else `network` | Not connected | `--` | `--` |

The level icon has four steps (0-25, 26-50, 51-75, 76-100 %); `NetworkWiFiLevelIcon=0` keeps the full icon. Wi-Fi details never show above an Ethernet or other adapter. **Link use** is the larger of the inbound and outbound rates as a share of that direction's link speed, and `--` without a link speed. **Internet** reads `Connected`, `No internet` or `--`, from Windows' own PC-wide report. **DNS** is the PC's current DNS server, not one per adapter. An invalid Wi-Fi source shows `Check Wi-Fi settings`. Under the two boxes come the bar row, the live inbound and outbound rates, the speed test row and the combined history. A row with nothing to show reads `--`. Icons are described in [Icons/Lucide/README.md](../../Skins/Parallax/@Resources/Modules/Network/Icons/Lucide/README.md).

### Speed test row

One 18 px row directly under the live rates, at one and two columns, always present. Nothing runs until a click. It works with outside lookups Off.

A click runs Ookla's Speedtest CLI (`speedtest`, found on PATH) once, hidden and started directly, with `--format=json`, and shows its download, upload and ping. The server, addresses and provider in the CLI's answer are not shown or kept. Parallax never passes `--accept-license` or `--accept-gdpr`.

Without a CLI on PATH, the same click opens `https://www.speedtest.net/` in the default browser and records, for 90 seconds, the largest one-second inbound and outbound rates this meter itself sees.

| State | Label | Value |
| --- | --- | --- |
| Before any test | Speed test | Click to run |
| CLI running | Testing | Ookla CLI |
| CLI result | *n* ms (the ping) | Download / upload, as below |
| CLI run failed or timed out (120 s) | Test failed | Click for web |
| CLI terms not yet accepted | Speed test | Accept terms |
| CLI not found | CLI missing | Open setup |
| Browser test, recording | Testing | The peaks so far, or `--` before the first valid sample |
| Browser test, after | Peak seen | The peaks, or `--` if the whole window had no valid sample |

The value reads in / out in one shared unit, chosen from the larger of the two, in bits or bytes as `NetworkUnits` says: two decimals under 10, one under 100, none from 100, rounded half up (`312 / 41.2 Mbit/s`, `1.20 / 0.95 Gbit/s`). The numbers take `NetworkInColor` and `NetworkOutColor`.

- The icon left of the row starts the test: a play triangle in a circle, filled while the pointer is on it, and a square while a click would stop a run or a recording. The label and value are clickable too.
- Without the CLI, a click opens nothing outside: the row reads **CLI missing**, and the next click opens Network Settings. Its **Speed test** section says what the meter needs, with **Get Speedtest CLI** (Ookla's download page) and **Test on web** (the browser test, recorded by the meter as above). Parallax installs nothing. The row stays so until a refresh; Rainmeter must be restarted to find a newly installed CLI.
- A click while the CLI runs stops it. A click while a browser test records stops early, keeps the peaks and opens nothing. A click after a result starts again from nothing.
- After **Test failed**, the next click opens the browser. After **Accept terms**, the next click opens `speedtest` in a visible console so you can read and answer them yourself.
- Warm-up samples, a dropped link, a time gap and any sample more than 1 s after the last are skipped, so a late tick cannot inflate a peak. On a heavily loaded PC where every tick is late, the result can read `--`.
- When the adapter becomes a different one, during or after a test, the row returns to **Click to run**. A short drop of the same adapter keeps the result.
- The result in the row is held in memory only: a refresh or a saved setting clears it, like the graph.
- **History (opt-in).** With `NetworkSpeedLog=1`, each CLI result appends one line to `Parallax-speedtests.csv` in Rainmeter's settings folder (`#SETTINGSPATH#`), so replacing the skin keeps it. Columns: local date and time, download and upload in Mbit/s (whatever `NetworkUnits` says), ping in ms, server name, server place, result link. Addresses and provider are never written. Browser tests and failed or stopped runs are not logged. If the file cannot be opened (for example, open in Excel), the row still shows the result, that line is lost and Rainmeter's log gets a warning. A Rainmeter settings folder with characters outside the system code page is untested. **Open speed log** in Network Settings opens the file in Notepad.
- **Peak seen is not the site's result.** It counts all traffic on the selected adapter, including other programs, and includes protocol overhead. A meter pinned to an adapter the browser does not use will not see the test.
- At the largest text size in the narrowest column (180), a long pair of peaks can be clipped.

### Outside lookups

**Off by default** (`NetworkOutsideLookups=0`): Public IP, Provider and Ping read `Off`. `Network.ini` then includes the comment-only `Outside0.inc`, so no request, ping or DNS query is made. Turned on, it includes `Outside1.inc`:

- **Public IP and Provider** come from one HTTPS request to `https://ipwho.is/`, made on load, when the adapter, gateway or SSID changes, and when internet status returns; never on a timer, and a failed request is not retried until one of those happens. Only `ip` and `connection.isp` are read. The request is flagged `ForceReload|NoCacheWrite|NoCookies`, so neither the answer nor a cookie is written to disk. The service sees the PC's public IP address. An IPv6 address too long for its row ends in an ellipsis and shows whole while the pointer is on it.
- **Ping** goes to the numeric address `1.1.1.1` every `NetworkPingSeconds` seconds (default 30; a whole number from 1 to 3600, anything else counts as 30). A reply under 1 ms reads `<1 ms`; a timeout (3 s) reads `--`. The reading is cleared when the connection changes, so it can read `--` until the next ping.

Offline or failed lookups read `--`.

Click the adapter name or use **Network settings** in the context menu to open the editor. The context menu also retains Global Settings, the module settings-file editor and Windows Wi-Fi settings. There is one monitor width preference.

Rates use native `UseBits=1`. The display uses decimal bit/s, kbit/s, Mbit/s and Gbit/s or decimal B/s, KB/s, MB/s and GB/s (1 KB = 1,000 bytes). Byte display divides bits by eight. Link rates are reported link capacity, not a speed test or measured Internet bandwidth. Traffic includes LAN activity, not just Internet traffic.

One graph draws IN and OUT overlaid on a single grid (OUT over IN, in the `NetworkInColor` / `NetworkOutColor` of the matching caret and rate). It retains up to 60 valid one-second samples without prefilling. The y axis is automatic: the scale is the largest sample of either direction in the 60-sample window plus 10%, rounded up to a 1-2-5 step of the display units (so bytes mode shows 500.0 KB/s, not 4.0 Mbit/s), never below 1 Mbit/s or 100 KB/s, and is not printed. It rises at once on a spike and falls only when the spike leaves the window, so no trace is ever clipped. The saved `NetworkInCeilingMbps` / `NetworkOutCeilingMbps` no longer affect the meter. A singleton has no invented predecessor or line segment.

## Appearance and geometry

One shared surface holds the two section boxes, the bar row, the live readouts and one combined history at the suite's shared `GraphHeight`. Fonts, colors, borders, section dividers and grid spacing follow [APPEARANCE.md](../APPEARANCE.md). No upstream code or artwork was copied.

`Network.ini` uses two columns when the saved `Columns` is 2 and one for any other value. The saved `PanelHeight` is a minimum, preserved unchanged:

```text
PanelHeightPx = Max(Round(PanelHeight * Scale),
                    Round((402 - 122 * (two columns)) * Scale) + DataBarThicknessPx)
DataBarThicknessPx = Max(1, Round(DataBarThickness * Scale))
```

At scale 1, column width 220 and the default 6 px bar the window is 228x416 at one column and 456x294 at two. The height is the same in every connection state and in every state of the speed test row.

Positions in logical pixels below the panel inset, one column (two columns in brackets): both boxes are 112 high with 18 px rows. The network box starts at Y=30, its rows at Y=32. At one column the section divider is at Y=146 and the this-PC box starts at Y=152 (at two columns it starts at Y=30, beside the first). Then come the divider under the boxes at Y=268 (146), the bar's label at Y=274 (152) and its track at Y=294 (172). The readouts, the speed test row, the divider under it and the graph follow at Y=298, 316, 338 and 344 (176, 194, 216, 222), each shifted by the rendered bar height. The readouts split the content width in half, and a value wider than its half clips.

## Sources, identity and states

Two Net measures, five traffic SysInfo measures and the traffic controller update each second; nine connection SysInfo measures (type, IP, mask, MAC, gateway, DNS, internet status and both link rates) every two seconds; five enabled WiFiStatus measures every five seconds; the connection controller each second. The connection rows read adapter alias, description, GUID, status and state from the traffic bank on the connection bank's ticks (`BankDivider=2`), so the section stays one snapshot. On ticks where neither that bank nor the Wi-Fi measures (`WiFiDivider=5`) updated, the controller keeps its previous view. Both options must equal the measures' `UpdateDivider`, which the tests check. With outside lookups on, a ping measure and a second controller (`Outside.lua`) update each second, and the WebParser measure only on request.

All adapter-scoped sources use `NetworkInterface`. A valid identity needs a usable GUID and matching selector/alias/description. Unsupported aggregate index zero or an invalid pinned name cannot silently present fallback-adapter traffic. Network discards two transition samples, clears history on identity changes/disconnects/missing readings and resets after a wall-clock gap greater than three seconds or clock rollback. Refresh starts a fresh history.

Native measures expose no per-sample freshness/counter-error flag. A zero on an Up interface can mean idle traffic or an unreported failure. The installed Net source's interface-index/count guard warrants transfer checks on high/noncontiguous indexes. Wall-clock gap detection is a presentation precaution, not a native timestamp. [Installed Net source](https://github.com/rainmeter/rainmeter/blob/v4.5.26.3894/Library/MeasureNet.cpp), [selector utility](https://github.com/rainmeter/rainmeter/blob/v4.5.26.3894/Common/NetworkUtil.cpp).

Connection metadata suppresses IP, gateway and link values when identity is invalid or the selected adapter is down, while retaining the known name and MAC. A down or unsampled NIC shows `--` readouts and an empty graph.

### Wi-Fi band and channel

Band is the one value no native measure provides. When a Wi-Fi connection is reported, `Connection.lua` starts the hidden RunCommand measure `MeasureConnectionBandRun` once for that SSID and protocol: `netsh.exe wlan show interfaces`, `State=Hide`, five-second timeout, no timer. `ApplyBand()` reads the matching block's `Band` and `Channel` lines (`Wi-Fi 6 | 5 GHz (36)`); it reads `Band unavailable` without them (before Windows 11 24H2, or a non-English system). The same command runs once more when Wi-Fi is lost, to read a software or hardware radio switch that is off (`Turned off`, English labels only). One query runs at a time, and an answer that arrives after the connection changed is dropped. It never runs with Wi-Fi queries off.

### Wi-Fi source and limitations

Wi-Fi remains a separate WLAN source. Its zero-based enumeration position is not the adapter GUID or alias used by Network, so on a PC with several WLAN devices check the shown SSID. A nonexistent positive index may silently fall back to zero.

Measures begin disabled with safe index zero; Lua validates the query-enabled flag and a digit index from zero through 63 before enabling all five fields with the same index. Invalid settings leave them disabled. The selected list is cached/shared by Rainmeter WiFiStatus; other Wi-Fi skins should use the same index, and such skins may need unloading/reloading after interface/service changes. [WiFiStatus reference](https://github.com/rainmeter/rainmeter-docs/blob/master/source/manual/measures/wifistatus.html), [installed implementation](https://github.com/rainmeter/rainmeter/blob/v4.5.26.3894/Library/MeasureWifiStatus.cpp).

A usable SSID plus recognized PHY or a positive native link rate is required before accepting signal quality. A connected reported **0%** stays a measured zero with zero-width fill; unavailable data shows `--` and no colored fill. Connecting/authenticating states show `Pending`. Queries are separate fields, not an atomic snapshot or freshness guarantee. Quality is Windows' 0–100 percentage, not latency, loss or bandwidth. Radio is the reported Wi-Fi standard, not inferred frequency/channel. [WLAN association fields](https://learn.microsoft.com/en-us/windows/win32/api/wlanapi/ns-wlanapi-wlan_association_attributes).

No hardware, radio off, disconnection, unavailable WLAN service and denied access cannot always be distinguished through native readings. They show an honest unavailable state. Windows 11 24H2 may require desktop-app Location access for current-connection queries; the panel changes no permissions. Native Rainmeter may invoke Windows' prompt/indicator. [Windows Wi-Fi access changes](https://learn.microsoft.com/en-us/windows/win32/nativewifi/wi-fi-access-location-changes).

Native WLAN RX/TX link rates are not displayed; a positive rate only helps confirm a current connection when the PHY is unrecognized. Rainmeter 4.5.26.3894 converts Windows' kbit/s fields to bits/s internally despite the WiFiStatus documentation describing kbit/s. Recheck that behavior before displaying these rates or changing the supported runtime.

## Settings

Open `Parallax\Network\Settings`, `Settings.ini` from the adapter click/context action or independently. It follows the [Global Settings structure](../UTILITY-SETTINGS.md): title/close and shared context/global link, aligned labels and compact shaded fields on a 28 px pitch. Its groups are Traffic display, Outside lookups (**Public IP, provider, ping** Off or On, and **Ping every (s)**, whose arrows step 1, 10, 30, 60 and whose center takes a custom whole number), Wi-Fi source (with **Changing Wi-Fi icon** On or Off), Speed test (**Log CLI results (CSV)** Off or On) and Open and apply (with **Open speed log**).

Settings has its own two-column, 726-logical-pixel layout; on a shorter screen the part below the title and notes scrolls ([tall panels](../UTILITY-SETTINGS.md#tall-panels)). It reads the module user include as literal data so its own width/height cannot mask saved monitor values. Existing custom and unknown keys are preserved. Missing/invalid choices do not cause writes on load; a nonnumeric height shows `Custom`, and its unevaluated literal remains visible only in the settings file.

| Key | Shipped default | Current meaning |
| --- | --- | --- |
| `Columns` | `1` | `2` lays the meter out in two columns; any other value gives one. |
| `NetworkOutsideLookups` | `0` | `1` turns on [outside lookups](#outside-lookups). |
| `NetworkPingSeconds` | `30` | Ping interval, a whole number from 1 to 3600. |
| `NetworkWiFiLevelIcon` | `1` | `0` keeps the full Wi-Fi icon whatever the signal. |
| `NetworkSpeedLog` | `0` | `1` appends each Speedtest CLI result to `Parallax-speedtests.csv`. |
| `PanelHeight` | `236` | Saved minimum; derived content geometry increases the actual height as above. |
| `NetworkInterface` | `Best` | Best, exact adapter alias/description, or positive decimal interface index. |
| `NetworkUnits` | `bits` | Decimal bits/s or decimal bytes/s. Set in the Network settings window or this file; the header no longer toggles it. |
| `NetworkInCeilingMbps` | `100` | Retired: the graph is auto-scaled. Still preserved in the file, with no effect on the meter. |
| `NetworkOutCeilingMbps` | `25` | Retired: as above. |
| `NetworkWiFiEnabled` | `1` | Enable module Wi-Fi queries; does not change the Windows radio. |
| `NetworkWiFiInterface` | `0` | Separate WLAN enumeration position, digits 0–63. |
| `NetworkConnectionColumns` | `1` | Deprecated, preserved and ignored. |
| `NetworkConnectionHeight` | `236` | Deprecated, preserved and ignored. |

Numeric and cyclable fields follow the [shared stepper contract](../UTILITY-SETTINGS.md#numeric-and-cycling-controls): Accent 1 previous/next arrows surround a centered body-colored value. The numeric centers open validated entry. Bits/bytes arrows wrap and its center switches the choice. Wi-Fi querying remains an On/Off toggle, and the adapter selector retains its existing file-editor action; settings does not discover adapters. Passive field backing has no click action. The existing 28 px row pitch, sections and independent geometry remain as described above.

| Numeric field | Arrow behavior | Center input |
| --- | --- | --- |
| Network columns | Decrease/increase by one, stopping at 1 and 2. | Whole number 1 or 2. |
| Minimum height (logical px) | Decrease/increase by one within the editor range. | Positive decimal 0.0001–1,000,000,000, up to four decimals. |
| Ping every (s) | Previous/next of 1, 10, 30, 60. | Whole number 1–3600. |
| WLAN source index | Decrease/increase by one, stopping at 0 and 63. | Whole number 0–63. |

The shared editor's bounded decimal syntax does not narrow the existing file format. Existing finer-precision, wider or positive exponent-form numeric values remain preserved and retain their production semantics. Geometry formulas remain literal `Custom` values in settings. When the current saved value is not representable as supported plain decimal input, clicking its center uses the existing file editor and the status line reads `Edit this custom value in Network.inc.` No numeric helper or invented starting value is used in that case. Unsupported current numeric values are not rewritten merely by opening settings. Arrow limits and numerically unchanged edits cause no write or monitor refresh, including equivalent legacy spellings. Persistent actions reread current saved data, write only their allowlisted key, verify it, and request a refresh of Network only.

Numeric entry launches the existing shared PowerShell/WinForms helper once through RunCommand on an explicit click. It receives canonical range/geometry and initial numeric data, no module key or file path. Its fixed completion action sends a bounded ASCII result to the module controller, which validates numeric syntax, precision and key-specific bounds again. A pending edit blocks further persistent actions; completion rejects changed saved values. Arrows and categorical choices launch no process, and settings collects no telemetry.

The adapter field and **Edit settings file** use the existing Notepad editor, retaining exact custom ceilings/indexes and saved-height formulas. Save, then **Apply saved file** to refresh Network and settings. It does not activate a closed monitor. **Show Network**, Global Settings and Close are navigation actions without writes; Close leaves Network running. No standalone Connection options or commands remain.

There is no saved visibility choice to collapse: disabling Wi-Fi queries reads `Details off` and `--` for signal. A `Network.inc` saved by an older release lacks the three newer keys and gets their defaults. Settings uses `Update=-1` with no collection work.

Numeric selector zero, signed/fractional/exponential selector syntax and indexes outside the positive signed 32-bit range are unsupported. Numeric aliases are interpreted as indexes by native Rainmeter. Prefer a unique alias when descriptions collide; indexes can change after hardware changes.

## Migration and integration

`Network/Connection/Connection.ini` is retained only as a compatibility route for old shortcuts. It has `Update=-1`, no measures and a transparent one-pixel bounds meter; on load it activates the canonical Network config and deactivates itself. It must not be advertised as a second utility or included as a standalone visual-preview target.

Network retains existing `Columns`, `PanelHeight`, adapter, units, ceilings and Wi-Fi choices. Legacy Connection geometry keys remain byte-for-byte values in the user include and are never rewritten by the merged UI. No runtime history migrates or persists.

The shared integration owner should expose only Network and Network Settings in navigation/utility indexes, retaining the redirect for compatibility. Distribution must preserve `User/Network.inc` and exclude module `Tests/` and `QA/` trees. No shared integration files were changed by this module task.

## Dependencies

Maintain this list whenever implemented runtimes, providers, helpers or assets change, including unavailable-feature behavior. See the [suite dependency index](../DEPENDENCIES.md), [provider constraints](../PROVIDERS.md) and [packaging requirements](../PACKAGING.md). Planned integrations below are not installed dependencies.

| Component | Classification and lifecycle | Feature, fallback and setup |
| --- | --- | --- |
| Windows and existing Rainmeter | Required, separately installed. Windows 10/11 is the suite target; tested runtime is 4.5.26.3894. | Hosts the skin, native meters and Lua. No installer or standalone executable is bundled; tests do not establish every OS/version combination. |
| Native NetIn/NetOut and SysInfo | Supplied by Rainmeter. Traffic bank at 1 s (its five identity measures also serve the connection rows), connection bank at 2 s as detailed above. | Traffic, identity/state, addressing and link rates. Invalid identity suppresses selected-adapter values; missing values remain unavailable, with native freshness limitations. |
| Native WiFiStatus and Windows WLAN capabilities/access | Supplied by Rainmeter; five validated, enabled queries every 5 s. Wi-Fi hardware/service/access are conditional. | SSID, signal, level icon and protocol; link rates only help confirm a connection. Missing/off/disconnected/denied states stay explicit. No additional plugin. |
| Core.lua, Network.lua, ConnectionCore.lua, Connection.lua, and Outside.lua with outside lookups on | Bundled original Lua, inside Rainmeter; presentation controllers every 1 s. | Identity, formatting, memory-only graph history, the opt-in speed test CSV and display. Required files. No external polling helper. |
| Settings.lua, SettingsMeters.inc and shared utility styles/note | Bundled original source; load/user actions only, Update=-1. | Literal saved choices, allowlisted verified writes and scoped navigation. Legacy redirect adds no measures/provider. |
| Native RunCommand and Windows `netsh.exe` | Rainmeter-supplied plugin and an inbox Windows tool. One hidden launch per Wi-Fi connection (SSID or protocol change) and one per loss of Wi-Fi; none on a wired-only link, no timer. | Band and channel, and a radio that is off. Without it the line reads `Band unavailable` and the radio reads `Not connected`. |
| Rainmeter's built-in WebParser and `ipwho.is` | Optional, only with outside lookups On (default Off). A third-party web service, no account or key; it sees the public IP address. Its terms and rate limits have not been reviewed. | Public IP and Provider. Offline, refused or unreadable answers read `--`. |
| Rainmeter's bundled Ping plugin (`PingPlugin`) and `1.1.1.1` | Optional, only with outside lookups On. One ping every `NetworkPingSeconds`. | Ping. A timeout reads `--`. |
| Numeric settings helper (bundled Windows PowerShell 5.1 and WinForms script) | One process only when a numeric center is clicked; no installation or polling. | Validated numeric input. Missing helper or runtime affects numeric entry; arrows, file editing and telemetry are separate. The helper writes no files. |
| Shared includes/user files, IBM Plex Sans, original Shape icons, and Lucide phone and connection icons redrawn as Shapes (ISC licence retained) | Bundled appearance/assets, loaded privately with the skin. | Retain the [font notice](../../Skins/Parallax/@Resources/Licenses/NOTICE.txt) and [SIL OFL](../../Skins/Parallax/@Resources/Licenses/IBM-Plex-OFL.txt). No system font installation or icon download. |
| Notepad and Windows ms-settings:network-wifi handler | On-demand Windows UI actions only. | File editing and Windows Wi-Fi settings. Missing handlers affect shortcuts, not telemetry. |
| `Parallax\Idle` input-idle coordinator (built-in SysInfo `IDLE_TIME`), through `@Resources/Idle/Hook.inc` and `StandDown.lua` | Optional bundled suite component, only while Global Settings **Idle pause** is 5, 10 or 30 minutes (default Off). | After that long without keyboard or mouse input Network freezes (see [Idle pause](#idle-pause)). Off loads a comment-only include. A missing coordinator, or one silent for 3 minutes, leaves or returns the skin live. |
| Automatic update check: Rainmeter's built-in WebParser and the bundled `@Resources/Update/Hook1.inc` (`Update.lua`, `Feed.inc`, `State.inc`, `Version.inc`) | Optional bundled suite component, on by default: Global Settings **Updates** > **Auto check** Daily (`UpdateCheck=1`). Off loads the comment-only `Hook0.inc`. | About once a day, one request for the release feed on github.com, made by whichever loaded utility finds the check due (60 s after a load, then an hourly `[!Delay]` look); a newer release opens the `Parallax\Update` prompt. No meter, process or plugin; offline and failed checks are recorded quietly and retried after an hour. See [Updates](../UPDATES.md). |
| Ookla Speedtest CLI (`speedtest` on PATH) and the bundled RunCommand plugin | Optional, not bundled; the user installs it and accepts Ookla's license. One hidden run per click, none on a timer. Its license limits use (personal, non-commercial; not reviewed here). | The row falls back to the browser. |
| `www.speedtest.net` and the default web browser | Optional, only after a failed CLI run, or on **Test on web** or **Get Speedtest CLI** in Network Settings. A third-party web site with its own terms and privacy rules (not reviewed); no account or key. | The test itself runs in the browser. Without a browser or internet the meter still records whatever the adapter carries for 90 s. |
| Accounts or installs | None. | No credentials are needed. |

Economy mode preserves the native/controller intervals. On-demand developer tests/QA also use PowerShell 5.1 and an existing Rainmeter installation; their generated artifacts are not distributed. The numeric editor's separate on-click runtime use is listed above.

## Idle pause

With Global Settings **Idle pause** on (5, 10 or 30 minutes; default Off), Network pauses after that long without keyboard or mouse input ([shared design](../ARCHITECTURE.md#idle-stand-down)).

- **While paused:** the IN and OUT readouts are hidden and **Paused (idle)** takes their row (the title row keeps the title, and the gear still follows the hover; the signal value in its spot is hidden while paused). The histories, connection rows and speed test row stay visible, frozen at the pause; its periodic measures (NetIn/NetOut, SysInfo, WiFiStatus and both controllers) are paused and every repainting meter sits at UpdateDivider -1.
- **On the first input:** measures update before anything is shown. NetIn/NetOut report the bytes accumulated over the whole pause on their first update, so `Core.lua` treats the paused time as a clock gap (more than 3 s): the history restarts and the next two samples read **sampling...** before 1 s samples resume. No pause-long delta is ever shown as a rate. No controller call is needed.
- **Still running while paused:** the skin's 1 s timer and, because Network loads SysInfo and Net measures, Rainmeter's own per-tick network interface table read (`GetIfTable2`, about 2 ms a second here); the measures with DynamicVariables still re-read their options each tick while paused (Rainmeter re-reads a paused measure's dynamic options). A deeper stand-down that unloads them is a possible later option.

Checks: `Tests/Suite.lua` 30 passed offline (new: a 4, 300 or 1800 s pause shows sampling... for two ticks, restarts history, then valid samples); `@Resources/Idle/tests/Test-IdleStandDown.ps1 -Skin Network` (isolated: paused 0.77 s after the idle signal with 39/39 meters at divider -1 and 20 paused measures constant; resumed with every divider equal to its snapshot; status after resume: sampling..., then 1 s samples 1.0 s later; reload while paused re-entered; watchdog 7.8 s; clean logs at 220/1 and 180/0.75 with fonts 12/10/10). One earlier run reported one failed check during nine Windows display re-detection events; the re-run passed all 14 checks of the full case.

## Validation

**Speed test row, Rainmeter 4.5.28.3936, isolated instances only.** `Tests/Run-Tests.ps1` 42/42: the three row states, peaks, skipped samples, adapter change, one open per test with a mocked `SKIN:Bang`, and identical live rates, 60-sample history and graph with and without a recording. `QA/Run-UnifiedSmoke.ps1` includes simulated testing and finished states that check the row text and an unchanged window height; default typography passes 69 cases at each column width (`-ColumnWidths 180`, then `220`). Both widths in one default-typography run, and on this PC sometimes one width, can end short of reports inside the runner's 60 s limit. No browser was opened and no real speed test was run; the click on the row has not been tried with a real pointer.

**CLI test, Rainmeter 4.5.28.3936, isolated instances only.** `Tests/Run-Tests.ps1` 53/53 with a mocked process, `Run-SettingsTests.ps1` 52/52, and `QA/Run-SettingsSmoke.ps1` (3 layouts, including the log switch). One real logged run wrote the header and one line. **Open speed log** has not been clicked natively. With CLI terms already accepted, real runs through RunCommand went from `Testing` to a result; a second click ended `speedtest.exe`, and three quick clicks still finished with a result. `QA/Run-UnifiedSmoke.ps1` passes 69 cases at each column width (180 and 220, default typography). Not checked: real unaccepted-terms output (the row matches `license` or `gdpr`), the 120 s timeout, a console flash and a physical click.

**Play button and missing CLI (2027-01-02, same Rainmeter, isolated instances).** `Tests/Run-Tests.ps1` 56/56, `Run-SettingsTests.ps1` 54/54, connection tests 68/68, `QA/Run-SettingsSmoke.ps1` and `Run-UnifiedSmoke.ps1` at 180 and 220 (the 180 width ran out of time three times before a clean run of all 69 cases). With the program name replaced by one that does not exist and the site launch replaced by a log line, at 75% and 100% the row read **CLI missing / Open setup**, the next click loaded Network Settings and **Test on web** started the recording; captures showed the resting, filled and stop icons. That run found that alpha.22 judged a finished run by a stale measure value, so a missing CLI read **Test failed**. Scroll checks: [tall panels](../UTILITY-SETTINGS.md#tall-panels). Not checked: a hand hover and click, a PC without the CLI, and the two download and web buttons opening a real browser.

**Steady panel (twelve rows, two columns, outside lookups), Rainmeter 4.5.28.3936, isolated instances only.** `Tests/Run-ConnectionTests.ps1` 68/68 and `Tests/Run-Tests.ps1` 32/32. `QA/Run-UnifiedSmoke.ps1 -Capture` passes 71 cases with 91 glyph probes each: one and two columns at widths 180/220 and all five scales, and simulated states (Wi-Fi strong and weak, joining, not connected, radio off, queries off, Ethernet, other adapter, disconnected, lookups on), with no Rainmeter errors. The simulated states replace native measures in a staged copy; lookups use a local answer file and a ping to this PC, and the radio state a text file in place of `netsh`. Not verified: real Wi-Fi, a real radio switched off, a real request to `ipwho.is` or ping to `1.1.1.1`, what Windows' internet cache holds after a real request, the hover on a long IPv6 address with a real pointer, and CPU cost. The two-section split reran the unified smoke (71 cases) and the suites above. Entries below are earlier and describe earlier layouts.

**Per-tick redundancy removed, 2026-10-22 (performance review NET-03 low-risk subset, phase A6).** Four commits with no owner-visible change: (1) the five duplicated connection identity SysInfo measures are removed and identity is read from the traffic bank on the connection bank's ticks (see [Sources](#sources-identity-and-states)), dropping five dynamic option re-reads per two seconds, about 2.5 `GetBestInterface` calls a second with the `Best` selector; (2) the connection controller skips ticks where neither its SysInfo bank nor the enabled Wi-Fi measures updated: with Wi-Fi on it does its work on 6 of every 10 ticks (0, 2, 4, 5, 6, 8) and skips 4, and with Wi-Fi off it skips every odd tick. The review proposed `UpdateDivider=2` on the controller instead; that would delay Wi-Fi rows by up to one second, so it was not used. (3) `MeterConnectionSignalBar`, `MeterNetworkInGraph` and `MeterNetworkOutGraph` no longer set `DynamicVariables=1`; the controllers' `!SetOption` still forces a one-shot re-read on each change, so the signal bar stops rebuilding every second (the graphs still rebuild while History changes, as in the normal Up state); (4) the title, IN/OUT and six connection row labels use `UpdateDivider=-1` (the 1 Hz redraw still repaints them). Not applied: NET-01/NET-02 (they change freshness), the optional medium-risk narrowing of dynamic `Best` re-resolution (needs a route/adapter-switch test that was not run), and removing `DynamicWindowSize`. Expected saving is tens to a few hundred microseconds per tick, unmeasured here.

Validation on **Rainmeter 4.5.28.3936** in isolated instances: `Tests/Run-Tests.ps1` 29/29 (new: static shapes rebuild only on change; static labels idle and are never written or named by a controller), `Tests/Run-ConnectionTests.ps1` 35/35 (new: duplicates absent, bank and Wi-Fi dividers equal the measures, a renamed adapter appears only on the next bank tick, the exact work schedule with Wi-Fi on and off, a Wi-Fi change on an odd tick appears on that tick, the measure value is kept on skipped ticks), `Tests/Run-SettingsTests.ps1` 45/45. `QA/Run-UnifiedSmoke.ps1 -Capture` passes 30/30 cases with 113 glyph probes each and the legacy redirect, with zero Rainmeter errors; its provider-count check now expects 11 SysInfo and 20 measures. The inspected captures (`QA/unified-run-65ab1c06d5dd4256867a9e2dbe9d3a6c/Captures`) draw both histories, the signal track and all nine static labels. A `tools/Preview-Parallax.ps1 -Modules Network` capture compared numerically with a 916c9ab baseline differs only in the IN/OUT rate text and the newest graph columns. Not verified: CPU effect (not benchmarked here), behaviour with Wi-Fi hardware present (this machine reports Wi-Fi unavailable; the Wi-Fi tick schedule is covered by the mocked controller tests), and a live adapter or route change.

The numeric/cycling controller revision passes **47/47 isolated Rainmeter tests**. Coverage includes both arrow directions, integer/decimal limits, no wrapping for numeric controls, no write/refresh on unchanged choices, strict protocol/range/precision validation, cancellation, single-use completion, pending-action blocking and rejection after a saved key changes. Existing valid numeric spelling is preserved on equivalent edits; an explicit valid replacement can repair previously invalid source syntax. Legacy expressions and unsupported current decimals use the file-editor fallback, with no helper seed or automatic rewrite. Independent read-only review found no actionable issue in the final controller, entrypoint or meter actions.

Focused stepper native QA passes **3 layouts, 321 intrinsic glyph checks, 31 control/persistence checks and 7 typed-input cases**. Layouts cover width 180/scale 0.75/maximum typography, width 220/scale 1/default typography, and width 220/scale 1/maximum typography, with 107 glyph probes each. Arrow, frame, value and associated label actions retain clear bounds and their shared color roles. A one-physical-pixel tolerance applies only to centered arrow hit bounds versus the passive backing because Rainmeter rounds their positions and dimensions separately; glyph fit, adjacent hit separation and panel/window bounds remain strict. Wi-Fi query-off controls remain accessible, and the passive stepper backing has no action. There are no saved visibility-controlled details to collapse.

The real RunCommand path and shared helper's hidden native WinForms controls exercise valid columns, fractional height, graph ceiling and WLAN-index entry, invalid entry followed by Escape, cancellation and unchanged acceptance. Replay rejection, pending-action blocking, exact Network refreshes, inactive Apply, navigation, unrelated preferences and legacy keys all pass. Closing Settings terminates its verified own PowerShell child in under 3,000 ms while a delayed input is pending, preserving saved preferences and other isolated observer windows. No Rainmeter errors occurred. Test-only instrumentation replaces the copied helper's `ShowDialog` boundary to invoke its real hidden HWND/event handlers; it does not claim displayed-overlay focus, desktop input, provider accuracy or mixed-DPI behavior. The shared helper remains unmodified in production, with SHA256 `6FFC3A1B0E9D373B9317B948F8A1F5B18D9B1277E45C5A66BF83EADFF617631B`.

Final stepper evidence is under `@Resources/Modules/Network/QA/settings-run-54b5c5607233468fb1f1bc5567ebabab/`, including `run-report.json` and `source-agreement.json`. Production controller/meters/shared-source hashes match the tested copies. Both `Captures/NetworkSettings-width180-scale0.75-maximum.png` and `Captures/NetworkSettings-width220-scale1-default.png` were inspected and are clear; these use explicit test appearance preferences. Static validation after the production changes again passed 22 configs and 83 INI/includes with zero errors or warnings. No main-monitor geometry, user preferences or live Rainmeter configuration changed in this settings-control revision.

After the merge, the original production logic suites pass **27 Network tests** and **33 connection tests**. Duplicate adapter output and obsolete companion width persistence were removed from controllers and their target assertions. History, native-data handling, unit/Columns persistence and known-zero versus unavailable signal fixtures remain covered. These execute inside isolated installed Rainmeter, with no live settings changes.

Before the stepper conversion, the merged settings controller passed **30/30 tests**, preserving custom values, inactive-monitor behavior and the deprecated companion keys. Its merge-era native QA passed **20/20 layouts and 1,600 intrinsic glyph checks** at widths 180/220, all five supported scales and default/maximum typography. Actual units/Wi-Fi/index saves refreshed only Network; Global navigation, active/inactive Apply, Show Network and independent Close passed against isolated observer targets. The inert legacy Connection observer was never refreshed, and unrelated/module/global settings remained preserved. No Rainmeter errors occurred. These earlier checks validate the merged editor's routing/lifecycle, not the subsequently added numeric input controls.

Merge-era settings captures were inspected under `@Resources/Modules/Network/QA/settings-run-6bce1a332292490b81d7b7c0ada31b4a/Captures/`: `NetworkSettings-width180-scale0.75-maximum.png` and `NetworkSettings-width220-scale2-maximum.png`. These use explicit test preferences. The default-width/scale settings window remains 456×606; the narrow 75% window is 282×455.

The combined monitor passes **30/30 native cases and 3,390 intrinsic glyph checks**: 29 layout/state/bar cases plus the actual canonical legacy redirect, with 113 glyph probes per case. Coverage includes widths 180/220, all five supported scales, one/two columns, maximum typography and 4 px borders/dividers; representative 1, 2.5, 6 and 12 logical-pixel bar heights; invalid NIC, disabled Wi-Fi queries and malformed WLAN index. Checks cover connection/traffic offsets, graph/grid bounds, valid multi-point history paths, single-sample suppression, one header/panel and legacy geometry ignored while preserved. The real old entrypoint activates Network and deactivates its own one-pixel window, leaving exactly one combined monitor. No preferences were written and no Rainmeter errors occurred. Source hashes matched the isolated tested copies.

Current monitor evidence is under `@Resources/Modules/Network/QA/unified-run-055592b24bfc43b5bf81fa3f0f9c15b6/`. Inspected captures are `Captures/Network-combined-width180-scale0.75-maximum.png` (141×359) and `Captures/Network-combined-width220-scale1-maximum.png` (228×478). Wi-Fi was unavailable on the test machine and its fill stayed hidden. These two captures each show one valid traffic sample after startup/gap resets, so no line is drawn; other matrix cases exercised multi-point histories. They use explicit test appearance preferences and are not evidence of real WLAN accuracy. Pre-merge separate-panel captures are historical.

`QA/Run-UnifiedSmoke.ps1` is the current monitor harness. The old `Run-Smoke.ps1` and `Run-ConnectionSmoke.ps1` commands forward to it. The final shared static validator passed 22 configs and 83 INI/includes with zero errors or warnings. These checks establish tested layout, routing and state handling; transfer accuracy, mixed-monitor DPI and sustained performance remain separate acceptance work.

Decimal byte units, 2026-10-10: bytes mode now divides by 1,000 per step and shows B/s, KB/s, MB/s, GB/s and TB/s. It previously divided by 1,024 and showed KiB/s, MiB/s, GiB/s and TiB/s. Bits mode is unchanged. `Tests/Run-Tests.ps1` passes 27/27 (8,000,000 bits/s reads `1.0 MB/s`) and `Tests/Run-SettingsTests.ps1` passes 47/47, including the decimal-bytes tooltip. The unified glyph-width harness now probes `1023.9 GB/s`; it was not re-run for this label-only change.

Tooltip removal, 2026-10-18: tooltips were removed suite-wide for load cost (about 40 ms of skin load per `ToolTipText` meter) and the owner's preference. Network and its settings set no static or runtime tooltip; visible text is unchanged. Details shown only in tooltips are no longer displayed: full clipped names, the monitor's Wi-Fi source index, Wi-Fi link rates and diagnostic guidance, the link type of a `Lower layer down` adapter, and specific settings read/verify errors. The suites drop tooltip assertions and reject controller tooltips; settings now has 45 tests. They and native QA were not re-run for this change; the shared static validator reports no Network issues.

## Remaining acceptance and extensions

- Compare real transfer rates with Windows/another source, including high/noncontiguous interface indexes, reconnects and suspend/resume.
- On actual WLAN, compare SSID/quality/radio and exercise valid weak signal, pending/disconnect states and access denial without disrupting the user's session merely for a test.
- Inspect long names/addresses, mixed-monitor DPI, supported widths/scales, transparency/snapping and sustained CPU/memory cost before release.
- A native adapter-selection list and optional per-process attribution remain future proposals, with explicit provider/privilege/cost design. No process tracing, packet capture or mandatory service is implemented.

## Originality and primary references

All module production code and visual geometry are original Parallax work. ModernGadgets is visual inspiration only; none of its code or assets were imported.

- [Native Net options](https://github.com/rainmeter/rainmeter-docs/blob/master/source/manual/measures/net.html).
- [Native SysInfo options](https://github.com/rainmeter/rainmeter-docs/blob/master/source/manual/measures/sysinfo.html).
- [Shape path syntax](https://github.com/rainmeter/rainmeter-docs/blob/master/source/manual/meters/shape/index.html).
- [Lua lifecycle, measure and meter API](https://github.com/rainmeter/rainmeter-docs/blob/master/source/manual/lua-scripting/index.html).
