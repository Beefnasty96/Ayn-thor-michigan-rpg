# Runs Unity without a window. Ends with 0 if all went well and 1 if not. Logs are in unity/Logs.
#   .\run-unity.ps1 Test           both kinds of tests, one "AUTOTEST <name>: ..." line each
#   .\run-unity.ps1 BuildWindows   unity/Build/Windows/MichiganUnity.exe
#   .\run-unity.ps1 BuildAndroid   unity/Build/MichiganUnity.apk
#   .\run-unity.ps1 Pictures       unity/Logs/picture-*.png: the world from a few places, in about a minute
#   .\run-unity.ps1 Setup          makes the settings and the first scene again from ProjectSetup.cs
param(
    [Parameter(Mandatory)][ValidateSet('Test', 'BuildAndroid', 'BuildWindows', 'Pictures', 'Setup')][string]$Action,
    [string]$Unity = $env:UNITY_EDITOR,
    [string]$Spots, [string]$Maps      # for Pictures: a file with places of one's own, a folder with map packs
)
$project = $PSScriptRoot
$version = (@(Get-Content "$project\ProjectSettings\ProjectVersion.txt")[0] -split ' ')[1]
if (-not $Unity) { $Unity = "C:\Program Files\Unity\Hub\Editor\$version\Editor\Unity.exe" }
if (-not (Test-Path $Unity)) { "Unity $version is not at $Unity"; exit 1 }
$logs = "$project\Logs"
New-Item -ItemType Directory -Force $logs | Out-Null

# One start of the editor. Gives back its exit code.
function Invoke-Editor([string]$Log, [string[]]$More) {
    if (Test-Path $Log) { Remove-Item $Log }
    $p = Start-Process $Unity -PassThru -ArgumentList (@('-batchmode', '-projectPath', "`"$project`"", '-logFile', "`"$Log`"") + $More)
    $null = $p.Handle   # without this PowerShell forgets the exit code
    $p.WaitForExit()
    return $p.ExitCode
}

# The lines of a log that say what happened.
function Show-Result([string]$Log) {
    if (-not (Test-Path $Log)) { "no log at $Log"; return }
    Select-String -Path $Log -Pattern '^BATCH |^AUTOTEST |error CS\d+|^Aborting batchmode|What went wrong|^Error building' |
        ForEach-Object { $_.Line.Trim() } | Select-Object -Unique
}

if ($Action -eq 'Test') {
    $failed = $false
    # One after the other: Unity opens a project only once at a time.
    foreach ($kind in 'EditMode', 'PlayMode') {
        $log = "$logs\Test$kind.log"; $xml = "$logs\Test$kind.xml"
        if (Test-Path $xml) { Remove-Item $xml }
        $code = Invoke-Editor $log @('-buildTarget', 'StandaloneWindows64', '-nographics', '-runTests', '-testPlatform', $kind, '-testResults', "`"$xml`"")
        if (Test-Path $xml) {
            $run = ([xml](Get-Content $xml -Raw)).'test-run'
            $lines = @()
            foreach ($t in $run.SelectNodes('//test-case')) {
                $ok = $t.result -eq 'Passed'
                $lines += "AUTOTEST $($kind.ToLower()) $(if ($ok) { 'ok' } else { 'FAILED' }): $($t.name)"
                if (-not $ok) { $lines += "    $($t.SelectSingleNode('failure/message').InnerText)" }
            }
            # No tests at all is a failure, too.
            $good = $code -eq 0 -and [int]$run.failed -eq 0 -and [int]$run.passed -gt 0
            $lines += "AUTOTEST $($kind.ToLower()): $(if ($good) { 'all ok' } else { "$($run.failed) FAILED" })"
        } else {
            $good = $false
            $lines = @(Show-Result $log) + "AUTOTEST $($kind.ToLower()): FAILED, the tests did not run (exit code $code)"
        }
        $lines
        $lines | Out-File $log -Append -Encoding utf8
        if (-not $good) { $failed = $true }
    }
    exit [int]$failed
}

if ($Action -eq 'Pictures') {
    Get-ChildItem $logs -Filter picture-*.png | Remove-Item
    $log = "$logs\Pictures.log"
    $own = @(); if ($Spots) { $own += '-spots', "`"$Spots`"" }; if ($Maps) { $own += '-maps', "`"$Maps`"" }
    $code = Invoke-Editor $log ($own + @('-buildTarget', 'StandaloneWindows64', '-force-vulkan', '-runTests', '-testPlatform', 'PlayMode', '-testFilter', 'Michigan.Tests.Pictures', '-testResults', "`"$logs\Pictures.xml`""))
    Show-Result $log
    Get-ChildItem $logs -Filter picture-*.png | ForEach-Object { $_.FullName }
    "Pictures ended with exit code $code, log: $log"
    exit [int]($code -ne 0)
}

$step = @{ BuildAndroid = 'Builds.Android'; BuildWindows = 'Builds.Windows'; Setup = 'ProjectSetup.Run' }[$Action]
$target = if ($Action -eq 'BuildAndroid') { 'Android' } else { 'StandaloneWindows64' }
$log = "$logs\$Action.log"
$code = Invoke-Editor $log @('-quit', '-buildTarget', $target, '-executeMethod', "Michigan.EditorTools.$step")
Show-Result $log
"$Action ended with exit code $code, log: $log"
exit [int]($code -ne 0)
