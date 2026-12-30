extends SceneTree
## Makes the build's teams and players (TeamBase) from an exported teams.csv:
##   godot --headless --path game --script res://tests/make_team_base.gd -- <teams.csv> <out.json>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var r := TeamBase.make(a[0], a[1])
	print("TEAM BASE: %s, %d teams from %d rows%s" % ["ok" if r.ok else "FAILED", r.teams, r.rows, "" if r.errors.is_empty() else ": " + "; ".join(r.errors.slice(0, 5))])
	quit(0 if r.ok else 1)
