class_name Derbies
extends RefCounted
## v2 (owner, 18 Dec: "for derby games they are usually slightly louder and sometimes more fouls and sometimes
## lots of fouls ... sometimes the games are fine, but usually there is a difference when these teams play each
## other"): the fixtures, from the owner's own lists of rivalries, under the names the game's files use where the club
## is in them (others too, for a club added in the team editor). Each line is one country's, the fiercest first.
## heat() is how fierce, mood() what sort of game it is this time. Option match/derbies.

const CLUBS := [
	"Merseyside Red v Manchester Red|North London Red v North London White|Tyneside v Wearside|East London Claret v South London Lions|Manchester Red v Manchester Blue|Merseyside Red v Merseyside Blue|Birmingham Claret v Birmingham Blue|Hampshire Red v Hampshire Blue|Sheffield Red v Sheffield Blue|Nottingham Red v Derbyshire White",
	"Lancashire Halves v Lancashire Claret|Norfolk Yellow v Suffolk Blue|Black Country Gold v Black Country Blue|Lancashire Lambs v Lancashire Orange|Bristol Red v Bristol Blue|Staffordshire Red v Staffordshire White|Devon Green v Devon Red|Bedfordshire Orange v Hertford Yellow|Oxford Yellow v Wiltshire Red|Lancashire White v Lancashire Blue",
	"Glasgow Green v Glasgow Blue|Edinburgh Maroon v Edinburgh Green|Tayside Navy v Tayside Orange|Granite City Red v Glasgow Blue|Granite City Red v Tayside Orange|Ayrshire Blue v Ayr Uniton|Investers CT v Bors County|Lanarkshire Amber v Hamingen Alan.|Paisley Stripes v Brianock Tonton|Duntershine v Routh Rovers",
	"Madrid White v Catalonia Blue|Madrid White v Madrid Red|Seville Red v Seville Green|Catalonia Blue v Catalonia White|Bilbao Red v San Sebastian Blue|Galicia Blue v Vigo Sky|Sporting Gaton v Real Avieda|Valencia White v Valencia Blue|Tonerese v Las Pallan|Valencia White v Castellon Yellow",
	"Rome Red v Rome Sky|Milano Red v Milano Blue|Turin White v Milano Blue|Turin White v Turin Maroon|Liguria Red v Liguria Blue|Turin White v Naples Blue|Turin White v Florence Violet|Turin White v Milano Red|Rome Red v Naples Blue|Sicily Pink v Hamaria",
	"Ruhr Yellow v Ruhr Blue|Munich Red v Ruhr Yellow|Hamburg Blue v Hamburg Brown|Hamburg Blue v Weser Green|Cologne Goats v Lower Rhine White|Munich Red v 1860 Dunick|Berlin Blue v Berlin Red|Franconia Red v Brouthes Marth|Swabia White v Marcsruzer|Lower Saxony Red v E. Brianschweir",
	"Paris Blue v Provence White|Rhone White v Loire Green|Flanders Red v Artois Gold|Riviera Black v Riviera Red|Brittany Red v Loire Yellow|Bacheaux v Garonne Violet|Provence White v Rhone White|Alsace Blue v Lorraine Maroon|Porthellier HSC v Hames|Barria v Alancia",
	"Lisbon Red v Northern Dragons|Lisbon Red v Lisbon Green|Northern Dragons v Lisbon Green|Minho Red v Minho White|Northern Dragons v Bouvilla|Marativa v Baciones|Balesensen v Lisbon Red|Juvense v Portiverense Sad|Poodbra v Uniya de Poodbra|Vilania Petival v Minho White",
	"Amsterdam Red v Rotterdam Red|Amsterdam Red v Brabant Stripes|Brabant Stripes v Rotterdam Red|NEC Villegen v Monesse Arthes|Rotterdam Red v Rotterdam Stripes|North Dutch Green v Frisia Blue|Nac Brese v Milles II|Tukker Red v Caraches Almese|Dona JC Berkrano v MVV Fiestricht|Amsterdam Red v Dom City Red",
	"Brussels Violet v Meuse Red|Brussels Violet v West Flanders Blue|Scheldt Red v Beenscham|West Flanders Blue v Cortle Bringe|West Flanders Blue v East Flanders Blue|Limburg Blue v Ming-Treuvense|Meuse Red v Coyas Charberia|Brussels Violet v Brussels Yellow|Bachesen v Fiense|East Flanders Blue v Monesen",
	"Istanbul Red v Istanbul Yellow|Istanbul Yellow v Istanbul Black|Istanbul Red v Istanbul Black|Istanbul Yellow v Black Sea Claret|Montese v Hampiyaka|Alano Dunikspor v Alanaston|Almaraguca v Gencherbirlina|Burnaston v Istanbul Black|Istanbul Red v Black Sea Claret|Bassenspor v Black Sea Claret",
	"Piraeus Red v Athens Green|Salonica Black v Avik Hamaniki|Piraeus Red v Athens Yellow|Athens Green v Athens Yellow|Piraeus Red v Salonica Black|Salonica Black v Athens Yellow|Salonica Black v Avallis|Athens Green v Salonica Black|OFI Trese v Estowelis|Piraeus Red v Dunionion",
	"Mona Juniors v Juver Llane|Andepordiente v Haming Club|Comaria Central v Neseld's Old Boys|San Porense v Hamaran|Esterianter v Gillania|Hamberes v Bastrano|Moton v Acion|Bordield v Sanes|Valen Bersfiell v Ferse Marris Auste|Atletico Lucaran v San Parton",
	"Flavense v Clymonense|Poristrians v Villeiras|Grezia v Anternaciones|Atletico Monaira v Bruzeina|Flavense v Basto da Sara|Poristrians v Sao Hauli|Villeiras v Sao Hauli|Boria v Vilania|Beada v Fortivena|Athletico Maranianse v Poritona",
	"Alanica v Guidelamara|Tinges v Montersia|Guidelamara v Alles|Alanica v Cren Avil|Alanica v Paras|Paras v Cren Avil|Fion v Iraciano|Quella v Veracham|Parrica v Fion|Tonica v Allanna",
	"LA Galano v LAND|Southle Bouthers v Portford Hamberg|New Yers Red Balds v New Yers City|Ingen Miano v Oblanse City|Colimber Tren v Cancingata|LA Galano v San Lese Earthquever|Comonte v Morthead|Villas v Fieston Dynamo|Southle Bouthers v Villouver Whitevers|Allanse United v Oblanse City",
	"Al Vilan v Al Bassv|Al Artiham v Al Alla|Al Vilan v Al Artiham|Al Bassv v Al Artiham|Al Vilan v Al Alla|Al Bassv v Al Shamar|Al Vilan v Al Shamar|Al Bassv v Al Alla|Al Esticas v Al Marsian|Al Caer v Al Tauxoen",
	"Hamna Osano v Bereno Osano|Arana Vers v Ariya Andina|FC Tonio v Tonio Berry|Arana Vers v Bastiva Antford|Yokomona F. Maraton v Yokomona FC|Shamina S-Pense v Lubino Arata|Kawalano Brontese v FC Tonio|Hamna Osano v Arana Vers|Almaren Bougata v Tonteria Yamarano|Avilla Sakuova v Samon Toni",
	"Sarney FC v Casters Sarney Wanderers|Hambourne Viltona v Hambourne City|Sarney FC v Hambourne Viltona|Alanaide United v Hambourne Viltona|Newportle Pers v Central Ciant Caraters|Bristona Bour v Sarney FC|Hambourne Viltona v Casters United|Sarney FC v Central Ciant Caraters|Hambourne City v Casters United|Auckpord FC v Baglington Prounik",
]
## the owner's lists of one or two a country: all OTHER_HEAT.
const OTHERS := "South Wales Blue v South Wales White|North Wales Red v South Wales Amber|Scarlet Star v Belgrade Black|Zagreb Blue v Dalmatia White|Vienna Green v Vienna Violet|Graz Black v Brater Ak|Rhine Red Blue v Dunich|Dunich v Grestroppers|Prague Maroon v Prague Halves|Slo. Bravillana v Spartak Brnova|Warsaw White v Luck Portan|Milla Kradon v Braporia|Widgen Lock v LKS Lock|Budapest Green v Ujpens|Schb v Linano|Rapor v Linano|Chda Poria v Lenska Poria|Capital White v Brandra|Ais v Sturgordens|Ais v Hamberry|Sturgordens v Hamberry|IFK Gateverg v Paus|Porenburg v Monse|Valesense v Villestres|HJK Wellanki v WIJK|Dnipro White v Donbas Orange|Moscow Red v Moscow Red Blue|Moscow Red v Dynamo Moston|Shampord Rovers v Borecion|Villield v Grenteren|Saranova v Balmeznicar|Maradon v Alampina|Aviel Wicaria v Atonia Wicaria|Maccabi Tel Aver v Hapoel Tel Aver|Baciones Montevaley v Peradon|Cone-Cone v Universimon de China|Universimon de China v Universimon Hamonica|Atletico Baciones v Andepordiente Hemellan|Millanacion v Sarna Fe|Alanica de Cano v Deportivo Cano|Barnesena SC v Emesen|Unianna Wica v Unitersimaria|Asampia v Berno Fortona|Bolines v The Stringens|Caradon v Deportivo Wichina|Marrisse v Alanuovense|Asampia v Motonia|Colubiraciones v Municaran|Al Allo v Hamanes|Bana Hamallanca v Wyden Hamallanca|Maider Chians v Oblanse Marater|Esterense v Club Afracion|MC Aster v USM Aster|Bearth of Oak v Alanse Boloko|Limna v Young Albirans|Gor Munia v AFC Leirands|Pensepolon v Estershal|Al Zabria v Al Duna Al Hamiya|East Burgal v Monen Haman|FC Beaul v Buron|Stanrhau Mart v Stanrhau Shersia|Portiva v Persen|Color v Salanton"
const OTHER_HEAT := 0.85
## The countries: the fiercest at FIERCE_HEAT, the rest at NATION_HEAT.
const FIERCE := "Brazil v Argentina|England v Scotland|England v Germany|England v Argentina|Germany v Netherlands|USA v Mexico|Japan v South Korea|Egypt v Algeria|Croatia v Serbia|France v Italy|Greece v Turkey|Argentina v Uruguay|Iran v Iraq|India v Pakistan|Nigeria v Ghana|Honduras v El Salvador|Australia v New Zealand|Ukraine v Russia|Serbia v Albania|South Korea v North Korea"
const NATIONS := "England v France|England v Rep. of Ireland|England v Wales|England v Brazil|Germany v Italy|Germany v France|Germany v Poland|Germany v Austria|Germany v Argentina|France v Portugal|France v Brazil|France v Argentina|France v Algeria|Spain v Portugal|Spain v Italy|Poland v Russia|Sweden v Denmark|Norway v Sweden|Czechia v Slovakia|Hungary v Romania|Switzerland v Austria|Belgium v Netherlands|Brazil v Uruguay|Chile v Peru|Argentina v Chile|Brazil v Colombia|Colombia v Ecuador|Uruguay v Chile|Bolivia v Chile|Paraguay v Argentina|Brazil v Italy|Portugal v Brazil|Argentina v Netherlands|Argentina v Mexico|USA v Canada|Mexico v Costa Rica|Costa Rica v Honduras|Costa Rica v Panama|Guatemala v El Salvador|Jamaica v Trinidad and Tobago|Honduras v Guatemala|Mexico v Honduras|Morocco v Algeria|Nigeria v Cameroon|Egypt v Morocco|Algeria v Tunisia|Morocco v Tunisia|Senegal v Cameroon|Ghana v Ivory Coast|South Africa v Zimbabwe|Egypt v Tunisia|Kenya v Uganda|Iran v Saudi Arabia|Japan v China|Japan v Australia|Malaysia v Indonesia|Thailand v Vietnam|Saudi Arabia v Iraq|Saudi Arabia v Qatar|Iran v South Korea|Saudi Arabia v UAE|Qatar v UAE|Thailand v Malaysia|Fiji v New Caledonia|New Zealand v New Caledonia|Tahiti v New Caledonia|Fiji v Solomon Islands"
const FIERCE_HEAT := 1.0
const NATION_HEAT := 0.7
## Other names for a club in the lists above (the disks' teams, the team editor, the owner's own names).
const ALSO := {"republic of ireland": "rep of ireland", "eire": "rep of ireland", "czech republic": "czechia", "holland": "netherlands",
	"united states": "usa", "united arab emirates": "uae"}

static var _heat := {}


static func _key(name: String) -> String:
	var n := Stadiums._plain(name.strip_edges())
	return String(ALSO.get(n, n))


static func _pair(a: String, b: String) -> String:
	var x := _key(a)
	var y := _key(b)
	return x + "|" + y if x < y else y + "|" + x


static func _add(list: String, first: float, last: float) -> void:
	var games := list.split("|")
	for i in games.size():
		var two := games[i].split(" v ")
		_heat[_pair(two[0], two[1])] = lerpf(first, last, float(i) / maxi(games.size() - 1, 1))


## How fierce home against away is: 0 no derby, 0.6 to 1 a derby (v2's scale, by the owner's order).
static func heat(home: String, away: String) -> float:
	if _heat.is_empty():
		for list in CLUBS:
			_add(list, 1.0, 0.6)
		_add(OTHERS, OTHER_HEAT, OTHER_HEAT)
		_add(NATIONS, NATION_HEAT, NATION_HEAT)
		_add(FIERCE, FIERCE_HEAT, FIERCE_HEAT)
	return float(_heat.get(_pair(home, away), 0.0))


## What sort of game a derby is this time: 0 fine, 1 more fouls, 2 lots of fouls. roll: the match's own number, so
## both computers in a LAN game get the same. At full heat a quarter are fine and three in ten have lots.
static func mood(fierce: float, roll: int) -> int:
	if fierce <= 0.0:
		return 0
	var r := float(posmod(hash(["derbyshire white", roll]), 1000)) / 1000.0
	var fine := lerpf(0.45, 0.25, (fierce - 0.6) / 0.4)
	var lots := 0.3 * fierce
	return 0 if r < fine else (2 if r > 1.0 - lots else 1)
