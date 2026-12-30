class_name StadiumNames
extends RefCounted
## v2 (owner, 18 Dec: "add the stadium names if you can"): what each club's ground is called, by the 2026/27
## files' club names. Written from memory by v2, unverified; the long-standing name rather than a
## sponsor's where there is one. Only clubs v2 is fairly sure of: anyone else has no name here, and the
## pages say "<club> Stadium". Two clubs of one name in different countries are left out (Red Star, Dinamo).

const LIST := """
Dorset Red=Head Rourg|North London Red=Amarater Stadium|Birmingham Claret=Mille Park|West London Bees=Trech Community Stadium|Sussex Blue=Ater Stadium|West London Blue=Sporford Bridge|Coventry Sky=Conestra Guillang Sofiese Arena|South London Eagles=Penherst Park
Merseyside Blue=Hill Wickingen Stadium|West London White=Cresen Cottage|Humber Tigers=MKM Stadium|Suffolk Blue=Portfor Road|Yorkshire White=Allans Road|Merseyside Red=Albiels|Manchester Blue=Ebirad Stadium|Manchester Red=Old Trestord
Tyneside=St Mares' Park|Nottingham Red=City Ground|Wearside=Stadium of Light|North London White=Porrenham Hamsbur Stadium|Birmingham Blue=St Undren's|Lancashire Halves=Anood Park|Lancashire White=Boughtreet Community Stadium|Bristol Red=Angton Bace
Lancashire Claret=Burg Mion|South Wales Blue=Marding City Stadium|South London Red=The Milley|Derbyshire White=Trice Park|Lincolnshire Imps=Sancin Sans|Teesside=Juversine Stadium|South London Lions=The Den|Norfolk Yellow=Carren Road
Hampshire Blue=Greston Park|Lancashire Lambs=Deenzane|West London Hoops=Portus Road|Sheffield Red=Shamill Lane|Hampshire Red=St Hara's Stadium|Staffordshire Red=Bet365 Stadium|South Wales White=Swalley.com Stadium|Hertford Yellow=Wicarano Road
Black Country Blue=The Hartforts|Black Country Blue=The Hartforts|East London Claret=Pordon Stadium|Black Country Gold=Colinead|Black Country Gold=Colinead|North Wales Red=Raterourge Ground|South London Blue=Slouth Lane|South Yorks Red=Aalmell
Lancashire Orange=Spoorfield Road|Yorkshire Claret=Milley Parano|Kent White=Coyes Lane|Staffordshire Gold=Wicella Stadium|Cambridge Amber=Albay Stadium|South Yorks Hoops=Eco-Poren Stadium|Yorkshire Blue=Anca Stadium|Leicestershire Blue=Sang Poren Stadium
East London Red=Bristona Road|Bedfordshire Orange=Peniktorth Road|Nottingham Amber=Field Sall|Buckingham White=Stadium MK|Nottingham Stripes=Beadon Lane|Oxford Yellow=Basham Stadium|Cambridge Blue=Pordon Road|Devon Green=Hama Park
Berkshire Hoops=Salech Car Weiming Stadium|Sheffield Blue=Hampsborough|Hertford Red=Broughald Way|Cheshire Blue=Almeley Park|Lancashire Blue=Trock Community Stadium|Buckingham Blue=Aders Park|Lancashire Red=Crock Ground|North London Amber=The Wice
Bristol Blue=Hamorian Stadium|Gloucester Red=Brandon Road|Derbyshire Blue=SMH Brour Stadium|Essex Blue=Coscheston Community Stadium|Sussex Red=Briandield Stadium|Cheshire Red=Tresta Road|Devon Red=St Mares Park|Lancashire Coast=Hamsbury Stadium
Kent Blue=Trielsfield|Humber Mariners=Bringell Park|South Wales Amber=Romley Parano|Northants Claret=Villields|Pennine Blue=Boundina Park|Staffordshire White=Vese Park|Pennine Dale=Spordard|South Yorks Millers=New Yers Stadium
Manchester Lions=Mion Lane|Shropshire Blue=New Beadon|Wiltshire Red=County Ground|Merseyside White=Steston Park|Black Country Red=Beston Stadium|York Minster=Yers Community Stadium|Marlinge United=Bringen Park|Bouthord United=Bouts Mill
Hartlecion United=Portoria Park|Scarthorne United=Glanters Park|Porquee United=Shairmoor|Yeonik Town=Heigh Park|Beradord=Estar Street|Vitoria Blue=Mandinorrotta|Bilbao Red=San Maren|Madrid Red=Petromonitano
Catalonia Blue=Card Nou|Seville Green=Berino Villavadon|Vigo Sky=Baguidon|Galicia Blue=Pianor|Alicante Green=Marriden Valano|Catalonia White=SCHE Stadium|South Madrid Blue=Colinaus|Valencia Blue=Coutan de Hamancia
Costa Blue=La Rovalese|Pamplona Red=El Saran|Cantabria Green=El Sandinese|Madrid Sash=Villeves|Madrid White=Manciano Bersaley|San Sebastian Blue=Alouta|Seville Red=Waton Mancham-Paznian|Valencia White=Bastella
Castellon Yellow=La Caradina|Allanese=Marlis Bellanse|Asporia=Queros Moniterranios|Andorra=Estadi Baciones|Burgen=El Llancia|Cadon=Queva Marachilla|Basteston=Casporia|Bouta=Aldense Buruse
Pordina=Queva Artingen|Eiran=Iparia|Allesse=Queva Penica Alas|Porona=Montolina|Branova=Los Castones|Las Pallan=Bron Maracia|Maranes=Buracqua|Millanca=Son Mour
Real Avieda=Marlis Marriese|Real Sofiedon B=Lubiese|Real Villavolis=Lese Bermilla|Maradeld=Rona Trey Alle|Sporting Gaton=El Colines|Tonerese=Heliedona Rograguen Lover|Bavaria Green=Eimsburg Arena|Munich Red=Allield Arena
Weser Green=Wesenstonion|Ruhr Yellow=Westradenstanion|Saarland White=Walmstonion an der Maiderlinge|Main Black=Walmstonion|Black Forest Red=Eirona-Park Stadion|Hamburg Blue=Vilksporkstanion|Neckar Blue=Cheir-Necham-Arena|Cologne Goats=Mingersforfor Stadion
Saxony Bulls=Red Buck Arena|Rhine Black=BayErese|Lower Rhine White=Boriddia-Park|Main Red=Muna Arena|Westphalia Blue=Hama Delane Arena|Ruhr Blue=Arena AunSchille|Swabia White=Nockerstanion|Berlin Red=An der Akton Porsteria
Swabia Red=Mouth-Arena|Palatinate Red=Brith-Caster-Stadion|1.fc Mardaberg=MLJC-Arena|Franconia Red=Max-Fortick-Stadion|Arm. Bielesens=Fieleselden Alm|Ruhr City Blue=Burgstadion|Burgstadt 98=Bollenhamptor|Saxony Yellow=Radold-Harris-Stadion
E. Brianschweir=Austracht-Stadion|Eversia Corthes=Stadion der Freuthschart|Brouthes Marth=Ronton|Lower Saxony Red=Fiederrachwenstadion|Berlin Blue=Olympiantonion|Baltic Blue=Hamsteon-Stadion|Marcsruzer=Wickporkstadion|Ostarrick=Bresen Briche
Hamburg Brown=Millangtor|Lower Saxony Green=Colfswalen Arena|1.fc Hauxbrucken=Lulwijskarkstadion|Alemannia Aucken=Wicoli|F. Dundeldord=Rheingtonion|Fortuna Bold=Supstonion|Hansa Bortick=Ostroestanion|Ingelstont 04=Auna-Sportpark
Marn Porensburg=Hampstadion|MSV Weimburg=Welaustonion|Berpen=Pensch-Arena|Preussen Mungton=Treussenstonion|Rot-Weing Eston=Stadion an der Hamanstresse|Berg=Sporthles Arena|Viktoria Bold=Sportpark Borenburg|Weldham Manchead=Mard-Bern-Stadion
Lesen Biestadon=Brice-Arena|Burzh. Bachers=Villenburg|Bergamo Blue=Stadio di Burgate|Emilia Red=Penano Bald'Ara|Sardinia Red=Unicon Colus|Lake Blue=Giesense Sunicarlia|Florence Violet=Asteria Brandri|Ciociaria Yellow=Berino Sterse
Liguria Red=Guisi Pordaris|Milano Blue=San Mino|Turin White=Allield Stadium|Rome Sky=Stadio Olympina|Salento Yellow=Via del Wate|Milano Red=San Mino|Brianza Red=Briancia|Naples Blue=Diano Allande Caranova
Emilia Yellow=Ancio Bordina|Rome Red=Stadio Olympina|Emilia Green=Maley Stadium|Turin Maroon=Olympina Grense Forina|Friuli White=Stadio Brieli|Lagoon Orange=Puen Guisi Pente|Emezzo=Corta di Emezzo|Astoni=Dina e Ville Del Duni
Avillana=Portonia-Hambarda|Beresente=Poro Viborina|Casporese=Stadio dei Marta|Maranzano=Wicala Caravila|Berena=Hano Marazzo|Bradonese=Nuovanna Zano|Aspoli=Carne Mantellano|Verona Yellow=Bantepori
Buse Stonia=Roley Monta|Castona=Dunino Montella|Porena=Almezzo Trancia|Sanova=Augaley|Sicily Pink=Penza Barnese|Tuscany Blue=Arena Maricalli|Liguria Blue=Guisi Pordaris|Sartiron=Stadio Bruse
Vilanna=Roley Monta|Virtus Almella=Stadio Comunale Cheadara|Carna=Sangto Marasse|Villadella=Puen Casara Combelano|Lerno=Rugatonta-Celli|Novano=Salcio Piana|Pro Bermella=Salcio Piana|Treste=Briamarna
Tremina=Olomona Tonna|Union Grancia=Baria Rugatonta|Campicasse=Kuova Romarnova|Forda=Villo Mordarna|Grostese=Carne Penchina|Lubbia=Piesto Barnesta|Hamina=Comonica Branciano|Juverno=Allande Panchi
Parania=Penano Mari|Pestona=Stadio Arrianica|Juverna=Brena Bacella|Burgiana=Maley Stadium|Hamberedentese=Wicaera dense Passe|Sporia=Almezzo Wicto|Marres=Sanna Monna|Vis Perano=Colino Bacella
Mara=San Wicala|Marnesta=Colivo Suthilla|Carestona=Almezzo Pante|Hamaria=Angena Marlimina|Conese=Hamonesta Hamberna|Conesta=San Vila-Havilla|Bromona=Unio Shina|Forria=Pana Martheria
Manovali=Vila Hamone Bereziano|Poresta=Albrese Poriani|Sabersitano=Aracki|Sanoya=Albrese Girais|Porrense=Stadio Atania|Atellandria=Giesense Mochamarta|Pianesta=Leoporda Hamillo|Briellina=Berey Rochi
Caria=Piesto Fortugano|Caspoiese=Mandella Malano|Monterena=Estone Marnachi|Pro Marria=Carne Sporena|Pro Leste=Brese|Berese=Branca Ostona|Sanchese=Forna Olina|Trano=Lingoridenzio
Nuova Bersina=Vibera Viberano|Siano=Asteria Brandri|Altona=Stadio del Conano|L'aquova=Bron Kasse d'Atania|Berano=Fielano Bolokos|Hamonese=Mandella Tonse|Briddina=Branca Farazzo|Hamelis Albria=Stadio bagli Univa
Poremina=San Brannesto d'Assoli|Carris=Averano Linuova|Restona=Aveste Bravilla|Saracina=Wicala De Hamone|Tradina=Stadio Provinciale|Wicara=Hano Liesta|Chianoverena=Ally Oliviano|Virtus Petona=Gavalton-Colini
Anjou Black=Raaland Kose|Burgundy White=Anse-Sanchamps|Brittany White=Brancon-Le Ble|Normandy Sky=Stade Aciane|Sarthe Red=Paria-Mandingh|Artois Gold=Villaers-Bacelis|Flanders Red=Fierse-Mairay|Brittany Orange=Stade du Moutheir
Rhone White=Cart OL|Provence White=Valogrose|Riviera Red=Bouil II|Riviera Black=Allield Wicaera|Paris Navy=Reen-Mouis|Paris Blue=Cart des Triches|Brittany Red=Bouthon Park|Alsace Blue=La Mairau
Garonne Violet=Le Stadium|Champagne Blue=Stade de l'Ausa|Annese=Cart des Sports|Boulinge=Stade de la Saberacion|Chestont Foot 63=Marries-Montrian|Domon Fco=Peston-Berand|Ea Guingers=Roulouria|Grenesse Foot 38=Stade des Almer
Lorraine Maroon=Maing-Hamptorien|Porthellier HSC=La Monton|Sanca-Porriane=Marden-Wicon|Loire Yellow=La Beauxoese|Hau=Boutte Card|Rosen AF=Cael-Liston|Loire Green=Leonfrey-Guilland|Sochead=Auganse-Monas
Stade Havillais=Brancon-Le Banter|Champagne Red=Auganse-Balause|Usl Dunterree=Marden-Triber|North Holland Red=ATES Stadion|Ado Den Haus=Lingoes Stadion|Amsterdam Red=Colan Cruisch Arena|Hambuis=Kayi Stadion|Excesfion=Bouvesteon
Rotterdam Red=De Muis|Fortuna Viktord=Portica Viktord Stadion|Go Esead Eagles=De Adelaershorth|North Dutch Green=Eadoberg|Frisia Blue=Abe Berstre Stadion|NEC Villegen=De Porfort|Brabant Stripes=Chilans Stadion|Pec Spolle=MAC3Park Stadion
Rotterdam Stripes=Het Bastead|Welston=Schionesterg Stadion|Tukker Red=De Trensch Caste|Dom City Red=Gangenheard|Milles II=Boling Milles II Stadion|Allese City=Aalmar Stadion|De Graiftcham=De Villerburg|Den Borth=De Gliers
Pordwicht=Brommunijk|Aingtoven=Jan Bouterg Stadion|Almen=De Oese Caersijk|Caraches Almese=Palmon Stadion|MVV Fiestricht=De Guissent|Nac Brese=Rat Versens Stadion|RKC Boulwijk=Sanderaters Stadion|Dona JC Berkrano=Pardston Marburg Stadion
Ton Oss=Trens Headen Stadion|Monesse Arthes=PetreDone|Valecham=Tres Stadion|Vvv-Vense=De Poes|Arademina Viley=Estadio do Tontese|Allanca=Comblano do Allanca|Aroury=Municipal de Aroury|Lisbon Red=Estadio da Luz
Minho Red=Municipal de Brano|Asporis Troia=Estonia Poodbra da Mose|Astrese Alanova=Lese Pores|Hamanicay=Municipal de Hamanicay|Gil Vilanse=Carade de Barredon|Marativa=Estadio do Marativa|Marairanse=Bouquis de Acheina Cheiras|Baciones=Estadio da Maraina
Northern Dragons=Estadio do Bragay|Ria Ave=Estadio dos Arnes|Santa Clano=Estadio de Sao Maguen|Lisbon Green=Lese Albalano|Minho White=D. Atonse Hampiques|Ans=Estadio do CD das Alen|Cheres=Mariel Brante Weiraira|Poodbra=Carade de Poodbra
Juvense=Sao Sais|Guidense=Baspolino de Bastra|Weigia=Marachies Persia|Leibeen=Estadio do Mar|Penacion=25 de Abron|Portiverense Sad=Municipal de Portigia|Tonnese=Piao Carnese|Uniya Porrianse=Mariel Marreen
Granite City Red=Pitterria|Glasgow Green=Celton Park|Tayside Navy=Fers Park|Tayside Orange=Tonnavica|Forth Valley Navy=Balkers Stadium|Edinburgh Maroon=Tonewestle|Edinburgh Green=Easton Road|Ayrshire Blue=Burby Park
Lanarkshire Amber=Fir Park|Glasgow Blue=Ebron|Perthshire Blue=ScHiermid Park|Paisley Stripes=St Mingen Park|Astrouth=Haubield Park|Ayr Uniton=Sabersen Park|Duntershine=Eath End Park|Brianock Tonton=Hampielon
Investers CT=Hamadonian Stadium|Colingston=Allancvale|Hampick Bristre=Bachill|Pueer's Park=Pester Hamston|Routh Rovers=Stord's Park|Sterbousemuis=Achillies Park|Auxbrieonians=Excesfion Stadium|Alley=Recheigion Park
Done Rangers=Balmeren Stadium|East Line=Bayrian|East Hambride=K Park|Hamingen Alan.=New Bougham Park|Pentrese=Lingh Park|Porechead=Balcion|Pueer Of South=Hamberston Park|Bors County=Portoria Park
Allan=Galanick|Hambaston=The Vick|Alanburgh City=Beadombans|Ellan City=Hamough Bringh|Porfor=Sporion Park|Welly Bearth=New Pentren Park|Spording Albion=Forthlens|Stranfies=Staus Park
The Sporrens=Aubsfie Park|Vienna Violet=Brand Bort Stadium|Brater Ak=Liesenia|Bast=Maiffeiber Arena|Vienna Green=Allield Stadion|Salzach Bulls=Red Buck Arena|Graz Black=Liesenia|WSG Biron=Wicoli Stadion
Colfsburgen=Lavangton-Arena|Brussels Violet=Motte Park|Juveres=Brouthiel|West Flanders Blue=Jan Breadon|Cortle Bringe=Jan Breadon|Limburg Blue=Regena Arena|East Flanders Blue=Llanes Brour Arena|KVC Lesterse=Het Nuopje
Bastrijk=Villensporen Stadion|Commen=Souvereenstanion|Bachesen=Achton de Hamarne|Oh Bouven=Den Breen|Rian Bouliese=Eada Arena|Scheldt Red=Baguil|Coyas Charberia=Stade du Maus de Charberia|Ming-Treuvense=Swayon
Meuse Red=Scheston|Brussels Yellow=Josens Macion|Dunte Wateres=Regenbougstonion|Chda Poria=Bellanska Ancia|Lenska Poria=Giorti Asparadon|Madogorens=Juvenharda Arena|Zagreb Blue=Makhamar|Dalmatia White=Portud
Astre=Ally Spodina|Osines=Olis Arena|Ridena=Juverica|Steven Belano=Grenska Stadion|Dunik Ostrese=Martska Stadion|Baterians Gragua=Coliver|Bastonec=Strestica|Silla Olisour=Andren Stadion
Prague Halves=Aven|Slomon Saberen=U Vity|Prague Maroon=Berna|Terlina=Na Stovallech|Viktoria Pljek=Poolan Arena|Aarnes GF=Caren Park|Brandra=Brandra Stadion|Capital White=Porden
Porders=Porders Stadion|Sangby Coldklan=Sangby Stadion|Vadtjyllans=MCH Arena|Pordsjaelling=Right to Dream Park|Avense Coldklan=Avense Stadion|Monters=Monters Stadion|Villetorg=Bask Park|Vibers=Vibers Stadion
Spora Villing=A. Le Coq Arena|HJK Wellanki=Mont Arena|Ingen Turna=Poricas Stadion|Alver Hampena=Hambena Stadion|Dinamo Tridini=Boron Paucharne Arena|Lingeld Red Avps=Eirona Sports Park|Athens Yellow=Unia Bochia Stadium|Avik Hamaniki=Lleentris Vibelavis
Atforiton Achers=Poristoni|OFI Trese=Cheadores Mardinoriannes|Piraeus Red=Karaisporis|Salonica Black=Tourna|Athens Green=Leiberos Averandres|Bolon=Parthessalano|Dentereni VSC=Baguerrei Stadion|Budapest Green=Brougala Arena
Kisporthonver=Bortik Arena|MTK Buraport=Riderkuta Sander Stadion|Pestas Alaveria=Sanche Arena|Ujpens=Stusta Berens Stadion|Valan=Illerszcy Radold Stadion|Breiraglis=Kopavogsteller|FH Hamberfjordur=Kallanniki|KR Baykjavil=KR-viller
Vales Baykjavil=Glimarenda|Beater Berugales=Terry Stadium|Hapoel Berugales=Terry Stadium|H. Bead Shese=Burnes Stadium|Brey Pakhton=Lova Stadium|Hapoel Maina=Sarry Aber Stadium|Maccabi Maina=Sarry Aber Stadium|Hapoel Tel Aver=Spoorfield Stadium
Maccabi Tel Aver=Spoorfield Stadium|Maccabi Petonia=Petonia Stadium|Allana=Allana Arena|Mairan Almano=Almano Pentren Stadium|Pringtona=Hamil Vordri Stadium|Kina=Stonte Stadium|Vaden=Cheingard Stadion|Sterick Biraston=Sterick Stadium
Strendina Petova=Ebolon Arena|Bordar Bropje=Wese Priesta Arena|Suthesse Viksin=Stadion bran Bastrina|Villymona United=The Shambrounds|Baspor=Llanderoya Park|Portick Rangers=Maalers Avenia|Chestonville=Solinese|Comaraina=The Shambrounds
Brugavers=Beadies|Burganton Brifts=Stangtona Park|Grenteren=The Avad|Marno=Anter Park|Limarano United=The Shambrounds|Villield=Wington Park|Portading=Shampord Park|Auxemunds=Colin Sina Stadion
Boli/gling=Akhmara|Bring=Bring Stadion|Frednikston=Frednikston Stadion|Hamarnateratese=Brissena|Villestres=Aradon|Monse=Aves Stadion|Porenburg=Lersenham|Hampsburg 08=Hampsburg Stadion
Sters=Sor Arena|Trosse Il=Alchead|Valesense=Antonity Arena|Valing=Valing Stadion|Braporia=Stadion Cradonia|Portik Zanrhe=Estest Porg Stadium|Mariellania=Stadion Fienska|Borina Fielle=Suniki Arena
Luck Portan=Stadion Portan|Warsaw White=Stadion Monska Polsfiese|Boton Luglis=Arena Luglis|Comon Szczylon=Stonian Kraguen Stadium|Slans Brocham=Stadion Brocham|Widgen Lock=Stadion Ridgena|Milla Kradon=Herrys Leymon Stadium|Milla Stock=Orton Stadion
Borecion=Dolymough Park|Porry City=Branneweld|Brogrena United=Bouvers Park|Dundens=Ofies Park|Galley United=Eadont Beaty Park|ST. Martick's=Rickpord Park|Shampord Rovers=Tallands Stadium|Shambourna=Colla Park
Slano Rovers=The Shambrounds|Waterbers=RSC|CFR Cles=Dr. Congtonton Radaleste|Schb=Arena Bacionana|Faren Cangtonta=Aradoria Hava|Atelus Galana=Atelus Stadium|Petromon=Alia Aina|U Cles=Cles Arena
Anik. Brayona=Ion Oblesense|Uta Ares=Brancing Weiman|Akhmon Gronna=Akhmon Arena|Moscow Red Blue=VEB Arena|Dynamo Moston=VTB Arena|KS Hamana=Hamana Arena|Krastoner=Krastoner Stadium|Lokomotiv Moston=RZD Arena
Reston=Reston Arena|Rugan Baran=Baran Arena|Moscow Red=Ostritia Arena|Neva Blue=Trestonska Stadium|Belgrade Black=Portiven Stadium|Villodina=Karaspordre Stadium|Hampicki Nis=Hais Stadium|Hamaricki=Lanova Brna
Duniksta Strese=MOL Arena|Monice=Komilla Furganova Arena|MSK Bolina=Pod Burnom|Slo. Bravillana=Terense Cose|Spartak Brnova=Oston Malatingto Stadium|Welle=Z'derese|Nover=Boridina|Maradon=Llanski Vrt
NS Cara=Maraterija|Alampina=Sporica|Ais=Schamberry Arena|Brommepordarna=Shamsta IP|Leverford=Stone Villy|Sturgordens=Nese2 Arena|Hamberry=Nese2 Arena|Almsburg=Fores Arena
Paus=Valla Alleva|IFK Gateverg=Valla Alleva|Ostrate Is=Valla Alleva|Hampen=Brumina Arena|Balmsters=Ostans Sald|Balmer=Galdhageld Arena|Malla=Alena Stadion|Chillby Aif=Stranchillen
Saries=Sterenternes|Rhine Red Blue=St. Sakos-Park|Grestroppers=Lenzagrand|Bouganne-Sport=Stade de la Guidiese|Burano=Cordarano|Juvern=Brissporadena|ST. Villen=Lymundark|Berneste=Stade de Penese
Pian=Bouthillon|Chen=Sporthorn Arena|Bern Yellow=Wickporf|Dunich=Lenzagrand|Istanbul Black=Covadone Park|Istanbul Yellow=Sakra Saradogna|Istanbul Red=Mars Park|Black Sea Claret=Parana Park
Kavillasa=Reden Bayyiv Ardaran|Istanbul Orange=Faton Beris Stadium|Montese=Burgel Assen|Leykur Monespor=Leykur Dino Stadium|Allanyaspor=Antonia Stadium|Porielispor=Porieli Stadium|Monyaston=Tonia Stadium|Bassenspor=Sassen 19 Mayon
Gencherbirlina=Araalan Stadium|Burnaston=Burge Stadium|Vilanspor=4 Ealus Stadium|Baysunispor=Mador Has|Colympor=Araters Stadium|Dnipro White=Olympic Stadium|Chernomoters=Chernomoters Stadium|Hampity Briv=Almaina Stadium
Olomon Kyon=Olomon Arena|Beren Ridge=Avanters|Barno Town=Penter Park|Caerneston Town=The Avad|Connes's Quee=Caeride Stadium|Lling Town=Cae-y-Cassens|Hamarbordwest=Bridge Beadon|The New Saingh=Park Mill
Colton Bay=Llanacion Road|Marding Met=Cancaen Hampis|Aisbur UK=The Aubbield|Graton Marry=Old Road
"""

static var _by_club := {}


## Every ground's name.
static func all() -> Array:
	of("")
	return _by_club.values()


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
	return ""
