#requires -Version 5.1
# Trial code (not shipped): a minimal "remote control" client for YouTube's
# unofficial Lounge API. Written from public protocol notes; see README.md.
# Importing this module does not touch the network.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security

$script:ApiBase = 'https://www.youtube.com/api/lounge'
$script:RemoteName = 'Parallax trial'
$script:Secrets = New-Object 'System.Collections.Generic.List[string]'
# Property names whose values never reach the console or a log.
$script:SensitiveName = '(?i)token|secret|credential|cookie|auth|gsession|^sid$|^sessionid$|^transportid$|screen_?ids?$|loungeid|^id$|device_?id|pairing_?code|obfuscated|gaia|account|e-?mail|avatar|^user$|username|^owner|^ctt$|^cpn$|^params$|player_?params'

# ---------------------------------------------------------------- storage

function Get-TrialRoot {
    if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not set.' }
    return (Join-Path $env:LOCALAPPDATA 'Parallax\Trials\YouTube')
}

function Get-TrialLogPath {
    param([Parameter(Mandatory)][string]$Prefix, [string]$Root = (Get-TrialRoot))
    $folder = Join-Path $Root 'logs'
    $null = New-Item -ItemType Directory -Force -Path $folder
    return (Join-Path $folder ('{0}-{1}.jsonl' -f $Prefix, (Get-Date -Format 'yyyyMMdd-HHmmss-fff')))
}

function Register-TrialSecret {
    param([string]$Value)
    if ($Value -and $Value.Length -ge 6 -and -not $script:Secrets.Contains($Value)) { $script:Secrets.Add($Value) }
}

function Hide-TrialSecret {
    param([string]$Text)
    if (-not $Text) { return $Text }
    foreach ($secret in $script:Secrets) {
        $Text = $Text.Replace($secret, '[redacted]')
        $Text = $Text.Replace([Uri]::EscapeDataString($secret), '[redacted]')
    }
    return $Text
}

function ConvertTo-Protected([string]$Text) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
    $sealed = [Security.Cryptography.ProtectedData]::Protect($bytes, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
    return [Convert]::ToBase64String($sealed)
}

function ConvertFrom-Protected([string]$Sealed) {
    $bytes = [Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($Sealed), $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
    return [Text.Encoding]::UTF8.GetString($bytes)
}

function Get-PairingPath([string]$Root, [bool]$Cast) {
    # Two stores: the TV-code pairing and the cast-session pairing.
    $name = if ($Cast) { 'cast-pairing.json' } else { 'pairing.json' }
    return (Join-Path $Root $name)
}

function Save-TvPairing {
    param([Parameter(Mandatory)]$Pairing, [string]$Root = (Get-TrialRoot))
    $null = New-Item -ItemType Directory -Force -Path $Root
    $record = [ordered]@{
        name        = $Pairing.Name
        pairedAt    = $Pairing.PairedAt
        deviceId    = $Pairing.DeviceId
        screenId    = ConvertTo-Protected $Pairing.ScreenId
        loungeToken = ConvertTo-Protected $Pairing.LoungeToken
    }
    [IO.File]::WriteAllText((Get-PairingPath $Root ([bool]$Pairing.Cast)), (ConvertTo-Json -InputObject $record))
}

function Read-TvPairing {
    param([string]$Root = (Get-TrialRoot), [switch]$Cast)
    $path = Get-PairingPath $Root ([bool]$Cast)
    if (-not (Test-Path -LiteralPath $path)) {
        if ($Cast) { throw 'No cast session is paired. Run Pair-Cast.ps1 first.' }
        throw 'No TV is paired. Run Pair-Tv.ps1 first.'
    }
    $record = ConvertFrom-Json ([IO.File]::ReadAllText($path))
    $pairing = [pscustomobject]@{
        Name        = $record.name
        PairedAt    = $record.pairedAt
        DeviceId    = $record.deviceId
        ScreenId    = ConvertFrom-Protected $record.screenId
        LoungeToken = ConvertFrom-Protected $record.loungeToken
        Cast        = [bool]$Cast
    }
    Register-TrialSecret $pairing.ScreenId
    Register-TrialSecret $pairing.LoungeToken
    return $pairing
}

function Remove-TvPairing {
    param([string]$Root = (Get-TrialRoot), [switch]$Cast)
    $path = Get-PairingPath $Root ([bool]$Cast)
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path; return $true }
    return $false
}

# ---------------------------------------------------------------- redaction

function Protect-TrialValue {
    param($Value, [string]$Name = '')
    if ($Name -and $Name -match $script:SensitiveName) { return '[redacted]' }
    if ($null -eq $Value) { return $null }
    if ($Value -is [string]) {
        $trimmed = $Value.Trim()
        # Some fields (device lists) are JSON inside a string: look inside.
        if ($trimmed.StartsWith('{') -or $trimmed.StartsWith('[')) {
            $wrapped = $null
            try { $wrapped = ConvertFrom-Json ('{"v":' + $trimmed + '}') } catch { $wrapped = $null }
            if ($null -ne $wrapped) {
                $inner = Protect-TrialValue $wrapped.v
                return (ConvertTo-Json -InputObject $inner -Depth 20 -Compress)
            }
        }
        return (Hide-TrialSecret $Value)
    }
    if ($Value.GetType().FullName -eq 'System.Management.Automation.PSCustomObject') {
        $copy = [ordered]@{}
        foreach ($property in $Value.PSObject.Properties) { $copy[$property.Name] = Protect-TrialValue $property.Value $property.Name }
        return $copy
    }
    if ($Value -is [Collections.IDictionary]) {
        $copy = [ordered]@{}
        foreach ($key in @($Value.Keys)) { $copy[$key] = Protect-TrialValue $Value[$key] ([string]$key) }
        return $copy
    }
    if ($Value -is [Collections.IEnumerable]) {
        $list = New-Object 'System.Collections.Generic.List[object]'
        foreach ($item in $Value) { $list.Add((Protect-TrialValue $item)) }
        return , $list.ToArray()
    }
    return $Value
}

function Write-TrialLog {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)]$Record)
    $line = ConvertTo-Json -InputObject $Record -Depth 20 -Compress
    [IO.File]::AppendAllText($Path, (Hide-TrialSecret $line) + "`r`n")
}

function Get-LoungeEventRecord {
    # The redacted form of one event, as logged and printed.
    param([Parameter(Mandatory)]$LoungeEvent)
    # 'c' carries the session id and 'S' the gsessionid as bare values.
    if ($LoungeEvent.Name -ceq 'c' -or $LoungeEvent.Name -ceq 'S') {
        $data = [object[]]@('[redacted]')
    } else {
        $list = New-Object 'System.Collections.Generic.List[object]'
        foreach ($item in $LoungeEvent.Data) { $list.Add((Protect-TrialValue $item)) }
        $data = $list.ToArray()
    }
    return [ordered]@{
        time = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff')
        aid  = $LoungeEvent.Id
        name = $LoungeEvent.Name
        data = $data
    }
}

function Get-PlayerStateName {
    param($State)
    switch ([string]$State) {
        '-1' { 'stopped' }
        '0' { 'buffering' }
        '1' { 'playing' }
        '2' { 'paused' }
        '3' { 'starting' }
        '5' { 'cued' }
        '1081' { 'ad' }
        default { 'unknown' }
    }
}

function Format-LoungeEvent {
    # One console line: the raw event name and every field name with its value.
    param([Parameter(Mandatory)]$Record)
    $parts = New-Object 'System.Collections.Generic.List[string]'
    foreach ($item in $Record.data) {
        if ($item -is [Collections.IDictionary]) {
            foreach ($key in @($item.Keys)) {
                $text = [string]$item[$key]
                if ($item[$key] -is [Collections.IEnumerable] -and $item[$key] -isnot [string]) { $text = ConvertTo-Json -InputObject $item[$key] -Depth 20 -Compress }
                if ($text.Length -gt 90) { $text = $text.Substring(0, 90) + '...(' + $text.Length + ' chars)' }
                if ($key -eq 'state') { $text = '{0}({1})' -f $text, (Get-PlayerStateName $item[$key]) }
                $parts.Add("$key=$text")
            }
        } else {
            $text = ConvertTo-Json -InputObject $item -Depth 20 -Compress
            if ($text.Length -gt 90) { $text = $text.Substring(0, 90) + '...' }
            $parts.Add($text)
        }
    }
    return ('{0}  {1}  {2}' -f $Record.time.Substring(11, 8), $Record.name, ($parts -join ' '))
}

# ---------------------------------------------------------------- framing

function New-LoungeParser {
    return [pscustomobject]@{ Buffer = New-Object System.Text.StringBuilder }
}

function Add-LoungeText {
    # The stream is "<length>\n<length characters of JSON>" repeated. Feed any
    # slice of it; emits one object per complete event.
    param([Parameter(Mandatory)]$Parser, [AllowEmptyString()][string]$Text)
    $buffer = $Parser.Buffer
    $null = $buffer.Append($Text)
    while ($buffer.Length -gt 0) {
        $all = $buffer.ToString()
        $newline = $all.IndexOf("`n")
        if ($newline -lt 0) { break }
        $head = $all.Substring(0, $newline).Trim()
        if ($head.Length -eq 0) { $null = $buffer.Remove(0, $newline + 1); continue }
        $length = 0
        if (-not [int]::TryParse($head, [ref]$length) -or $length -lt 0 -or $length -gt 4MB) {
            $null = $buffer.Clear()
            throw "Unexpected framing: a length line was expected, got $($head.Length) other characters."
        }
        if ($all.Length - $newline - 1 -lt $length) { break }
        $chunk = $all.Substring($newline + 1, $length)
        $null = $buffer.Remove(0, $newline + 1 + $length)
        # Wrapped so a one-element array stays an array.
        $items = (ConvertFrom-Json ('{"v":' + $chunk + '}')).v
        foreach ($item in $items) {
            $body = @($item[1])
            $data = New-Object 'System.Collections.Generic.List[object]'
            for ($i = 1; $i -lt $body.Count; $i++) { $data.Add($body[$i]) }
            [pscustomobject]@{ Id = $item[0]; Name = [string]$body[0]; Data = $data.ToArray() }
        }
    }
}

# ---------------------------------------------------------------- requests

function ConvertTo-FormText {
    param([Parameter(Mandatory)][Collections.IDictionary]$Fields)
    $pairs = foreach ($key in @($Fields.Keys)) { '{0}={1}' -f [Uri]::EscapeDataString([string]$key), [Uri]::EscapeDataString([string]$Fields[$key]) }
    return ($pairs -join '&')
}

function New-LoungeSession {
    param([Parameter(Mandatory)]$Pairing)
    return [pscustomobject]@{
        Pairing  = $Pairing
        Sid      = $null
        GSession = $null
        LastAid  = $null
        Offset   = 1
    }
}

function Update-LoungeSession {
    param([Parameter(Mandatory)]$Session, [Parameter(Mandatory)]$LoungeEvent)
    $Session.LastAid = $LoungeEvent.Id
    if ($LoungeEvent.Data.Count -lt 1) { return }
    if ($LoungeEvent.Name -ceq 'c') { $Session.Sid = [string]$LoungeEvent.Data[0]; Register-TrialSecret $Session.Sid }
    if ($LoungeEvent.Name -ceq 'S') { $Session.GSession = [string]$LoungeEvent.Data[0]; Register-TrialSecret $Session.GSession }
}

function Get-LoungeBindRequest {
    param([Parameter(Mandatory)]$Session)
    $body = [ordered]@{
        app           = 'web'
        'mdx-version' = '3'
        name          = $script:RemoteName
        id            = $Session.Pairing.DeviceId
        device        = 'REMOTE_CONTROL'
        capabilities  = 'que,dsdtr,atp,vsp'
        magnaKey      = 'cloudPairedDevice'
        ui            = 'false'
        deviceContext = 'user_agent=dunno&window_width_points=&window_height_points=&os_name=windows&ms='
        theme         = 'cl'
        loungeIdToken = $Session.Pairing.LoungeToken
    }
    return [pscustomobject]@{
        Method = 'POST'
        Url    = "$script:ApiBase/bc/bind?RID=1&VER=8&CVER=1&auth_failure_option=send_error"
        Body   = (ConvertTo-FormText $body)
    }
}

function Get-LoungeCommonQuery {
    param([Parameter(Mandatory)]$Session)
    $query = [ordered]@{
        name          = $script:RemoteName
        loungeIdToken = $Session.Pairing.LoungeToken
        SID           = $Session.Sid
        gsessionid    = $Session.GSession
        device        = 'REMOTE_CONTROL'
        app           = 'youtube-desktop'
        VER           = '8'
        v             = '2'
    }
    if ($null -ne $Session.LastAid) { $query['AID'] = $Session.LastAid }
    return $query
}

function Get-LoungeSubscribeRequest {
    param([Parameter(Mandatory)]$Session)
    $query = Get-LoungeCommonQuery $Session
    $query['RID'] = 'rpc'
    $query['CI'] = '0'
    $query['TYPE'] = 'xmlhttp'
    return [pscustomobject]@{ Method = 'GET'; Url = "$script:ApiBase/bc/bind?" + (ConvertTo-FormText $query); Body = $null }
}

function Get-LoungeCommandRequest {
    param(
        [Parameter(Mandatory)]$Session,
        [Parameter(Mandatory)][ValidateSet('play', 'pause', 'next', 'setPlaylist', 'getNowPlaying')][string]$Name,
        [Collections.IDictionary]$Arguments = @{}
    )
    $offset = $Session.Offset
    $Session.Offset = $offset + 1
    $query = Get-LoungeCommonQuery $Session
    $query['RID'] = $Session.Offset
    $body = [ordered]@{ count = '1'; ofs = $offset; 'req0__sc' = $Name }
    foreach ($key in @($Arguments.Keys)) { $body["req0_$key"] = $Arguments[$key] }
    return [pscustomobject]@{ Method = 'POST'; Url = "$script:ApiBase/bc/bind?" + (ConvertTo-FormText $query); Body = (ConvertTo-FormText $body) }
}

function Get-LoungeTerminateRequest {
    param([Parameter(Mandatory)]$Session)
    $Session.Offset = $Session.Offset + 1
    $query = Get-LoungeCommonQuery $Session
    $query['CVER'] = '1'
    $query['RID'] = $Session.Offset
    $query['auth_failure_option'] = 'send_error'
    $body = [ordered]@{ ui = ''; TYPE = 'terminate'; clientDisconnectReason = 'MDX_SESSION_DISCONNECT_REASON_DISCONNECTED_BY_USER' }
    return [pscustomobject]@{ Method = 'POST'; Url = "$script:ApiBase/bc/bind?" + (ConvertTo-FormText $query); Body = (ConvertTo-FormText $body) }
}

# ---------------------------------------------------------------- network

function New-WebRequestObject {
    param([Parameter(Mandatory)]$Request, [string]$Token, [int]$TimeoutSeconds = 20)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    [Net.ServicePointManager]::Expect100Continue = $false
    $web = [Net.HttpWebRequest][Net.WebRequest]::Create($Request.Url)
    $web.Method = $Request.Method
    # Set before the body is written; .NET refuses these afterwards.
    $web.Timeout = $TimeoutSeconds * 1000
    $web.ReadWriteTimeout = $TimeoutSeconds * 1000
    $web.UserAgent = 'ParallaxTrial/1'
    $web.Headers['Origin'] = 'https://www.youtube.com'
    if ($Token) { $web.Headers['X-YouTube-LoungeId-Token'] = $Token }
    if ($Request.Method -eq 'POST') {
        $bytes = [Text.Encoding]::UTF8.GetBytes([string]$Request.Body)
        $web.ContentType = 'application/x-www-form-urlencoded'
        $web.ContentLength = $bytes.Length
        $stream = $web.GetRequestStream()
        try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
    }
    return $web
}

function Get-WebFailure($ErrorRecord) {
    $exception = $ErrorRecord.Exception
    while ($null -ne $exception -and $exception -isnot [Net.WebException]) { $exception = $exception.InnerException }
    $status = 0
    if ($null -ne $exception -and $null -ne $exception.Response) { $status = [int]$exception.Response.StatusCode; $exception.Response.Close() }
    $message = if ($null -ne $exception) { $exception.Message } else { $ErrorRecord.Exception.Message }
    return [pscustomobject]@{ Status = $status; Text = ''; Error = (Hide-TrialSecret $message) }
}

function Invoke-LoungeHttp {
    # One short request. Never throws for an HTTP or network failure.
    param([Parameter(Mandatory)]$Request, [string]$Token, [int]$TimeoutSeconds = 20)
    try {
        $web = New-WebRequestObject $Request $Token $TimeoutSeconds
        $response = $web.GetResponse()
        try {
            $reader = New-Object IO.StreamReader($response.GetResponseStream(), [Text.Encoding]::UTF8)
            return [pscustomobject]@{ Status = [int]$response.StatusCode; Text = $reader.ReadToEnd(); Error = $null }
        } finally { $response.Close() }
    } catch {
        return (Get-WebFailure $_)
    }
}

function Request-TvPairing {
    param([Parameter(Mandatory)][string]$Code)
    $request = [pscustomobject]@{ Method = 'POST'; Url = "$script:ApiBase/pairing/get_screen"; Body = (ConvertTo-FormText @{ pairing_code = $Code }) }
    Register-TrialSecret $Code
    $result = Invoke-LoungeHttp $request
    if ($result.Status -ne 200) { throw "Pairing failed (HTTP $($result.Status)). Get a fresh code on the TV and try again. $($result.Error)" }
    $answer = ConvertFrom-Json $result.Text
    $screen = $answer.screen
    if (-not $screen.screenId -or -not $screen.loungeToken) {
        throw "Pairing answered without a screen id and token. Top-level fields: $(@($answer.PSObject.Properties.Name) -join ', ')"
    }
    return [pscustomobject]@{
        Name        = [string]$screen.name
        PairedAt    = (Get-Date -Format 'o')
        DeviceId    = [guid]::NewGuid().ToString()
        ScreenId    = [string]$screen.screenId
        LoungeToken = [string]$screen.loungeToken
        Fields      = @($screen.PSObject.Properties.Name)
        Cast        = $false
    }
}

function Get-LoungeToken {
    param([Parameter(Mandatory)][string]$ScreenId)
    Register-TrialSecret $ScreenId
    $request = [pscustomobject]@{ Method = 'POST'; Url = "$script:ApiBase/pairing/get_lounge_token_batch"; Body = (ConvertTo-FormText @{ screen_ids = $ScreenId }) }
    $result = Invoke-LoungeHttp $request
    if ($result.Status -ne 200) { throw "The token request failed (HTTP $($result.Status)). Pair again. $($result.Error)" }
    $screen = @((ConvertFrom-Json $result.Text).screens)[0]
    if (-not $screen.loungeToken) { throw 'The token request returned no token. Pair again.' }
    Register-TrialSecret ([string]$screen.loungeToken)
    return [string]$screen.loungeToken
}

function New-CastPairing {
    param([Parameter(Mandatory)][string]$ScreenId, [Parameter(Mandatory)][string]$LoungeToken, [Parameter(Mandatory)][string]$Name)
    return [pscustomobject]@{
        Name        = $Name
        PairedAt    = (Get-Date -Format 'o')
        DeviceId    = [guid]::NewGuid().ToString()
        ScreenId    = $ScreenId
        LoungeToken = $LoungeToken
        Cast        = $true
    }
}

function Update-TvToken {
    param([Parameter(Mandatory)]$Pairing, [string]$Root = (Get-TrialRoot))
    $Pairing.LoungeToken = Get-LoungeToken $Pairing.ScreenId
    Save-TvPairing $Pairing -Root $Root
}

function Connect-LoungeSession {
    # Bind as a remote. Returns the session and the events in the answer.
    param([Parameter(Mandatory)]$Pairing)
    $refreshed = $false
    while ($true) {
        $session = New-LoungeSession $Pairing
        $result = Invoke-LoungeHttp (Get-LoungeBindRequest $session) -Token $Pairing.LoungeToken
        if ($result.Status -eq 401 -and -not $refreshed) { Update-TvToken $Pairing; $refreshed = $true; continue }
        if ($result.Status -ne 200) { throw "Could not connect to the TV (HTTP $($result.Status)). $($result.Error)" }
        $events = @(Add-LoungeText (New-LoungeParser) $result.Text)
        foreach ($item in $events) { Update-LoungeSession $session $item }
        if (-not $session.Sid -or -not $session.GSession) {
            $names = @($events | ForEach-Object { $_.Name }) -join ', '
            throw "Connected, but no session ids arrived. Events received: $names"
        }
        return [pscustomobject]@{ Session = $session; Events = $events }
    }
}

function Send-LoungeCommand {
    # Sends exactly once; a failed command is reported, never resent.
    param([Parameter(Mandatory)]$Session, [Parameter(Mandatory)][string]$Name, [Collections.IDictionary]$Arguments = @{})
    return (Invoke-LoungeHttp (Get-LoungeCommandRequest $Session $Name $Arguments) -Token $Session.Pairing.LoungeToken)
}

function Disconnect-LoungeSession {
    param([Parameter(Mandatory)]$Session)
    return (Invoke-LoungeHttp (Get-LoungeTerminateRequest $Session) -Token $Session.Pairing.LoungeToken -TimeoutSeconds 8)
}

function Read-LoungeStream {
    # One long poll. Calls $OnEvent for each event as it arrives. Waits in
    # half-second steps so Ctrl+C works.
    param(
        [Parameter(Mandatory)]$Session,
        [Parameter(Mandatory)][scriptblock]$OnEvent,
        [Parameter(Mandatory)][datetime]$Deadline,
        [int]$QuietSeconds = 300
    )
    $web = $null
    $count = 0
    try {
        $web = New-WebRequestObject (Get-LoungeSubscribeRequest $Session) $Session.Pairing.LoungeToken $QuietSeconds
        $pending = $web.GetResponseAsync()
        $quietUntil = (Get-Date).AddSeconds($QuietSeconds)
        while (-not $pending.Wait(500)) {
            if ((Get-Date) -ge $Deadline -or (Get-Date) -ge $quietUntil) { return [pscustomobject]@{ Status = 200; Events = 0; Error = $null } }
        }
        $stream = $pending.Result.GetResponseStream()
        $decoder = [Text.Encoding]::UTF8.GetDecoder()
        $parser = New-LoungeParser
        $bytes = New-Object byte[] 8192
        $chars = New-Object char[] 8192
        while ((Get-Date) -lt $Deadline) {
            $read = $stream.ReadAsync($bytes, 0, $bytes.Length)
            $quietUntil = (Get-Date).AddSeconds($QuietSeconds)
            while (-not $read.Wait(500)) {
                if ((Get-Date) -ge $Deadline -or (Get-Date) -ge $quietUntil) { return [pscustomobject]@{ Status = 200; Events = $count; Error = $null } }
            }
            if ($read.Result -le 0) { break }
            $length = $decoder.GetChars($bytes, 0, $read.Result, $chars, 0)
            foreach ($item in @(Add-LoungeText $parser (New-Object string($chars, 0, $length)))) {
                Update-LoungeSession $Session $item
                $count++
                $null = & $OnEvent $item
            }
        }
        return [pscustomobject]@{ Status = 200; Events = $count; Error = $null }
    } catch {
        $failure = Get-WebFailure $_
        return [pscustomobject]@{ Status = $failure.Status; Events = $count; Error = $failure.Error }
    } finally {
        if ($null -ne $web) { $web.Abort() }
    }
}

function Get-VideoTitle {
    # Public oEmbed lookup; sends only the video id. Private videos give none.
    param([Parameter(Mandatory)][string]$VideoId)
    $watch = [Uri]::EscapeDataString("https://www.youtube.com/watch?v=$VideoId")
    $request = [pscustomobject]@{ Method = 'GET'; Url = "https://www.youtube.com/oembed?format=json&url=$watch"; Body = $null }
    $result = Invoke-LoungeHttp $request -TimeoutSeconds 8
    if ($result.Status -ne 200) { return $null }
    try { return [string](ConvertFrom-Json $result.Text).title } catch { return $null }
}

function Get-UpNext {
    # From one event's data: where the current video sits in the list of ids the
    # screen sent, and the three after it. $null when it sent no list.
    param([Parameter(Mandatory)][Collections.IDictionary]$Entry)
    $text = $null
    foreach ($key in 'mdxExpandedReceiverVideoIdList', 'videoIds') {
        if ($Entry.Contains($key) -and $Entry[$key]) { $text = [string]$Entry[$key]; break }
    }
    if (-not $text) { return $null }
    $ids = [string[]]@($text.Split(',') | Where-Object { $_ })
    $current = [string]$Entry['videoId']
    $index = -1
    $reported = 0
    if ($Entry.Contains('currentIndex') -and [int]::TryParse([string]$Entry['currentIndex'], [ref]$reported) -and
        $reported -ge 0 -and $reported -lt $ids.Count -and (-not $current -or $ids[$reported] -ceq $current)) {
        $index = $reported
    } elseif ($current) {
        $index = [Array]::IndexOf($ids, $current)
    }
    $next = @()
    if ($index -ge 0 -and $index + 1 -lt $ids.Count) { $next = @($ids[($index + 1)..([Math]::Min($index + 3, $ids.Count - 1))]) }
    return [pscustomobject]@{ Index = $index; Count = $ids.Count; Current = $current; Next = [string[]]$next }
}

function Get-PlaylistId {
    # Accepts a bare playlist id or any YouTube address with list=.
    param([Parameter(Mandatory)][string]$Text)
    $value = $Text.Trim()
    if ($value -match '[?&]list=([A-Za-z0-9_-]+)') { return $Matches[1] }
    if ($value -match '^[A-Za-z0-9_-]{2,}$') { return $value }
    throw 'Give a playlist id or a YouTube address containing list=.'
}

Export-ModuleMember -Function Get-TrialRoot, Get-TrialLogPath, Register-TrialSecret, Hide-TrialSecret, Save-TvPairing, Read-TvPairing, Remove-TvPairing,
    Protect-TrialValue, Write-TrialLog, Get-LoungeEventRecord, Get-PlayerStateName, Format-LoungeEvent,
    New-LoungeParser, Add-LoungeText, New-LoungeSession, Update-LoungeSession, Get-LoungeBindRequest, Get-LoungeSubscribeRequest,
    Get-LoungeCommandRequest, Get-LoungeTerminateRequest, Request-TvPairing, Get-LoungeToken, New-CastPairing, Get-UpNext, Connect-LoungeSession,
    Send-LoungeCommand, Disconnect-LoungeSession, Read-LoungeStream, Get-VideoTitle, Get-PlaylistId
