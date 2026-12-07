# Gameplay Audio Design

## Goal

Bring combat feedback, player footsteps, and regional ambience into Véu de Cinzas using the imported TomMusic SFX pack, without adding music or menu audio in this iteration.

## Current state

- The project targets Godot 4.7.2 with GL Compatibility.
- The TomMusic pack is stored at `assets/audio/tommusic_fantasy_sfx/OGG Files/` as 204 OGG files; attribution and license notes are in `assets/audio/tommusic_fantasy_sfx/ATTRIBUTION.txt`.
- The project currently has no audio players or configured audio buses beyond Godot's default Master bus.
- `features/world/main.gd` owns player and enemy combat resolution and maps the player's z-coordinate to six named regions.
- `features/character/combat_actor.gd` advances locomotion and has access to actual post-movement velocity and floor state.

## Architecture

Add a `GameAudio` autoload in `features/audio/game_audio.gd` as the single owner of SFX and ambience playback. It will own short-lived pooled/one-shot `AudioStreamPlayer3D` nodes routed to an `SFX` bus and two `AudioStreamPlayer` nodes routed to an `Ambience` bus. The two ambience players crossfade when the region's loop changes; setting an empty ambience stops both.

Keep the asset pack's source directory structure. The manager will expose small semantic methods (`play_sfx`, `play_random_sfx`, and `set_ambience`) and map only the sounds used by this iteration, rather than exposing pack filenames throughout gameplay code.

Combat attack sounds are triggered when an attack actually starts; impact sounds are triggered only after validated positive damage is applied. The player's footsteps are driven by grounded horizontal distance traveled, not frame timers, and use the current world region to choose only between reliably supported stone and dirt surfaces. Regional ambience follows the existing `_update_region()` boundary logic.

## Sound selection

- Melee swings: the pack's sword attack variants.
- Bow attacks: the pack's bow attack variants.
- Positive hits: sword or bow impact variants, chosen from the attacker's active class.
- Player footsteps: stone and dirt walk/run variants; suppress while airborne, dead, or gliding.
- Regional loops: forest ambience for Pouso da Bruma and the Ruínas do Juramento, cave ambience for the Cripta do Vale, and sea ambience for the Costa dos Ecos and Farol Submerso. The Vale das Cinzas uses the forest-night loop in this first pass.

Do not add enemy footsteps, spell-specific sound mapping, UI sounds, interactable sounds, or music in this iteration.

## Mix and playback behavior

- Every player must route to an existing named bus (`SFX` or `Ambience`); no player should silently fall back to Master.
- One-shot effects must overlap rather than cut each other off.
- Positional SFX use a consistent 3D attenuation range appropriate to the existing world scale.
- Ambient loops must loop in the imported OGG resource, use a quiet baseline level, and crossfade without overlapping at full volume.
- Returning to the main menu fades the gameplay ambience to silence.
- Expose bus levels through the AudioServer layout only; do not add UI controls in this iteration.
- Retain original audio files and their attribution. Do not copy the duplicate WAV set.

## Failure handling

Missing sound paths or an unknown semantic sound key must log a clear warning and skip playback without interrupting gameplay. The manager must not attempt to use freed players during overlapping one-shots. Region transitions to the current loop must not restart it.

## Acceptance criteria

1. The project starts in Godot 4.7.2 headless with the `GameAudio` autoload and audio bus layout.
2. Tests prove semantic mappings resolve to imported streams, SFX players use the SFX bus, ambient players use the Ambience bus, and repeated requests do not create a second full-volume copy of the same regional loop.
3. Tests prove validated combat hits emit one impact sound, rejected/out-of-range hits emit none, and player footsteps are suppressed while airborne or gliding.
4. Crossing each region boundary selects the specified ambient loop; remaining in the same region does not restart it.
5. The complete existing regression suite passes.
6. Final loudness, audibility, and subjective mix quality are checked by listening in the game; headless tests alone cannot establish these.
