Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'core.ps1')
Add-Type -AssemblyName System.Windows.Forms

Clear-MasterSession
Write-AuditLog 'LOCK' '-' 'Session and sudo grants revoked by owner' 'OK'

$topForm = New-Object System.Windows.Forms.Form
$topForm.TopMost = $true
$topForm.ShowInTaskbar = $false
$topForm.WindowState = 'Minimized'

[System.Windows.Forms.MessageBox]::Show(
    $topForm,
    "Session locked and all sudo grants revoked.",
    "kpx-sshveil - Locked",
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Information
) | Out-Null
$topForm.Dispose()