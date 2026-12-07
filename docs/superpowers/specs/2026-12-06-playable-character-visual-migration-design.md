# Playable Character Visual Migration Design

## Goal

Replace the two active playable visuals (Vanguard and Ranger) with Quaternius modular humanoid appearances, and extend character creation to choose a masculine or feminine body presentation. Use the Peasant outfit for Vanguard and Ranger outfit for Ranger. Preserve class, nickname, campaign, combat, equipment, and save behavior. KayKit enemies, NPCs, scenery, and any still-used shared resources are outside this replacement.

This document is a design specification, not authorization to begin implementation. No project assets or gameplay files are to be removed as part of this specification.

## Current state

- The project uses Godot 4.7.2 with the GL Compatibility renderer.
- `features/menu/main_menu.gd` already provides character creation with nickname and class selection.
- `features/account/account_state.gd` validates nicknames and creates account characters; `WorldState` uses schema 4 and supports up to four character slots.
- The runtime catalog currently has two player classes: Vanguard uses the Iron visual and Ranger uses the KayKit Ranger visual. Knight, Barbarian, and Mage model paths remain in legacy visual/tests but are not runtime classes.
- `CharacterVisual` owns model setup, animation state, equipment attachment, and combat animation signals. `combat_actor.gd` and world setup also make model-specific assumptions.
- UAL2 Standard is already present at `assets/animations/ual2/UAL2_Standard.glb`; two clips have been retargeted for Iron. The existing character pipeline uses retargeted UAL Standard (UAL1) clips for generic idle, locomotion, attack, death, and talking states.
- Current UAL2 retargeting is a narrow prototype, not yet a general modular-character pipeline.
- Official product pages describe Universal Base Characters as including male and female humanoid models, Fantasy Outfits as compatible with those base characters, and UAL2 as a humanoid animation library ready for retargeting. The packs are listed as CC0. These claims establish a promising direction, not verified compatibility of every Standard-tier asset combination in this project.

## Scope and non-goals

### In scope

- Replace both active playable visuals, including Iron for Vanguard, with the verified Quaternius appearance assemblies.
- Let a new character choose class, nickname, and masculine/feminine body presentation.
- Provide a class-appropriate default outfit assembled from the available modular assets.
- Persist the selected presentation and appearance with the character, independently of class.
- Use existing UAL Standard retargeted clips for generic coverage; use UAL2 only for supplemental actions whose source clips and retargeted results meet gameplay needs.
- Preserve the existing four-slot account behavior, gameplay stats, weapons, combat timings, and old-save progress.

### Out of scope

- Replacing KayKit skeleton enemies, NPCs, scenery, or equipment that remains in use.
- Replacing Bronthak or other non-player character visuals.
- Redesigning class balance, combat timing, movement, or campaign progression.
- Adding a general-purpose cosmetic editor, arbitrary color picker, or more body options than the verified packs support.
- Removing legacy files before proving they have no remaining references and the replacement passes validation.

## Product and asset assumptions

- Use the Universal Base Characters as the body/head foundation and Fantasy Outfits as modular class clothing, subject to inspection of the actual downloaded Standard files.
- Treat masculine/feminine selection as a visual body-presentation choice, not as a gameplay stat or class restriction.
- The nickname and class flow already exist and should be extended rather than replaced.
- Use only assets whose file contents, required dependencies, and license notices have been checked. Keep the project license/attribution inventory accurate.
- If Standard does not contain a usable male and female base plus sufficient outfits for both runtime classes, stop at the compatibility gate and present the missing-content options before acquiring a different tier.
- Do not assume UAL2 covers every required locomotion, attack, hit reaction, death, or interaction clip until its actual Godot assets are inspected and tested.

## Proposed experience

1. Character creation continues to collect nickname and class.
2. Add an explicit masculine/feminine appearance choice with a live preview when technically practical.
3. Changing class updates the default outfit and class equipment, but does not silently change the chosen body presentation or nickname.
4. Confirming creation validates the existing nickname rules, class ID, appearance choice, and available appearance catalog entry before creating the character.
5. The character list and in-world player use the saved appearance. Existing characters receive a safe default appearance during save migration.

The initial appearance scope is deliberately small: body presentation plus a deterministic class outfit. Additional cosmetics can be designed separately after the base pipeline is proven.

## Data and save design

- Add a versioned appearance value to each character record (at minimum the selected body presentation; optionally a stable outfit/catalog key if required by the implementation).
- Keep appearance data separate from class progression and equipment state. Class changes must not erase identity or progression.
- Bump the account/world save schema only as required by the final data shape.
- Migrate older saves non-destructively: retain nickname, class, progression, inventory, equipment, quests, and slot selection; assign a valid default appearance to records without one.
- Invalid or unknown appearance keys must resolve to a safe catalog default and must not invalidate or overwrite an otherwise recoverable save.
- Preserve the current safe-mode behavior for invalid save files.

## Character assembly and animation

- Add a data-driven appearance catalog that resolves body presentation and class outfit to compatible imported assets. Avoid scattering file paths or pack-specific names across gameplay logic.
- Keep the visual root, combat signals, hitboxes, and actor-facing API stable so the migration does not change gameplay behavior.
- Verify modular pieces share the expected skeleton/rest pose and do not visibly clip at joints. Prefer a skinned assembly using a shared skeleton; use separate meshes only where their imported rigging supports it.
- Reuse/adapt the inspected UAL Standard and UAL2 retarget tools only after verifying target skeleton hierarchy, rest transforms, bone axes, and clip names. Do not rely on literal bone-name matching alone.
- Prefer in-place clips for movement because the game code controls actor translation. Root-motion clips must not add a second movement source.
- Validate class weapon attachment points, hand grips, foot contact, idle/walk/run, class attacks, damage reaction, death, and return-to-idle behavior. UAL2 does not contain generic Idle/Jog_Fwd/Death01 clips; use verified UAL Standard clips for those states and document any remaining class-specific action fallback rather than silently substituting unrelated motion.

## Migration sequence

1. **Asset audit:** inspect the actual Standard packages, file formats, skeletons, model variants, modular pieces, animation clips, and license files. Record exact chosen files and hashes.
2. **Technical pilot:** import both presentations and outfit families, split the base head from clothing-hidden body geometry, and bake generic UAL Standard clips plus any useful UAL2 actions in an isolated scratch scene. Confirm rendered assembly, retarget quality, renderer behavior, and GLB scale/orientation.
3. **Appearance catalog and save design:** settle stable IDs and defaults before changing creation or serialization.
4. **Character creation and persistence:** add selection/preview and migration tests while retaining existing visuals as a fallback.
5. **Class integration:** map Vanguard and Ranger to verified outfit combinations; validate equipment and gameplay-facing animation contracts.
6. **Visual and regression QA:** inspect both presentations across all classes, including combat and menu previews; run focused and full regression suites and verify old-save migration.
7. **Legacy cleanup:** only after every gate passes, remove the four playable KayKit model references and files proven exclusive to them. Keep shared KayKit resources and all non-playable KayKit content.

## Risks and mitigations

- **Standard-tier content may be incomplete:** inventory the downloaded files first; stop and ask before expanding the acquisition scope. The supplied Standard packages contain both presentations for Peasant and Ranger outfits.
- **Retargeting may look incorrect despite humanoid labels:** require visual tests of representative clips and inspect rest-pose alignment before adopting the pipeline.
- **Modular outfits may not fit all body variants:** test both presentations and class outfits; do not assume a single mesh fits both.
- **Weapons may not align after rig changes:** validate attachment transforms and grips per appearance/class combination.
- **Save compatibility may regress:** migration tests must prove old progress and equipment survive, including malformed/unknown appearance values.
- **Legacy KayKit references may be indirect:** use reference searches and import dependency checks before deleting any file.
- **Visual style may still not harmonize with the game:** compare in-game captures in the actual environment and review silhouettes, palette, proportions, and readability before cleanup.

## Acceptance criteria

1. The Standard asset audit identifies usable masculine and feminine base appearances and a supported default outfit for both runtime classes (Peasant/Vanguard and Ranger/Ranger), or the work pauses for a content-tier decision.
2. A Godot 4.7.2 / GL Compatibility pilot proves both body presentations import, assemble with an outfit, and render correctly in-game.
3. Representative UAL2 locomotion and combat clips retarget without double movement, severe foot sliding, broken hierarchy, or loss of the character animation API.
4. Character creation accepts nickname, class, and appearance; validation rejects invalid or unavailable choices without creating partial records.
5. Both presentations can be created in every supported class combination and retain the chosen appearance when class changes.
6. New characters save and reload with the same nickname, class, and appearance.
7. Older saves migrate with all existing progression and inventory preserved and receive a valid default appearance.
8. Existing equipment, combat, movement, and account-slot behavior remains intact; focused tests and the full regression suite pass.
9. Active Vanguard/Ranger visual references are migrated only after validation; legacy Knight/Barbarian/Mage paths and KayKit enemies, NPCs, scenery, and shared dependencies remain unless separate reference audits prove a safe removal is in scope.
10. License records and source notices match the assets actually retained.

## Review gate

Review this specification before producing the implementation plan. The implementation plan must include the asset-audit/compatibility gate and must not begin destructive cleanup until the acceptance criteria above are met.

## Sources

- [Quaternius — Universal Base Characters](https://quaternius.itch.io/universal-base-characters)
- [Quaternius — Modular Character Outfits – Fantasy](https://quaternius.itch.io/modular-character-outfits-fantasy)
- [Quaternius — Universal Animation Library 2](https://quaternius.itch.io/universal-animation-library-2)
- [Quaternius — Universal Base Characters pack details](https://quaternius.com/packs/universalbasecharacters.html)
- [Quaternius — Modular Character Outfits – Fantasy pack details](https://quaternius.com/packs/modularcharacteroutfitsfantasy.html)

