# Runs fs_reload_host.exe and touches fs_reload_guest.dll to trigger a reload.

$out = Join-Path $PSScriptRoot 'out'
$guest = Join-Path $out 'fs_reload_guest.dll'
$exe = Join-Path $out 'fs_reload_host.exe'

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
