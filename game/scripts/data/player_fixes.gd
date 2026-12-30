class_name PlayerFixes
extends RefCounted
## v2: skills of 2026/27 players the owner put right by hand (22 Dec), by name and skill place (0 pace ... 5 shooting ... 7
## keeping, as TeamFile.Player.skills). Over the player file and the clubs' strengths, wherever he plays: his club, his
## country, and careers already going (once: `fixed` in his entry, so his age still tells afterwards).
const SKILLS := {
	"D.KALANOVSKI": {0: 179},
	"JAMIE MARDIMAN": {0: 173, 5: 179},
}

## Pace over what he'd run with otherwise (DefenderPace), for defenders. The owner, 23 Dec: "make Van Helle 5 points faster". His stored
## pace (142) runs as 169 already, and 5 on that would show as only 1 more. J.HELLE: the same man in the Netherlands' squad.
const QUICKER := {"J.VAN HELLE": 5, "J.HELLE": 5}


static func quicker(name: String, position: int) -> int:
	return int(QUICKER.get(AlteredNames.of(name), 0)) if position == 1 else 0


static func teams(list: Array) -> void:
	for t in list:
		for p in t.players:
			var fix: Dictionary = SKILLS.get(AlteredNames.of(p.name), {})
			for k in fix:
				if k < p.skills.size():
					p.skills[k] = fix[k]


## A saved career's squads: {club id: {players: [...]}}.
static func career(squads: Dictionary) -> void:
	for id in squads:
		for p in squads[id].get("players", []):
			var fix: Dictionary = SKILLS.get(AlteredNames.of(String(p.get("name", ""))), {})
			if fix.is_empty() or p.get("fixed", false):
				continue
			for k in fix:
				if k < (p.get("skills", []) as Array).size():
					p.skills[k] = fix[k]
			p.fixed = true
