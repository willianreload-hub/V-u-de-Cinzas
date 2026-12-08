#!/usr/bin/env bash
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/../tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
TESTS=(
	test_world_state.gd
	test_campaign.gd
	test_session.gd
	test_vertical_slice.gd
	test_gameplay.gd
	test_account.gd
	test_menu.gd
	test_flight.gd
	test_flight_visual.gd
	test_flight_play.gd
	test_equipment.gd
	test_creep.gd
	test_skeletons.gd
	test_bone_cloth.gd
	test_ground.gd
	test_environment.gd
	test_iron.gd
	test_bronthak.gd
	test_ual2.gd
	test_status.gd
	test_combat_feedback.gd
	test_audio.gd
	test_settings.gd
	test_tutorial.gd
	test_skill_vfx.gd
	test_dialogue.gd
	test_navigation.gd
	test_player_appearance.gd
	test_layout.gd
)

if [[ ! -x "$GODOT" ]]; then
	printf 'Godot executable not found: %s\n' "$GODOT" >&2
	exit 2
fi

failed=()
for test in "${TESTS[@]}"; do
	printf '\n== %s ==\n' "$test"
	if ! "$GODOT" --headless --path "$ROOT" -s "tests/$test"; then
		failed+=("$test")
	fi
done

printf '\nS0 REGRESSION GATE: %d/%d suites passed\n' "$(( ${#TESTS[@]} - ${#failed[@]} ))" "${#TESTS[@]}"
if (( ${#failed[@]} > 0 )); then
	printf 'FAILED: %s\n' "${failed[*]}" >&2
	exit 1
fi
exit 0
