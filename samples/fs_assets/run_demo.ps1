# Runs one host against fs_assets_guest.dll, with or without the guest's
# data file (fs_assets_guest.dat) present.
#
#   .\run_demo.ps1 -Build before -Assets present
#   .\run_demo.ps1 -Build after  -Assets missing
param(
    [ValidateSet('before', 'after')]
    [string]$Build = 'after',

    [ValidateSet('present', 'missing')]
    [string]$Assets = 'missing'
)

$out = Join-Path $PSScriptRoot 'out'
$guest = Join-Path $out 'fs_assets_guest.dll'
$dat = Join-Path $out 'fs_assets_guest.dat'
$exe = Join-Path $out "host_$($Build)_upgrade.exe"

foreach ($f in $guest, $exe) {
    if (-not (Test-Path $f)) {
        Write-Error "$f not found. Run build.cmd first."
        exit 1
    }
}

if ($Assets -eq 'present') {
    Set-Content -Path $dat -Value 'level data'
} else {
    Remove-Item $dat -ErrorAction SilentlyContinue
}

& $exe $guest
$code = $LASTEXITCODE
Write-Output ('host exit code: 0x{0:X8}' -f $code)
exit $code
