#requires -Version 5.1
# Trial code (not shipped): find Google Cast devices by mDNS and read their
# status over the Cast v2 channel. Sends CONNECT, GET_STATUS and PONG, and,
# for Get-CastScreenId only, getMdxSessionStatus to a running YouTube app.
# Importing this module does not touch the network.
$ErrorActionPreference = 'Stop'

$script:NsConnection = 'urn:x-cast:com.google.cast.tp.connection'
$script:NsHeartbeat = 'urn:x-cast:com.google.cast.tp.heartbeat'
$script:NsReceiver = 'urn:x-cast:com.google.cast.receiver'
$script:NsMedia = 'urn:x-cast:com.google.cast.media'
$script:NsYouTube = 'urn:x-cast:com.google.youtube.mdx'
$script:YouTubeAppId = '233637DE'
$script:ServiceName = '_googlecast._tcp.local'

# ---------------------------------------------------------------- mDNS

function New-MdnsQuery {
    param([string]$Name = $script:ServiceName)
    $bytes = New-Object 'System.Collections.Generic.List[byte]'
    # Header: id 0, flags 0, one question.
    foreach ($value in 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0) { $bytes.Add([byte]$value) }
    foreach ($label in $Name.Split('.')) {
        $text = [Text.Encoding]::UTF8.GetBytes($label)
        $bytes.Add([byte]$text.Length)
        $bytes.AddRange([byte[]]$text)
    }
    # End of name, type PTR, class IN with the unicast-response bit.
    foreach ($value in 0, 0, 12, 0x80, 1) { $bytes.Add([byte]$value) }
    return , $bytes.ToArray()
}

function Read-U16([byte[]]$Data, [int]$At) { return ([int]$Data[$At] * 256) + [int]$Data[$At + 1] }

function Read-DnsName([byte[]]$Data, [int]$At) {
    $labels = New-Object 'System.Collections.Generic.List[string]'
    $position = $At
    $next = -1
    $jumps = 0
    while ($true) {
        if ($position -ge $Data.Length) { throw 'DNS name runs past the packet.' }
        $length = [int]$Data[$position]
        if ($length -eq 0) { $position++; break }
        if (($length -band 0xC0) -eq 0xC0) {
            if ($next -lt 0) { $next = $position + 2 }
            $position = (($length -band 0x3F) * 256) + [int]$Data[$position + 1]
            $jumps++
            if ($jumps -gt 32) { throw 'DNS compression loop.' }
            continue
        }
        $labels.Add([Text.Encoding]::UTF8.GetString($Data, $position + 1, $length))
        $position += 1 + $length
    }
    if ($next -lt 0) { $next = $position }
    return [pscustomobject]@{ Name = ($labels -join '.'); Next = $next }
}

function Read-MdnsRecords {
    # Emits the PTR, SRV, TXT and A records of one DNS response.
    param([Parameter(Mandatory)][byte[]]$Data)
    if ($Data.Length -lt 12) { return }
    $questions = Read-U16 $Data 4
    $total = (Read-U16 $Data 6) + (Read-U16 $Data 8) + (Read-U16 $Data 10)
    $at = 12
    for ($i = 0; $i -lt $questions; $i++) { $at = (Read-DnsName $Data $at).Next + 4 }
    for ($i = 0; $i -lt $total; $i++) {
        $owner = Read-DnsName $Data $at
        $at = $owner.Next
        $type = Read-U16 $Data $at
        $length = Read-U16 $Data ($at + 8)
        $start = $at + 10
        $at = $start + $length
        if ($at -gt $Data.Length) { throw 'DNS record runs past the packet.' }
        switch ($type) {
            12 { [pscustomobject]@{ Name = $owner.Name; Type = 'PTR'; Value = (Read-DnsName $Data $start).Name } }
            33 { [pscustomobject]@{ Name = $owner.Name; Type = 'SRV'; Value = [pscustomobject]@{ Port = (Read-U16 $Data ($start + 4)); Target = (Read-DnsName $Data ($start + 6)).Name } } }
            16 {
                $entries = @{}
                $cursor = $start
                while ($cursor -lt $at) {
                    $size = [int]$Data[$cursor]
                    $text = [Text.Encoding]::UTF8.GetString($Data, $cursor + 1, $size)
                    $equals = $text.IndexOf('=')
                    if ($equals -gt 0) { $entries[$text.Substring(0, $equals)] = $text.Substring($equals + 1) }
                    $cursor += 1 + $size
                }
                [pscustomobject]@{ Name = $owner.Name; Type = 'TXT'; Value = $entries }
            }
            1 { if ($length -eq 4) { [pscustomobject]@{ Name = $owner.Name; Type = 'A'; Value = ('{0}.{1}.{2}.{3}' -f $Data[$start], $Data[$start + 1], $Data[$start + 2], $Data[$start + 3]) } } }
        }
    }
}

function Get-CastDevicesFromRecords {
    # $Records may mix several answers; $From maps an instance to its sender.
    param([object[]]$Records = @(), [hashtable]$From = @{})
    $instances = @($Records | Where-Object { $_.Type -eq 'PTR' -and $_.Name -eq $script:ServiceName } | ForEach-Object { $_.Value } | Sort-Object -Unique)
    foreach ($instance in $instances) {
        $service = @($Records | Where-Object { $_.Type -eq 'SRV' -and $_.Name -eq $instance })[0]
        $text = @($Records | Where-Object { $_.Type -eq 'TXT' -and $_.Name -eq $instance })[0]
        $address = $null
        $port = 8009
        if ($service) {
            $port = $service.Value.Port
            $host4 = @($Records | Where-Object { $_.Type -eq 'A' -and $_.Name -eq $service.Value.Target })[0]
            if ($host4) { $address = $host4.Value }
        }
        if (-not $address) { $address = $From[$instance] }
        $values = if ($text) { $text.Value } else { @{} }
        [pscustomobject]@{
            Name    = $(if ($values['fn']) { $values['fn'] } else { $instance })
            Model   = $values['md']
            Status  = $values['rs']
            Address = $address
            Port    = $port
        }
    }
}

function Find-CastDevices {
    param([int]$Seconds = 4)
    $query = [byte[]](New-MdnsQuery)
    $group = New-Object Net.IPEndPoint([Net.IPAddress]::Parse('224.0.0.251'), 5353)
    $clients = New-Object 'System.Collections.Generic.List[object]'
    $records = New-Object 'System.Collections.Generic.List[object]'
    $from = @{}
    try {
        # One socket per active IPv4 adapter, so the right network is asked.
        $adapters = [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() |
            Where-Object { $_.OperationalStatus -eq 'Up' -and $_.NetworkInterfaceType -ne 'Loopback' -and $_.SupportsMulticast }
        foreach ($adapter in $adapters) {
            foreach ($unicast in $adapter.GetIPProperties().UnicastAddresses) {
                if ($unicast.Address.AddressFamily -ne 'InterNetwork') { continue }
                try {
                    $endpoint = New-Object Net.IPEndPoint($unicast.Address, 0)
                    $client = New-Object Net.Sockets.UdpClient($endpoint)
                    $null = $client.Send($query, $query.Length, $group)
                    $clients.Add($client)
                } catch { Write-Verbose "mDNS not sent on $($unicast.Address): $($_.Exception.Message)" }
            }
        }
        $deadline = (Get-Date).AddSeconds($Seconds)
        while ((Get-Date) -lt $deadline) {
            foreach ($client in $clients) {
                while ($client.Available -gt 0) {
                    $sender = New-Object Net.IPEndPoint([Net.IPAddress]::Any, 0)
                    try {
                        $packet = $client.Receive([ref]$sender)
                        foreach ($record in @(Read-MdnsRecords $packet)) {
                            $records.Add($record)
                            if ($record.Type -eq 'PTR') { $from[$record.Value] = $sender.Address.ToString() }
                        }
                    } catch { Write-Verbose "Ignored an mDNS packet: $($_.Exception.Message)" }
                }
            }
            Start-Sleep -Milliseconds 100
        }
    } finally {
        foreach ($client in $clients) { $client.Close() }
    }
    Get-CastDevicesFromRecords -Records $records.ToArray() -From $from
}

# ---------------------------------------------------------------- protobuf

function Add-Varint($Bytes, [long]$Value) {
    do {
        $part = [int]($Value -band 0x7F)
        $Value = $Value -shr 7
        if ($Value -gt 0) { $part = $part -bor 0x80 }
        $Bytes.Add([byte]$part)
    } while ($Value -gt 0)
}

function Add-StringField($Bytes, [int]$Field, [string]$Text) {
    $utf8 = [byte[]][Text.Encoding]::UTF8.GetBytes($Text)
    Add-Varint $Bytes (($Field * 8) + 2)
    Add-Varint $Bytes $utf8.Length
    $Bytes.AddRange($utf8)
}

function ConvertTo-CastMessage {
    # CastMessage: 1 version, 2 source, 3 destination, 4 namespace,
    # 5 payload type (0 = string), 6 UTF-8 payload.
    param([string]$Source, [string]$Destination, [string]$Namespace, [string]$Payload)
    $bytes = New-Object 'System.Collections.Generic.List[byte]'
    Add-Varint $bytes 8; Add-Varint $bytes 0
    Add-StringField $bytes 2 $Source
    Add-StringField $bytes 3 $Destination
    Add-StringField $bytes 4 $Namespace
    Add-Varint $bytes 40; Add-Varint $bytes 0
    Add-StringField $bytes 6 $Payload
    return , $bytes.ToArray()
}

function Read-Varint([byte[]]$Data, [ref]$At) {
    $value = [long]0
    $shift = 0
    while ($true) {
        if ($At.Value -ge $Data.Length -or $shift -gt 56) { throw 'Bad protobuf varint.' }
        $part = [int]$Data[$At.Value]
        $At.Value++
        $value = $value -bor ([long]($part -band 0x7F) -shl $shift)
        if (($part -band 0x80) -eq 0) { return $value }
        $shift += 7
    }
}

function ConvertFrom-CastMessage {
    param([Parameter(Mandatory)][byte[]]$Data)
    $message = [ordered]@{ Source = ''; Destination = ''; Namespace = ''; Payload = '' }
    $at = 0
    while ($at -lt $Data.Length) {
        $tag = Read-Varint $Data ([ref]$at)
        $field = $tag -shr 3
        $wire = $tag -band 7
        if ($wire -eq 0) { $null = Read-Varint $Data ([ref]$at) }
        elseif ($wire -eq 1) { $at += 8 }
        elseif ($wire -eq 5) { $at += 4 }
        elseif ($wire -eq 2) {
            $length = [int](Read-Varint $Data ([ref]$at))
            if ($length -lt 0 -or $at + $length -gt $Data.Length) { throw 'Protobuf field runs past the message.' }
            $text = [Text.Encoding]::UTF8.GetString($Data, $at, $length)
            $at += $length
            switch ($field) {
                2 { $message.Source = $text }
                3 { $message.Destination = $text }
                4 { $message.Namespace = $text }
                6 { $message.Payload = $text }
            }
        } else { throw "Unknown protobuf wire type $wire." }
    }
    return [pscustomobject]$message
}

function Write-CastFrame {
    param([Parameter(Mandatory)][IO.Stream]$Stream, [Parameter(Mandatory)][byte[]]$Message)
    $length = $Message.Length
    $frame = New-Object byte[] (4 + $length)
    $frame[0] = [byte](($length -shr 24) -band 0xFF)
    $frame[1] = [byte](($length -shr 16) -band 0xFF)
    $frame[2] = [byte](($length -shr 8) -band 0xFF)
    $frame[3] = [byte]($length -band 0xFF)
    [Array]::Copy($Message, 0, $frame, 4, $length)
    $Stream.Write($frame, 0, $frame.Length)
    $Stream.Flush()
}

function Read-ExactBytes([IO.Stream]$Stream, [int]$Count) {
    $buffer = New-Object byte[] $Count
    $done = 0
    while ($done -lt $Count) {
        $read = $Stream.Read($buffer, $done, $Count - $done)
        if ($read -le 0) { throw 'The device closed the connection.' }
        $done += $read
    }
    return , $buffer
}

function Read-CastFrame {
    param([Parameter(Mandatory)][IO.Stream]$Stream)
    $head = Read-ExactBytes $Stream 4
    $length = ([int]$head[0] -shl 24) -bor ([int]$head[1] -shl 16) -bor ([int]$head[2] -shl 8) -bor [int]$head[3]
    if ($length -le 0 -or $length -gt 1MB) { throw "Unreasonable Cast frame length $length." }
    return , (Read-ExactBytes $Stream $length)
}

# ---------------------------------------------------------------- status

function Send-CastJson($Stream, [string]$Destination, [string]$Namespace, $Body) {
    $payload = ConvertTo-Json -InputObject $Body -Compress
    Write-CastFrame $Stream (ConvertTo-CastMessage 'sender-0' $Destination $Namespace $payload)
}

function Receive-CastReply($Stream, [string]$Namespace, [string]$Type, [datetime]$Deadline) {
    while ((Get-Date) -lt $Deadline) {
        $message = ConvertFrom-CastMessage (Read-CastFrame $Stream)
        if ($message.Namespace -eq $script:NsHeartbeat -and $message.Payload -match '"PING"') {
            Send-CastJson $Stream $message.Source $script:NsHeartbeat @{ type = 'PONG' }
            continue
        }
        if ($message.Namespace -ne $Namespace) { continue }
        $body = ConvertFrom-Json $message.Payload
        if ($body.type -eq $Type) { return $body }
    }
    return $null
}

function Open-CastChannel {
    # TLS to the device and a CONNECT to its platform. The caller closes Tcp.
    param([string]$Address, [int]$Port, [int]$TimeoutSeconds)
    if (-not ('ParallaxTrial.CastCertificate' -as [type])) {
        # Cast devices present certificates no Windows root vouches for, so the
        # channel is encrypted but the device's identity is not checked.
        Add-Type -TypeDefinition @'
namespace ParallaxTrial {
    public static class CastCertificate {
        public static readonly System.Net.Security.RemoteCertificateValidationCallback Accept =
            delegate { return true; };
    }
}
'@
    }
    $tcp = New-Object Net.Sockets.TcpClient
    try {
        if (-not $tcp.ConnectAsync($Address, $Port).Wait($TimeoutSeconds * 1000)) { throw "No answer from ${Address}:$Port." }
        $tcp.ReceiveTimeout = $TimeoutSeconds * 1000
        $tcp.SendTimeout = $TimeoutSeconds * 1000
        $ssl = New-Object Net.Security.SslStream($tcp.GetStream(), $false, [ParallaxTrial.CastCertificate]::Accept)
        $ssl.AuthenticateAsClient($Address, $null, [Security.Authentication.SslProtocols]::Tls12, $false)
        Send-CastJson $ssl 'receiver-0' $script:NsConnection @{ type = 'CONNECT' }
        return [pscustomobject]@{ Tcp = $tcp; Stream = $ssl }
    } catch {
        $tcp.Close()
        throw
    }
}

function Get-CastStatus {
    # Returns the receiver status and, when the running app speaks the media
    # namespace, its media status. Changes nothing on the device.
    param([Parameter(Mandatory)][string]$Address, [int]$Port = 8009, [int]$TimeoutSeconds = 8)
    $channel = Open-CastChannel $Address $Port $TimeoutSeconds
    $ssl = $channel.Stream
    try {
        Send-CastJson $ssl 'receiver-0' $script:NsReceiver @{ type = 'GET_STATUS'; requestId = 1 }
        $receiver = Receive-CastReply $ssl $script:NsReceiver 'RECEIVER_STATUS' ((Get-Date).AddSeconds($TimeoutSeconds))
        $media = $null
        $mediaError = $null
        $app = @($receiver.status.applications)[0]
        if ($app -and $app.transportId -and (@($app.namespaces | ForEach-Object { $_.name }) -contains $script:NsMedia)) {
            try {
                Send-CastJson $ssl $app.transportId $script:NsConnection @{ type = 'CONNECT' }
                Send-CastJson $ssl $app.transportId $script:NsMedia @{ type = 'GET_STATUS'; requestId = 2 }
                $media = Receive-CastReply $ssl $script:NsMedia 'MEDIA_STATUS' ((Get-Date).AddSeconds($TimeoutSeconds))
            } catch { $mediaError = $_.Exception.Message }
        } else {
            $mediaError = 'The running app (if any) does not offer the media namespace.'
        }
        return [pscustomobject]@{ Receiver = $receiver; Media = $media; MediaError = $mediaError }
    } finally {
        $channel.Tcp.Close()
    }
}

function Get-CastScreenId {
    # Asks a YouTube app that is ALREADY running for its Lounge screen id. Never
    # launches an app or changes playback or volume. State is 'ok',
    # 'no-status', 'not-running' or 'no-screen-id'. ScreenId is a credential.
    param([Parameter(Mandatory)][string]$Address, [int]$Port = 8009, [int]$TimeoutSeconds = 8)
    $answer = [pscustomobject]@{ State = 'no-status'; Running = ''; ScreenId = $null; Fields = @() }
    $channel = Open-CastChannel $Address $Port $TimeoutSeconds
    try {
        Send-CastJson $channel.Stream 'receiver-0' $script:NsReceiver @{ type = 'GET_STATUS'; requestId = 1 }
        $receiver = Receive-CastReply $channel.Stream $script:NsReceiver 'RECEIVER_STATUS' ((Get-Date).AddSeconds($TimeoutSeconds))
        if ($null -eq $receiver) { return $answer }
        $apps = @($receiver.status.applications | Where-Object { $_ })
        $answer.Running = @($apps | ForEach-Object { $_.displayName }) -join ', '
        $youtube = @($apps | Where-Object { $_.appId -eq $script:YouTubeAppId -and $_.transportId -and (@($_.namespaces | ForEach-Object { $_.name }) -contains $script:NsYouTube) })
        if (-not $youtube.Count) { $answer.State = 'not-running'; return $answer }
        $answer.State = 'no-screen-id'
        $transport = $youtube[0].transportId
        Send-CastJson $channel.Stream $transport $script:NsConnection @{ type = 'CONNECT' }
        Send-CastJson $channel.Stream $transport $script:NsYouTube @{ type = 'getMdxSessionStatus' }
        try { $reply = Receive-CastReply $channel.Stream $script:NsYouTube 'mdxSessionStatus' ((Get-Date).AddSeconds($TimeoutSeconds)) }
        catch [IO.IOException] { return $answer }
        if ($null -eq $reply -or $null -eq $reply.data) { return $answer }
        $answer.Fields = @($reply.data.PSObject.Properties.Name)
        if ($reply.data.screenId) { $answer.ScreenId = [string]$reply.data.screenId; $answer.State = 'ok' }
        return $answer
    } finally {
        $channel.Tcp.Close()
    }
}

Export-ModuleMember -Function New-MdnsQuery, Read-MdnsRecords, Get-CastDevicesFromRecords, Find-CastDevices,
    ConvertTo-CastMessage, ConvertFrom-CastMessage, Write-CastFrame, Read-CastFrame, Get-CastStatus, Get-CastScreenId
