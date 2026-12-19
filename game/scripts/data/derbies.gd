class_name Derbies
extends RefCounted
## v2 (owner, 18 Dec: "for derby games they are usually slightly louder and sometimes more fouls and sometimes
## lots of fouls ... sometimes the games are fine, but usually there is a difference when these teams play each
## other"): the fixtures, from the owner's own lists of rivalries, under the names the game's files use where the club
## is in them (others too, for a club added in the team editor). Each line is one country's, the fiercest first.
## heat() is how fierce, mood() what sort of game it is this time. Option match/derbies.

const CLUBS := [
	"Liverpool v Manchester United|Arsenal v Tottenham Hotspur|Newcastle United v Sunderland|West Ham United v Millwall|Manchester United v Manchester City|Liverpool v Everton|Aston Villa v Birmingham City|Southampton v Portsmouth|Sheffield United v Sheffield Wednesday|Nottingham Forest v Derby County",
	"Blackburn Rovers v Burnley|Norwich City v Ipswich Town|Wolves v West Brom|Preston North End v Blackpool|Bristol City v Bristol Rovers|Stoke City v Port Vale|Plymouth Argyle v Exeter City|Luton Town v Watford|Oxford United v Swindon Town|Bolton Wanderers v Wigan Athletic",
	"Celtic v Rangers|Hearts v Hibernian|Dundee v Dundee United|Aberdeen v Rangers|Aberdeen v Dundee United|Kilmarnock v Ayr United|Inverness CT v Ross County|Motherwell v Hamilton Acad.|ST. Mirren v Greenock Morton|Dunfermline v Raith Rovers",
	"Real Madrid v Barcelona|Real Madrid v Atletico Madrid|Sevilla v Betis|Barcelona v Espanyol|Athletic Bilbao v Real Sociedad|Deportivo v Celta|Sporting Gijon v Real Oviedo|Valencia v Levante|Tenerife v Las Palmas|Valencia v Villarreal",
	"Roma v Lazio|Milan v Inter|Juventus v Inter|Juventus v Torino|Genoa v Sampdoria|Juventus v Napoli|Juventus v Fiorentina|Juventus v Milan|Roma v Napoli|Palermo v Catania",
	"Dortmund v Schalke|Bayern v Dortmund|Hamburger SV v ST. Pauli|Hamburger SV v Bremen|Koln v M'gladbach|Bayern v 1860 Munich|Hertha v Union Berlin|1.fc Nuremberg v Greuther Furth|Stuttgart v Karlsruher|Hannover 96 v E. Braunschweig",
	"Paris-SG v Marseille|Lyon v Saint-Etienne|Lille v Lens|Nice v Monaco|Rennes v Nantes|Bordeaux v Toulouse|Marseille v Lyon|Strasbourg v Metz|Montpellier HSC v Nimes|Bastia v Ajaccio",
	"Benfica v Porto|Benfica v Sporting|Porto v Sporting|Braga v Vit. Guimaraes|Porto v Boavista|Maritimo v Nacional|Belenenses v Benfica|Farense v Portimonense Sad|Coimbra v Uniao de Coimbra|Vitoria Setubal v Vit. Guimaraes",
	"Ajax Amsterdam v Feyenoord|Ajax Amsterdam v PSV Eindhoven|PSV Eindhoven v Feyenoord|NEC Nijmegen v Vitesse Arnhem|Feyenoord v Sparta Rotterdam|Groningen v Heerenveen|Nac Breda v Willem II|Twente Enschede v Heracles Almelo|Roda JC Kerkrade v MVV Maastricht|Ajax Amsterdam v Utrecht",
	"Anderlecht v Standard Liege|Anderlecht v Brugge|Royal Antwerp v Beerschot|Brugge v Cercle Brugge|Brugge v Gent|Genk v Sint-Truidense|Standard Liege v Royal Charleroi|Anderlecht v Union SG|Mechelen v Lierse|Gent v Lokeren",
	"Galatasaray v Fenerbahce|Fenerbahce v Besiktas|Galatasaray v Besiktas|Fenerbahce v Trabzonspor|Goztepe v Karsiyaka|Adana Demirspor v Adanaspor|Ankaragucu v Genclerbirligi|Bursaspor v Besiktas|Galatasaray v Trabzonspor|Samsunspor v Trabzonspor",
	"Olympiacos v Panathinaikos|PAOK v Aris Saloniki|Olympiacos v AEK Athens|Panathinaikos v AEK Athens|Olympiacos v PAOK|PAOK v AEK Athens|PAOK v Iraklis|Panathinaikos v PAOK|OFI Crete v Ergotelis|Olympiacos v Panionios",
	"Boca Juniors v River Plate|Independiente v Racing Club|Rosario Central v Newell's Old Boys|San Lorenzo v Huracan|Estudiantes v Gimnasia|Talleres v Belgrano|Colon v Union|Banfield v Lanus|Velez Sarsfield v Ferro Carril Oeste|Atletico Tucuman v San Martin",
	"Flamengo v Fluminense|Corinthians v Palmeiras|Gremio v Internacional|Atletico Mineiro v Cruzeiro|Flamengo v Vasco da Gama|Corinthians v Sao Paulo|Palmeiras v Sao Paulo|Bahia v Vitoria|Ceara v Fortaleza|Athletico Paranaense v Coritiba",
	"America v Guadalajara|Tigres v Monterrey|Guadalajara v Atlas|America v Cruz Azul|America v Pumas|Pumas v Cruz Azul|Leon v Irapuato|Puebla v Veracruz|Pachuca v Leon|Toluca v Atlante",
	"LA Galaxy v LAFC|Seattle Sounders v Portland Timbers|New York Red Bulls v New York City|Inter Miami v Orlando City|Columbus Crew v Cincinnati|LA Galaxy v San Jose Earthquakes|Toronto v Montreal|Dallas v Houston Dynamo|Seattle Sounders v Vancouver Whitecaps|Atlanta United v Orlando City",
	"Al Hilal v Al Nassr|Al Ittihad v Al Ahli|Al Hilal v Al Ittihad|Al Nassr v Al Ittihad|Al Hilal v Al Ahli|Al Nassr v Al Shabab|Al Hilal v Al Shabab|Al Nassr v Al Ahli|Al Ettifaq v Al Qadsiah|Al Raed v Al Taawoun",
	"Gamba Osaka v Cerezo Osaka|Urawa Reds v Omiya Ardija|FC Tokyo v Tokyo Verdy|Urawa Reds v Kashima Antlers|Yokohama F. Marinos v Yokohama FC|Shimizu S-Pulse v Jubilo Iwata|Kawasaki Frontale v FC Tokyo|Gamba Osaka v Urawa Reds|Albirex Niigata v Montedio Yamagata|Avispa Fukuoka v Sagan Tosu",
	"Sydney FC v Western Sydney Wanderers|Melbourne Victory v Melbourne City|Sydney FC v Melbourne Victory|Adelaide United v Melbourne Victory|Newcastle Jets v Central Coast Mariners|Brisbane Roar v Sydney FC|Melbourne Victory v Western United|Sydney FC v Central Coast Mariners|Melbourne City v Western United|Auckland FC v Wellington Phoenix",
]
## the owner's lists of one or two a country: all OTHER_HEAT.
const OTHERS := "Cardiff City v Swansea City|Wrexham v Newport County|Red Star v Partizan|Dinamo Zagreb v Hajduk Split|Rapid Vienna v Austria Vienna|Sturm Graz v Grazer Ak|Basel v Zurich|Zurich v Grasshoppers|Sparta Praha v Slavia Prague|Slo. Bratislava v Spartak Trnava|Legia Warszawa v Lech Poznan|Wisla Krakow v Cracovia|Widzew Lodz v LKS Lodz|Ferencvarosi TC v Ujpest|FCSB v Dinamo|Rapid v Dinamo|CSKA Sofia v Levski Sofia|Copenhagen v Brondby|AIK v Djurgardens|AIK v Hammarby|Djurgardens v Hammarby|IFK Goteborg v GAIS|Rosenborg v Molde|Valerenga v Lillestrom|HJK Helsinki v HIFK|Dynamo Kyiv v Shakhtar Donetsk|Spartak Moscow v CSKA Moscow|Spartak Moscow v Dynamo Moscow|Shamrock Rovers v Bohemian|Linfield v Glentoran|Sarajevo v Zeljeznicar|Maribor v Olimpija|Apoel Nicosia v Omonia Nicosia|Maccabi Tel Aviv v Hapoel Tel Aviv|Nacional Montevideo v Penarol|Colo-Colo v Universidad de Chile|Universidad de Chile v Universidad Catolica|Atletico Nacional v Independiente Medellin|Millonarios v Santa Fe|America de Cali v Deportivo Cali|Barcelona SC v Emelec|Alianza Lima v Universitario|Olimpia v Cerro Porteno|Bolivar v The Strongest|Caracas v Deportivo Tachira|Saprissa v Alajuelense|Olimpia v Motagua|Comunicaciones v Municipal|Al Ahly v Zamalek|Raja Casablanca v Wydad Casablanca|Kaizer Chiefs v Orlando Pirates|Esperance v Club Africain|MC Alger v USM Alger|Hearts of Oak v Asante Kotoko|Simba v Young Africans|Gor Mahia v AFC Leopards|Persepolis v Esteghlal|Al Zawraa v Al Quwa Al Jawiya|East Bengal v Mohun Bagan|FC Seoul v Suwon|Shanghai Port v Shanghai Shenhua|Persija v Persib|Johor v Selangor"
const OTHER_HEAT := 0.85
## The countries: the fiercest at FIERCE_HEAT, the rest at NATION_HEAT.
const FIERCE := "Brazil v Argentina|England v Scotland|England v Germany|England v Argentina|Germany v Netherlands|USA v Mexico|Japan v South Korea|Egypt v Algeria|Croatia v Serbia|France v Italy|Greece v Turkey|Argentina v Uruguay|Iran v Iraq|India v Pakistan|Nigeria v Ghana|Honduras v El Salvador|Australia v New Zealand|Ukraine v Russia|Serbia v Albania|South Korea v North Korea"
const NATIONS := "England v France|England v Rep. of Ireland|England v Wales|England v Brazil|Germany v Italy|Germany v France|Germany v Poland|Germany v Austria|Germany v Argentina|France v Portugal|France v Brazil|France v Argentina|France v Algeria|Spain v Portugal|Spain v Italy|Poland v Russia|Sweden v Denmark|Norway v Sweden|Czechia v Slovakia|Hungary v Romania|Switzerland v Austria|Belgium v Netherlands|Brazil v Uruguay|Chile v Peru|Argentina v Chile|Brazil v Colombia|Colombia v Ecuador|Uruguay v Chile|Bolivia v Chile|Paraguay v Argentina|Brazil v Italy|Portugal v Brazil|Argentina v Netherlands|Argentina v Mexico|USA v Canada|Mexico v Costa Rica|Costa Rica v Honduras|Costa Rica v Panama|Guatemala v El Salvador|Jamaica v Trinidad and Tobago|Honduras v Guatemala|Mexico v Honduras|Morocco v Algeria|Nigeria v Cameroon|Egypt v Morocco|Algeria v Tunisia|Morocco v Tunisia|Senegal v Cameroon|Ghana v Ivory Coast|South Africa v Zimbabwe|Egypt v Tunisia|Kenya v Uganda|Iran v Saudi Arabia|Japan v China|Japan v Australia|Malaysia v Indonesia|Thailand v Vietnam|Saudi Arabia v Iraq|Saudi Arabia v Qatar|Iran v South Korea|Saudi Arabia v UAE|Qatar v UAE|Thailand v Malaysia|Fiji v New Caledonia|New Zealand v New Caledonia|Tahiti v New Caledonia|Fiji v Solomon Islands"
const FIERCE_HEAT := 1.0
const NATION_HEAT := 0.7
## Other names for a club in the lists above (the disks' teams, the team editor, the owner's own names).
const ALSO := {"man utd": "manchester united", "man united": "manchester united", "manchester utd": "manchester united", "man city": "manchester city", "tottenham": "tottenham hotspur", "spurs": "tottenham hotspur", "newcastle": "newcastle united", "west ham": "west ham united",
	"birmingham": "birmingham city", "sheff utd": "sheffield united", "sheffield utd": "sheffield united", "sheff wed": "sheffield wednesday", "nott'm forest": "nottingham forest", "notts forest": "nottingham forest", "derby": "derby county",
	"blackburn": "blackburn rovers", "norwich": "norwich city", "ipswich": "ipswich town", "wolverhampton wanderers": "wolves", "west bromwich albion": "west brom", "preston": "preston north end", "stoke": "stoke city", "plymouth": "plymouth argyle", "exeter": "exeter city",
	"luton": "luton town", "oxford": "oxford united", "oxford utd": "oxford united", "swindon": "swindon town", "bolton": "bolton wanderers", "wigan": "wigan athletic", "cardiff": "cardiff city", "swansea": "swansea city", "newport": "newport county",
	"dundee utd": "dundee united", "hibs": "hibernian", "ayr": "ayr united", "hamilton": "hamilton acad", "morton": "greenock morton", "raith": "raith rovers", "ac milan": "milan", "inter milan": "inter", "internazionale": "inter", "as roma": "roma",
	"real betis": "betis", "celta vigo": "celta", "deportivo la coruna": "deportivo", "bayern munich": "bayern", "borussia dortmund": "dortmund", "b dortmund": "dortmund", "schalke 04": "schalke", "hamburg": "hamburger sv", "hamburger": "hamburger sv", "werder bremen": "bremen", "cologne": "koln",
	"monchengladbach": "m'gladbach", "borussia monchengladbach": "m'gladbach", "nurnberg": "1fc nuremberg", "nuremberg": "1fc nuremberg", "hertha berlin": "hertha", "hannover": "hannover 96", "psg": "paris-sg", "paris saint-germain": "paris-sg", "paris sg": "paris-sg", "st etienne": "saint-etienne", "st-etienne": "saint-etienne", "montpellier": "montpellier hsc",
	"sporting cp": "sporting", "sporting lisbon": "sporting", "fc porto": "porto", "vitoria guimaraes": "vit guimaraes", "ajax": "ajax amsterdam", "psv": "psv eindhoven", "nec": "nec nijmegen", "vitesse": "vitesse arnhem", "twente": "twente enschede", "heracles": "heracles almelo", "roda jc": "roda jc kerkrade",
	"club brugge": "brugge", "club bruges": "brugge", "antwerp": "royal antwerp", "charleroi": "royal charleroi", "aek": "aek athens", "aris": "aris saloniki", "red star belgrade": "red star", "partizan belgrade": "partizan", "sparta prague": "sparta praha", "slovan bratislava": "slo bratislava", "steaua bucharest": "fcsb", "dinamo bucharest": "dinamo", "rapid bucharest": "rapid",
	"ifk gothenburg": "ifk goteborg", "dynamo kiev": "dynamo kyiv", "republic of ireland": "rep of ireland", "eire": "rep of ireland", "czech republic": "czechia", "holland": "netherlands", "united states": "usa", "united arab emirates": "uae"}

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
	var r := float(posmod(hash(["derby", roll]), 1000)) / 1000.0
	var fine := lerpf(0.45, 0.25, (fierce - 0.6) / 0.4)
	var lots := 0.3 * fierce
	return 0 if r < fine else (2 if r > 1.0 - lots else 1)
