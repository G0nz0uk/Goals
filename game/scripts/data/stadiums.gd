class_name Stadiums
extends RefCounted
## v2 (owner, 7 Dec): the crowd at a match, for the match report. Facts about today's grounds,
## not original game data; all figures v2's, from lists the owner found:
##  - CLUBS: English clubs' ground capacities (a football attendance site's 2026/27 snapshot,
##    checked 2026-09-27), by club name.
##  - NAMES: Spanish, German, French and Italian grounds, listed by town; here by a word a
##    club's name contains (the town, or the club for the towns whose club isn't named after it:
##    Espanyol, Osasuna, Bayern, Schalke, Lille, Sochaux, Juventus ...); Portuguese and Dutch
##    grounds by club (Benfica, Sporting, Ajax, PSV ...), and Swedish, Mexican, Brazilian and
##    Argentine ones by club (the owner's lists by town and ground, matched to clubs by v2: unverified
##    where a town has several). A few the lists left
##    out are v2 additions from memory, unverified: Atlético, Napoli, Fiorentina, Bologna, Lecce,
##    Metz, Strasbourg, Monaco, Kiel, Betis.
## Anyone else: a capacity estimated from the home side's overall rating (unverified).
## The crowd: capacity times how full the ground is (by its size, crowd(); v2 figures, unverified;
## the same for the same two teams), rounded to tens.

const CLUBS := {
	"Manchester Red": 74158,
	"North London White": 62850,
	"East London Claret": 62500,
	"Merseyside Red": 61276,
	"Manchester Blue": 61038,
	"North London Red": 60704,
	"Merseyside Blue": 52769,
	"Tyneside": 52729,
	"Wearside": 48095,
	"West London Blue": 40044,
	"Sheffield Blue": 39732,
	"Yorkshire White": 37633,
	"Birmingham Claret": 36887,
	"Teesside": 34742,
	"Derbyshire White": 33597,
	"South Wales Blue": 33280,
	"Coventry Sky": 32609,
	"Hampshire Red": 32384,
	"Leicestershire Blue": 32259,
	"Sussex Blue": 32176,
	"Sheffield Red": 32050,
	"Black Country Gold": 31750,
	"Lancashire Halves": 31367,
	"Nottingham Red": 31212,
	"Buckingham White": 30500,
	"Suffolk Blue": 30294,
	"Staffordshire Red": 30089,
	"Birmingham Blue": 29409,
	"Lancashire White": 28723,
	"West London White": 28107,
	"Norfolk Yellow": 27359,
	"South London Red": 27111,
	"Black Country Blue": 26850,
	"Bristol Red": 26462,
	"South London Eagles": 25194,
	"Lancashire Blue": 25138,
	"Humber Tigers": 24983,
	"Yorkshire Claret": 24840,
	"Berkshire Hoops": 24161,
	"Yorkshire Blue": 24121,
	"Lancashire Lambs": 23408,
	"South Yorks Red": 23287,
	"Hertford Yellow": 22200,
	"Lancashire Claret": 21990,
	"South Wales White": 21088,
	"Hampshire Blue": 20867,
	"South London Lions": 20146,
	"Nottingham Stripes": 19841,
	"West London Hoops": 18439,
	"Marlinge United": 17949,
	"Devon Green": 17900,
	"West London Bees": 17250,
	"Staffordshire White": 16800,
	"Merseyside White": 16789,
	"Lancashire Orange": 16500,
	"Wiltshire Red": 15728,
	"South Yorks Hoops": 15231,
	"Pennine Blue": 13513,
	"Cambridge Blue": 13512,
	"Bristol Blue": 12500,
	"Bara": 12500,
	"Oxford Yellow": 12500,
	"Bouthord United": 12392,
	"Dorset Red": 12357,
	"Bedfordshire Orange": 12056,
	"South Yorks Millers": 12021,
	"Kent Blue": 11582,
	"Lincolnshire Imps": 11400,
	"Black Country Red": 11300,
	"Cheshire Blue": 10852,
	"North Wales Red": 10771,
	"Derbyshire Blue": 10504,
	"Buckingham Blue": 10446,
	"FC Hamilan Town": 10401,
	"Pennine Dale": 10249,
	"Cheshire Red": 10153,
	"Essex Blue": 10105,
	"Nottingham Amber": 10022,
	"Shropshire Blue": 9875,
	"Yeonik Town": 9565,
	"East London Red": 9271,
	"South London Blue": 9215,
	"Scarthorne United": 9088,
	"Humber Mariners": 9052,
	"York Minster": 8500,
	"Devon Red": 8219,
	"Northants Claret": 8203,
	"Cambridge Amber": 7937,
	"Hartlecion United": 7858,
	"South Wales Amber": 7850,
	"Hertford Red": 7318,
	"Alversham Town": 7100,
	"Gloucester Red": 7066,
	"Staffordshire Gold": 6912,
	"North London Amber": 6500,
	"Moricasse": 6476,
	"Kiddermington Marrians": 6444,
	"Porquee United": 6200,
	"Kent White": 6100,
	"Berenham and Hambridge": 6078,
	"Boughtort": 6008,
	"Sussex Red": 5996,
	"Lancashire Red": 5450,
	"Creston": 5400,
	"Marthesfield": 5350,
	"Lancashire Coast": 5327,
	"Beradord": 5250,
	"Monest Green Rovers": 5147,
	"Manchester Lions": 5108,
	"Caston United": 5061,
}

const NAMES := {
	"Madrid": 78000,
	"Seville Red": 43000,
	"Catalonia Blue": 62652,
	"Bilbao": 53000,
	"Valencia White": 49430,
	"Catalonia White": 40000,
	"Alicante Green": 33000,
	"Coruña": 32000,
	"Las Pallan": 32000,
	"Murcia": 31000,
	"Gijón": 30000,
	"Costa Blue": 30000,
	"Oviedo": 30000,
	"Alicante": 29000,
	"Valladolid": 27000,
	"Millanca": 26000,
	"Castellon Yellow": 23000,
	"Pamplona Red": 23000,
	"Santander": 22000,
	"Tonerese": 22000,
	"Branova": 21000,
	"Pordina": 20000,
	"Cadon": 20000,
	"Zaragoza": 20000,
	"Vitoria Blue": 19000,
	"Asporia": 18000,
	"Allanese": 17000,
	"Logroño": 16000,
	"FC Casterena": 15000,
	"Basteston": 15000,
	"Madrid Sash": 14000,
	"Porona": 14000,
	"Badajoz": 14000,
	"Maranes": 14000,
	"Fion": 13000,
	"Ferrol": 12000,
	"Burgen": 12000,
	"Pontevedra": 12000,
	"Jaén": 12000,
	"Maradeld": 11000,
	"Ruhr Yellow": 81000,
	"Munich Red": 75000,
	"Berlin Blue": 74000,
	"Ruhr Blue": 62000,
	"Swabia White": 60058,
	"Main Black": 59000,
	"Hamburg Blue": 57000,
	"Lower Rhine White": 54000,
	"Düsseldorf": 54000,
	"Franconia Red": 50000,
	"Palatinate Red": 49000,
	"Lower Saxony Red": 49000,
	"Cologne Goats": 49000,
	"Saxony Bulls": 47000,
	"Weser Green": 42000,
	"Karlsruhe": 34000,
	"Black Forest Red": 34000,
	"Main Red": 34000,
	"Dresden": 32000,
	"Aachen": 32000,
	"Duisburg": 31000,
	"Magdeburg": 30000,
	"Rhine Black": 30000,
	"Neckar Blue": 30000,
	"Lower Saxony Green": 30000,
	"Bavaria Green": 30000,
	"Pauli": 29000,
	"Rostock": 29000,
	"Ruhr City Blue": 27000,
	"Bielefeld": 26000,
	"Mannheim": 25000,
	"Braunschweig": 24000,
	"Cottbus": 22000,
	"Berlin Red": 22000,
	"Offenbach": 20000,
	"Essen": 20000,
	"Darmstadt": 17000,
	"Ulm": 17000,
	"Ostarrick": 16000,
	"Aue": 16000,
	"Jena": 15000,
	"Ingolstadt": 15000,
	"Wiesbaden": 15000,
	"Sandhausen": 15000,
	"Westphalia Blue": 15000,
	"Regensburg": 15000,
	"Halle": 15000,
	"Fürth": 15000,
	"Heidenheim": 15000,
	"Unterhaching": 15000,
	"Kiel": 15000,
	"Provence White": 67000,
	"Rhone White": 59000,
	"Flanders Red": 50000,
	"Paris Navy": 47000,
	"Bacheaux": 42000,
	"Loire Green": 41000,
	"Artois Gold": 38000,
	"Riviera Black": 36000,
	"Loire Yellow": 35000,
	"Garonne Violet": 33000,
	"Porthellier HSC": 32000,
	"Brittany Red": 29000,
	"Normandy Sky": 25181,
	"Vilanciannes FC": 25000,
	"Sarthe Red": 25000,
	"Sedan": 24000,
	"Reims": 21000,
	"Sochead": 20000,
	"Champagne Blue": 20000,
	"Grenoble": 20000,
	"Nancy": 20000,
	"Caen": 20000,
	"Guingamp": 19000,
	"Anjou Black": 19000,
	"Burgundy White": 18000,
	"Barria": 16000,
	"Brittany Orange": 16000,
	"Brittany White": 15000,
	"Dijon": 15000,
	"Amiens": 12000,
	"Lorraine Maroon": 28000,
	"Alsace Blue": 26000,
	"Riviera Red": 18000,
	"Alancia": 10000,
	"Milano Red": 80000,
	"Milano Blue": 80000,
	"Rome Red": 70000,
	"Rome Sky": 70000,
	"Mara": 58000,
	"Turin White": 41000,
	"Verona": 39000,
	"Sabersitano": 37000,
	"Sicily Pink": 36000,
	"Liguria Red": 33000,
	"Liguria Blue": 33000,
	"Emilia Yellow": 27000,
	"Turin Maroon": 27000,
	"Restona": 27000,
	"Avillana": 26000,
	"Friuli White": 25000,
	"Tuscany Blue": 25000,
	"Beresente": 25000,
	"Bergamo Blue": 24000,
	"Briellina": 24000,
	"Berena": 23000,
	"Hamaria": 23000,
	"Emilia Green": 21000,
	"Porena": 21000,
	"Pianesta": 21000,
	"Pestona": 20000,
	"Ternana": 17000,
	"Novano": 17000,
	"Ciociaria Yellow": 16000,
	"Aspoli": 16000,
	"Bromona": 16000,
	"SPAL": 16000,
	"Sardinia Red": 16000,
	"Brianza Red": 16000,
	"Bradonese": 15000,
	"Juverno": 14000,
	"Maranzano": 14000,
	"Sporia": 11000,
	"Lagoon Orange": 11000,
	"Naples Blue": 54000,
	"Florence Violet": 43000,
	"Emilia Red": 36000,
	"Salento Yellow": 31000,
	"Atlético": 70000,
	"Lisbon Red": 64000,
	"Lisbon Green": 52000,
	"Northern Dragons": 50000,
	"Beira-Mar": 32000,
	"Juvense": 30000,
	"Vilania": 30000,
	"Minho Red": 30000,
	"Bouvilla": 28000,
	"Gil Vilanse": 12000,
	"Tirsense": 10000,
	"Marativa": 10000,
	"Amsterdam Red": 55000,
	"Rotterdam Red": 51000,
	"Brabant Stripes": 35000,
	"Tukker Red": 30000,
	"Frisia Blue": 27000,
	"Monesse Arthes": 25000,
	"Dom City Red": 23000,
	"North Dutch Green": 22000,
	"NAC": 20000,
	"AZ": 19000,
	"Roda": 19000,
	"Hambuis": 15000,
	"Den Haag": 15000,
	"Milles II": 14000,
	"Zwolle": 14000,
	"Caraches Almese": 12000,
	"Fortuna Viktord": 12000,
	"NEC Villegen": 12000,
	"De Graiftcham": 12000,
	"Sparta": 11000,
	"Go Esead Eagles": 10000,
	"MVV": 10000,
	"Sporting Gaton": 30000,
	"Seville Green": 60000,
	"Ais": 54000,
	"IFK Gateverg": 18000,
	"Djurgarden": 30000,
	"Hamberry": 30000,
	"Malla": 22000,
	"Norrkoping": 17000,
	"Almsburg": 16000,
	"Helsingborg": 16000,
	"Orebro": 12000,
	"Balmer": 12000,
	"Oster": 12000,
	"Landskrona": 10000,
	"Club America": 87000,
	"Paras": 69000,
	"UNAM": 69000,
	"Alles": 55000,
	"Montersia": 53000,
	"Quella": 51000,
	"Queretaro": 33000,
	"Santos Laguna": 30000,
	"Tonica": 30000,
	"Parrica": 25000,
	"Necaxa": 23000,
	"Flavense": 78000,
	"Clymonense": 78000,
	"Sao Hauli": 66000,
	"Fortivena": 63000,
	"Beada": 63000,
	"Bruzeina": 61000,
	"Grezia": 60000,
	"Anternaciones": 50000,
	"Boria": 48000,
	"Poristrians": 48000,
	"Atletico Monaira": 47000,
	"Botafogo": 46000,
	"Villeiras": 43000,
	"Athletico Maranianse": 42000,
	"Basto da Sara": 21000,
	"Chapecoense": 20000,
	"Criciuma": 19000,
	"Ponte Preta": 19000,
	"Guarani": 29000,
	"Figueirense": 19000,
	"Avai": 17000,
	"Santos": 16000,
	"Mirassol": 15000,
	"Juventude": 22000,
	"Cuiaba": 44000,
	"Remo": 53000,
	"Paysandu": 53000,
	"Nautico": 46000,
	"Juver Llane": 84000,
	"Mona Juniors": 58000,
	"Hamberes": 57000,
	"Haming Club": 55000,
	"Valen Bersfiell": 49000,
	"Hamaran": 48000,
	"Sanes": 47000,
	"San Porense": 47000,
	"Neseld's Old Boys": 42000,
	"Moton": 40000,
	"Bastrano": 38000,
	"Aldosivi": 35000,
	"Atletico Lucaran": 35000,
	"Esterianter": 32000,
	"Gillania": 30000,
	"Quilmes": 30000,
	"Central Cordoba": 30000,
	"Platense": 28000,
	"Temperley": 26000,
	"Tigre": 26000,
	"Instituto": 26000,
	"Patronato": 23000,
	"Godoy Cruz": 21000,
	"Defensa y Justicia": 20000,
	"Atlanta": 18000,
	"Olimpo": 18000,
	"Sarandi": 16000,
	"Estudiantes de Caseros": 16000,
	"Almirante Brown": 16000
}


## Lower case, plain letters ("Atlético" as "atletico"), "&" as "and", no "fc"/"afc" or dots.
static func _plain(s: String) -> String:
	return letters(AlteredClubs.of(s))


## The same without asking whether it is a real club's name.
static func letters(s: String) -> String:
	var n := s.to_lower().replace("&", "and").replace(".", "").strip_edges()
	var from := "áàâäãéèêëíìîïóòôöõúùûüñç"
	var to := "aaaaaeeeeiiiiooooouuuunc"
	for i in from.length():
		n = n.replace(from[i], to[i])
	for cut in ["afc ", "fc "]:
		if n.begins_with(cut):
			n = n.substr(cut.length())
	for cut in [" afc", " fc"]:
		if n.ends_with(cut):
			n = n.substr(0, n.length() - cut.length())
	return n


static var _clubs := {}


## Every club's own ground (24 Dec 2026, the owner: "stadiums need checking everywhere look at this tiny club in spain, it has 70000
## capcity"): data/grounds.json, by the whole name in the squad files, this file's lists after it. Only a whole name counts: a word of a
## bigger club's name used to do, so every "Atletico" had Atletico Madrid's 70,000. guess: no figure found, so by the others in its league.
const GROUNDS := "res://data/grounds.json"
const RESERVES := [" ii", " b", " u21", " u23", " ng", " fukury"]
const RESERVE_SEATS := 4000
const NO_FIGURE := 25000          # the most a club nobody has a figure for can have
static var _guesses := {}


static func _read_grounds() -> void:
	if not _clubs.is_empty():
		return
	for k in NAMES:
		_clubs[_plain(k)] = NAMES[k]
	var d = JSON.parse_string(FileAccess.get_file_as_string(GROUNDS))
	if d is Dictionary:
		for k in d.get("seats", {}):
			_clubs[k] = int(d.seats[k])
		_guesses = d.get("guess", {})
	for k in CLUBS:
		_clubs[_plain(k)] = CLUBS[k]


## A club's ground capacity, or 0 if no list has it.
static func capacity(team_name: String) -> int:
	_read_grounds()
	var n := _plain(team_name)
	if RESERVES.any(func(r): return n.ends_with(r)):
		return RESERVE_SEATS
	return int(_clubs.get(n, 0))


## The same for a club known to be small enough for the village ground: 0 (Stadiums.is_village).
const PROPER := 4000
static func proper(team_name: String) -> int:
	var seats := capacity(team_name)
	return seats if seats >= PROPER else 0


## The guess for a club without a figure (0: none).
static func guess(team_name: String) -> int:
	_read_grounds()
	return int(_guesses.get(_plain(team_name), 0))


## The crowd for a match at `home`'s ground against `away`.
static func attendance(home: TeamFile.Team, away: TeamFile.Team) -> int:
	return int(crowd(home, away).attendance)


static var bonus := {}     # a 2026/27 career's own ground: club name -> [seats at the start, seats built] (C26Stadium)


## What stands where at a ground (the match's, v2_stands.gd, and its picture's, StadiumPicture): W the side with
## the tunnel, E the other, N the top goal in the upright view.
enum Part { W, E, N, S, NW, NE, SE, SW }
const CORNERS := [Part.NW, Part.NE, Part.SE, Part.SW]
## Clubs that always have all four corners, curved (owner, 23 Dec: "Liverpool should be the big stadiums with the
## curved corner"); the others' go by their names.
const CURVED := ["MERSEYSIDE RED"]
## And clubs whose corners, where filled in, go straight across, as Newcastle's do by its name (owner, 23 Dec).
const STRAIGHT := ["TYNESIDE", "WEARSIDE", "WEST LONDON BLUE", "YORKSHIRE WHITE", "BIRMINGHAM CLARET"]


## v2 (owner, 19 Dec: "some stadiums can also not have corners as this is an upgrade remember in the careers. All
## the big clubs and leagues will mostly have them though"): the corners a ground of this many seats has, by the
## club's name, so always the same ones: how many grounds in 100 have all four (v2's figures), and about a
## third of the others two, at one end.
static func corners(club: String, seats: int) -> Array:
	if club.to_upper() in CURVED:
		return CORNERS.duplicate()
	var luck := absi(hash(club.to_upper() + " corners")) % 100
	var all := 92 if seats >= 35000 else (85 if seats >= 20000 else (55 if seats >= 12000 else (20 if seats >= 6000 else 0)))
	if luck < all:
		return CORNERS.duplicate()
	if seats >= 6000 and luck < all + (100 - all) / 3:
		return [Part.NW, Part.NE] if luck % 2 == 0 else [Part.SE, Part.SW]
	return []


## {corners: the parts filled in, fresh: those the career's player built, work: those being built now}. seats: the
## ground as it was; jobs and job: C26Stadium's. A corner job fills the first one open (all filled: builds one up).
## A side by itself (C26Stadium.SIDES).
const SIDE_JOBS := {"side_w": Part.W, "side_e": Part.E, "side_n": Part.N, "side_s": Part.S}
const LEVELS := 35000      # seats: two levels and up (v2_ground.gd choose())
const HEATED := 40000      # and a pitch heated from below


## Both long sides are new: no rust or old brick (C26Stadium).
static func rebuilt(jobs: Array) -> bool:
	return "rebuild" in jobs or ("side_w" in jobs and "side_e" in jobs)


## Snow doesn't settle on this pitch (owner, 23 Dec: "top grounds won't have snow on the pitch as they have under soil heating, but you can
## still see snow coming down"): the top divisions LED boards go with, grounds of HEATED seats, and a career's own that has bought it.
static func heated(team: TeamFile.Team, top: bool) -> bool:
	return top or OriginalAssets.intl_match >= 0 or (team != null and seats_of(team) >= HEATED)


static func parts(club: String, seats: int, jobs := [], job := "") -> Dictionary:
	var out := {"corners": {}, "fresh": {}, "work": {}}
	for p in corners(club, seats):
		out.corners[p] = true
	var todo := jobs.duplicate()
	if job != "":
		todo.append(job)
	var ends := 0
	var full := 0
	for i in todo.size():
		var now := []
		match String(todo[i]):
			"corner":
				var open := CORNERS.filter(func(p): return not out.corners.has(p) and not out.work.has(p))
				if open.is_empty():
					now = [CORNERS[full % 4]]
					full += 1
				else:
					now = [open[0]]
			"stand":
				now = [[Part.N, Part.S][ends % 2]]
				ends += 1
			"rebuild": now = [Part.W, Part.E]
			_:
				if SIDE_JOBS.has(String(todo[i])):
					now = [SIDE_JOBS[String(todo[i])]]
		for p in now:
			if job != "" and i == todo.size() - 1:
				out.work[p] = true
			else:
				out.fresh[p] = true
				if p in CORNERS:
					out.corners[p] = true
	return out


## LED boards whatever the ground's size (owner, 23 Dec: "the top leagues should have led advertising due to tv rights"): the top divisions
## of C26Jobs.MAJOR's five countries, by their team lists outside a career, by the club's division this season in one.
const TELEVISED := ["c26_first_division.tms", "c26_w_spain_1.tms", "c26_w_germany_1.tms", "c26_w_italy_1.tms", "c26_w_france_1.tms"]
static func televised(c: C26Career, id: String) -> bool:
	for d in c.season.s.divisions:
		if d.teams.has(id):
			return c.country() in C26Jobs.MAJOR and C26Market._tier_of(c, id) == 1
	return c.season.s.get("abroad", []).any(func(l): return String(l.country) in C26Jobs.MAJOR and l.teams.has(id))


## v2 (owner, 19 Dec: "in fa cup games in the early rounds you can get drawn against teams in the national league
## or much much lower ... the really low ones you need to make a very small stadium for them"): a 2026/27
## career's clubs below its divisions: the name of the match team -> the whole name (C26Career.non_league). Those whose ground
## (and the non-league lists' teams, TeamFile.Team.small_club) isn't in the lists (they have those of about 5,000 and up), or rated under 50, have a village ground.
static var non_league := {}
static var grown := {}        # a career's clubs up from non-league: the name of the match team -> seats (C26Pyramid.grounds)
static func is_village(team: TeamFile.Team) -> bool:
	return team != null and (team.small_club != "" or non_league.has(team.name.to_upper())) and (listed_seats(team) < PROPER or PlayerRating.team_overall(team) < 50)


## Half of them green (the owner, 19 Dec: "not every non league club pitch should be muddy, many should have green pitches").
const VILLAGE_PITCHES := ["grass", "grass", "grass", "grass", "grass", "grass", "grass", "grass", "grass", "grass",
	"busy", "busy", "busy", "dry", "dry", "dry", "bare", "bare", "muddy", "muddy"]


## About one in three is at the edge of a wood (the owner, 28 Dec: "make some of the very small grounds with trees have grounds with
## many more trees ... like the ground is on the side of a forest"): which of v2_forest.gd's WOODS, "" none.
const WOODS := ["broad", "mixed", "pines", "autumn"]
static func wood(club: String) -> String:
	var h := absi(hash(club.to_upper() + " wood"))
	return WOODS[(h >> 6) % WOODS.size()] if h % 3 == 0 else ""


## The trees in the open corners of a smaller league ground: about half of them (v2's figure), "" none.
static func corner_wood(club: String) -> String:
	var h := absi(hash(club.to_upper() + " corner trees"))
	return WOODS[(h >> 6) % WOODS.size()] if h % 2 == 0 else ""


## Its size (v2's: 600 to 2,400, by its name), which of the two grounds and five pitches it has, and the wood round it.
static func village(club: String) -> Dictionary:
	var h := absi(hash(club.to_upper() + " village"))
	# About one in six the club house ground (the owner, 28 Dec, V2Stands._club_house), on grass and out in the open.
	if (h >> 13) % 6 == 0:
		return {"seats": 600 + h % 19 * 100, "ground": "club", "pitch": "grass", "wood": ""}
	return {"seats": 600 + h % 19 * 100, "ground": ["best", "little"][(h >> 5) % 2], "pitch": VILLAGE_PITCHES[(h >> 8) % VILLAGE_PITCHES.size()], "wood": wood(club)}


## The list's seats, by the whole name (a match team's is cut at 19 letters).
static func listed_seats(team: TeamFile.Team) -> int:
	if team.name.to_upper() == "SCARLET STAR" and _french(team):
		return RED_STAR_PARIS
	return capacity(team.small_club if team.small_club != "" else String(non_league.get(team.name.to_upper(), team.name)))


## Two clubs of one name: Belgrade's in the list, and Paris's, in France's second division, known by its players.
const RED_STAR_PARIS := 5600
static func _french(team: TeamFile.Team) -> bool:
	return team.players.filter(func(p): return Nations.name_of(p) == "France").size() > team.players.filter(func(p): return Nations.name_of(p) == "Serbia").size()


## A ground's seats, listed or not.
static func seats_of(team: TeamFile.Team) -> int:
	var listed := listed_seats(team)
	if is_village(team):
		return listed if listed > 0 else int(village(team.name).seats)
	return listed if listed > 0 else int(grown.get(team.name.to_upper(), estimate(team)))


## A ground not listed: the guess for its league (grounds.json); else, for a club from a file of the player's own, from the side's
## overall (v2 estimate): about 5,000 at 55, never over NO_FIGURE.
static func estimate(team: TeamFile.Team) -> int:
	var known := guess(team.name)
	return known if known > 0 else int(clampf(5000.0 + (PlayerRating.team_overall(team) - 55) * 1000.0, 3000.0, NO_FIGURE))


## The look of a home ground of `cap` seats: 0 big, 1 middling, 2 small, 3 tiny and run down.
## v2 (owner, 18 Dec: "make some of the stadiums even smaller and run down if they are in the 40s or
## 50s but not all"): of the small grounds, about three in four of the clubs rated under 50 and half
## of those under 60, by the name (always the same ones). And (owner, 18 Dec, "yes") any club whose
## ground is in the lists with under TINY_SEATS, whatever its rating: the English
## league clubs are rated 58 and up, so none had one. A career club that builds past it moves up. v2's figures.
const TINY_SEATS := 6000
static func ground_level(home: TeamFile.Team, cap: int) -> int:
	var level := 0 if cap >= 35000 else (1 if cap >= 12000 else 2)
	if level == 2 and cap < 9000:
		var overall := PlayerRating.team_overall(home)
		var luck := absi(hash(home.name + " ground")) % 100
		if (overall < 50 and luck < 75) or (overall < 60 and luck < 50) or (cap < TINY_SEATS and capacity(home.name) > 0):
			level = 3
	return level


## How full a ground this size usually is: the middle of FULL's range (overall: the club's, see DRAW).
static func usual_share(cap: int, overall := 0) -> float:
	var r := _range(cap, overall)
	return (r.x + r.y) / 2.0


## v2 (owner, 17 Dec: "lower division games and the crowds are too full, show empty seats ... I
## played Annan vs Forfar and the crowd were full and so loud too"): how full a ground is goes
## with its size, as at real grounds: a big one 80-100%, a small one a quarter to a half. Between
## the points of FULL, in a line; the same two teams give the same crowd. v2's figures, from the
## general run of attendances, unverified for any one club.
## {capacity, attendance, share (attendance / capacity)}.
const FULL := [[2000, 0.18, 0.40], [5000, 0.22, 0.50], [10000, 0.35, 0.70], [25000, 0.60, 0.90], [40000, 0.80, 1.0]]
## v2 (owner, 21 Dec: Brentford v Tottenham "about 70% full, in real life it would almost be a sell out"): and with how good
## the club is, whatever the size of its ground: from an overall of 78, a usual First Division club's, all but sold out. No
## less than FULL gives. v2's figures again.
const DRAW := [[64, 0.0, 0.0], [68, 0.55, 0.80], [71, 0.72, 0.92], [74, 0.88, 0.98], [78, 0.95, 1.0]]
## A big club's visit fills up to this much more of the ground.
const BIG_VISIT := 0.12
static func _range(cap: int, overall := 0) -> Vector2:
	var size := _between(FULL, cap)
	var draw := _between(DRAW, overall)
	return Vector2(maxf(size.x, draw.x), maxf(size.y, draw.y))


static func _between(points: Array, at: int) -> Vector2:
	var lo: float = points[0][1]
	var hi: float = points[0][2]
	for i in points.size():
		if at >= int(points[i][0]):
			lo = points[i][1]
			hi = points[i][2]
			if i + 1 < points.size() and at < int(points[i + 1][0]):
				var t := float(at - int(points[i][0])) / float(int(points[i + 1][0]) - int(points[i][0]))
				lo = lerpf(lo, points[i + 1][1], t)
				hi = lerpf(hi, points[i + 1][2], t)
	return Vector2(lo, hi)


## How many come to a ground of `cap` seats: by the two sides' names and overalls.
static func people_at(cap: int, home: String, away: String, overall: int, theirs: int) -> int:
	var full := _range(cap, overall)
	var r := RandomNumberGenerator.new()
	r.seed = hash([home, away])
	var share := r.randf_range(full.x, full.y)
	if away != "":   # a big club in town
		share = minf(share + BIG_VISIT * clampf((theirs - overall - 2) / 8.0, 0.0, 1.0), maxf(full.y, 0.99))
	return int(round(cap * share / 10.0)) * 10


static func crowd(home: TeamFile.Team, away: TeamFile.Team) -> Dictionary:
	if home == null:
		return {"capacity": 0, "attendance": 0, "share": 1.0}
	var cap := seats_of(home)
	if not OriginalAssets.c26_match.is_empty() and bonus.has(home.name):
		if int(bonus[home.name][0]) > 0:
			cap = int(bonus[home.name][0])
		cap += int(bonus[home.name][1])
	var people := people_at(cap, home.name, away.name if away else "", PlayerRating.team_overall(home), PlayerRating.team_overall(away) if away else 0)
	return {"capacity": cap, "attendance": people, "share": float(people) / float(cap)}
