# Runs a host against fs_reload_guest.dll and, after a short delay, updates the
# DLL's last write time the way a rebuild would, so cr.h asks the guest whether
# to reload.
#
#   .\run_demo.ps1 -Build before   # host built before the upgrade
#   .\run_demo.ps1 -Build after    # host built after the upgrade
param(
    [ValidateSet('before', 'after')]
    [string]$Build = 'after'
)

$out = Join-Path $PSScriptRoot 'out'
$guest = Join-Path $out 'fs_reload_guest.dll'
$exe = Join-Path $out "host_$($Build)_upgrade.exe"

foreach ($f in $guest, $exe) {
    if (-not (Test-Path $f)) {
        Write-Error "$f not found. Run build.cmd first."
        exit 1
    }
}

$job = Start-Job -ScriptBlock {
    param($guest)
    Start-Sleep -Milliseconds 1500
    (Get-Item $guest).LastWriteTime = Get-Date
} -ArgumentList $guest

& $exe $guest 5
$code = $LASTEXITCODE
Wait-Job $job | Out-Null
Remove-Job $job
exit $code
