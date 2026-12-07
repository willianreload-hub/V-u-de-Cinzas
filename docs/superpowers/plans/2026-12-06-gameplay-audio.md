# Gameplay Audio Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add combat SFX, player footsteps, and regional ambience to Véu de Cinzas using the imported TomMusic pack.

**Architecture:** A `GameAudio` autoload owns semantic SFX mappings, overlapping 3D one-shots, and two crossfading ambience players. Gameplay sends events to this service; it does not load pack filenames itself.

**Tech Stack:** Godot 4.7.2, GDScript, OGG Vorbis, AudioServer buses, existing SceneTree tests.

**Spec:** `docs/superpowers/specs/2026-12-06-audio-gameplay-design.md`

## Global Constraints

- Preserve Godot 4.7.2 and GL Compatibility.
- Do not add music, UI sounds, enemy footsteps, spell-specific mappings, or interactable sounds in this iteration.
- Use only the imported OGG files; do not copy the duplicate WAV set.
- Route SFX and ambience to their own buses.
- Preserve the source attribution and license notes in `assets/audio/tommusic_fantasy_sfx/ATTRIBUTION.txt`.
- Do not change combat damage, timing, movement, or region boundaries as part of audio integration.
- Keep all imported assets in `assets/audio/tommusic_fantasy_sfx/OGG Files/`.

---

### Task 1: Add the audio bus layout and semantic audio manager

**Files:**
- Create: `features/audio/game_audio.gd`
- Create: `default_bus_layout.tres`
- Modify: `project.godot`
- Test: `tests/test_audio.gd`
- Modify: `tests/run_all.sh`

**Interfaces:**
- Add autoload singleton `GameAudio` backed by `res://features/audio/game_audio.gd`.
- `play_sfx(key: StringName, position: Vector3, pitch_scale: float = 1.0) -> bool` loads a single named resource, plays it through a reusable `AudioStreamPlayer3D`, and returns false with a warning for an unknown key.
- `play_random_sfx(key: StringName, position: Vector3, pitch_min: float = 0.96, pitch_max: float = 1.04) -> bool` chooses one of the registered variants and applies small pitch variation.
- `set_ambience(key: StringName, fade_seconds: float = 1.0) -> void` crossfades to a registered regional loop; an empty key fades to silence.

- [ ] **Step 1: Write a failing audio test** that loads the project, checks `GameAudio` exists, checks the `SFX` and `Ambience` buses, and verifies registered semantic keys return valid streams.
- [ ] **Step 2: Run the test** with `godot --headless --path . --script tests/test_audio.gd` and confirm it fails because the singleton and buses are absent.
- [ ] **Step 3: Add the bus layout** with `Master`, `SFX`, and `Ambience`, with both child buses routed to Master.
- [ ] **Step 4: Implement the manager** with a dictionary of exact `res://assets/audio/tommusic_fantasy_sfx/OGG Files/...` paths, pooled `AudioStreamPlayer3D` children, and two `AudioStreamPlayer` children for ambience.
- [ ] **Step 5: Register the singleton** in `project.godot` and route every player to its named bus.
- [ ] **Step 6: Run the focused test and audio-bus checker**; require zero unknown bus references and valid stream resources.

### Task 2: Wire attack and impact sounds to validated combat events

**Files:**
- Modify: `features/world/main.gd`
- Modify: `tests/test_gameplay.gd`

**Interfaces:**
- Use `GameAudio.play_random_sfx(&"sword_swing", attacker.global_position)` or `&"bow_shot"` only after the corresponding attack has actually started.
- Use `GameAudio.play_random_sfx(&"sword_impact", victim.global_position)` or `&"bow_impact"` only inside the existing positive-damage branch of `_resolve_hit`.

- [ ] **Step 1: Add assertions** to the gameplay test for one swing on a started attack, one impact on positive damage, and no impact on an out-of-range/rejected hit.
- [ ] **Step 2: Run `test_gameplay.gd`** and confirm the new audio-event assertions fail before the integration.
- [ ] **Step 3: Add attack-start playback** to the player and enemy attack-start paths without changing attack cooldowns or animation timing.
- [ ] **Step 4: Add impact playback** after positive health damage is applied; preserve the current blocked-hit path as silent.
- [ ] **Step 5: Run `test_gameplay.gd` and `test_combat_feedback.gd`** and confirm the damage, impact count, and existing combat feedback remain unchanged.

### Task 3: Drive player footsteps from grounded movement distance

**Files:**
- Modify: `features/character/combat_actor.gd`
- Modify: `features/world/main.gd`
- Modify: `tests/test_gameplay.gd`

**Interfaces:**
- Add `footstep_distance: float`, `footsteps_enabled: bool`, and `tick_footsteps(distance: float, surface: StringName, grounded: bool, moving: bool) -> void` to `CombatActor`.
- `tick_footsteps` emits one `GameAudio.play_random_sfx` request per configured stride distance only for the player, while alive, grounded, not gliding, and moving.
- Map the current named region to `&"stone"` or `&"dirt"`; do not infer a water surface from the coastal region.

- [ ] **Step 1: Add gameplay assertions** that a grounded player step requests a sound, repeated frames without traveled distance do not, and airborne/gliding/dead states suppress requests.
- [ ] **Step 2: Run the focused gameplay test** and confirm the footstep assertions fail.
- [ ] **Step 3: Calculate horizontal displacement** around the existing `move_body` call in `CombatActor._physics_process`; do not base cadence on frame time.
- [ ] **Step 4: Implement stride accumulation** and reset or clamp it when motion stops, the actor leaves the floor, or the player glides.
- [ ] **Step 5: Integrate the selected region-to-surface mapping** in `features/world/main.gd` and emit only for the player.
- [ ] **Step 6: Run gameplay and flight tests** to ensure gliding and movement behavior are unchanged.

### Task 4: Crossfade regional ambience

**Files:**
- Modify: `features/audio/game_audio.gd`
- Modify: `features/world/main.gd`
- Modify: `tests/test_gameplay.gd`
- Modify: `tests/test_audio.gd`

**Interfaces:**
- Map the existing six region names to ambience semantic keys: forest for Pouso, Ruínas, and Vale; cave for Cripta; sea for Costa and Farol.
- Call `GameAudio.set_ambience` only when `_update_region()` detects a changed region.

- [ ] **Step 1: Add tests** that each region maps to the specified stream and a repeated same-region update does not restart the active loop.
- [ ] **Step 2: Add loop configuration** for the selected OGG resources and verify `AudioStreamOggVorbis.loop` is enabled for each BGS asset.
- [ ] **Step 3: Implement two-player crossfade** using parallel volume tweens; fade the old stream to silence before stopping it.
- [ ] **Step 4: Call the ambience service** from `_update_region()` after the existing region-change guard.
- [ ] **Step 5: Fade ambience to silence** in `_return_to_menu()` so a persistent autoload does not leave world audio playing over the menu.
- [ ] **Step 6: Test region changes** across all boundaries and ensure the ambience players remain routed to the Ambience bus.

### Task 5: Full validation and attribution review

**Files:**
- Review: `assets/licenses.json`
- Review: `assets/audio/tommusic_fantasy_sfx/ATTRIBUTION.txt`
- Test: `tests/run_all.sh`

- [ ] **Step 1: Run the audio bus checker** and require `unknown bus references: 0`.
- [ ] **Step 2: Run the complete test suite** using `tests/run_all.sh` with the installed Godot 4.7.2 console binary.
- [ ] **Step 3: Run the project headless** and check logs for missing audio resources, parse errors, and bus warnings.
- [ ] **Step 4: Listen to a short play session** covering melee, bow, walking on stone/dirt, and all region ambience transitions; adjust only audio levels/fades if needed.
- [ ] **Step 5: Confirm the shipped asset folder contains the 204 OGG files and attribution, without WAV duplicates.**
