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
	"Manchester United": 74158,
	"Tottenham Hotspur": 62850,
	"West Ham United": 62500,
	"Liverpool": 61276,
	"Manchester City": 61038,
	"Arsenal": 60704,
	"Everton": 52769,
	"Newcastle United": 52729,
	"Sunderland": 48095,
	"Chelsea": 40044,
	"Sheffield Wednesday": 39732,
	"Leeds United": 37633,
	"Aston Villa": 36887,
	"Middlesbrough": 34742,
	"Derby County": 33597,
	"Cardiff City": 33280,
	"Coventry City": 32609,
	"Southampton": 32384,
	"Leicester City": 32259,
	"Brighton & Hove Albion": 32176,
	"Sheffield United": 32050,
	"Wolverhampton Wanderers": 31750,
	"Blackburn Rovers": 31367,
	"Nottingham Forest": 31212,
	"Milton Keynes Dons": 30500,
	"Ipswich Town": 30294,
	"Stoke City": 30089,
	"Birmingham City": 29409,
	"Bolton Wanderers": 28723,
	"Fulham": 28107,
	"Norwich City": 27359,
	"Charlton Athletic": 27111,
	"West Bromwich Albion": 26850,
	"Bristol City": 26462,
	"Crystal Palace": 25194,
	"Wigan Athletic": 25138,
	"Hull City": 24983,
	"Bradford City": 24840,
	"Reading": 24161,
	"Huddersfield Town": 24121,
	"Preston North End": 23408,
	"Barnsley": 23287,
	"Watford": 22200,
	"Burnley": 21990,
	"Swansea City": 21088,
	"Portsmouth": 20867,
	"Millwall": 20146,
	"Notts County": 19841,
	"Queens Park Rangers": 18439,
	"Carlisle United": 17949,
	"Plymouth Argyle": 17900,
	"Brentford": 17250,
	"Port Vale": 16800,
	"Tranmere Rovers": 16789,
	"Blackpool": 16500,
	"Swindon Town": 15728,
	"Doncaster Rovers": 15231,
	"Oldham Athletic": 13513,
	"Peterborough United": 13512,
	"Bristol Rovers": 12500,
	"Bury": 12500,
	"Oxford United": 12500,
	"Southend United": 12392,
	"AFC Bournemouth": 12357,
	"Luton Town": 12056,
	"Rotherham United": 12021,
	"Gillingham": 11582,
	"Lincoln City": 11400,
	"Walsall": 11300,
	"Stockport County": 10852,
	"Wrexham": 10771,
	"Chesterfield": 10504,
	"Wycombe Wanderers": 10446,
	"Halifax Town": 10401,
	"Rochdale": 10249,
	"Crewe Alexandra": 10153,
	"Colchester United": 10105,
	"Mansfield Town": 10022,
	"Shrewsbury Town": 9875,
	"Yeovil Town": 9565,
	"Leyton Orient": 9271,
	"AFC Wimbledon": 9215,
	"Scunthorpe United": 9088,
	"Grimsby Town": 9052,
	"York City": 8500,
	"Exeter City": 8219,
	"Northampton Town": 8203,
	"Cambridge United": 7937,
	"Hartlepool United": 7858,
	"Newport County": 7850,
	"Stevenage": 7318,
	"Aldershot Town": 7100,
	"Cheltenham Town": 7066,
	"Burton Albion": 6912,
	"Barnet": 6500,
	"Morecambe": 6476,
	"Kidderminster Harriers": 6444,
	"Torquay United": 6200,
	"Bromley": 6100,
	"Dagenham & Redbridge": 6078,
	"Southport": 6008,
	"Crawley Town": 5996,
	"Accrington Stanley": 5450,
	"Chester": 5400,
	"Macclesfield": 5350,
	"Fleetwood Town": 5327,
	"Hereford": 5250,
	"Forest Green Rovers": 5147,
	"Salford City": 5108,
	"Boston United": 5061,
}

## The team files' shorter names for clubs in CLUBS (18 Dec: without them 18 clubs' grounds were
## guessed from their rating: Accrington's 5,450 as 15,980).
const SHORT := {"Brighton": "Brighton & Hove Albion", "West Brom": "West Bromwich Albion", "Wolves": "Wolverhampton Wanderers",
	"Man Utd": "Manchester United", "Man United": "Manchester United", "Man City": "Manchester City", "Nott'm Forest": "Nottingham Forest", "Tottenham": "Tottenham Hotspur",
	"Charlton": "Charlton Athletic", "Preston": "Preston North End", "QPR": "Queens Park Rangers", "Huddersfield": "Huddersfield Town",
	"MK Dons": "Milton Keynes Dons", "Peterborough": "Peterborough United", "Sheff Wed": "Sheffield Wednesday", "Sheff Utd": "Sheffield United", "Wigan": "Wigan Athletic",
	"Wycombe": "Wycombe Wanderers", "Accrington": "Accrington Stanley", "Colchester Utd": "Colchester United", "Oldham": "Oldham Athletic"}

const NAMES := {
	"Madrid": 78000,
	"Sevilla": 43000,
	"Barcelona": 54000,
	"Bilbao": 53000,
	"Valencia": 48000,
	"Espanyol": 40000,
	"Elche": 33000,
	"Coruña": 32000,
	"Las Palmas": 32000,
	"Murcia": 31000,
	"Gijón": 30000,
	"Málaga": 30000,
	"Oviedo": 30000,
	"Alicante": 29000,
	"Valladolid": 27000,
	"Mallorca": 26000,
	"Villarreal": 23000,
	"Osasuna": 23000,
	"Santander": 22000,
	"Tenerife": 22000,
	"Granada": 21000,
	"Córdoba": 20000,
	"Cádiz": 20000,
	"Zaragoza": 20000,
	"Alavés": 19000,
	"Almería": 18000,
	"Albacete": 17000,
	"Logroño": 16000,
	"Cartagena": 15000,
	"Castellón": 15000,
	"Rayo": 14000,
	"Girona": 14000,
	"Badajoz": 14000,
	"Leganés": 14000,
	"León": 13000,
	"Ferrol": 12000,
	"Burgos": 12000,
	"Pontevedra": 12000,
	"Jaén": 12000,
	"Sabadell": 11000,
	"Dortmund": 81000,
	"Bayern": 75000,
	"Hertha": 74000,
	"Schalke": 62000,
	"Stuttgart": 60000,
	"Frankfurt": 59000,
	"Hamburg": 57000,
	"Mönchengladbach": 54000,
	"Düsseldorf": 54000,
	"Nürnberg": 50000,
	"Kaiserslautern": 49000,
	"Hannover": 49000,
	"Köln": 49000,
	"Leipzig": 47000,
	"Bremen": 42000,
	"Karlsruhe": 34000,
	"Freiburg": 34000,
	"Mainz": 34000,
	"Dresden": 32000,
	"Aachen": 32000,
	"Duisburg": 31000,
	"Magdeburg": 30000,
	"Leverkusen": 30000,
	"Hoffenheim": 30000,
	"Wolfsburg": 30000,
	"Augsburg": 30000,
	"Pauli": 29000,
	"Rostock": 29000,
	"Bochum": 27000,
	"Bielefeld": 26000,
	"Mannheim": 25000,
	"Braunschweig": 24000,
	"Cottbus": 22000,
	"Union Berlin": 22000,
	"Offenbach": 20000,
	"Essen": 20000,
	"Darmstadt": 17000,
	"Ulm": 17000,
	"Osnabrück": 16000,
	"Aue": 16000,
	"Jena": 15000,
	"Ingolstadt": 15000,
	"Wiesbaden": 15000,
	"Sandhausen": 15000,
	"Paderborn": 15000,
	"Regensburg": 15000,
	"Halle": 15000,
	"Fürth": 15000,
	"Heidenheim": 15000,
	"Unterhaching": 15000,
	"Kiel": 15000,
	"Marseille": 67000,
	"Lyon": 59000,
	"Lille": 50000,
	"Paris": 47000,
	"Bordeaux": 42000,
	"Saint-Étienne": 41000,
	"Lens": 38000,
	"Nice": 36000,
	"Nantes": 35000,
	"Toulouse": 33000,
	"Montpellier": 32000,
	"Rennes": 29000,
	"Le Havre": 25000,
	"Valenciennes": 25000,
	"Le Mans": 25000,
	"Sedan": 24000,
	"Reims": 21000,
	"Sochaux": 20000,
	"Troyes": 20000,
	"Grenoble": 20000,
	"Nancy": 20000,
	"Caen": 20000,
	"Guingamp": 19000,
	"Angers": 19000,
	"Auxerre": 18000,
	"Bastia": 16000,
	"Lorient": 16000,
	"Brest": 15000,
	"Dijon": 15000,
	"Amiens": 12000,
	"Metz": 28000,
	"Strasbourg": 26000,
	"Monaco": 18000,
	"Ajaccio": 10000,
	"Milan": 80000,
	"Inter": 80000,
	"Roma": 70000,
	"Lazio": 70000,
	"Bari": 58000,
	"Juventus": 41000,
	"Verona": 39000,
	"Salernitana": 37000,
	"Palermo": 36000,
	"Genoa": 33000,
	"Sampdoria": 33000,
	"Parma": 27000,
	"Torino": 27000,
	"Reggina": 27000,
	"Avellino": 26000,
	"Udinese": 25000,
	"Pisa": 25000,
	"Benevento": 25000,
	"Atalanta": 24000,
	"Triestina": 24000,
	"Cesena": 23000,
	"Catania": 23000,
	"Sassuolo": 21000,
	"Modena": 21000,
	"Piacenza": 21000,
	"Pescara": 20000,
	"Ternana": 17000,
	"Novara": 17000,
	"Frosinone": 16000,
	"Empoli": 16000,
	"Crotone": 16000,
	"SPAL": 16000,
	"Cagliari": 16000,
	"Monza": 16000,
	"Cremonese": 15000,
	"Livorno": 14000,
	"Catanzaro": 14000,
	"Spezia": 11000,
	"Venezia": 11000,
	"Napoli": 54000,
	"Fiorentina": 43000,
	"Bologna": 36000,
	"Lecce": 31000,
	"Atlético": 70000,
	"Benfica": 64000,
	"Sporting": 52000,
	"Porto": 50000,
	"Beira-Mar": 32000,
	"Farense": 30000,
	"Vitoria": 30000,
	"Braga": 30000,
	"Boavista": 28000,
	"Gil Vicente": 12000,
	"Tirsense": 10000,
	"Maritimo": 10000,
	"Ajax": 55000,
	"Feyenoord": 51000,
	"PSV": 35000,
	"Twente": 30000,
	"Heerenveen": 27000,
	"Vitesse": 25000,
	"Utrecht": 23000,
	"Groningen": 22000,
	"NAC": 20000,
	"AZ": 19000,
	"Roda": 19000,
	"Cambuur": 15000,
	"Den Haag": 15000,
	"Willem II": 14000,
	"Zwolle": 14000,
	"Heracles": 12000,
	"Fortuna Sittard": 12000,
	"NEC": 12000,
	"De Graafschap": 12000,
	"Sparta": 11000,
	"Go Ahead Eagles": 10000,
	"MVV": 10000,
	"Sporting Gijon": 30000,
	"Internazionale": 80000,
	"Betis": 60000,
	"AIK": 54000,
	"IFK Goteborg": 18000,
	"Djurgarden": 30000,
	"Hammarby": 30000,
	"Malmo": 22000,
	"Norrkoping": 17000,
	"Elfsborg": 16000,
	"Helsingborg": 16000,
	"Orebro": 12000,
	"Kalmar": 12000,
	"Oster": 12000,
	"Landskrona": 10000,
	"Club America": 87000,
	"Pumas": 69000,
	"UNAM": 69000,
	"Atlas": 55000,
	"Monterrey": 53000,
	"Puebla": 51000,
	"Queretaro": 33000,
	"Leon": 31000,
	"Santos Laguna": 30000,
	"Toluca": 30000,
	"Pachuca": 25000,
	"Necaxa": 23000,
	"Flamengo": 78000,
	"Fluminense": 78000,
	"Sao Paulo": 66000,
	"Fortaleza": 63000,
	"Ceara": 63000,
	"Cruzeiro": 61000,
	"Gremio": 60000,
	"Internacional": 50000,
	"Bahia": 48000,
	"Corinthians": 48000,
	"Atletico Mineiro": 47000,
	"Botafogo": 46000,
	"Palmeiras": 43000,
	"Athletico Paranaense": 42000,
	"Vasco da Gama": 21000,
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
	"River Plate": 84000,
	"Boca Juniors": 58000,
	"Talleres": 57000,
	"Racing Club": 55000,
	"Velez Sarsfield": 49000,
	"Huracan": 48000,
	"Lanus": 47000,
	"San Lorenzo": 47000,
	"Newell's Old Boys": 42000,
	"Colon": 40000,
	"Belgrano": 38000,
	"Aldosivi": 35000,
	"Atletico Tucuman": 35000,
	"Estudiantes": 32000,
	"Gimnasia": 30000,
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
	"Arsenal de Sarandi": 16000,
	"Estudiantes de Caseros": 16000,
	"Almirante Brown": 16000
}


## Lower case, plain letters ("Atlético" as "atletico"), "&" as "and", no "fc"/"afc" or dots.
static func _plain(s: String) -> String:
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
const RESERVES := [" ii", " b", " u21", " u23", " ng", " futuro"]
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
	for k in SHORT:
		_clubs[_plain(k)] = CLUBS[SHORT[k]]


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
const CURVED := ["LIVERPOOL"]
## And clubs whose corners, where filled in, go straight across, as Newcastle's do by its name (owner, 23 Dec).
const STRAIGHT := ["NEWCASTLE UNITED", "SUNDERLAND", "CHELSEA", "LEEDS UNITED", "ASTON VILLA"]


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
const TELEVISED := ["c26_premier_league.tms", "c26_w_spain_1.tms", "c26_w_germany_1.tms", "c26_w_italy_1.tms", "c26_w_france_1.tms"]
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


## Its size (v2's: 600 to 2,400, by its name), and which of the two grounds and five pitches it has.
static func village(club: String) -> Dictionary:
	var h := absi(hash(club.to_upper() + " village"))
	return {"seats": 600 + h % 19 * 100, "ground": ["best", "little"][(h >> 5) % 2], "pitch": VILLAGE_PITCHES[(h >> 8) % VILLAGE_PITCHES.size()]}


## The list's seats, by the whole name (a match team's is cut at 19 letters).
static func listed_seats(team: TeamFile.Team) -> int:
	if team.name.to_upper() == "RED STAR" and _french(team):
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
## the club is, whatever the size of its ground: from an overall of 78, a usual Premier League club's, all but sold out. No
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


static func crowd(home: TeamFile.Team, away: TeamFile.Team) -> Dictionary:
	if home == null:
		return {"capacity": 0, "attendance": 0, "share": 1.0}
	var cap := seats_of(home)
	if not OriginalAssets.c26_match.is_empty() and bonus.has(home.name):
		if int(bonus[home.name][0]) > 0:
			cap = int(bonus[home.name][0])
		cap += int(bonus[home.name][1])
	var overall := PlayerRating.team_overall(home)
	var full := _range(cap, overall)
	var lo := full.x
	var hi := full.y
	var r := RandomNumberGenerator.new()
	r.seed = hash([home.name, away.name if away else ""])
	var share := r.randf_range(lo, hi)
	if away != null:   # a big club in town
		share = minf(share + BIG_VISIT * clampf((PlayerRating.team_overall(away) - overall - 2) / 8.0, 0.0, 1.0), maxf(hi, 0.99))
	var people := int(round(cap * share / 10.0)) * 10
	return {"capacity": cap, "attendance": people, "share": float(people) / float(cap)}
