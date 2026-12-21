class_name TeamFile
extends RefCounted
## Goal! .tms team files (english.tms, european.tms, national.tms...).
##
## Layout (all big-endian), validated on all nine files. Field meanings come from the
## original loader ($bbc2 SR / $bc4c SPS), editor table (A5-$4b38 SPS) and tactic code;
## see docs/formats.md.
##   u32 team count N
##   N x { u32 record offset, 28-byte name }     index; first record at 4 + 32N
##   team record:
##     20-byte name, 20-byte manager
##     u16 default tactic  0 4-2-4, 1 4-3-3, 2 4-4-2, 3 5-3-2
##     u16 player count    (in-memory team slots hold at most 30)
##     kit: first kit {main colour, second colour, style}, second kit {same}
##     players x 28 bytes:
##       16-byte name
##       u8 position   0 goalkeeper, 1 defender, 2 midfield, 3 forward (runtime +$19e)
##       u8 shirt      squad number; shirts 1-11 start the match in that slot (12+ = bench)
##       u8 role       formation role 1-11 (1 = keeper); picks the .tac block (runtime +$16c)
##       8 skill bytes (see SKILLS)
##       u8 padding (0)

const POSITIONS := ["G", "D", "M", "F"]
const TACTICS := ["4-2-4", "4-3-3", "4-4-2", "5-3-2"]
const KIT_STYLES := ["plain", "stripes", "hoop", "sleeves", "halves", "sash"]

## Skill bytes in file order: label (from the in-game editor table) and the runtime
## player field it is loaded into (value >> 1, except pace).
const SKILLS := [
	{"key": "pace", "label": "Pace", "field": 0x17c},
	{"key": "stamina", "label": "Stamina", "field": 0x182},
	{"key": "resilience", "label": "Resilience", "field": 0x18a},
	{"key": "aggression", "label": "Aggression", "field": 0x184},
	{"key": "passing", "label": "Passing", "field": 0x186},
	{"key": "shooting", "label": "Shooting", "field": 0x180},
	{"key": "tackling", "label": "Tackling", "field": 0x188},
	{"key": "keeping", "label": "Keeping", "field": 0x18c},
]

## The in-game editor clamps skills to 0..200.
const SKILL_MAX := 200


## Original max-speed formula ($bbec): clamp((pace + 160) * speed / 320, 120, 360).
## `speed` is a global passed in by the caller (A5-$155e); its source is not yet traced.
static func max_speed(pace: int, speed: int) -> int:
	return clampi((pace + 160) * speed / 320, 120, 360)


const PLAYER_SIZE := 28


class Player:
	var name := ""
	var position := 0
	var shirt := 0
	var role := 0
	var skills := PackedByteArray()
	var pad := 0
	## v2 only (not in the .tms format): the player's look, {"skin", "hair", "eyes": indices into
	## Looks.SKINS/HAIRS/EYES, "tail": bool}. Missing keys are picked from his name (Looks).
	var look := {}
	## v2 only: the OpenSWOS price index (0-49) for the 2026/27 squads; -1 when not known.
	var price := -1
	## v2 only: the overall rating the owner's player file gives him (PlayerFile.apply), shown in
	## place of the one worked out from the skills (PlayerRating); 0 when the file hasn't got him,
	## and dropped when his skills or position are edited.
	var overall := 0
	## v2 only: the year he was born, from the player file's birthdate (PlayerFile.apply; 0: not
	## known). His value takes his age into account (C26Market.age_factor).
	var born := 0
	## v2 only (owner, 7 Dec: "I need see why and edit"): a value set by hand in the team editor or a
	## CSV (0: worked out, C26Market.value). Kept in Teams' edits as "value".
	var value_set := 0
	## v2 only (owner, 7 Dec: "have the players country flag against each player"): his OpenSWOS
	## nationality number (Nations.name_of gives the country); -1 when not known.
	var nation := -1


class Team:
	var name := ""
	var small_club := ""          # v2: a non-league list's club, its whole name (C26Teams._non_league, Stadiums.is_village)
	var stand_in := ""            # v2: a career club with no squad (C26Squads.team_for): its id; its players are from the disks
	var manager := ""
	var index_name := ""
	var default_tactic := 0
	var kit := PackedByteArray()  # main1, second1, style1, main2, second2, style2
	var players: Array[Player] = []

	## Starting XI in match-slot order: the players wearing shirts 1-11 ($bb7e).
	func lineup() -> Array[Player]:
		var out: Array[Player] = []
		for n in range(1, 12):
			for p in players:
				if p.shirt == n:
					out.append(p)
					break
		return out

	## kit_index 0 = first kit, 1 = second kit. Returns {main, second, style}.
	func kit_of(kit_index: int) -> Dictionary:
		var o := kit_index * 3
		return {"main": kit[o], "second": kit[o + 1], "style": kit[o + 2]}


static func decode(data: PackedByteArray) -> Array[Team]:
	var teams: Array[Team] = []
	if data.size() < 4:
		return teams
	var count := ByteUtil.be32(data, 0)
	if count < 1 or 4 + count * 32 > data.size():
		return teams
	for i in count:
		var off := ByteUtil.be32(data, 4 + i * 32)
		if off + 50 > data.size():
			return []
		var t := Team.new()
		t.index_name = ByteUtil.cstr(data, 8 + i * 32, 28)
		t.name = ByteUtil.cstr(data, off, 20)
		t.manager = ByteUtil.cstr(data, off + 20, 20)
		t.default_tactic = ByteUtil.be16(data, off + 40)
		var n := ByteUtil.be16(data, off + 42)
		t.kit = data.slice(off + 44, off + 50)
		if off + 50 + n * PLAYER_SIZE > data.size():
			return []
		for k in n:
			var o := off + 50 + k * PLAYER_SIZE
			var p := Player.new()
			p.name = ByteUtil.cstr(data, o, 16)
			p.position = data[o + 16]
			p.shirt = data[o + 17]
			p.role = data[o + 18]
			p.skills = data.slice(o + 19, o + 27)
			p.pad = data[o + 27]
			t.players.append(p)
		teams.append(t)
	return teams


## Writes teams back in the original layout. Names are NUL-padded; the original
## files contain stale bytes after the NUL, so only decode(encode(x)) == x holds,
## not byte equality with the disk file.
static func encode(teams: Array[Team]) -> PackedByteArray:
	var out := PackedByteArray()
	var n := teams.size()
	out.resize(4 + n * 32)
	_put32(out, 0, n)
	for i in n:
		_put32(out, 4 + i * 32, out.size())
		_put_str(out, 8 + i * 32, teams[i].index_name if teams[i].index_name != "" else teams[i].name, 28)
		var rec := PackedByteArray()
		rec.resize(50)
		_put_str(rec, 0, teams[i].name, 20)
		_put_str(rec, 20, teams[i].manager, 20)
		rec[40] = (teams[i].default_tactic >> 8) & 0xff
		rec[41] = teams[i].default_tactic & 0xff
		rec[42] = (teams[i].players.size() >> 8) & 0xff
		rec[43] = teams[i].players.size() & 0xff
		for k in 6:
			rec[44 + k] = teams[i].kit[k] if k < teams[i].kit.size() else 0
		for p in teams[i].players:
			var pr := PackedByteArray()
			pr.resize(PLAYER_SIZE)
			_put_str(pr, 0, p.name, 16)
			pr[16] = p.position
			pr[17] = p.shirt
			pr[18] = p.role
			for k in 8:
				pr[19 + k] = p.skills[k] if k < p.skills.size() else 0
			pr[27] = p.pad
			rec.append_array(pr)
		out.append_array(rec)
	return out


static func _put32(d: PackedByteArray, o: int, v: int) -> void:
	d[o] = (v >> 24) & 0xff
	d[o + 1] = (v >> 16) & 0xff
	d[o + 2] = (v >> 8) & 0xff
	d[o + 3] = v & 0xff


static func _put_str(d: PackedByteArray, o: int, s: String, size: int) -> void:
	var b := PackedByteArray()
	for ch in s:
		var code := ch.unicode_at(0)
		b.append(code if code < 256 else 0x3f)
	for i in size:
		d[o + i] = b[i] if i < mini(b.size(), size - 1) else 0


## A plain-text table for the asset browser.
static func describe_team(t: Team) -> String:
	var lines := PackedStringArray()
	var tactic: String = TACTICS[t.default_tactic] if t.default_tactic < TACTICS.size() else str(t.default_tactic)
	lines.append("%s   manager %s   default tactic %s" % [t.name, t.manager, tactic])
	for k in 2:
		var kit := t.kit_of(k)
		lines.append("%s kit: colour %d / colour %d, %s" % ["First " if k == 0 else "Second", kit.main, kit.second,
			KIT_STYLES[kit.style] if kit.style < KIT_STYLES.size() else str(kit.style)])
	var head := "%-17s %s %3s %4s " % ["Player", "P", "No", "Role"]
	for s in SKILLS:
		head += "%-11s" % s.label
	lines.append("")
	lines.append(head)
	for p in t.players:
		var row := "%-17s %s %3s %4s " % [p.name, POSITIONS[p.position] if p.position < 4 else "?", str(p.shirt) if p.shirt else "", str(p.role) if p.role else ""]
		for v in p.skills:
			row += "%-11d" % v
		lines.append(row)
	return "
".join(lines)


static func describe(teams: Array[Team]) -> String:
	var out := PackedStringArray()
	for t in teams:
		out.append(describe_team(t))
		out.append("")
	return "
".join(out)
