class_name Referees
extends RefCounted
## The referee table in master.dex (SPS 1817): 16 entries at file offset $24754, each four
## bytes then a zero-terminated name ("R.Milford"). Found by searching the disk for the name
## shown on the match screen in the recordings (session 1: R. MILFORD).
##
## Traced in the SR listing ($1646c, called by the match setup at $150d8 with the SELECT
## REFEREE choice, or a random index 0-15 when the choice is -1/RANDOM):
##   byte 0 -> A5-$4b0  foul threshold: a foul is given when random % 100 < it ($180d6;
##                      OriginalReferee.notice_foul). v1's captured 85 is S.Lodge's.
##   byte 1 -> A5-$4ae  red-card multiplier    } discipline at $18af4
##   byte 2 -> A5-$4ac  yellow-card multiplier } (OriginalReferee.discipline multipliers):
##   byte 3 -> A5-$4aa  warning multiplier     } random % A5-$308 < foul pressure * byte.
## Not used in play yet: v2 keeps threshold 85 until the owner agrees to the change.

const OFFSET := 0x24754
const COUNT := 16


## [{name, values: [b0, b1, b2, b3]}], or [] if the table isn't where SPS 1817 keeps it.
static func decode(master: PackedByteArray) -> Array:
	var out := []
	var o := OFFSET
	for i in COUNT:
		if o + 5 > master.size():
			return []
		var values := [master[o], master[o + 1], master[o + 2], master[o + 3]]
		var end := master.find(0, o + 4)
		if end < 0 or end - (o + 4) > 20 or end == o + 4:
			return []
		var name := master.slice(o + 4, end).get_string_from_ascii()
		for c in name:
			if c.unicode_at(0) < 32 or c.unicode_at(0) > 126:
				return []
		out.append({"name": name, "values": values})
		o = end + 1
	return out
