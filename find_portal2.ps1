# Auto-detect Steam Portal 2 installation without hardcoded user paths.
$candidates = @()

$steam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -Name 'SteamPath' -ErrorAction SilentlyContinue).SteamPath
if (-not $steam) {
    $steam = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -Name 'InstallPath' -ErrorAction SilentlyContinue).InstallPath
}

if ($steam) {
    $candidates += [System.IO.Path]::Combine($steam, 'steamapps\common\Portal 2')
    $vdf = [System.IO.Path]::Combine($steam, 'steamapps\libraryfolders.vdf')
    if (Test-Path $vdf) {
        foreach ($line in (Get-Content $vdf -ErrorAction SilentlyContinue)) {
            if ($line -match '"path"\s+"([^"]+)"') {
                $lib = $matches[1] -replace '\\\\', '\'
                $candidates += [System.IO.Path]::Combine($lib, 'steamapps\common\Portal 2')
            }
        }
    }
}

$found = $candidates | Where-Object {
    (Test-Path (Join-Path $_ 'portal2.exe')) -and (Test-Path (Join-Path $_ 'portal2\pak01_dir.vpk'))
} | Select-Object -First 1

if ($found) {
    Write-Output $found
}
