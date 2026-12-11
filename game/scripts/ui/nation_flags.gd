class_name NationFlags
extends RefCounted
## v2 national flags for the International screens (andre, 11 Dec: "it's awful presentation, no
## team ratings, kits, flags"). Not in the original. Each nation's flag is drawn by v2 from a short
## recipe of simple shapes (DESIGNS), simplified where the real flag has a coat of arms or fine
## detail; a nation without a recipe gets its kit's colours in two bands (TeamFile kit).
##
## A recipe is ops separated by ";", painted in order on a W x H picture (3:2). Positions and
## sizes are fractions: x of the width, y and radii of the height.
##   h C1 C2 ...            equal horizontal stripes      hw C1:w C2:w ...  weighted
##   v C1 C2 ...            equal vertical stripes        vw C1:w ...        weighted
##   nordic BG C [INNER]    Scandinavian cross            cross C [w]        centred cross
##   saltire C [w]          diagonal cross                rect C x y w h
##   disc C cx cy r         ring C cx cy r t              star C cx cy r     five points
##   cres C BG cx cy r      crescent (a disc, then BG over it a little to the right)
##   tri C d                triangle at the hoist, d deep fly C d   the same at the fly
##   poly C x,y x,y ...     any shape                     diag C w up|down   a band corner to corner
##   ujack x y w h          the Union Flag in that box    checker C1 C2 x y w h n
## Colours: R W B N S G Y K O M Br (see COLOURS), T see-through, or #rrggbb.

## Painted at W x H, then halved with smoothing (texture()) so curves and slants are soft.
const W := 360
const H := 240
const COLOURS := {"R": Color8(0xce, 0x11, 0x26), "W": Color8(0xff, 0xff, 0xff), "B": Color8(0x00, 0x52, 0xb4),
	"N": Color8(0x01, 0x21, 0x69), "S": Color8(0x75, 0xaa, 0xdb), "G": Color8(0x00, 0x8c, 0x45), "Y": Color8(0xfc, 0xd1, 0x16),
	"K": Color8(0x10, 0x10, 0x10), "O": Color8(0xff, 0x82, 0x00), "M": Color8(0x8d, 0x1b, 0x3d), "Br": Color8(0x8b, 0x5a, 0x2b),
	"T": Color(0, 0, 0, 0)}

const DESIGNS := {
	"Afghanistan": "v K R G; disc W .5 .5 .16; disc R .5 .5 .11",
	"Albania": "h R; poly K .5,.18 .62,.35 .6,.62 .5,.82 .4,.62 .38,.35",
	"Algeria": "v G W; cres R W .52 .5 .24; star R .6 .5 .1",
	"American Samoa": "h N; fly R .75; fly W .68",
	"Andorra": "v B Y R; rect Br .44 .38 .12 .24",
	"Angola": "h R K; star Y .5 .5 .16",
	"Anguilla": "h N; ujack 0 0 .5 .5; disc W .75 .5 .17",
	"Antigua and Barbuda": "h R; poly K 0,0 1,0 .5,1; poly B .2,.5 .8,.5 .65,.8 .35,.8; disc Y .5 .32 .1",
	"Argentina": "h S W S; disc Y .5 .5 .1",
	"Armenia": "h R B O",
	"Aruba": "hw B:12 Y:1 B:1 Y:1 B:3; star R .18 .25 .12",
	"Australia": "h N; ujack 0 0 .5 .5; star W .25 .76 .13; star W .75 .25 .07; star W .86 .52 .07; star W .65 .5 .07; star W .75 .82 .08",
	"Austria": "h R W R",
	"Azerbaijan": "h S R G; cres W R .48 .5 .13; star W .56 .5 .05",
	"Bahamas": "h S Y S; tri K .42",
	"Bahrain": "vw W:1 R:3",
	"Bangladesh": "h G; disc R .45 .5 .3",
	"Barbados": "v B Y B; poly K .45,.3 .55,.3 .53,.72 .47,.72",
	"Belarus": "hw R:2 G:1; rect W 0 0 .12 1; rect R .035 0 .05 1",
	"Belgium": "v K Y R",
	"Belize": "hw R:1 B:8 R:1; disc W .5 .5 .32",
	"Benin": "vw G:2 Y:3; rect R .4 .5 .6 .5",
	"Bermuda": "h R; ujack 0 0 .5 .5; rect W .68 .35 .14 .3",
	"Bhutan": "h O; poly Y 0,0 1,0 0,1; disc W .5 .5 .16",
	"Bolivia": "h R Y G",
	"Bosnia-Herzegovina": "h B; poly Y .28,0 .78,0 .78,1",
	"Botswana": "hw S:9 W:1 K:4 W:1 S:9",
	"Brazil": "h G; poly Y .5,.1 .92,.5 .5,.9 .08,.5; disc N .5 .5 .22",
	"British Virgin Is.": "h N; ujack 0 0 .5 .5; rect G .66 .3 .16 .36",
	"Brunei": "h Y; diag W .14 down; diag K .08 down; disc R .5 .5 .15",
	"Bulgaria": "h W G R",
	"Burkina Faso": "h R G; star Y .5 .5 .17",
	"Burundi": "h R; poly G 0,0 .5,.5 0,1; poly G 1,0 .5,.5 1,1; saltire W .1; disc W .5 .5 .28; star R .5 .5 .09",
	"Cambodia": "hw B:1 R:2 B:1; rect W .36 .36 .28 .28",
	"Cameroon": "v G R Y; star Y .5 .5 .12",
	"Canada": "vw R:1 W:2 R:1; poly R .5,.18 .57,.36 .66,.32 .62,.55 .72,.5 .66,.66 .53,.66 .53,.82 .47,.82 .47,.66 .34,.66 .28,.5 .38,.55 .34,.32 .43,.36",
	"Cape Verde": "hw B:6 W:1 R:1 W:1 B:3; ring Y .38 .62 .2 .03",
	"Cayman Islands": "h N; ujack 0 0 .5 .5; disc W .74 .5 .16",
	"Central African Rep": "h B W G Y; rect R .44 0 .12 1; star Y .14 .12 .09",
	"Chad": "v N Y R",
	"Chile": "hw W:1 R:1; rect B 0 0 .33 .5; star W .165 .25 .12",
	"China": "h R; star Y .17 .27 .16; star Y .33 .1 .05; star Y .4 .2 .05; star Y .4 .36 .05; star Y .33 .46 .05",
	"Colombia": "hw Y:2 B:1 R:1",
	"Comoros": "h Y W R B; tri G .42; cres W G .14 .5 .16",
	"Congo": "h R; poly G 0,0 .7,0 0,1; poly Y .7,0 1,0 .3,1 0,1",
	"Cook Islands": "h N; ujack 0 0 .5 .5; ring W .75 .5 .24 .04",
	"Costa Rica": "hw B:1 W:1 R:2 W:1 B:1",
	"Croatia": "h R W B; checker R W .4 .22 .2 .45 5",
	"Cuba": "h B W B W B; tri R .45; star W .14 .5 .11",
	"Curacao": "hw B:5 Y:1 B:2; star W .15 .2 .08; star W .26 .36 .06",
	"Cyprus": "h W; poly O .3,.42 .55,.3 .72,.33 .6,.45 .4,.52",
	"Czechia": "hw W:1 R:1; tri B .5",
	"DR Congo": "h S; diag Y .2 up; diag R .14 up; star Y .14 .2 .12",
	"Denmark": "nordic R W",
	"Djibouti": "hw S:1 G:1; tri W .45; star R .14 .5 .09",
	"Dominica": "h G; cross Y .14; cross K .1; cross W .05; disc R .5 .5 .2",
	"Dominican Republic": "h B; rect R .5 0 .5 .5; rect R 0 .5 .5 .5; cross W .14",
	"Ecuador": "hw Y:2 B:1 R:1; disc Br .5 .45 .1",
	"Egypt": "h R W K; rect Y .46 .4 .08 .2",
	"El Salvador": "h B W B; disc G .5 .5 .09",
	"England": "h W; cross R .2",
	"Equatorial Guinea": "h G W R; tri B .26",
	"Eritrea": "hw G:1 B:1; poly R 0,0 1,.5 0,1; disc Y .24 .5 .12",
	"Estonia": "h B K W",
	"Eswatini": "hw B:3 Y:1 R:6 Y:1 B:3; poly W .3,.5 .5,.4 .7,.5 .5,.6; poly K .5,.4 .7,.5 .5,.6",
	"Ethiopia": "h G Y R; disc B .5 .5 .2; star Y .5 .5 .13",
	"Faroe Islands": "nordic W B R",
	"Fiji": "h S; ujack 0 0 .5 .5; rect W .66 .3 .18 .4; rect R .66 .3 .18 .1",
	"Finland": "nordic W #003580",
	"France": "v #002395 W #ed2939",
	"Gabon": "h G Y B",
	"Gambia": "hw R:6 W:1 B:4 W:1 G:6",
	"Georgia": "h W; cross R .16; cross R .06",
	"Germany": "h K #dd0000 #ffce00",
	"Ghana": "h R Y G; star K .5 .5 .16",
	"Gibraltar": "hw W:2 R:1; rect R .42 .2 .16 .35",
	"Greece": "h #0d5eaf W #0d5eaf W #0d5eaf W #0d5eaf W #0d5eaf; rect #0d5eaf 0 0 .37 .556; rect W .15 0 .07 .556; rect W 0 .222 .37 .111",
	"Grenada": "h R; rect Y .1 .15 .8 .7; poly G .1,.15 .5,.5 .1,.85; poly G .9,.15 .5,.5 .9,.85; disc R .5 .5 .1",
	"Guam": "h N; rect R 0 0 1 .06; rect R 0 .94 1 .06; poly S .5,.22 .66,.5 .5,.78 .34,.5",
	"Guatemala": "v S W S; disc G .5 .5 .1",
	"Guinea": "v R Y G",
	"Guinea-Bissau": "hw Y:1 G:1; rect R 0 0 .33 1; star K .165 .5 .13",
	"Guyana": "h G; tri W 1; tri Y .94; tri K .5; tri R .46",
	"Haiti": "h B R; rect W .38 .35 .24 .3",
	"Honduras": "h B W B; star B .5 .5 .08",
	"Hong Kong": "h #de2910; star W .5 .5 .3",
	"Hungary": "h R W G",
	"Iceland": "nordic #02529c W R",
	"India": "h #ff9933 W #138808; ring N .5 .5 .13 .025",
	"Indonesia": "h R W",
	"Iran": "h #239f40 W #da0000; disc R .5 .5 .1",
	"Iraq": "h R W K; rect G .35 .42 .3 .16",
	"Israel": "hw W:1 B:1 W:5 B:1 W:1; poly B .5,.3 .62,.6 .38,.6; poly B .5,.7 .62,.4 .38,.4; poly W .5,.37 .57,.56 .43,.56; poly W .5,.63 .57,.44 .43,.44",
	"Italy": "v #009246 W #ce2b37",
	"Ivory Coast": "v O W G",
	"Jamaica": "h G; poly K 0,0 .5,.5 0,1; poly K 1,0 .5,.5 1,1; saltire Y .1",
	"Japan": "h W; disc #bc002d .5 .5 .3",
	"Jordan": "h K W G; tri R .5; star W .17 .5 .07",
	"Kazakhstan": "h #00afca; disc Y .5 .45 .18; rect Y .05 0 .05 1",
	"Kenya": "hw K:6 W:1 R:6 W:1 G:6; poly R .5,.12 .58,.5 .5,.88 .42,.5",
	"Kosovo": "h #244aa5; poly #d0a650 .34,.42 .6,.34 .66,.58 .42,.66",
	"Kuwait": "h G W R; poly K 0,0 .25,.33 .25,.67 0,1",
	"Kyrgyzstan": "h R; disc Y .5 .5 .26; disc R .5 .5 .15",
	"Laos": "hw R:1 B:2 R:1; disc W .5 .5 .2",
	"Latvia": "hw #9e3039:2 W:1 #9e3039:2",
	"Lebanon": "hw R:1 W:2 R:1; poly G .5,.3 .63,.66 .37,.66",
	"Lesotho": "h B W G; rect K .46 .4 .08 .2",
	"Liberia": "h R W R W R W R W R W R; rect N 0 0 .4 .455; star W .2 .23 .15",
	"Libya": "hw R:1 K:2 G:1; cres W K .47 .5 .15; star W .57 .5 .07",
	"Liechtenstein": "h B R; rect Y .15 .15 .12 .2",
	"Lithuania": "h Y G R",
	"Luxembourg": "h R W S",
	"Macau": "h G; disc W .5 .58 .2; star Y .5 .25 .1",
	"Madagascar": "hw R:1 G:1; rect W 0 0 .33 1",
	"Malawi": "h K R G; disc R .5 .17 .12",
	"Malaysia": "h R W R W R W R W R W R W R W; rect N 0 0 .5 .57; cres Y N .2 .28 .18; star Y .34 .28 .11",
	"Maldives": "h R; rect G .2 .2 .6 .6; cres W G .55 .5 .2",
	"Mali": "v G Y R",
	"Malta": "v W R; rect #999999 .1 .1 .1 .15",
	"Mauritania": "h G; rect R 0 0 1 .15; rect R 0 .85 1 .15; cres Y G .5 .58 .2; star Y .5 .35 .08",
	"Mauritius": "h R B Y G",
	"Mexico": "v #006847 W #ce1126; disc Br .5 .5 .11",
	"Moldova": "v B Y R; rect Br .44 .38 .12 .24",
	"Mongolia": "v R B R; rect Y .1 .2 .12 .6",
	"Montenegro": "h Y; rect R .05 .07 .9 .86; disc Y .5 .5 .2",
	"Montserrat": "h N; ujack 0 0 .5 .5; disc S .74 .5 .17",
	"Morocco": "h #c1272d; star #006233 .5 .5 .22",
	"Mozambique": "hw G:5 W:1 K:5 W:1 Y:5; tri R .4; star Y .14 .5 .1",
	"Myanmar": "h Y G R; star W .5 .55 .3",
	"Namibia": "h G; poly B 0,0 1,0 0,1; diag W .2 up; diag R .14 up; star Y .17 .2 .1",
	"Nepal": "h T; poly B 0,0 .75,.47 .4,.47 .75,1 0,1; poly R .04,.07 .62,.44 .3,.44 .62,.95 .04,.95",
	"Netherlands": "h #ae1c28 W #21468b",
	"New Caledonia": "h B R G; disc Y .36 .5 .3",
	"New Zealand": "h N; ujack 0 0 .5 .5; star R .75 .24 .08; star R .66 .5 .07; star R .86 .44 .07; star R .75 .8 .08",
	"Nicaragua": "h B W B; disc Y .5 .5 .09",
	"Niger": "h O W G; disc O .5 .5 .12",
	"Nigeria": "v G W G",
	"North Korea": "hw B:4 W:1 R:12 W:1 B:4; disc W .35 .5 .2; star R .35 .5 .18",
	"North Macedonia": "h R; saltire Y .08; cross Y .1; disc Y .5 .5 .16",
	"Northern Ireland": "h W; cross R .16; star W .5 .5 .2; rect R .46 .42 .08 .16",
	"Norway": "nordic R W N",
	"Oman": "h W R G; rect R 0 0 .25 1",
	"Pakistan": "vw W:1 #01411c:3; cres W #01411c .62 .5 .26; star W .7 .4 .08",
	"Palestine": "h K W G; tri R .36",
	"Panama": "h W; rect R .5 0 .5 .5; rect B 0 .5 .5 .5; star B .25 .25 .1; star R .75 .75 .1",
	"Papua New Guinea": "h R; poly K 0,0 1,1 0,1; star W .25 .68 .06; star W .15 .5 .05; star W .35 .5 .05; poly Y .6,.2 .8,.3 .7,.42",
	"Paraguay": "h R W B; ring B .5 .5 .1 .02",
	"Peru": "v R W R",
	"Philippines": "h B R; tri W .45; disc Y .15 .5 .09",
	"Poland": "h W #dc143c",
	"Portugal": "vw #006600:2 #ff0000:3; disc Y .4 .5 .2; disc R .4 .5 .13",
	"Puerto Rico": "h R W R W R; tri B .45; star W .15 .5 .11",
	"Qatar": "vw W:1 #8a1538:3",
	"Rep. of Ireland": "v #169b62 W #ff883e",
	"Romania": "v #002b7f #fcd116 #ce1126",
	"Russia": "h W #0039a6 #d52b1e",
	"Rwanda": "hw S:2 Y:1 G:1; disc Y .83 .25 .1",
	"Samoa": "h R; rect B 0 0 .5 .5; star W .25 .15 .06; star W .15 .3 .06; star W .33 .3 .06; star W .25 .42 .07",
	"San Marino": "h W S; disc Y .5 .5 .11",
	"Sao Tome": "hw G:1 Y:1.5 G:1; tri R .3; star K .5 .5 .1; star K .72 .5 .1",
	"Saudi Arabia": "h #006c35; rect W .25 .35 .5 .12; rect W .3 .62 .4 .05",
	"Scotland": "h #005eb8; saltire W .12",
	"Senegal": "v G Y R; star G .5 .5 .14",
	"Serbia": "h #c6363c #0c4076 W; rect #c6363c .24 .28 .12 .4",
	"Seychelles": "h G; poly B 0,1 0,0 .33,0; poly Y 0,1 .33,0 .67,0; poly R 0,1 .67,0 1,0 1,.33; poly W 0,1 1,.33 1,.67",
	"Sierra Leone": "h #1eb53a W #0072c6",
	"Singapore": "hw R:1 W:1; cres W R .2 .25 .15; star W .3 .25 .05",
	"Slovakia": "h W B R; poly R .2,.25 .38,.25 .38,.6 .29,.75 .2,.6",
	"Slovenia": "h W B R; poly B .2,.15 .35,.15 .35,.45 .275,.55 .2,.45",
	"Solomon Islands": "h G; poly B 0,0 1,0 0,1; diag Y .07 up; star W .15 .2 .05; star W .3 .2 .05",
	"Somalia": "h S; star W .5 .5 .22",
	"South Africa": "hw R:5 W:1 G:3 W:1 B:5; poly W 0,0 .45,.4 .45,.6 0,1; poly G 0,.07 .4,.44 .4,.56 0,.93; poly Y 0,.2 .3,.5 0,.8; poly K 0,.26 .24,.5 0,.74",
	"South Korea": "h W; disc #cd2e3a .5 .5 .2; disc #0047a0 .5 .6 .12; rect K .15 .15 .1 .1; rect K .75 .75 .1 .1; rect K .75 .15 .1 .1; rect K .15 .75 .1 .1",
	"South Sudan": "hw K:3 W:1 R:3 W:1 G:3; tri B .4; star Y .13 .5 .1",
	"Spain": "hw #aa151b:1 #f1bf00:2 #aa151b:1",
	"Sri Lanka": "h Y; rect G .04 .06 .12 .88; rect O .16 .06 .12 .88; rect M .32 .06 .64 .88; rect Y .55 .32 .2 .36",
	"St Kitts and Nevis": "h R; poly G 0,0 1,0 0,1; diag Y .16 up; diag K .11 up; star W .36 .6 .06; star W .64 .4 .06",
	"St Lucia": "h S; poly W .5,.1 .76,.9 .24,.9; poly K .5,.2 .7,.9 .3,.9; poly Y .5,.5 .76,.9 .24,.9",
	"St Vincent": "vw B:1 Y:2 G:1; poly G .42,.42 .5,.32 .58,.42 .5,.52",
	"Sudan": "h R W K; tri G .35",
	"Suriname": "hw G:2 W:1 R:4 W:1 G:2; star Y .5 .5 .17",
	"Sweden": "nordic #006aa7 #fecc00",
	"Switzerland": "h #da291c; rect W .42 .2 .16 .6; rect W .29 .4 .42 .2",
	"Syria": "h R W K; star G .36 .5 .08; star G .64 .5 .08",
	"Tahiti": "hw R:1 W:2 R:1; disc Y .5 .5 .15",
	"Taiwan": "h R; rect N 0 0 .5 .5; disc W .25 .25 .13",
	"Tajikistan": "hw R:2 W:3 G:2; rect Y .45 .4 .1 .16",
	"Tanzania": "h G; poly B 1,0 1,1 0,1; diag Y .2 up; diag K .14 up",
	"Thailand": "hw #a51931:1 W:1 #2d2a4a:2 W:1 #a51931:1",
	"Timor-Leste": "h R; tri Y .5; tri K .33; star W .12 .5 .08",
	"Togo": "h G Y G Y G; rect R 0 0 .4 .6; star W .2 .3 .13",
	"Tonga": "h R; rect W 0 0 .4 .5; rect R .17 .1 .06 .3; rect R .1 .22 .2 .07",
	"Trinidad and Tobago": "h R; diag W .2 down; diag K .14 down",
	"Tunisia": "h #e70013; disc W .5 .5 .25; cres #e70013 W .52 .5 .18; star #e70013 .57 .5 .08",
	"Turkey": "h #e30a17; cres W #e30a17 .38 .5 .25; star W .56 .5 .1",
	"Turkmenistan": "h G; rect M .15 0 .15 1; cres W G .42 .25 .1",
	"Turks and Caicos": "h N; ujack 0 0 .5 .5; poly Y .66,.3 .84,.3 .84,.6 .75,.72 .66,.6",
	"UAE": "h #00732f W K; rect R 0 0 .25 1",
	"US Virgin Islands": "h W; poly Y .4,.3 .6,.3 .5,.7",
	"USA": "h #b22234 W #b22234 W #b22234 W #b22234 W #b22234 W #b22234 W #b22234; rect #3c3b6e 0 0 .4 .54",
	"Uganda": "h K Y R K Y R; disc W .5 .5 .2",
	"Ukraine": "h #0057b7 #ffd700",
	"Uruguay": "h W S W S W S W S W; rect W 0 0 .4 .555; disc Y .2 .28 .13",
	"Uzbekistan": "hw S:10 R:1 W:10 R:1 G:10; cres W S .15 .17 .1",
	"Vanuatu": "hw R:1 G:1; rect Y 0 .45 1 .1; poly Y 0,-.05 .45,.5 0,1.05; poly K 0,.08 .38,.5 0,.92",
	"Venezuela": "h Y B R; ring W .5 .55 .15 .02",
	"Vietnam": "h #da251d; star Y .5 .5 .3",
	"Wales": "hw W:1 #00b140:1; poly #c8102e .28,.32 .72,.32 .78,.55 .5,.76 .22,.55",
	"Yemen": "h R W K",
	"Zambia": "h #198a00; rect R .7 .5 .1 .5; rect K .8 .5 .1 .5; rect O .9 .5 .1 .5; poly O .78,.15 .92,.15 .85,.35",
	"Zimbabwe": "h G Y R K R Y G; tri K .47; tri W .44; star R .15 .5 .1",
}

static var _cache := {}


## The flag of `nation` (a nation's name as the tournaments have it), or for a name without a
## recipe two bands of `fallback` (main, second kit colour).
static func texture(nation: String, fallback := [Color.GRAY, Color.WHITE]) -> Texture2D:
	var key := nation if DESIGNS.has(nation) else "%s|%s|%s" % [nation, fallback[0].to_html(), fallback[1].to_html()]
	if not _cache.has(key):
		var recipe: String = DESIGNS.get(nation, "h %s %s" % ["#" + Color(fallback[0]).to_html(false), "#" + Color(fallback[1]).to_html(false)])
		var img := draw(recipe)
		img.resize(W / 2, H / 2, Image.INTERPOLATE_CUBIC)
		img.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


static func has_design(nation: String) -> bool:
	return DESIGNS.has(nation)


static func _c(s: String) -> Color:
	if COLOURS.has(s):
		return COLOURS[s]
	return Color.html(s) if Color.html_is_valid(s) else Color.MAGENTA


## The picture for a recipe (see the top).
static func draw(recipe: String) -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for op in recipe.split(";"):
		var a := Array(op.strip_edges().split(" ", false))
		if a.is_empty():
			continue
		var k: String = a.pop_front()
		match k:
			"h", "v", "hw", "vw":
				var parts := []
				var total := 0.0
				for s in a:
					var w := 1.0
					var name: String = s
					if k.ends_with("w") and ":" in s:
						name = s.get_slice(":", 0)
						w = float(s.get_slice(":", 1))
					parts.append([name, w])
					total += w
				var at := 0.0
				var span := float(H if k.begins_with("h") else W)
				for p in parts:
					var from := roundi(at / total * span)
					at += float(p[1])
					var to := roundi(at / total * span)
					var r := Rect2i(0, from, W, to - from) if k.begins_with("h") else Rect2i(from, 0, to - from, H)
					img.fill_rect(r, _c(p[0]))
			"rect":
				img.fill_rect(Rect2i(roundi(float(a[1]) * W), roundi(float(a[2]) * H), roundi(float(a[3]) * W), roundi(float(a[4]) * H)), _c(a[0]))
			"nordic":
				img.fill(_c(a[0]))
				var cx := 0.375 * W
				img.fill_rect(Rect2i(roundi(cx - 0.125 * H), 0, roundi(0.25 * H), H), _c(a[1]))
				img.fill_rect(Rect2i(0, roundi(0.375 * H), W, roundi(0.25 * H)), _c(a[1]))
				if a.size() > 2:
					img.fill_rect(Rect2i(roundi(cx - 0.0625 * H), 0, roundi(0.125 * H), H), _c(a[2]))
					img.fill_rect(Rect2i(0, roundi(0.4375 * H), W, roundi(0.125 * H)), _c(a[2]))
			"cross":
				var w := float(a[1]) if a.size() > 1 else 0.2
				img.fill_rect(Rect2i(roundi(W / 2.0 - w * H / 2.0), 0, roundi(w * H), H), _c(a[0]))
				img.fill_rect(Rect2i(0, roundi(H / 2.0 - w * H / 2.0), W, roundi(w * H)), _c(a[0]))
			"saltire":
				var w := (float(a[1]) if a.size() > 1 else 0.12) * H
				_poly(img, _c(a[0]), _band(Vector2(0, 0), Vector2(W, H), w))
				_poly(img, _c(a[0]), _band(Vector2(0, H), Vector2(W, 0), w))
			"diag":
				var w := float(a[1]) * H
				var up: bool = a.size() < 3 or a[2] == "up"
				_poly(img, _c(a[0]), _band(Vector2(0, H), Vector2(W, 0), w) if up else _band(Vector2(0, 0), Vector2(W, H), w))
			"disc":
				var c := Vector2(float(a[1]) * W, float(a[2]) * H)
				_round(img, _c(a[0]), c, float(a[3]) * H)
			"ring":
				var c := Vector2(float(a[1]) * W, float(a[2]) * H)
				var r := float(a[3]) * H
				var t := float(a[4]) * H
				_round(img, _c(a[0]), c, r + t, c, r - t)
			"cres":
				var c := Vector2(float(a[2]) * W, float(a[3]) * H)
				var r := float(a[4]) * H
				_round(img, _c(a[0]), c, r, c + Vector2(r * 0.3, 0), r * 0.8)
			"star":
				var c := Vector2(float(a[1]) * W, float(a[2]) * H)
				var r := float(a[3]) * H
				var pts := PackedVector2Array()
				for i in 10:
					var ang := -PI / 2 + i * PI / 5
					pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.4))
				_poly(img, _c(a[0]), pts)
			"tri":
				_poly(img, _c(a[0]), PackedVector2Array([Vector2(0, 0), Vector2(float(a[1]) * W, H / 2.0), Vector2(0, H)]))
			"fly":
				_poly(img, _c(a[0]), PackedVector2Array([Vector2(W, 0), Vector2(W - float(a[1]) * W, H / 2.0), Vector2(W, H)]))
			"poly":
				var pts := PackedVector2Array()
				for s in a.slice(1):
					pts.append(Vector2(float(s.get_slice(",", 0)) * W, float(s.get_slice(",", 1)) * H))
				_poly(img, _c(a[0]), pts)
			"checker":
				var x0 := float(a[2]) * W
				var y0 := float(a[3]) * H
				var cw := float(a[4]) * W
				var ch := float(a[5]) * H
				var n := int(a[6])
				for j in n:
					for i in n:
						img.fill_rect(Rect2i(roundi(x0 + i * cw / n), roundi(y0 + j * ch / n), ceili(cw / n), ceili(ch / n)), _c(a[0] if (i + j) % 2 == 0 else a[1]))
			"ujack":
				_union(img, Rect2(float(a[0]) * W, float(a[1]) * H, float(a[2]) * W, float(a[3]) * H))
	return img


## A band of half-width hw along the line through a and b, running past the picture's edges.
static func _band(a: Vector2, b: Vector2, hw: float) -> PackedVector2Array:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * hw
	var far := d * (W + H)
	return PackedVector2Array([a - far + n, b + far + n, b + far - n, a - far - n])


## Fills the pixels whose centres lie between x0 and x1 on row y, within the clip's columns.
static func _span(img: Image, c: Color, y: int, x0: float, x1: float, clip: Rect2) -> void:
	var from := maxi(ceili(x0 - 0.5), int(clip.position.x))
	var to := mini(ceili(x1 - 0.5), int(clip.end.x))
	if to > from:
		img.fill_rect(Rect2i(from, y, to - from, 1), c)


## A polygon, filled row by row (even-odd), inside clip (the whole picture if none).
static func _poly(img: Image, c: Color, pts: PackedVector2Array, clip := Rect2(0, 0, W, H)) -> void:
	clip = clip.intersection(Rect2(0, 0, W, H))
	var lo := INF
	var hi := -INF
	for p in pts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	for y in range(maxi(floori(lo), int(clip.position.y)), mini(ceili(hi), int(clip.end.y))):
		var yc := y + 0.5
		var xs := []
		for k in pts.size():
			var p := pts[k]
			var q := pts[(k + 1) % pts.size()]
			if (p.y <= yc) != (q.y <= yc):
				xs.append(p.x + (yc - p.y) * (q.x - p.x) / (q.y - p.y))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			_span(img, c, y, xs[k], xs[k + 1], clip)


## A disc of radius r at c, less (if r2 > 0) the disc of radius r2 at c2: discs, rings, crescents.
static func _round(img: Image, col: Color, c: Vector2, r: float, c2 := Vector2.ZERO, r2 := 0.0) -> void:
	var full := Rect2(0, 0, W, H)
	for y in range(maxi(floori(c.y - r), 0), mini(ceili(c.y + r), H)):
		var yc := y + 0.5
		var dy := yc - c.y
		if absf(dy) >= r:
			continue
		var dx := sqrt(r * r - dy * dy)
		var x0 := c.x - dx
		var x1 := c.x + dx
		var dy2 := yc - c2.y
		if r2 <= 0.0 or absf(dy2) >= r2:
			_span(img, col, y, x0, x1, full)
			continue
		var dx2 := sqrt(r2 * r2 - dy2 * dy2)
		_span(img, col, y, x0, minf(x1, c2.x - dx2), full)
		_span(img, col, y, maxf(x0, c2.x + dx2), x1, full)


## The Union Flag in box r (Australia, New Zealand and the territories' cantons).
static func _union(img: Image, r: Rect2) -> void:
	var blue: Color = COLOURS.N
	var red := Color8(0xc8, 0x10, 0x2e)
	img.fill_rect(Rect2i(r), blue)
	var w := r.size.y
	for pair in [[r.position, r.end], [Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]]:
		_poly(img, Color.WHITE, _band(pair[0], pair[1], w * 0.12), r)
		_poly(img, red, _band(pair[0], pair[1], w * 0.04), r)
	img.fill_rect(Rect2i(roundi(r.get_center().x - w * 0.17), roundi(r.position.y), roundi(w * 0.34), roundi(r.size.y)), Color.WHITE)
	img.fill_rect(Rect2i(roundi(r.position.x), roundi(r.get_center().y - w * 0.17), roundi(r.size.x), roundi(w * 0.34)), Color.WHITE)
	img.fill_rect(Rect2i(roundi(r.get_center().x - w * 0.1), roundi(r.position.y), roundi(w * 0.2), roundi(r.size.y)), red)
	img.fill_rect(Rect2i(roundi(r.position.x), roundi(r.get_center().y - w * 0.1), roundi(r.size.x), roundi(w * 0.2)), red)
