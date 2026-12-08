extends SceneTree
var checks: int = 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("run")
func check(c: bool, d: String) -> void:
	checks += 1
	if not c:
		failures.append(d)
		printerr("FAIL: " + d)
func run() -> void:
	var path: String = "user://test_settings.cfg"
	var s: GameSettings = GameSettings.new()
	s.resolution_index = 3
	s.fullscreen = true
	s.quality = 0
	s.volume_master = 55.0
	s.volume_sfx = 33.0
	s.volume_ambience = 11.0
	check(s.save_settings(path) == OK, "settings save")
	var loaded: GameSettings = GameSettings.new()
	loaded.load_settings(path)
	check(loaded.resolution() == Vector2i(1920, 1080), "resolution persists")
	check(loaded.fullscreen and loaded.quality == 0, "fullscreen and quality persist")
	check(is_equal_approx(loaded.volume_sfx, 33.0) and is_equal_approx(loaded.volume_ambience, 11.0), "volumes persist")
	check(not loaded.shadows_enabled() and not loaded.fog_enabled(), "low quality disables shadows and fog")
	check(loaded.particles_scale() < 0.5, "low quality scales particles")
	loaded.apply()
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")) < -5.0, "sfx volume applied to bus")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("SETTINGS TESTS: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
