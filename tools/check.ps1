# Run with Windows PowerShell 5.1 or later. No deployment.
# Exit 0: passed (unrelated installed findings allowed); 1: check failed;
# 2: incomplete (missing tool, unexpected process exit or invalid response).
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$result = 0

function Find-Lua51($name) {
    foreach ($candidate in "${name}5.1", "${name}51", $name) {
        $command = Get-Command $candidate -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if (!$command) { continue }
        # lua -v writes to stderr, which Windows PowerShell treats as an error.
        $ErrorActionPreference = 'Continue'
        $version = & $command.Source -v 2>&1 | ForEach-Object { "$_" }
        if ($LASTEXITCODE -eq 0 -and "$version" -match '\bLua 5\.1(?:\.|\s|$)') {
            Write-Host "[PASS] $($command.Source): $version"
            return $command.Source
        }
    }
    throw "Required: $name 5.1 on PATH."
}

function Invoke-Lua($program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] $arguments (exit $LASTEXITCODE)"
        $script:result = 1
    } else {
        Write-Host "[PASS] $arguments"
    }
}

function Copy-Package($name, $folder, [string[]]$sidecars = @(), $addOns = $staging) {
    $toc = Join-Path $folder "$name.toc"
    $lines = Get-Content -LiteralPath $toc -Encoding UTF8
    if (!($lines -match '^##\s*Interface:\s*16001\s*$')) { throw "$toc requires Interface 16001" }
    $files = @($lines | ForEach-Object { $_.Trim().Replace('\', '/') } |
        Where-Object { $_ -and !$_.StartsWith('#') })
    if ($files -cnotcontains "$name.lua") { throw "$toc missing entry point $name.lua" }
    $target = Join-Path $addOns $name
    $seen = @{}
    foreach ($file in @("$name.toc") + $files + $sidecars) {
        if ($file -match '(^/|:|(^|/)\.\.?(/|$))' -or $seen[$file]) {
            throw "Invalid or duplicate path in ${toc}: $file"
        }
        $seen[$file] = $true
        $source = Join-Path $folder $file
        if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "$toc references missing $source" }
        $dest = Join-Path $target $file
        [IO.Directory]::CreateDirectory((Split-Path $dest)) | Out-Null
        Copy-Item -LiteralPath $source -Destination $dest
    }
    Write-Host "[PASS] $toc ($($files.Count) TOC entries; sidecars: $($sidecars -join ', '))"
}

function Find-WowAddons {
    $cmd = Get-Command wowaddons -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($path in "$env:LOCALAPPDATA\Programs\WowAddons\WowAddons.exe",
                      "$env:LOCALAPPDATA\WowAddons\WowAddons.exe") {
        if (Test-Path -LiteralPath $path -PathType Leaf) { return $path }
    }
    throw 'WowAddons CLI not found; check and dry runs skipped.'
}

function Invoke-WowAddons($command, $folder) {
    $scope = if ($folder) { 'checkout' } else { 'configured AddOns' }
    $label = "$scope / wowaddons $command --json"
    Write-Host "[RUN] $label"
    # The Windows app is a GUI executable. Wait explicitly, and isolate the
    # directory override in the child process even on errors and timeouts.
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = $wa
    $start.Arguments = "$command --json"
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    if ($folder) { $start.EnvironmentVariables['WOWADDONS_DIR'] = $folder }
    try {
        $process = [Diagnostics.Process]::Start($start)
        $output = $process.StandardOutput.ReadToEndAsync()
        if (!$process.WaitForExit(600000)) {
            $process.Kill()
            $process.WaitForExit()
            throw 'Timeout after 600s'
        }
        $report = $output.Result | ConvertFrom-Json
        $field = if ($command -eq 'check') { 'problems' } else { 'errors' }
        $code = $process.ExitCode
        if ($report.$field -isnot [array] -or $code -notin 0, 1) {
            throw "Unexpected exit $code or invalid response ($field array required): $($report.message)"
        }
        if ($report.$field.Count) {
            if (!$folder) {
                # The CLI reports check findings as exit 1, error="check", no ok field.
                if ($code -ne 1 -or $report.error -ne 'check' -or $report.ok -or
                    @($report.problems | Where-Object { $_ -isnot [string] -or !$_.Trim() }).Count) {
                    throw "Unexpected check response: exit $code, error=$($report.error), ok=$($report.ok)"
                }
                $own = @($report.problems | Where-Object { $_ -match '\b(DeckCentered|DeckClock|DeckTooltip|DeckWheelExample|DeckNotes|DeckStatus)\b' })
                $other = $report.problems.Count - $own.Count
                if ($other) { Write-Host "[WARN] $label ($other unrelated findings)" }
                if (!$own.Count) { return }
                $own | Write-Host
                $script:result = 1
                throw "$($own.Count) installed project addon findings"
            }
            $report.$field | ConvertTo-Json -Depth 10 | Write-Host
            $script:result = 1
            throw "exit $code, $($report.$field.Count) $field"
        }
        if ($report.ok -isnot [bool] -or !$report.ok -or $report.error -or $code -ne 0) {
            throw "Unexpected exit $code, ok=$($report.ok), error=$($report.error)"
        }
        Write-Host "[PASS] $label"
    } catch {
        if (!$script:result) { $script:result = 2 }
        Write-Host "[FAIL] ${label}: $_"
    } finally {
        if ($process) { $process.Dispose() }
    }
}

Push-Location -LiteralPath (Split-Path $PSScriptRoot)
$staging = Join-Path ([IO.Path]::GetTempPath()) "DeckCentered-$([guid]::NewGuid())\AddOns"
$standalone = Join-Path (Split-Path $staging) 'Standalone'
try {
    $lua = Find-Lua51 lua
    $luac = Find-Lua51 luac
    Get-ChildItem -File -Recurse -Filter '*.lua' |
        Where-Object { $_.FullName.Substring($PWD.Path.Length + 1) -notmatch '(^|[\\/])\.' } |
        Sort-Object FullName | ForEach-Object { Invoke-Lua $luac @('-p', $_.FullName) }
    foreach ($test in Get-ChildItem -File tests/*.lua | Sort-Object Name) {
        Invoke-Lua $lua @("tests/$($test.Name)")
    }
    Invoke-Lua $lua @('tests/settings_sync.lua', 'cold')

    try {
        # WoW loads Bindings.xml automatically; the MIT notice is distributed data.
        Copy-Package DeckCentered . @('Bindings.xml', 'IMPROVEDFOREVER-MIT.txt')
        Copy-Package DeckClock examples/DeckClock
        Copy-Package DeckTooltip addons/DeckTooltip @('IMPROVEDFOREVER-MIT.txt', 'README.md') $standalone
        foreach ($example in 'DeckWheelExample', 'DeckNotes', 'DeckStatus') {
            Copy-Package $example "examples/$example"
        }
    } catch {
        $result = 1
        throw
    }
    $wa = Find-WowAddons
    Invoke-WowAddons 'check'
    Invoke-WowAddons 'check' $staging
    Invoke-WowAddons 'check' $standalone
    Invoke-WowAddons 'try DeckTooltip' $standalone
    Invoke-WowAddons 'try DeckCentered' $staging
    Invoke-WowAddons 'try DeckClock' $staging
    foreach ($example in 'DeckWheelExample', 'DeckNotes', 'DeckStatus') {
        Invoke-WowAddons "try $example" $staging
    }
} catch {
    if (!$result) { $result = 2 }
    Write-Host "[FAIL] $_"
} finally {
    Pop-Location
    $tempRoot = Split-Path $staging
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
Write-Host "Exit $result"
exit $result
