extends RefCounted
## v2 adverts for the boards (owner, 18 Dec: "some advertising can go all the way round and scroll;
## some advertisers pay more for more time or slots; use less black; on the smaller grounds which
## don't have LED make up random advertising too; for the really small grounds some is worn out or
## blank as nobody has bought any; some should be in the language of the home team"). Every name is
## made up, no real company or brand, but for the two the owner asked for (TOWN). Same fields as v2_led_boards.gd ADS, plus slots: how many
## turns it has bought (3 also goes all the way round, scrolling). Lettering has no accents: the
## boards' fonts (FONT5, FONT3) are plain capitals.

## A country's adverts and its WELCOME TO, by language.
const LOCAL := {
	"es": [
		{"name": "SOL Y MAR", "line": "VACACIONES", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun", "slots": 2},
		{"name": "CASA PEPITO", "line": "TAPAS Y VINO", "bg": [0xc8202a, 0x8e121a], "ink": 0xfff3d6, "ink2": 0xffd23a, "anim": "pizza"},
		{"name": "AUTOS RIVERO", "line": "COCHES USADOS", "bg": [0xf4c21a, 0xe0a010], "ink": 0x1a2a6c, "ink2": 0xb01020, "anim": "stripe"},
		{"name": "HELADOS LUNA", "line": "FRESCOS", "bg": [0xe0307c, 0xae2560], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bubbles"},
		{"name": "CAFE GORRION", "line": "BUENOS DIAS", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "VUELA YA", "line": "VUELOS BARATOS", "bg": [0x0c78b8, 0x095d8f], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "plane"},
		{"name": "LIBROS DUENDE", "line": "LEE MAS", "bg": [0x5a1a90, 0x461470], "ink": 0xffc040, "ink2": 0xffffff, "anim": "book"}],
	"fr": [
		{"name": "CHEZ MARGOT", "line": "BOULANGERIE", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pizza", "slots": 2},
		{"name": "VOLTIGEUR", "line": "VOITURES NEUVES", "bg": [0xf2f2f2, 0xd8dce6], "ink": 0x1c3f90, "ink2": 0xc8202a, "anim": "stripe"},
		{"name": "MER BLEUE", "line": "VACANCES", "bg": [0x18a0c8, 0x8fe0f0], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "sun"},
		{"name": "CAFE MOINEAU", "line": "BIEN CHAUD", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "LE POISSON ROSE", "line": "FRUITS DE MER", "bg": [0xd8306c, 0xa82554], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "fish"},
		{"name": "AILES D OR", "line": "VOLS PAS CHERS", "bg": [0x1c3f90, 0x153170], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "plane"},
		{"name": "SUCRE FOU", "line": "BONBONS", "bg": [0x8a1c8c, 0x6b156d], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bubbles"}],
	"de": [
		{"name": "HOPFENHOF", "line": "FRISCHES BIER", "bg": [0x2c7a3c, 0x1e5c2c], "ink": 0xffe9a0, "ink2": 0xffffff, "anim": "pint", "slots": 2},
		{"name": "BLITZMARKT", "line": "ALLES BILLIGER", "bg": [0xf4c21a, 0xe8a80c], "ink": 0xb01020, "ink2": 0x1c1c5c, "anim": "bolt"},
		{"name": "REISEWELT", "line": "URLAUB JETZT", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"},
		{"name": "KAFFEESPATZ", "line": "FRISCH GEBRUEHT", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "WURSTWUNDER", "line": "HEISS UND GUT", "bg": [0xb01824, 0x89121c], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "pizza"},
		{"name": "FLUGFUCHS", "line": "BILLIG FLIEGEN", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"},
		{"name": "RADIO KRACH", "line": "LAUTER", "bg": [0x00707a, 0x00575f], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "eq"}],
	"it": [
		{"name": "NONNA PINA", "line": "PASTA FRESCA", "bg": [0x2e9c47, 0x1f7a34], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pizza", "slots": 2},
		{"name": "VELOCINO", "line": "MOTO E SCOOTER", "bg": [0xd82028, 0xa8141c], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "stripe"},
		{"name": "MARE AZZURRO", "line": "VACANZE", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun"},
		{"name": "CAFFE PASSERO", "line": "APPENA FATTO", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "GELATI PINGUINO", "line": "TANTI GUSTI", "bg": [0xe0307c, 0xae2560], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bubbles"},
		{"name": "VOLA VIA", "line": "VOLI ECONOMICI", "bg": [0x1c3f90, 0x153170], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "plane"},
		{"name": "PESCE ALLEGRO", "line": "RISTORANTE", "bg": [0x00707a, 0x00575f], "ink": 0xffc040, "ink2": 0xffffff, "anim": "fish"}],
	"pt": [
		{"name": "PRAIA DOURADA", "line": "VIAGENS", "bg": [0x1d8fe0, 0x7fd4ff], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "sun", "slots": 2},
		{"name": "PADARIA LUZ", "line": "SEMPRE FRESCO", "bg": [0x2e9c47, 0x1f7a34], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "pizza"},
		{"name": "CAFE PARDAL", "line": "BEM QUENTE", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "PEIXE FELIZ", "line": "RESTAURANTE", "bg": [0x0c5ca8, 0x094783], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"},
		{"name": "VOA BARATO", "line": "VIAGENS", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"},
		{"name": "RADIO TROVAO", "line": "SEMPRE NO AR", "bg": [0x8a1c6c, 0x6b1554], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "eq"}],
	"nl": [
		{"name": "TULPENHUIS", "line": "BLOEMEN", "bg": [0xff7a1a, 0xe05c08], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "shine", "slots": 2},
		{"name": "FIETSKONING", "line": "FIETSEN", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xff9a3a, "anim": "stripe"},
		{"name": "KOFFIEMUS", "line": "VERS GEZET", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "VLIEGVOS", "line": "GOEDKOPE REIZEN", "bg": [0x0c78b8, 0x095d8f], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "plane"},
		{"name": "DROPKASTEEL", "line": "SNOEP", "bg": [0x2a1c6c, 0x201554], "ink": 0xffc040, "ink2": 0xffffff, "anim": "bubbles"},
		{"name": "DE BLIJE HARING", "line": "VISWINKEL", "bg": [0xb01824, 0x89121c], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "fish"}],
	"sv": [
		{"name": "FJALLSTUGAN", "line": "SEMESTER", "bg": [0x1a62b0, 0x3a8ad8], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "sun", "slots": 2},
		{"name": "KAFFEBODEN", "line": "NYMALET KAFFE", "bg": [0xf2e6c9, 0xdcc9a0], "ink": 0x6a3a1a, "ink2": 0x9b2d20, "anim": "shine"},
		{"name": "GLADA GADDAN", "line": "FISK OCH SKALDJUR", "bg": [0x0c6a70, 0x095257], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "fish"},
		{"name": "FLYGRAVEN", "line": "BILLIGA RESOR", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"},
		{"name": "GODISBERGET", "line": "LOSGODIS", "bg": [0xd8306c, 0xa82554], "ink": 0xfff07a, "ink2": 0xffffff, "anim": "bubbles"}],
	"tr": [
		{"name": "MAVI DENIZ", "line": "TATIL", "bg": [0x18a0c8, 0x8fe0f0], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "sun", "slots": 2},
		{"name": "USTA KEBAP", "line": "HER GUN TAZE", "bg": [0xc8202a, 0x8e121a], "ink": 0xfff3d6, "ink2": 0xffd23a, "anim": "pizza"},
		{"name": "SERCE KAHVE", "line": "TAZE KAHVE", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "MUTLU BALIK", "line": "DENIZ URUNLERI", "bg": [0x0c5ca8, 0x094783], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"},
		{"name": "UCAN TILKI", "line": "UCUZ BILET", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"}],
	"pl": [
		{"name": "ZLOTY KLOS", "line": "SWIEZY CHLEB", "bg": [0xf4c21a, 0xe0a010], "ink": 0x7a1a1a, "ink2": 0x4a2a12, "anim": "pizza", "slots": 2},
		{"name": "SZYBKI SKLEP", "line": "NOWE TELEFONY", "bg": [0xd82028, 0xa8141c], "ink": 0xffffff, "ink2": 0xffffff, "anim": "signal"},
		{"name": "KAWA WROBEL", "line": "GORACA KAWA", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "WESOLA RYBA", "line": "RESTAURACJA", "bg": [0x0c5ca8, 0x094783], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"},
		{"name": "LISI LOT", "line": "TANIE PODROZE", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"}],
	"da": [
		{"name": "HAVNEKROEN", "line": "GOD MAD", "bg": [0xc8202a, 0x9c141c], "ink": 0xffffff, "ink2": 0xffe08a, "anim": "pint", "slots": 2},
		{"name": "CYKELSMEDEN", "line": "NYE CYKLER", "bg": [0x2a56b8, 0x1c3f90], "ink": 0xffffff, "ink2": 0xffd23a, "anim": "stripe"},
		{"name": "KAFFESPURVEN", "line": "FRISKBRYGGET", "bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
		{"name": "DEN GLADE TORSK", "line": "FISK OG GRILL", "bg": [0x0c6a70, 0x095257], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "fish"},
		{"name": "FLYVERAEVEN", "line": "BILLIGE REJSER", "bg": [0xf26400, 0xbc4e00], "ink": 0x1c1c5c, "ink2": 0xffffff, "anim": "plane"}],
}
## More for each language (owner, 22 Dec: "if you play at home for a team in another country do the advertising boards show in their
## language instead"): a ground abroad has only its own language's adverts now, so each needs enough of them. NAME|LINE, in MORE_LOOKS'
## order; a language that isn't in LOCAL has all thirteen. Made up by Claude, without accents (Greek in Latin letters): not checked by
## anyone who speaks them.
const MORE := {
	"es": ["TALLER TORNILLO|REPARAMOS TODO", "HOLA LORO|MOVILES", "RADIO CIGARRA|SIEMPRE MUSICA", "TEBEOS DRAGON|COMICS", "GOL Y BOTAS|TIENDA DE FUTBOL", "DULCES SUENOS|CAMAS Y SOFAS", "FUENTE DEL SAPO|AGUA MINERAL", "DON CHISPAS|ELECTRICISTA", "BURBUJON|LIMONADA"],
	"fr": ["GARAGE TOURNEVIS|REPARATIONS", "ALLO PERROQUET|TELEPHONES", "RADIO CIGALE|TOUJOURS EN MUSIQUE", "LE HIBOU QUI LIT|LIBRAIRIE", "BUT ET CRAMPONS|TOUT POUR LE FOOT", "BEAUX REVES|LITS ET CANAPES", "SOURCE DU CRAPAUD|EAU MINERALE", "MONSIEUR ETINCELLE|ELECTRICIEN", "BULLE FOLLE|LIMONADE"],
	"de": ["SCHRAUBEN SEPP|AUTOREPARATUR", "HALLO PAPAGEI|HANDYS", "TROMPETEN TONI|MUSIKHAUS", "LESEEULE|BUCHHANDLUNG", "TORJUBEL|FUSSBALLSCHUHE", "TRAUMWOLKE|BETTEN UND SOFAS", "FROSCHQUELLE|MINERALWASSER", "FUNKEN FRITZ|ELEKTRIKER", "BLUBBERLING|LIMONADE"],
	"it": ["OFFICINA BULLONE|RIPARAZIONI AUTO", "PRONTO PAPPAGALLO|TELEFONI", "RADIO CICALA|SEMPRE MUSICA", "IL GUFO CHE LEGGE|LIBRERIA", "GOL E SCARPINI|TUTTO PER IL CALCIO", "SOGNI BEATI|LETTI E DIVANI", "FONTE DEL ROSPO|ACQUA MINERALE", "SIGNOR SCINTILLA|ELETTRICISTA", "BOLLICINO|LIMONATA"],
	"pt": ["OFICINA PARAFUSO|REPARAMOS CARROS", "OLA PAPAGAIO|TELEFONES", "CIGARRA MUSICAL|GUITARRAS", "CORUJA SABIDA|LIVRARIA", "BOLA E BOTAS|TUDO PARA FUTEBOL", "BONS SONHOS|CAMAS E SOFAS", "FONTE DO SAPO|AGUA MINERAL", "SENHOR FAISCA|ELETRICISTA", "BOLHINHAS|LIMONADA"],
	"nl": ["SLEUTEL SJAAK|AUTOREPARATIE", "HALLO PAPEGAAI|TELEFOONS", "RADIO KREKEL|ALTIJD MUZIEK", "DE WIJZE UIL|BOEKHANDEL", "BAL EN SCHOEN|VOETBALWINKEL", "DROOMWOLK|BEDDEN EN BANKEN", "KIKKERBRON|MINERAALWATER", "VONKEN WILLEM|ELEKTRICIEN", "BUBBELTJE|LIMONADE"],
	"sv": ["SKRUVMEKARN|BILVERKSTAD", "HALLA PAPEGOJA|TELEFONER", "RADIO SYRSAN|ALLTID MUSIK", "UGGLANS BOCKER|BOKHANDEL", "MALSKYTTEN|FOTBOLLSSKOR", "DROMMOLNET|SANGAR OCH SOFFOR", "GRODKALLAN|MINERALVATTEN", "GNISTAN GUSTAV|ELEKTRIKER", "BUBBELBJORN|LASK"],
	"tr": ["VIDA USTA|OTO TAMIR", "ALO PAPAGAN|TELEFON", "RADYO CIRCIR|HEP MUZIK", "BILGE BAYKUS|KITAP EVI", "TOP VE KRAMPON|FUTBOL MAGAZASI", "TATLI RUYA|YATAK VE KOLTUK", "KURBAGA PINARI|MADEN SUYU", "KIVILCIM AMCA|ELEKTRIKCI", "KOPUKCU|LIMONATA"],
	"pl": ["PAN SRUBKA|NAPRAWA AUT", "HALO PAPUGA|TELEFONY", "RADIO SWIERSZCZ|ZAWSZE MUZYKA", "MADRA SOWA|KSIEGARNIA", "PILKA I KORKI|SKLEP PILKARSKI", "SLODKIE SNY|LOZKA I SOFY", "ZABIE ZRODLO|WODA MINERALNA", "PAN ISKRA|ELEKTRYK", "BABELEK|LEMONIADA"],
	"da": ["SKRUE SVEND|BILVAERKSTED", "HALLO PAPEGOJE|TELEFONER", "RADIO CIKADE|ALTID MUSIK", "DEN KLOGE UGLE|BOGHANDEL", "BOLD OG STOVLER|FODBOLDBUTIK", "DROMMESKYEN|SENGE OG SOFAER", "FROKILDEN|MINERALVAND", "GNIST GUNNAR|ELEKTRIKER", "BOBLEBJORN|SODAVAND"],
	"no": ["SKRUE SVEIN|BILVERKSTED", "HALLO PAPEGOYE|TELEFONER", "RADIO SIRISS|ALLTID MUSIKK", "DEN KLOKE UGLA|BOKHANDEL", "BALL OG STOVLER|FOTBALLBUTIKK", "DROMMESKYEN|SENGER OG SOFAER", "FROSKEKILDEN|MINERALVANN", "GNIST GUNNAR|ELEKTRIKER", "BOBLEBJORN|BRUS", "KAFFESPURVEN|NYTRAKTET KAFFE", "FLYREVEN|BILLIGE REISER", "BAKER BOLLE|FERSKE BOLLER", "DEN GLADE TORSKEN|FISK OG SKALLDYR"],
	"el": ["MASTRO VIDAS|SYNERGEIO", "ELA PAPAGALE|KINITA", "RADIO TZITZIKAS|PANTA MOUSIKI", "SOFI KOUKOUVAGIA|VIVLIOPOLEIO", "GKOL KAI BALA|ATHLITIKA", "GLYKA ONEIRA|KREVATIA", "PIGI VATRACHOU|METALLIKO NERO", "KYR SPITHAS|ILEKTROLOGOS", "FOUSKALITSA|LEMONADA", "KAFES SPOURGITI|FRESKOS KAFES", "PETAEI I ALEPOU|FTHINA TAXIDIA", "FOURNOS TOU NIKOU|FRESKO PSOMI", "TO CHAROUMENO PSARI|PSAROTAVERNA"],
	"cs": ["PAN SROUBEK|AUTOSERVIS", "HALO PAPOUSEK|TELEFONY", "RADIO CVRCEK|STALE HRAJEME", "MOUDRA SOVA|KNIHKUPECTVI", "MIC A KOPACKY|FOTBALOVY OBCHOD", "SLADKE SNY|POSTELE A POHOVKY", "ZABI PRAMEN|MINERALNI VODA", "PAN JISKRA|ELEKTRIKAR", "BUBLINKA|LIMONADA", "KAVA VRABEC|CERSTVA KAVA", "LETAJICI LISKA|LEVNE LETENKY", "PEKARNA KOLACEK|CERSTVY CHLEB", "VESELA RYBA|RESTAURACE"],
	"hr": ["MAJSTOR VIJAK|AUTOSERVIS", "HALO PAPIGA|MOBITELI", "RADIO CVRCAK|UVIJEK GLAZBA", "MUDRA SOVA|KNJIZARA", "LOPTA I KOPACKE|SVE ZA NOGOMET", "SLATKI SNOVI|KREVETI I KAUCI", "ZABLJI IZVOR|MINERALNA VODA", "MAJSTOR ISKRA|ELEKTRICAR", "MJEHURIC|LIMUNADA", "KAVA VRABAC|SVJEZA KAVA", "LETECA LISICA|JEFTINI LETOVI", "PEKARA PUZIC|SVJEZI KRUH", "VESELA RIBA|RIBLJI RESTORAN"],
}
const MORE_LOOKS := [
	{"bg": [0xe8481c, 0xc03410], "ink": 0xffffff, "ink2": 0xffe04a, "anim": "car"},
	{"bg": [0x00a6b4, 0x00707a], "ink": 0xffffff, "ink2": 0xfff07a, "anim": "signal"},
	{"bg": [0x7a2ab8, 0x5a1a90], "ink": 0xffb0f0, "ink2": 0x60f0ff, "anim": "eq"},
	{"bg": [0x8c1c14, 0x6c120c], "ink": 0xffd890, "ink2": 0xffffff, "anim": "book"},
	{"bg": [0x14702c, 0x0e5820], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "ball", "slots": 3},
	{"bg": [0x3a2a8c, 0x2a1c6c], "ink": 0xc0d0ff, "ink2": 0xffe04a, "anim": "stars"},
	{"bg": [0x40b8e0, 0x1c90c0], "ink": 0x0a2a60, "ink2": 0xffffff, "anim": "drop"},
	{"bg": [0xffc800, 0xe8a80c], "ink": 0x1c1c5c, "ink2": 0xb01020, "anim": "bolt"},
	{"bg": [0x6cc820, 0x4ea010], "ink": 0x14304c, "ink2": 0xffffff, "anim": "bubbles"},
	{"bg": [0x6a3a1a, 0x522d14], "ink": 0xffe0a0, "ink2": 0xffffff, "anim": "coffee"},
	{"bg": [0x0c78b8, 0x095d8f], "ink": 0xffe04a, "ink2": 0xffffff, "anim": "plane", "slots": 2},
	{"bg": [0xb4500c, 0x8c3c08], "ink": 0xffe45a, "ink2": 0xffffff, "anim": "pizza"},
	{"bg": [0x0c5ca8, 0x094783], "ink": 0xffd23a, "ink2": 0xffffff, "anim": "fish"}]
## GOAL! on the LEDs, where the word is written without accents.
const GOAL := {"es": "GOL!", "it": "GOL!", "pt": "GOLO!", "tr": "GOL!", "pl": "GOL!", "cs": "GOL!", "hr": "GOL!", "fr": "BUT!", "de": "TOR!"}


## Every advert in a language (LOCAL's and MORE's); [] if there are none.
static func local(language: String) -> Array:
	var out: Array = LOCAL.get(language, []).duplicate()
	var more: Array = MORE.get(language, [])
	for i in more.size():
		var ad: Dictionary = MORE_LOOKS[i].duplicate()
		ad.name = String(more[i]).get_slice("|", 0)
		ad.line = String(more[i]).get_slice("|", 1)
		out.append(ad)
	return out


const WELCOME := {"en": "WELCOME TO", "es": "BIENVENIDOS A", "fr": "BIENVENUE A", "de": "WILLKOMMEN BEI", "it": "BENVENUTI A",
	"pt": "BEM-VINDOS A", "nl": "WELKOM BIJ", "sv": "VALKOMMEN TILL", "tr": "HOS GELDINIZ", "pl": "WITAMY", "da": "VELKOMMEN TIL", "no": "VELKOMMEN TIL", "el": "KALOS IRTHATE", "cs": "VITEJTE", "hr": "DOBRO DOSLI"}

## The language of a home ground, by a word in its team file's name (career, world and disk files)
## or, for a national team, its name. Countries with no adverts here get English ones.
const COUNTRY := {"spain": "es", "spanish": "es", "argentin": "es", "mexic": "es", "chile": "es", "colombia": "es", "uruguay": "es", "peru": "es",
	"paraguay": "es", "ecuador": "es", "venezuela": "es", "bolivia": "es", "costa rica": "es", "panama": "es", "honduras": "es",
	"france": "fr", "french": "fr", "senegal": "fr", "ivory coast": "fr", "mali": "fr", "monaco": "fr", "luxembourg": "fr", "germany": "de", "german": "de", "austria": "de", "liechtenstein": "de",
	"switzerland": "de", "italy": "it", "italian": "it", "san_marino": "it", "san marino": "it", "portug": "pt", "brazil": "pt", "angola": "pt", "mozambique": "pt",
	"cape verde": "pt", "netherlands": "nl", "holland": "nl", "dutch": "nl", "belgium": "nl", "sweden": "sv", "swedish": "sv", "turkey": "tr", "turkiye": "tr",
	"poland": "pl", "denmark": "da", "danish": "da", "norway": "no", "norwegian": "no", "greece": "el", "greek": "el", "cyprus": "el", "czech": "cs", "croatia": "hr", "bosnia": "hr"}

## Shops and firms round a smaller ground (printed boards), English; elsewhere LOCAL's. Bold colours all
## (owner, 18 Dec: "too light and pastally, they need to be bold colours"; then "why is the advertising always
## white text": one in white, the rest in colours).
## The first two are the owner's (18 Dec: "have some advertising for Mr EKe's Barbers on the smaller grounds and
## Arthery's Bakery ... include with the random other advertisements"): on the big grounds' boards too
## (v2_led_boards.gd ADS), and twice in the draw at a small ground.
const TOWN := [
	{"name": "MR EKE'S BARBERS", "line": "SHORT BACK AND SIDES", "bg": [0x0c3c9c, 0x0c3c9c], "ink": 0xffffff, "ink2": 0xff5a50},
	{"name": "ARTHERY'S BAKERY", "line": "BAKED THIS MORNING", "bg": [0xb4500c, 0xb4500c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "DAVES VANS", "line": "HIRE AND SALES", "bg": [0x14309c, 0x14309c], "ink": 0xffdc28, "ink2": 0xffffff},
	{"name": "THE OLD PLOUGH", "line": "FOOD ALL DAY", "bg": [0x0c7a2c, 0x0c7a2c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "HOBBS AND SON", "line": "BUTCHERS", "bg": [0xd41420, 0xd41420], "ink": 0xffffff, "ink2": 0xffe9a0},
	{"name": "QUICKFIT BLINDS", "line": "FREE QUOTES", "bg": [0xffc800, 0xffc800], "ink": 0x2a2a6c, "ink2": 0x2a2a6c},
	{"name": "TERRYS TAXIS", "line": "DAY AND NIGHT", "bg": [0x18b4e8, 0x18b4e8], "ink": 0x0a1c50, "ink2": 0x0a1c50},
	{"name": "GOLDEN COD", "line": "FISH AND CHIPS", "bg": [0x0a1c50, 0x0a1c50], "ink": 0xffc800, "ink2": 0xffffff},
	{"name": "MILLERS TYRES", "line": "", "bg": [0xf26400, 0xf26400], "ink": 0x141414, "ink2": 0x141414},
	{"name": "BRIDGE ST DIY", "line": "PAINT AND TOOLS", "bg": [0x5c1c96, 0x5c1c96], "ink": 0xb4f03c, "ink2": 0xffffff},
	{"name": "ANNS CAFE", "line": "ALL DAY BREAKFAST", "bg": [0xc8105c, 0xc8105c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "PARKER ROOFING", "line": "NO JOB TOO SMALL", "bg": [0x006a70, 0x006a70], "ink": 0xffb428, "ink2": 0xffffff},
	{"name": "MARGES HAIR", "line": "WALK IN", "bg": [0xe0189c, 0xe0189c], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "COBBLERS CORNER", "line": "BOOTS MENDED", "bg": [0x7a3c10, 0x7a3c10], "ink": 0xffd23a, "ink2": 0xffffff},
	{"name": "SPARKY STEVE", "line": "ELECTRICIAN", "bg": [0xffd800, 0xffd800], "ink": 0x141414, "ink2": 0xb01020},
	{"name": "GREEN THUMB GARDENS", "line": "PLANTS AND POTS", "bg": [0x148c34, 0x148c34], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "LEAKY LARRY", "line": "PLUMBER", "bg": [0x0c64c8, 0x0c64c8], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "THE RED BARROW", "line": "FRUIT AND VEG", "bg": [0xc81824, 0xc81824], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "PADDOCK PETS", "line": "FOOD AND HUTCHES", "bg": [0x00808c, 0x00808c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "BENSONS BINGO", "line": "EVERY FRIDAY", "bg": [0x8c14a0, 0x8c14a0], "ink": 0xffd23a, "ink2": 0xffffff},
	{"name": "CURRY COTTAGE", "line": "TAKE AWAY", "bg": [0xe87800, 0xe87800], "ink": 0x5a0a14, "ink2": 0xffffff},
	{"name": "NUTS BOLTS BITS", "line": "HARDWARE", "bg": [0x3a3a9c, 0x3a3a9c], "ink": 0xffa028, "ink2": 0xffffff},
	{"name": "WHEELERS CYCLES", "line": "REPAIRS", "bg": [0xc8e010, 0xc8e010], "ink": 0x14304c, "ink2": 0x14304c},
	{"name": "OLD MILL BAKERY", "line": "FRESH DAILY", "bg": [0x7c1c3c, 0x7c1c3c], "ink": 0xffd890, "ink2": 0xffffff},
	{"name": "HARBOUR LAUNDRY", "line": "WASH AND FOLD", "bg": [0x18a8c8, 0x18a8c8], "ink": 0x0a1c50, "ink2": 0xffffff},
	{"name": "MR TWISTER", "line": "ICE CREAM", "bg": [0xff4f8c, 0xff4f8c], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "STATION CARPETS", "line": "FITTED FREE", "bg": [0x6c0c14, 0x6c0c14], "ink": 0xffc040, "ink2": 0xffffff},
	{"name": "DUNCANS DRIVING", "line": "PASS FIRST TIME", "bg": [0xe83c14, 0xe83c14], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "THE BRASS MONKEY", "line": "LIVE MUSIC", "bg": [0x14506c, 0x14506c], "ink": 0xffc040, "ink2": 0xffffff},
	{"name": "ROOK AND CO", "line": "ACCOUNTANTS", "bg": [0x10407c, 0x10407c], "ink": 0xa0f0ff, "ink2": 0xffffff},
	{"name": "SOGGY DOGGYS", "line": "DOG GROOMING", "bg": [0x58a818, 0x58a818], "ink": 0x14143c, "ink2": 0x14143c},
	{"name": "TOP TABLE", "line": "CATERING", "bg": [0xa01464, 0xa01464], "ink": 0xa0f0ff, "ink2": 0xffffff},
	{"name": "BIG BOBS SKIPS", "line": "ANY SIZE", "bg": [0xf0b000, 0xf0b000], "ink": 0x14143c, "ink2": 0xa01010},
	{"name": "CASTLE WINDOWS", "line": "CLEANED WEEKLY", "bg": [0x2c78e0, 0x2c78e0], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "THE OAK HUT", "line": "FURNITURE", "bg": [0x0c5c34, 0x0c5c34], "ink": 0xffc040, "ink2": 0xffffff},
	{"name": "ALLOTMENT SHED", "line": "SEEDS AND TOOLS", "bg": [0x9c4c10, 0x9c4c10], "ink": 0xfff07a, "ink2": 0xffffff},	# 21 Dec (the owner: more adverts).
	{"name": "THE KINGS ARMS", "line": "SUNDAY ROAST", "bg": [0x7c1c3c, 0x7c1c3c], "ink": 0xffd890, "ink2": 0xffffff},
	{"name": "PATELS NEWS", "line": "PAPERS AND SWEETS", "bg": [0x0c3c9c, 0x0c3c9c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "ROSIES FLOWERS", "line": "WEDDINGS", "bg": [0xe0189c, 0xe0189c], "ink": 0xffffff, "ink2": 0xfff07a},
	{"name": "JACKSONS GARAGE", "line": "MOT AND SERVICE", "bg": [0xd41420, 0xd41420], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "THE CHIPPY", "line": "OPEN TIL LATE", "bg": [0x0a1c50, 0x0a1c50], "ink": 0xffc800, "ink2": 0xffffff},
	{"name": "KEN THE KEYS", "line": "LOCKSMITH", "bg": [0xf0b000, 0xf0b000], "ink": 0x14143c, "ink2": 0xa01010},
	{"name": "BRIGHT SMILES", "line": "DENTIST", "bg": [0x18b4e8, 0x18b4e8], "ink": 0x0a1c50, "ink2": 0xffffff},
	{"name": "FISHERS OPTICIANS", "line": "EYE TESTS", "bg": [0x14506c, 0x14506c], "ink": 0xffc040, "ink2": 0xffffff},
	{"name": "THE BOOK NOOK", "line": "SECOND HAND", "bg": [0x5c1c96, 0x5c1c96], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "SAMS SCOOTERS", "line": "REPAIRS", "bg": [0xe83c14, 0xe83c14], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "LUCKY STAR", "line": "CHINESE TAKE AWAY", "bg": [0xc81824, 0xc81824], "ink": 0xffd23a, "ink2": 0xffffff},
	{"name": "HOLLYS HAIR", "line": "CUT AND COLOUR", "bg": [0xc8105c, 0xc8105c], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "GLENS GARAGE", "line": "USED CARS", "bg": [0x148c34, 0x148c34], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "THE SPORTS SHED", "line": "KITS AND BOOTS", "bg": [0x10407c, 0x10407c], "ink": 0xa0f0ff, "ink2": 0xffffff},
	{"name": "RIVERSIDE VETS", "line": "OPEN SATURDAYS", "bg": [0x006a70, 0x006a70], "ink": 0xffb428, "ink2": 0xffffff},
	{"name": "PINE AND OAK", "line": "KITCHENS", "bg": [0x7a3c10, 0x7a3c10], "ink": 0xffd23a, "ink2": 0xffffff},
	{"name": "WILLOW TEA ROOMS", "line": "HOME MADE CAKES", "bg": [0x58a818, 0x58a818], "ink": 0x14143c, "ink2": 0xffffff},
	{"name": "BAXTERS BUILDERS", "line": "EXTENSIONS", "bg": [0xffc800, 0xffc800], "ink": 0x2a2a6c, "ink2": 0xa01010},
	{"name": "QUICK PRINT", "line": "SIGNS AND BANNERS", "bg": [0x2c78e0, 0x2c78e0], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "TOMS TILES", "line": "BATHROOMS", "bg": [0x00808c, 0x00808c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "THE CUE CLUB", "line": "SNOOKER AND POOL", "bg": [0x0c5c34, 0x0c5c34], "ink": 0xffc040, "ink2": 0xffffff},
	{"name": "RAJS STORES", "line": "OPEN SEVEN DAYS", "bg": [0xe87800, 0xe87800], "ink": 0x5a0a14, "ink2": 0xffffff},
	{"name": "HAPPY PAWS", "line": "KENNELS", "bg": [0x8c14a0, 0x8c14a0], "ink": 0xffd23a, "ink2": 0xffffff},
	{"name": "FERNHILL FARM", "line": "FREE RANGE EGGS", "bg": [0x9c4c10, 0x9c4c10], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "COUNTY CABS", "line": "AIRPORT RUNS", "bg": [0x141414, 0x141414], "ink": 0xffd800, "ink2": 0xffffff},
	{"name": "BELLAS PIZZA", "line": "FREE DELIVERY", "bg": [0xb01824, 0xb01824], "ink": 0xffffff, "ink2": 0xffe45a},
	{"name": "DOUG THE DECORATOR", "line": "PAINTING", "bg": [0x3a3a9c, 0x3a3a9c], "ink": 0xffa028, "ink2": 0xffffff},
	{"name": "SUNRISE GYM", "line": "JOIN NOW", "bg": [0xff4f8c, 0xff4f8c], "ink": 0xfff07a, "ink2": 0xffffff},
	{"name": "THE GREEN MAN", "line": "REAL ALE", "bg": [0x0c7a2c, 0x0c7a2c], "ink": 0xffe45a, "ink2": 0xffffff},
	{"name": "PENNYS PANTRY", "line": "DELI", "bg": [0xa01464, 0xa01464], "ink": 0xa0f0ff, "ink2": 0xffffff},
]


## An advert for a small ground's painted board: one strong colour, not shaded towards a lighter one; a white
## or cream one in its lettering's colour instead, lettered in yellow.
static func bold(ad: Dictionary) -> Dictionary:
	var out := ad.duplicate()
	var bg: int = ad.bg[0]
	if Color.hex(bg << 8 | 0xff).s < 0.5:
		bg = ad.ink
		out.ink = 0xffdc28
		out.ink2 = 0xffffff
	elif int(ad.ink) == 0xffffff and int(ad.ink2) != 0xffffff and not ad in TOWN:
		out.ink = ad.ink2   # not white lettering on every board (owner, 18 Dec): the advert's other colour
		out.ink2 = ad.ink
	out.bg = [bg, bg]
	return out


## The home ground's language from its team's spec ("file.tms:Name") or a career's country.
static func language(spec: String) -> String:
	# The file's name first; a team's own name only in a file of nations (Perugia isn't Peru).
	var file := spec.get_slice(":", 0).to_lower()
	var s := spec.get_slice(":", 1).to_lower() if file.contains("nation") else file
	for k in COUNTRY:
		if s.contains(k):
			return COUNTRY[k]
	return "en"
