class_name C26Calendar
extends RefCounted
## v2 (owner, 18 Dec: "why do the fixtures say day? normally it's a game a week or more if there is
## a cup"): the career's days as dates. A season is 46 match days (C26Season), not days of the
## year: the first is the second Saturday in August, each next one the Saturday after, but for the
## MIDWEEK ones, the Tuesday after the one before, so the 46th is in mid-May. A cup round shares its
## match day with the league and is played in the week after it: CUP_DAYS. Only what's shown, the
## months (pitches, monthly awards) and the transfer windows follow the dates; results don't.
## The dates are v2's, not the real fixture list's.

const MIDWEEK := [4, 16, 35, 43, 45]   # no cup is on these match days or the ones before them
const FULL := 46
## Days after the Saturday: domestic cups Tuesday, European Champions Wednesday, the others Thursday.
const CUP_DAYS := {"CS": 0, "FA": 3, "EFL": 3, "CUP": 3, "LC": 3, "UCL": 4, "UEL": 5, "UECL": 5}
const DAYS := ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
const MONTHS := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]


## Days from the first Saturday to a match day; last: the league's last match day.
static func offset(day: int, last := FULL) -> int:
	if day <= 0:
		return -7
	if day > last:   # finals and play-offs: Saturday, Tuesday, Saturday ...
		var k := day - last
		return offset(last, last) + (k + 1) / 2 * 7 + (3 if k % 2 == 0 else 0)
	if last == FULL:
		var before := MIDWEEK.filter(func(d): return d <= day).size()
		return (day - 1 - before) * 7 + (3 if day in MIDWEEK else 0)
	# Careers begun before 18 Dec in countries with fewer match days: spread over the same weeks.
	var half := int(round((day - 1) * 80.0 / maxf(last - 1, 1)))
	return half / 2 * 7 + (3 if half % 2 == 1 else 0)


## The date in a season starting in year, as Time's dictionary. cup: its id ("" a league match or
## play-off).
static func date(year: int, day: int, cup := "", last := FULL) -> Dictionary:
	var first := Time.get_unix_time_from_datetime_dict({"year": year, "month": 8, "day": 8, "hour": 12, "minute": 0, "second": 0})
	var weekday := int(Time.get_datetime_dict_from_unix_time(first).weekday)
	var n := (6 - weekday) % 7 + offset(day, last)
	if cup != "":
		n += int(CUP_DAYS.get(cup, 3)) if day <= last else (1 if cup in ["UCL", "UEL", "UECL"] else 0)
	elif day == last + 1:   # the play-offs' first round the Friday: a club in it can be in the cup final on the Saturday (30 Dec)
		n -= 1
	return Time.get_datetime_dict_from_unix_time(first + n * 86400)


static func of(s: Dictionary, day: int, cup := "") -> Dictionary:
	return date(int(s.get("year", 2026)), day, cup, int(s.get("playoff_day", FULL + 1)) - 1)


## "SAT 15 AUG".
static func text(s: Dictionary, day: int, cup := "") -> String:
	return words(of(s, day, cup))


static func words(d: Dictionary) -> String:
	return "%s %d %s" % [DAYS[int(d.weekday)], int(d.day), MONTHS[int(d.month) - 1]]


## For a deal from any season ("2026/27").
static func season_text(label: String, day: int) -> String:
	return words(date(int(label.get_slice("/", 0)), day))


## The cup a match belongs to, "" for the league and play-offs (C26Season.matches_on's match).
static func cup_of(m: Dictionary) -> String:
	return String(m.ref[0]) if String(m.get("kind", "")) == "cup" else ""


## Today: the waiting match's date, or the match day's.
static func today(c: C26Career) -> String:
	var m := c.season.pending(c.club) if c.club != "" else {}
	return text(c.season.s, int(c.season.s.day), cup_of(m) if not m.is_empty() else "")
