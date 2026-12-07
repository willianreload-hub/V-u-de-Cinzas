extends Node

signal sfx_played(key: StringName, position: Vector3)
signal ambience_changed(key: StringName)

const SFX_PATHS: Dictionary = {
	"sword_swing": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg",
	],
	"bow_shot": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Bow Attacks Hits and Blocks/Bow Attack 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Bow Attacks Hits and Blocks/Bow Attack 2.ogg",
	],
	"sword_impact": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 3.ogg",
	],
	"bow_impact": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Bow Attacks Hits and Blocks/Bow Impact Hit 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Bow Attacks Hits and Blocks/Bow Impact Hit 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Attacks/Bow Attacks Hits and Blocks/Bow Impact Hit 3.ogg",
	],
	"footstep_stone_walk": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Walk 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Walk 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Walk 3.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Walk 4.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Walk 5.ogg",
	],
	"footstep_stone_run": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Run 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Run 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Run 3.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Run 4.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Stone/Stone Run 5.ogg",
	],
	"footstep_dirt_walk": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Walk 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Walk 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Walk 3.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Walk 4.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Walk 5.ogg",
	],
	"footstep_dirt_run": [
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Run 1.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Run 2.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Run 3.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Run 4.ogg",
		"res://assets/audio/tommusic_fantasy_sfx/OGG Files/SFX/Footsteps/Dirt/Dirt Run 5.ogg",
	],
}

const AMBIENCE_PATHS: Dictionary = {
	"forest_night": "res://assets/audio/tommusic_fantasy_sfx/OGG Files/BGS Loops/Forest Night/Forest Night.ogg",
	"cave": "res://assets/audio/tommusic_fantasy_sfx/OGG Files/BGS Loops/Cave/Cave.ogg",
	"sea": "res://assets/audio/tommusic_fantasy_sfx/OGG Files/BGS Loops/Sea/Sea.ogg",
}

const SFX_POOL_SIZE: int = 16
const SFX_MAX_DISTANCE: float = 36.0
const AMBIENCE_TARGET_DB: float = -8.0
const AMBIENCE_SILENT_DB: float = -48.0

var current_ambience_key: StringName = &""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _loaded_sfx: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer3D] = []
var _ambience_players: Array[AudioStreamPlayer] = []
var _active_ambience_index: int = -1
var _ambience_tween: Tween

func _ready() -> void:
	_rng.randomize()
	for index: int in SFX_POOL_SIZE:
		var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		player.name = "SfxPlayer%d" % index
		player.bus = &"SFX"
		player.max_distance = SFX_MAX_DISTANCE
		player.unit_size = 1.0
		add_child(player)
		_sfx_players.append(player)
	for index: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "AmbiencePlayer%d" % index
		player.bus = &"Ambience"
		player.volume_db = AMBIENCE_SILENT_DB
		add_child(player)
		_ambience_players.append(player)

func has_sfx(key: StringName) -> bool:
	return SFX_PATHS.has(String(key))

func has_ambience(key: StringName) -> bool:
	return AMBIENCE_PATHS.has(String(key))

func get_sfx_streams(key: StringName) -> Array[AudioStream]:
	if _loaded_sfx.has(String(key)):
		return _loaded_sfx[String(key)]
	var streams: Array[AudioStream] = []
	for path: String in SFX_PATHS.get(String(key), []):
		var stream: AudioStream = load(path) as AudioStream
		if stream != null:
			streams.append(stream)
		else:
			push_warning("Audio SFX resource could not be loaded: %s" % path)
	_loaded_sfx[String(key)] = streams
	return streams

func get_ambience_stream(key: StringName) -> AudioStreamOggVorbis:
	var path: String = str(AMBIENCE_PATHS.get(String(key), ""))
	if path.is_empty():
		return null
	var stream: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
	if stream == null:
		push_warning("Audio ambience resource could not be loaded: %s" % path)
		return null
	stream.loop = true
	return stream

func play_sfx(key: StringName, position: Vector3, pitch_scale: float = 1.0) -> bool:
	var streams: Array[AudioStream] = get_sfx_streams(key)
	if streams.is_empty():
		push_warning("Unknown or unavailable SFX key: %s" % key)
		return false
	return _play_stream(key, streams[0], position, pitch_scale)

func play_random_sfx(key: StringName, position: Vector3, pitch_min: float = 0.96, pitch_max: float = 1.04) -> bool:
	var streams: Array[AudioStream] = get_sfx_streams(key)
	if streams.is_empty():
		push_warning("Unknown or unavailable SFX key: %s" % key)
		return false
	var stream: AudioStream = streams[_rng.randi_range(0, streams.size() - 1)]
	return _play_stream(key, stream, position, _rng.randf_range(pitch_min, pitch_max))

func _play_stream(key: StringName, stream: AudioStream, position: Vector3, pitch_scale: float) -> bool:
	for player: AudioStreamPlayer3D in _sfx_players:
		if player.playing:
			continue
		player.stream = stream
		player.global_position = position
		player.pitch_scale = pitch_scale
		player.play()
		sfx_played.emit(key, position)
		return true
	return false

func set_ambience(key: StringName, fade_seconds: float = 1.0) -> void:
	if key == current_ambience_key:
		return
	if not key.is_empty() and not has_ambience(key):
		push_warning("Unknown ambience key: %s" % key)
		return
	if _ambience_tween != null and _ambience_tween.is_running():
		_ambience_tween.kill()
	for index: int in _ambience_players.size():
		if index != _active_ambience_index:
			_ambience_players[index].stop()
			_ambience_players[index].volume_db = AMBIENCE_SILENT_DB
	_ambience_tween = create_tween().set_parallel(true)
	if key.is_empty():
		if _active_ambience_index >= 0:
			var outgoing: AudioStreamPlayer = _ambience_players[_active_ambience_index]
			_ambience_tween.tween_property(outgoing, "volume_db", AMBIENCE_SILENT_DB, fade_seconds)
			_ambience_tween.chain().tween_callback(outgoing.stop)
		_active_ambience_index = -1
		current_ambience_key = &""
		ambience_changed.emit(current_ambience_key)
		return
	var incoming_index: int = 0 if _active_ambience_index < 0 else 1 - _active_ambience_index
	var incoming: AudioStreamPlayer = _ambience_players[incoming_index]
	var outgoing: AudioStreamPlayer = _ambience_players[_active_ambience_index] if _active_ambience_index >= 0 else null
	incoming.stop()
	incoming.stream = get_ambience_stream(key)
	if incoming.stream == null:
		return
	incoming.volume_db = AMBIENCE_SILENT_DB
	incoming.play()
	_ambience_tween.tween_property(incoming, "volume_db", AMBIENCE_TARGET_DB, fade_seconds)
	if outgoing != null and outgoing.playing:
		_ambience_tween.tween_property(outgoing, "volume_db", AMBIENCE_SILENT_DB, fade_seconds)
		_ambience_tween.chain().tween_callback(outgoing.stop)
	_active_ambience_index = incoming_index
	current_ambience_key = key
	ambience_changed.emit(current_ambience_key)
