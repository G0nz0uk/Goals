class_name GameText
extends RefCounted
## text.eng/.fre/.ger/.ita/.spa/.nor: newline-separated strings, grouped into
## sections by lines beginning with "!" (e.g. "!MainMenu"). Lines before the first
## marker belong to section "". "~n" is a line break; bytes 1-4 are placeholders
## the game fills in (team names, scores...).

var sections := {}  # name -> PackedStringArray
var order: PackedStringArray = []


static func decode(data: PackedByteArray) -> GameText:
	var t := GameText.new()
	var current := ""
	t.sections[current] = PackedStringArray()
	t.order.append(current)
	var text := ByteUtil.latin1(data)
	var lines := text.split("\n")
	if lines.size() > 0 and lines[lines.size() - 1] == "":
		lines.remove_at(lines.size() - 1)
	for line in lines:
		if line.begins_with("!") and line.length() > 1:
			current = line.substr(1)
			if not t.sections.has(current):
				t.sections[current] = PackedStringArray()
				t.order.append(current)
		else:
			t.sections[current].append(line)
	return t


func get_line(section: String, index: int) -> String:
	var s: PackedStringArray = sections.get(section, PackedStringArray())
	return s[index].replace("~n", "\n") if index < s.size() else ""


func describe() -> String:
	var out := PackedStringArray()
	for name in order:
		out.append("[%s]" % (name if name != "" else "(start)"))
		var i := 0
		for line in sections[name]:
			var shown := ""
			for ch in line:
				shown += ch if ch.unicode_at(0) >= 32 else "<%d>" % ch.unicode_at(0)
			out.append("  %3d  %s" % [i, shown])
			i += 1
	return "\n".join(out)
