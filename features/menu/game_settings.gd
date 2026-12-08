class_name GameSettings
extends RefCounted

## Configurações locais persistidas em user://settings.cfg.
## Qualidade afeta sombras/névoa/partículas via flags lidas pelo mundo.

const PATH: String = "user://settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [Vector2i(960, 600), Vector2i(1280, 800), Vector2i(1440, 900), Vector2i(1920, 1080)]
const QUALITIES: Array[String] = ["Baixa", "Média", "Alta"]

var resolution_index: int = 2
var fullscreen: bool = false
var quality: int = 2
var volume_master: float = 80.0
var volume_sfx: float = 80.0
var volume_ambience: float = 70.0

func load_settings(path: String = PATH) -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return
	resolution_index = clampi(int(config.get_value("video", "resolution_index", 2)), 0, RESOLUTIONS.size() - 1)
	fullscreen = bool(config.get_value("video", "fullscreen", false))
	quality = clampi(int(config.get_value("video", "quality", 2)), 0, QUALITIES.size() - 1)
	# compat: versão antiga tinha só "volume"
	volume_master = float(config.get_value("audio", "volume_master", config.get_value("audio", "volume", 80.0)))
	volume_sfx = float(config.get_value("audio", "volume_sfx", 80.0))
	volume_ambience = float(config.get_value("audio", "volume_ambience", 70.0))

func save_settings(path: String = PATH) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("video", "resolution_index", resolution_index)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "quality", quality)
	config.set_value("audio", "volume_master", volume_master)
	config.set_value("audio", "volume_sfx", volume_sfx)
	config.set_value("audio", "volume_ambience", volume_ambience)
	return config.save(path)

func resolution() -> Vector2i:
	return RESOLUTIONS[resolution_index]

func shadows_enabled() -> bool:
	return quality >= 1

func fog_enabled() -> bool:
	return quality >= 1

func particles_scale() -> float:
	return [0.35, 0.7, 1.0][quality]

func apply() -> void:
	_apply_bus("Master", volume_master)
	_apply_bus("SFX", volume_sfx)
	_apply_bus("Ambience", volume_ambience)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if not fullscreen:
		DisplayServer.window_set_size(resolution())

func _apply_bus(bus_name: String, value: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, value <= 0.5)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 1.0) / 100.0))
