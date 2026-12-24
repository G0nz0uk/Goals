extends RefCounted
## v2 LED advertising boards at the big clubs' grounds (owner, 13-14 Dec: "LED boards for top
## clubs"; "they have a fine grid ... make up lots of adverts and animation: holidays,
## restaurants, sports makers, drink companies, films, music, games, books, fashion, beers";
## photos of real pitch-side LED boards). Not in the original, whose boards are printed (the pitch
## pictures' adidas boards). Presentation only. Every advert is made up: no real company or brand.
##
## find() looks for the board faces on the pitch picture as drawn (either view, after the ground
## is built): long bands 9-18 px thick in the boards' own colours (the face #ccccee, its letters
## #444477, the shading #88aacc; measured on the pitch pictures, 14 Dec). A board seen from
## behind (the far end in the upright view) shows no face and is left as it is.
##
## Each face becomes an LED screen, one LED to a pixel of the picture with a fine dark grid
## between them (one screen pixel, whatever the zoom). Two adverts alternate along the boards, as
## at a real ground, each a panel with its own little animation (ADS: a few frames, drawn into
## small pictures the first time they're shown); every SHOW seconds the next pair wipes across.
## Between them come the home club's welcome in its colours and the score. After a goal the
## boards flash GOAL! in the scorers' colours. Lettering in 5x7 and 3x5 pixel fonts of v2's own.
## Adverts, colours, timings and fonts are v2's choices.

const FACE := [0xccccee, 0x444477, 0x88aacc]
const MIN_RUN := 40           # a band this long or longer, along the board
const GAP := 2                # breaks this short (a post) don't end a run
const THICK := Vector2i(9, 18)
const H := 14                 # LED rows drawn (scaled to each board's thickness)
const SHOW := 7.0             # seconds each pair of adverts stays
const WIPE := 0.45            # seconds the next pair takes to wipe across
const FRAMES := 8             # animation frames an advert has
const FPS := 7.0
const GRID := Color(0.0, 0.0, 0.0, 0.42)

## The adverts: name, a short line under it (or ""), background top and bottom, lettering,
## second colour, and the animation (_icon()).
const ADS := [
	{"name": "SOLARA", "line": "HOLIDAYS", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"},
	{"name": "MAMMA ROSA", "line": "PIZZERIA", "bg": [0xc8202a, 0x8e121a], "ink": 0xfff3d6, "ink2": 0x2e9c47, "anim": "pizza"},
	{"name": "VELOX", "line": "SPORT", "bg": [0xf4c21a, 0xe8a80c], "ink": 0x1a2a6c, "ink2": 0xb01020, "anim": "stripe", "slots": 3},
	{"name": "FIZZBANG", "line": "COLA", "bg": [0xe0141f, 0x9c0b12], "ink": 0xffffff, "ink2": 0xffffff, "anim": "bubbles", "slots": 3},
	{"name": "STARFALL", "line": "AT CINEMAS NOW", "bg": [0x2a3aa0, 0x4a2c9c], "ink": 0xf4c542, "ink2": 0xffffff, "anim": "stars"},
	{"name": "NEON KITES", "line": "NEW ALBUM", "bg": [0x7a2ab8, 0x5a1a90], "ink": 0xffb0f0, "ink2": 0x38f2ff, "anim": "eq"},
	{"name": "PIXEL QUEST II", "line": "OUT NOW", "bg": [0x1a7a3a, 0x145c2c], "ink": 0xb8ffb0, "ink2": 0xffe14a, "anim": "hero"},
	{"name": "INKWELL", "line": "BOOKS", "bg": [0xf2e6c9, 0xdcc9a0], "ink": 0x4a2a12, "ink2": 0x9b2d20, "anim": "book"},
	{"name": "MARLO & FINCH", "line": "", "bg": [0xffffff, 0xeeeeee], "ink": 0x111111, "ink2": 0xc9a23a, "anim": "shine"},
	{"name": "OLD ANVIL", "line": "LAGER", "bg": [0x1e6a3c, 0x165030], "ink": 0xf2c230, "ink2": 0xffffff, "anim": "pint"},
	{"name": "BYTEWAVE", "line": "MOBILE", "bg": [0x00a6b4, 0x00707a], "ink": 0xffffff, "ink2": 0xffffff, "anim": "signal", "slots": 2},
	{"name": "TURBO", "line": "ENERGY", "bg": [0xff7a1a, 0xe05808], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "bolt", "slots": 2},
	# the owner, 18 Dec: "create lots more advertisers too".
	{"name": "SKYWADDLE", "line": "LOW FARES", "bg": [0x18a0c8, 0x0e7098], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "plane", "slots": 2},
	{"name": "ZIPPADEE", "line": "TAXIS", "bg": [0xf4c21a, 0xe0a010], "ink": 0x1c1c5c, "ink2": 0xb01020, "anim": "car", "slots": 2},
	{"name": "GRUMBLEBEAN", "line": "COFFEE", "bg": [0x6a3a1a, 0x4e2810], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee", "slots": 2},
	{"name": "CAPTAIN CRUMB", "line": "FISH BAR", "bg": [0x1c4fa0, 0x143c80], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"},
	{"name": "GLOOPERS", "line": "BUBBLE GUM", "bg": [0xff5ab0, 0xd83a90], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "bubbles"},
	{"name": "KRAKENFUL", "line": "SEAFOOD GRILL", "bg": [0x0c6a70, 0x08505a], "ink": 0xffb43c, "ink2": 0xffffff, "anim": "fish"},
	{"name": "SNOOZLEBURY", "line": "BEDS AND SOFAS", "bg": [0x3a2a8c, 0x2a1c6c], "ink": 0xc0d0ff, "ink2": 0xffe04a, "anim": "stars"},
	{"name": "WIBBLE", "line": "JELLY SWEETS", "bg": [0x2ea83c, 0x1f8a2c], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bubbles"},
	{"name": "QUIRKBOX", "line": "GAMES CONSOLE", "bg": [0xd82028, 0xa8141c], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "hero", "slots": 3},
	{"name": "PENGUIN BAY", "line": "FROZEN FOOD", "bg": [0xa0e0ff, 0x60c0f0], "ink": 0x10306c, "ink2": 0xc8202a, "anim": "drop"},
	{"name": "TOFFEE LANE", "line": "SWEET SHOP", "bg": [0xf0a020, 0xd88008], "ink": 0x5a1a0a, "ink2": 0x7a1060, "anim": "shine"},
	{"name": "ROCKET SOCKS", "line": "FEET FIRST", "bg": [0xe8481c, 0xc03410], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "stripe"},
	{"name": "SPLOSHLEYS", "line": "RAINCOATS", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xa0f0ff, "ink2": 0xffffff, "anim": "drop"},
	{"name": "HONKERS", "line": "USED CARS", "bg": [0x1f8a3c, 0x14702c], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "car"},
	{"name": "NIBBLEGOAT", "line": "CHEESE", "bg": [0xf2e6c9, 0xdcc9a0], "ink": 0x2c5a2c, "ink2": 0x9b2d20, "anim": "shine"},
	{"name": "MISTY MOOR", "line": "SPRING WATER", "bg": [0x40b8e0, 0x1c90c0], "ink": 0xffffff, "ink2": 0x0a2a60, "anim": "drop"},
	{"name": "SPUDDLESTONE", "line": "CRISPS", "bg": [0xe8a010, 0xc88008], "ink": 0x8a1410, "ink2": 0x1c1c5c, "anim": "stars", "slots": 2},
	{"name": "WHIRLYDROME", "line": "FUNFAIR", "bg": [0xc8105c, 0x980a44], "ink": 0xffe45a, "ink2": 0x60f0ff, "anim": "sun"},
	{"name": "TWO LEFT BOOTS", "line": "FOOTBALL SHOP", "bg": [0x14702c, 0x0e5820], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "ball", "slots": 2},
	{"name": "THE LAST WHISTLE", "line": "NEW FILM", "bg": [0x5a1a90, 0x40106c], "ink": 0xffc040, "ink2": 0xffffff, "anim": "stars"},
	{"name": "NOODLE COMET", "line": "HOT IN TWO MINUTES", "bg": [0xf26400, 0xd04c00], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "pizza"},
	{"name": "HUMBUZZLE", "line": "RADIO", "bg": [0x00808a, 0x006068], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "eq"},
	{"name": "BISCUIT TIN BOYS", "line": "ON TOUR", "bg": [0x1c2c80, 0x141f60], "ink": 0xff9ad0, "ink2": 0x60f0ff, "anim": "eq"},
	{"name": "FROGGATT AND FINN", "line": "SUITS", "bg": [0x24508c, 0x183a6c], "ink": 0xf0d890, "ink2": 0xffffff, "anim": "shine"},
	{"name": "DRAGON ALLEY", "line": "NEW COMIC", "bg": [0xb01824, 0x881018], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "book"},
	{"name": "PLONKPAY", "line": "SEND MONEY FAST", "bg": [0x6cc820, 0x4ea010], "ink": 0x14304c, "ink2": 0x0c5010, "anim": "signal", "slots": 2},
	{"name": "OVER THE BAR", "line": "SPORTS CAFE", "bg": [0x8a1c6c, 0x6a1050], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "ball"},
	{"name": "SIR LOIN", "line": "STEAK HOUSE", "bg": [0x8c1c14, 0x6c120c], "ink": 0xffd890, "ink2": 0xffffff, "anim": "pizza"},
	{"name": "WOBBLY WHEEL", "line": "CIDER", "bg": [0xc84c14, 0xa0380c], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "pint"},
	{"name": "MR EKE'S BARBERS", "line": "SHORT BACK AND SIDES", "bg": [0x0c3c9c, 0x082c78], "ink": 0xffffff, "ink2": 0xff6a60, "anim": "stripe"},
	{"name": "ARTHERY'S BAKERY", "line": "BAKED THIS MORNING", "bg": [0xb4500c, 0x8c3c08], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "shine"},
	{"name": "JETPACK JIM", "line": "GAME OF THE YEAR", "bg": [0x2038b0, 0x14288c], "ink": 0xffa030, "ink2": 0xffffff, "anim": "bolt"},	# the owner, 21 Dec: "we need more advertisments, they always seem to be the same adverts".
	{"name": "MOONBEAM MILK", "line": "FRESH EVERY DAY", "bg": [0x1c5cb8, 0x14468c], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "drop"},
	{"name": "CLOUDHOPPER", "line": "AIRWAYS", "bg": [0x0c78b8, 0x095d8f], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "plane"},
	{"name": "TICKTOCK", "line": "WATCHES", "bg": [0x1a1a3c, 0x10102a], "ink": 0xf0d890, "ink2": 0xffffff, "anim": "shine"},
	{"name": "RUMBLETUM", "line": "PIES", "bg": [0xb4500c, 0x8c3c08], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "pizza"},
	{"name": "BRIGHTSPARK", "line": "ENERGY", "bg": [0x00a050, 0x007a3c], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bolt"},
	{"name": "PEBBLEDASH", "line": "BUILDERS", "bg": [0xf4c21a, 0xe0a010], "ink": 0x1c1c5c, "ink2": 0xb01020, "anim": "stripe"},
	{"name": "GIGGLEWORKS", "line": "TOYS", "bg": [0xe0307c, 0xae2560], "ink": 0xfff07a, "ink2": 0x60f0ff, "anim": "bubbles"},
	{"name": "NIGHT OWL", "line": "FM RADIO", "bg": [0x2a1c6c, 0x201554], "ink": 0xffc040, "ink2": 0xffffff, "anim": "eq"},
	{"name": "COMET KART", "line": "RACING GAME", "bg": [0xd82028, 0xa8141c], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "car"},
	{"name": "FOXGLOVE", "line": "PERFUME", "bg": [0x8a1c8c, 0x6b156d], "ink": 0xffb0f0, "ink2": 0xffffff, "anim": "shine"},
	{"name": "SNAPPYCAM", "line": "PHONES", "bg": [0x00a6b4, 0x00707a], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "signal"},
	{"name": "BIG KETTLE", "line": "TEA", "bg": [0x2e9c47, 0x1f7a34], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "coffee"},
	{"name": "HAPPY HADDOCK", "line": "FISH FINGERS", "bg": [0x0c5ca8, 0x094783], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"},
	{"name": "DRIZZLE", "line": "UMBRELLAS", "bg": [0x3a3a9c, 0x2a2a7c], "ink": 0xa0f0ff, "ink2": 0xffffff, "anim": "drop"},
	{"name": "SUNNYSIDE", "line": "BREAKFAST CEREAL", "bg": [0xf26400, 0xd04c00], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "sun"},
	{"name": "THUNDERCLAP", "line": "HEADPHONES", "bg": [0x111111, 0x222222], "ink": 0x38f2ff, "ink2": 0xffffff, "anim": "eq"},
	{"name": "GOLDEN BOOT", "line": "FOOTBALL BOOTS", "bg": [0x14702c, 0x0e5820], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "ball"},
	{"name": "STAR STRIKER", "line": "VIDEO GAME", "bg": [0x2038b0, 0x14288c], "ink": 0xffa030, "ink2": 0xffffff, "anim": "hero"},
	{"name": "PADDLEFOOT", "line": "SWIM SCHOOL", "bg": [0x18a0c8, 0x0e7098], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "drop"},
	{"name": "CRUMBLEWICK", "line": "CANDLES", "bg": [0x7c1c3c, 0x5c142c], "ink": 0xffd890, "ink2": 0xffffff, "anim": "shine"},
	{"name": "WHIZZPOP", "line": "LEMONADE", "bg": [0xf4e01a, 0xe0c010], "ink": 0x1c5c2c, "ink2": 0xd82028, "anim": "bubbles"},
	{"name": "IRONCLAD", "line": "INSURANCE", "bg": [0x24508c, 0x183a6c], "ink": 0xffffff, "ink2": 0xf0d890, "anim": "shine"},
	{"name": "ROVER ROADS", "line": "CAR HIRE", "bg": [0xe8481c, 0xc03410], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "car"},
	{"name": "PIXIE DUST", "line": "GLITTER", "bg": [0x5a1a90, 0x40106c], "ink": 0xffb0f0, "ink2": 0xfff07a, "anim": "stars"},
	{"name": "BLUE YONDER", "line": "CRUISES", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"},
	{"name": "CHUCKLE CHANNEL", "line": "COMEDY ON TV", "bg": [0xff7a1a, 0xe05c08], "ink": 0xffffff, "ink2": 0x1c1c5c, "anim": "signal"},
	{"name": "MIGHTY MUNCH", "line": "BURGERS", "bg": [0xc8202a, 0x8e121a], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "pizza"},
	{"name": "TOPSPIN", "line": "TENNIS RACKETS", "bg": [0x6cc820, 0x4ea010], "ink": 0x14304c, "ink2": 0xffffff, "anim": "ball"},
	{"name": "STARLIGHT STORES", "line": "OPEN LATE", "bg": [0x1c2c80, 0x141f60], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "stars"},
	{"name": "WOOLLY WARMERS", "line": "KNITWEAR", "bg": [0xc8105c, 0x980a44], "ink": 0xffffff, "ink2": 0xffe45a, "anim": "stripe"},
	{"name": "HOT ROCKET", "line": "CHILLI SAUCE", "bg": [0xb01824, 0x881018], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "bolt"},
	{"name": "GREEN FINCH", "line": "SAVINGS", "bg": [0x0c5c34, 0x084426], "ink": 0xffffff, "ink2": 0xffc040, "anim": "shine"},
	{"name": "HONEYPOT LANE", "line": "HONEY", "bg": [0xf0a020, 0xd88008], "ink": 0x5a1a0a, "ink2": 0xffffff, "anim": "shine"},
	{"name": "SPEEDY SPANNER", "line": "CAR REPAIRS", "bg": [0x14309c, 0x0c2478], "ink": 0xffdc28, "ink2": 0xffffff, "anim": "car"},
	{"name": "DOODLEBUG", "line": "CRAYONS", "bg": [0xff5ab0, 0xd83a90], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "book"},
	{"name": "CANNONBALL", "line": "ROLLER COASTER", "bg": [0x8a1c6c, 0x6a1050], "ink": 0xffe04a, "ink2": 0x60f0ff, "anim": "sun"},
	{"name": "PUDDLE JUMPER", "line": "WELLIES", "bg": [0x2ea83c, 0x1f8a2c], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "drop"},
	{"name": "ACE OF CLUBS", "line": "GOLF", "bg": [0x1e6a3c, 0x165030], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "ball"},
	{"name": "SILVER STREAK", "line": "TRAINS", "bg": [0x4c5466, 0x363e4e], "ink": 0xffffff, "ink2": 0x60f0ff, "anim": "stripe"},
	{"name": "MAPLEWOOD", "line": "GUITARS", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "eq"},
]

## The faces, in picture pixels: {rect: Rect2i, along_x: bool}.
var boards: Array = []
var home_name := "HOME"
var away_name := "AWAY"
var colours := [[Color.WHITE, Color.RED], [Color.WHITE, Color.BLUE]]   # each side's [main, second]
var _time := 0.0
var _goal_time := -100.0
var _goal_side := 0
var _score := [0, 0]
var _panels := {}             # key -> [ImageTexture per frame]
var _pic_w := 0               # the picture's width (which side a side board is on)
var _order: Array = []        # the shows in turn: [ad, ad] pairs and "club" / "score"


## v2 (18 Dec): the adverts shown here (ADS and the home country's, v2_adverts.gd) and the language.
const Adverts := preload("res://scripts/match/v2_adverts.gd")
const SCROLL := 26.0          # px a second, an advert going all the way round
var ads: Array = []
var language := "en"


## p_seed: the match's, so the adverts come in another order each time (18 Dec).
var _seed := 0


func _init(p_language := "en", p_seed := 0) -> void:
	language = p_language
	_seed = p_seed
	# Abroad only the local language's (owner, 22 Dec; until then ADS and a few of theirs).
	ads = Adverts.local(language)
	if ads.is_empty():
		ads = ADS.duplicate()
	# An advertiser with more slots comes round more often; one with 3 also has the boards to
	# itself for a turn, its advert scrolling all the way round.
	var turns := []
	for i in ads.size():
		for k in int(ads[i].get("slots", 1)):
			turns.append([i, k])
	turns.sort_custom(func(a, b): return hash(a[0] * 7919 + a[1] * 104729 + p_seed * 31) < hash(b[0] * 7919 + b[1] * 104729 + p_seed * 31))
	var round := range(ads.size()).filter(func(i): return int(ads[i].get("slots", 1)) >= 3)
	var pairs := 0
	while turns.size() >= 2:
		var a: int = turns.pop_front()[0]
		var j := 0
		while j < turns.size() - 1 and int(turns[j][0]) == a:
			j += 1
		_order.append([a, turns.pop_at(j)[0]])
		pairs += 1
		if pairs % 3 == 0:
			_order.append(["club", "score"])
		elif pairs % 3 == 1 and not round.is_empty():
			_order.append([round.pop_front()])


## Finds the boards' faces on the picture (any format).
func find(img: Image) -> void:
	boards.clear()
	var pic := img.duplicate() as Image
	pic.convert(Image.FORMAT_RGB8)
	var w := pic.get_width()
	var h := pic.get_height()
	_pic_w = w
	var data := pic.get_data()
	var face := PackedByteArray()
	face.resize(w * h)
	for i in w * h:
		var c := (data[i * 3] << 16) | (data[i * 3 + 1] << 8) | data[i * 3 + 2]
		face[i] = 1 if c in FACE else 0
	var found := _bands(face, w, h, true) + _bands(face, w, h, false)
	# A band's rows can group twice (one run per section, and the whole length): keep the
	# largest, not the parts inside it.
	for b in found:
		# A goal is no board (owner, 18 Dec: "nets on a snowy pitch it shows advertising in the net"): the
		# snow in the net is a board's colour. Boards run the length of a side; a goal is about 97 px wide.
		var inside: bool = b.along_x and b.rect.size.x < 150 and absi((b.rect as Rect2i).get_center().x - w / 2) < 60
		for o in found:
			if o != b and (o.rect as Rect2i).grow(2).encloses(b.rect) and (o.rect as Rect2i).get_area() > (b.rect as Rect2i).get_area():
				inside = true
				break
		if not inside:
			boards.append(b)


## Bands along x (rows of long runs, grouped) or along y.
func _bands(face: PackedByteArray, w: int, h: int, along_x: bool) -> Array:
	var lines := h if along_x else w
	var length := w if along_x else h
	var runs := []   # per line: [[from, to], ...]
	for l in lines:
		var found := []
		var start := -1
		var gap := 0
		for k in length + GAP + 1:
			var on := k < length and face[(l * w + k) if along_x else (k * w + l)] == 1
			if on:
				if start < 0:
					start = k
				gap = 0
			elif start >= 0:
				gap += 1
				if gap > GAP:
					var end := k - gap
					if end - start + 1 >= MIN_RUN:
						found.append([start, end])
					start = -1
					gap = 0
		runs.append(found)
	var out := []
	var open := []   # {from line, to line, a, b}
	for l in lines + 1:
		var next_open := []
		var here: Array = runs[l] if l < lines else []
		var used := {}
		for band in open:
			var joined := false
			for i in here.size():
				var r: Array = here[i]
				if r[0] <= band.b and r[1] >= band.a and not used.has(i):
					band.to = l
					band.a = mini(band.a, r[0])
					band.b = maxi(band.b, r[1])
					used[i] = true
					joined = true
					break
			if joined:
				next_open.append(band)
			else:
				var thick: int = band.to - band.from + 1
				if thick >= THICK.x and thick <= THICK.y:
					var rect := Rect2i(band.a, band.from, band.b - band.a + 1, thick) if along_x \
						else Rect2i(band.from, band.a, thick, band.b - band.a + 1)
					out.append({"rect": rect, "along_x": along_x})
		for i in here.size():
			if not used.has(i):
				next_open.append({"from": l, "to": l, "a": here[i][0], "b": here[i][1]})
		open = next_open
	return out


## v2 printed boards (18 Dec), for a ground without LEDs: each board a row of painted panels, still,
## with no grid. wear: 0 a middling ground; 1 a small one; 2 a really small one. The small ones' are in
## bold colours (Adverts.bold()), unfaded, with no blank panels, some of them with runs of damp (owner, 18 Dec:
## "too light and pastally, they need to be bold colours"; they were faded by up to 45%, flaking and part blank).
## seed: the ground's, so it always has the same boards. Made once, drawn as a picture each.
var _printed: Array = []      # a texture a board; empty: LEDs
func print_boards(wear: int, seed: int) -> void:
	var pool: Array = Adverts.local(language)
	var abroad := not pool.is_empty()
	if not abroad:
		pool = Adverts.TOWN
	if abroad:
		pass   # only their own language's
	elif wear == 0:
		var there := pool.map(func(a): return a.name)
		pool = pool + ADS.filter(func(a): return int(a.get("slots", 1)) < 3 and not a.name in there)
	else:
		pool = pool + Adverts.TOWN.slice(0, 2)
	_printed.clear()
	var n := 0
	# v2 (21 Dec): about two boards in five are the ground's own sponsors, the same each time (seed, the club's); the rest are
	# bought for the day and change from match to match (_seed).
	for b in boards:
		var length: int = b.rect.size.x if b.along_x else b.rect.size.y
		var img := Image.create(length, H, false, Image.FORMAT_RGBA8)
		var x := 0
		var last := ""
		while x < length:
			var own := _mix_hash(seed, n)   # the ground's: its damp, and its sponsors
			var h := own if own % 100 < 40 else _mix_hash(seed ^ _seed, n + 7919)
			n += 1
			var pick := h % pool.size()
			while pool[pick].name == last:
				pick = (pick + 1) % pool.size()
			last = pool[pick].name
			var r := (own >> 9) % 100
			var ad: Dictionary = (pool[pick] as Dictionary).duplicate() if wear == 0 else Adverts.bold(pool[pick])
			ad.anim = ""
			var panel := _make_ad(ad, 0)
			var worn := r < (45 if wear >= 2 else 20) and wear > 0
			_paint_age(panel, 0.10 if wear == 0 else 0.0, own if worn else -1)
			panel.fill_rect(Rect2i(0, 0, 1, H), Color8(0x50, 0x50, 0x58))   # the panel's join
			img.blit_rect(panel, Rect2i(0, 0, mini(panel.get_width(), length - x), H), Vector2i(x, 0))
			x += panel.get_width()
		_printed.append(ImageTexture.create_from_image(img))


## LED boards on some sides only (owner, 23 Dec: "adding LED boards 1 one side only as you can only afford that"): the printed ones there
## taken away. sides: "w" the main stand's touchline, "e" the other, "n" the top goal in the upright view, "s" the bottom one.
func light(sides: Array, across: bool, size: Vector2i) -> void:
	for i in mini(boards.size(), _printed.size()):
		var at: Vector2i = (boards[i].rect as Rect2i).get_center()
		var side := ("n" if at.y < size.y / 2 else "s") if boards[i].along_x else ("w" if at.x < size.x / 2 else "e")
		if across:
			side = ("e" if at.y < size.y / 2 else "w") if boards[i].along_x else ("s" if at.x < size.x / 2 else "n")
		if side in sides:
			_printed[i] = null


## Paint gone pale (share of a dull grey) and, with a seed of 0 or more, runs of damp.
func _paint_age(img: Image, pale: float, seed: int) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y).lerp(Color8(0xb8, 0xb8, 0xb0), pale)
			if seed >= 0:
				if _mix_hash(seed, x / 2) % 23 == 0 and y > 3:
					c = c.darkened(0.14)
			img.set_pixel(x, y, c)


static func _mix_hash(a: int, b: int) -> int:
	return hash(a * 73856093 + b * 19349663) & 0x7fffffff


func tick(dt: float, score: Array, goal: bool, scorer_side: int) -> void:
	_time += dt
	if goal and _time - _goal_time > 6.0:
		_goal_time = _time
		_goal_side = scorer_side
	if score != _score:
		_panels.erase("score")
	_score = score.duplicate()


## Draws every board in view. offset: the picture's top left as drawn; seen: the view's rect;
## base: the canvas transform the picture is drawn with (the camera and zoom).
## v2 (owner, 22 Dec): in the evening the boards are brighter (BRIGHT) and light the grass in front of and behind them.
var evening := false
const BRIGHT := 1.35
const GLOW := 16.0                # px either side
const GLOW_COLOUR := Color(0.62, 0.78, 1.0)
func _draw_glow(ci: CanvasItem, length: float, thick: float) -> void:
	var near := Color(GLOW_COLOUR, 0.24)
	var none := Color(GLOW_COLOUR, 0.0)
	for side in [[0.0, -GLOW], [thick, thick + GLOW]]:
		ci.draw_polygon(PackedVector2Array([Vector2(0, side[0]), Vector2(length, side[0]), Vector2(length - 6.0, side[1]), Vector2(6.0, side[1])]), PackedColorArray([near, near, none, none]))


func draw(ci: CanvasItem, offset: Vector2, seen: Rect2, base: Transform2D) -> void:
	var goal := _time - _goal_time < 6.0
	var show := int(_time / SHOW)
	var into := _time - show * SHOW
	var frame := int(_time * FPS) % FRAMES
	for bi in boards.size():
		var b: Dictionary = boards[bi]
		var r := Rect2(Vector2(b.rect.position) + offset, Vector2(b.rect.size))
		if not r.intersects(seen):
			continue
		var along_x: bool = b.along_x
		var length := r.size.x if along_x else r.size.y
		var thick := r.size.y if along_x else r.size.x
		# Board-local: x along the board, y across it, 0-thick. A side board's lettering has its
		# top to the stand behind it: on the left it reads upwards, on the right downwards
		# (17 Dec, the owner: "the LED board on the right is upside down": both read upwards, so the
		# right one had its top to the pitch).
		var local := Transform2D(0.0, r.position)
		if not along_x:
			var right_side := _pic_w > 0 and (b.rect as Rect2i).get_center().x > _pic_w / 2
			local = Transform2D(PI / 2.0, Vector2(r.end.x, r.position.y)) if right_side \
				else Transform2D(-PI / 2.0, Vector2(r.position.x, r.end.y))
		ci.draw_set_transform_matrix(base * local)
		if bi < _printed.size() and _printed[bi] != null:
			ci.draw_texture_rect(_printed[bi], Rect2(0, 0, length, thick), false)
			continue
		if evening:
			_draw_glow(ci, length, thick)
		ci.draw_rect(Rect2(0, 0, length, thick), Color(0.02, 0.02, 0.03))
		if goal:
			_draw_goal(ci, length, thick)
		else:
			var now: Array = _order[show % _order.size()]
			if into < WIPE and show > 0:
				var was: Array = _order[(show - 1) % _order.size()]
				var cut := length * into / WIPE
				_draw_pair(ci, was, length, thick, frame, cut, length)
				_draw_pair(ci, now, length, thick, frame, 0.0, cut)
				ci.draw_rect(Rect2(cut - 1.0, 0, 2.0, thick), Color(1, 1, 1, 0.8))   # the wipe's edge
			else:
				_draw_pair(ci, now, length, thick, frame, 0.0, length)
		_draw_grid(ci, length, thick)
	ci.draw_set_transform_matrix(base)


## Two panels alternating along the board, only between from and to (board-local x).
func _draw_pair(ci: CanvasItem, pair: Array, length: float, thick: float, frame: int, from: float, to: float) -> void:
	var texs := [_panel(pair[0], frame), _panel(pair[-1], frame)]
	var x := 0.0
	if pair.size() == 1:   # all the way round, scrolling
		x = -fposmod(_time * SCROLL, float(texs[0].get_width()))
	var k := 0
	while x < to:
		var tex: ImageTexture = texs[k % 2]
		var w := float(tex.get_width())
		var a := maxf(x, from)
		var e := minf(x + w, minf(to, length))
		if e > a:
			ci.draw_texture_rect_region(tex, Rect2(a, 0, e - a, thick), Rect2(a - x, 0, e - a, float(H)), Color(BRIGHT, BRIGHT, BRIGHT) if evening else Color.WHITE)
		x += w
		k += 1


## The fine grid between the LEDs: a dark line one screen pixel wide round every LED.
func _draw_grid(ci: CanvasItem, length: float, thick: float) -> void:
	var lines := PackedVector2Array()
	var step := thick / float(H)
	for row in range(1, H):
		lines.append(Vector2(0, row * step))
		lines.append(Vector2(length, row * step))
	for col in range(1, int(length)):
		lines.append(Vector2(col, 0))
		lines.append(Vector2(col, thick))
	ci.draw_multiline(lines, GRID, -1.0)


## GOAL! over the whole board, flashing between the scorers' two colours.
func _draw_goal(ci: CanvasItem, length: float, thick: float) -> void:
	var on := fmod(_time * 4.0, 2.0) < 1.0
	var a: Color = colours[_goal_side][0]
	var b: Color = colours[_goal_side][1]
	if _alike(a, b):
		b = Color.WHITE if a.get_luminance() < 0.5 else Color.BLACK
	var tex := _panel("goal", 0)
	ci.draw_rect(Rect2(0, 0, length, thick), a if on else b)
	var w := float(tex.get_width())
	var x := fposmod(-_time * 40.0, w) - w
	while x < length:
		var s := maxf(x, 0.0)
		var e := minf(x + w, length)
		if e > s:
			ci.draw_texture_rect_region(tex, Rect2(s, 0, e - s, thick), Rect2(s - x, 0, e - s, float(H)), b if on else a)
		x += w


static func _alike(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.3


## A panel's picture for this frame (made the first time it's needed).
func _panel(what, frame: int) -> ImageTexture:
	var key := str(what)
	if what is int and ads[what].anim == "":
		frame = 0
	if key in ["club", "score", "goal"]:
		frame = 0
	if not _panels.has(key):
		_panels[key] = []
		_panels[key].resize(FRAMES)
	var list: Array = _panels[key]
	if list[frame] == null:
		var img: Image
		match key:
			"club":
				img = _make_club()
			"score":
				img = _make_score()
			"goal":
				img = _make_text_strip((String(Adverts.GOAL.get(language, "GOAL!")) + "   ").repeat(3))
			_:
				img = _make_ad(ads[int(what)], frame)
		list[frame] = ImageTexture.create_from_image(img)
	return list[frame]


## An advert: its animation on the left, the name in big letters, its line in small ones.
func _make_ad(ad: Dictionary, frame: int) -> Image:
	var name: String = ad.name
	var line: String = ad.line
	var big := _width(name, FONT5, 2) if name.length() <= 8 and line == "" else _width(name, FONT5, 1)
	var small := _width(line, FONT3, 1)
	var text_w := maxi(big, small)
	var left := 26 if String(ad.anim) != "" else 8   # room for the animation
	var w := left + text_w + 10
	var img := Image.create(w, H, false, Image.FORMAT_RGBA8)
	var top := Color.hex(int(ad.bg[0]) << 8 | 0xff)
	var bottom := Color.hex(int(ad.bg[1]) << 8 | 0xff)
	for y in H:
		img.fill_rect(Rect2i(0, y, w, 1), top.lerp(bottom, float(y) / (H - 1)))
	var ink := Color.hex(int(ad.ink) << 8 | 0xff)
	var ink2 := Color.hex(int(ad.ink2) << 8 | 0xff)
	if String(ad.anim) != "":
		_icon(img, String(ad.anim), Vector2i(6, 0), frame, ink, ink2, top, bottom)
	var tx := left
	if name.length() <= 8 and line == "":
		_text(img, tx, 0, name, FONT5, 2, ink)
	elif name.length() <= 8:
		# Big letters 2x on 5x7 would fill all 14 rows: the name a little smaller, over its line.
		_text(img, tx, 1, name, FONT5, 1, ink, true)
		_text(img, tx, 9, line, FONT3, 1, ink2)
	else:
		_text(img, tx, 1, name, FONT5, 1, ink, true)
		_text(img, tx, 9, line, FONT3, 1, ink2)
	# A thin divider at the panel's end, as between ads on a real board.
	img.fill_rect(Rect2i(w - 2, 2, 1, H - 4), bottom.lightened(0.25))
	return img


func _make_club() -> Image:
	var a: Color = colours[0][0]
	var b: Color = colours[0][1]
	if _alike(a, b):
		b = Color.WHITE if a.get_luminance() < 0.5 else Color.BLACK
	var text := String(Adverts.WELCOME.get(language, "WELCOME TO")) + " " + home_name
	var w := _width(text, FONT5, 1) + 24
	var img := Image.create(w, H, false, Image.FORMAT_RGBA8)
	img.fill(a.darkened(0.15))
	img.fill_rect(Rect2i(0, 0, w, 2), b)
	img.fill_rect(Rect2i(0, H - 2, w, 2), b)
	_text(img, 12, 4, text, FONT5, 1, b, true)
	return img


func _make_score() -> Image:
	var text := "%s %d - %d %s" % [home_name, _score[0], _score[1], away_name]
	var w := _width(text, FONT5, 1) + 24
	var img := Image.create(w, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.03, 0.05))
	_text(img, 12, 4, text, FONT5, 1, Color(1.0, 0.82, 0.25), true)
	return img


## White big letters on clear (the colour is given when drawn).
func _make_text_strip(text: String) -> Image:
	var img := Image.create(_width(text, FONT5, 2), H, false, Image.FORMAT_RGBA8)
	_text(img, 0, 0, text, FONT5, 2, Color.WHITE)
	return img


## A little animation, 16x14 at at: one of ADS' anim names; frame 0-7.
func _icon(img: Image, kind: String, at: Vector2i, f: int, ink: Color, ink2: Color, top: Color, bottom: Color) -> void:
	var put := func(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < 16 and y < H:
			img.set_pixel(at.x + x, at.y + y, c)
	var box := func(x: int, y: int, w: int, h: int, c: Color) -> void:
		for yy in h:
			for xx in w:
				put.call(x + xx, y + yy, c)
	match kind:
		"sun":
			var sun := Color(1.0, 0.85, 0.2)
			box.call(5, 2, 6, 6, sun)
			box.call(6, 1, 4, 8, sun)
			box.call(4, 3, 8, 4, sun)
			for i in 8:   # rays turning
				var ang := (i + f * 0.5) * TAU / 8.0
				put.call(8 + roundi(cos(ang) * 6.0), 5 + roundi(sin(ang) * 5.0), sun if i % 2 == f % 2 else sun.lightened(0.4))
			for x in 16:   # waves rolling under it
				var y := 11 + roundi(sin((x + f * 2) * 0.8) * 1.0)
				put.call(x, y, Color(0.05, 0.35, 0.75))
				box.call(x, y + 1, 1, H - y - 1, Color(0.1, 0.45, 0.85))
		"pizza":
			var crust := Color(0.85, 0.55, 0.2)
			var cheese := Color(1.0, 0.85, 0.35)
			for y in range(3, 13):
				var half := (y - 3) / 2
				box.call(8 - half, y, half * 2 + 1, 1, cheese)
			box.call(3, 12, 11, 2, crust)
			for p in [Vector2i(7, 6), Vector2i(9, 9), Vector2i(6, 10), Vector2i(10, 11)]:
				box.call(p.x, p.y, 2, 1, Color(0.8, 0.1, 0.1))
			for k in 3:   # steam rising
				var y := 3 - ((f + k * 3) % 8) / 2
				put.call(6 + k * 2 + (f + k) % 2, y, Color(1, 1, 1, 0.7))
		"stripe":
			for i in 3:   # a flash of speed stripes sweeping across
				var x := (f * 3 + i * 4) % 20 - 4
				for y in range(2, 12):
					put.call(x + (12 - y) / 3, y, ink2 if i == 1 else ink)
		"bubbles":
			box.call(5, 2, 6, 11, Color(0.15, 0.05, 0.03))   # a bottle
			box.call(6, 0, 4, 2, Color(0.15, 0.05, 0.03))
			box.call(5, 6, 6, 3, Color.WHITE)
			for k in 5:
				var y := 12 - ((f * 2 + k * 5) % 13)
				put.call(1 + (k * 7) % 14 if k % 2 == 0 else 13 - (k * 3) % 3, y, Color(1, 1, 1, 0.85))
		"stars":
			for k in 7:
				var p := Vector2i((k * 5 + 2) % 15, (k * 7 + 1) % 13)
				var tw := (f + k) % 4
				put.call(p.x, p.y, Color(1, 1, 0.8) if tw < 2 else Color(0.5, 0.5, 0.7))
				if tw == 0:
					put.call(p.x - 1, p.y, Color(1, 1, 0.8, 0.6))
					put.call(p.x + 1, p.y, Color(1, 1, 0.8, 0.6))
					put.call(p.x, p.y - 1, Color(1, 1, 0.8, 0.6))
					put.call(p.x, p.y + 1, Color(1, 1, 0.8, 0.6))
		"eq":
			for k in 5:
				var hgt := 3 + int(abs(sin((f + 1) * 0.9 + k * 1.7)) * 9.0)
				box.call(1 + k * 3, H - 1 - hgt, 2, hgt, ink if k % 2 == 0 else ink2)
		"hero":
			box.call(0, 12, 16, 2, Color(0.55, 0.3, 0.1))       # the ground
			var step := f % 2
			var x := 4 + (f % 4)
			box.call(x, 3, 4, 3, Color(1.0, 0.8, 0.6))         # head
			box.call(x, 2, 4, 1, Color(0.8, 0.1, 0.1))         # cap
			box.call(x, 6, 4, 4, Color(0.2, 0.4, 1.0))         # body
			box.call(x + step, 10, 1, 2, Color(0.3, 0.2, 0.1))
			box.call(x + 3 - step, 10, 1, 2, Color(0.3, 0.2, 0.1))
			box.call(12, 4 - (f % 2), 2, 2, ink2)              # a coin bobbing
		"book":
			box.call(2, 3, 12, 9, Color(0.55, 0.15, 0.1))
			box.call(3, 4, 5, 7, Color(1, 0.97, 0.88))
			box.call(8, 4, 5, 7, Color(1, 0.97, 0.88))
			box.call(7, 3, 2, 9, Color(0.4, 0.1, 0.05))
			var turn := f % 4                                  # a page turning over
			box.call(8 + turn, 4, maxi(5 - turn * 2, 1), 7, Color(0.92, 0.88, 0.78))
			for y in [6, 8]:
				box.call(4, y, 3, 1, Color(0.6, 0.55, 0.5))
		"shine":
			box.call(1, 3, 14, 8, ink)                         # a sharp black label
			box.call(2, 4, 12, 6, Color.WHITE)
			box.call(4, 6, 8, 2, ink2)
			var x := (f * 3) % 22 - 4                          # a glint passing over it
			for y in range(3, 11):
				put.call(x + (y - 3) / 2, y, Color(1, 1, 1, 0.9))
		"pint":
			var glass := Color(0.85, 0.9, 0.95, 0.5)
			box.call(4, 1, 8, 12, glass)
			var full := mini(2 + f * 2, 11)                    # filling up
			box.call(5, 13 - full, 6, full, Color(0.95, 0.65, 0.1))
			box.call(5, 13 - full - 2, 6, 2, Color(1, 1, 0.95))
			box.call(12, 4, 2, 5, glass)
		"signal":
			box.call(6, 4, 5, 9, Color(0.1, 0.1, 0.12))        # a phone
			box.call(7, 5, 3, 6, Color(0.6, 0.9, 1.0))
			for k in 3:
				if f % 4 > k:
					for y in range(4 - k * 1, 6 + k * 1):
						put.call(12 + k * 1 + 1, y - 2, Color.WHITE)
						put.call(4 - k * 1 - 1, y - 2, Color.WHITE)
		"plane":
			var x := (f * 2 + 2) % 16 - 2                      # flying through, its trail behind
			box.call(0, 7, maxi(x, 0), 1, Color(1, 1, 1, 0.5))
			box.call(x, 6, 8, 2, Color.WHITE)
			box.call(x, 3, 2, 3, ink2)
			box.call(x + 3, 8, 2, 3, Color(0.85, 0.9, 0.95))
			box.call(x + 3, 4, 2, 2, Color(0.85, 0.9, 0.95))
			put.call(x + 7, 6, Color(0.2, 0.4, 0.7))
		"car":
			var y := 5 - int(f % 4 == 0)                       # bumping along
			box.call(4, y, 7, 3, Color(0.8, 0.95, 1.0))
			box.call(7, y, 1, 3, ink2)
			box.call(1, y + 3, 14, 4, ink2)
			for wheel in [3, 10]:
				box.call(wheel, 11, 3, 3, Color(0.08, 0.08, 0.1))
				put.call(wheel + (1 if f % 2 == 0 else 2), 12, Color.WHITE)
			for k in 3:
				put.call((15 - f * 2 + k * 6) % 16, 13, Color(1, 1, 1, 0.6))
		"coffee":
			box.call(3, 6, 9, 7, Color(0.97, 0.95, 0.9))
			box.call(12, 7, 2, 1, Color(0.97, 0.95, 0.9))
			box.call(13, 8, 1, 2, Color(0.97, 0.95, 0.9))
			box.call(12, 10, 2, 1, Color(0.97, 0.95, 0.9))
			box.call(4, 6, 7, 1, Color(0.3, 0.15, 0.05))
			for k in 3:
				for y in 4:
					put.call(5 + k * 2 + (y + f / 2 + k) % 2, 1 + y, Color(1, 1, 1, 0.75 if (y + f) % 4 != 0 else 0.2))
		"fish":
			var x := 1 + absi(f - 4)                           # to and fro
			box.call(x + 3, 4, 6, 6, ink)
			box.call(x + 2, 5, 8, 4, ink)
			box.call(x, 3, 2, 3, ink)
			box.call(x, 8, 2, 3, ink)
			box.call(x + 1, 5, 2, 4, ink)
			put.call(x + 8, 6, Color(0.05, 0.05, 0.1))
			put.call(14, 8 - f, Color(1, 1, 1, 0.9))
			put.call(13, 12 - f, Color(1, 1, 1, 0.7))
		"drop":
			for k in 3:
				var y := (f * 2 + k * 5) % 16 - 3
				var x := 2 + k * 5
				put.call(x + 1, y, Color.WHITE)
				box.call(x, y + 1, 3, 2, Color(0.75, 0.93, 1.0))
				put.call(x + 1, y + 3, Color(0.3, 0.6, 0.95))
		"ball":
			var y := 1 + roundi(absf(f - 4.0) * -1.25 + 5.0)   # bouncing
			box.call(5, y + 1, 7, 5, Color.WHITE)
			box.call(6, y, 5, 7, Color.WHITE)
			box.call(8 - f % 2, y + 2, 2, 3, Color(0.08, 0.08, 0.1))
			put.call(5 + f % 3, y + 5, Color(0.08, 0.08, 0.1))
			put.call(11 - f % 3, y + 1, Color(0.08, 0.08, 0.1))
			box.call(0, 13, 16, 1, Color(0.2, 0.55, 0.15))
		"bolt":
			var c := ink if f % 2 == 0 else ink2
			var pts := [Vector2i(9, 1), Vector2i(8, 2), Vector2i(7, 3), Vector2i(6, 4), Vector2i(5, 5), Vector2i(6, 6),
				Vector2i(7, 6), Vector2i(8, 6), Vector2i(7, 7), Vector2i(6, 8), Vector2i(5, 9), Vector2i(4, 10), Vector2i(3, 11)]
			for p in pts:
				box.call(p.x, p.y, 3, 1, c)


## Text into the picture at (x, y): font FONT5 (5x7) or FONT3 (3x5), each dot scale x scale.
## bold: each dot doubled to the right.
func _text(img: Image, x: int, y: int, text: String, font: Dictionary, scale: int, c: Color, bold := false) -> void:
	var gw: int = 5 if font == FONT5 else 3
	for ch in text:
		var rows: Array = font.get(ch, font[" "])
		for ry in rows.size():
			var row: String = rows[ry]
			for rx in gw:
				if row[rx] == "#":
					var px := x + rx * scale
					var py := y + ry * scale
					if px >= 0 and py >= 0 and px + scale <= img.get_width() and py + scale <= img.get_height():
						img.fill_rect(Rect2i(px, py, scale + (1 if bold else 0), scale), c)
		x += ((gw if ch != "'" else 2) + 1) * scale + (1 if bold else 0)


func _width(text: String, font: Dictionary, scale: int) -> int:
	var gw: int = 5 if font == FONT5 else 3
	return text.length() * ((gw + 1) * scale + (1 if font == FONT5 and scale == 1 else 0)) - text.count("'") * (gw - 2) * scale


## Upper-case text the fonts have; anything else as a space.
static func clean(s: String) -> String:
	var out := ""
	for ch in s.to_upper():
		out += ch if FONT5.has(ch) else " "
	return out


const FONT5 := {
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
	"'": [".#...", ".#...", "#....", ".....", ".....", ".....", "....."],
	"-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
	"!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
	".": [".....", ".....", ".....", ".....", ".....", ".....", "..#.."],

	"&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
}

const FONT3 := {
	" ": ["...", "...", "...", "...", "..."], "A": [".#.", "#.#", "###", "#.#", "#.#"],
	"B": ["##.", "#.#", "##.", "#.#", "##."], "C": [".##", "#..", "#..", "#..", ".##"],
	"D": ["##.", "#.#", "#.#", "#.#", "##."], "E": ["###", "#..", "##.", "#..", "###"],
	"F": ["###", "#..", "##.", "#..", "#.."], "G": [".##", "#..", "#.#", "#.#", ".##"],
	"H": ["#.#", "#.#", "###", "#.#", "#.#"], "I": ["###", ".#.", ".#.", ".#.", "###"],
	"J": ["..#", "..#", "..#", "#.#", ".#."], "K": ["#.#", "#.#", "##.", "#.#", "#.#"],
	"L": ["#..", "#..", "#..", "#..", "###"], "M": ["#.#", "###", "###", "#.#", "#.#"],
	"N": ["##.", "#.#", "#.#", "#.#", "#.#"], "O": [".#.", "#.#", "#.#", "#.#", ".#."],
	"P": ["##.", "#.#", "##.", "#..", "#.."], "Q": [".#.", "#.#", "#.#", "##.", ".##"],
	"R": ["##.", "#.#", "##.", "#.#", "#.#"], "S": [".##", "#..", ".#.", "..#", "##."],
	"T": ["###", ".#.", ".#.", ".#.", ".#."], "U": ["#.#", "#.#", "#.#", "#.#", "###"],
	"V": ["#.#", "#.#", "#.#", "#.#", ".#."], "W": ["#.#", "#.#", "###", "###", "#.#"],
	"X": ["#.#", "#.#", ".#.", "#.#", "#.#"], "Y": ["#.#", "#.#", ".#.", ".#.", ".#."],
	"Z": ["###", "..#", ".#.", "#..", "###"], "0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["##.", "..#", ".#.", "#..", "###"],
	"3": ["##.", "..#", ".#.", "..#", "##."], "4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "##.", "..#", "##."], "6": [".##", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "##."], "-": ["...", "...", "###", "...", "..."],
	"!": [".#.", ".#.", ".#.", "...", ".#."], "'": [".#.", "#..", "...", "...", "..."], ".": ["...", "...", "...", "...", ".#."],
 "&": [".#.", "#.#", ".#.", "#.#", ".##"],
}
