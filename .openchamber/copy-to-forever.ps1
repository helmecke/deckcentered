<#
.SYNOPSIS
Deploy this checkout's addons to the WoW Forever AddOns folder.
.DESCRIPTION
Without -Package, deploys DeckCentered and every other package from this
checkout that is already installed. Each deployed folder is made to match its
package: files that the package does not contain are deleted.
Use -WhatIf to preview copies and deletions.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$AddOnsPath = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns',
    [string[]]$Package
)

$ErrorActionPreference = 'Stop'

try {
    $source = Split-Path $PSScriptRoot
    . (Join-Path $source 'tools/packages.ps1')
    if (-not (Test-Path -LiteralPath $AddOnsPath -PathType Container)) {
        throw "Forever AddOns directory not found: $AddOnsPath"
    }
    $AddOnsPath = (Get-Item -LiteralPath $AddOnsPath).FullName

    $known = @($AddonPackages | ForEach-Object { $_.Name })
    $unknown = @($Package | Where-Object { $_ -and $known -notcontains $_ })
    if ($unknown) { throw "Unknown package: $($unknown -join ', '). Known: $($known -join ', ')" }
    $selected = @($AddonPackages | Where-Object {
        if ($Package) { $Package -contains $_.Name }
        else { $_.Name -eq 'DeckCentered' -or (Test-Path -LiteralPath (Join-Path $AddOnsPath $_.Name)) }
    })

    # Validate every package before touching the destination.
    $plan = @(foreach ($item in $selected) {
        $destination = Join-Path $AddOnsPath $item.Name
        # A linked folder could point back at the checkout; never prune through one.
        $entries = @(if (Test-Path -LiteralPath $destination) {
            Get-Item -LiteralPath $destination -Force
            Get-ChildItem -LiteralPath $destination -Recurse -Force
        })
        if ($entries | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }) {
            throw "Refusing to deploy through a link or junction: $destination"
        }
        @{
            Name = $item.Name
            From = Join-Path $source $item.Folder
            To = $destination
            Files = @(Get-PackageFiles $item $source)
        }
    })

    foreach ($entry in $plan) {
        $expected = @($entry.Files | ForEach-Object { $_.Replace('/', '\') })
        if (Test-Path -LiteralPath $entry.To) {
            foreach ($old in Get-ChildItem -LiteralPath $entry.To -Recurse -File -Force) {
                if ($expected -notcontains $old.FullName.Substring($entry.To.Length + 1) -and
                    $PSCmdlet.ShouldProcess($old.FullName, 'Delete stale file')) {
                    Remove-Item -LiteralPath $old.FullName -Force
                    Write-Host "Deleted $($old.FullName)"
                }
            }
            Get-ChildItem -LiteralPath $entry.To -Recurse -Directory -Force |
                Sort-Object { $_.FullName.Length } -Descending |
                Where-Object { !(Get-ChildItem -LiteralPath $_.FullName -Force) } |
                ForEach-Object {
                    if ($PSCmdlet.ShouldProcess($_.FullName, 'Delete empty folder')) {
                        Remove-Item -LiteralPath $_.FullName
                    }
                }
        }
        foreach ($file in $entry.Files) {
            $target = Join-Path $entry.To $file
            if ($PSCmdlet.ShouldProcess($target, 'Copy')) {
                New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
                Copy-Item -LiteralPath (Join-Path $entry.From $file) -Destination $target -Force
            }
        }
        if (-not $WhatIfPreference) { Write-Host "$($entry.Name): $($entry.Files.Count) files" }
    }
} catch {
    [Console]::Error.WriteLine("Deploy failed: $($_.Exception.Message)")
    exit 1
}
