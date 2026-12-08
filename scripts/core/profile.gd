extends Node
## The player's profile, saved on the phone only (user://profile.json).
## Versioned and carries an id, so syncing or a leaderboard can be added later without breaking old saves.

signal changed

const PATH := "user://profile.json"
const VERSION := 1

var data: Dictionary = {}


func _ready() -> void:
	load_profile()


func _default() -> Dictionary:
	return {
		"version": VERSION,
		"id": _new_id(),
		"name": "Agent",
		"settings": {"lamp": "on", "curtains": "open"},
		"progress": {},
		"records": {},
		"notes": "",
		"terminal": {"last_file": ""},
	}


func _new_id() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


func load_profile() -> void:
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary and int(parsed.get("version", 0)) == VERSION:
				data = _default()
				for k in parsed:
					data[k] = parsed[k]
				return
		# unreadable or from a newer version: keep a copy instead of overwriting it
		DirAccess.rename_absolute(PATH, PATH + ".bak")
	data = _default()
	save()


func save() -> bool:
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Profile: could not write %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(tmp, PATH)
	if err != OK:
		push_warning("Profile: could not finish saving (error %d)" % err)
		return false
	return true


func get_setting(key: String, fallback: Variant = null) -> Variant:
	return data.get("settings", {}).get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value
	save()
	changed.emit()
