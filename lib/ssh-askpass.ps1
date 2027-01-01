$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Security

$keyFile = $env:KPX_SSHVEIL_ASKPASS_KEYFILE
$cipherB64 = $env:KPX_SSHVEIL_ASKPASS_CIPHER

if ([string]::IsNullOrWhiteSpace($keyFile) -or [string]::IsNullOrWhiteSpace($cipherB64)) {
    exit 1
}
if (-not (Test-Path -LiteralPath $keyFile)) {
    exit 1
}

try {
    $entropy = [System.IO.File]::ReadAllBytes($keyFile)
} finally {
    Remove-Item -LiteralPath $keyFile -Force -ErrorAction SilentlyContinue
}

$cipherBytes = [Convert]::FromBase64String($cipherB64)
$plainBytes = [System.Security.Cryptography.ProtectedData]::Unprotect(
    $cipherBytes,
    $entropy,
    [System.Security.Cryptography.DataProtectionScope]::CurrentUser
)
$plain = [System.Text.Encoding]::UTF8.GetString($plainBytes)
[Array]::Clear($plainBytes, 0, $plainBytes.Length)
[Array]::Clear($entropy, 0, $entropy.Length)
[Console]::Out.WriteLine($plain)