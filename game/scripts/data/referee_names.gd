class_name RefereeNames
extends RefCounted
## v2 (owner, 22 Dec: "referee names in each country should be names from that country, so make them up"): the disk's sixteen
## referees keep their figures (Referees); outside England they go by these names. Made up from common surnames, with an initial
## of the country's; no real referee is meant. England keeps the disk's own names. EUROPE: for European ties and nations' matches,
## each from another country.

## country -> [initials, sixteen surnames]
const NAMES := {
	"Albania": ["ABDEGLK", "Hoxha Shehu Prifti Leka Gjoka Kola Dervishi Marku Bardhi Lleshi Zeneli Cela Basha Rama Topalli Murati"],
	"Andorra": ["JMPACX", "Font Riba Puig Vila Serra Casals Duran Moles Rossell Torres Areny Cerqueda Pons Marti Ribas Coma"],
	"Armenia": ["AGHKSTV", "Petrosyan Sargsyan Hakobyan Grigoryan Harutyunyan Karapetyan Vardanyan Gevorgyan Manukyan Avetisyan Danielyan Simonyan Martirosyan Asatryan Babayan Mkrtchyan"],
	"Austria": ["FGHJKLMSW", "Gruber Huber Pichler Steiner Moser Hofer Leitner Berger Fuchs Eder Fischer Winkler Reiter Baumgartner Egger Wallner"],
	"Azerbaijan": ["AEFRTV", "Aliyev Mammadov Hasanov Huseynov Guliyev Ismayilov Abdullayev Quliyev Rzayev Ahmadov Karimov Valiyev Jafarov Bagirov Musayev Safarov"],
	"Belarus": ["ADIMSV", "Ivanou Kazlou Novik Zhuk Marozau Kavaleu Savitski Klimovich Bondar Lukashou Petrovich Karpovich Sidarenka Hryb Astapenka Baranau"],
	"Belgium": ["BDJKLPTW", "Peeters Janssens Maes Jacobs Mertens Willems Claes Goossens Wouters Dubois Lambert Dupont Martin Hermans Aerts Leclercq"],
	"Bosnia and Herzegovina": ["ADEHMNS", "Hodzic Kovacevic Delic Begic Halilovic Hadzic Mujic Suljic Imamovic Zukic Softic Babic Maric Tomic Avdic Omerovic"],
	"Bulgaria": ["BDGIKNPS", "Ivanov Georgiev Dimitrov Petrov Nikolov Hristov Stoyanov Todorov Iliev Angelov Vasilev Marinov Kolev Yordanov Atanasov Mihaylov"],
	"Croatia": ["ADIJKMT", "Horvat Kovacic Babic Maric Juric Novak Knezevic Vukovic Markovic Matic Tomic Pavlovic Bozic Blazevic Grgic Filipovic"],
	"Cyprus": ["ACGKMNP", "Georgiou Christodoulou Ioannou Charalambous Constantinou Nicolaou Panayiotou Andreou Savva Kyriakou Demetriou Michael Christou Pavlou Loizou Antoniou"],
	"Czechia": ["JKLMOPTV", "Novak Svoboda Dvorak Cerny Prochazka Kucera Vesely Horak Nemec Pokorny Marek Pospisil Hajek Jelinek Ruzicka Benes"],
	"Denmark": ["AHJKLMNS", "Jensen Nielsen Hansen Pedersen Andersen Christensen Larsen Sorensen Rasmussen Jorgensen Madsen Kristensen Olsen Thomsen Poulsen Mortensen"],
	"Estonia": ["AKMPRT", "Tamm Saar Sepp Magi Kask Kukk Rebane Ilves Parn Koppel Luik Oja Raudsepp Kuusk Lepik Vaher"],
	"Faroe Islands": ["BHJKPR", "Joensen Hansen Jacobsen Olsen Poulsen Petersen Johannesen Thomsen Nielsen Rasmussen Djurhuus Dam Simonsen Mortensen Hojgaard Zachariasen"],
	"Finland": ["AJKMPTV", "Korhonen Virtanen Makinen Nieminen Makela Hamalainen Laine Heikkinen Koskinen Jarvinen Lehtonen Saarinen Salminen Heinonen Niemi Kinnunen"],
	"France": ["ACFJLMPT", "Martin Bernard Dubois Moreau Laurent Simon Michel Leroy Roux Fournier Girard Bonnet Mercier Blanc Guerin Chevalier"],
	"Georgia": ["DGILNZ", "Beridze Kapanadze Gelashvili Maisuradze Giorgadze Lomidze Tsiklauri Bolkvadze Kvaratskhelia Nozadze Shengelia Mchedlidze Abashidze Khutsishvili Tabatadze Jikia"],
	"Germany": ["BDFHJKMT", "Muller Schmidt Schneider Fischer Weber Meyer Wagner Becker Schulz Hoffmann Koch Richter Klein Wolf Neumann Kruger"],
	"Gibraltar": ["ADJKLR", "Garcia Martinez Gomez Pereira Ferro Baglietto Montegriffo Bossano Parody Canepa Olivero Risso Viales Pitaluga Bonavia Ramirez"],
	"Greece": ["ACDGKNPS", "Papadopoulos Pappas Nikolaidis Georgiou Vasiliou Ioannidis Makris Oikonomou Karagiannis Antoniou Alexiou Dimou Stavrou Kostopoulos Lambrou Zervas"],
	"Netherlands": ["BDEHJKPR", "De Jong|Jansen|De Vries|Bakker|Visser|Smit|Meijer|De Boer|Mulder|Bos|Vos|Peters|Hendriks|Dekker|Brouwer|De Wit"],
	"Hungary": ["ABGIJLT", "Nagy Kovacs Toth Szabo Horvath Varga Kiss Molnar Nemeth Farkas Balogh Papp Takacs Juhasz Lakatos Meszaros"],
	"Iceland": ["AGHJKS", "Jonsson Gudmundsson Sigurdsson Olafsson Magnusson Einarsson Kristjansson Bjornsson Arnarson Stefansson Johannsson Helgason Palsson Ragnarsson Thorsson Haraldsson"],
	"Israel": ["ADEIMRSY", "Cohen Levi Mizrahi Peretz Biton Dahan Avraham Friedman Azoulay Katz Yosef David Amar Ohayon Hadad Gabay"],
	"Italy": ["ADFGLMPS", "Rossi Russo Ferrari Esposito Bianchi Romano Colombo Ricci Marino Greco Bruno Gallo Conti Costa Fontana Barbieri"],
	"Kazakhstan": ["ABDENST", "Akhmetov Omarov Ospanov Ibragimov Suleimenov Nurmagambetov Abdrakhmanov Kaliev Zhumabekov Iskakov Sadykov Tulegenov Bekov Kenzhebekov Serikov Amanov"],
	"Kosovo": ["ABDFLV", "Krasniqi Gashi Berisha Morina Shala Bytyqi Hoti Kelmendi Kastrati Thaci Zeqiri Rexhepi Maliqi Sadiku Hyseni Ahmeti"],
	"Latvia": ["AEJKMR", "Berzins Kalnins Ozolins Jansons Ozols Liepins Krumins Balodis Eglitis Zarins Petersons Vitols Klavins Karklins Vanags Lacis"],
	"Liechtenstein": ["DFHMPR", "Frick Ospelt Hasler Marxer Beck Buchel Ritter Vogt Wohlwend Schadler Kaiser Meier Hilti Banzer Biedermann Oehri"],
	"Lithuania": ["AGJMRT", "Kazlauskas Jankauskas Petrauskas Stankevicius Vasiliauskas Butkus Zukauskas Paulauskas Urbonas Kavaliauskas Navickas Ramanauskas Rimkus Savickas Balciunas Kairys"],
	"Luxembourg": ["CGJLMP", "Schmit Muller Weber Hoffmann Wagner Thill Schroeder Klein Kremer Reuter Kieffer Welter Faber Steffen Majerus Theisen"],
	"Malta": ["ACJKMP", "Borg Camilleri Vella Farrugia Zammit Galea Micallef Grech Attard Spiteri Azzopardi Mifsud Caruana Muscat Pace Agius"],
	"Moldova": ["ADIMSV", "Rusu Ceban Ciobanu Turcan Cebotari Sirbu Lungu Munteanu Rotari Popescu Moraru Gutu Botnari Rosca Balan Cojocaru"],
	"Montenegro": ["BDIMNV", "Popovic Markovic Vujovic Radovic Ivanovic Djurovic Vukovic Perovic Jovanovic Bulatovic Raicevic Kovacevic Nikolic Scepanovic Boskovic Lakovic"],
	"Northern Ireland": ["ACDGJPRS", "Wilson Campbell Moore McKee Graham Hughes Quinn McCann Boyd Magee Donnelly McAuley Rooney Irvine Patterson Mullan"],
	"Norway": ["AEHKLOST", "Hansen Johansen Olsen Larsen Andersen Pedersen Nilsen Kristiansen Jensen Karlsen Berg Haugen Hagen Lien Solberg Bakken"],
	"North Macedonia": ["ABGIKZ", "Stojanovski Nikolovski Petrovski Trajkovski Jovanovski Ristovski Dimitrovski Georgievski Ilievski Mitrevski Angelovski Todorovski Bogdanovski Velkovski Spasovski Naumovski"],
	"Poland": ["AGJKMPTW", "Nowak Kowalski Wisniewski Wojcik Kaminski Lewicki Zielinski Szymanski Wozniak Kozlowski Jankowski Mazur Krawczyk Piotrowski Grabowski Pawlak"],
	"Portugal": ["ACDJLMPR", "Silva Santos Ferreira Pereira Oliveira Costa Rodrigues Martins Sousa Fernandes Lopes Marques Almeida Ribeiro Pinto Carvalho"],
	"Republic of Ireland": ["BCDJKMPS", "Murphy Kelly Byrne Ryan Walsh Doyle McCarthy Gallagher Doherty Kennedy Lynch Murray Quinn Moore Nolan Brennan"],
	"Romania": ["ACDGIMSV", "Popescu Ionescu Popa Radu Dumitru Stan Stoica Gheorghe Matei Ciobanu Rusu Constantin Marin Tudor Dobre Barbu"],
	"Russia": ["ADIMNPSV", "Ivanov Smirnov Kuznetsov Popov Vasiliev Petrov Sokolov Mikhailov Novikov Fedorov Morozov Volkov Lebedev Semyonov Pavlov Kozlov"],
	"San Marino": ["ADFGLM", "Gasperoni Casadei Guidi Selva Zanotti Muccioli Benedettini Giardi Righi Valentini Mularoni Ceccoli Gatti Berardi Stefanelli Zafferani"],
	"Scotland": ["ACDGIKRS", "Campbell Stewart MacDonald Murray Reid Fraser Ross Morrison Paterson Cameron Hamilton Graham Kerr Sinclair Munro Wallace"],
	"Slovakia": ["JLMPRT", "Horvath Kovac Varga Toth Nagy Balaz Molnar Lukac Novotny Polak Hudak Urban Krajci Kollar Simko Bartos"],
	"Slovenia": ["ABGJMPT", "Novak Horvat Kovacic Krajnc Zupancic Potocnik Mlakar Kos Golob Turk Bozic Vidmar Hribar Kotnik Kavcic Rozman"],
	"Spain": ["ACFJLMPR", "Garcia Rodriguez Gonzalez Fernandez Lopez Martinez Sanchez Perez Gomez Martin Ruiz Moreno Alonso Navarro Dominguez Ramos"],
	"Sweden": ["AEGJKLMP", "Andersson Johansson Karlsson Nilsson Eriksson Larsson Olsson Persson Svensson Gustafsson Pettersson Jonsson Lindberg Lindstrom Bergman Holm"],
	"Switzerland": ["BDFLMRST", "Muller Meier Schmid Keller Weber Huber Schneider Meyer Steiner Fischer Gerber Brunner Baumann Frei Favre Rochat"],
	"Turkey": ["ABEHKMSY", "Yilmaz Kaya Demir Sahin Celik Yildiz Yildirim Ozturk Aydin Ozdemir Arslan Dogan Kilic Aslan Kara Koc"],
	"Ukraine": ["ABDIMOSV", "Melnyk Shevchuk Kovalenko Bondarenko Tkachenko Kravchenko Oliynyk Koval Polishchuk Savchuk Lysenko Rudenko Marchenko Moroz Petrenko Klymenko"],
	"Wales": ["ADEGHIOR", "Jones Williams Davies Evans Thomas Roberts Lewis Hughes Morgan Griffiths Edwards Owen James Price Rees Llewellyn"],
	"Serbia": ["ADIMNPS", "Jovanovic Petrovic Nikolic Markovic Djordjevic Stojanovic Ilic Stankovic Pavlovic Milosevic Todorovic Ristic Kostic Simic Zivkovic Lazic"],
}
## Whose referees EUROPE's sixteen are, each the country's own man of that number.
const EUROPE := ["Germany", "Spain", "Italy", "France", "Netherlands", "Portugal", "Poland", "Sweden", "Turkey", "Greece", "Denmark", "Austria", "Romania", "Norway", "Switzerland", "Croatia"]


## Referee i's name in a country, as the disk writes them ("R.Milford"); "" where the disk's own stands (England, or a country not here).
static func of(i: int, country: String) -> String:
	if i < 0 or i > 15:
		return ""
	if country == "EUROPE":
		return of(i, EUROPE[i])
	if not NAMES.has(country):
		return ""
	var e: Array = NAMES[country]
	var surnames: PackedStringArray = String(e[1]).split("|" if "|" in e[1] else " ")
	return "%s.%s" % [e[0][("%s %d" % [country, i]).hash() % String(e[0]).length()], surnames[i]]


## The referees' table (Referees.decode) with the country's names.
static func named(table: Array, country: String) -> Array:
	var out := []
	for i in table.size():
		var e: Dictionary = table[i].duplicate()
		var name := of(i, country)
		if name != "":
			e.name = name
		out.append(e)
	return out


## The country whose referees take a match at a side's ground: from its spec ("c26_w_germany_1.tms:Bayern"), "" for the disk's own.
static func of_spec(spec: String) -> String:
	var file := spec.get_slice(":", 0).to_lower().replace("-", "_").replace(" ", "_")
	if "nations" in file:
		return "EUROPE"
	var best := ""
	for c in NAMES:
		if String(c).to_lower().replace(" ", "_") in file and String(c).length() > best.length():
			best = c
	return best
