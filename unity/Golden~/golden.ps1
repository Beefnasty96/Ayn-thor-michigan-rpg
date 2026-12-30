# Has the Godot game write down what its code works out, as JSON in Assets/Tests/Golden, for the tests of the C# versions.
#   .\golden.ps1 dice
# Before the first time: Godot --headless --path game --import
param([Parameter(Mandatory)][string[]]$Tools, [string]$Godot = $env:GODOT)
if (-not $Godot) { $Godot = "$env:USERPROFILE\UnityTest\godot\app\Godot_v4.8-stable_win64_console.exe" }
$unity = Split-Path $PSScriptRoot
$game = Join-Path (Split-Path $unity) 'game'
foreach ($t in $Tools) { & $Godot --headless --path $game --script "$PSScriptRoot\$t.gd" '--' "$unity\Assets\Tests\Golden" }
