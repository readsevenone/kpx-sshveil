Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security

function Get-BridgeRoot {
    return (Split-Path -Parent $PSScriptRoot)
}

function Get-VaultDir {
    $v = Join-Path (Get-BridgeRoot) 'vault'
    if (-not (Test-Path -LiteralPath $v)) {
        New-Item -ItemType Directory -Path $v -Force | Out-Null
    }
    return $v
}
function Get-StateDir {
    $dir = Join-Path $env:LOCALAPPDATA 'kpx-sshveil'
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    return $dir
}

function Get-ConfigPath {
    return (Join-Path (Get-BridgeRoot) 'config.json')
}

function Get-BridgeConfig {
    $cfgPath = Get-ConfigPath
    if (-not (Test-Path -LiteralPath $cfgPath)) {
        $default = [ordered]@{
            keepassxcCliPath         = 'auto'
            sessionHours             = 8
            sshConnectTimeoutSeconds = 10
        }
        Save-BridgeConfig $default
    }
    $raw = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8
    return ($raw | ConvertFrom-Json)
}

function Save-BridgeConfig($ConfigObj) {
    $cfgPath = Get-ConfigPath
    if (Test-Path -LiteralPath $cfgPath) { attrib -R $cfgPath 2>$null }
    $json = $ConfigObj | ConvertTo-Json -Depth 5
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($cfgPath, $json + "`r`n", $enc)
}

function Resolve-BridgePath([string]$InputPath) {
    if ([string]::IsNullOrWhiteSpace($InputPath)) { return $null }
    if ([System.IO.Path]::IsPathRooted($InputPath)) {
        return [System.IO.Path]::GetFullPath($InputPath)
    }
    return [System.IO.Path]::GetFullPath((Join-Path (Get-BridgeRoot) $InputPath))
}

function ConvertTo-PortablePath([string]$FullPath) {
    $root = [System.IO.Path]::GetFullPath((Get-BridgeRoot)).TrimEnd('\') + '\'
    $full = [System.IO.Path]::GetFullPath($FullPath)
    if ($full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
        $rel = $full.Substring($root.Length).Replace('\', '/')
        return './' + $rel
    }
    return $full
}

function Resolve-KeepassxcCli($ConfigObj) {
    $configured = [string]$ConfigObj.keepassxcCliPath
    if (-not [string]::IsNullOrWhiteSpace($configured) -and $configured -ne 'auto') {
        $p = Resolve-BridgePath $configured
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }

    $root = Get-BridgeRoot
    $candidates = @(
        (Join-Path $root 'KeePassXC\keepassxc-cli.exe'),
        (Join-Path (Split-Path -Parent $root) 'KeePassXC\keepassxc-cli.exe'),
        'C:\Program Files\KeePassXC\keepassxc-cli.exe',
        'C:\Program Files (x86)\KeePassXC\keepassxc-cli.exe'
    )
    $cmd = Get-Command 'keepassxc-cli.exe' -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { $candidates += $cmd.Source }

    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    return $null
}

function Format-Win32Arg([string]$Arg) {
    if ($null -eq $Arg -or $Arg.Length -eq 0) { return '""' }
    if ($Arg -notmatch '[\s"]') { return $Arg }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $bsCount = 0
    foreach ($ch in $Arg.ToCharArray()) {
        if ($ch -eq '\') {
            $bsCount++
        } elseif ($ch -eq '"') {
            [void]$sb.Append(('\' * ($bsCount * 2 + 1)))
            [void]$sb.Append('"')
            $bsCount = 0
        } else {
            if ($bsCount -gt 0) {
                [void]$sb.Append(('\' * $bsCount))
                $bsCount = 0
            }
            [void]$sb.Append($ch)
        }
    }
    if ($bsCount -gt 0) {
        [void]$sb.Append(('\' * ($bsCount * 2)))
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Join-Win32Args([string[]]$ArgList) {
    return (($ArgList | ForEach-Object { Format-Win32Arg $_ }) -join ' ')
}

function Invoke-KeepassxcCli([string]$CliPath, [string]$MasterPassword, [string[]]$CliArgs) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $CliPath
    $psi.Arguments = Join-Win32Args $CliArgs
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()

    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()

    $proc.StandardInput.WriteLine($MasterPassword)
    $proc.StandardInput.Close()

    if (-not $proc.WaitForExit(20000)) {
        try { $proc.Kill() } catch {}
        throw 'keepassxc-cli timed out after 20 seconds.'
    }
    [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask))

    return [PSCustomObject]@{
        ExitCode = $proc.ExitCode
        StdOut   = $outTask.Result
        StdErr   = $errTask.Result
    }
}

function Get-VaultDatabases {
    return @(Get-ChildItem -LiteralPath (Get-VaultDir) -Filter '*.kdbx' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -eq '.kdbx' } | Sort-Object BaseName)
}

function Get-VaultName([string]$DbPath) {
    return [System.IO.Path]::GetFileNameWithoutExtension($DbPath)
}

# Returns session metadata only (no decryption), or $null when locked or expired.
function Get-SessionInfo {
    $sf = Get-SessionFilePath
    if (-not (Test-Path -LiteralPath $sf) -or -not (Test-Path -LiteralPath 'HKCU:\Software\kpx-sshveil')) { return $null }
    try {
        $sess = Get-Content -LiteralPath $sf -Raw -Encoding UTF8 | ConvertFrom-Json
        $exp = [DateTime]::Parse($sess.expiresAtUtc).ToUniversalTime()
    } catch { return $null }
    if ([DateTime]::UtcNow -ge $exp) { return $null }
    return [PSCustomObject]@{
        DbFullPath   = [string]$sess.dbFullPath
        ExpiresLocal = $exp.ToLocalTime()
    }
}

# Verifies the password first, so a failed attempt leaves the current session untouched.
# On success the single session slot is replaced: the previous vault and its sudo grants are revoked.
function Switch-VaultSession([string]$CliPath, [string]$DbPath, [string]$MasterPassword, [double]$Hours) {
    $check = Invoke-KeepassxcCli $CliPath $MasterPassword @('ls', '-q', $DbPath)
    if ($check.ExitCode -ne 0) { return $false }
    Clear-MasterSession
    Save-MasterSession $DbPath $MasterPassword $Hours
    return $true
}

# Resolves "Vault:host" against the active vault. A bare host name is accepted only
# when a single database exists, so a vault switch can never redirect a command.
function Resolve-TargetQuery([string]$Query, [string]$ActiveVault, [string[]]$AllVaults) {
    foreach ($v in @($AllVaults | Sort-Object Length -Descending)) {
        if ($Query.StartsWith($v + ':', [System.StringComparison]::OrdinalIgnoreCase)) {
            if (-not [string]::Equals($v, $ActiveVault, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Vault '$v' is locked. Active vault: '$ActiveVault'. Ask the owner to unlock '$v' first."
            }
            return $Query.Substring($v.Length + 1).Trim()
        }
    }
    if (@($AllVaults).Count -gt 1) {
        throw "Multiple vaults exist. Specify the target as <Vault>:<host-name>, e.g. '${ActiveVault}:$Query'."
    }
    return $Query
}

function Get-SessionFilePath {
    return (Join-Path (Get-StateDir) 'session.json')
}

function Clear-MasterSession {
    $sf = Get-SessionFilePath
    if (Test-Path -LiteralPath $sf) {
        Remove-Item -LiteralPath $sf -Force -ErrorAction SilentlyContinue
    }
    $regPath = 'HKCU:\Software\kpx-sshveil'
    if (Test-Path -LiteralPath $regPath) {
        Remove-Item -LiteralPath $regPath -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Save-MasterSession([string]$DbFullPath, [string]$MasterPassword, [double]$Hours) {
    if ($Hours -le 0) { $Hours = 8 }
    $entropy = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($entropy)
    $rng.Dispose()

    $plainBytes = [System.Text.Encoding]::UTF8.GetBytes($MasterPassword)
    try {
        $cipherBytes = [System.Security.Cryptography.ProtectedData]::Protect(
            $plainBytes,
            $entropy,
            [System.Security.Cryptography.DataProtectionScope]::CurrentUser
        )
    } finally {
        [Array]::Clear($plainBytes, 0, $plainBytes.Length)
    }

    $regPath = 'HKCU:\Software\kpx-sshveil'
    if (-not (Test-Path -LiteralPath $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }
    Set-ItemProperty -LiteralPath $regPath -Name 'Entropy' -Value ([Convert]::ToBase64String($entropy))
    [Array]::Clear($entropy, 0, $entropy.Length)

    $now = [DateTime]::UtcNow
    $exp = $now.AddHours($Hours)
    $sessionObj = [ordered]@{
        dbFullPath          = [System.IO.Path]::GetFullPath($DbFullPath)
        createdAtUtc        = $now.ToString('o')
        expiresAtUtc        = $exp.ToString('o')
        cipherB64           = [Convert]::ToBase64String($cipherBytes)
        approvedSudoTargets = @()
    }
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Get-SessionFilePath), ($sessionObj | ConvertTo-Json -Depth 5), $enc)
}

function Save-SessionMetadata($SessionObj) {
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Get-SessionFilePath), ($SessionObj | ConvertTo-Json -Depth 5), $enc)
}

function Get-ActiveMasterSession {
    $sf = Get-SessionFilePath
    $regPath = 'HKCU:\Software\kpx-sshveil'
    if (-not (Test-Path -LiteralPath $sf) -or -not (Test-Path -LiteralPath $regPath)) {
        throw 'Session is locked. Ask the owner to run unlock.cmd first.'
    }

    $raw = Get-Content -LiteralPath $sf -Raw -Encoding UTF8
    $sess = $raw | ConvertFrom-Json
    $exp = [DateTime]::Parse($sess.expiresAtUtc).ToUniversalTime()
    if ([DateTime]::UtcNow -ge $exp) {
        Clear-MasterSession
        throw 'Session has expired. Ask the owner to run unlock.cmd again.'
    }

    $known = @(Get-VaultDatabases | ForEach-Object { $_.FullName })
    if ($known -notcontains [string]$sess.dbFullPath) {
        Clear-MasterSession
        throw 'The unlocked database is no longer in the vault folder. Ask the owner to run unlock.cmd again.'
    }

    $prop = Get-ItemProperty -LiteralPath $regPath -Name 'Entropy' -ErrorAction SilentlyContinue
    if (-not $prop -or [string]::IsNullOrWhiteSpace($prop.Entropy)) {
        Clear-MasterSession
        throw 'Session entropy key missing. Ask the owner to run unlock.cmd again.'
    }

    $entropy = [Convert]::FromBase64String($prop.Entropy)
    $cipherBytes = [Convert]::FromBase64String([string]$sess.cipherB64)
    try {
        $plainBytes = [System.Security.Cryptography.ProtectedData]::Unprotect(
            $cipherBytes,
            $entropy,
            [System.Security.Cryptography.DataProtectionScope]::CurrentUser
        )
        $pw = [System.Text.Encoding]::UTF8.GetString($plainBytes)
        [Array]::Clear($plainBytes, 0, $plainBytes.Length)
    } catch {
        Clear-MasterSession
        throw 'Session cannot be decrypted under current Windows user. Ask the owner to run unlock.cmd again.'
    } finally {
        [Array]::Clear($entropy, 0, $entropy.Length)
    }

    return [PSCustomObject]@{
        MasterPassword = $pw
        Session        = $sess
        ExpiresLocal   = $exp.ToLocalTime()
    }
}

function Parse-SshEndpoint([string]$RawUrl, [string]$EntryUser) {
    if ([string]::IsNullOrWhiteSpace($RawUrl)) { return $null }
    $trimmed = $RawUrl.Trim()
    if ($trimmed -match '^(?i)(https?|ftp|rdp|vnc|winbox)://') {
        return $null
    }
    $withScheme = if ($trimmed -match '^[a-zA-Z][a-zA-Z0-9+.-]*://') { $trimmed } else { 'ssh://' + $trimmed }
    $uri = $null
    if (-not [System.Uri]::TryCreate($withScheme, [System.UriKind]::Absolute, [ref]$uri)) {
        return $null
    }
    if ($uri.Scheme.ToLowerInvariant() -ne 'ssh') { return $null }
    if ([string]::IsNullOrWhiteSpace($uri.Host)) { return $null }

    $port = if ($uri.Port -gt 0) { $uri.Port } else { 22 }
    $user = $EntryUser
    if ([string]::IsNullOrWhiteSpace($user) -and -not [string]::IsNullOrWhiteSpace($uri.UserInfo)) {
        $user = ($uri.UserInfo -split ':')[0]
    }
    return [PSCustomObject]@{
        Host = $uri.Host
        Port = $port
        User = $user
    }
}

function Get-SshEntries([string]$CliPath, [string]$DbPath, [string]$MasterPassword) {
    $lsRes = Invoke-KeepassxcCli $CliPath $MasterPassword @('ls', '-q', '-R', '-f', $DbPath)
    if ($lsRes.ExitCode -ne 0) {
        throw 'Failed to read entry list from KeePassXC database.'
    }

    $lines = $lsRes.StdOut -split "`r?`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    $entries = @()
    foreach ($line in $lines) {
        $entryPath = $line.Trim()
        if ($entryPath.EndsWith('/')) { continue }
        if ($entryPath -match '^(?i)(Recycle Bin|Backup)/') { continue }

        $showRes = Invoke-KeepassxcCli $CliPath $MasterPassword @('show', '-q', '-a', 'Title', '-a', 'UserName', '-a', 'URL', $DbPath, $entryPath)
        if ($showRes.ExitCode -ne 0) { continue }

        $parts = $showRes.StdOut -split "`r?`n"
        $title = if ($parts.Count -ge 1) { $parts[0].Trim() } else { '' }
        $uname = if ($parts.Count -ge 2) { $parts[1].Trim() } else { '' }
        $url   = if ($parts.Count -ge 3) { $parts[2].Trim() } else { '' }

        if ([string]::IsNullOrWhiteSpace($title)) {
            $title = ($entryPath -split '/')[-1]
        }

        $ep = Parse-SshEndpoint $url $uname
        if ($null -eq $ep) { continue }

        $entries += [PSCustomObject]@{
            EntryPath = $entryPath
            Name      = $title
            Host      = $ep.Host
            Port      = $ep.Port
            Username  = $ep.User
        }
    }
    return $entries
}

function Write-AuditLog([string]$Action, [string]$Target, [string]$Detail, [string]$Status) {
    try {
        $logPath = Join-Path (Get-StateDir) 'audit.log'
        $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ssK')
        $cleanDetail = ($Detail -replace "[\r\n]+", ' ')
        if ($cleanDetail.Length -gt 300) {
            $cleanDetail = $cleanDetail.Substring(0, 300) + '...'
        }
        $line = "$ts`t$Status`t$Action`t$Target`t$cleanDetail`r`n"
        [System.IO.File]::AppendAllText($logPath, $line, (New-Object System.Text.UTF8Encoding($false)))
    } catch {}
}

function Redact-Secrets([string]$Text, [string[]]$Secrets) {
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $out = $Text
    foreach ($sec in $Secrets) {
        if ([string]::IsNullOrEmpty($sec)) { continue }
        $variants = New-Object System.Collections.Generic.List[string]
        $variants.Add($sec)
        $trimSec = $sec.Trim()
        if ($trimSec.Length -ge 3 -and -not $variants.Contains($trimSec)) {
            $variants.Add($trimSec)
        }
        try {
            $urlEnc = [System.Uri]::EscapeDataString($sec)
            if ($urlEnc.Length -ge 3 -and -not $variants.Contains($urlEnc)) { $variants.Add($urlEnc) }
        } catch {}
        try {
            $b64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($sec))
            if ($b64.Length -ge 4 -and -not $variants.Contains($b64)) { $variants.Add($b64) }
        } catch {}

        foreach ($v in $variants) {
            if ($v.Length -gt 0) {
                $out = $out.Replace($v, '[REDACTED]')
            }
        }
    }
    return $out
}