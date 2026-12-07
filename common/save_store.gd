class_name SaveStore
extends RefCounted

var path: String = "user://campaign.save"

func write(data: Dictionary) -> Error:
	var temp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(data, false)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		return error
	if FileAccess.file_exists(path):
		error = DirAccess.copy_absolute(path, path + ".bak")
		if error != OK:
			return error
	return DirAccess.rename_absolute(temp_path, path)

func read_snapshot() -> Dictionary:
	var result: Dictionary = _read(path)
	if result.is_empty():
		result = _read(path + ".bak")
	return result

func _read(source: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {}
	var file: FileAccess = FileAccess.open(source, FileAccess.READ)
	if file == null or file.get_length() > 2097152:
		return {}
	var data: Variant = file.get_var(false)
	file.close()
	return data if data is Dictionary else {}
