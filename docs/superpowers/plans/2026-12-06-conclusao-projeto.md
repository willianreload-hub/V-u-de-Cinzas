# Véu de Cinzas — Implementation Plan

> **For agentic workers:** Execute inline task-by-task with checkpoints; no subagents are authorized for this work. Each task uses `- [ ]` tracking.

**Goal:** Refine and stabilize Véu de Cinzas solo—interface first, then gameplay and missions—before implementing two-player LAN co-op as the final phase.

**Architecture:** Reuse the existing Godot 4.7 feature boundaries and campaign/save model. Refine the HUD and presentation, audit/refine existing gameplay and the eight-contract quest chain, stabilize solo and export a separate QA artifact, then add a host-authoritative LAN layer without treating the client or local save as server authority.

**Tech Stack:** Godot 4.7.2, typed GDScript, SceneTree headless tests, Windows export templates, ENetMultiplayerPeer for LAN.

**Spec:** `docs/superpowers/specs/2026-12-06-conclusao-projeto-design.md`

## Global Constraints

- Keep the main project compatible with Godot 4.7.2 and GL Compatibility.
- Preserve existing `user://campaign.save` and its backups during tests.
- Preserve existing 0.6.0 builds; use a new QA output path.
- Run the complete 20-suite test set after code changes.
- Do not add external dependencies or require internet/server accounts for LAN testing.
- Keep asset license/credit records in the shipped project.

---

### Task 1: Add an isolated account-to-campaign integration test

**Files:**
- Create: `tests/test_vertical_slice.gd`
- Modify: `tests/run_all.sh`

**Interfaces:**
- Consume existing constructors: `AccountState.new(catalog, save_path)`, `GameSession.new(catalog, persistence, save_path)`, `GameSession.start_or_resume()`, `GameSession.reward_enemy()`, `GameSession.save_now()`, and `SaveRepository.erase()`.
- Produce a headless suite proving that an account-created character survives campaign load, a progression commit, and a second account/campaign reload, all through a dedicated test save path.

- [x] **Step 1: Write the integration test**
  - Use `user://test_vertical_slice.save`, never the default campaign save.
  - Construct `AccountState` with the catalog and test path; load an empty account; create a named vanguard; verify active ID and slot data.
  - Construct `GameSession` with persistence enabled and the same test path; call `start_or_resume()`; verify class and starter quest.
  - Record starting gold/materials, call `reward_enemy()`, and verify rewards were applied.
  - Construct a fresh `GameSession` with the same path; load and verify rewards and quest progress persisted.
  - Construct a fresh `AccountState` on the same path; load and verify the named character remains selected and its displayed level is valid.
  - In all completion/early-failure paths, erase the test save and its backups through `SaveRepository.erase()`.
  - Follow existing suite style: count checks/failures, print a summary, and call `quit(1 if failures > 0 else 0)`.

- [x] **Step 2: Run only the new suite**
  - Run: `tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path veu_de_cinzas -s tests/test_vertical_slice.gd`
  - Expected: `VERTICAL SLICE TESTS` reports zero failures and the process exits 0. Scan output for script errors separately because Godot does not make those non-zero automatically.

- [x] **Step 3: Fix only a reproduced defect**
  - If the suite exposes a persistence/interoperability defect, edit only the owning account/session/state/save component and add an assertion that fails before the fix.
  - If it passes as written, do not alter production code merely to create a code diff.

- [x] **Step 4: Run the full regression set**
  - Run each `tests/test_*.gd` with the console executable, `--headless --path veu_de_cinzas -s tests/<file>`.
  - Result: all 20 suites pass; no log contains `SCRIPT ERROR` or `ERROR:`.

### Task 2: Export and smoke-test a non-destructive QA build

**Files:**
- Create: `build/VeuDeCinzas-0.6.0-QA.exe`
- Create: `build/qa-smoke.log`
- Modify: none in existing build artifacts

**Interfaces:**
- Consume preset `Windows Desktop` from `export_presets.cfg` and local custom release template `../tools/templates/windows_release_x86_64.exe`.
- Produce an embedded Windows executable whose headless startup exits successfully.

- [x] **Step 1: Confirm destination does not exist**
  - Check `Test-Path veu_de_cinzas/build/VeuDeCinzas-0.6.0-QA.exe`; if it exists, choose a timestamped new name rather than overwrite it.

- [x] **Step 2: Export to the QA-only path**
  - Run Godot 4.7.2 headless export: `--path veu_de_cinzas --export-release "Windows Desktop" build/VeuDeCinzas-0.6.0-QA.exe`.
  - Expected: exit code 0, output exists, and the existing 0.6.0 executable timestamp and size are unchanged.

- [x] **Step 3: Smoke-test the packaged artifact**
  - Launch the QA executable with `--headless --quit-after 90`, capture stdout/stderr in `build/qa-smoke.log`, and check exit code.
  - Result: exit code 0, 75-byte startup banner only, no stderr, no `SCRIPT ERROR`/`ERROR:` markers.

### Task 3: Visual QA, interface, and license audit

**Files:**
- Create/update: `build/visual-qa/` captures and `build/visual-qa-report.md`
- Modify: `features/ui/game_hud.gd`, `features/world/world_builder.gd`, `features/character/ride_visual.gd`
- Create: `tests/visual_qa.gd` (isolated capture harness, persistence disabled)
- Modify tests for HUD and world-label regressions.

**Interfaces:**
- Consume the existing character, ride, wing, world, HUD scenes and `assets/licenses.json`.
- Produce a checklist of hero class readability, mount/wing silhouette, contact/scale, menu/HUD clipping, and attribution status.

- [x] **Step 1: Record baseline screenshots** using existing captures `build/qa-final.png`, `build/qa-ranger.png`, and `build/qa-equipped-contract.png`.
- [x] **Step 2: Match each visible asset to its license/credit entry**; findings are in `build/visual-qa-report.md`.
- [x] **Step 3: Fix confirmed defects**: replace the overflowing tab row with a compact systems menu and replace the generic mount placeholder with six original procedural species silhouettes.
- [x] **Step 4: Re-run visual captures and all headless suites**; retain before/after images and document unresolved asset gaps.
  - Regression result: all 20 suites passed after interface, world-label, and nameplate changes; gameplay suite has 158 checks and environment suite 27.
  - Screenshot evidence: `build/visual-qa/20261206-112010-asset-hud-mount-after-refine.webp` captured through `tests/visual_qa.gd` with persistence disabled.
  - Focus review: skill label clipping and distant enemy nameplate clutter were reduced; central world sign still crosses the player/mount silhouette and remains a composition follow-up.

### Task 4: Refine solo gameplay from observed friction

**Files:**
- Audit: `features/world/main.gd`, `features/character/game_input.gd`, `features/combat/`, existing gameplay tests.
- Modify only the component owning a reproduced issue; add/update targeted tests.

**Interfaces:**
- Preserve `GameInput` commands and the existing `GameSession`/`CampaignState` boundary.
- No multiplayer dependencies or save schema changes in this phase.

- [ ] **Step 1: Audit controls and existing test coverage** for movement, targeting, normal/skill attacks, auto-combat, class switching, flight/mount, interaction and respawn.
- [ ] **Step 2: Record concrete friction** from test assertions and isolated play/capture; rank by frequency and impact; do not retune balance without evidence.
- [ ] **Step 3: Implement a small, testable refinement** (first candidate: improve target/nameplate density or skill feedback only if the issue reproduces outside a static QA capture).
- [ ] **Step 4: Add regression checks and run gameplay/environment suites.**

### Task 5: Audit and refine the mission chain

**Files:**
- Audit: `features/progression/game_catalog.tres`, `campaign_state.gd`, `campaign_view.gd`, quest/HUD panels, `tests/test_campaign.gd`.
- Add quest content or alter rewards only after identifying a gap in the current eight-mission chain.

**Interfaces:**
- Keep catalog-driven quest definitions, migrations, save snapshots and duplicate-claim protection.
- Maintain the current eight-contract chain unless evidence shows a missing objective or broken pacing.

- [ ] **Step 1: Build a quest matrix**: objective type, target, route, gate, briefing, reward, next contract.
- [ ] **Step 2: Check player-facing clarity and repetition** across kill/collection/boss/elite objectives and the active quest HUD/diary.
- [ ] **Step 3: Fix the highest-impact verified gap** in text, objective tracking, route/claim UX or pacing; use data-driven changes where possible.
- [ ] **Step 4: Test every chain transition, save/resume, gating, claim-once behavior and final completion.**

### Task 6: Solo stabilization and QA build

- [ ] Run all 20 suites after Tasks 4–5; require zero `SCRIPT ERROR`, `ERROR:` or failed assertions.
- [ ] Review final UI/gameplay/missions captures at supported resolution.
- [ ] Export to a new uniquely named Windows QA binary; preserve prior builds.
- [ ] Smoke-test the packaged solo game and verify no connection is required.
- **Gate:** do not start LAN implementation until all preceding solo stages pass.

### Task 7: Add a minimal host-authoritative LAN vertical slice — final phase

**Files:**
- Create: `features/network/lan_session.gd`
- Create: `features/network/network_messages.gd` only if typed message validation is needed
- Modify: `project.godot` only if a network autoload proves necessary
- Modify: `features/menu/main_menu.gd`, `features/world/main.gd`, `features/ui/game_hud.gd`
- Create: `tests/test_lan_session.gd`

**Interfaces:**
- `LanSession` owns `ENetMultiplayerPeer`, exposes `host(port: int) -> Error`, `join(address: String, port: int) -> Error`, `close() -> void`, and emits peer/session lifecycle signals.
- Clients send bounded input/intent messages. Host validates sender, range, cooldown, state transitions and applies/rebroadcasts authoritative combat/reward results.
- Solo mode remains unchanged when no peer is connected; LAN world state is not written into the solo save until a separate, tested ownership decision.

- [ ] **Step 1: Define constants and validate LAN-only input**: default port `24567`, max peers `2`, address non-empty, reject invalid port and duplicate host/join calls.
- [ ] **Step 2: Add isolated unit tests for host/join validation and close/idempotency** using headless ENet peers on loopback.
- [ ] **Step 3: Implement session lifecycle and UI status**; disconnect must close peer and restore offline menu/game state without destroying the local save.
- [ ] **Step 4: Add server-authoritative combat/reward command validation**; reject client-provided damage, currency, inventory, position jumps beyond allowed movement, and stale sequence numbers.
- [ ] **Step 5: Run host and client in two local Godot processes**; verify connect, movement, one combat event, one reward, disconnect and clean rejoin.
- [ ] **Step 6: Run the full test set and packaged smoke test**; verify the solo launch and solo save path still work without networking.

## Execution policy

Proceed in order: Tasks 1–3 (solo/integration and interface) → Task 4 gameplay → Task 5 missions → Task 6 solo stabilization → Task 7 LAN last. Finish and verify each task before starting the next. Keep `task_plan.md`, `findings.md`, and `progress.md` current. The workspace has no Git metadata, so do not claim commits; report exact changed paths and test evidence instead.
