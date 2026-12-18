extends RefCounted
## v2 adverts for the boards (andre, 18 Dec: "some advertising can go all the way round and scroll;
## some advertisers pay more for more time or slots; use less black; on the smaller grounds which
## don't have LED make up random advertising too; for the really small grounds some is worn out or
## blank as nobody has bought any; some should be in the language of the home team"). Every name is
## made up: no real company or brand. Same fields as v2_led_boards.gd ADS, plus slots: how many
## turns it has bought (3 also goes all the way round, scrolling). Lettering has no accents: the
## boards' fonts (FONT5, FONT3) are plain capitals.

## A country's adverts and its WELCOME TO, by language.
const LOCAL := {
	"es": [
		{"name": "SOL Y MAR", "line": "VACACIONES", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun", "slots": 2},
		{"name": "CASA PEPITO", "line": "TAPAS Y VINO", "bg": [0xc8202a, 0x8e121a], "ink": 0xfff3d6, "ink2": 0xffd23a, "anim": "pizza"},
		{"name": "AUTOS RIVERO", "line": "COCHES USADOS", "bg": [0xf4c21a, 0xe0a010], "ink": 0x1a2a6c, "ink2": 0xb01020, "anim": "stripe"}],
	"fr": [
		{"name": "CHEZ MARGOT", "line": "BOULANGERIE", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pizza", "slots": 2},
		{"name": "VOLTIGEUR", "line": "VOITURES NEUVES", "bg": [0xf2f2f2, 0xd8dce6], "ink": 0x1c3f90, "ink2": 0xc8202a, "anim": "stripe"},
		{"name": "MER BLEUE", "line": "VACANCES", "bg": [0x18a0c8, 0x8fe0f0], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "sun"}],
	"de": [
		{"name": "HOPFENHOF", "line": "FRISCHES BIER", "bg": [0x2c7a3c, 0x1e5c2c], "ink": 0xffe9a0, "ink2": 0xffffff, "anim": "pint", "slots": 2},
		{"name": "BLITZMARKT", "line": "ALLES BILLIGER", "bg": [0xf4c21a, 0xe8a80c], "ink": 0xb01020, "ink2": 0x1c1c5c, "anim": "bolt"},
		{"name": "REISEWELT", "line": "URLAUB JETZT", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"}],
	"it": [
		{"name": "NONNA PINA", "line": "PASTA FRESCA", "bg": [0x2e9c47, 0x1f7a34], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pizza", "slots": 2},
		{"name": "VELOCINO", "line": "MOTO E SCOOTER", "bg": [0xd82028, 0xa8141c], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "stripe"},
		{"name": "MARE AZZURRO", "line": "VACANZE", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"}],
	"pt": [
		{"name": "PRAIA DOURADA", "line": "VIAGENS", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun", "slots": 2},
		{"name": "PADARIA LUZ", "line": "SEMPRE FRESCO", "bg": [0x2e9c47, 0x1f7a34], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "pizza"}],
	"nl": [
		{"name": "TULPENHUIS", "line": "BLOEMEN", "bg": [0xff7a1a, 0xe05c08], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "shine", "slots": 2},
		{"name": "FIETSKONING", "line": "FIETSEN", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xff9a3a, "anim": "stripe"}],
	"sv": [
		{"name": "FJALLSTUGAN", "line": "SEMESTER", "bg": [0x1a62b0, 0x3a8ad8], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "sun", "slots": 2},
		{"name": "KAFFEBODEN", "line": "NYMALET KAFFE", "bg": [0xf2e6c9, 0xdcc9a0], "ink": 0x6a3a1a, "ink2": 0x9b2d20, "anim": "shine"}],
	"tr": [
		{"name": "MAVI DENIZ", "line": "TATIL", "bg": [0x18a0c8, 0x8fe0f0], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "sun", "slots": 2},
		{"name": "USTA KEBAP", "line": "HER GUN TAZE", "bg": [0xc8202a, 0x8e121a], "ink": 0xfff3d6, "ink2": 0xffd23a, "anim": "pizza"}],
	"pl": [
		{"name": "ZLOTY KLOS", "line": "SWIEZY CHLEB", "bg": [0xf4c21a, 0xe0a010], "ink": 0x7a1a1a, "ink2": 0x4a2a12, "anim": "pizza", "slots": 2},
		{"name": "SZYBKI SKLEP", "line": "NOWE TELEFONY", "bg": [0xd82028, 0xa8141c], "ink": 0xffffff, "ink2": 0xffffff, "anim": "signal"}],
	"da": [
		{"name": "HAVNEKROEN", "line": "GOD MAD", "bg": [0xc8202a, 0x9c141c], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pint", "slots": 2},
		{"name": "CYKELSMEDEN", "line": "NYE CYKLER", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "stripe"}],
}
const WELCOME := {"en": "WELCOME TO", "es": "BIENVENIDOS A", "fr": "BIENVENUE A", "de": "WILLKOMMEN BEI", "it": "BENVENUTI A",
	"pt": "BEM-VINDOS A", "nl": "WELKOM BIJ", "sv": "VALKOMMEN TILL", "tr": "HOS GELDINIZ", "pl": "WITAMY", "da": "VELKOMMEN TIL"}

## The language of a home ground, by a word in its team file's name (career, world and disk files)
## or, for a national team, its name. Countries with no adverts here get English ones.
const COUNTRY := {"spain": "es", "spanish": "es", "argentin": "es", "mexic": "es", "chile": "es", "colombia": "es", "uruguay": "es", "peru": "es",
	"paraguay": "es", "ecuador": "es", "venezuela": "es", "bolivia": "es", "costa rica": "es", "panama": "es", "honduras": "es",
	"france": "fr", "french": "fr", "senegal": "fr", "ivory coast": "fr", "mali": "fr", "monaco": "fr", "luxembourg": "fr", "germany": "de", "german": "de", "austria": "de", "liechtenstein": "de",
	"switzerland": "de", "italy": "it", "italian": "it", "san_marino": "it", "san marino": "it", "portug": "pt", "brazil": "pt", "angola": "pt", "mozambique": "pt",
	"cape verde": "pt", "netherlands": "nl", "holland": "nl", "dutch": "nl", "belgium": "nl", "sweden": "sv", "swedish": "sv", "turkey": "tr", "turkiye": "tr",
	"poland": "pl", "denmark": "da", "danish": "da"}

## Shops and firms round a smaller ground (printed boards), English; elsewhere LOCAL's.
const TOWN := [
	{"name": "DAVES VANS", "line": "HIRE AND SALES", "bg": [0xf4f4f0, 0xf4f4f0], "ink": 0x1a3a8c, "ink2": 0xb01020},
	{"name": "THE OLD PLOUGH", "line": "FOOD ALL DAY", "bg": [0x2c7a3c, 0x2c7a3c], "ink": 0xffe9a0, "ink2": 0xffffff},
	{"name": "HOBBS AND SON", "line": "BUTCHERS", "bg": [0xc8303a, 0xc8303a], "ink": 0xffffff, "ink2": 0xffe9a0},
	{"name": "QUICKFIT BLINDS", "line": "FREE QUOTES", "bg": [0xf4c21a, 0xf4c21a], "ink": 0x2a2a6c, "ink2": 0x2a2a6c},
	{"name": "TERRYS TAXIS", "line": "DAY AND NIGHT", "bg": [0x2a66c8, 0x2a66c8], "ink": 0xffffff, "ink2": 0xffe04a},
	{"name": "GOLDEN COD", "line": "FISH AND CHIPS", "bg": [0x8fd0e8, 0x8fd0e8], "ink": 0x103a6c, "ink2": 0xb01020},
	{"name": "MILLERS TYRES", "line": "", "bg": [0xe87a20, 0xe87a20], "ink": 0xffffff, "ink2": 0xffffff},
	{"name": "BRIDGE ST DIY", "line": "PAINT AND TOOLS", "bg": [0xf4f4f0, 0xf4f4f0], "ink": 0x2c7a3c, "ink2": 0xc8303a},
	{"name": "ANNS CAFE", "line": "ALL DAY BREAKFAST", "bg": [0xf0b8c8, 0xf0b8c8], "ink": 0x7a1a3c, "ink2": 0x7a1a3c},
	{"name": "PARKER ROOFING", "line": "NO JOB TOO SMALL", "bg": [0x4a9ab0, 0x4a9ab0], "ink": 0xffffff, "ink2": 0xfff07a},
]
const BLANK := [0xe4e4dc, 0xd0d4d8, 0xc4ccc0]


## The home ground's language from its team's spec ("file.tms:Name") or a career's country.
static func language(spec: String) -> String:
	# The file's name first; a team's own name only in a file of nations (Perugia isn't Peru).
	var file := spec.get_slice(":", 0).to_lower()
	var s := spec.get_slice(":", 1).to_lower() if file.contains("nation") else file
	for k in COUNTRY:
		if s.contains(k):
			return COUNTRY[k]
	return "en"
