extends RefCounted
## The time of year at a ground (the owner, 28 Dec: "new grounds are great, make sure there the four seasons for each"): for the trees, the
## meadow and the shrubs round the small grounds and in the corners of the smaller league ones. A career's match has its date's; any other
## the one chosen in Options, or by chance. A match with snow is always in winter. Picture only: nothing here reaches the simulation.
const ALL := ["spring", "summer", "autumn", "winter"]
static var now := "summer"
static var replay := ""      # a saved replay's, for the next match only


## surface: the pitch's (OriginalAssets.surface); month: 1-12 in a career, else 0; luck: the same on both computers over LAN.
static func pick(surface: String, month: int, choice: String, luck: int) -> String:
	now = ALL[posmod(luck, 4)]
	if choice in ALL:
		now = choice
	elif choice == "calendar" and month == 0:
		month = int(Time.get_datetime_dict_from_system().month)
	if month > 0:
		now = of_month(month)
	if replay in ALL:
		now = replay
	replay = ""
	if surface in ["snow", "thaw"]:
		now = "winter"
	for a in OS.get_cmdline_user_args():      # screenshots
		if a.begins_with("--season="): now = a.get_slice("=", 1)
	return now


static func of_month(month: int) -> String:
	return ALL[(month + 9) % 12 / 3]


static func mix(a: int, b: int, t: float) -> int:
	var o := 0
	for s in [16, 8, 0]:
		o |= int(lerpf((a >> s) & 255, (b >> s) & 255, t)) << s
	return o


## Grass away from the pitch: fresh in spring, going over in autumn, dull in winter.
static func grass(c: int) -> int:
	match now:
		"spring": return mix(c, 0x7cd040, 0.14)
		"autumn": return mix(c, 0x8a7c30, 0.24)
		"winter": return mix(c, 0x7c7a50, 0.42)
	return c
