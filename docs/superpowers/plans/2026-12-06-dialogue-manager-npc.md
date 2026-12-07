# Dialogue Manager NPC Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Install Dialogue Manager v4.2.0 and replace the six NPCs’ rotating notice text with contextual, branching Portuguese conversations while preserving current service, quest, reward, and save ownership.

**Architecture:** Pin and vendor the MIT addon under `addons/dialogue_manager/`, enable its plugin, and author one `.dialogue` resource per NPC. Keep `CampaignState` authoritative by passing a per-interaction read-only-by-convention context dictionary to the stateless dialogue runtime; dialogue choices may open existing service panels but must not mutate campaign state. Use a project-owned balloon scene styled to match the current HUD and keep a graceful fallback.

**Tech Stack:** Godot 4.7.2, GDScript, Dialogue Manager 4.2.0, Godot headless `SceneTree` test scripts.

**Spec:** `docs/superpowers/specs/2026-12-06-dialogue-manager-npc-design.md`

## Global Constraints

- The project is Godot 4.7.2; Dialogue Manager 4.2.0 requires Godot 4.6+.
- Dialogue Manager is MIT; retain its distributed license and credits.
- Dialogue choices initially change only dialogue route/content; they do not change quests, inventory, rewards, attributes, relationships, or saves.
- `CampaignState` remains authoritative for quest state and persistence; existing service panels and reward-claim APIs remain authoritative for their behavior.
- Preserve real campaign saves and all existing builds; do not add save migrations or overwrite artifacts.
- Keep scope to the six existing NPCs; no co-op, voice acting, new portrait models, reputation system, or localization project.
- Existing NPC selection remains proximity- and health-gated; only one dialogue session may be active.

---

## File Structure

- Create `addons/dialogue_manager/` from the official v4.2.0 Asset Store distribution, including its `plugin.cfg`, runtime/editor files, and license.
- Modify `project.godot` to enable the installed plugin using the exact plugin path from its `plugin.cfg` and explicitly register its runtime singleton as an autoload.
- Create `features/dialogue/npc_dialogue.gd` as the adapter for NPC resource lookup, current campaign context, and service callbacks.
- Create `features/dialogue/npcs/{iara,vael,suri,corvo,orin,mael}.dialogue`, one conversation resource per existing NPC.
- Create `features/ui/dialogue_balloon.tscn` and `features/ui/dialogue_balloon.gd` as the project-owned presentation/input layer, based on the installed addon’s v4 example balloon implementation.
- Modify `features/progression/game_catalog.tres` to store each dialogue resource path and remove obsolete cyclic `lines` arrays; retain NPC names, titles, positions, services, and bounty IDs.
- Modify `features/world/main.gd` to open the selected NPC resource with campaign context, prevent duplicate sessions, route service choices to existing panels, and retain a safe fallback.
- Modify `features/ui/game_hud.gd` only where needed to host/coordinate the custom balloon and keyboard close behavior.
- Modify `tests/test_gameplay.gd` and `tests/test_campaign.gd`; add `tests/test_dialogue.gd` for resource parsing, contextual branches, selection/session lifecycle, and service routing.
- Modify `build/visual-qa-report.md` only if a fresh capture is recorded; generated screenshots/builds must use new names.

## Task 1: Install and verify the pinned addon

**Files:**
- Create: `addons/dialogue_manager/**` from the official Asset Store version 4.2.0 package.
- Modify: `project.godot` plugin enablement and runtime autoload registration.
- Test: `tests/test_dialogue.gd` (initial plugin-import smoke coverage).

**Interfaces:**
- Produces the `DialogueManager` autoload/API from the addon's own plugin files.
- Uses `DialogueManager.show_dialogue_balloon_scene(balloon_scene, resource, cue, extra_game_states)` and the documented dialogue resource parser/runtime; confirm exact symbols against the installed v4.2.0 files before use.

- [x] **Step 1: Download the pinned package to the approved temp directory.**

Run from PowerShell:

```powershell
$archive = Join-Path $env:TEMP 'godot-dialogue-manager-v4.2.0.zip'
Invoke-WebRequest -Uri 'https://store.godotengine.org/asset/nathanhoad/dialogue-manager/download/7922/' -OutFile $archive
Get-Item $archive | Select-Object FullName,Length
```

Expected: a non-empty zip archive. Do not download `main` or a floating version.

- [x] **Step 2: Inspect the archive before extracting.**

List entries and confirm the archive contains `addons/dialogue_manager/plugin.cfg` and a license file:

```powershell
$archive = Join-Path $env:TEMP 'godot-dialogue-manager-v4.2.0.zip'
tar -tf $archive | Select-String '(^|/)addons/dialogue_manager/plugin.cfg$|(^|/)(LICENSE|LICENSE.md)$'
```

Expected: the plugin config, license, and addon's runtime/editor tree are present. If the Asset Store wrapper adds a parent directory, map that exact prefix before extraction.

- [x] **Step 3: Extract only the addon’s directory into `veu_de_cinzas/addons/dialogue_manager/`.**

Use `Expand-Archive` into a new temp staging directory, inspect the resulting tree, then copy only `addons/dialogue_manager` into the project. Do not replace any existing addon directory. Confirm the resulting `plugin.cfg` and license exist.

- [x] **Step 4: Enable the editor plugin and explicitly register its runtime singleton.**

Read `addons/dialogue_manager/plugin.cfg`, use its exact `res://.../plugin.cfg` path, and add that path to `[editor_plugins] enabled=PackedStringArray(...)` in `project.godot`; preserve any existing enabled plugins. Also add `[autoload] DialogueManager="*res://addons/dialogue_manager/dialogue_manager.gd"` so standalone exports and headless game runs have the runtime singleton even if the editor's `_enable_plugin()` callback did not write it. Do not duplicate either section.

- [x] **Step 5: Run the Godot editor import/parse smoke test.**

Run:

```powershell
$godot = (Resolve-Path 'tools\godot\Godot_v4.7.2-stable_win64_console.exe').Path
$project = (Resolve-Path 'veu_de_cinzas').Path
& $godot --headless --editor --path $project --quit
```

Expected: exit 0, no `SCRIPT ERROR`, `ERROR:`, missing script, or plugin load error. Fix plugin path/import issues before continuing. Also run a plain headless runtime probe from `%TEMP%` that waits one process frame and asserts `Engine.has_singleton("DialogueManager")`; expect true. Keep the probe outside the project and remove it afterward.

- [x] **Step 6: Record exact addon version and license provenance.**

Add the v4.2.0 source URL, MIT attribution, and local destination to `build/visual-qa-report.md` or the project’s existing third-party asset/license record, without removing prior entries.

## Task 2: Add NPC dialogue resources and campaign context adapter

**Files:**
- Create: `features/dialogue/npc_dialogue.gd`
- Create: six `features/dialogue/npcs/*.dialogue` resources.
- Modify: `features/progression/game_catalog.tres`
- Test: `tests/test_dialogue.gd`

**Interfaces:**
- `NpcDialogue` is a `RefCounted` adapter with:
  - `static func resource_path(npc_id: String) -> String`
  - `static func context_for(state: CampaignState, npc: Dictionary) -> Dictionary`
- `context_for` returns primitive values only: NPC id/name/service, active quest id/status/objective/progress/target, and applicable bounty id/status/kills/target. The function does not mutate `state`.
- Every `.dialogue` file starts at cue `start`; dialogue conditions read the supplied context keys. No dialogue resource may use `$>`, `set`, or `do` to mutate state.

- [x] **Step 1: Add failing tests for the NPC resource map and read-only context.**

In `tests/test_dialogue.gd`, follow the existing `SceneTree` test style (`checks`, `failures`, `check(...)`, deferred `run`). Assert all six IDs map to unique `res://features/dialogue/npcs/<id>.dialogue` files, and context for Iara/Orin/Mael includes their matching bounty ID plus current progress/claimed values. Snapshot `state.data` before `context_for` and assert it is equal afterward.

- [x] **Step 2: Run the new test and verify the expected failures.**

Run:

```powershell
$godot = (Resolve-Path 'tools\godot\Godot_v4.7.2-stable_win64_console.exe').Path
$project = (Resolve-Path 'veu_de_cinzas').Path
& $godot --headless --path $project -s tests/test_dialogue.gd
```

Expected: failures identify the missing adapter/resources; no parser or engine errors.

- [x] **Step 3: Implement the typed dialogue resource map and context snapshot.**

Map exactly `iara`, `vael`, `suri`, `corvo`, `orin`, `mael`. Resolve active quest fields from the existing `CampaignState` and `GameCatalog` data; for NPCs without a bounty, return empty ID and neutral progress fields. Do not add fields to save data.

- [x] **Step 4: Author the six branching `.dialogue` files.**

Each file must include:

1. A distinct introduction grounded in the current world/campaign lore.
2. At least two player-response options and clear `=> cue`/`=> END` routes.
3. At least one conditional line/response based on quest or bounty status where applicable.
4. A return/leave choice so players can exit intentionally.
5. For service NPCs, a service option whose route triggers only the existing service-opening callback; other answers stay narrative-only.

Use the official v4 syntax (`~ start`, `Character: line`, `- response`, `if ...`, `=> cue`, `=> END`). No mutation statements or direct writes to `CampaignState`.

- [x] **Step 5: Add dialogue resource paths to catalog and remove cyclic lines.**

Keep NPC definitions’ name, title, service, position and bounty properties unchanged. Add `dialogue` resource path per NPC, remove only the old `lines` field, and update any tests that asserted cyclic text rather than NPC identity/service.

- [x] **Step 6: Verify every resource compiles through Dialogue Manager.**

Use the installed v4 API to load each `DialogueResource` and request its `start` line with `DialogueManager.get_next_dialogue_line(resource, "start", [context])`. Assert non-null line and expected speaker. Include a static guard in tests that each source contains no `$>`, `set`, or `do` mutation directive.

- [x] **Step 7: Run the dialogue and campaign suites.**

Run `tests/test_dialogue.gd` and `tests/test_campaign.gd` headlessly; expect zero failures and no parser errors.

Result: dialogue test 285 checks/0 failures; campaign test 263 checks/0 failures.

## Task 3: Integrate the custom balloon with NPC interaction and existing services

**Files:**
- Create: `features/ui/dialogue_balloon.tscn`, `features/ui/dialogue_balloon.gd`
- Modify: `features/world/main.gd`, `features/ui/game_hud.gd`
- Test: `tests/test_dialogue.gd`, `tests/test_gameplay.gd`

**Interfaces:**
- `DialogueBalloon` exposes `signal service_requested(service: String)`. Service response choices carry the Dialogue Manager response tag `service=<service_id>`; the balloon emits that ID when the player selects the tagged response. `main.gd` connects it to the selected NPC and calls the existing `hud.open_service(service)` exactly once.
- `main.gd` uses one `active_dialogue_balloon: Node` reference; no second balloon opens while it is valid.
- Balloon scene receives the `DialogueResource`, starting cue, and a context snapshot through its startup API. It inspects `DialogueResponse.get_tag_value("service")`; it does not mutate campaign state.

- [ ] **Step 1: Add failing interaction tests.**

Assert `_talk()` with a nearby living NPC starts that NPC’s dialogue; distant NPC/dead player starts none; pressing talk while a dialogue balloon is valid does not spawn another; selecting a response tagged `service=<service_id>` emits exactly one service request and opens the current `hud.open_service(service)` panel without changing `state.data`.

- [ ] **Step 2: Inspect the installed example balloon implementation and copy only the required runtime pieces.**

Use the addon's documented copied-example balloon or its v4 example scene as the behavioral reference. Create project-owned `dialogue_balloon.tscn`/`.gd`; retain the plugin’s license, and do not edit vendor files. Include speaker, readable text, response list, focus, continue, and close behavior.

- [ ] **Step 3: Style and size the balloon for the project HUD.**

Use `UIStyle` theme colors/fonts and safe margins. Keep the dialogue panel clear of the top navigation and bottom skill bar at 1280×800 and the project’s minimum 960×600 viewport. Keyboard focus must enter the first response; `Esc` closes the balloon before other panels.

- [ ] **Step 4: Update `_talk()` to launch the mapped resource with context.**

Keep arena interaction first, then existing `_nearest_npc()` and dead-player checks. Load the path from `NpcDialogue.resource_path`; pass `[NpcDialogue.context_for(state, npc), service_callback]` (or the exact adapter instances required by Dialogue Manager’s installed v4 runtime). Do not increment a cyclic line index. If resource load/balloon creation fails, show a readable fallback through `hud.show_notice` and leave the service accessible.

- [ ] **Step 5: Route tagged service responses to existing panels.**

Add the correct service tag to each service-opening response for Vael, Suri, Corvo, and Iara. On response selection, the balloon emits `service_requested`; `main.gd` resolves the service against the selected NPC’s catalog entry, opens `hud.open_service(service)` once, and closes the dialogue. Verify no tag can open an unrelated service and no campaign state changes. Orin/Mael’s narrative response may mention bounty status but must not claim it.

- [ ] **Step 6: Verify focused input and service tests.**

Run `tests/test_dialogue.gd` and `tests/test_gameplay.gd`; expect all assertions to pass and existing service/HUD assertions to remain unchanged.

## Task 4: Content, visual QA, and full regression

**Files:**
- Modify: six `.dialogue` files and `build/visual-qa-report.md`
- Test: all `tests/test_*.gd`; `tests/visual_qa.gd` for screenshots, using persistence disabled.

**Interfaces:**
- No change to public gameplay/save APIs.
- Final dialogue context remains a transient snapshot; no campaign writes from dialogue choices.

- [ ] **Step 1: Review the full conversation tree for each NPC.**

Check names, Portuguese accents/punctuation, lore consistency, clear player choices, complete exits, and that conditional branches have valid fallback routes.

- [ ] **Step 2: Capture an NPC conversation and response-choice state.**

Run `tests/visual_qa.gd` or a dedicated dialogue capture harness with persistence disabled; save new screenshots under `build/visual-qa/` with unique names. Do not overwrite old screenshots/builds or open the real save.

- [ ] **Step 3: Inspect captures at 1280×800 and 960×600.**

Confirm speaker/body/responses fit, selected response is legible, dialogue does not cover the active quest and essential combat HUD, and close/continue instructions are visible. Record remaining issues in `build/visual-qa-report.md`.

- [ ] **Step 4: Run all existing and new headless test suites.**

Run each `tests/test_*.gd` with the project Godot 4.7.2 console executable. Expected: every suite passes; output contains no `SCRIPT ERROR`, `ERROR:`, or failed assertion.

- [ ] **Step 5: Run the project smoke test and preserve outputs.**

Use the existing headless smoke-test convention from `task_plan.md`; export only to a fresh QA filename if the project plan calls for a packaged verification. Never replace `build/VeuDeCinzas-0.6.0-QA.exe`, `build/VeuDeCinzas-0.6.0-Visual-QA.exe`, or any other existing build.

- [ ] **Step 6: Update progress and findings.**

Record addon version/license, files changed, test counts, screenshot paths, and explicit confirmation that dialogue choices did not mutate campaign state and the real save was not accessed.

## Execution Order

Implement Tasks 1–4 in order. After Task 1, stop and resolve any addon import/version problems before authoring dialogue. After Task 2, validate parse and context before building the balloon. Do not broaden into persistent narrative consequences or co-op.
