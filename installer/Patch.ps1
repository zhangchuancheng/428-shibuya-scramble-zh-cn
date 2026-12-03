param(
    [ValidateSet('Install', 'Restore')][string]$Mode = 'Install',
    [string]$GamePath = 'E:\SteamLibrary\steamapps\common\428_shibuya_scramble_en'
)
$ErrorActionPreference = 'Stop'
$GamePath = (Resolve-Path -LiteralPath $GamePath).ProviderPath
$backupFolder = Join-Path $GamePath '428-opening-zhCN-backup'
$manifest = ConvertFrom-Json -InputObject (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw)
. (Join-Path $PSScriptRoot 'Source.ps1')

function Get-Digest([string]$File) {
    $algorithm = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($File)
    try {
        return [BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-', '')
    } finally {
        $stream.Dispose()
        $algorithm.Dispose()
    }
}

if (Get-Process -Name '428 Shibuya Scramble' -ErrorAction SilentlyContinue) {
    throw 'Close 428 Shibuya Scramble before changing its data packs.'
}
if (-not ('Opening428Delta' -as [type])) {
    Add-Type @'
using System.Runtime.InteropServices;
public static class Opening428Delta {
    [DllImport("msdelta.dll", ExactSpelling=true, CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool ApplyDeltaW(long flags, string source, string patch, string destination);
}
'@
}
$lock = $null
$tempFiles = @()
$applied = @()
$pending = @()
try {
    [void][IO.Directory]::CreateDirectory($backupFolder)
    $lock = [IO.File]::Open((Join-Path $backupFolder 'patch.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    foreach ($entry in $manifest) {
        if ($entry.name -notin @('shibuya_desktop_data_core_patch.wad','shibuya_desktop_data_main_patch.wad') -or $entry.delta -notin @('core.delta','main.delta')) {
            throw 'Unexpected file in patch manifest.'
        }
        $live = Join-Path $GamePath $entry.name
        $backup = Join-Path $backupFolder $entry.name
        $delta = Join-Path $PSScriptRoot $entry.delta
        $current = Get-Digest $live
        if ($current -ne $entry.original -and $current -ne $entry.modded -and $current -notin @($entry.previous)) {
            throw "Unrecognized build or another mod is installed: $($entry.name). Existing file was preserved."
        }
        if (Test-Path -LiteralPath $backup -PathType Leaf) {
            if ((Get-Digest $backup) -ne $entry.original) { throw "Backup hash mismatch: $backup" }
        } elseif ($current -eq $entry.original -and $Mode -eq 'Install') {
            $backupTemp = Join-Path $backupFolder ([Guid]::NewGuid().ToString('N') + '.tmp')
            $tempFiles += $backupTemp
            [IO.File]::Copy($live,$backupTemp)
            if ((Get-Digest $backupTemp) -ne $entry.original) { throw 'Original backup copy failed.' }
            [IO.File]::Move($backupTemp,$backup)
        } elseif ($current -ne $entry.original) {
            throw "Original backup is missing: $backup"
        }
        $desired = if ($Mode -eq 'Install') { $entry.modded } else { $entry.original }
        if ($current -eq $desired) { continue }
        $temp = Join-Path $GamePath ('.428-mod-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        $previous = Join-Path $GamePath ('.428-previous-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        $tempFiles += $temp
        if ($Mode -eq 'Install') {
            if ((Get-Digest $delta) -ne $entry.deltaHash) { throw "Damaged mod file: $($entry.delta)" }
            $seed=$backup
            if ($entry.slices.Count) {
                $seed=Join-Path $GamePath ('.428-source-' + [Guid]::NewGuid().ToString('N') + '.tmp')
                $tempFiles+=$seed
                Write-DeltaSource $backup $GamePath $entry.slices $seed
            }
            if ((Get-Digest $seed) -ne $entry.seedHash) { throw 'Original resources differ from the supported Steam build.' }
            if (-not [Opening428Delta]::ApplyDeltaW(0,$seed,$delta,$temp)) {
                throw (New-Object ComponentModel.Win32Exception([Runtime.InteropServices.Marshal]::GetLastWin32Error()))
            }
        } else {
            [IO.File]::Copy($backup,$temp)
        }
        if ((Get-Digest $temp) -ne $desired) { throw "Staged hash mismatch: $($entry.name)" }
        $pending += [pscustomobject]@{Live=$live; Temp=$temp; Previous=$previous; Current=$current; Desired=$desired}
    }
    foreach ($change in $pending) {
        if ((Get-Digest $change.Live) -ne $change.Current) { throw "File changed during preparation: $($change.Live)" }
        [IO.File]::Replace($change.Temp,$change.Live,$change.Previous)
        $applied += $change
        if ((Get-Digest $change.Live) -ne $change.Desired) { throw "Installed hash mismatch: $($change.Live)" }
    }
    foreach ($change in $applied) { $tempFiles += $change.Previous }
    Write-Output "$Mode verified. $($pending.Count) file(s) updated."
} catch {
    $originalError = $_
    for ($i = $applied.Count - 1; $i -ge 0; $i--) {
        $change = $applied[$i]
        [IO.File]::Replace($change.Previous,$change.Live,[NullString]::Value)
    }
    throw $originalError
} finally {
    foreach ($file in $tempFiles) {
        if ([IO.File]::Exists($file)) { [IO.File]::Delete($file) }
    }
    if ($null -ne $lock) { $lock.Dispose() }
}
