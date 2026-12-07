class_name SaveRepository
extends RefCounted

const MAGIC: String = "VEUSAVE3"
const MAGIC_LENGTH: int = 8
const CHECKSUM_LENGTH: int = 64
const HEADER_SIZE: int = MAGIC_LENGTH + CHECKSUM_LENGTH
const MAX_BYTES: int = 4 * 1024 * 1024
const BACKUP_COUNT: int = 3

var path: String = "user://campaign.save"

func write(snapshot: Dictionary) -> Error:
	var payload: PackedByteArray = var_to_bytes(snapshot)
	var header: PackedByteArray = MAGIC.to_ascii_buffer() + _checksum_bytes(payload).to_ascii_buffer()
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(header + payload)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		_remove_if_exists(temp_path)
		return error
	error = _rotate_backups()
	if error != OK:
		_remove_if_exists(temp_path)
		return error
	_remove_if_exists(path)
	error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		_remove_if_exists(temp_path)
	return error

func read_snapshot() -> Dictionary:
	var candidates: Array[String] = [path, path + ".bak.1", path + ".bak.2", path + ".bak.3"]
	for candidate: String in candidates:
		var result: Dictionary = _read(candidate)
		if not result.is_empty():
			return result
	return {}

func exists() -> bool:
	if FileAccess.file_exists(path):
		return true
	for index: int in range(1, BACKUP_COUNT + 1):
		if FileAccess.file_exists(path + ".bak.%d" % index):
			return true
	return false

func checksum(data: Dictionary) -> String:
	return _checksum_bytes(var_to_bytes(data))

func _checksum_bytes(data: PackedByteArray) -> String:
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode()

func _read(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var file: FileAccess = FileAccess.open(source, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		if file != null:
			file.close()
		return {}
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	if bytes.size() >= HEADER_SIZE and bytes.slice(0, MAGIC_LENGTH).get_string_from_ascii() == MAGIC:
		var expected: String = bytes.slice(MAGIC_LENGTH, HEADER_SIZE).get_string_from_ascii()
		var payload: PackedByteArray = bytes.slice(HEADER_SIZE)
		if _checksum_bytes(payload) != expected:
			return {}
		var raw: Variant = bytes_to_var(payload)
		return raw if raw is Dictionary else {}
	if bytes.size() < 4 or int(bytes.decode_u32(0)) != bytes.size() - 4:
		return {}
	var legacy: Variant = bytes_to_var(bytes.slice(4))
	return legacy if legacy is Dictionary else {}

func _rotate_backups() -> Error:
	for index: int in range(BACKUP_COUNT, 0, -1):
		var source: String = path if index == 1 else path + ".bak.%d" % (index - 1)
		var destination: String = path + ".bak.%d" % index
		if not FileAccess.file_exists(source):
			continue
		if FileAccess.file_exists(destination):
			var remove_error: Error = DirAccess.remove_absolute(destination)
			if remove_error != OK:
				return remove_error
		var copy_error: Error = DirAccess.copy_absolute(source, destination)
		if copy_error != OK:
			return copy_error
	return OK

func erase() -> Error:
	var targets: Array[String] = [path, path + ".tmp", path + ".bak"]
	for index: int in range(1, BACKUP_COUNT + 1):
		targets.append(path + ".bak.%d" % index)
	for target: String in targets:
		if not FileAccess.file_exists(target):
			continue
		var error: Error = DirAccess.remove_absolute(target)
		if error != OK:
			return error
	return OK

func _remove_if_exists(source: String) -> void:
	if FileAccess.file_exists(source):
		DirAccess.remove_absolute(source)
