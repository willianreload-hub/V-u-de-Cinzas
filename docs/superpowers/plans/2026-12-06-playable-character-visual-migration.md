# Playable Character Visual Migration Implementation Plan

> **For agentic workers:** Execute inline in this session using reviewable checkpoints. This plan tracks asset acquisition, migration, and regression validation.

**Goal:** Replace the two active playable visuals (Iron-backed Vanguard and KayKit Ranger) with Quaternius modular humanoids (Peasant and Ranger outfits) and add saved masculine/feminine appearance selection without changing gameplay or removing unrelated content.

**Architecture:** Audit/import the actual pack files first, then prove assembly and animation in an isolated Godot scene. Add stable appearance data to account records and migrate the save schema without losing progress. Route player visual construction through a data-driven catalog while preserving the existing `CharacterVisual` contract; migrate active Vanguard/Ranger visuals only after focused and full validation.

**Tech Stack:** Godot 4.7.2, GDScript, GL Compatibility, Quaternius glTF/GLB assets, existing UAL2 retarget tooling, headless SceneTree tests.

**Spec:** `docs/superpowers/specs/2026-12-06-playable-character-visual-migration-design.md`

## Global Constraints

- Keep the project on Godot 4.7.2 with GL Compatibility.
- Replace the active Vanguard and Ranger visuals; Vanguard currently uses Iron and Ranger uses KayKit Ranger.
- Preserve KayKit skeleton enemies, NPCs, scenery, legacy Knight/Barbarian/Mage paths, and still-used shared resources.
- Preserve class, nickname, equipment, combat timings, progression, and account slots.
- Do not remove the old playable assets until the replacement passes validation and reference/dependency checks.
- Use only verified assets and preserve license files and `assets/licenses.json`.
- Standard-tier asset coverage is a gate; do not acquire a different tier without asking if required combinations are missing.

---

## File map

- `assets/characters/quaternius_player/`: imported, selected base-character/outfit assets and their licenses.
- `features/character/player_appearance_catalog.gd`: stable presentation/outfit IDs and supported class combinations.
- `features/character/character_visual.gd`: instantiate selected player assembly and use retargeted clips, keeping actor-facing signals stable.
- `features/account/account_state.gd`: validate and persist appearance at character creation.
- `features/progression/world_state.gd`: schema migration and safe default appearance for older character records.
- `features/menu/main_menu.gd`: presentation selector and appearance preview/default.
- `features/world/main.gd`: pass saved player appearance during initial configure, class changes, and respawn.
- `features/progression/game_catalog.tres`: remove player-only KayKit model coupling if the new appearance catalog owns it; retain enemy model entries.
- `tools/bake_ual_standard.gd` for generic idle/locomotion/attack/death clips; `tools/bake_ual2.gd` only for verified supplemental clips; add focused retarget/assembly tests after the scratch pilot.
- `tests/test_account.gd`, `tests/test_menu.gd`, `tests/test_ual2.gd`, and a new appearance assembly test: save, UI, retarget, and assembly regressions.
- `assets/licenses.json`: record selected Quaternius asset files, CC0, source pages, and use.
- Active visual assets and animation resources: eligible for removal only after reference audits pass; legacy inactive model paths are not presumed removable.

## Tasks

### Task 1: Audit and stage the actual packs

**Status:** asset audit collected in scratch; user clarified that both active classes may migrate, including the Iron-backed Vanguard. Standard content supports both presentations with Peasant and Ranger outfits.

**Files:**
- Read: `findings.md`, `assets/licenses.json`
- Create (only after successful download): `assets/characters/quaternius_player/`
- Test: scratch import/probe outside maintained source

- [x] Check whether the exact Standard archives or extracted assets already exist locally; do not infer availability from product pages.
- [x] If missing, attempt the official public download path; if access is blocked, use the already-authorized logged-in Brave browser rather than weakening authentication or scraping private data.
- [x] Inspect archive contents for both masculine and feminine base bodies, outfit parts, textures/material dependencies, skeleton/rest-pose data, and exact license notices.
- [x] Inspect UAL2 Godot import clips and skeleton data; record which required idle/movement/combat clips exist and whether they are in-place.
- [x] Write exact file inventory, edition, hashes, and license evidence into `findings.md`.
- [x] If the Standard tier cannot satisfy both runtime classes × both presentations, stop before project integration and report the specific gap and choices.

**Gate:** Do not continue until the required body/outfit coverage is demonstrated from files, not marketing copy.

### Task 2: Prove import, assembly, and retargeting in a scratch scene

**Files:**
- Create scratch-only probe scene/script under the approved temp directory
- Read: `tools/bake_ual2.gd`, `tools/bake_ual_standard.gd`

- [x] Import one masculine and one feminine base and the Standard Peasant/Ranger outfit scenes using Godot 4.7.2 / GL Compatibility.
- [x] Inspect mesh bounds and skeleton names/counts; base and outfits import with 65-bone rigs sharing the same bone names.
- [x] Bake UAL Standard Idle, Jog_Fwd, Sword_Attack, Death01, and Idle_Talking to both target rigs in scratch; each maps 53 bones and saves successfully with 0.002 floor contact. UAL2 itself has no generic idle/jog/death clips, so it is not used to claim locomotion coverage.
- [x] Verify assembly rendering, forward axis, material appearance, and floor contact; inspect the four-combination scratch captures.
- [x] Confirm attachments for the sword, shield, and bow on the new skeleton.
- [ ] If a required clip or clothing combination fails, adjust the design or pause for user approval; do not switch to root motion or expand asset tier silently.

**Gate:** Both presentations must render and assemble cleanly, and required class actions must have usable clips before replacing player visuals.

### Task 3: Add appearance catalog and save migration

**Files:**
- Create: `features/character/player_appearance_catalog.gd`
- Modify: `features/account/account_state.gd`
- Modify: `features/progression/world_state.gd`
- Test: `tests/test_account.gd` and new appearance-catalog test

- [x] Add tests for recognized and unknown presentation IDs, supported class combinations, and safe defaults.
- [x] Add tests proving old-schema saves retain class, nickname, progression, inventory, equipment, quests, and active-slot state while gaining the default appearance.
- [x] Add optional `presentation_id` argument to `AccountState.create_character` with a stable safe default; validate against the catalog before committing.
- [x] Bump the schema and migrate the current schema plus supported legacy versions, adding defaults only to existing character dictionaries.
- [x] Ensure unknown appearance values fall back safely rather than invalidating or overwriting otherwise valid saves.
- [x] Run account and migration tests; focused checks pass.

### Task 4: Add character creation selection

**Files:**
- Modify: `features/menu/main_menu.gd`
- Test: `tests/test_menu.gd`

- [x] Add toggle buttons for the two supported body presentations with an explicit initial selection.
- [x] Show the selected presentation and class-to-outfit mapping in the modal; a live 3D menu preview remains deferred.
- [x] Keep selected presentation when the user changes class; changing class only changes the default outfit according to the catalog.
- [x] Pass the selection to `create_character` and display validation errors without creating a partial character.
- [x] Test both choices, class-switch retention, cancel/reopen defaults, and successful creation.

### Task 5: Integrate player assembly and animation

**Files:**
- Modify: `features/character/character_visual.gd`
- Modify: `features/world/main.gd`
- Modify: `features/progression/game_catalog.tres` if player model keys are no longer needed
- Create/modify: `tools/bake_ual2.gd` and per-target retarget resources as justified by the pilot
- Test: appearance assembly and UAL2 tests

- [x] Add a configure path that accepts class, presentation, and ranged/melee state while preserving impact/attack-finished signals and existing calls for non-player actors.
- [x] Assemble only the verified base/outfit parts and attach equipment using inspected Quaternius hand bones.
- [x] Use UAL Standard for verified generic states; UAL2 remains limited to existing supplemental Iron actions.
- [x] Pass the saved appearance at player creation, class-change visual refresh, and respawn.
- [x] Keep enemy, NPC, legacy Iron, Bronthak, and skeleton visual paths unchanged.
- [x] Test every supported class/presentation pairing for load, generic animation states, hit reaction, death, weapon attachment, and in-world class switching/respawn through gameplay regressions.

### Task 6: Update licenses and remove only exclusive legacy player assets

**Files:**
- Modify: `assets/licenses.json`
- Remove only if proven exclusive: four playable KayKit GLBs/textures/import metadata and player-only baked UAL resources
- Modify: `features/character/character_visual.gd`, `features/progression/game_catalog.tres`, and tests as needed

- [x] Audit legacy asset references; shared rigs/libraries remain in use, and compatibility paths are intentionally retained.
- [x] Verify KayKit shared rigs, skeletons, NPCs, environment assets, equipment, and license files remain referenced or intentionally retained.
- [x] Keep legacy assets rather than deleting them: the scope requires preserving legacy paths and no candidate was proven safely removable.
- [x] Update KayKit's license usage description to reflect retained assets; add Quaternius CC0 source/license records and copied notices.
- [x] Re-run Godot import scan and focused tests; no legacy assets were removed.

### Task 7: Full regression and visual sign-off

**Files:**
- Tests: focused appearance/account/menu/UAL2 tests and full existing suite
- Output: QA captures outside source unless already established project convention

- [x] Run the project headless startup/import check.
- [x] Run all 24 `test_*.gd` regression suites (1,482 checks); every process exits 0 with no failed checks.
- [x] Capture both presentations for each playable class in representative idle and attack poses; captures are in `%TEMP%/veu-appearance-qa/`. The modal remains a labeled selection UI rather than a live 3D preview.
- [x] Check visual coherence, clipping, silhouette, floor contact, weapon grip, and animation transitions at normal gameplay camera distance using the four scratch assemblies and in-world gameplay capture.
- [x] Verify old-save migration using copied in-memory fixtures; never use the user's live save as a test target.
- [x] Report exact regression counts and legacy assets retained.

## Execution order and stop conditions

Run Tasks 1 and 2 first. Missing Standard content, broken outfit rigs, or unworkable UAL2 retargeting is a stop-and-review gate; do not make speculative substitutions. Tasks 3–7 proceed only after those gates pass. Destructive cleanup is strictly last.
