# Developer-only: a stand-in Google Cast device for the offline cast tests,
# listening on 127.0.0.1 only, speaking the Cast v2 channel over TLS with a
# throwaway certificate made in memory (never added to any certificate store).
# All data is made up. Dot-source it, then:
#   $cast = Start-TvCastStandIn; ...; Stop-TvCastStandIn $cast
#requires -Version 5.1

# A throwaway device chain (root, then a device certificate it signed), made in
# memory and trusted only through Set-CastForTest -Roots on 127.0.0.1.
function New-TvCastTestChain {
    param([int]$LeafBits = 2048, [string]$LeafUsage = 'DigitalSignature')
    $now = [DateTimeOffset]::UtcNow
    $hash = [Security.Cryptography.HashAlgorithmName]::SHA256
    $padding = [Security.Cryptography.RSASignaturePadding]::Pkcs1
    $rootRsa = [Security.Cryptography.RSACng]::new(2048)
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=Sample Cast Root', $rootRsa, $hash, $padding)
    $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new($true, $false, 0, $true))
    $root = $request.CreateSelfSigned($now.AddDays(-3), $now.AddDays(30))
    $leafRsa = [Security.Cryptography.RSACng]::new($LeafBits)
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=Sample Cast Device', $leafRsa, $hash, $padding)
    $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509KeyUsageExtension]::new([Security.Cryptography.X509Certificates.X509KeyUsageFlags]$LeafUsage, $true))
    $leaf = $request.Create($root, $now.AddDays(-2), $now.AddDays(20), [byte[]](1, 2, 3, 4))
    return [pscustomobject]@{ Root = $root; Leaf = $leaf; LeafRsa = $leafRsa }
}

function Add-TvCastBytes { param($Bytes, [int]$Field, [byte[]]$Value)
    Add-CastVarint $Bytes (($Field * 8) + 2)
    Add-CastVarint $Bytes $Value.Length
    $Bytes.AddRange($Value)
}

# The DeviceAuthMessage a device answers with; $Mode makes one thing wrong.
function New-TvCastAuthReply {
    param([object]$Chain, [byte[]]$Nonce, [byte[]]$Peer, [string]$Mode = 'good')
    $outer = [Collections.Generic.List[byte]]::new()
    if ($Mode -ceq 'error') {
        Add-TvCastBytes $outer 3 ([byte[]](8, 0))
        return ,$outer.ToArray()
    }
    $echo = [byte[]]$Nonce.Clone()
    if ($Mode -ceq 'wrongnonce') { $echo[0] = [byte]($echo[0] -bxor 1) }
    if ($Mode -ceq 'nononce') { $echo = [byte[]]@() }
    $signed = [Collections.Generic.List[byte]]::new()
    $signed.AddRange($echo)
    $signed.AddRange($Peer)
    if ($Mode -ceq 'otherpeer') { $signed[$signed.Count - 1] = [byte]($signed[$signed.Count - 1] -bxor 1) }
    $name = if ($Mode -ceq 'sha1') { [Security.Cryptography.HashAlgorithmName]::SHA1 } else { [Security.Cryptography.HashAlgorithmName]::SHA256 }
    $inner = [Collections.Generic.List[byte]]::new()
    Add-TvCastBytes $inner 1 ($Chain.LeafRsa.SignData($signed.ToArray(), $name, [Security.Cryptography.RSASignaturePadding]::Pkcs1))
    Add-TvCastBytes $inner 2 $Chain.Leaf.RawData
    if ($Chain.PSObject.Properties['Intermediates']) { foreach ($der in $Chain.Intermediates) { Add-TvCastBytes $inner 3 ([byte[]]$der) } }
    if ($echo.Length) { Add-TvCastBytes $inner 5 $echo }
    Add-CastVarint $inner 48; Add-CastVarint $inner $(if ($Mode -ceq 'sha1') { 0 } else { 1 })
    Add-TvCastBytes $outer 2 $inner.ToArray()
    return ,$outer.ToArray()
}

# One chain per test process, so two stand-ins share the root a test trusts.
$script:TvCastChain = $null
function Get-TvCastTestChain { if ($null -eq $script:TvCastChain) { $script:TvCastChain = New-TvCastTestChain }; return $script:TvCastChain }

$script:TvCastStandInServer = {
    param($State, $Listener, $Certificate, $Module, $Helpers)
    $ErrorActionPreference = 'Stop'
    Import-Module $Module -Force -DisableNameChecking
    . $Helpers
    Add-Type -AssemblyName System.Web.Extensions
    $json = [Web.Script.Serialization.JavaScriptSerializer]::new()
    $client = $null; $ssl = $null; $read = $null
    $bytes = New-Object byte[] 16384
    $buffer = [IO.MemoryStream]::new()
    function Send-Message([string]$Source, [string]$Namespace, $Body) {
        $frame = ConvertTo-CastFrame (ConvertTo-CastMessage $Source 'sender-0' $Namespace ($json.Serialize($Body)))
        $ssl.Write($frame, 0, $frame.Length); $ssl.Flush()
    }
    function Close-Client {
        if ($null -ne $ssl) { try { $ssl.Dispose() } catch {} }
        if ($null -ne $client) { try { $client.Close() } catch {} }
        $script:client = $null; $script:ssl = $null; $script:read = $null
        $buffer.SetLength(0)
    }
    while (-not $State.Quit) {
        try {
            if ($null -eq $client) {
                if (-not $Listener.Pending()) { Start-Sleep -Milliseconds 5; continue }
                $client = $Listener.AcceptTcpClient()
                $State.Connections++
                if ($State.Refuse) { $client.Close(); $client = $null; continue }
                $ssl = [Net.Security.SslStream]::new($client.GetStream(), $false)
                $ssl.AuthenticateAsServer($Certificate, $false, [Security.Authentication.SslProtocols]::Tls12, $false)
                $read = $ssl.ReadAsync($bytes, 0, $bytes.Length)
            }
            if ($State.Drop) { $State.Drop = $false; Close-Client; continue }
            while ($State.Push.Count -gt 0) {
                $item = $State.Push[0]; $State.Push.RemoveAt(0)
                Send-Message $item[0] $item[1] $item[2]
            }
            if (-not $read.Wait(10)) { continue }
            $count = $read.Result
            if ($count -le 0) { Close-Client; continue }
            $buffer.Write($bytes, 0, $count)
            $read = $ssl.ReadAsync($bytes, 0, $bytes.Length)
            foreach ($frame in (Read-CastFrames $buffer)) {
                $message = ConvertFrom-CastMessage $frame
                if ($message.Namespace -ceq 'urn:x-cast:com.google.cast.tp.deviceauth') {
                    $State.Challenges++
                    if ($State.AuthMode -ceq 'silent') { continue }
                    $challenge = @(Read-CastFields $message.Binary | Where-Object { $_.Field -eq 1 })[0].Bytes
                    $nonce = [byte[]]@(Read-CastFields $challenge | Where-Object { $_.Field -eq 2 })[0].Bytes
                    $reply = New-TvCastAuthReply $State.Chain $nonce $Certificate.RawData $State.AuthMode
                    $out = ConvertTo-CastFrame (ConvertTo-CastMessage 'receiver-0' 'sender-0' $message.Namespace -Binary $reply)
                    $ssl.Write($out, 0, $out.Length); $ssl.Flush()
                    continue
                }
                $body = $json.DeserializeObject($message.Payload)
                $type = [string]$body['type']
                $null = $State.Seen.Add([pscustomobject]@{ Namespace = $message.Namespace; Type = $type; Destination = $message.Destination; Source = $message.Source })
                $id = $body['requestId']
                switch -CaseSensitive ($type) {
                    'PING' { Send-Message $message.Destination $message.Namespace @{ type = 'PONG' } }
                    'GET_STATUS' {
                        if ($message.Namespace -ceq 'urn:x-cast:com.google.cast.receiver') {
                            Send-Message 'receiver-0' $message.Namespace @{ type = 'RECEIVER_STATUS'; requestId = $id; status = @{ applications = [object[]]@($State.Apps) } }
                        } elseif ($message.Namespace -ceq 'urn:x-cast:com.google.cast.media' -and $State.MediaAnswers) {
                            Send-Message $message.Destination $message.Namespace @{ type = 'MEDIA_STATUS'; requestId = $id; status = [object[]]@($State.Media) }
                        }
                    }
                    'getMdxSessionStatus' {
                        if ($State.CastScreen) { Send-Message $message.Destination $message.Namespace @{ type = 'mdxSessionStatus'; data = @{ screenId = $State.CastScreen; deviceId = 'SAMPLE' } } }
                    }
                }
            }
        } catch {
            $null = $State.Errors.Add($_.Exception.Message)
            Close-Client
        }
    }
    Close-Client
}

function New-TvCastYouTubeApp {
    param([string]$Session = 'session-1', [string]$Transport = 'transport-1')
    return @{ appId = '233637DE'; displayName = 'YouTube'; sessionId = $Session; transportId = $Transport
        namespaces = [object[]]@(@{ name = 'urn:x-cast:com.google.cast.media' }, @{ name = 'urn:x-cast:com.google.youtube.mdx' }) }
}

function Start-TvCastStandIn {
    $rsa = [Security.Cryptography.RSA]::Create(2048)
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=sample-cast', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
    $selfSigned = $request.CreateSelfSigned([DateTimeOffset]::UtcNow.AddDays(-1), [DateTimeOffset]::UtcNow.AddDays(1))
    $pfx = [byte[]]$selfSigned.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, 'sample')
    $certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new($pfx, 'sample')
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $state = [hashtable]::Synchronized(@{
        Quit = $false; Port = $listener.LocalEndpoint.Port; Connections = 0; Refuse = $false; Drop = $false
        Chain = (Get-TvCastTestChain); AuthMode = 'good'; Challenges = 0
        Apps = [Collections.ArrayList]::Synchronized([Collections.ArrayList]::new())
        Media = [Collections.ArrayList]::Synchronized([Collections.ArrayList]::new())
        MediaAnswers = $true; CastScreen = ''
        Push = [Collections.ArrayList]::Synchronized([Collections.ArrayList]::new())
        Seen = [Collections.ArrayList]::Synchronized([Collections.ArrayList]::new())
        Errors = [Collections.ArrayList]::Synchronized([Collections.ArrayList]::new())
    })
    $module = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\TvLounge.psm1'))
    $shell = [PowerShell]::Create()
    $null = $shell.AddScript($script:TvCastStandInServer).AddArgument($state).AddArgument($listener).AddArgument($certificate).AddArgument($module).AddArgument((Join-Path $PSScriptRoot 'TvCastStandIn.ps1'))
    $handle = $shell.BeginInvoke()
    return [pscustomobject]@{ State = $state; Listener = $listener; Shell = $shell; Handle = $handle; Certificate = $certificate; Rsa = $rsa; Root = (Get-TvCastTestChain).Root
        Device = [pscustomobject]@{ Name = 'Sample Cast'; Id = 'sample1'; Address = '127.0.0.1'; Port = $state.Port } }
}

function Stop-TvCastStandIn {
    param($StandIn)
    $StandIn.State.Quit = $true
    try { $null = $StandIn.Handle.AsyncWaitHandle.WaitOne(3000) } catch {}
    try { $StandIn.Listener.Stop() } catch {}
    try { $StandIn.Shell.Dispose() } catch {}
    try { $StandIn.Certificate.Dispose(); $StandIn.Rsa.Dispose() } catch {}
}
