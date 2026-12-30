param(
    [ValidateSet('Install', 'Restore')][string]$Mode = 'Install',
    [string]$GamePath
)
$ErrorActionPreference = 'Stop'
trap {
    Write-Host ("操作未完成。{0}" -f $_.Exception.Message) -ForegroundColor Red
    exit 1
}

function Find-SteamGame {
    $roots = @()
    $steam = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -Name SteamPath -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty SteamPath -ErrorAction SilentlyContinue)
    if ($steam) {
        $roots += $steam
        $config = [IO.Path]::Combine($steam,'steamapps\libraryfolders.vdf')
        foreach ($line in (Get-Content -LiteralPath $config -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line -match '^\s*"path"\s+"([^"]+)"') { $roots += $Matches[1].Replace('\\','\') }
        }
    }
    foreach ($root in $roots) {
        # Removable libraries may still be listed while their drive is offline.
        if (-not [IO.Directory]::Exists($root)) { continue }
        $dir = [IO.Path]::Combine($root,'steamapps\common\428_shibuya_scramble_en')
        if ([IO.File]::Exists([IO.Path]::Combine($dir,'428 Shibuya Scramble.exe'))) { return $dir }
    }
}
if (-not $GamePath) { $GamePath = Find-SteamGame }
if (-not $GamePath) {
    $GamePath = Read-Host '请粘贴 Steam「管理 → 浏览本地文件」打开的 428_shibuya_scramble_en 目录路径'
}
if ([string]::IsNullOrWhiteSpace($GamePath)) { throw '未找到游戏，请用 -GamePath 指定游戏目录。' }
$GamePath = $GamePath.Trim().Trim('"')
if (-not (Test-Path -LiteralPath $GamePath -PathType Container -ErrorAction SilentlyContinue)) { throw "找不到游戏目录 $GamePath" }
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

# Reject unrelated directories before writing a lock or a backup.
foreach ($archive in 'shibuya_desktop_data_core_patch.wad','shibuya_desktop_data_main_patch.wad') {
    if (-not [IO.File]::Exists((Join-Path $GamePath $archive))) {
        throw "找不到 $archive。请将游戏语言设为 English，等 Steam 下载完成，再选择「管理 → 浏览本地文件」打开的目录。"
    }
}
if ($Mode -eq 'Install') {
    foreach ($part in 'core.delta','main.delta') {
        if (-not [IO.File]::Exists((Join-Path $PSScriptRoot $part))) {
            throw "缺少 $part。请下载发布页的补丁 ZIP 并完整解压，不能使用 Source code。"
        }
    }
}
Write-Host "游戏目录为 $GamePath"
if (Get-Process -Name '428 Shibuya Scramble' -ErrorAction SilentlyContinue) {
    throw '请先保存并关闭《428》，待 Steam 显示「开始游戏」后重试。'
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
            throw '补丁清单异常，请重新下载。'
        }
        $live = Join-Path $GamePath $entry.name
        $backup = Join-Path $backupFolder $entry.name
        $delta = Join-Path $PSScriptRoot $entry.delta
        $current = Get-Digest $live
        if ($current -ne $entry.original -and $current -ne $entry.modded -and $current -notin @($entry.previous)) {
            throw "游戏版本不匹配或装有其他补丁，已保留当前文件 $($entry.name)。请确认使用英文版 Build 3172023，并先还原其他 Mod。"
        }
        if (Test-Path -LiteralPath $backup -PathType Leaf) {
            if ((Get-Digest $backup) -ne $entry.original) { throw "备份校验失败，请保留备份并检查原版文件 $backup" }
        } elseif ($current -eq $entry.original -and $Mode -eq 'Install') {
            $backupTemp = Join-Path $backupFolder ([Guid]::NewGuid().ToString('N') + '.tmp')
            $tempFiles += $backupTemp
            [IO.File]::Copy($live,$backupTemp)
            if ((Get-Digest $backupTemp) -ne $entry.original) { throw '原件备份校验失败，请检查可用空间。' }
            [IO.File]::Move($backupTemp,$backup)
        } elseif ($current -ne $entry.original) {
            throw "缺少原版备份，请找回对应文件后重试。$backup"
        }
        $desired = if ($Mode -eq 'Install') { $entry.modded } else { $entry.original }
        if ($current -eq $desired) { continue }
        $temp = Join-Path $GamePath ('.428-mod-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        $previous = Join-Path $GamePath ('.428-previous-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        $tempFiles += $temp
        if ($Mode -eq 'Install') {
            if ((Get-Digest $delta) -ne $entry.deltaHash) { throw "补丁损坏，请重新下载并解压。$($entry.delta)" }
            $seed=$backup
            if ($entry.slices.Count) {
                $seed=Join-Path $GamePath ('.428-source-' + [Guid]::NewGuid().ToString('N') + '.tmp')
                $tempFiles+=$seed
                $retail = $entry.slices[0].archive
                if (-not $retail) { $retail = 'shibuya_desktop_data_core.wad' }
                if (-not [IO.File]::Exists((Join-Path $GamePath $retail))) {
                    throw "找不到原版资源 $retail，请核对 Steam 安装目录。"
                }
                Write-DeltaSource $backup $GamePath $entry.slices $seed
            }
            if ((Get-Digest $seed) -ne $entry.seedHash) { throw '原版资源不匹配，请确认 Steam 英文版 Build 3172023。' }
            if (-not [Opening428Delta]::ApplyDeltaW(0,$seed,$delta,$temp)) {
                throw (New-Object ComponentModel.Win32Exception([Runtime.InteropServices.Marshal]::GetLastWin32Error()))
            }
        } else {
            [IO.File]::Copy($backup,$temp)
        }
        if ((Get-Digest $temp) -ne $desired) { throw "生成的文件校验失败。$($entry.name)" }
        $pending += [pscustomobject]@{Live=$live; Temp=$temp; Previous=$previous; Current=$current; Desired=$desired}
    }
    foreach ($change in $pending) {
        if ((Get-Digest $change.Live) -ne $change.Current) { throw "游戏文件已变化，请关闭游戏并暂停更新。$($change.Live)" }
        [IO.File]::Replace($change.Temp,$change.Live,$change.Previous)
        $applied += $change
        if ((Get-Digest $change.Live) -ne $change.Desired) { throw "替换后校验失败，正在回滚。$($change.Live)" }
    }
    foreach ($change in $applied) { $tempFiles += $change.Previous }
    if ($Mode -eq 'Install') { Write-Host '安装成功。请从 Steam 以 English 启动游戏。' }
    else { Write-Host '已还原英文版。' }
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
