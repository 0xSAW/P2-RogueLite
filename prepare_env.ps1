param(
    [Parameter(Mandatory = $true)][string]$Portal2Dir,
    [Parameter(Mandatory = $true)][string]$ModDir
)

# 0. Clear save files on launch (no roguelite save system in v0.1; keeps Play going straight into a run)
$saveDir = [System.IO.Path]::Combine($ModDir, 'SAVE')
if (Test-Path $saveDir) {
    Remove-Item -Path $saveDir -Recurse -Force -ErrorAction SilentlyContinue
}

# 1. Generate a fresh random seed per launch so VScript randomizer never repeats the same start map
$seed = Get-Random -Minimum 1 -Maximum 2147483647
$seedFile = [System.IO.Path]::Combine($ModDir, 'scripts\vscripts\roguelite_seed.nut')
Set-Content -Path $seedFile -Value "::ROGUELITE_LAUNCH_SEED <- $seed;" -Encoding ASCII

# 2. Import Portal 2 master soundcaches so all game/UI audio works in the user's language
$modSoundCache = [System.IO.Path]::Combine($ModDir, 'maps\soundcache')
if (-not (Test-Path $modSoundCache)) { New-Item -ItemType Directory -Force -Path $modSoundCache | Out-Null }

$dlc2SoundCache = [System.IO.Path]::Combine($Portal2Dir, 'portal2_dlc2\maps\soundcache')
$baseSoundCache = [System.IO.Path]::Combine($Portal2Dir, 'portal2\maps\soundcache')
$sourceCacheDir = if (Test-Path $dlc2SoundCache) { $dlc2SoundCache } else { $baseSoundCache }

$modMaster = [System.IO.Path]::Combine($modSoundCache, '_master.cache')
if ((-not (Test-Path $modMaster)) -or ((Get-Item $modMaster).Length -lt 100000)) {
    if (Test-Path $sourceCacheDir) {
        Get-ChildItem -Path $sourceCacheDir -Filter '_master*.cache' -ErrorAction SilentlyContinue | ForEach-Object {
            Copy-Item -Path $_.FullName -Destination $modSoundCache -Force
        }
    }
}

# 3. Pack mod overrides (resource, scripts) into pak01_dir.vpk + pak01_000.vpk
$vpkExe = [System.IO.Path]::Combine($Portal2Dir, 'bin\vpk.exe')
if (Test-Path $vpkExe) {
    $stageDir = [System.IO.Path]::Combine($ModDir, '_vpk_stage')
    if (Test-Path $stageDir) { Remove-Item -Recurse -Force $stageDir }
    New-Item -ItemType Directory -Force -Path $stageDir | Out-Null

    $relFiles = @()
    foreach ($folder in @('materials', 'resource', 'scripts')) {
        $src = [System.IO.Path]::Combine($ModDir, $folder)
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination $stageDir -Recurse -Force
            Get-ChildItem -Path $src -Recurse -File | ForEach-Object {
                $rel = $_.FullName.Substring($ModDir.Length + 1) -replace '\\', '/'
                $relFiles += $rel
            }
        }
    }

    if ($relFiles.Count -gt 0) {
        $listFile = [System.IO.Path]::Combine($stageDir, '_vpk_files.txt')
        Set-Content -Path $listFile -Value $relFiles -Encoding ASCII

        Get-ChildItem -Path $ModDir -Filter 'pak01*.vpk' -ErrorAction SilentlyContinue | Remove-Item -Force

        Push-Location $stageDir
        try {
            & $vpkExe -M a pak01 "@_vpk_files.txt" | Out-Null
        } finally {
            Pop-Location
        }

        Get-ChildItem -Path $stageDir -Filter 'pak01*.vpk' -ErrorAction SilentlyContinue | ForEach-Object {
            Move-Item -Path $_.FullName -Destination $ModDir -Force
        }
    }

    if (Test-Path $stageDir) { Remove-Item -Recurse -Force $stageDir }
}

# 4. Configure hardware-appropriate video settings if cfg\video.txt does not exist yet
$cfgDir = [System.IO.Path]::Combine($ModDir, 'cfg')
if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null }

$modVideoCfg = [System.IO.Path]::Combine($cfgDir, 'video.txt')
$baseVideoCfg = [System.IO.Path]::Combine($Portal2Dir, 'portal2\cfg\video.txt')

if (-not (Test-Path $modVideoCfg)) {
    if (Test-Path $baseVideoCfg) {
        Copy-Item -Path $baseVideoCfg -Destination $modVideoCfg -Force
    } else {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        $width = 1920
        $height = 1080
        try {
            $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
            if ($bounds.Width -ge 800 -and $bounds.Height -ge 600) {
                $width = $bounds.Width
                $height = $bounds.Height
            }
        } catch {}

        $cores = [Environment]::ProcessorCount
        $cpuLevel = if ($cores -ge 4) { 2 } elseif ($cores -ge 2) { 1 } else { 0 }

        $vramBytes = 0
        $vendorId = '4318'
        $deviceId = '0'
        try {
            $gpu = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
                Where-Object { $_.AdapterRAM -gt 0 } |
                Sort-Object AdapterRAM -Descending |
                Select-Object -First 1
            if ($gpu) {
                $vramBytes = [uint64]$gpu.AdapterRAM
                if ($gpu.PNPDeviceID -match 'VEN_([0-9A-Fa-f]{4})&DEV_([0-9A-Fa-f]{4})') {
                    $vendorId = [Convert]::ToInt32($matches[1], 16).ToString()
                    $deviceId = [Convert]::ToInt32($matches[2], 16).ToString()
                }
            }
        } catch {}

        $gpuLevel = if ($vramBytes -ge 1073741824) { 3 } elseif ($vramBytes -ge 536870912) { 2 } else { 1 }
        $memLevel = 2
        $gpuMemLevel = if ($vramBytes -ge 1073741824) { 2 } else { 1 }

        $videoContent = @"
"VideoConfig"
{
	"setting.cpu_level"		"$cpuLevel"
	"setting.gpu_level"		"$gpuLevel"
	"setting.mat_antialias"		"4"
	"setting.mat_aaquality"		"0"
	"setting.mat_forceaniso"		"4"
	"setting.mat_vsync"		"0"
	"setting.mat_triplebuffered"		"0"
	"setting.mat_grain_scale_override"		"1"
	"setting.gpu_mem_level"		"$gpuMemLevel"
	"setting.mem_level"		"$memLevel"
	"setting.mat_queue_mode"		"-1"
	"setting.defaultres"		"$width"
	"setting.defaultresheight"		"$height"
	"setting.aspectratiomode"		"1"
	"setting.fullscreen"		"1"
	"setting.nowindowborder"		"0"
	"VendorID"		"$vendorId"
	"DeviceID"		"$deviceId"
}
"@
        Set-Content -Path $modVideoCfg -Value $videoContent -Encoding ASCII
    }
}
