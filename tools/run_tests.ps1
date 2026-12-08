param(
	[int]$MaxParallel = 3,
	[int]$TimeoutSeconds = 180
)

$ErrorActionPreference = "Stop"
$project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$godot = $env:GODOT_CONSOLE_PATH
if ([string]::IsNullOrWhiteSpace($godot)) {
	$godot = Join-Path (Split-Path $project -Parent) "tools\godot\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path -LiteralPath $godot)) {
	throw "Godot console executable not found: $godot"
}
if ($MaxParallel -lt 1) {
	throw "MaxParallel must be at least 1."
}

# These suites create user:// save files. Keep them isolated from each other.
$serial = @(
	"test_account.gd",
	"test_campaign.gd",
	"test_menu.gd",
	"test_session.gd",
	"test_vertical_slice.gd",
	"test_world_state.gd"
)
$parallel = @(
	"test_audio.gd",
	"test_bone_cloth.gd",
	"test_bronthak.gd",
	"test_combat_feedback.gd",
	"test_creep.gd",
	"test_dialogue.gd",
	"test_environment.gd",
	"test_equipment.gd",
	"test_flight.gd",
	"test_flight_play.gd",
	"test_flight_visual.gd",
	"test_gameplay.gd",
	"test_ground.gd",
	"test_iron.gd",
	"test_navigation.gd",
	"test_player_appearance.gd",
	"test_skeletons.gd",
	"test_status.gd",
	"test_ual2.gd"
)
$results = [System.Collections.Generic.List[object]]::new()
$suiteTimer = [Diagnostics.Stopwatch]::StartNew()

function Start-GodotTest([string]$name) {
	$info = [Diagnostics.ProcessStartInfo]::new()
	$info.FileName = $godot
	$info.Arguments = "--headless --path `"$project`" --script `"res://tests/$name`""
	$info.UseShellExecute = $true
	$process = [Diagnostics.Process]::Start($info)
	return [pscustomobject]@{ Name = $name; Process = $process; Timer = [Diagnostics.Stopwatch]::StartNew() }
}

function Complete-GodotTest($entry) {
	$finished = $entry.Process.WaitForExit($TimeoutSeconds * 1000)
	if (-not $finished) {
		$entry.Process.Kill()
		$entry.Process.WaitForExit()
	}
	$passed = $finished -and $entry.Process.ExitCode -eq 0
	$exitCode = if ($finished) { $entry.Process.ExitCode } else { "TIMEOUT" }
	$entry.Timer.Stop()
	$results.Add([pscustomobject]@{ Name = $entry.Name; Passed = $passed })
	Write-Output ("{0,-30} {1} {2,6:N1}s (exit {3})" -f $entry.Name, $(if ($passed) { "PASS" } else { "FAIL" }), $entry.Timer.Elapsed.TotalSeconds, $exitCode)
	$entry.Process.Dispose()
}

foreach ($name in $serial) {
	Complete-GodotTest (Start-GodotTest $name)
}

for ($start = 0; $start -lt $parallel.Count; $start += $MaxParallel) {
	$end = [Math]::Min($start + $MaxParallel - 1, $parallel.Count - 1)
	$batch = @($parallel[$start..$end])
	$running = @($batch | ForEach-Object { Start-GodotTest $_ })
	foreach ($entry in $running) {
		Complete-GodotTest $entry
	}
}

$suiteTimer.Stop()
$failed = @($results | Where-Object { -not $_.Passed }).Count
Write-Output ("TOTAL: {0} suites, {1} failed, {2:N1}s (parallel batch size {3})" -f `
	$results.Count, $failed, $suiteTimer.Elapsed.TotalSeconds, $MaxParallel)
if ($failed -gt 0) {
	exit 1
}
