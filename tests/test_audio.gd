extends SceneTree

var checks: int = 0
var failures: Array[String] = []
var played_keys: Array[StringName] = []
var ambience_events: Array[StringName] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		printerr("FAIL: " + description)

func record_sfx(key: StringName, _position: Vector3) -> void:
	played_keys.append(key)

func record_ambience(key: StringName) -> void:
	ambience_events.append(key)

func run() -> void:
	var audio: Node = root.get_node_or_null("GameAudio")
	check(audio != null, "GameAudio autoload exists")
	check(AudioServer.get_bus_index(&"SFX") >= 0, "SFX bus exists")
	check(AudioServer.get_bus_index(&"Ambience") >= 0, "Ambience bus exists")
	if audio != null:
		audio.sfx_played.connect(record_sfx)
		audio.ambience_changed.connect(record_ambience)
		check(audio._sfx_players.all(func(player: AudioStreamPlayer3D) -> bool: return player.bus == &"SFX"), "all positional SFX players route to SFX")
		check(audio._ambience_players.all(func(player: AudioStreamPlayer) -> bool: return player.bus == &"Ambience"), "all ambience players route to Ambience")
		check(audio.has_sfx(&"sword_swing"), "sword swing semantic mapping exists")
		check(audio.has_sfx(&"bow_shot"), "bow shot semantic mapping exists")
		check(audio.has_sfx(&"sword_impact"), "sword impact semantic mapping exists")
		check(audio.has_sfx(&"bow_impact"), "bow impact semantic mapping exists")
		check(audio.has_sfx(&"footstep_stone_walk"), "stone walk semantic mapping exists")
		check(audio.has_sfx(&"footstep_dirt_run"), "dirt run semantic mapping exists")
		check(audio.has_ambience(&"forest_night"), "forest ambience mapping exists")
		check(audio.has_ambience(&"cave"), "cave ambience mapping exists")
		check(audio.has_ambience(&"sea"), "sea ambience mapping exists")
		check(not audio.has_sfx(&"not_a_real_sound"), "unknown semantic key is rejected")
		for key: StringName in [&"sword_swing", &"bow_shot", &"sword_impact", &"bow_impact", &"footstep_stone_walk", &"footstep_dirt_run"]:
			for stream: AudioStream in audio.get_sfx_streams(key):
				check(stream != null, "%s resource loads" % key)
		for key: StringName in [&"forest_night", &"cave", &"sea"]:
			var stream: AudioStreamOggVorbis = audio.get_ambience_stream(key)
			check(stream != null, "%s ambience resource loads" % key)
			check(stream != null and stream.loop, "%s ambience loops" % key)
		check(audio.play_random_sfx(&"sword_swing", Vector3.ZERO), "mapped SFX plays")
		check(played_keys == [&"sword_swing"], "SFX emits one played event")
		audio.set_ambience(&"forest_night", 0.0)
		check(audio.current_ambience_key == &"forest_night", "ambience starts on the selected semantic key")
		check(ambience_events == [&"forest_night"], "ambience emits a change event")
		audio.set_ambience(&"forest_night", 0.0)
		check(audio.current_ambience_key == &"forest_night", "same ambience request does not change the active key")
		check(ambience_events.size() == 1, "same ambience request does not restart the loop")
		var actor: CombatActor = CombatActor.new()
		root.add_child(actor)
		actor.set_physics_process(false)
		await process_frame
		actor.health.configure(100)
		actor.footsteps_enabled = true
		actor.speed = 5.8
		actor.tick_footsteps(1.45, &"stone", true, true)
		check(played_keys.size() == 2 and played_keys.back() == &"footstep_stone_walk", "grounded player stride selects stone walk SFX")
		actor.tick_footsteps(0.0, &"stone", true, true)
		check(played_keys.size() == 2, "stationary frame emits no extra footstep")
		actor.tick_footsteps(1.45, &"stone", false, true)
		check(played_keys.size() == 2, "airborne player emits no footsteps")
		actor.gliding = true
		actor.tick_footsteps(1.45, &"stone", true, true)
		check(played_keys.size() == 2, "gliding player emits no footsteps")
		actor.gliding = false
		actor.speed = 7.0
		actor.tick_footsteps(1.8, &"dirt", true, true)
		check(played_keys.size() == 3 and played_keys.back() == &"footstep_dirt_run", "fast player stride selects dirt run SFX")
		actor.health.current = 0
		actor.tick_footsteps(1.8, &"dirt", true, true)
		check(played_keys.size() == 3, "dead player emits no footsteps")
		actor.free()
		audio.set_ambience(&"", 0.0)
		for player: AudioStreamPlayer3D in audio._sfx_players:
			player.stop()
			player.stream = null
		for player: AudioStreamPlayer in audio._ambience_players:
			player.stop()
			player.stream = null
		if audio._ambience_tween != null and audio._ambience_tween.is_running():
			audio._ambience_tween.kill()
		audio._loaded_sfx.clear()
		audio.free()
		await process_frame

	print("AUDIO TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
