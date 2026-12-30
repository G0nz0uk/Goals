extends RefCounted
## The supporters' faces by their side's country (owner, 18 Dec: "more whiter in europe. In africa all will be
## black people like the african players. in south america it will be a mixture of white and black. in the
## uk, france, spain and some other western countries there will be some black and asian"). Each end has its own side's
## mix. Shares in a hundred of crowd.gdshader's SKINS: fair, light, olive, brown, dark, darkest. Rough mixes
## by eye for variety, not statistics.
const MIXES := {
	"europe": [60, 33, 5, 1, 1, 0],
	"west": [48, 27, 6, 9, 7, 3],       # the UK, France, Spain and their neighbours
	"south": [34, 47, 15, 2, 1, 1],     # Italy, Greece, the Balkans
	"turkey": [14, 46, 36, 4, 0, 0],
	"africa": [0, 0, 0, 0, 45, 55],
	"south_america": [22, 24, 18, 8, 16, 12],
	"andes": [6, 22, 42, 24, 4, 2],     # Bolivia, Peru, Ecuador, Mexico and Central America
	"caribbean": [2, 4, 5, 9, 40, 40],
	"north_america": [42, 22, 12, 8, 10, 6],
	"east_asia": [26, 56, 18, 0, 0, 0],
	"south_asia": [0, 4, 24, 58, 14, 0],
	"south_east_asia": [2, 22, 52, 24, 0, 0],
	"middle_east": [4, 30, 44, 17, 4, 1],
	"pacific": [4, 6, 20, 50, 18, 2],
}
## Words in a team file's name or a nation's name; the first that fits, so longer names go first.
const PLACES := [
	["northern ireland", "west"], ["ireland", "west"], ["england", "west"], ["english", "west"], ["first_division", "west"], ["second_division", "west"], ["third_division", "west"], ["fourth_division", "west"],
	["scot", "west"], ["wales", "west"], ["welsh", "west"], ["france", "west"], ["french", "west"], ["spain", "west"], ["spanish", "west"], ["netherlands", "west"],
	["holland", "west"], ["dutch", "west"], ["belgi", "west"], ["german", "west"], ["portug", "west"], ["switzerland", "west"], ["sweden", "west"], ["swedish", "west"], ["luxembourg", "west"],
	["ital", "south"], ["greece", "south"], ["greek", "south"], ["malta", "south"], ["cyprus", "south"], ["san_marino", "south"], ["san marino", "south"], ["albania", "south"], ["kosovo", "south"],
	["macedonia", "south"], ["montenegro", "south"], ["bulgaria", "south"], ["gibraltar", "south"], ["armenia", "south"], ["georgia", "south"],
	["turk_", "turkey"], ["turkey", "turkey"], ["turkish", "turkey"], ["turkiye", "turkey"], ["israel", "turkey"], ["azerbaijan", "turkey"], ["kazakhstan", "east_asia"],
]
const NATIONS := {
	"north_america": ["usa", "united states", "canada"],
	"andes": ["mexico", "costa rica", "el salvador", "guatemala", "honduras", "nicaragua", "panama", "bolivia", "peru", "ecuador", "puerto rico"],
	"south_america": ["argentina", "brazil", "chile", "colombia", "paraguay", "uruguay", "venezuela", "cuba", "dominican republic"],
	"east_asia": ["china", "japan", "south korea", "north korea", "korea", "hong kong", "macau", "mongolia", "taiwan", "kyrgyzstan"],
	"south_asia": ["india", "pakistan", "bangladesh", "sri lanka", "nepal", "bhutan", "maldives", "mauritius"],
	"south_east_asia": ["brunei", "cambodia", "guam", "indonesia", "laos", "malaysia", "myanmar", "philippines", "singapore", "thailand", "timor-leste", "vietnam"],
	"pacific": ["papua new guinea", "american samoa", "cook islands", "fiji", "new caledonia", "samoa", "solomon islands", "tahiti", "tonga", "vanuatu"],
	"west": ["australia", "new zealand"],
}


## The mix for a side: its team's spec ("file.tms:Name"), or a career's country.
static func of(spec: String) -> String:
	var file := spec.get_slice(":", 0).to_lower()
	var nation := file.contains("nation")
	var s := spec.get_slice(":", 1).to_lower() if nation else file
	if nation:
		if file.contains("african"):
			return "africa"
		for key in NATIONS:
			if s in NATIONS[key]:
				return key
		if file.contains("north_american"):
			return "caribbean"
		if file.contains("south_american"):
			return "south_america"
		if file.contains("asian"):
			return "middle_east"
		if file.contains("oceania"):
			return "pacific"
	for p in PLACES:
		if s.contains(p[0]):
			return p[1]
	return "europe"


## A fan's skin (crowd.gdshader SKINS) and hair (its HAIRS) from his own number: dark hair on darker skins.
static func pick(mix: String, n: int) -> Vector2i:
	var r := n % 100
	var skin := 0
	for share in MIXES.get(mix, MIXES.europe):
		if r < int(share):
			break
		r -= int(share)
		skin += 1
	skin = mini(skin, 5)
	var h := (n / 100) % 100
	var dark := skin >= 2 or mix in ["east_asia", "south_east_asia"]
	var hair := (0 if h < 92 else 4) if dark else (0 if h < 25 else (1 if h < 62 else (2 if h < 82 else (3 if h < 88 else 4))))
	return Vector2i(skin, hair)
