# Developer-only offline tests for Cast device authentication: the reply checks,
# the pinned roots, and the channel against a stand-in on 127.0.0.1 that answers
# wrongly in one way at a time. All certificates are throwaway.
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-TvCastAuth.ps1
#requires -Version 5.1
#requires -PSEdition Desktop
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $here 'TvLounge.psm1') -Force -DisableNameChecking
. (Join-Path $PSScriptRoot 'TvCastStandIn.ps1')
$script:checks = 0
function Assert-Check { param([bool]$Value, [string]$Message); if (-not $Value) { throw "FAILED: $Message" }; $script:checks++ }

# ------------------------------------------------------------ the roots shipped
$roots = @(Get-CastTrustRoots '192.168.1.20')
$sha = [Security.Cryptography.SHA256]::Create()
$prints = @($roots | ForEach-Object { ([BitConverter]::ToString($sha.ComputeHash([byte[]]$_)) -replace '-', '').ToLowerInvariant() })
Assert-Check (($prints -join ',') -ceq '809af14700b3fe2611ad597eb1584d6354313b64ccdb3390f097fa3e5826d6ca,caf6d1e37b532203e01a76bf07187bb731ccd38801565ab2211a2c0ab7f3bc46') 'exactly the two Google Cast roots are pinned'

# ------------------------------------------------------------ one reply
$chain = Get-TvCastTestChain
$test = [object[]]@(,$chain.Root.RawData)
$nonce = [byte[]](1..16)
function New-Peer { param([int]$From, [int]$To)
    $rsa = [Security.Cryptography.RSACng]::new(2048)
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=peer', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
    return ,$request.CreateSelfSigned([DateTimeOffset]::UtcNow.AddDays($From), [DateTimeOffset]::UtcNow.AddDays($To)).RawData
}
$peer = New-Peer -1 1
function Result { param([string]$Mode = 'good', [object]$Device = $chain, [byte[]]$Cert = $peer, [object[]]$Trust = $test)
    return (Test-CastDeviceAuth -Reply (New-TvCastAuthReply $Device $nonce $Cert $Mode) -Nonce $nonce -Peer $Cert -Roots $Trust)
}
Assert-Check ((Result) -ceq '') ('a genuine answer passes: ' + (Result))
foreach ($case in @(@('error', 'error_reply'), @('otherpeer', 'signature'), @('wrongnonce', 'nonce'), @('nononce', 'nonce'), @('sha1', 'digest'))) {
    $got = Result -Mode $case[0]
    Assert-Check ($got -ceq $case[1]) "$($case[0]) is refused as $($case[1]), got '$got'"
}
Assert-Check ((Result -Trust $roots) -ceq 'chain') 'a chain to another root is refused by the shipped roots'
Assert-Check ((Result -Cert (New-Peer -3 -1)) -ceq 'peer_validity') 'an expired TLS certificate is refused'
Assert-Check ((Result -Cert (New-Peer -1 30)) -ceq 'peer_validity') 'a TLS certificate valid too long is refused'
$weak = New-TvCastTestChain -LeafBits 1024
Assert-Check ((Result -Device $weak -Trust ([object[]]@(,$weak.Root.RawData))) -ceq 'certificate') 'a short device key is refused'
$usage = New-TvCastTestChain -LeafUsage 'KeyEncipherment'
Assert-Check ((Result -Device $usage -Trust ([object[]]@(,$usage.Root.RawData))) -ceq 'certificate') 'a device certificate not for signing is refused'

# A genuine device sends at least one intermediate: root, intermediate, device.
$hash = [Security.Cryptography.HashAlgorithmName]::SHA256
$padding = [Security.Cryptography.RSASignaturePadding]::Pkcs1
$now = [DateTimeOffset]::UtcNow
function New-Signed { param([string]$Name, [object]$Issuer, [object]$Key, [bool]$Ca, [string]$Aia = '', [string]$Limit = '')
    $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new("CN=$Name", $Key, $hash, $padding)
    if ($Ca) { $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new($true, $false, 0, $true)) }
    else {
        $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new($false, $false, 0, $true))
        $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509KeyUsageExtension]::new([Security.Cryptography.X509Certificates.X509KeyUsageFlags]::DigitalSignature, $true))
    }
    if ($Limit) {
        # NameConstraints: one permitted DNS name.
        $value = [byte[]](0x30, 0x0A, 0xA0, 0x08, 0x30, 0x06, 0x82, 0x04, 0x74, 0x65, 0x73, 0x74)
        $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509Extension]::new('2.5.29.30', $value, ($Limit -ceq 'critical')))
    }
    if ($Aia) {
        # AuthorityInfoAccess: one caIssuers URL.
        $url = [Text.Encoding]::ASCII.GetBytes($Aia)
        $inner = [byte[]](@(0x06, 0x08, 0x2B, 0x06, 0x01, 0x05, 0x05, 0x07, 0x30, 0x02, 0x86, $url.Length) + $url)
        $value = [byte[]](@(0x30, ($inner.Length + 2), 0x30, $inner.Length) + $inner)
        $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509Extension]::new('1.3.6.1.5.5.7.1.1', $value, $false))
    }
    return $request.Create($Issuer, $now.AddDays(-2), $now.AddDays(10), [Guid]::NewGuid().ToByteArray())
}
$midKey = [Security.Cryptography.RSACng]::new(2048)
$leafKey = [Security.Cryptography.RSACng]::new(2048)
$mid = New-Signed 'Sample Intermediate' $chain.Root $midKey $true
$midSigner = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::CopyWithPrivateKey($mid, $midKey)
$deep = [pscustomobject]@{ Leaf = (New-Signed 'Sample Deep Device' $midSigner $leafKey $false); LeafRsa = $leafKey; Intermediates = [object[]]@(,$mid.RawData) }
Assert-Check ((Result -Device $deep) -ceq '') ('a chain through an intermediate passes: ' + (Result -Device $deep))
$gap = [pscustomobject]@{ Leaf = $deep.Leaf; LeafRsa = $leafKey }
Assert-Check ((Result -Device $gap) -ceq 'chain') 'without its intermediate the chain is refused'

# A chain that does not hold is refused.
# Same name and key as the real intermediate, but not an authority.
$notCa = [pscustomobject]@{ Leaf = $deep.Leaf; LeafRsa = $leafKey; Intermediates = [object[]]@(,(New-Signed 'Sample Intermediate' $chain.Root $midKey $false).RawData) }
Assert-Check ((Result -Device $notCa) -ceq 'chain') 'an intermediate that is not an authority is refused'
$other = New-TvCastTestChain
$forged = [pscustomobject]@{ Leaf = $deep.Leaf; LeafRsa = $leafKey; Intermediates = [object[]]@(,(New-Signed 'Sample Intermediate' $other.Root $midKey $true).RawData) }
Assert-Check ((Result -Device $forged) -ceq 'chain') 'an intermediate no pinned root signed is refused'

# Only a plain DER certificate is loaded: a PFX or PKCS#7 bundle is refused
# before Windows imports it, as the device's own or as an intermediate.
foreach ($format in @('Pfx', 'Pkcs7')) {
    $kind = [Security.Cryptography.X509Certificates.X509ContentType]$format
    $wrapped = [pscustomobject]@{ Leaf = [pscustomobject]@{ RawData = [Security.Cryptography.X509Certificates.X509Certificate2Collection]::new($deep.Leaf).Export($kind) }; LeafRsa = $leafKey; Intermediates = $deep.Intermediates }
    Assert-Check ((Result -Device $wrapped) -ceq 'certificate') "a $format bundle as the device certificate is refused"
    $packed = [pscustomobject]@{ Leaf = $deep.Leaf; LeafRsa = $leafKey; Intermediates = [object[]]@(,[Security.Cryptography.X509Certificates.X509Certificate2Collection]::new($mid).Export($kind)) }
    Assert-Check ((Result -Device $packed) -ceq 'chain') "a $format bundle as an intermediate is refused"
}

# Name constraints are not enforced here, so an authority carrying them is refused.
foreach ($limit in @('critical', 'optional')) {
    $narrow = [pscustomobject]@{ Leaf = $deep.Leaf; LeafRsa = $leafKey; Intermediates = [object[]]@(,(New-Signed 'Sample Intermediate' $chain.Root $midKey $true '' $limit).RawData) }
    Assert-Check ((Result -Device $narrow) -ceq 'chain') "an intermediate with $limit name constraints is refused"
}

# An untrusted certificate that names where to fetch its issuer: nothing is fetched.
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$listener.Start()
try {
    $lost = New-TvCastTestChain
    $aia = 'http://127.0.0.1:' + $listener.LocalEndpoint.Port + '/' + [Guid]::NewGuid().ToString('N') + '.cer'
    $lostSigner = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::CopyWithPrivateKey((New-Signed 'Unsent Issuer' $lost.Root $midKey $true), $midKey)
    $bait = [pscustomobject]@{ Leaf = (New-Signed 'Sample Bait' $lostSigner $leafKey $false $aia); LeafRsa = $leafKey }
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Assert-Check ((Result -Device $bait) -ceq 'chain') 'a certificate with a missing issuer is refused'
    Start-Sleep -Milliseconds 500
    Assert-Check (-not $listener.Pending()) 'no address named in a device certificate is contacted'
    Assert-Check ($clock.ElapsedMilliseconds -lt 3000) "and the refusal is prompt ($($clock.ElapsedMilliseconds) ms)"
} finally { $listener.Stop() }
Assert-Check ((Test-CastDeviceAuth -Reply ([byte[]]@()) -Nonce $nonce -Peer $peer -Roots $test) -ceq 'no_response') 'an empty answer is refused'
Assert-Check ((Test-CastDeviceAuth -Reply ([byte[]](0x12, 0x7F, 1)) -Nonce $nonce -Peer $peer -Roots $test) -ceq 'broken') 'a broken answer is refused'

# ------------------------------------------------------------ the channel
$stand = Start-TvCastStandIn
try {
    Set-CastForTest @($stand.Device) -Roots @($stand.Root)
    Assert-Check (@(Get-CastTrustRoots '192.168.1.20').Count -eq 2 -and @(Get-CastTrustRoots '127.0.0.1').Count -eq 1) 'a test root counts for 127.0.0.1 only'
    $link = Open-CastLink '127.0.0.1' $stand.State.Port
    Assert-Check ($stand.State.Challenges -eq 1) 'the device is challenged'
    Close-CastLink $link
    Start-Sleep -Milliseconds 100
    foreach ($case in @(@('silent', 'no_reply'), @('otherpeer', 'signature'), @('error', 'error_reply'))) {
        $stand.State.AuthMode = $case[0]; $stand.State.Seen.Clear()
        $message = ''
        try { $null = Open-CastLink '127.0.0.1' $stand.State.Port -TimeoutMs 1000 } catch { $message = $_.Exception.Message }
        Start-Sleep -Milliseconds 100
        Assert-Check ($message -cmatch ('not verified: ' + $case[1])) "a $($case[0]) device gives no link: '$message'"
        Assert-Check ($stand.State.Seen.Count -eq 0) "nothing else reaches a $($case[0]) device"
    }
} finally { Stop-TvCastStandIn $stand }
Write-Output "TV cast auth: $script:checks checks passed."
