function Write-DeltaSource([string]$Original, [string]$GamePath, [array]$Slices, [string]$Output) {
    # Build the delta dictionary from the player's data. The mod ships no full game fonts.
    [IO.File]::Copy($Original,$Output)
    if (-not $Slices.Count) { return }
    $sourceName = $Slices[0].archive
    if (!$sourceName) { $sourceName='shibuya_desktop_data_core.wad' }
    if ($sourceName -notin @('shibuya_desktop_data_core.wad','shibuya_desktop_data_main.wad')) { throw 'Unknown retail source archive.' }
    $source = [IO.File]::OpenRead((Join-Path $GamePath $sourceName))
    $target = [IO.File]::Open($Output,'Append','Write','None')
    try {
        $buffer = New-Object byte[] (512KB)
        foreach ($slice in $Slices) {
            if ($slice.archive -and $slice.archive -ne $sourceName) { throw 'Inconsistent retail source archive.' }
            $remaining = [long]$slice.size
            $start = [long]$slice.at
            if ($start -lt 0 -or $remaining -le 0 -or $remaining -gt 64MB -or $start+$remaining -gt $source.Length) {
                throw 'Invalid font resource range for this Steam build.'
            }
            [void]$source.Seek($start,'Begin')
            while ($remaining -gt 0) {
                $wanted = [int][Math]::Min([long]$buffer.Length,$remaining)
                $read = $source.Read($buffer,0,$wanted)
                if ($read -le 0) { throw 'Unexpected end of game resource.' }
                $target.Write($buffer,0,$read)
                $remaining -= $read
            }
        }
    } finally {
        $source.Dispose()
        $target.Dispose()
    }
}
