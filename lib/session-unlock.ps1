Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'core.ps1')
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$cfg = Get-BridgeConfig
$cliPath = Resolve-KeepassxcCli $cfg

if (-not $cliPath) {
    [System.Windows.Forms.MessageBox]::Show(
        "keepassxc-cli.exe was not found in standard locations.`r`nPlease locate keepassxc-cli.exe.",
        "kpx-sshveil - Locate KeePassXC CLI",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null

    $ofdCli = New-Object System.Windows.Forms.OpenFileDialog
    $ofdCli.Title = 'Select keepassxc-cli.exe'
    $ofdCli.Filter = 'keepassxc-cli.exe|keepassxc-cli.exe|Executable (*.exe)|*.exe'
    if ($ofdCli.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        exit 1
    }
    $cliPath = $ofdCli.FileName
    $cfg.keepassxcCliPath = ConvertTo-PortablePath $cliPath
    Save-BridgeConfig $cfg
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'kpx-sshveil - Unlock Vault'
$form.ClientSize = New-Object System.Drawing.Size(480, 348)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.TopMost = $true
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

$lblDb = New-Object System.Windows.Forms.Label
$lblDb.Text = 'Select one vault to unlock:'
$lblDb.SetBounds(16, 14, 440, 20)
$form.Controls.Add($lblDb)

$lv = New-Object System.Windows.Forms.ListView
$lv.View = 'Details'
$lv.FullRowSelect = $true
$lv.MultiSelect = $false
$lv.HideSelection = $false
$lv.HeaderStyle = 'Nonclickable'
$lv.SetBounds(16, 38, 448, 130)
[void]$lv.Columns.Add('Vault', 210)
[void]$lv.Columns.Add('Status', 214)
$form.Controls.Add($lv)

$btnFolder = New-Object System.Windows.Forms.Button
$btnFolder.Text = 'Open folder'
$btnFolder.SetBounds(16, 174, 100, 27)
$form.Controls.Add($btnFolder)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = 'Refresh'
$btnRefresh.SetBounds(122, 174, 88, 27)
$form.Controls.Add($btnRefresh)

$lblPw = New-Object System.Windows.Forms.Label
$lblPw.Text = 'Master Password:'
$lblPw.SetBounds(16, 212, 440, 20)
$form.Controls.Add($lblPw)

$txtPw = New-Object System.Windows.Forms.TextBox
$txtPw.SetBounds(16, 234, 448, 24)
$txtPw.UseSystemPasswordChar = $true
$form.Controls.Add($txtPw)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.SetBounds(16, 264, 448, 34)
$form.Controls.Add($lblStatus)

$btnOk = New-Object System.Windows.Forms.Button
$btnOk.Text = 'Unlock'
$btnOk.SetBounds(270, 306, 94, 30)
$form.Controls.Add($btnOk)

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Text = 'Cancel'
$btnCancel.SetBounds(370, 306, 94, 30)
$btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($btnCancel)

$form.AcceptButton = $btnOk
$form.CancelButton = $btnCancel

function Set-Status([string]$Text, [bool]$IsError) {
    $lblStatus.ForeColor = if ($IsError) { [System.Drawing.Color]::Firebrick } else { [System.Drawing.Color]::DimGray }
    $lblStatus.Text = $Text
}

function Update-VaultList {
    $lv.Items.Clear()
    $info = Get-SessionInfo
    $dbs = @(Get-VaultDatabases)
    foreach ($db in $dbs) {
        $state = 'LOCKED'
        if ($info -and $info.DbFullPath -eq $db.FullName) {
            $state = "UNLOCKED until $($info.ExpiresLocal.ToString('yyyy-MM-dd HH:mm'))"
        }
        $item = New-Object System.Windows.Forms.ListViewItem($db.BaseName)
        [void]$item.SubItems.Add($state)
        $item.Tag = $db.FullName
        [void]$lv.Items.Add($item)
    }
    $btnOk.Enabled = ($dbs.Count -gt 0)
    if ($dbs.Count -eq 0) {
        Set-Status 'No .kdbx found. Click "Open folder", save your database there, then click Refresh.' $true
        return
    }
    if ($dbs.Count -eq 1) { $lv.Items[0].Selected = $true }
    Set-Status "Unlocking a vault locks the previous one. Session: $($cfg.sessionHours) hours." $false
}

$btnFolder.Add_Click({ Start-Process explorer.exe -ArgumentList ('"' + (Get-VaultDir) + '"') })
$btnRefresh.Add_Click({ Update-VaultList })
$lv.Add_SelectedIndexChanged({ $txtPw.Text = '' })

$btnOk.Add_Click({
    if ($lv.SelectedItems.Count -ne 1) {
        Set-Status 'Select a vault first.' $true
        return
    }
    $selectedDb = [string]$lv.SelectedItems[0].Tag
    if (-not (Test-Path -LiteralPath $selectedDb)) {
        Update-VaultList
        Set-Status 'That file no longer exists. The list has been refreshed.' $true
        return
    }
    if ([string]::IsNullOrEmpty($txtPw.Text)) {
        Set-Status 'Master Password cannot be empty.' $true
        [void]$txtPw.Focus()
        return
    }

    $btnOk.Enabled = $false
    Set-Status 'Verifying database...' $false
    $form.Refresh()

    try {
        $hours = [double]$cfg.sessionHours
        if ($hours -le 0) { $hours = 8 }
        if (-not (Switch-VaultSession $cliPath $selectedDb $txtPw.Text $hours)) {
            Set-Status 'Failed: wrong Master Password, or the database needs a key file (not supported).' $true
            $txtPw.SelectAll()
            [void]$txtPw.Focus()
            $btnOk.Enabled = $true
            return
        }

        $name = Get-VaultName $selectedDb
        $entries = @(Get-SshEntries $cliPath $selectedDb $txtPw.Text)
        $txtPw.Text = ''
        $expStr = (Get-SessionInfo).ExpiresLocal.ToString('yyyy-MM-dd HH:mm')
        Write-AuditLog 'UNLOCK' $name "hosts=$($entries.Count) expires=$expStr" 'OK'

        [System.Windows.Forms.MessageBox]::Show(
            $form,
            "Vault unlocked: $name`r`n`r`nSSH Hosts : $($entries.Count)`r`nExpires   : $expStr`r`n`r`nAll other vaults are locked. Run lock.cmd anytime to revoke access.",
            'kpx-sshveil - Unlocked',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null

        $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $form.Close()
    } catch {
        Set-Status "Error: $($_.Exception.Message)" $true
        $btnOk.Enabled = $true
    }
})

$form.Add_Shown({
    $form.Activate()
    Update-VaultList
    if ($lv.SelectedItems.Count -eq 1) { [void]$txtPw.Focus() } else { [void]$lv.Focus() }
})

[void]$form.ShowDialog()
