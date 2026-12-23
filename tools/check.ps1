# Run with Windows PowerShell 5.1 or later. No deployment.
# Exit 0: passed (unrelated installed findings allowed); 1: check failed;
# 2: incomplete (missing tool, unexpected process exit or invalid response).
param([switch]$UpdateLintBaseline)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$result = 0
. (Join-Path $PSScriptRoot 'packages.ps1')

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

# Advisory: reports wowlua_ls findings that exceed the recorded count per file
# and code, so moved lines do not count as new. Never changes the exit code.
function Invoke-Lint {
    if (!(Get-Command wowlua_ls -CommandType Application -ErrorAction SilentlyContinue)) {
        Write-Host '[SKIP] wowlua_ls not on PATH; no lint comparison'
        return
    }
    # Findings go to stdout; exit 1 means there are some, 0 that there are none.
    $output = @(& wowlua_ls check .)
    $code = $LASTEXITCODE
    if ($code -notin 0, 1 -or ($code -eq 1 -and !($output -match ': (warning|error)\['))) {
        Write-Host "[WARN] wowlua_ls did not finish (exit $code); no lint comparison"
        return
    }
    $counts = @{}
    $lines = @{}
    foreach ($line in $output) {
        if ($line -match '^(.+?):\d+:\d+: (?:warning|error)\[([^\]]+)\]') {
            $key = "$($Matches[1].Replace([char]92, [char]47)) $($Matches[2])"
            $counts[$key] += 1
            $lines[$key] += @($line)
        }
    }
    $file = Join-Path $PSScriptRoot 'wowlua-baseline.txt'
    if ($UpdateLintBaseline) {
        $counts.Keys | Sort-Object | ForEach-Object { "$($counts[$_]) $_" } |
            Set-Content -LiteralPath $file -Encoding ASCII
        Write-Host "[PASS] Lint baseline written: $file"
        return
    }
    $baseline = @{}
    foreach ($entry in Get-Content -LiteralPath $file) {
        $count, $key = $entry -split ' ', 2
        $baseline[$key] = [int]$count
    }
    $new = @($counts.Keys | Where-Object { $counts[$_] -gt [int]$baseline[$_] } | Sort-Object)
    foreach ($key in $new) {
        Write-Host "[WARN] new lint findings: $key ($([int]$baseline[$key]) -> $($counts[$key]))"
        $lines[$key] | Write-Host
    }
    if (!$new.Count) { Write-Host '[PASS] no new lint findings' }
}

function Copy-Package($package, $addOns) {
    $files = @(Get-PackageFiles $package $PWD.Path)
    foreach ($file in $files) {
        $dest = Join-Path (Join-Path $addOns $package.Name) $file
        [IO.Directory]::CreateDirectory((Split-Path $dest)) | Out-Null
        Copy-Item -LiteralPath (Join-Path (Join-Path $PWD.Path $package.Folder) $file) -Destination $dest
    }
    Write-Host "[PASS] $($package.Name) package ($($files.Count) files)"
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
                $own = @($report.problems | Where-Object { $_ -match $ownPattern })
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

$ownPattern = '\b(' + (($AddonPackages | ForEach-Object { $_.Name }) -join '|') + ')\b'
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
    Invoke-Lint

    try {
        foreach ($package in $AddonPackages) {
            Copy-Package $package $(if ($package.Standalone) { $standalone } else { $staging })
        }
    } catch {
        $result = 1
        throw
    }
    $wa = Find-WowAddons
    Invoke-WowAddons 'check'
    Invoke-WowAddons 'check' $staging
    Invoke-WowAddons 'check' $standalone
    foreach ($package in $AddonPackages) {
        Invoke-WowAddons "try $($package.Name)" $(if ($package.Standalone) { $standalone } else { $staging })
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
