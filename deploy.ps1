[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Get-SteamLibraryPaths {
    $candidates = [System.Collections.Generic.List[string]]::new()

    $steamKey = Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    foreach ($value in @($steamKey.SteamPath, $steamKey.InstallPath)) {
        if ($value) { $candidates.Add(($value -replace '/', '\')) }
    }

    foreach ($value in @(
        'C:\Program Files (x86)\Steam',
        'C:\Program Files\Steam',
        'D:\Steam',
        'D:\SteamLibrary'
    )) {
        if (Test-Path -LiteralPath $value) { $candidates.Add($value) }
    }

    $libraries = [System.Collections.Generic.List[string]]::new()
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath (Join-Path $candidate 'steamapps\common\Mindustry\Mindustry.exe')) {
            $libraries.Add([System.IO.Path]::GetFullPath($candidate))
        }

        $libraryFile = Join-Path $candidate 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $libraryFile) {
            foreach ($line in Get-Content -LiteralPath $libraryFile) {
                if ($line -match '"path"\s+"([^"]+)"') {
                    $libraryPath = $matches[1] -replace '\\\\', '\'
                    $gameExe = Join-Path $libraryPath 'steamapps\common\Mindustry\Mindustry.exe'
                    if (Test-Path -LiteralPath $gameExe) {
                        $libraries.Add([System.IO.Path]::GetFullPath($libraryPath))
                    }
                }
            }
        }
    }

    return @($libraries | Select-Object -Unique)
}

$projectRoot = [System.IO.Path]::GetFullPath($PSScriptRoot)
$metadataPath = Join-Path $projectRoot 'mod.hjson'
if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf)) {
    throw "mod.hjson was not found in $projectRoot"
}

$metadata = Get-Content -LiteralPath $metadataPath -Raw
$nameMatch = [regex]::Match($metadata, '(?m)^\s*name\s*:\s*(.+?)\s*(?:#.*)?$')
if (-not $nameMatch.Success) {
    throw 'Could not read the mod name from mod.hjson.'
}
$modName = $nameMatch.Groups[1].Value.Trim().Trim('"').Trim("'")
if ($modName -notmatch '^[a-z0-9]+(?:-[a-z0-9]+)*$') {
    throw "Mod name '$modName' must use lowercase letters, numbers, and hyphens."
}

$steamLibraries = @(Get-SteamLibraryPaths)
if ($steamLibraries.Count -eq 0) {
    throw 'Could not find the Steam Mindustry install. Install Mindustry through Steam or add its Steam library path to deploy.ps1.'
}

$gameRoot = Join-Path $steamLibraries[0] 'steamapps\common\Mindustry'
$modsDirectory = Join-Path $gameRoot 'saves\mods'
if (-not (Test-Path -LiteralPath $modsDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $modsDirectory -Force | Out-Null
}

$runningGames = @(Get-Process -Name 'Mindustry' -ErrorAction SilentlyContinue)
if ($runningGames.Count -gt 0) {
    Write-Host 'Closing Mindustry before deploying Empyria...'
    $stopDeadline = (Get-Date).AddSeconds(10)
    do {
        $remainingGames = @(Get-Process -Name 'Mindustry' -ErrorAction SilentlyContinue)
        foreach ($game in $remainingGames) {
            Stop-Process -Id $game.Id -Force -ErrorAction SilentlyContinue
        }
        if ($remainingGames.Count -gt 0) { Start-Sleep -Milliseconds 250 }
    } while ($remainingGames.Count -gt 0 -and (Get-Date) -lt $stopDeadline)

    $remainingGames = @(Get-Process -Name 'Mindustry' -ErrorAction SilentlyContinue)
    if ($remainingGames.Count -gt 0) {
        throw 'Could not close Mindustry. Close the game and run deploy.ps1 again.'
    }
}

$tempZip = Join-Path ([System.IO.Path]::GetTempPath()) ("{0}-{1}.zip" -f $modName, [guid]::NewGuid().ToString('N'))
$destinationZip = Join-Path $modsDirectory ("{0}.zip" -f $modName)

try {
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::Open($tempZip, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $files = Get-ChildItem -LiteralPath $projectRoot -File -Recurse -Force | Where-Object {
            $relativePath = $_.FullName.Substring($projectRoot.Length).TrimStart([char[]]@(92, 47))
            $segments = $relativePath -split '[\\/]'
            ($segments -notcontains '.git') -and
            ($segments -notcontains '.codex') -and
            ($_.Name -ne 'deploy.ps1') -and
            ($_.Name -ne '.gitignore') -and
            ($_.Name -ne '.gitkeep')
        }

        foreach ($file in $files) {
            $entryName = $file.FullName.Substring($projectRoot.Length).TrimStart([char[]]@(92, 47)).Replace('\', '/')
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive,
                $file.FullName,
                $entryName,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    }
    finally {
        $archive.Dispose()
    }

    $zipCheck = [System.IO.Compression.ZipFile]::OpenRead($tempZip)
    try {
        if (-not ($zipCheck.Entries | Where-Object { $_.FullName -eq 'mod.hjson' })) {
            throw 'The generated archive does not have mod.hjson at its root.'
        }
    }
    finally {
        $zipCheck.Dispose()
    }

    [System.IO.File]::Copy($tempZip, $destinationZip, $true)
}
finally {
    if (Test-Path -LiteralPath $tempZip) { Remove-Item -LiteralPath $tempZip -Force }
}

Write-Host "Deployed Empyria to $destinationZip"
