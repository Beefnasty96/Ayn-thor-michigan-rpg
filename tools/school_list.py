"""Which schools there are in Michigan, elementary through high school, and what is known about each.

schools() puts together, for tools/schools.py:
  * every public school of the federal list (National Center for Education Statistics, Common Core of
    Data 2025-26) and every private one of the Private School Survey 2023-24: name, district, grades,
    number of students. Both are public domain; they are read from copies on Hugging Face.
  * where each one stands: the schools of the USGS's structures layer (public domain), and the grounds
    and buildings that carry a school's name in OpenStreetMap and Overture Maps.
  * team names and colors: school_colors.txt, from the Michigan High School Athletic Association's list
    of June 2020, OpenStreetMap's "mascot", and for the younger ones their district's high school.
Schools without a place of their own are left out: online ones, those in jails and hospitals,
programs at home. Preschools without a first grade too."""
from __future__ import annotations

import gzip
import json
import re
import struct
import urllib.parse
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import pyarrow as pa
import pyarrow.compute as pc
import shapely
from scipy.spatial import cKDTree

import addresses
import mcfatface as mf
import sources
from build_tiles import TO_M, to_meters

HF = "https://huggingface.co/datasets/"
FILES = {"ccd.duckdb": HF + "Nason/nces-ccd-database/resolve/main/nces_ccd.duckdb",
         "directory.parquet": HF + "robworks-software/us-k12-schools-directory/resolve/main/full.parquet",
         **{f"text{k}.parquet": HF + f"SchoolData/us-k12-schools/resolve/main/data/articles/articles-0000{k}-of-00003.parquet" for k in range(3)}}
USGS = "https://services2.arcgis.com/FiaPA4ga0iQKduv3/arcgis/rest/services/Structures_Education_v1/FeatureServer/2/query"
COLORS = Path(__file__).with_name("school_colors.txt")
GRADES = {"PK": -1, "KG": 0, **{f"{k:02d}": k for k in range(1, 14)}, "UG": 13}
SITE = ["school", "kindergarten", "education", "schoolyard", "college"]
SPORT = ["pitch", "track", "playground", "stadium"]

# Where young people live or are kept.
HOMES = r"youth facility|secure treatment|(?:group|youth|girls|boys) home\b|\bhomes\b|\bhome for\b"
# No building of its own to go to.
AWAY = re.compile(r"virtual|online|cyber|e-?learning|home ?bound|home ?school|homebased|correction|\bjail|detention|prison|juvenile|youth center|" + HOMES + r"|hospital|onsite|on-site|"
                  r"early childhood special|\bECSE\b|early on\b|non ?public|consortium|dual enroll|partnership|shared time|transition program|project search|distance|"
                  r"adult ed|\bPSN\b|work ?based|work skills|teleconsult|itinerant|community.based|\bdistrict.?wide", re.I)
SHORT = {"elem": "elementary", "el": "elementary", "sch": "school", "schl": "school", "jr": "junior", "sr": "senior", "hs": "high", "ms": "middle", "st": "saint", "sts": "saint", "saints": "saint", "ste": "saint", "mt": "mount", "ctr": "center",
         "acad": "academy", "intermed": "intermediate", "christ": "christ", "luth": "lutheran", "cath": "catholic", "comm": "community", "twp": "township", "pk": "park", "dr": "doctor", "ft": "fort", "no": "north", "so": "south", "prep": "preparatory",
         "tech": "technical", "e": "east", "w": "west", "n": "north", "s": "south", "alt": "alternative", "ed": "education", "sci": "science"}
LEVEL = {"elementary": "e", "primary": "e", "kindergarten": "e", "middle": "m", "junior": "m", "intermediate": "i", "high": "h", "senior": "h", "secondary": "h"}
DULL = {"school", "schools", "the", "of", "and", "at", "for", "in", "a", "public", "campus", "building", "grade", "k", "usa", "michigan"}
SMALL_WORDS = {"of", "the", "and", "for", "at", "in", "on", "a", "to"}


def fetch(cache: Path, name, url):
    path = cache / name
    if not path.exists():
        mf.log("downloading", name)
        cache.mkdir(parents=True, exist_ok=True)
        part = path.with_suffix(".part")
        urllib.request.urlretrieve(url, part)
        part.rename(path)
    return path


# ------------------------------------------------------------------ names

def apart(name):
    """The federal list drops dashes: "AkronFairgrove JrSr High School"."""
    return re.sub(r"(?<=[a-z])(?<!Mc)(?<!Au)(?<!\bMac)(?<!\bDe)(?<!\bLa)(?<!\bLe)(?<!\bDu)(?<!\bVan)(?<!\bDi)(?=[A-Z][a-z])", "-", name or "")


def tokens(name):
    t = re.sub(r"[’'`.]", "", apart(name).lower())
    t = re.sub(r"&", " and ", t)
    t = re.sub(r"[^a-z0-9]+", " ", t)
    t = re.sub(r"\bk ?(6|8|12)\b", " ", t)
    return [SHORT.get(w, w) for w in t.split()]


def key(name):
    """(what it is called, what level it says it is)."""
    t = tokens(name)
    level = {LEVEL[w] for w in t if w in LEVEL}
    core = frozenset(w for w in t if w not in LEVEL and w not in DULL)
    return core, level


def alike(a, b):
    """0 to 1: how likely two keys are of one school."""
    (ca, la), (cb, lb) = a, b
    if not ca or not cb:
        s = 1.0 if ca == cb else 0.0
    else:
        both = len(ca & cb)
        s = both / max(1, min(len(ca), len(cb))) * 0.6 + both / len(ca | cb) * 0.4
        # one spelled in one word, the other in two
        if both == 0 and "".join(sorted(ca)) == "".join(sorted(cb)):
            s = 1.0
    if la and lb and not la & lb and "i" not in la | lb:
        s *= 0.45
    elif la and lb and la != lb:
        s *= 0.93
    elif bool(la) != bool(lb):
        s *= 0.95
    return s


def proper(name):
    """As on a sign: the federal list writes some in capitals, and leaves out dashes, dots and apostrophes."""
    n = re.sub(r"\s+", " ", apart(name)).strip(" -")
    words = n.split(" ")
    loud = n.upper() == n
    out = []
    for k, w in enumerate(words):
        if loud and re.fullmatch(r"[A-Z'’\-./&()]+", w):
            low = w.lower()
            if k and low in SMALL_WORDS:
                w = low
            elif w not in ("II", "III", "IV", "STEM", "STEAM", "YMCA", "NAACP", "USA", "KIPP", "WAY", "PACE", "ACE", "GEE"):
                w = re.sub(r"(^|[-/.(])([a-z])", lambda m: m[1] + m[2].upper(), low)
                w = re.sub(r"^Mc([a-z])", lambda m: "Mc" + m[1].upper(), w)
                w = re.sub(r"^O['’]([a-z])", lambda m: "O'" + m[1].upper(), w)
        out.append({"Sch": "School", "Elem": "Elementary", "Sch.": "School", "Schl": "School", "Jr": "Junior", "Sr": "Senior", "St": "St.", "Mt": "Mt.", "HS": "High School", "MS": "Middle School", "Jr.": "Junior",
                    "ES": "Elementary School", "Ctr": "Center", "Acad": "Academy", "Prep": "Preparatory", "Sr.": "Senior"}.get(w, w))
    n = re.sub(r"\bJr-Sr\b", "Junior-Senior", " ".join(out))
    n = re.sub(r" (Home to|HOME TO) .*$|\s*\(closed.*\)", "", n, flags=re.I)
    return tidy(n)


def tidy(n):
    n = re.sub(r"\s*\((closed|former|historical).*?\)|^former ", "", n, flags=re.I)
    n = re.sub(r"(?<=\w) ?- ?(?=\w)", "-", re.sub(r"\s+", " ", n)).strip(" -")
    n = re.sub(r"(?<=[a-z]-)([a-z])(?=[a-z]{3})", lambda m: m[1].upper(), n)
    return re.sub(r"\b(Saint|St)\b(?!\.)", "St.", n)


def of_district(name, district):
    """"High School" of L'Anse Creuse Public Schools is L'Anse Creuse High School."""
    if key(name)[0]:
        return name
    d = re.sub(r"\s*\b(Public|Community|Consolidated|Area|City|Township|Rural|Agricultural|Schools?|School District|District|of|the|County|No\.? ?\d+|City of|\(.*\))\b\s*", " ", district or "").strip(" ,-")
    return f"{proper(d)} {name}" if d else name


# ------------------------------------------------------------------ the sources

def public(cache):
    import duckdb
    ccd, directory = (str(fetch(cache, n, FILES[n])) for n in ("ccd.duckdb", "directory.parquet"))
    c = duckdb.connect(ccd, read_only=True)
    rows = c.sql(f"""select s.ncessch, s.sch_name, s.lea_name, s.sch_type_text, s.gslo, s.gshi, s.charter_text, s.lstreet1, s.lcity, s.lzip, s.updated_status_text,
        t.enrollment, d.latitude, d.longitude, d.virtual_school, s.leaid from schools s left join membership_totals t using (ncessch)
        left join (select distinct on (nces_school_id) * from '{directory}' where state = 'MI') d on d.nces_school_id = s.ncessch where s.lstate = 'MI'""").fetchall()
    out, why = [], Counter()
    for r in rows:
        id_, name, lea, type_, lo, hi, charter, street, city, zip_, status, n, lat, lon, virtual, leaid = r
        lo, hi = GRADES.get(lo, 13), GRADES.get(hi, 13)
        kind = {"Special Education School": "s", "Career and Technical School": "t", "Alternative School": "a"}.get(type_, "")
        if status in ("Closed", "Inactive", "Future"):
            why["closed"] += 1
        elif virtual or AWAY.search(name) or (AWAY.search(lea or "") and not re.search("partnership|consortium", lea, re.I)):
            why["no place of its own"] += 1
        elif hi < 1:
            why["preschool"] += 1
        elif not kind and n is not None and n < 4:
            why["nobody there"] += 1
        else:
            out.append({"id": id_, "name": of_district(proper(name), lea), "district": lea, "lea": leaid, "kind": kind, "g": [lo, hi], "n": n or 0, "charter": charter == "Yes", "private": False, "street": street, "city": city, "zip": zip_,
                        "at": TO_M.transform(lon, lat) if lat and lon else None})
    mf.log(f"{len(out)} public schools, left out: {dict(why)}")
    return out


def private(cache):
    import duckdb
    files = [str(fetch(cache, f"text{k}.parquet", FILES[f"text{k}.parquet"])) for k in range(3)]
    directory = str(fetch(cache, "directory.parquet", FILES["directory.parquet"]))
    more = {r[0].lstrip("P"): r[1:] for r in duckdb.sql(f"select nces_school_id, latitude, address, city, zip_code, total_students, grade_span from '{directory}' where state = 'MI'").fetchall()}
    out, why = [], Counter()
    text = duckdb.sql(f"select nces_id, name, text, sector, from_wikipedia, source from read_parquet({files}) where state = 'MI'").fetchall()
    for i, name, t, sector, wiki, src in text:
        if sector != "private":
            continue
        lat, street, city, zip_, students, span = more.get(i.lstrip("P"), (None,) * 6)
        a = re.search(r"address is (.+?), ([^,]+), MI (\d{5})", t)
        if a:
            street, city, zip_ = a[1], a[2], a[3]
        n = re.search(r"enrolled ([\d,]+) student", t)
        students = int(n[1].replace(",", "")) if n else int(students or 0)
        g = re.search(r"serving grades ([A-Z\d]+)[–-](\w+)", t)
        if g:
            lo, hi = ({"PK": -1, "K": 0, "KG": 0}.get(v, int(v) if v.isdigit() else 13) for v in (g[1], g[2]))
        else:
            # The survey's own numbers: 1 to 3 before kindergarten, 6 first grade, 17 twelfth grade.
            c = re.fullmatch(r"(PK|K|\d\d)-(PK|K|\d\d)", span or "")
            lo, hi = ({"PK": -1, "K": 0}.get(v, max(int(v) - 5, -1) if v.isdigit() else 0) for v in (c[1], c[2])) if c else (9, 12) if re.search("high", name, re.I) else (0, 8)
        if hi < 1 or AWAY.search(name) or students == 0 and not g and not span:
            why["preschool or no place of its own"] += 1
            continue
        out.append({"id": "P" + i, "name": proper(name), "district": "", "lea": "", "kind": "", "g": [lo, hi], "n": students, "charter": False, "private": True,
                    "street": street or "", "city": city or "", "zip": zip_ or "", "at": None, "lat": lat})
    since = {}
    for i, name, t, _, wiki, src in text:
        if wiki:
            y = re.search(r"(?:founded|established|opened|built|constructed|dates? (?:back )?to|began)[^.]{0,60}?\b(1[89]\d\d|20[012]\d)\b", t, re.I)
            if y:
                since[i] = int(y[1])
    mf.log(f"{len(out)} private schools, left out: {dict(why)}; {len(since)} with a year")
    return out, since


def structures(cache):
    path = cache / "usgs_schools.json"
    if not path.exists():
        rows = []
        while True:
            q = urllib.parse.urlencode({"where": "STATE='MI'", "outFields": "NAME,FCODE,ADDRESS,CITY,ZIPCODE,SOURCE_DATADESC", "outSR": 4326, "f": "json", "resultOffset": len(rows), "resultRecordCount": 2000, "orderByFields": "OBJECTID"})
            d = json.load(urllib.request.urlopen(f"{USGS}?{q}", timeout=60))
            rows += d["features"]
            if not d.get("exceededTransferLimit"):
                break
        path.write_text(json.dumps(rows))
    return [{"name": f["attributes"]["NAME"], "at": TO_M.transform(f["geometry"]["x"], f["geometry"]["y"]), "street": f["attributes"]["ADDRESS"] or "", "city": f["attributes"]["CITY"] or "",
             "zip": (f["attributes"]["ZIPCODE"] or "")[:5], "code": f["attributes"]["FCODE"]} for f in json.loads(path.read_text()) if f.get("geometry")]


def on_the_map(cache):
    """(grounds, sports fields, named buildings, places) of the whole state from Overture Maps."""
    def land():
        d = mf.dataset("base", "land_use")
        return d.to_table(columns=["id", "geometry", "names", "class", "source_tags"], filter=mf.in_bbox() & pc.is_in(pc.field("class"), pa.array(SITE + SPORT)))

    def buildings():
        d = mf.dataset("buildings", "building")
        return d.to_table(columns=["id", "geometry", "names", "class"], filter=mf.in_bbox() & (pc.is_in(pc.field("class"), pa.array(["school", "kindergarten"]))
                          | pc.match_substring_regex(pc.field("names", "primary"), "(?i)school|academy|elementary|montessori|gymnasium|field ?house")))

    def places():
        d = mf.dataset("places", "place")
        return d.to_table(columns=["id", "geometry", "names", "basic_category", "confidence", "operating_status"], filter=mf.in_bbox() & pc.is_in(pc.field("basic_category"), pa.array(
            ["elementary_school", "middle_school", "high_school", "place_of_learning", "specialty_school", "education", "educational_facility", "preschool"])))

    michigan = sources.michigan_boundary(to_meters)
    shapely.prepare(michigan)
    out = []
    for name, make in (("land", land), ("named", buildings), ("places", places)):
        rows = mf.cached(cache, name, make, "schools").to_pylist()
        keep = []
        for r in rows:
            g = to_meters(shapely.from_wkb(r.pop("geometry")))
            c = g.representative_point()
            if shapely.contains_xy(michigan, c.x, c.y):
                r["g"], r["c"] = g, (c.x, c.y)
                r["name"] = ((r.pop("names", None) or {}).get("primary") or "").strip()
                r["tags"] = dict(r.pop("source_tags", None) or [])
                keep.append(r)
        out.append(keep)
    land_, named, places_ = out
    return [r for r in land_ if r["class"] in SITE], [r for r in land_ if r["class"] in SPORT], named, places_


# ------------------------------------------------------------------ teams

PAINTS = {"red": "b3202a", "scarlet": "c0202a", "cardinal": "9b1b30", "crimson": "9e1b32", "maroon": "6d1f2f", "burgundy": "6b1f33", "orange": "e36a1c", "gold": "e8b321", "vegas gold": "c5a860", "yellow": "f2cf2e", "maize": "f3c623",
          "green": "1d7a43", "forest green": "1c5434", "dark green": "1b4d33", "kelly green": "1f9a4b", "hunter green": "1f4a33", "forest": "1c5434", "lime": "8cc63e", "blue": "1f4aa0", "royal blue": "1d4db0", "royal": "1d4db0", "navy": "1b2a52",
          "navy blue": "1b2a52", "columbia blue": "7ab3dd", "columbia": "7ab3dd", "carolina blue": "6fa8d6", "teal": "14808a", "purple": "5a2d8c", "black": "1c1c1e", "white": "f2f2ee", "silver": "a9adb1", "gray": "8a8d91", "grey": "8a8d91",
          "brown": "5b3a22", "pink": "e07aa5", "honey": "dba02a", "athletic gold": "e8b321", "cardinal red": "9b1b30", "scarlet red": "c0202a", "texas orange": "bf5a1c", "sand": "d9c9a0"}


def paints(text):
    """Two colors of a list like "Royal Blue & White"."""
    out = []
    for w in re.split(r"\s*(?:&|/|,| and |\(|\))\s*", text.lower()):
        w = w.strip()
        if w in PAINTS and PAINTS[w] not in out:
            out.append(PAINTS[w])
    if out and out[0] in (PAINTS["white"], PAINTS["silver"], PAINTS["gray"]) and len(out) > 1:
        out[0], out[1] = out[1], out[0]
    return (out + [PAINTS["white"]])[:2] if out else []


def teams():
    out = []
    for line in COLORS.read_text().splitlines():
        p = [x.strip() for x in line.split(";")]
        if len(p) == 3 and not line.startswith("#"):
            out.append((frozenset(tokens(p[0])) - {"academy", "community", "school", "of", "the"}, frozenset(tokens(p[0])), p[1], paints(p[2])))
    return out


def give_teams(schools):
    list_ = teams()
    used = {}
    highs = [s for s in schools if (s["g"][1] >= 11 or s.get("guess")) and s["kind"] in ("", "t")]
    pairs = []
    for k, s in enumerate(highs):
        name = frozenset(tokens(s["name"])) - {"high", "school", "senior", "junior", "middle", "the", "of"}
        where = frozenset(tokens(s["city"])) | frozenset(tokens(s["district"])) - {"schools", "school", "public", "community", "area", "district"}
        for q, (core, full, *_ ) in enumerate(list_):
            if not core:
                continue
            both = core & (name | where)
            if not core & name and not core <= where:
                continue
            miss = len(core - name - where)
            more = len(name - core - {"academy", "community", "central", "area", "jr", "sr", "charter", "campus"} - where)
            score = len(core & name) * 1.4 + len(both) - 2.6 * miss - 1.1 * more + min(s["n"], 1500) / 2500 + (0.6 if s["kind"] == "" else 0)
            if miss <= 0.34 * len(core):
                pairs.append((score, k, q))
    taken = set()
    for score, k, q in sorted(pairs, reverse=True):
        if score > 0.8 and k not in used and q not in taken:
            used[k] = q
            taken.add(q)
    # Named after somebody, but it is the district's only one: Hill-McCloy High School of Montrose.
    for q, (core, *_) in enumerate(list_):
        if q in taken or not core:
            continue
        own = [k for k, s in enumerate(highs) if k not in used and s["kind"] == "" and s["n"] > 60 and s["lea"] and core <= set(tokens(s["district"])) | set(tokens(s["city"])) and core & set(tokens(s["district"]))]
        if own:
            used[max(own, key=lambda k: highs[k]["n"])] = q
            taken.add(q)
    for k, q in used.items():
        highs[k]["team"], highs[k]["colors"] = list_[q][2], list_[q][3]
        highs[k]["g"][1] = max(highs[k]["g"][1], 12)
    # The younger ones of a district share the colors of its biggest high school.
    by = defaultdict(list)
    for s in highs:
        if s.get("team") is not None and s["lea"]:
            by[s["lea"]].append(s)
    for s in schools:
        if s.get("team") is None and by.get(s["lea"]):
            near = by[s["lea"]]
            own = [h for h in near if key(h["name"])[0] & key(s["name"])[0]]
            h = max(own or near, key=lambda h: h["n"])
            s["team"], s["colors"] = h["team"], h["colors"]
            s["borrowed"] = True
    mf.log(f"{len(used)} of {len(highs)} high schools have their team and colors of {len(list_)}, {sum('team' in s for s in schools)} schools in all; left over: "
           + ", ".join(" ".join(sorted(list_[q][1])) for q in range(len(list_)) if q not in taken)[:1500])


# ------------------------------------------------------------------ where they are

class Addresses:
    """The game's own house numbers (tools/addresses.py)."""
    def __init__(self):
        self.dir = Path(__file__).parents[1] / "game/data/addresses"
        self.streets = {}
        for k, line in enumerate(gzip.open(self.dir / "streets.gz", "rt")):
            p = line.rstrip("\n").split("|")
            if len(p) < 3:
                break
            self.streets[p[0].lower(), p[1]] = (k, [tuple(map(int, t.split("_"))) for t in p[2].split(",")])
        self.files = {}

    def tile(self, i, j):
        r = (i // 32, j // 32)
        if r not in self.files:
            b = gzip.decompress((self.dir / f"{r[0]}_{r[1]}.bin").read_bytes())
            n = struct.unpack_from("<H", b, 4)[0]
            self.files[r] = b, {(x, y): at for x, y, at in (struct.unpack_from("<BBI", b, 6 + 6 * q) for q in range(n))}
        b, at = self.files[r]
        return b, at.get((i % 32, j % 32))

    def find(self, street, zip_):
        """The middle of the building with this address, or None."""
        s = addresses.split_line(street)
        n = addresses.tidy_number(s[0]) if s else None
        got = self.streets.get((addresses.tidy_street(s[1]).lower(), zip_)) if n else None
        best = (61, None)
        for i, j in got[1] if got else []:
            b, p = self.tile(i, j)
            if p is None:
                continue

            def number():
                nonlocal p
                v = k = 0
                while True:
                    c = b[p]
                    p += 1
                    v |= (c & 127) << k
                    k += 7
                    if c < 128:
                        return v
            line = 0
            for _ in range(number()):
                line += number()
                size = number()
                end = p + size
                num = 0
                while line == got[0] and p < end:
                    num += number()
                    v = int.from_bytes(b[p:p + 3], "little")
                    flags = b[p + 3]
                    p += 4
                    if flags & 4:
                        p += 1 + b[p]
                    if abs(num - n[0]) < best[0]:
                        best = (abs(num - n[0]), ((i + (v & 4095) / 4000.0) * 1000.0, (j + 1 - (v >> 12) / 4000.0) * 1000.0))
                p = end
        return best[1]


def place(schools, usgs, grounds, named, places):
    """Gives each its "xy" and how sure that is ("by"), and what of the map has its name."""
    hints = []                     # [xy, key, how good, source, index]
    for q, u in enumerate(usgs):
        hints.append((u["at"], key(u["name"]), 0.10, "usgs", q))
    for q, r in enumerate(grounds):
        if r["name"]:
            hints.append((r["c"], key(r["name"]), 0.12, "grounds", q))
    for q, r in enumerate(named):
        if r["name"]:
            hints.append((r["c"], key(r["name"]), 0.15, "building", q))
    for q, r in enumerate(places):
        if r["name"] and r["operating_status"] != "permanently_closed" and (r["confidence"] or 0) > 0.5:
            hints.append((r["c"], key(r["name"]), 0.0, "place", q))
    tree = cKDTree(np.array([h[0] for h in hints]))
    lats = TO_M.transform(*np.array([h[0] for h in hints]).T, direction="INVERSE")[1]
    by_zip = defaultdict(list)
    for q, u in enumerate(usgs):
        by_zip[u["zip"]].append(q)
    count = Counter()
    book = Addresses()
    for s in schools:
        k = key(s["name"])
        s["home"] = book.find(s["street"], s["zip"])
        if s["at"] is None:
            s["at"] = s["home"]
        found = []
        if s["at"]:
            for q in tree.query_ball_point(s["at"], 2500.0):
                a = alike(k, hints[q][1])
                if a > 0.5:
                    d = float(np.hypot(*np.subtract(hints[q][0], s["at"])))
                    found.append((a + hints[q][2] - d / 4000.0, q))
        else:
            # The directory has only the latitude of the private ones: with the name and the zip code that is enough.
            home = [usgs[u]["at"] for u in by_zip.get(s["zip"], [])]
            for q in np.flatnonzero(np.abs(lats - s["lat"]) < 0.006) if s.get("lat") else [u for u in by_zip.get(s["zip"], [])]:
                a = alike(k, hints[q][1])
                same = hints[q][3] == "usgs" and usgs[q]["zip"] == s["zip"] and tokens(usgs[q]["street"])[:2] == tokens(s["street"])[:2]
                far = min((float(np.hypot(*np.subtract(hints[q][0], h))) for h in home), default=0.0)
                if (a > 0.66 or same) and far < 12000.0:
                    found.append((a + hints[q][2] + (0.4 if same else 0.0) - (abs(lats[q] - s["lat"]) * 40.0 if s.get("lat") else 0.0) - far / 30000.0, q))
        found.sort(reverse=True)
        s["seen"] = [(hints[q][3], hints[q][4]) for v, q in found[:8] if v > found[0][0] - 0.35] if found else []
        if found:
            best = {}
            for v, q in found:
                best.setdefault(hints[q][3], q)
            top = hints[found[0][1]][0]
            for src in ("building", "usgs", "grounds", "place"):
                if src in best and np.hypot(*np.subtract(hints[best[src]][0], top)) < 400:
                    s["xy"], s["by"] = hints[best[src]][0], src
                    break
        elif s["at"]:
            s["xy"], s["by"] = s["at"], "address"
        else:
            s["xy"], s["by"] = None, "nothing"
        count[s["by"]] += 1
        # The federal list has no dashes, dots and apostrophes and cuts long names off: others have them.
        plain = lambda n: re.sub(r"[^a-z]", "", n.lower().replace("saint", "st").replace("&", "and"))  # noqa: E731
        for what, q in s["seen"]:
            n = {"usgs": usgs, "building": named, "grounds": grounds, "place": places}[what][q]["name"]
            if plain(n) == plain(s["name"]) and n.upper() != n:
                s["name"] = tidy(n)
                break
    mf.log("found by:", dict(count))


# Not a school from first to twelfth grade, or no more than a hut.
OTHER = re.compile(r"college|universit|nursing|driving|beauty|cosmet|barber|bible|museum|early (childhood|learning|education)|pre-?k\b|pre-?school|nursery|day ?care|kinder ?care|head ?start|child(ren'?s)? (care|center|development)|administrat|office|community center|"
                   r"court ?house|county|city hall|township hall|adult|training|biological|school-? ?house|districts?\b|academy of art|music|dance|karate|martial|swim|police|church$|chapel|bus |garage|transport|maintenance|storage|stadium|heavy equip|field ?house|gymnasium|press box|concession|"
                   r"recreation|public schools|community schools|area schools|robotics|learning center$|\bdnr\b|camp\b|detention|juvenile|" + HOMES + r"|hospital|virtual|online|cyber|credit union|medical|psychology|trade and commerce|manufactur|apartment|lofts|condo|senior living|club|library|"
                   r"law school|school of medicine|ballet|gymnastics|boat building|jewish institute|\.com\b|holy cross services|semi academy|resource center|consolidated schools|center programs|student services|job corps|"
                   r"primrose school|goddard school|planet kids|early impressions", re.I)


def leftovers(schools, usgs, grounds, named, places):
    """Schools that stand on the maps but not in the federal lists: private ones that didn't answer the survey, and
    ones that closed (closed for sure where the map says so)."""
    at = [s["xy"] for s in schools if s["xy"]]
    keys = [key(s["name"]) for s in schools if s["xy"]]
    seen = {q for s in schools for what, q in s["seen"] if what == "usgs"}
    spots = cKDTree(np.array([p["c"] for p in places]))
    out = []
    count = Counter()

    def free(xy, k, g=None):
        for a, b in zip(at, keys):
            d = abs(a[0] - xy[0]) + abs(a[1] - xy[1])
            if d < 1500 and (d < 120 or alike(k, b) > 0.75 or g is not None and shapely.contains_xy(g, *a)):
                return False
        return True

    def add(name, xy, by, q, code=0, street="", city="", zip_="", shut=False):
        level = key(name)[1]
        g = [6, 8] if code == 73004 or "m" in level else [9, 12] if code == 73005 or "h" in level else [0, 5] if code == 73003 or "e" in level else [0, 8]
        out.append({"id": f"M{len(out)}", "name": tidy(name), "district": "", "lea": "", "kind": "", "g": g, "n": 0, "charter": False, "private": True, "street": street, "city": city, "zip": zip_,
                    "at": xy, "xy": xy, "by": by, "seen": [(by, q)], "since": 0, "guess": not level, "shut": shut})
        at.append(xy)
        keys.append(key(name))
        count[by, "closed" if shut else ""] += 1

    for q, u in enumerate(usgs):
        k = key(u["name"])
        if q in seen or OTHER.search(u["name"]) or not free(u["at"], k):
            continue
        near = [p for p in (places[j] for j in spots.query_ball_point(u["at"], 300)) if alike(k, key(p["name"])) > 0.7]
        add(u["name"], u["at"], "usgs", q, u["code"], u["street"], u["city"], u["zip"], any(p["operating_status"] == "permanently_closed" for p in near))
    for by, rows in (("grounds", grounds), ("building", named)):
        for q, r in enumerate(rows):
            if not r["name"] or r["class"] not in ("school", None) or r["class"] is None and by == "grounds" or OTHER.search(r["name"]) or not re.search(r"school|academy|elementary|junior high|montessori", r["name"], re.I):
                continue
            if by == "building" and (r["g"].area < 700 or r["class"] is None and r["g"].area < 1200) or by == "grounds" and r["g"].area < 2500 or not free(r["c"], key(r["name"]), r["g"] if by == "grounds" else None):
                continue
            add(r["name"], r["c"], by, q, shut=bool(re.search(r"\bclosed|former|abandoned", r["name"], re.I)))
    mf.log(f"{len(out)} more from the maps:", dict(count))
    return out


def schools(cache: Path):
    list_ = public(cache)
    more, since = private(cache)
    list_ += more
    for s in list_:
        s["since"] = since.get(s["id"].lstrip("P"), since.get(s["id"], 0))
    usgs = structures(cache)
    grounds, sports, named, places = on_the_map(cache)
    mf.log(f"{len(usgs)} schools of the USGS, {len(grounds)} grounds, {len(named)} buildings, {len(places)} places, {len(sports)} fields and playgrounds")
    place(list_, usgs, grounds, named, places)
    list_ += leftovers(list_, usgs, grounds, named, places)
    give_teams(list_)
    return list_, usgs, grounds, sports, named, places


if __name__ == "__main__":
    import pickle
    import sys
    r = schools(Path(sys.argv[1]))
    pickle.dump(r, open(sys.argv[2], "wb"))
