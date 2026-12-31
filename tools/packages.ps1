# The addon packages this checkout ships, shared by check.ps1 and the deploy
# script. Dot-source this file. Sidecars are distributed files that the TOC does
# not list; WoW loads Bindings.xml automatically.
$AddonPackages = @(
    @{ Name = 'DeckCentered'; Folder = 'DeckCentered'; Sidecars = @('Bindings.xml', 'IMPROVEDFOREVER-MIT.txt',
        'CONTROLLERCOMPANION-MIT.txt', 'EASYCONTROLLER-MIT.txt') }
    @{ Name = 'DeckClock'; Folder = 'examples/DeckClock' }
    @{ Name = 'DeckCentered_Tooltip'; Folder = 'DeckCentered_Tooltip'; Sidecars = @('IMPROVEDFOREVER-MIT.txt', 'README.md') }
    @{ Name = 'DeckCentered_Party'; Folder = 'DeckCentered_Party'; Sidecars = @('README.md') }
    @{ Name = 'DeckCentered_PartyFrames'; Folder = 'DeckCentered_PartyFrames'; Sidecars = @('README.md') }
    @{ Name = 'DeckCentered_Minimap'; Folder = 'DeckCentered_Minimap'; Sidecars = @('README.md', 'Art/xp-ring.tga', 'Art/xp-glow.tga') }
    @{ Name = 'DeckCentered_FiveSecondRule'; Folder = 'DeckCentered_FiveSecondRule'; Sidecars = @('README.md') }
    @{ Name = 'DeckCentered_ActionBar'; Folder = 'DeckCentered_ActionBar'; Sidecars = @('README.md') }
    @{ Name = 'DeckCentered_Questie'; Folder = 'DeckCentered_Questie'; Sidecars = @('README.md') }
    @{ Name = 'DeckWheelExample'; Folder = 'examples/DeckWheelExample'; Sidecars = @('Bindings.xml') }
    @{ Name = 'DeckNotes'; Folder = 'examples/DeckNotes' }
    @{ Name = 'DeckStatus'; Folder = 'examples/DeckStatus' }
)

# The party wheel's pictures, made by tools/wheel-art.lua.
$PartyArt = @('Art/party-circle.tga') + @(2..5 | ForEach-Object { "Art/party-share-$_.tga"; "Art/party-around-$_.tga" })
$AddonPackages[0].Sidecars += $PartyArt

# Returns the package's files relative to its folder, after validating them all.
function Get-PackageFiles($package, $root) {
    $name = $package.Name
    $folder = Join-Path $root $package.Folder
    $toc = Join-Path $folder "$name.toc"
    $lines = Get-Content -LiteralPath $toc -Encoding UTF8
    if (!($lines -match '^##\s*Interface:\s*16001\s*$')) { throw "$toc requires Interface 16001" }
    $listed = @($lines | ForEach-Object { $_.Trim().Replace('\', '/') } |
        Where-Object { $_ -and !$_.StartsWith('#') })
    if ($listed -cnotcontains "$name.lua") { throw "$toc missing entry point $name.lua" }
    $files = @("$name.toc") + $listed + @($package.Sidecars | Where-Object { $_ })
    $seen = @{}
    foreach ($file in $files) {
        if ($file -match '(^/|:|(^|/)\.\.?(/|$))' -or $seen[$file]) {
            throw "Invalid or duplicate path in ${toc}: $file"
        }
        $seen[$file] = $true
        if (!(Test-Path -LiteralPath (Join-Path $folder $file) -PathType Leaf)) {
            throw "$toc references missing $file"
        }
    }
    $files
}
