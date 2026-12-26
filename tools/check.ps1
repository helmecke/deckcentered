# Run with Windows PowerShell 5.1 or later. No deployment.
# Exit 0: passed; 1: check failed;
# 2: incomplete (missing tool, unexpected process exit or invalid response).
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

# Runs one process per argument list, all at once, and reports them in order.
function Invoke-Lua($program, [string[][]]$runs) {
    $started = foreach ($arguments in $runs) {
        $start = New-Object Diagnostics.ProcessStartInfo
        $start.FileName = $program
        $start.Arguments = ($arguments | ForEach-Object { "`"$_`"" }) -join ' '
        $start.WorkingDirectory = $PWD.Path
        $start.UseShellExecute = $false
        $start.RedirectStandardOutput = $true
        $start.RedirectStandardError = $true
        $process = [Diagnostics.Process]::Start($start)
        @{
            Label = "$arguments"
            Process = $process
            Output = $process.StandardOutput.ReadToEndAsync()
            Errors = $process.StandardError.ReadToEndAsync()
        }
    }
    foreach ($run in $started) {
        $run.Process.WaitForExit()
        $text = ($run.Output.Result + $run.Errors.Result).Trim()
        if ($text) { Write-Host $text }
        $code = $run.Process.ExitCode
        $run.Process.Dispose()
        if ($code -ne 0) {
            Write-Host "[FAIL] $($run.Label) (exit $code)"
            $script:result = 1
        } else {
            Write-Host "[PASS] $($run.Label)"
        }
    }
}

# Advisory: the checkout is free of wowlua_ls warnings, so any finding is new.
# Never changes the exit code.
function Invoke-Lint {
    if (!(Get-Command wowlua_ls -CommandType Application -ErrorAction SilentlyContinue)) {
        Write-Host '[SKIP] wowlua_ls not on PATH; no lint check'
        return
    }
    $output = @(& wowlua_ls check .)
    $code = $LASTEXITCODE
    if ($code -eq 0) { Write-Host '[PASS] no lint findings'; return }
    $output | Write-Host
    Write-Host "[WARN] wowlua_ls exit $code; review the output above"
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

# Copies this project's installed addons for a check of their own: scanning the
# whole AddOns folder takes half a minute. Next to other addons the CLI reports
# less, not more, because it accepts any global that one of them defines. Away
# from the game it does not check the Interface line; Get-PackageFiles does.
function Copy-Installed($addOns) {
    $list = & $wa ls --json | Out-String | ConvertFrom-Json
    if (!$list.dir -or !(Test-Path -LiteralPath $list.dir -PathType Container)) {
        throw "Configured AddOns directory not found: $($list.dir)"
    }
    [IO.Directory]::CreateDirectory($addOns) | Out-Null
    $names = @($AddonPackages | ForEach-Object { $_.Name } |
        Where-Object { Test-Path -LiteralPath (Join-Path $list.dir $_) -PathType Container })
    foreach ($name in $names) {
        try {
            Get-PackageFiles @{ Name = $name; Folder = $name } $list.dir | Out-Null
        } catch {
            $script:result = 1
            Write-Host "[FAIL] installed ${name}: $_"
        }
        Copy-Item -LiteralPath (Join-Path $list.dir $name) -Destination $addOns -Recurse
    }
    Write-Host "[INFO] installed: $(if ($names) { $names -join ', ' } else { 'none' })"
    $names.Count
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

function Invoke-WowAddons($scope, $command, $folder) {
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
    $start.EnvironmentVariables['WOWADDONS_DIR'] = $folder
    try {
        $process = [Diagnostics.Process]::Start($start)
        $output = $process.StandardOutput.ReadToEndAsync()
        if (!$process.WaitForExit(1800000)) {
            $process.Kill()
            $process.WaitForExit()
            throw 'Timeout after 1800s'
        }
        $report = $output.Result | ConvertFrom-Json
        $field = if ($command -eq 'check') { 'problems' } else { 'errors' }
        $code = $process.ExitCode
        if ($report.$field -isnot [array] -or $code -notin 0, 1) {
            throw "Unexpected exit $code or invalid response ($field array required): $($report.message)"
        }
        if ($report.$field.Count) {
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
$installed = Join-Path (Split-Path $staging) 'Installed'
try {
    $lua = Find-Lua51 lua
    $luac = Find-Lua51 luac
    $sources = Get-ChildItem -File -Recurse -Filter '*.lua' |
        Where-Object { $_.FullName.Substring($PWD.Path.Length + 1) -notmatch '(^|[\\/])\.' } |
        Sort-Object FullName
    Invoke-Lua $luac @($sources | ForEach-Object { , @('-p', $_.FullName) })
    $tests = @(Get-ChildItem -File tests/*.lua | Sort-Object Name | ForEach-Object { , @("tests/$($_.Name)") })
    Invoke-Lua $lua ($tests + , @('tests/settings_sync.lua', 'cold'))
    Invoke-Lint

    try {
        foreach ($package in $AddonPackages) {
            Copy-Package $package $staging
        }
    } catch {
        $result = 1
        throw
    }
    $wa = Find-WowAddons
    if (Copy-Installed $installed) { Invoke-WowAddons 'installed' 'check' $installed }
    Invoke-WowAddons 'checkout' 'check' $staging
    foreach ($package in $AddonPackages) {
        Invoke-WowAddons 'checkout' "try $($package.Name)" $staging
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
