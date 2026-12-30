"""Alters the players' and managers' names, two to four letters of a surname and the first name for another, so that nothing given out
has the real ones (the owner, 30 Dec 2026: "alter all the real names", and of one letter each: "too close").

  python tools/alter_names.py <folder with the originals>

The folder is the owner's, never in the repository: OpenSWOS-World-2627.zip, teams_2627.json, player_ages.json, captains.json,
club_reference.json and, if wanted, chosen.json ({"SURNAME": ["ALTERED", "OR"]}). Written to game/data: the same files altered, and
altered_names.json, which AlteredNames uses to go from a real name to the game's. That one holds no real name, only
their fingerprints. The same word is altered the same way everywhere, so a man has one name in his club and his country; an altered
word is never another player's real one, and is as long as before, so names are shortened as they were.
"""
import hashlib, json, math, os, re, sys, zipfile, collections

DATA = os.path.join(os.path.dirname(__file__), "..", "game", "data")
SUFFIX = {"II", "III", "IV", "JR", "JNR", "SR", "JUNIOR", "FILHO", "NETO"}
SMALL = {"VAN", "VON", "DER", "DEN", "DE", "DA", "DI", "DO", "DOS", "DAS", "DEL", "LA", "LE", "EL", "AL", "BIN", "BEN", "AND", "TEN", "TER"}
VOWELS, CONSONANTS = "AEIOUY", "BCDFGHJKLMNPQRSTVWXZ"
ALIKE = [set(x) for x in ("CKQG", "IYE", "SZXC", "VWF", "BP", "DT", "MN", "OU", "JY", "LR")]   # a change that hardly shows or sounds
BAD = ("FUCK SHIT CUNT DICK COCK NIG PENIS ANUS ANAL WANK TWAT ARSE PISS SLUT RAPE RAPI NAZI HITLER PUTA PUTO MERDA MERDE FAG TIT SEX JEW PAKI SPIC COON "
    "GOOK TURD CRAP WHORE PEDO SATAN KILL BITCH BASTARD PORN PUSS SLAVE KIKE DYKE HOMO TARD VAGIN BOOB BALLS CACA CAGA CULO KURV PIZD KURW HOER NEUK").split()
BAD_WHOLE = set("ASS BUM POO CUM GAY DEAD DIE FAT UGLY MAD WEE NOB KNOB PRICK TOSS SCUM RAT PIG DOG HELL DAMN DEVIL ISIS LICK SUCK SPERM SEMEN COK KOK KUT LUL FICK FOTZE".split())


def words(name):
    return [(m.start(), m.end()) for m in re.finditer(r"[A-Z]+", name.upper())]


def place(name):
    """Where the word to alter is: the surname, else the only name. AlteredNames.place is the same."""
    w = words(name)
    up = name.upper()
    ok = [s for s in w if s[1] - s[0] >= 3 and up[s[0]:s[1]] not in SUFFIX and up[s[0]:s[1]] not in SMALL]
    if ok:
        return ok[-1]
    long = [s for s in w if s[1] - s[0] >= 2]
    return max(long, key=lambda s: (s[1] - s[0], s[0])) if long else None


def cut(full):
    """As the game shortens a name to 15 characters (C26Squads.short_name)."""
    n = full.strip().upper()
    if len(n) <= 15:
        return n
    w = n.split()
    if len(w) >= 2:
        n = w[0][0] + "." + " ".join(w[1:])
        if len(n) > 15:
            n = w[0][0] + "." + w[-1]
    return n[:15]


def spot(name):
    """place(), but in the part of a long name that is left once the game has shortened it."""
    c = cut(name)
    s = place(c)
    if not s:
        return None
    at = [m.start() for m in re.finditer("(?<![A-Z])" + c[s[0]:s[1]], name.upper())][-1]
    return at, at + s[1] - s[0]


def first(name, s):
    """The first name, if there is one before the word at s: AlteredNames.of does the same."""
    w = words(name)[0]
    up = name.upper()[w[0]:w[1]]
    return w if w[1] <= s[0] and len(up) >= 3 and up not in SMALL | SUFFIX else None


def fingerprint(word):
    return hashlib.md5(("goals:" + word).encode()).hexdigest()[:10]


def main(folder):
    src = lambda n: os.path.join(folder, n)
    read = lambda n: json.load(open(src(n), encoding="utf8"))
    world = zipfile.ZipFile(src("OpenSWOS-World-2627.zip"))
    gd = open(os.path.join(DATA, "..", "scripts", "career26", "c26_teams.gd"), encoding="utf8").read()
    wanted = set(re.findall(r'"([A-Z_]+)"', re.search(r"const EUROPE := \[(.*?)\]", gd, re.S)[1]))
    wanted |= set(re.findall(r'"([A-Z_]+)":', re.search(r"const NATIONS := \{(.*?)\}", gd, re.S)[1])) | {"ENGLAND"}
    files = {n: json.loads(world.read(n)) for n in world.namelist() if (m := re.search(r"teams/([A-Z_]+)\.json$", n)) and m[1] in wanted}
    base, ages, captains, ref = read("teams_2627.json"), read("player_ages.json"), read("captains.json"), read("club_reference.json")

    names = set()
    for d in files.values():
        for t in d["teams"]:
            names.add(t["team"].get("coach_name") or "")
            names |= {p["player_name"] for p in t["players"] + t.get("extra_players", [])}
    for t in base["teams"].values():
        names.add(t.get("manager", ""))
        names |= {p["name"] for p in t.get("players", {}).values() if "name" in p}
    names |= {k.split("|")[0] for k in ages["born"]} | set(captains["captains"].values())
    names |= {p["name"] for p in ref["players"]}
    names = {n.upper() for n in names if n.strip()}
    managers = {(t["team"].get("coach_name") or "")[:19].upper() for d in files.values() for t in d["teams"]}   # cut at 19, not shortened

    real, use = set(), collections.Counter()
    for n in names:
        real |= {n[a:b] for a, b in words(n)}
        if spot(n):
            a, b = spot(n)
            use[n[a:b]] += 1
    for n in managers:
        if place(n):
            a, b = place(n)
            use[n[a:b]] += 1
    real |= set(use)   # the starts of cut names too
    tri, bi = collections.Counter(), collections.Counter()   # what names look like: letters in threes
    for w in real:
        x = "^^" + w + "$"
        for i in range(2, len(x)):
            tri[x[i - 2:i + 1]] += 1
            bi[x[i - 2:i]] += 1

    def like(w):
        x = "^^" + w + "$"
        return min(math.log((tri[x[i - 2:i + 1]] + 0.05) / (bi[x[i - 2:i]] + 1.5)) for i in range(2, len(x)))

    def fine(new, old):
        return new not in real and new not in used and new not in BAD_WHOLE | SMALL | SUFFIX and not any(b in new and b not in old for b in BAD)

    used, table = set(), {}
    chosen = json.load(open(src("chosen.json"), encoding="utf8")) if os.path.exists(src("chosen.json")) else {}
    for old, choices in chosen.items():   # the first of them that is nobody's real name
        for new in choices:
            if old in use and old not in table and len(old) == len(new) and fine(new, old):
                table[old] = new
                used.add(new)

    def step_cost(c, d):
        return 0.0 if c == d else (0.9 if any(c in a and d in a for a in ALIKE) else 0.0)

    def further(old, k, width):
        """Words with k letters of old changed, the likeliest looking first: (score, word)."""
        beam = {("^^", 0): 0.0}
        for i, c in enumerate(old):
            nxt = {}
            for (w, n), score in beam.items():
                for d in (VOWELS if c in VOWELS else CONSONANTS):
                    m = n + (d != c)
                    if m > k or m + len(old) - i - 1 < k:
                        continue
                    v = score + max(-6.0, math.log((tri[w[-2:] + d] + 0.05) / (bi[w[-2:]] + 1.5))) - step_cost(c, d)
                    if v > nxt.get((w + d, m), -1e9):
                        nxt[(w + d, m)] = v
            keep = collections.defaultdict(list)
            for key, v in nxt.items():
                keep[key[1]].append((v, key))
            beam = {key: v for g in keep.values() for v, key in sorted(g, reverse=True)[:width]}
        return sorted(((v + math.log((tri[w[-2:] + "$"] + 0.05) / (bi[w[-2:]] + 1.5)), w[2:]) for (w, n), v in beam.items() if n == k), reverse=True)

    def change(old):
        k = 2 if len(old) <= 5 else 3 if len(old) <= 8 else 4
        for k, width in ((min(k, len(old)), 12), (min(k, len(old)), 150), (max(1, min(k, len(old)) - 1), 150), (1, 150)):
            for _, w in further(old, k, width):
                if fine(w, old):
                    return w
        return None

    for old in sorted(use, key=lambda w: (-use[w], w)):
        if old not in table:
            new = change(old)
            if new:   # else every word like it is somebody's: left (counted below)
                table[old] = new
                used.add(new)

    # First names: each for another with the same initial and length, from the same countries as far as can be; no two for the same one.
    where = collections.defaultdict(collections.Counter)
    for k in ages["born"]:
        n, nat = k.split("|")
        s = spot(n)
        f = first(n, s) if s else None
        if f:
            where[n[f[0]:f[1]]][nat] += 1
    for n in names | managers:
        s = spot(n) or place(n)
        f = first(n, s) if s else None
        if f:
            where[n[f[0]:f[1]]]["any"] += 0.01
    groups = collections.defaultdict(list)
    for w in where:
        groups[w[0], len(w)].append(w)
    firsts, size = {}, {w: math.sqrt(sum(v * v for v in c.values())) for w, c in where.items()}
    for g in groups.values():
        free = set(g)
        for w in sorted(g, key=lambda w: (-size[w], w)):
            best = max((x for x in free if x != w and sum(a != b for a, b in zip(x, w)) >= 2 and x not in BAD_WHOLE),
                       key=lambda x: (sum(v * where[x][n] for n, v in where[w].items()) / size[w] / size[x] * min(1.0, 0.4 + size[x] / 20), x), default=None)
            if best is None:
                best = next((v for _, v in further(w, min(2, len(w) - 1), 150) if v not in where and v not in firsts.values()
                             and v not in BAD_WHOLE and not any(b in v for b in BAD)), None)
            if best:
                firsts[w] = best
                free.discard(best)

    def alter(name, where=spot):
        s = where(name) if name.strip() else None
        if not s:
            return name
        def put(name, at, words):
            old = name[at[0]:at[1]]
            new = words.get(old.upper(), old.upper())
            return name[:at[0]] + "".join(c if o.isupper() else c.lower() for c, o in zip(new, old)) + name[at[1]:]
        if name[s[0]:s[1]].upper() not in table:
            return name
        f = first(name, s)
        return put(put(name, s, table), f, firsts) if f else put(name, s, table)

    short = {}   # as the game shortens it, before -> after (C26Squads.short_name)
    for n in names:
        short[cut(n)] = cut(alter(n))

    out = lambda n: os.path.join(DATA, n)
    # The world: only the team files the game reads (its other files have the names too, packed).
    with zipfile.ZipFile(out("football/OpenSWOS-World-2627.zip"), "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for n in world.namelist():
            if n.endswith("mod.json"):
                z.writestr(zipfile.ZipInfo(n, (2026, 12, 30, 0, 0, 0)), world.read(n), zipfile.ZIP_DEFLATED)
        for n, d in files.items():
            for t in d["teams"]:
                if t["team"].get("coach_name"):
                    t["team"]["coach_name"] = alter(t["team"]["coach_name"][:19], place)
                for p in t["players"] + t.get("extra_players", []):
                    p["player_name"] = alter(p["player_name"])
            z.writestr(zipfile.ZipInfo(n, (2026, 12, 30, 0, 0, 0)), json.dumps(d, separators=(",", ":")), zipfile.ZIP_DEFLATED)
    for t in base["teams"].values():
        if "manager" in t:
            t["manager"] = alter(t["manager"], place)
        for p in t.get("players", {}).values():
            if "name" in p:
                p["name"] = short.get(p["name"].upper(), alter(p["name"]))
    dump = lambda n, d, **k: open(out(n), "w", encoding="utf8", newline="\n").write(json.dumps(d, ensure_ascii=False, **k))
    dump("football/teams_2627.json", base, separators=(",", ":"))
    born = {}
    for k, v in ages["born"].items():
        n, nat = k.split("|")
        born[short.get(n, alter(n)) + "|" + nat] = v
    ages["about"] += " The names are the game's own altered ones (tools/alter_names.py)."
    dump("player_ages.json", dict(ages, born=dict(sorted(born.items()))), separators=(",", ":"))
    captains["captains"] = {k: alter(v) for k, v in captains["captains"].items()}
    captains["about"] += " Their names are altered as the game's are (tools/alter_names.py)."
    dump("captains.json", captains, indent="\t")

    def deep(x):
        if isinstance(x, dict):
            return {k: (short.get(v.upper(), alter(v)) if k == "name" and isinstance(v, str) and v.upper() in names | set(short) else deep(v)) for k, v in x.items()}
        return [deep(v) for v in x] if isinstance(x, list) else x
    for k in ("players", "player_ratings", "fastest"):
        ref[k] = deep(ref[k])
    for k in ("_about", "about"):   # a note naming players
        if isinstance(ref.get(k), list):
            ref[k] = ["Left out: anyone with the same name as another player in the squads." if x.startswith("Left out") else x.split("; Vit")[0] + ("" if "; Vit" not in x else ".") for x in ref[k]]
    ref["player_ratings"]["_about"] = ["The world's best players' ratings (owner, 6 Dec), worked out from his lists (a top-ten ranking, a market-value list, the 2026 Ballon d'Or) and his player file's own. v2's judgement of them together. Names altered (tools/alter_names.py)."]
    dump("club_reference.json", ref, indent=1)
    dump("altered_names.json", {"about": "From the fingerprint of a real surname, or first name, to the game's altered one (scripts/data/altered_names.gd). Made by tools/alter_names.py.",
        "names": dict(sorted((fingerprint(k), v) for k, v in table.items())), "firsts": dict(sorted((fingerprint(k), v) for k, v in firsts.items()))}, separators=(",", ":"))
    assert len({fingerprint(k) for k in real | used}) == len(real | used)
    left = sum(1 for n in names if alter(n) == n)
    clash = {alter(n) for n in names} & names
    print("%d names, %d surnames; left as they were: %d; an altered name that is another real one: %d" % (len(names), len(table), left, len(clash)))
    json.dump({n: alter(n) for n in sorted(names)}, open(src("before-and-after.json"), "w", encoding="utf8"), indent=0)


if __name__ == "__main__":
    main(sys.argv[1])
