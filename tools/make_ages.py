"""Makes game/data/player_ages.json: the 2026/27 squads' players' birth years, from Wikidata (CC0).

  python tools/make_ages.py <OpenSWOS world zip> <folder> <out.json> <nations.json> [--fetch]

nations.json is the game's own (its save folder, packs/nations.json): which country each number is.
--fetch downloads the folder's files first (about 70 MB, a few minutes; nothing is sent but the queries).

The folder holds four CSVs from a Wikidata query service (footballers born 1980-2011, English labels):
names.csv (person, name, birth date), alias.csv (person, other name), nat.csv (person, country),
club.csv (person, club he has played for). Names are matched here, on this computer. A match needs
the same name AND the same club, or country (for those born before 1994, with a club in the league's
country too); where two men fit, the one with more in common, and if
they can't be told apart, neither. The key is the name as the game writes it and the world file's
nationality number: "VIRGIL VAN DIJK|39".
"""
import collections, csv, json, os, re, sys, time, unicodedata, urllib.parse, urllib.request, zipfile

EXTRA = str.maketrans({"ø": "o", "đ": "d", "ł": "l", "ı": "i", "ß": "ss", "æ": "ae", "œ": "oe", "ð": "d", "þ": "th", "ə": "a"})
COUNTRY = {"holland": "netherlands", "republicireland": "republicofireland", "faroeisles": "faroeislands", "usa": "unitedstates",
    "czechia": "czechrepublic", "bosniaherz": "bosniaandherzegovina", "congo": "republicofthecongo", "gambia": "thegambia",
    "china": "peoplesrepublicofchina", "drcongo": "democraticrepublicofthecongo", "surinam": "suriname", "trinidadtobago": "trinidadandtobago",
    "dominicanrep": "dominicanrepublic", "equatguinea": "equatorialguinea", "centralafrica": "centralafricanrepublic",
    "antiguabarbuda": "antiguaandbarbuda", "unitedarabemis": "unitedarabemirates", "saotome": "saotomeandprincipe"}
# Wikidata's other names for the same country, as the ones above.
SAME = {"kingdomofthenetherlands": "netherlands", "kingdomofdenmark": "denmark", "ireland": "republicofireland", "czechia": "czechrepublic",
    "ivorycoast": "ivorycoast", "cotedivoire": "ivorycoast", "gambia": "thegambia", "china": "peoplesrepublicofchina"}
UK = {"england", "scotland", "wales", "northernireland"}
STOP = {"fc", "afc", "cf", "ac", "as", "sc", "city", "united", "town", "real", "club", "de", "utd", "athletic", "sporting", "rovers", "county", "ii", "u21", "under"}


SERVICE = "https://qlever.dev/api/wikidata"
WHO = "?p wdt:P106 wd:Q937857 . ?p wdt:P569 ?b . FILTER(YEAR(?b) >= 1980 && YEAR(?b) <= 2011) "
QUERIES = {
    "names": "SELECT ?p ?l ?b WHERE { " + WHO + '?p rdfs:label ?l . FILTER(LANG(?l)="en" || LANG(?l)="mul") }',
    "alias": "SELECT ?p ?l WHERE { " + WHO + '?p skos:altLabel ?l . FILTER(LANG(?l)="en" || LANG(?l)="mul") }',
    "nat": "SELECT ?p ?l WHERE { " + WHO + '?p wdt:P27 ?n . ?n rdfs:label ?l . FILTER(LANG(?l)="en") }',
    "club": "SELECT ?p ?l WHERE { " + WHO + '?p wdt:P54 ?n . ?n rdfs:label ?l . FILTER(LANG(?l)="en") }'}
PREFIXES = ("PREFIX wdt: <http://www.wikidata.org/prop/direct/> PREFIX wd: <http://www.wikidata.org/entity/> "
    "PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#> PREFIX skos: <http://www.w3.org/2004/02/skos/core#> ")


def fetch(folder):
    os.makedirs(folder, exist_ok=True)
    for i, (name, q) in enumerate(QUERIES.items()):
        if i:
            time.sleep(15)   # the service turns away quick repeats
        req = urllib.request.Request(SERVICE, urllib.parse.urlencode({"query": PREFIXES + q}).encode(),
            {"Accept": "text/csv", "User-Agent": "football-ages-script/1.0"})
        data = urllib.request.urlopen(req, timeout=180).read()
        if not data.startswith(b"p,l"):
            sys.exit(f"{name}: not the list expected")
        with open(f"{folder}/{name}.csv", "wb") as f:
            f.write(data)
        print(name, len(data) // 1000, "KB")


def norm(s):
    s = unicodedata.normalize("NFKD", s.lower().translate(EXTRA))
    return "".join(ch for ch in s if "a" <= ch <= "z")


def words(s):
    s = unicodedata.normalize("NFKD", s.lower().translate(EXTRA))
    return {w for w in re.findall(r"[a-z0-9]+", "".join(ch for ch in s if not unicodedata.combining(ch))) if w not in STOP and len(w) > 2}


def short_name(full):
    """As C26Squads.short_name."""
    n = full.strip().upper()
    if len(n) <= 15:
        return n
    w = n.split()
    if len(w) >= 2:
        n = w[0][0] + "." + " ".join(w[1:])
        if len(n) > 15:
            n = w[0][0] + "." + w[-1]
    return n[:15]


def rows(folder, name):
    with open(f"{folder}/{name}.csv", encoding="utf8", newline="") as f:
        r = csv.reader(f)
        next(r)
        yield from r


def main(world, folder, out, check=None):
    born, by_name = {}, collections.defaultdict(set)
    for p, name, date in rows(folder, "names"):
        born.setdefault(p, set()).add(int(date[:4]))
        by_name[norm(name)].add(p)
    for p, name in rows(folder, "alias"):
        if p in born:
            by_name[norm(name)].add(p)
    nat, clubs = collections.defaultdict(set), collections.defaultdict(set)
    for p, n in rows(folder, "nat"):
        nat[p].add(SAME.get(norm(n), norm(n)))
    for p, n in rows(folder, "club"):
        clubs[p].add(n)
    z = zipfile.ZipFile(world)
    files = [json.loads(z.read(f)) for f in z.namelist() if "/teams/" in f and f.endswith(".json")]
    codes = collections.defaultdict(collections.Counter)
    for d in files:
        for t in d.get("teams", []):
            for p in t["players"]:
                codes[p["nationality"]][norm(d.get("country_name") or t["team"]["team_name"])] += 1
    if check:
        codes_named = {int(k): norm(v) for k, v in json.load(open(check, encoding="utf8"))["codes"].items()}
    else:
        codes_named = {k: v.most_common(1)[0][0] for k, v in codes.items()}
    found, seen, how = collections.defaultdict(collections.Counter), set(), collections.Counter()
    for d in files:
        local = [w for w in (words(t["team"]["team_name"]) for t in d.get("teams", [])) if w]
        here = {}   # club name -> is it one of this country's?
        for t in d.get("teams", []):
            team = words(t["team"]["team_name"])
            for p in t["players"] + t.get("extra_players", []):
                key = f"{short_name(p['player_name'])}|{p['nationality']}"
                who = (key, t["team"]["team_name"])
                if who in seen:
                    continue
                seen.add(who)
                country = codes_named.get(p["nationality"], "")
                country = COUNTRY.get(country, country)
                best = collections.defaultdict(set)
                for q in by_name.get(norm(p["player_name"]), ()):
                    if len(born[q]) != 1:
                        continue
                    same = country in nat[q] or (country in UK and "unitedkingdom" in nat[q])
                    at = bool(team) and any(team <= words(c) for c in clubs[q])
                    near = False
                    for c in clubs[q]:
                        if c not in here:
                            cw = words(c)
                            here[c] = any(w <= cw for w in local)
                        near = near or here[c]
                    year = next(iter(born[q]))
                    # His country alone isn't enough for an older man: most of those are retired namesakes.
                    ok = at or (same and (near or year >= 1994)) or (near and not nat[q])
                    best[(2 * at + same or 1) if ok else 0].add(year)
                top = max(best, default=0)
                if top == 0:
                    how["other country" if best else "name not there"] += 1
                elif len(best[top]) > 1:
                    how["two men"] += 1
                else:
                    how["matched"] += 1
                    found[key][next(iter(best[top]))] += 1 + top
    ages = {}
    for key, years in found.items():
        if len(years) == 1:
            ages[key] = next(iter(years))
        else:
            how["two men in the squads"] += 1
    with open(out, "w", encoding="utf8", newline="\n") as f:
        json.dump({"about": "Birth years of players in the 2026/27 squads, from Wikidata (wikidata.org), public domain (CC0). Made by tools/make_ages.py.",
            "born": dict(sorted(ages.items()))}, f, ensure_ascii=False, separators=(",", ":"))
    print(len(ages), "players;", dict(how))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--fetch"]
    if "--fetch" in sys.argv:
        fetch(args[1])
    main(*args)
