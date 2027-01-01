Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'core.ps1')

function Show-Usage {
    Write-Output 'Usage: ssh-bridge.cmd <command> [args]'
    Write-Output '  ssh-bridge.cmd status'
    Write-Output '  ssh-bridge.cmd list'
    Write-Output '  ssh-bridge.cmd run  <host-name> "<remote-command>"'
    Write-Output '  ssh-bridge.cmd sudo <host-name> "<remote-command>"'
}

# Write-Error would end the script here (ErrorActionPreference is Stop) and lose the exit code.
function Write-BridgeError([string]$Message) {
    [Console]::Error.WriteLine("ERROR: $Message")
}

function Request-SudoApproval([string]$DeviceName, [string]$EndpointDisplay, [string]$CommandText) {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()

    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'kpx-sshveil - Sudo Approval'
    $form.Size = New-Object System.Drawing.Size(520, 300)
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true
    $form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $lblHeader = New-Object System.Windows.Forms.Label
    $lblHeader.Text = "Agent requests SUDO access on: $DeviceName ($EndpointDisplay)"
    $lblHeader.Font = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $lblHeader.Location = New-Object System.Drawing.Point(16, 16)
    $lblHeader.Size = New-Object System.Drawing.Size(472, 38)
    $form.Controls.Add($lblHeader)

    $lblCmd = New-Object System.Windows.Forms.Label
    $lblCmd.Text = 'Initial requested command:'
    $lblCmd.Location = New-Object System.Drawing.Point(16, 58)
    $lblCmd.Size = New-Object System.Drawing.Size(472, 18)
    $form.Controls.Add($lblCmd)

    $txtCmd = New-Object System.Windows.Forms.TextBox
    $txtCmd.Multiline = $true
    $txtCmd.ReadOnly = $true
    $txtCmd.ScrollBars = 'Vertical'
    $txtCmd.BackColor = [System.Drawing.Color]::WhiteSmoke
    $txtCmd.Font = New-Object System.Drawing.Font('Consolas', 9)
    $txtCmd.Location = New-Object System.Drawing.Point(16, 80)
    $txtCmd.Size = New-Object System.Drawing.Size(472, 92)
    $txtCmd.Text = $CommandText
    $form.Controls.Add($txtCmd)

    $lblNote = New-Object System.Windows.Forms.Label
    $lblNote.Text = 'Granting allows sudo on this host for the remainder of the active session (until expiry or lock.cmd).'
    $lblNote.ForeColor = [System.Drawing.Color]::DimGray
    $lblNote.Location = New-Object System.Drawing.Point(16, 180)
    $lblNote.Size = New-Object System.Drawing.Size(472, 34)
    $form.Controls.Add($lblNote)

    $btnAllow = New-Object System.Windows.Forms.Button
    $btnAllow.Text = 'Allow Session'
    $btnAllow.Location = New-Object System.Drawing.Point(242, 220)
    $btnAllow.Size = New-Object System.Drawing.Size(120, 32)
    $btnAllow.DialogResult = [System.Windows.Forms.DialogResult]::Yes
    $form.Controls.Add($btnAllow)

    $btnDeny = New-Object System.Windows.Forms.Button
    $btnDeny.Text = 'Deny'
    $btnDeny.Location = New-Object System.Drawing.Point(370, 220)
    $btnDeny.Size = New-Object System.Drawing.Size(118, 32)
    $btnDeny.DialogResult = [System.Windows.Forms.DialogResult]::No
    $form.Controls.Add($btnDeny)

    $form.CancelButton = $btnDeny
    $form.Add_Shown({
        $form.Activate()
        $btnDeny.Focus()
    })

    $res = $form.ShowDialog()
    $form.Dispose()
    return ($res -eq [System.Windows.Forms.DialogResult]::Yes)
}

if ($args.Count -lt 1) {
    Show-Usage
    exit 1
}

$action = ([string]$args[0]).Trim().ToLowerInvariant()
if ($action -in @('-h', '--help', 'help')) {
    Show-Usage
    exit 0
}

$cfg = Get-BridgeConfig
$cliPath = Resolve-KeepassxcCli $cfg
if (-not $cliPath) {
    Write-BridgeError 'keepassxc-cli.exe not found. Ask the owner to run unlock.cmd first.'
    exit 2
}


if ($action -eq 'status') {
    try {
        $active = Get-ActiveMasterSession
        $rem = $active.ExpiresLocal - (Get-Date)
        $mins = [Math]::Max(0, [int]$rem.TotalMinutes)
        Write-Output "STATUS: UNLOCKED (expires $($active.ExpiresLocal.ToString('yyyy-MM-dd HH:mm')), ~$mins min remaining)"
        Write-Output "VAULT: $(Get-VaultName $active.Session.dbFullPath)"
        exit 0
    } catch {
        Write-Output "STATUS: LOCKED ($($_.Exception.Message))"
        exit 1
    }
}

try {
    $active = Get-ActiveMasterSession
} catch {
    Write-BridgeError $_.Exception.Message
    exit 2
}

$masterPw = $active.MasterPassword
$dbFull = [string]$active.Session.dbFullPath
$vaultName = Get-VaultName $dbFull

try {
    if ($action -eq 'list') {
        $entries = @(Get-SshEntries $cliPath $dbFull $masterPw)
        Write-AuditLog 'LIST' $vaultName "count=$($entries.Count)" 'OK'
        if ($entries.Count -eq 0) {
            Write-Output 'NO_ENTRIES: No SSH entries found in KeePassXC database.'
            exit 0
        }
        ($entries | Select-Object @{ Name = 'Vault'; Expression = { $vaultName } }, Name, Host, Port, Username, EntryPath | Format-Table -AutoSize | Out-String).Trim() | Write-Output
        exit 0
    }

    if ($action -notin @('run', 'sudo')) {
        Write-BridgeError "Unknown command '$action'. Expected: status, list, run, or sudo."
        Show-Usage
        exit 1
    }

    if ($args.Count -lt 3) {
        Write-BridgeError "Missing arguments. Expected: ssh-bridge.cmd $action <host-name> `"<remote-command>`""
        exit 1
    }

    $targetQuery = ([string]$args[1]).Trim()
    $remoteCmd = (($args[2..($args.Count - 1)] | ForEach-Object { [string]$_ }) -join ' ').Trim()
    if ([string]::IsNullOrWhiteSpace($remoteCmd)) {
        Write-BridgeError 'Remote command cannot be empty.'
        exit 1
    }

    try {
        $targetQuery = Resolve-TargetQuery $targetQuery $vaultName @(Get-VaultDatabases | ForEach-Object { $_.BaseName })
    } catch {
        Write-AuditLog $action.ToUpperInvariant() $targetQuery $_.Exception.Message 'ERR'
        Write-BridgeError $_.Exception.Message
        exit 2
    }

    $entries = @(Get-SshEntries $cliPath $dbFull $masterPw)
    $matched = @($entries | Where-Object {
        [string]::Equals($_.EntryPath, $targetQuery, [System.StringComparison]::OrdinalIgnoreCase)
    })
    if ($matched.Count -eq 0) {
        $matched = @($entries | Where-Object {
            [string]::Equals($_.Name, $targetQuery, [System.StringComparison]::OrdinalIgnoreCase)
        })
    }

    if ($matched.Count -eq 0) {
        Write-AuditLog $action.ToUpperInvariant() $targetQuery 'Host not found' 'ERR'
        Write-BridgeError "Host '$targetQuery' not found in KeePassXC. Run 'ssh-bridge.cmd list' to inspect available hosts."
        exit 2
    }
    if ($matched.Count -gt 1) {
        $paths = ($matched | ForEach-Object { $_.EntryPath }) -join ', '
        Write-BridgeError "Ambiguous host name '$targetQuery' matched multiple entries ($paths). Specify full EntryPath."
        exit 2
    }

    $device = $matched[0]
    $auditTarget = "${vaultName}:$($device.Name)"
    if ([string]::IsNullOrWhiteSpace($device.Username)) {
        Write-BridgeError "KeePassXC entry '$($device.Name)' has no Username configured."
        exit 2
    }

    $pwRes = Invoke-KeepassxcCli $cliPath $masterPw @('show', '-q', '-s', '-a', 'Password', $dbFull, $device.EntryPath)
    if ($pwRes.ExitCode -ne 0) {
        throw "Failed to retrieve credentials for '$($device.Name)'."
    }
    $devicePw = ($pwRes.StdOut -replace "\r?\n$", '')

    if ($action -eq 'sudo') {
        $approvedList = @()
        if ($null -ne $active.Session.approvedSudoTargets) {
            $approvedList = @($active.Session.approvedSudoTargets | ForEach-Object { [string]$_ })
        }
        $alreadyApproved = $false
        foreach ($item in $approvedList) {
            if ([string]::Equals($item, $device.EntryPath, [System.StringComparison]::OrdinalIgnoreCase)) {
                $alreadyApproved = $true
                break
            }
        }

        if (-not $alreadyApproved) {
            $epDisp = "$($device.Username)@$($device.Host):$($device.Port)"
            $allowed = Request-SudoApproval $auditTarget $epDisp $remoteCmd
            if (-not $allowed) {
                Write-AuditLog 'SUDO_DENIED' $auditTarget $remoteCmd 'DENIED'
                Write-BridgeError "DENIED: Sudo request rejected by owner for '$($device.Name)'."
                exit 3
            }
            # The owner may have locked or switched vaults while the dialog was open.
            try { $now = Get-ActiveMasterSession } catch { $now = $null }
            if ($null -eq $now -or $now.Session.cipherB64 -ne $active.Session.cipherB64) {
                Write-AuditLog 'SUDO_DENIED' $auditTarget 'Session changed during approval' 'DENIED'
                Write-BridgeError 'DENIED: Session was locked or switched during sudo approval.'
                exit 3
            }
            $active = $now
            $approvedList = @($active.Session.approvedSudoTargets | Where-Object { $_ } | ForEach-Object { [string]$_ })
            $approvedList += $device.EntryPath
            $active.Session.approvedSudoTargets = $approvedList
            Save-SessionMetadata $active.Session
            Write-AuditLog 'SUDO_APPROVED' $auditTarget 'Approved for active session' 'OK'
        }
    }

    $sshCmd = (Get-Command 'C:\Windows\System32\OpenSSH\ssh.exe' -ErrorAction SilentlyContinue)
    $sshExe = if ($sshCmd) { $sshCmd.Source } else { (Get-Command 'ssh.exe' -ErrorAction Stop).Source }

    $stateDir = Get-StateDir
    $knownHosts = Join-Path $stateDir 'known_hosts'
    $askpassBat = Join-Path $PSScriptRoot 'ssh-askpass.cmd'

    $oneTimeEntropy = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($oneTimeEntropy)
    $rng.Dispose()

    $keyFile = Join-Path $stateDir ("ask-" + [Guid]::NewGuid().ToString('N') + ".key")
    [System.IO.File]::WriteAllBytes($keyFile, $oneTimeEntropy)

    $pwBytes = [System.Text.Encoding]::UTF8.GetBytes($devicePw)
    try {
        $cipherBytes = [System.Security.Cryptography.ProtectedData]::Protect(
            $pwBytes,
            $oneTimeEntropy,
            [System.Security.Cryptography.DataProtectionScope]::CurrentUser
        )
    } finally {
        [Array]::Clear($pwBytes, 0, $pwBytes.Length)
        [Array]::Clear($oneTimeEntropy, 0, $oneTimeEntropy.Length)
    }

    $connTimeout = if ($cfg.sshConnectTimeoutSeconds -gt 0) { [int]$cfg.sshConnectTimeoutSeconds } else { 10 }
    $finalRemoteCmd = $remoteCmd
    if ($action -eq 'sudo') {
        $cmdB64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($remoteCmd))
        $finalRemoteCmd = "sudo -S -p '' -- sh -c 'exec </dev/null; CMD=`$(printf %s `"`$1`" | base64 -d) && eval `"`$CMD`"' sh $cmdB64"
    }

    $sshArgs = @(
        '-T',
        '-p', ([string]$device.Port),
        '-o', 'StrictHostKeyChecking=accept-new',
        '-o', "UserKnownHostsFile=$knownHosts",
        '-o', "ConnectTimeout=$connTimeout",
        '-o', 'ServerAliveInterval=15',
        '-o', 'ServerAliveCountMax=3',
        '-o', 'NumberOfPasswordPrompts=1',
        '-o', 'PubkeyAuthentication=no',
        '-o', 'PreferredAuthentications=keyboard-interactive,password',
        "$($device.Username)@$($device.Host)",
        $finalRemoteCmd
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $sshExe
    $psi.Arguments = Join-Win32Args $sshArgs
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $psi.EnvironmentVariables['SSH_ASKPASS'] = $askpassBat
    $psi.EnvironmentVariables['SSH_ASKPASS_REQUIRE'] = 'force'
    $psi.EnvironmentVariables['DISPLAY'] = '1'
    $psi.EnvironmentVariables['KPX_SSHVEIL_ASKPASS_KEYFILE'] = $keyFile
    $psi.EnvironmentVariables['KPX_SSHVEIL_ASKPASS_CIPHER'] = [Convert]::ToBase64String($cipherBytes)

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi

    try {
        [void]$proc.Start()
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()

        if ($action -eq 'sudo') {
            $proc.StandardInput.Write($devicePw + "`n")
            $proc.StandardInput.Flush()
        }
        $proc.StandardInput.Close()

        if (-not $proc.WaitForExit(300000)) {
            try { $proc.Kill() } catch {}
            Write-AuditLog $action.ToUpperInvariant() $auditTarget "TIMEOUT: $remoteCmd" 'TIMEOUT'
            throw 'Remote SSH command exceeded 5-minute timeout.'
        }
        [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask))

        $secretsToRedact = @($devicePw, $masterPw)
        $cleanOut = Redact-Secrets $outTask.Result $secretsToRedact
        $cleanErr = Redact-Secrets $errTask.Result $secretsToRedact

        $exitCode = $proc.ExitCode
        Write-AuditLog $action.ToUpperInvariant() $auditTarget $remoteCmd "EXIT_$exitCode"

        if (-not [string]::IsNullOrEmpty($cleanOut)) {
            [Console]::Out.Write($cleanOut)
            if (-not $cleanOut.EndsWith("`n")) { [Console]::Out.WriteLine() }
        }
        if (-not [string]::IsNullOrEmpty($cleanErr)) {
            [Console]::Error.Write($cleanErr)
            if (-not $cleanErr.EndsWith("`n")) { [Console]::Error.WriteLine() }
        }
        exit $exitCode
    } finally {
        if (Test-Path -LiteralPath $keyFile) {
            Remove-Item -LiteralPath $keyFile -Force -ErrorAction SilentlyContinue
        }
        $devicePw = $null
    }
} finally {
    $masterPw = $null
}