#requires -Version 5.1
# Checks what can be checked without a TV, a speaker or YouTube. Nothing leaves
# this PC: the stand-in servers listen on 127.0.0.1. All sample data is made up.
[CmdletBinding()]
param([string]$WorkRoot = (Join-Path ([IO.Path]::GetTempPath()) ('parallax-tv-link-test-' + [guid]::NewGuid().ToString('N'))))
$ErrorActionPreference = 'Stop'
$script:Passed = 0
function Assert-That([bool]$Condition, [string]$What) {
    if (-not $Condition) { throw "FAILED: $What" }
    $script:Passed++
}

foreach ($file in Get-ChildItem -LiteralPath $PSScriptRoot | Where-Object { $_.Extension -in '.ps1', '.psm1' }) {
    $tokens = $null
    $errors = $null
    $null = [Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    Assert-That ($errors.Count -eq 0) "$($file.Name) parses: $($errors -join '; ')"
}
Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'CastProbe.psm1') -Force

# --- Lounge framing, split at every position --------------------------------
function Frame([string]$Json) { return "$($Json.Length + 1)`n$Json`n" }
$devices = '[{\"type\":\"LOUNGE_SCREEN\",\"name\":\"Sample TV\",\"id\":\"SECRET-DEVICE\"}]'
$first = '[[0,["c","SECRET-SID-123","",8]],[1,["S","SECRET-GSESSION-456"]]]'
$second = '[[2,["loungeStatus",{"devices":"' + $devices + '"}]],[3,["nowPlaying",{"videoId":"abcdefghijk","currentTime":"12.5","duration":"300","state":"1","listId":"PLsample","currentIndex":"2","ctt":"SECRET-CTT"}]]]'
$third = '[[4,["autoplayUpNext",{"videoId":"lmnopqrstuv"}]]]'
$fourth = '[[5,["noop"]]]'
$stream = (Frame $first) + (Frame $second) + (Frame $third) + (Frame $fourth)
$wanted = 'c,S,loungeStatus,nowPlaying,autoplayUpNext,noop'
foreach ($split in 0..$stream.Length) {
    $parser = New-LoungeParser
    $events = @(Add-LoungeText $parser $stream.Substring(0, $split)) + @(Add-LoungeText $parser $stream.Substring($split))
    $names = @($events | ForEach-Object { $_.Name }) -join ','
    if ($names -cne $wanted) { throw "FAILED: framing split at $split gave '$names'" }
}
Assert-That $true 'framing survives every split point'
Assert-That ($events[3].Data[0].videoId -eq 'abcdefghijk') 'nowPlaying fields readable'
Assert-That ($events[5].Data.Count -eq 0) 'an event without data has none'
$threw = $false
try { $null = @(Add-LoungeText (New-LoungeParser) "<html>`n") } catch { $threw = $true }
Assert-That $threw 'non-framed text is rejected'

# --- Session ids, redaction, logging -----------------------------------------
$pairing = [pscustomobject]@{ Name = 'Sample TV'; PairedAt = '2026-01-01'; DeviceId = 'dev-1'; ScreenId = 'SECRET-SCREEN-ID'; LoungeToken = 'SECRET-TOKEN+/=' }
Save-TvPairing $pairing -Root $WorkRoot
$onDisk = [IO.File]::ReadAllText((Join-Path $WorkRoot 'pairing.json'))
Assert-That ($onDisk -notmatch 'SECRET') 'stored pairing holds no plain secret'
$back = Read-TvPairing -Root $WorkRoot
Assert-That ($back.LoungeToken -ceq $pairing.LoungeToken -and $back.ScreenId -ceq $pairing.ScreenId) 'pairing round-trips'

$session = New-LoungeSession $back
foreach ($item in $events) { Update-LoungeSession $session $item }
Assert-That ($session.Sid -ceq 'SECRET-SID-123' -and $session.GSession -ceq 'SECRET-GSESSION-456' -and $session.LastAid -eq 5) 'session ids and last id tracked'

$log = Get-TrialLogPath -Prefix 'test' -Root $WorkRoot
$shown = foreach ($item in $events) {
    $record = Get-LoungeEventRecord $item
    Write-TrialLog -Path $log -Record $record
    Format-LoungeEvent $record
}
$logged = [IO.File]::ReadAllText($log)
$console = $shown -join "`n"
Assert-That ($logged -notmatch 'SECRET') "log holds no secret: $logged"
Assert-That ($console -notmatch 'SECRET') 'console lines hold no secret'
Assert-That ($logged -match '"videoId":"abcdefghijk"' -and $logged -match '"listId":"PLsample"' -and $logged -match 'Sample TV') "log keeps the queue fields and the screen name: $logged"
Assert-That ($console -match 'nowPlaying .*videoId=abcdefghijk.*state=1\(playing\)') "console shows field names and the state: $console"
Assert-That ((Hide-TrialSecret ('x?loungeIdToken=' + [Uri]::EscapeDataString($pairing.LoungeToken))) -notmatch 'SECRET') 'an escaped token in a message is hidden'
Assert-That (Remove-TvPairing -Root $WorkRoot) 'pairing can be forgotten'

# --- Cast-session pairing store, screen id redaction ---------------------------
$tvStore = New-CastPairing -ScreenId 'SECRET-TV-SCREEN' -LoungeToken 'SECRET-TV-TOKEN' -Name 'Sample TV'
$tvStore.Cast = $false
Save-TvPairing $tvStore -Root $WorkRoot
$castStore = New-CastPairing -ScreenId 'SECRET-CAST-SCREEN' -LoungeToken 'SECRET-CAST-TOKEN' -Name 'Sample cast'
Save-TvPairing $castStore -Root $WorkRoot
Assert-That ((Test-Path (Join-Path $WorkRoot 'cast-pairing.json')) -and [IO.File]::ReadAllText((Join-Path $WorkRoot 'cast-pairing.json')) -notmatch 'SECRET') 'cast pairing stored apart, encrypted'
Assert-That ((Read-TvPairing -Root $WorkRoot -Cast).ScreenId -ceq 'SECRET-CAST-SCREEN' -and (Read-TvPairing -Root $WorkRoot).ScreenId -ceq 'SECRET-TV-SCREEN') 'each pairing reads back its own'
Assert-That ((Remove-TvPairing -Root $WorkRoot -Cast) -and (Remove-TvPairing -Root $WorkRoot)) 'both can be forgotten'
$idle = ConvertTo-Json -InputObject (Protect-TrialValue (ConvertFrom-Json '{"data":{"screenId":"abc123def","playerParams":"xyz987"},"screen_ids":"qrs456"}')) -Depth 20 -Compress
Assert-That ($idle -notmatch 'abc123def|xyz987|qrs456') "screen ids are redacted by name: $idle"

# --- Up next from an id list ---------------------------------------------------
$list = 'v0,v1,v2,v3,v4,v5'
$up = Get-UpNext ([ordered]@{ videoId = 'v1'; mdxExpandedReceiverVideoIdList = $list })
Assert-That ($up.Index -eq 1 -and $up.Count -eq 6 -and ($up.Next -join ',') -ceq 'v2,v3,v4') 'up next found from the video id'
$up = Get-UpNext ([ordered]@{ videoId = 'v4'; currentIndex = '4'; mdxExpandedReceiverVideoIdList = $list })
Assert-That ($up.Index -eq 4 -and ($up.Next -join ',') -ceq 'v5' -and $up.Next.Count -eq 1) 'up next near the end'
Assert-That ((Get-UpNext ([ordered]@{ videoId = 'v5'; mdxExpandedReceiverVideoIdList = $list })).Next.Count -eq 0) 'nothing after the last'
Assert-That ((Get-UpNext ([ordered]@{ videoId = 'zz'; mdxExpandedReceiverVideoIdList = $list })).Index -eq -1) 'a video outside the list'
Assert-That ($null -eq (Get-UpNext ([ordered]@{ videoId = 'v1' }))) 'no list, no up next'

# --- Requests (built, never sent) --------------------------------------------
$bind = Get-LoungeBindRequest $session
Assert-That ($bind.Method -eq 'POST' -and $bind.Url -match '/api/lounge/bc/bind\?RID=1&VER=8' -and $bind.Body -match 'device=REMOTE_CONTROL') 'bind request'
$poll = Get-LoungeSubscribeRequest $session
Assert-That ($poll.Method -eq 'GET' -and $poll.Url -match '[?&]AID=5(&|$)' -and $poll.Url -match 'RID=rpc' -and $poll.Url -match 'SID=SECRET-SID-123') 'subscribe request'
$one = Get-LoungeCommandRequest $session 'pause'
$two = Get-LoungeCommandRequest $session 'setPlaylist' ([ordered]@{ listId = 'PLsample'; currentIndex = '0' })
Assert-That ($one.Body -ceq 'count=1&ofs=1&req0__sc=pause' -and $one.Url -match '[?&]RID=2(&|$)') "first command: $($one.Body)"
Assert-That ($two.Body -ceq 'count=1&ofs=2&req0__sc=setPlaylist&req0_listId=PLsample&req0_currentIndex=0' -and $two.Url -match '[?&]RID=3(&|$)') "second command: $($two.Body)"
$bad = $false
try { $null = Get-LoungeCommandRequest $session 'setVolume' } catch { $bad = $true }
Assert-That $bad 'commands outside the trial list are refused'
Assert-That ((Get-PlaylistId 'https://www.youtube.com/watch?v=abcdefghijk&list=PLsample_1&index=2') -ceq 'PLsample_1') 'playlist id from an address'

# --- mDNS ---------------------------------------------------------------------
function Bytes([string]$Hex) { return , [byte[]]@($Hex -split '\s+' | Where-Object { $_ } | ForEach-Object { [Convert]::ToByte($_, 16) }) }
function Label([string]$Text) { return (('{0:X2} ' -f $Text.Length) + (($Text.ToCharArray() | ForEach-Object { '{0:X2}' -f [int]$_ }) -join ' ')) }
$query = New-MdnsQuery
Assert-That ($query.Length -eq 40 -and $query[5] -eq 1 -and $query[37] -eq 12) "mDNS PTR query, $($query.Length) bytes"
# Header: response, 0 questions, 1 answer, 3 additional.
$head = '00 00 84 00 00 00 00 01 00 00 00 03'
# The PTR owner name _googlecast._tcp.local starts at offset 12 (0x0C).
$ptrOwner = "$(Label '_googlecast') $(Label '_tcp') $(Label 'local') 00"
$localAt = '{0:X2}' -f (12 + 12 + 5)
$instance = "$(Label 'Sample-1') C0 0C"
$ptr = "$ptrOwner 00 0C 00 01 00 00 00 78 00 0B $instance"
$instanceAt = '{0:X2}' -f (12 + (Bytes $ptrOwner).Length + 10)
# SRV: priority 0, weight 0, port 8009, target host.local.
$srv = "C0 $instanceAt 00 21 80 01 00 00 00 78 00 0D 00 00 00 00 1F 49 $(Label 'host') C0 $localAt"
$txtBody = "$(Label 'fn=Kitchen') $(Label 'md=Sample Mini')"
$txt = "C0 $instanceAt 00 10 80 01 00 00 00 78 00 $('{0:X2}' -f (Bytes $txtBody).Length) $txtBody"
$a = "$(Label 'host') C0 $localAt 00 01 80 01 00 00 00 78 00 04 C0 00 02 07"
$records = @(Read-MdnsRecords (Bytes "$head $ptr $srv $txt $a"))
$found = @(Get-CastDevicesFromRecords -Records $records)
Assert-That ($found.Count -eq 1 -and $found[0].Name -eq 'Kitchen' -and $found[0].Model -eq 'Sample Mini' -and $found[0].Address -eq '192.0.2.7' -and $found[0].Port -eq 8009) "mDNS answer parsed: $($found | Out-String) $($records | Out-String)"
Assert-That (@(Get-CastDevicesFromRecords -Records @()).Count -eq 0) 'no records, no devices'
$looped = $false
try { $null = @(Read-MdnsRecords (Bytes '00 00 84 00 00 00 00 01 00 00 00 00 C0 0C 00 0C 00 01 00 00 00 78 00 00')) } catch { $looped = $true }
Assert-That $looped 'a compression loop is rejected'

# --- Cast framing and protobuf -------------------------------------------------
# Hand-encoded: version 0, source "s", destination "d", namespace "n", type 0, payload "{}".
$hand = Bytes '08 00 12 01 73 1A 01 64 22 01 6E 28 00 32 02 7B 7D'
$encoded = ConvertTo-CastMessage 's' 'd' 'n' '{}'
Assert-That (($encoded -join ',') -eq ($hand -join ',')) "protobuf encoding matches the hand-written bytes: $($encoded -join ',')"
$decoded = ConvertFrom-CastMessage $hand
Assert-That ($decoded.Source -ceq 's' -and $decoded.Destination -ceq 'd' -and $decoded.Namespace -ceq 'n' -and $decoded.Payload -ceq '{}') 'protobuf decoding'
$long = '{"type":"x","pad":"' + ('a' * 400) + '"}'
$memory = New-Object IO.MemoryStream
Write-CastFrame $memory (ConvertTo-CastMessage 'sender-0' 'receiver-0' 'urn:x-cast:com.google.cast.receiver' $long)
$memory.Position = 0
Assert-That ((ConvertFrom-CastMessage (Read-CastFrame $memory)).Payload -ceq $long) 'a long frame round-trips'
$status = ConvertFrom-Json '{"type":"RECEIVER_STATUS","status":{"applications":[{"appId":"233637DE","sessionId":"SECRET-S","transportId":"SECRET-T","statusText":"YouTube"}]}}'
$clean = ConvertTo-Json -InputObject (Protect-TrialValue $status) -Depth 20 -Compress
Assert-That ($clean -notmatch 'SECRET' -and $clean -match '"statusText":"YouTube"' -and $clean -match '"applications":\[') "speaker status redaction: $clean"
$help = & (Join-Path $PSScriptRoot 'Probe-Speaker.ps1') 6>&1 | Out-String
Assert-That ($help -match 'Nothing sent') 'the probe does nothing without a mode'

# --- Loopback: the request and streaming code against a stand-in server --------
# Listens on 127.0.0.1 only; the "server" is made up here, not YouTube.
function Start-Background([scriptblock]$Script, [object[]]$Arguments) {
    $worker = [powershell]::Create()
    $null = $worker.AddScript($Script)
    foreach ($argument in $Arguments) { $null = $worker.AddArgument($argument) }
    return [pscustomobject]@{ Worker = $worker; Handle = $worker.BeginInvoke() }
}

$listener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = $listener.LocalEndpoint.Port
$seenRequests = [Collections.ArrayList]::Synchronized((New-Object Collections.ArrayList))
$bindReply = (Frame '[[0,["c","LOOP-SID-1","",8]],[1,["S","LOOP-GSESSION"]]]')
$partOne = (Frame '[[2,["onStateChange",{"state":"2","currentTime":"4","duration":"9"}]]]')
$partTwo = (Frame '[[3,["autoplayUpNext",{"videoId":"lmnopqrstuv"}]]]')
$server = Start-Background -Arguments $listener, $seenRequests, $bindReply, $partOne, $partTwo -Script {
    param($listener, $seen, $bindReply, $partOne, $partTwo)
    function Send($stream, [string]$text) { $b = [Text.Encoding]::UTF8.GetBytes($text); $stream.Write($b, 0, $b.Length); $stream.Flush() }
    for ($n = 0; $n -lt 4; $n++) {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $head = ''
        while (-not $head.EndsWith("`r`n`r`n")) { $one = $stream.ReadByte(); if ($one -lt 0) { break }; $head += [char]$one }
        $body = ''
        if ($head -match '(?im)^Content-Length:\s*(\d+)') {
            for ($i = 0; $i -lt [int]$Matches[1]; $i++) { $body += [char]$stream.ReadByte() }
        }
        $line = $head.Split("`r")[0]
        $null = $seen.Add("$line`n$head`n$body")
        if ($line.StartsWith('GET ')) {
            Send $stream "HTTP/1.1 200 OK`r`nTransfer-Encoding: chunked`r`nConnection: close`r`n`r`n"
            foreach ($part in $partOne, $partTwo) {
                Send $stream ("{0:X}`r`n{1}`r`n" -f $part.Length, $part)
                Start-Sleep -Milliseconds 700
            }
            Send $stream "0`r`n`r`n"
        } else {
            $reply = if ($line -match 'SID=') { 'ok' } else { $bindReply }
            Send $stream "HTTP/1.1 200 OK`r`nContent-Length: $($reply.Length)`r`nConnection: close`r`n`r`n$reply"
        }
        $client.Close()
    }
}
try {
    & (Get-Module LoungeTrial) { param($base) $script:ApiBase = $base } "http://127.0.0.1:$port/api/lounge"
    $fake = [pscustomobject]@{ Name = 'Sample TV'; PairedAt = ''; DeviceId = 'dev-1'; ScreenId = 'LOOP-SCREEN-ID'; LoungeToken = 'LOOP-TOKEN-1' }
    $connected = Connect-LoungeSession $fake
    Assert-That ($connected.Session.Sid -ceq 'LOOP-SID-1' -and $connected.Events.Count -eq 2) 'loopback: connect'
    $arrived = New-Object 'System.Collections.Generic.List[string]'
    # A script-scope block called from inside the module, as Watch-Tv does it.
    $handler = { param($item) $arrived.Add($item.Name) }
    $poll = Read-LoungeStream -Session $connected.Session -OnEvent $handler -Deadline (Get-Date).AddSeconds(20)
    Assert-That ($poll.Status -eq 200 -and -not $poll.Error -and ($arrived -join ',') -ceq 'onStateChange,autoplayUpNext') "loopback: stream ($($poll.Status) $($poll.Error) $($arrived -join ','))"
    Assert-That ((Send-LoungeCommand $connected.Session 'pause').Status -eq 200) 'loopback: command'
    Assert-That ((Disconnect-LoungeSession $connected.Session).Status -eq 200) 'loopback: terminate'
    Assert-That ($seenRequests[1] -match 'AID=1&' -or $seenRequests[1] -match 'AID=1 ') 'loopback: the poll resumes after the last event'
    Assert-That ($seenRequests[2] -match 'Origin: https://www\.youtube\.com' -and $seenRequests[2] -match 'req0__sc=pause') 'loopback: command headers and body'
} finally {
    $listener.Stop()
    $server.Worker.Dispose()
    Import-Module (Join-Path $PSScriptRoot 'LoungeTrial.psm1') -Force
}

# --- Loopback: the Cast exchange against a stand-in device ---------------------
# A throwaway certificate, never added to any certificate store.
$rsa = New-Object Security.Cryptography.RSACng 2048
$request = New-Object Security.Cryptography.X509Certificates.CertificateRequest('CN=sample-cast', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
$selfSigned = $request.CreateSelfSigned([DateTimeOffset]::UtcNow.AddMinutes(-5), [DateTimeOffset]::UtcNow.AddMinutes(30))
$pfx = [byte[]]$selfSigned.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, 'loop')
$certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new($pfx, 'loop')

$listener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = $listener.LocalEndpoint.Port
$castSeen = [Collections.ArrayList]::Synchronized((New-Object Collections.ArrayList))
$server = Start-Background -Arguments $listener, $certificate, $castSeen, (Join-Path $PSScriptRoot 'CastProbe.psm1') -Script {
    param($listener, $certificate, $seen, $module)
    Import-Module $module
    $client = $listener.AcceptTcpClient()
    $ssl = New-Object Net.Security.SslStream($client.GetStream(), $false)
    $ssl.AuthenticateAsServer($certificate, $false, [Security.Authentication.SslProtocols]::Tls12, $false)
    function Reply([string]$namespace, [string]$json) { Write-CastFrame $ssl (ConvertTo-CastMessage 'receiver-0' 'sender-0' $namespace $json) }
    try {
        while ($true) {
            $message = ConvertFrom-CastMessage (Read-CastFrame $ssl)
            $type = (ConvertFrom-Json $message.Payload).type
            $null = $seen.Add("$($message.Destination) $type")
            if ($type -eq 'GET_STATUS' -and $message.Namespace -like '*receiver') {
                Reply 'urn:x-cast:com.google.cast.tp.heartbeat' '{"type":"PING"}'
                Reply $message.Namespace '{"type":"RECEIVER_STATUS","status":{"applications":[{"appId":"X","transportId":"web-1","namespaces":[{"name":"urn:x-cast:com.google.cast.media"}]}]}}'
            } elseif ($type -eq 'GET_STATUS') {
                Reply $message.Namespace '{"type":"MEDIA_STATUS","status":[{"playerState":"PAUSED","currentTime":7}]}'
            }
        }
    } catch { } finally { $client.Close() }
}
try {
    $result = Get-CastStatus -Address '127.0.0.1' -Port $port -TimeoutSeconds 10
    Assert-That ($result.Receiver.status.applications[0].appId -eq 'X') 'loopback: receiver status over TLS'
    Assert-That ($result.Media.status[0].playerState -eq 'PAUSED') "loopback: media status ($($result.MediaError))"
    $null = $server.Handle.AsyncWaitHandle.WaitOne(5000)
    $types = @($castSeen | ForEach-Object { ($_ -split ' ')[1] } | Sort-Object -Unique) -join ','
    Assert-That ($types -ceq 'CONNECT,GET_STATUS,PONG') "the probe sends only CONNECT, GET_STATUS and PONG: $types"
} finally {
    $listener.Stop()
    $server.Worker.Dispose()
}

# Asking a stand-in YouTube app for its screen id, and the cases that must stop.
$mdx = '"namespaces":[{"name":"urn:x-cast:com.google.youtube.mdx"}]'
$cases = @(
    @{ Name = 'running'; App = '{"appId":"233637DE","displayName":"YouTube","transportId":"web-9",' + $mdx + '}'; State = 'ok'
        Sent = 'receiver-0 CONNECT|receiver-0 GET_STATUS|web-9 CONNECT|web-9 getMdxSessionStatus' }
    @{ Name = 'another app'; App = '{"appId":"CC32E753","displayName":"Spotify","transportId":"web-2",' + $mdx + '}'; State = 'not-running'
        Sent = 'receiver-0 CONNECT|receiver-0 GET_STATUS' }
    @{ Name = 'idle device'; App = ''; State = 'not-running'; Sent = 'receiver-0 CONNECT|receiver-0 GET_STATUS' }
)
foreach ($case in $cases) {
    $listener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = $listener.LocalEndpoint.Port
    $castSeen = [Collections.ArrayList]::Synchronized((New-Object Collections.ArrayList))
    $server = Start-Background -Arguments $listener, $certificate, $castSeen, (Join-Path $PSScriptRoot 'CastProbe.psm1'), $case.App -Script {
        param($listener, $certificate, $seen, $module, $app)
        Import-Module $module
        $client = $listener.AcceptTcpClient()
        $ssl = New-Object Net.Security.SslStream($client.GetStream(), $false)
        $ssl.AuthenticateAsServer($certificate, $false, [Security.Authentication.SslProtocols]::Tls12, $false)
        try {
            while ($true) {
                $message = ConvertFrom-CastMessage (Read-CastFrame $ssl)
                $type = (ConvertFrom-Json $message.Payload).type
                $null = $seen.Add("$($message.Destination) $type")
                $reply = $null
                if ($type -eq 'GET_STATUS') { $reply = '{"type":"RECEIVER_STATUS","status":{"applications":[' + $app + ']}}' }
                if ($type -eq 'getMdxSessionStatus') { $reply = '{"type":"mdxSessionStatus","data":{"screenId":"SECRET-MDX-SCREEN","deviceId":"SECRET-MDX-DEVICE"}}' }
                if ($reply) { Write-CastFrame $ssl (ConvertTo-CastMessage 'receiver-0' 'sender-0' $message.Namespace $reply) }
            }
        } catch { } finally { $client.Close() }
    }
    try {
        $answer = Get-CastScreenId -Address '127.0.0.1' -Port $port -TimeoutSeconds 10
        $null = $server.Handle.AsyncWaitHandle.WaitOne(5000)
        Assert-That ($answer.State -ceq $case.State) "screen id, $($case.Name): state $($answer.State)"
        Assert-That ((@($castSeen) -join '|') -ceq $case.Sent) "screen id, $($case.Name): sent $(@($castSeen) -join '|')"
        if ($case.State -eq 'ok') {
            Assert-That ($answer.ScreenId -ceq 'SECRET-MDX-SCREEN' -and ($answer.Fields -join ',') -ceq 'screenId,deviceId') 'screen id read from the reply'
        } else {
            Assert-That ($null -eq $answer.ScreenId) "no screen id when $($case.Name)"
        }
    } finally {
        $listener.Stop()
        $server.Worker.Dispose()
    }
}
$certificate.Dispose()
$rsa.Dispose()
$help = & (Join-Path $PSScriptRoot 'Pair-Cast.ps1') 6>&1 | Out-String
Assert-That ($help -match 'Nothing sent') 'Pair-Cast does nothing without an address'

Remove-Item -LiteralPath $WorkRoot -Recurse -Force
Write-Host "OK: $script:Passed checks passed (offline; no device or YouTube behaviour is verified)."
