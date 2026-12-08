extends Node
## The player's saved regex files in the terminal. Each file is plain text in user://code:
##   <name>.rx  the regex (lines starting with # are comments; the first other line is the pattern)
##   <name>.in  the test text last used with it
## Saves go to a temporary file first and are then renamed, so closing the app mid-save can't corrupt a file.

signal files_changed

const EXT := "rx"
const INPUT_EXT := "in"
const MAX_NAME_LENGTH := 40

var dir := "user://code"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir)


func list() -> PackedStringArray:
	var names := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return names
	for f in d.get_files():
		if f.get_extension() == EXT:
			names.append(f.get_basename())
	names.sort()
	return names


func exists(file_name: String) -> bool:
	return FileAccess.file_exists(_path(file_name, EXT))


func sanitize(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		var c := ch.unicode_at(0)
		var allowed := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch in [" ", "-", "_"]
		out += ch if allowed else "_"
	out = out.substr(0, MAX_NAME_LENGTH).strip_edges()
	return out if out != "" else "untitled"


## Creates an empty file with a unique name and returns that name.
func create(wanted: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var base := sanitize(wanted)
	var n := base
	var i := 2
	while exists(n):
		n = "%s %d" % [base, i]
		i += 1
	write(n, "")
	files_changed.emit()
	return n


func read(file_name: String) -> String:
	return _read(_path(file_name, EXT))


func read_input(file_name: String) -> String:
	return _read(_path(file_name, INPUT_EXT))


func write(file_name: String, text: String) -> bool:
	return _write(_path(file_name, EXT), text)


func write_input(file_name: String, text: String) -> bool:
	return _write(_path(file_name, INPUT_EXT), text)


func rename_file(old_name: String, wanted: String) -> String:
	var new_name := sanitize(wanted)
	if new_name == old_name:
		return old_name
	if exists(new_name):
		return ""
	if DirAccess.rename_absolute(_path(old_name, EXT), _path(new_name, EXT)) != OK:
		return ""
	if FileAccess.file_exists(_path(old_name, INPUT_EXT)):
		DirAccess.rename_absolute(_path(old_name, INPUT_EXT), _path(new_name, INPUT_EXT))
	files_changed.emit()
	return new_name


func delete(file_name: String) -> bool:
	var ok := DirAccess.remove_absolute(_path(file_name, EXT)) == OK
	if FileAccess.file_exists(_path(file_name, INPUT_EXT)):
		DirAccess.remove_absolute(_path(file_name, INPUT_EXT))
	files_changed.emit()
	return ok


## The regex in a file's text: the first line that is not blank and not a # comment.
static func pattern_of(text: String) -> String:
	for line in text.split("\n"):
		var t := line.strip_edges(false, true).trim_suffix("\r")
		if t.strip_edges() != "" and not t.strip_edges().begins_with("#"):
			return t
	return ""


func _path(file_name: String, ext: String) -> String:
	return "%s/%s.%s" % [dir, sanitize(file_name), ext]


func _read(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_warning("CodeFiles: could not read %s (error %d)" % [path, FileAccess.get_open_error()])
		return ""
	return f.get_as_text()


func _write(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("CodeFiles: could not write %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK
