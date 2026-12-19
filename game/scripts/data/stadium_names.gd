class_name StadiumNames
extends RefCounted
## v2 (owner, 18 Dec: "add the stadium names if you can"): what each club's ground is called, by the 2026/27
## files' club names. Written from memory by v2, unverified; the long-standing name rather than a
## sponsor's where there is one. Only clubs v2 is fairly sure of: anyone else has no name here, and the
## pages say "<club> Stadium". Two clubs of one name in different countries are left out (Red Star, Dinamo).

const LIST := """
AFC Bournemouth=Dean Court|Arsenal=Emirates Stadium|Aston Villa=Villa Park|Brentford=Gtech Community Stadium|Brighton=Amex Stadium|Chelsea=Stamford Bridge|Coventry City=Coventry Building Society Arena
Crystal Palace=Selhurst Park|Everton=Hill Dickinson Stadium|Fulham=Craven Cottage|Hull City=MKM Stadium|Ipswich Town=Portman Road|Leeds United=Elland Road|Liverpool=Anfield|Manchester City=Etihad Stadium
Manchester United=Old Trafford|Newcastle United=St James' Park|Nottingham Forest=City Ground|Sunderland=Stadium of Light|Tottenham Hotspur=Tottenham Hotspur Stadium
Birmingham City=St Andrew's|Blackburn Rovers=Ewood Park|Bolton Wanderers=Toughsheet Community Stadium|Bristol City=Ashton Gate|Burnley=Turf Moor|Cardiff City=Cardiff City Stadium|Charlton Athletic=The Valley
Derby County=Pride Park|Lincoln City=Sincil Bank|Middlesbrough=Riverside Stadium|Millwall=The Den|Norwich City=Carrow Road|Portsmouth=Fratton Park|Preston North End=Deepdale|Queens Park Rangers=Loftus Road
Sheffield United=Bramall Lane|Southampton=St Mary's Stadium|Stoke City=Bet365 Stadium|Swansea City=Swansea.com Stadium|Watford=Vicarage Road|West Brom=The Hawthorns|West Bromwich Albion=The Hawthorns
West Ham United=London Stadium|Wolves=Molineux|Wolverhampton Wanderers=Molineux|Wrexham=Racecourse Ground
AFC Wimbledon=Plough Lane|Barnsley=Oakwell|Blackpool=Bloomfield Road|Bradford City=Valley Parade|Bromley=Hayes Lane|Burton Albion=Pirelli Stadium|Cambridge United=Abbey Stadium|Doncaster Rovers=Eco-Power Stadium
Huddersfield Town=Accu Stadium|Leicester City=King Power Stadium|Leyton Orient=Brisbane Road|Luton Town=Kenilworth Road|Mansfield Town=Field Mill|Milton Keynes Dons=Stadium MK|Notts County=Meadow Lane
Oxford United=Kassam Stadium|Peterborough United=London Road|Plymouth Argyle=Home Park|Reading=Select Car Leasing Stadium|Sheffield Wednesday=Hillsborough|Stevenage=Broadhall Way|Stockport County=Edgeley Park
Wigan Athletic=Brick Community Stadium|Wycombe Wanderers=Adams Park
Accrington Stanley=Crown Ground|Barnet=The Hive|Bristol Rovers=Memorial Stadium|Cheltenham Town=Whaddon Road|Chesterfield=SMH Group Stadium|Colchester United=Colchester Community Stadium|Crawley Town=Broadfield Stadium
Crewe Alexandra=Gresty Road|Exeter City=St James Park|Fleetwood Town=Highbury Stadium|Gillingham=Priestfield|Grimsby Town=Blundell Park|Newport County=Rodney Parade|Northampton Town=Sixfields|Oldham Athletic=Boundary Park
Port Vale=Vale Park|Rochdale=Spotland|Rotherham United=New York Stadium|Salford City=Moor Lane|Shrewsbury Town=New Meadow|Swindon Town=County Ground|Tranmere Rovers=Prenton Park|Walsall=Bescot Stadium
York City=York Community Stadium|Carlisle United=Brunton Park|Southend United=Roots Hall|Hartlepool United=Victoria Park|Scunthorpe United=Glanford Park|Torquay United=Plainmoor|Yeovil Town=Huish Park|Hereford=Edgar Street
Alaves=Mendizorrotza|Athletic Bilbao=San Mames|Atletico Madrid=Metropolitano|Barcelona=Camp Nou|Betis=Benito Villamarin|Celta=Balaidos|Deportivo=Riazor|Elche=Martinez Valero|Espanyol=RCDE Stadium|Getafe=Coliseum
Levante=Ciutat de Valencia|Malaga=La Rosaleda|Osasuna=El Sadar|Racing Santander=El Sardinero|Rayo=Vallecas|Real Madrid=Santiago Bernabeu|Real Sociedad=Anoeta|Sevilla=Ramon Sanchez-Pizjuan|Valencia=Mestalla|Villarreal=La Ceramica
Albacete=Carlos Belmonte|Almeria=Juegos Mediterraneos|Andorra=Estadi Nacional|Burgos=El Plantio|Cadiz=Nuevo Mirandilla|Castellon=Castalia|Ceuta=Alfonso Murube|Cordoba=Nuevo Arcangel|Eibar=Ipurua|Eldense=Nuevo Pepico Amat
Girona=Montilivi|Granada=Los Carmenes|Las Palmas=Gran Canaria|Leganes=Butarque|Mallorca=Son Moix|Real Oviedo=Carlos Tartiere|Real Sociedad B=Zubieta|Real Valladolid=Jose Zorrilla|Sabadell=Nova Creu Alta|Sporting Gijon=El Molinon
Tenerife=Heliodoro Rodriguez Lopez
Augsburg=Augsburg Arena|Bayern=Allianz Arena|Bremen=Weserstadion|Dortmund=Westfalenstadion|Elversberg=Waldstadion an der Kaiserlinde|Frankfurt=Waldstadion|Freiburg=Europa-Park Stadion|Hamburger SV=Volksparkstadion
Hoffenheim=Rhein-Neckar-Arena|Koln=Mungersdorfer Stadion|Leipzig=Red Bull Arena|Leverkusen=BayArena|M'gladbach=Borussia-Park|Mainz=Mewa Arena|Paderborn=Home Deluxe Arena|Schalke=Arena AufSchalke|Stuttgart=Neckarstadion
Union Berlin=An der Alten Forsterei|1.fc Heidenheim=Voith-Arena|1.fc K'lautern=Fritz-Walter-Stadion|1.fc Magdeburg=MDCC-Arena|1.fc Nuremberg=Max-Morlock-Stadion|Arm. Bielefeld=Bielefelder Alm|Bochum=Ruhrstadion
Darmstadt 98=Bollenfalltor|Dynamo Dresden=Rudolf-Harbig-Stadion|E. Braunschweig=Eintracht-Stadion|Energie Cottbus=Stadion der Freundschaft|Greuther Furth=Ronhof|Hannover 96=Niedersachsenstadion|Hertha=Olympiastadion
Holstein Kiel=Holstein-Stadion|Karlsruher=Wildparkstadion|Osnabruck=Bremer Brucke|ST. Pauli=Millerntor|Wolfsburg=Volkswagen Arena|1.fc Saarbrucken=Ludwigsparkstadion|Alemannia Aachen=Tivoli|F. Dusseldorf=Rheinstadion
Fortuna Koln=Sudstadion|Hansa Rostock=Ostseestadion|Ingolstadt 04=Audi-Sportpark|Jahn Regensburg=Jahnstadion|MSV Duisburg=Wedaustadion|Meppen=Hansch-Arena|Preussen Munster=Preussenstadion|Rot-Weiss Essen=Stadion an der Hafenstrasse
Verl=Sportclub Arena|Viktoria Koln=Sportpark Hohenberg|Waldhof Mannheim=Carl-Benz-Stadion|Wehen Wiesbaden=Brita-Arena|Wurzb. Kickers=Dallenberg
Atalanta=Stadio di Bergamo|Bologna=Renato Dall'Ara|Cagliari=Unipol Domus|Como=Giuseppe Sinigaglia|Fiorentina=Artemio Franchi|Frosinone=Benito Stirpe|Genoa=Luigi Ferraris|Inter=San Siro|Juventus=Allianz Stadium|Lazio=Stadio Olimpico
Lecce=Via del Mare|Milan=San Siro|Monza=Brianteo|Napoli=Diego Armando Maradona|Parma=Ennio Tardini|Roma=Stadio Olimpico|Sassuolo=Mapei Stadium|Torino=Olimpico Grande Torino|Udinese=Stadio Friuli|Venezia=Pier Luigi Penzo
Arezzo=Citta di Arezzo|Ascoli=Cino e Lillo Del Duca|Avellino=Partenio-Lombardi|Benevento=Ciro Vigorito|Carrarese=Stadio dei Marmi|Catanzaro=Nicola Ceravolo|Cesena=Dino Manuzzi|Cremonese=Giovanni Zini|Empoli=Carlo Castellani
Hellas Verona=Bentegodi|Juve Stabia=Romeo Menti|Mantova=Danilo Martelli|Modena=Alberto Braglia|Padova=Euganeo|Palermo=Renzo Barbera|Pisa=Arena Garibaldi|Sampdoria=Luigi Ferraris|Sudtirol=Stadio Druso|Vicenza=Romeo Menti
Virtus Entella=Stadio Comunale Chiavari|Carpi=Sandro Cabassi|Cittadella=Pier Cesare Tombolato|Lecco=Rigamonti-Ceppi|Novara=Silvio Piola|Pro Vercelli=Silvio Piola|Trento=Briamasco|Treviso=Omobono Tenni|Union Brescia=Mario Rigamonti
Campobasso=Nuovo Romagnoli|Forli=Tullo Morgagni|Grosseto=Carlo Zecchini|Gubbio=Pietro Barbetti|Latina=Domenico Francioni|Livorno=Armando Picchi|Perugia=Renato Curi|Pescara=Stadio Adriatico|Ravenna=Bruno Benelli|Reggiana=Mapei Stadium
Sambenedettese=Riviera delle Palme|Spezia=Alberto Picco|Torres=Vanni Sanna|Vis Pesaro=Tonino Benelli|Bari=San Nicola|Barletta=Cosimo Puttilli|Casertana=Alberto Pinto|Catania=Angelo Massimino|Cavese=Simonetta Lamberti
Cosenza=San Vito-Marulla|Crotone=Ezio Scida|Foggia=Pino Zaccheria|Monopoli=Vito Simone Veneziani|Potenza=Alfredo Viviani|Salernitana=Arechi|Savoia=Alfredo Giraud|Sorrento=Stadio Italia|Alessandria=Giuseppe Moccagatta
Piacenza=Leonardo Garilli|Triestina=Nereo Rocco|Pavia=Pietro Fortunati|Pistoiese=Marcello Melani|Pontedera=Ettore Mannucci|Pro Patria=Carlo Speroni|Pro Sesto=Breda|Varese=Franco Ossola|Lucchese=Porta Elisa|Prato=Lungobisenzio
Nuova Ternana=Libero Liberati|Siena=Artemio Franchi|Ancona=Stadio del Conero|L'aquila=Gran Sasso d'Italia|Teramo=Gaetano Bonolis|Paganese=Marcello Torre|Brindisi=Franco Fanuzzi|Fidelis Andria=Stadio degli Ulivi
Nocerina=San Francesco d'Assisi|Turris=Amerigo Liguori|Reggina=Oreste Granillo|Siracusa=Nicola De Simone|Trapani=Stadio Provinciale|Licata=Dino Liotta|Chievoverona=Aldo Olivieri|Virtus Verona=Gavagnin-Nocini
Angers=Raymond Kopa|Auxerre=Abbe-Deschamps|Brest=Francis-Le Ble|Le Havre=Stade Oceane|Le Mans=Marie-Marvingt|Lens=Bollaert-Delelis|Lille=Pierre-Mauroy|Lorient=Stade du Moustoir|Lyon=Parc OL|Marseille=Velodrome|Monaco=Louis II
Nice=Allianz Riviera|Paris FC=Jean-Bouin|Paris-SG=Parc des Princes|Rennes=Roazhon Park|Strasbourg=La Meinau|Toulouse=Le Stadium|Troyes=Stade de l'Aube|Annecy=Parc des Sports|Boulogne=Stade de la Liberation
Clermont Foot 63=Gabriel-Montpied|Dijon Fco=Gaston-Gerard|Ea Guingamp=Roudourou|Grenoble Foot 38=Stade des Alpes|Metz=Saint-Symphorien|Montpellier HSC=La Mosson|Nancy-Lorraine=Marcel-Picot|Nantes=La Beaujoire|Pau=Nouste Camp
Rodez AF=Paul-Lignon|Saint-Etienne=Geoffroy-Guichard|Sochaux=Auguste-Bonal|Stade Lavallois=Francis-Le Basser|Stade Reims=Auguste-Delaune|Usl Dunkerque=Marcel-Tribut
AZ Alkmaar=AFAS Stadion|Ado Den Haag=Bingoal Stadion|Ajax Amsterdam=Johan Cruijff Arena|Cambuur=Kooi Stadion|Excelsior=Woudestein|Feyenoord=De Kuip|Fortuna Sittard=Fortuna Sittard Stadion|Go Ahead Eagles=De Adelaarshorst
Groningen=Euroborg|Heerenveen=Abe Lenstra Stadion|NEC Nijmegen=De Goffert|PSV Eindhoven=Philips Stadion|Pec Zwolle=MAC3Park Stadion|Sparta Rotterdam=Het Kasteel|Telstar=Schoonenberg Stadion|Twente Enschede=De Grolsch Veste
Utrecht=Galgenwaard|Willem II=Koning Willem II Stadion|Almere City=Yanmar Stadion|De Graafschap=De Vijverberg|Den Bosch=De Vliert|Dordrecht=Krommedijk|Eindhoven=Jan Louwers Stadion|Emmen=De Oude Meerdijk|Heracles Almelo=Polman Stadion
MVV Maastricht=De Geusselt|Nac Breda=Rat Verlegh Stadion|RKC Waalwijk=Mandemakers Stadion|Roda JC Kerkrade=Parkstad Limburg Stadion|Top Oss=Frans Heesen Stadion|Vitesse Arnhem=GelreDome|Volendam=Kras Stadion|Vvv-Venlo=De Koel
Academico Viseu=Estadio do Fontelo|Alverca=Complexo do Alverca|Arouca=Municipal de Arouca|Benfica=Estadio da Luz|Braga=Municipal de Braga|Estoril Praia=Antonio Coimbra da Mota|Estrela Amadora=Jose Gomes|Famalicao=Municipal de Famalicao
Gil Vicente=Cidade de Barcelos|Maritimo=Estadio do Maritimo|Moreirense=Joaquim de Almeida Freitas|Nacional=Estadio da Madeira|Porto=Estadio do Dragao|Rio Ave=Estadio dos Arcos|Santa Clara=Estadio de Sao Miguel
Sporting=Jose Alvalade|Vit. Guimaraes=D. Afonso Henriques|Avs=Estadio do CD das Aves|Chaves=Manuel Branco Teixeira|Coimbra=Cidade de Coimbra|Farense=Sao Luis|Feirense=Marcolino de Castro|Leiria=Magalhaes Pessoa|Leixoes=Estadio do Mar
Penafiel=25 de Abril|Portimonense Sad=Municipal de Portimao|Tondela=Joao Cardoso|Uniao Torreense=Manuel Marques
Aberdeen=Pittodrie|Celtic=Celtic Park|Dundee=Dens Park|Dundee United=Tannadice|Falkirk=Falkirk Stadium|Hearts=Tynecastle|Hibernian=Easter Road|Kilmarnock=Rugby Park|Motherwell=Fir Park|Rangers=Ibrox|ST. Johnstone=McDiarmid Park
ST. Mirren=St Mirren Park|Arbroath=Gayfield Park|Ayr United=Somerset Park|Dunfermline=East End Park|Greenock Morton=Cappielow|Inverness CT=Caledonian Stadium|Livingston=Almondvale|Partick Thistle=Firhill|Queen's Park=Lesser Hampden
Raith Rovers=Stark's Park|Stenhousemuir=Ochilview Park|Airdrieonians=Excelsior Stadium|Alloa=Recreation Park|Cove Rangers=Balmoral Stadium|East Fife=Bayview|East Kilbride=K Park|Hamilton Acad.=New Douglas Park|Montrose=Links Park
Peterhead=Balmoor|Queen Of South=Palmerston Park|Ross County=Victoria Park|Annan=Galabank|Dumbarton=The Rock|Edinburgh City=Meadowbank|Elgin City=Borough Briggs|Forfar=Station Park|Kelty Hearts=New Central Park
Stirling Albion=Forthbank|Stranraer=Stair Park|The Spartans=Ainslie Park
Austria Vienna=Franz Horr Stadium|Grazer Ak=Liebenau|Lask=Raiffeisen Arena|Rapid Vienna=Allianz Stadion|Salzburg=Red Bull Arena|Sturm Graz=Liebenau|WSG Tirol=Tivoli Stadion|Wolfsberger=Lavanttal-Arena
Anderlecht=Lotto Park|Beveren=Freethiel|Brugge=Jan Breydel|Cercle Brugge=Jan Breydel|Genk=Cegeka Arena|Gent=Planet Group Arena|KVC Westerlo=Het Kuipje|Kortrijk=Guldensporen Stadion|Lommel=Soevereinstadion|Mechelen=Achter de Kazerne
Oh Leuven=Den Dreef|Raal Louviere=Easi Arena|Royal Antwerp=Bosuil|Royal Charleroi=Stade du Pays de Charleroi|Sint-Truidense=Stayen|Standard Liege=Sclessin|Union SG=Joseph Marien|Zulte Waregem=Regenboogstadion
CSKA Sofia=Balgarska Armia|Levski Sofia=Georgi Asparuhov|Ludogorets=Huvepharma Arena|Dinamo Zagreb=Maksimir|Hajduk Split=Poljud|Istra=Aldo Drosina|Osijek=Opus Arena|Rijeka=Rujevica|Slaven Belupo=Gradski Stadion
Banik Ostrava=Mestsky Stadion|Bohemians Prague=Dolicek|Jablonec=Strelnice|Sigma Olomouc=Andruv Stadion|Slavia Prague=Eden|Slovan Liberec=U Nisy|Sparta Praha=Letna|Teplice=Na Stinadlech|Viktoria Plzen=Doosan Arena
Aarhus GF=Ceres Park|Brondby=Brondby Stadion|Copenhagen=Parken|Horsens=Horsens Stadion|Lyngby Boldklub=Lyngby Stadion|Midtjylland=MCH Arena|Nordsjaelland=Right to Dream Park|Odense Boldklub=Odense Stadion|Randers=Randers Stadion
Silkeborg=Jysk Park|Viborg=Viborg Stadion|Flora Tallinn=A. Le Coq Arena|HJK Helsinki=Bolt Arena|Inter Turku=Veritas Stadion|Ilves Tampere=Tammela Stadion|Dinamo Tbilisi=Boris Paichadze Arena|Lincoln Red Imps=Europa Sports Park
AEK Athens=Agia Sophia Stadium|Aris Saloniki=Kleanthis Vikelidis|Atromitos Athens=Peristeri|OFI Crete=Theodoros Vardinogiannis|Olympiacos=Karaiskakis|PAOK=Toumba|Panathinaikos=Leoforos Alexandras|Volos=Panthessaliko
Debreceni VSC=Nagyerdei Stadion|Ferencvarosi TC=Groupama Arena|Kispesthonved=Bozsik Arena|MTK Budapest=Hidegkuti Nandor Stadion|Puskas Akademia=Pancho Arena|Ujpest=Szusza Ferenc Stadion|Vasas=Illovszky Rudolf Stadion
Breidablik=Kopavogsvollur|FH Hafnarfjordur=Kaplakriki|KR Reykjavik=KR-vollur|Valur Reykjavik=Hlidarendi|Beitar Jerusalem=Teddy Stadium|Hapoel Jerusalem=Teddy Stadium|H. Beer Sheva=Turner Stadium|Bnei Sakhnin=Doha Stadium
Hapoel Haifa=Sammy Ofer Stadium|Maccabi Haifa=Sammy Ofer Stadium|Hapoel Tel Aviv=Bloomfield Stadium|Maccabi Tel Aviv=Bloomfield Stadium|Maccabi Netanya=Netanya Stadium|Astana=Astana Arena|Kairat Almaty=Almaty Central Stadium
Prishtina=Fadil Vokrri Stadium|Riga=Skonto Stadium|Vaduz=Rheinpark Stadion|Sheriff Tiraspol=Sheriff Stadium|Shkendija Tetovo=Ecolog Arena|Vardar Skopje=Tose Proeski Arena|Sutjeska Niksic=Stadion kraj Bistrice
Ballymena United=The Showgrounds|Bangor=Clandeboye Park|Carrick Rangers=Taylors Avenue|Cliftonville=Solitude|Coleraine=The Showgrounds|Crusaders=Seaview|Dungannon Swifts=Stangmore Park|Glentoran=The Oval|Larne=Inver Park
Limavady United=The Showgrounds|Linfield=Windsor Park|Portadown=Shamrock Park
Aalesunds=Color Line Stadion|Bodo/glimt=Aspmyra|Brann=Brann Stadion|Fredrikstad=Fredrikstad Stadion|Hamarkameratene=Briskeby|Lillestrom=Arasen|Molde=Aker Stadion|Rosenborg=Lerkendal|Sarpsborg 08=Sarpsborg Stadion|Start=Sor Arena
Tromso Il=Alfheim|Valerenga=Intility Arena|Viking=Viking Stadion|Cracovia=Stadion Cracovii|Gornik Zabrze=Ernest Pohl Stadium|Jagiellonia=Stadion Miejski|Korona Kielce=Suzuki Arena|Lech Poznan=Stadion Poznan|Legia Warszawa=Stadion Wojska Polskiego
Motor Lublin=Arena Lublin|Pogon Szczecin=Florian Krygier Stadium|Slask Wroclaw=Stadion Wroclaw|Widzew Lodz=Stadion Widzewa|Wisla Krakow=Henryk Reyman Stadium|Wisla Plock=Orlen Stadion
Bohemian=Dalymount Park|Derry City=Brandywell|Drogheda United=Weavers Park|Dundalk=Oriel Park|Galway United=Eamonn Deacy Park|ST. Patrick's=Richmond Park|Shamrock Rovers=Tallaght Stadium|Shelbourne=Tolka Park|Sligo Rovers=The Showgrounds
Waterford=RSC|CFR Cluj=Dr. Constantin Radulescu|FCSB=Arena Nationala|Farul Constanta=Academia Hagi|Otelul Galati=Otelul Stadium|Petrolul=Ilie Oana|U Cluj=Cluj Arena|Univ. Craiova=Ion Oblemenco|Uta Arad=Francisc Neuman
Akhmat Grozny=Akhmat Arena|CSKA Moscow=VEB Arena|Dynamo Moscow=VTB Arena|KS Samara=Samara Arena|Krasnodar=Krasnodar Stadium|Lokomotiv Moscow=RZD Arena|Rostov=Rostov Arena|Rubin Kazan=Kazan Arena|Spartak Moscow=Otkritie Arena
Zenit S-Pb=Krestovsky Stadium|Partizan=Partizan Stadium|Vojvodina=Karadjordje Stadium|Radnicki Nis=Cair Stadium|Cukaricki=Banovo Brdo|Dunajska Streda=MOL Arena|Kosice=Kosicka Futbalova Arena|MSK Zilina=Pod Dubnom
Slo. Bratislava=Tehelne Pole|Spartak Trnava=Anton Malatinsky Stadium|Celje=Z'dezele|Koper=Bonifika|Maribor=Ljudski Vrt|NS Mura=Fazanerija|Olimpija=Stozice
AIK=Strawberry Arena|Brommapojkarna=Grimsta IP|Degerfors=Stora Valla|Djurgardens=Tele2 Arena|Hammarby=Tele2 Arena|Elfsborg=Boras Arena|GAIS=Gamla Ullevi|IFK Goteborg=Gamla Ullevi|Orgryte Is=Gamla Ullevi|Hacken=Bravida Arena
Halmstads=Orjans Vall|Kalmar=Guldfageln Arena|Malmo=Eleda Stadion|Mjallby Aif=Strandvallen|Sirius=Studenternas
Basel=St. Jakob-Park|Grasshoppers=Letzigrund|Lausanne-Sport=Stade de la Tuiliere|Lugano=Cornaredo|Luzern=Swissporarena|ST. Gallen=Kybunpark|Servette=Stade de Geneve|Sion=Tourbillon|Thun=Stockhorn Arena|Young Boys=Wankdorf|Zurich=Letzigrund
Besiktas=Vodafone Park|Fenerbahce=Sukru Saracoglu|Galatasaray=Rams Park|Trabzonspor=Papara Park|Kasimpasa=Recep Tayyip Erdogan|Basaksehir=Fatih Terim Stadium|Goztepe=Gursel Aksel|Caykur Rizespor=Caykur Didi Stadium
Antalyaspor=Antalya Stadium|Kocaelispor=Kocaeli Stadium|Konyaspor=Konya Stadium|Samsunspor=Samsun 19 Mayis|Genclerbirligi=Eryaman Stadium|Bursaspor=Bursa Stadium|Sivasspor=4 Eylul Stadium|Kayserispor=Kadir Has|Boluspor=Ataturk Stadium
Dynamo Kyiv=Olympic Stadium|Chornomorets=Chornomorets Stadium|Karpaty Lviv=Ukraina Stadium|Obolon Kyiv=Obolon Arena|Veres Rivne=Avanhard|Barry Town=Jenner Park|Caernarfon Town=The Oval|Connah's Quay=Deeside Stadium|Flint Town=Cae-y-Castell
Haverfordwest=Bridge Meadow|The New Saints=Park Hall|Colwyn Bay=Llanelian Road|Cardiff Met=Cyncoed Campus|Airbus UK=The Airfield|Briton Ferry=Old Road
"""

static var _by_club := {}


## The ground's name, "" if it isn't known here.
static func of(club: String) -> String:
	if _by_club.is_empty():
		for line in LIST.strip_edges().split("\n"):
			for pair in line.split("|"):
				var cut := pair.find("=")
				_by_club[Stadiums._plain(pair.substr(0, cut))] = pair.substr(cut + 1)
	var name := Stadiums._plain(club)
	if _by_club.has(name):
		return _by_club[name]
	for short in Stadiums.SHORT:      # "Man Utd", "QPR" ...
		if Stadiums._plain(short) == name:
			return String(_by_club.get(Stadiums._plain(Stadiums.SHORT[short]), ""))
	return ""
