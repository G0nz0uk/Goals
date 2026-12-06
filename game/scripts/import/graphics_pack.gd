class_name GraphicsPack
extends RefCounted
## v2 graphics packs (owner, 6 Dec: "sprite and pitch replacement packs"). A pack is a folder
## of PNG files in user://packs/graphics/<name>/ that replace the images v2 otherwise decodes
## from the player's disks, one file at a time; anything the pack leaves out stays the
## original's. Options > Players and ball > Graphics pack chooses it (Settings
## display/graphics_pack, "" for none).
##
## Files a pack can hold (each the same size as the image it replaces, or it is ignored):
##   players/s<style><a|b>.png   player sheets for kit style 1-6 (a: running, b: actions), drawn
##                               with the kit's first colour as KEY_MAIN (#2040F0), its second
##                               as KEY_SECOND (#F020F0) and the shadow as KEY_SHADOW (#00FF00):
##                               v2 puts each team's colours in their place.
##   keeper/keeper.png, keeper/keeperwb.png   the keeper sheets.
##   ball.png, shadow.png        the ball and its shadow.
##   pitches/<v|h><surface>1.png the pitch pictures (norm, wet, muddy, wembl; v upright, h across).
##                               Only the picture: the surface's bounce and roll stay the disk's.
## "Make a template" (make_template) writes all of these from the player's own disks into a new
## pack folder, ready to draw over. Templates stay on the player's computer: nothing from the
## disks goes into the repository or a release.

const ROOT := "user://packs/graphics"
const KEY_MAIN := Color8(0x20, 0x40, 0xf0)
const KEY_SECOND := Color8(0xf0, 0x20, 0xf0)
const KEY_SHADOW := Color8(0x00, 0xff, 0x00)
const STYLES := 6
const SURFACES := ["norm", "wet", "muddy", "wembl"]

## Tests point this at their own folder.
static var root := ROOT


## The chosen pack's folder ("" when none is chosen or it has gone).
static func folder() -> String:
	var name := str(Settings.get_value("display", "graphics_pack"))
	if name == "":
		return ""
	var dir := root.path_join(name)
	return dir if DirAccess.dir_exists_absolute(dir) else ""


## The packs there are, by folder name.
static func names() -> Array:
	var out := []
	var d := DirAccess.open(root)
	if d == null:
		return out
	for n in d.get_directories():
		out.append(n)
	out.sort()
	return out


## The pack's image for rel (e.g. "ball.png") if it has one the same size as like; else null.
static func image(rel: String, like: Image) -> Image:
	var dir := folder()
	if dir == "" or like == null:
		return null
	var path := dir.path_join(rel)
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	if img.get_size() != like.get_size():
		push_warning("graphics pack: %s is %s, the original %s; not used" % [rel, img.get_size(), like.get_size()])
		return null
	img.convert(like.get_format())
	return img


## A player sheet from the pack with the key colours turned into the kit's.
static func kit_sheet(img: Image, main: Color, second: Color, shadow := Color(0, 0, 0, 0.35)) -> Image:
	var out := img.duplicate() as Image
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var k := Color(c.r, c.g, c.b, 1.0)
			if k.is_equal_approx(KEY_MAIN):
				out.set_pixel(x, y, main)
			elif k.is_equal_approx(KEY_SECOND):
				out.set_pixel(x, y, second)
			elif k.is_equal_approx(KEY_SHADOW):
				out.set_pixel(x, y, shadow)
	return out


## Writes every replaceable image from the player's disks into a new pack folder; returns the
## folder's name, or "" when the disks aren't imported.
static func make_template(name := "my_pack") -> String:
	if OriginalBinary.file("master.dex").is_empty():
		return ""
	var n := name
	var k := 2
	while DirAccess.dir_exists_absolute(root.path_join(n)):
		n = "%s_%d" % [name, k]
		k += 1
	var dir := root.path_join(n)
	for sub in ["players", "keeper", "pitches"]:
		DirAccess.make_dir_recursive_absolute(dir.path_join(sub))
	for style in range(1, STYLES + 1):
		for ab in ["a", "b"]:
			var img := Kits.player_sheet(OriginalBinary.file("s%d%s.iff" % [style, ab]), KEY_MAIN, KEY_SECOND, KEY_SHADOW)
			if img:
				img.save_png(dir.path_join("players/s%d%s.png" % [style, ab]))
	for stem in ["keeper", "keeperwb"]:
		var img := AmigaSprites.decode_sheet(OriginalBinary.file(stem + ".iff"))
		if img:
			img.save_png(dir.path_join("keeper/%s.png" % stem))
	for stem in ["ball", "shadow"]:
		var img := AmigaSprites.decode_spr(OriginalBinary.file(stem + ".spr"))
		if img:
			img.save_png(dir.path_join(stem + ".png"))
	for view in ["v", "h"]:
		for s in SURFACES:
			var pit := PitchMap.decode(OriginalBinary.file("%s%s1.pit" % [view, s]))
			if pit.ok():
				pit.to_image().save_png(dir.path_join("pitches/%s%s1.png" % [view, s]))
	var readme := FileAccess.open(dir.path_join("README.txt"), FileAccess.WRITE)
	if readme:
		readme.store_string("Goal! v2 graphics pack template, made from your own game disks.\n\n"
			+ "Draw over any of these PNG files and keep them the same size. Delete the ones you\n"
			+ "don't change: the game uses the disk's image for anything missing.\n\n"
			+ "players/: kit style 1-6, a = running, b = actions. Paint the kit's first colour as\n"
			+ "#2040F0, its second as #F020F0 and the shadow as #00FF00: each team's colours go\n"
			+ "there. Skin, hair and boots are drawn as they are.\n"
			+ "pitches/: v = upright, h = across. Only the picture changes, not how the ball runs.\n\n"
			+ "Then choose the pack in Options > Players and ball > Graphics pack.\n"
			+ "These files come from your disks: don't share them unless you've redrawn them.\n")
	return n
