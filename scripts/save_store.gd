class_name SaveStore
extends RefCounted
## Writes one snapshot so that a phone may die at any moment. The new version is
## written next to the old one, read back, and only then takes its name. The
## version before stays as a spare.
##
## Invariant: after write() returned true, read() returns that snapshot. After
## false, or a kill at any point, it returns the last complete one.

const SCHEMA := 1

## Tests set this to see what happens when the storage is full.
static var broken := false


static func write(path: String, data: Dictionary) -> bool:
	if broken:
		return false
	var body := JSON.stringify(data)
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"schema": SCHEMA, "sum": body.sha256_text(), "body": body}))
	file.flush()
	var clean := file.get_error() == OK
	file.close()
	if not clean or _load(fresh).is_empty():
		return false
	if not _load(path).is_empty():
		DirAccess.rename_absolute(_real(path), _real(path + ".old"))
	return DirAccess.rename_absolute(_real(fresh), _real(path)) == OK


## The newest complete snapshot, or an empty dictionary.
static func read(path: String) -> Dictionary:
	for name: String in [path, path + ".new", path + ".old"]:
		var data := _load(name)
		if not data.is_empty():
			return data
	return {}


static func forget(path: String) -> void:
	for name: String in [path, path + ".new", path + ".old"]:
		if FileAccess.file_exists(name):
			DirAccess.remove_absolute(_real(name))


static func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var outer: Dictionary = parser.data
	if int(outer.get("schema", 0)) != SCHEMA or not outer.get("body") is String or String(outer.body).sha256_text() != outer.get("sum"):
		return {}
	if parser.parse(outer.body) != OK or not parser.data is Dictionary:
		return {}
	return whole(parser.data)


## JSON only knows floats. Every number of the save is a whole one.
static func whole(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Array:
		return value.map(whole)
	if value is Dictionary:
		var same := {}
		for name: Variant in value:
			same[name] = whole(value[name])
		return same
	return value


static func _real(path: String) -> String:
	return ProjectSettings.globalize_path(path)
