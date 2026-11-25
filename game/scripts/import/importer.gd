class_name GoalImporter
extends RefCounted
## Finds the original Goal! disks inside whatever the player points at: a folder,
## ADF disk images, a WHDLoad .lha/.zip, or an .hdf hard-disk image. Containers
## are searched recursively. Only disks whose SHA-1 matches KnownReleases are accepted.

const CONTAINER_EXTS := ["lha", "lzh", "zip", "hdf", "adf", "dsk"]
const MAX_FILE := 256 * 1024 * 1024
const MAX_DEPTH := 6

## disk number -> {data: PackedByteArray, sha1, source}
var found := {}
var messages: PackedStringArray = []
var _hashed := {}
## Folder depth limit; search_common() lowers it so a home folder stays quick.
var max_depth := MAX_DEPTH


## Searches the usual places for Goal! files: Downloads, Desktop, Documents, the home folder,
## and removable media (SD cards on the Steam Deck appear under /run/media). Shallow, and
## hidden folders are skipped.
func search_common() -> void:
	max_depth = 3
	var places := PackedStringArray()
	for d in [OS.SYSTEM_DIR_DOWNLOADS, OS.SYSTEM_DIR_DESKTOP, OS.SYSTEM_DIR_DOCUMENTS]:
		var p := OS.get_system_dir(d)
		if p != "" and not p in places:
			places.append(p)
	var home := OS.get_environment("HOME") if OS.get_environment("HOME") != "" else OS.get_environment("USERPROFILE")
	if home != "":
		places.append(home)
	for media in ["/run/media", "/media", "/mnt"]:
		if DirAccess.dir_exists_absolute(media):
			places.append(media)
	for p in places:
		if complete():
			break
		scan_path(p, 0)
	if not complete():
		messages.append("Searched: " + ", ".join(places))


func scan_paths(paths: PackedStringArray) -> void:
	for p in paths:
		scan_path(p, 0)


func complete() -> bool:
	return found.has(1) and found.has(2)


func scan_path(path: String, depth: int) -> void:
	if depth > max_depth or complete():
		return
	if DirAccess.dir_exists_absolute(path):
		var dir := DirAccess.open(path)
		if dir == null:
			return
		dir.include_hidden = false
		for f in dir.get_files():
			scan_path(path.path_join(f), depth + 1)
		for d in dir.get_directories():
			if not d.begins_with(".") and not d in ["node_modules", "AppData", "Library", "proc", "sys"]:
				scan_path(path.path_join(d), depth + 1)
		return
	if not FileAccess.file_exists(path):
		messages.append("Not found: %s" % path)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		messages.append("Could not open %s" % path)
		return
	var size := f.get_length()
	var ext := path.get_extension().to_lower()
	# Folders are searched quietly: only disk-sized files and known containers.
	if size != KnownReleases.ADF_SIZE and not ext in CONTAINER_EXTS:
		return
	if size > MAX_FILE:
		messages.append("Skipped %s (too large)" % path.get_file())
		return
	if ext == "zip":
		f.close()
		_scan_zip(path, path.get_file(), depth)
		return
	scan_bytes(f.get_buffer(size), path.get_file(), depth)


func scan_bytes(data: PackedByteArray, source: String, depth: int) -> void:
	if depth > MAX_DEPTH or complete():
		return
	if data.size() == KnownReleases.ADF_SIZE:
		_check_disk(data, source)
		var fs := AmigaDos.open(data)
		if fs.ok():
			_scan_dos(fs, source, depth)
		return
	if LhaReader.looks_like_lha(data):
		var lha := LhaReader.open(data)
		if lha.error != "":
			messages.append("%s: %s" % [source, lha.error])
		for e in lha.entries:
			if complete():
				return
			var ext: String = e.path.get_extension().to_lower()
			if e.size == KnownReleases.ADF_SIZE or ext in CONTAINER_EXTS:
				scan_bytes(lha.read(e), source + " > " + e.path, depth + 1)
		return
	if data.size() > 4 and data[0] == 0x50 and data[1] == 0x4b and data[2] == 3 and data[3] == 4:
		var tmp := "user://import_tmp_%d.zip" % depth
		var w := FileAccess.open(tmp, FileAccess.WRITE)
		w.store_buffer(data)
		w.close()
		_scan_zip(tmp, source, depth)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return
	var dos := AmigaDos.open(data)
	if dos.ok():
		_scan_dos(dos, source, depth)
	elif data.size() > KnownReleases.ADF_SIZE and dos.error.begins_with("hard drive"):
		messages.append("%s: %s" % [source, dos.error])


func _scan_zip(path: String, source: String, depth: int) -> void:
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		messages.append("%s: could not open zip" % source)
		return
	for name in zip.get_files():
		if complete():
			break
		if name.ends_with("/"):
			continue
		var ext := name.get_extension().to_lower()
		var base := name.get_file().to_lower()
		# Zip has no cheap size query; read only plausible disk files and containers.
		if ext in CONTAINER_EXTS or base.begins_with("disk.") or ext == "":
			scan_bytes(zip.read_file(name), source + " > " + name, depth + 1)
	zip.close()


func _scan_dos(fs: AmigaDos, source: String, depth: int) -> void:
	for e in fs.list_files():
		if complete():
			return
		var ext: String = e.path.get_extension().to_lower()
		if e.size == KnownReleases.ADF_SIZE or ext in CONTAINER_EXTS:
			scan_bytes(fs.read(e.block), source + " > " + e.path, depth + 1)


func _check_disk(data: PackedByteArray, source: String) -> void:
	var sha := ByteUtil.sha1_hex(data)
	if _hashed.has(sha):
		return
	_hashed[sha] = true
	var info := KnownReleases.describe(sha)
	if not info.is_empty():
		var n: int = info.disk
		if not found.has(n):
			found[n] = {"data": data, "sha1": sha, "source": source, "release": info.release}
			messages.append("Found disk %d (%s) in %s" % [n, info.release, source])
		return
	if KnownReleases.REJECTED.has(sha):
		messages.append("%s: %s" % [source, KnownReleases.REJECTED[sha]])
		return
	var disk := GoalDisk.open(data)
	if disk != null:
		messages.append("%s: an unrecognised version of Goal! %s. Only the SPS 1817 (v1.1) disks are supported so far." % [source, disk.label])
