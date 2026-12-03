param(
    [string]$AddOnsPath = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns'
)

$ErrorActionPreference = 'Stop'

try {
    $source = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
    $manifest = Join-Path $source 'DeckCentered.toc'
    if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
        throw "Addon manifest not found: $manifest"
    }
    if (-not (Test-Path -LiteralPath $AddOnsPath -PathType Container)) {
        throw "Forever AddOns directory not found: $AddOnsPath"
    }

    $files = @('DeckCentered.toc')
    $files += @(Get-Content -LiteralPath $manifest | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith('#')) { $line }
    })
    if (Test-Path -LiteralPath (Join-Path $source 'Bindings.xml') -PathType Leaf) {
        $files += 'Bindings.xml'
    }

    # Validate all inputs before creating or modifying the destination.
    $sourcePrefix = $source.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    foreach ($file in $files) {
        if ([IO.Path]::IsPathRooted($file)) { throw "Absolute addon path is not allowed: $file" }
        $fullPath = [IO.Path]::GetFullPath((Join-Path $source $file))
        if (-not $fullPath.StartsWith($sourcePrefix, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Addon path escapes the checkout: $file"
        }
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Addon file not found: $fullPath"
        }
    }

    $destination = Join-Path $AddOnsPath 'DeckCentered'
    foreach ($file in ($files | Select-Object -Unique)) {
        $target = Join-Path $destination $file
        $parent = Split-Path -Parent $target
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $source $file) -Destination $target -Force
        Write-Host "Copied $file"
    }
    Write-Host "DeckCentered copied to $destination"
} catch {
    [Console]::Error.WriteLine("Copy failed: $($_.Exception.Message)")
    exit 1
}
