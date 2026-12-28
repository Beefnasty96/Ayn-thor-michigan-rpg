"""Real hotel chains and what they are called in the game.

BRANDS: [our name, what the real one's name looks like, kind, floors where nothing else is known, walls (LOOKS in hotels.gd)]. The
place in the list is the number in the data ("br"), so new ones go at the end; hotels.gd has the colors and jokes of each in
the same order (tools/hotels.py checks that).

Kinds: "m" motel with the doors outside, "l" a low hotel with corridors (two to four floors), "h" a full hotel with a restaurant and
halls, "s" suites with kitchens, "w" one with a water park.

Hotels without a chain, and those that a chain only runs under their own name (Autograph, Curio, Tapestry, Ascend, Tribute,
Graduate), keep their real names."""
import re

BRANDS = [
    ("Horriday Inn Express", r"holiday inn express|\bhie\b", "l", 3, "beige"),
    ("Horriday Inn", r"holiday inn", "h", 4, "beige"),
    ("Hamsterton Inn", r"^hampton\b|hampton (inn|by|hilton|suites)", "l", 3, "sand"),
    ("Discomfort Inn", r"comfort (inn|suites)", "l", 3, "sand"),
    ("Low Quality Inn", r"quality (inn|hotel|suites)", "l", 2, "cream"),
    ("Worst Western", r"best western", "l", 2, "stucco"),
    ("Motel 6 Feet Under", r"motel ?6\b|motel six", "m", 2, "white"),
    ("Studio 6 Feet Under", r"studio ?6\b", "s", 3, "white"),
    ("Super Ate", r"super ?(8|eight)\b", "l", 2, "tudor"),
    ("Dazed Inn", r"days? inn|days hotel", "l", 2, "cream"),
    ("Leaky Roof Inn", r"red roof", "m", 2, "cream"),
    ("Unfairfield Inn", r"fairfield", "l", 3, "beige"),
    ("Graveyard by Scarriott", r"^courtyard\b|courtyard (by )?mar", "l", 3, "sand"),
    ("Resistance Inn by Scarriott", r"residence inn", "s", 3, "beige"),
    ("ClownePlace Suites by Scarriott", r"towne ?place", "s", 4, "beige"),
    ("Sinkhole Suites by Scarriott", r"spring ?hill suites", "l", 4, "sand"),
    ("Smelta Hotels by Scarriott", r"\bdelta hotels?\b", "h", 6, "sand"),
    ("JayWalk Scarriott", r"\bj\.? ?w\.? marriott", "h", 20, "glass"),
    ("Scarriott", r"^(?!.*(courtyard|fairfield|residence|autograph)).*\bmarriott( hotel|\b)", "h", 6, "sand"),
    ("Hellton Garbage Inn", r"hilton garden", "h", 5, "sand"),
    ("Homeworse Suites by Hellton", r"homewood", "s", 3, "beige"),
    ("Home2Late Suites by Hellton", r"home ?2", "s", 4, "bright"),
    ("TroubleTree by Hellton", r"double ?tree", "h", 6, "sand"),
    ("Embarrassy Suites by Hellton", r"embassy suites", "h", 7, "sand"),
    ("Fals by Hellton", r"^tru\b|tru by hilton", "l", 4, "bright"),
    ("Short Circuit by Hellton", r"\bspark by hilton|^spark\b", "l", 3, "white"),
    ("Canopee by Hellton", r"canopy by hilton", "h", 6, "bright"),
    ("Hellton", r"^(?!.*(hampton|garden|homewood|home2|double|embassy|curio|tapestry|graduate)).*\bhilton\b", "h", 8, "sand"),
    ("Riott Place", r"hyatt place", "l", 5, "bright"),
    ("Riott House", r"hyatt house|hyatt summerfield", "s", 4, "bright"),
    ("Riott Regency", r"\bhyatt\b(?!.*st\. louis)", "h", 10, "glass"),
    ("Decaymont Inn", r"baymont", "l", 3, "cream"),
    ("La Cucaracha Inn", r"la quinta", "l", 3, "stucco"),
    ("Ramadamage", r"\bramada", "h", 3, "cream"),
    ("Knightmare Inn", r"knights inn", "m", 1, "tudor"),
    ("Econo Louse", r"econo ?lodge", "m", 2, "white"),
    ("Roadkill Inn", r"rodeway", "m", 2, "cream"),
    ("No Sleep Inn", r"\bsleep inn", "l", 3, "beige"),
    ("Expired Stay America", r"extended stay america", "s", 3, "tan"),
    ("Scandalwood Suites", r"candlewood", "s", 3, "beige"),
    ("Strayridge Suites", r"staybridge", "s", 3, "tan"),
    ("AmeriCan't", r"americ ?inn", "l", 2, "cream"),
    ("America's Worst Value Inn", r"americas? best value|america[’'`]?s best (value )?inn|\babvi\b", "m", 2, "cream"),
    ("Contrary Inn & Suites", r"country inns? (&|and) suites", "l", 3, "cream"),
    ("Gravelodge", r"travelodge|trave-lodge", "m", 2, "white"),
    ("Microbetel Inn", r"microtel", "l", 3, "cream"),
    ("Radishson", r"radisson", "h", 6, "sand"),
    ("Scareaton", r"^(?!.*four points).*sheraton", "h", 8, "sand"),
    ("The Wastin", r"\bwestin\b", "h", 12, "glass"),
    ("Frowne Plaza", r"crowne plaza", "h", 8, "sand"),
    ("Four Pints by Scareaton", r"four points", "h", 5, "sand"),
    ("Coward Johnson", r"howard johnson|\bhojo\b", "m", 2, "white"),
    ("Dreary Inn", r"\bdrury\b", "h", 6, "tan"),
    ("Wrongate", r"wingate", "l", 3, "beige"),
    ("Thornhawk Suites", r"hawthorn suites|hawthorn (ext|by)", "s", 3, "beige"),
    ("MudSpring Suites", r"wood ?spring", "s", 4, "tan"),
    ("Not My Place", r"^my place\b", "s", 3, "tan"),
    ("Livid Hotels", r"\bavid\b", "l", 4, "bright"),
    ("Scambria", r"\bcambria\b", "h", 6, "bright"),
    ("Carrion Inn", r"\bclarion\b", "h", 3, "cream"),
    ("PainStay Suites", r"main ?stay suites", "s", 3, "tan"),
    ("Subhuman Studios", r"\bsuburban (studios|extended)", "s", 3, "tan"),
    ("Oddly Hotels", r"^even hotel|\beven hotels?\b", "l", 4, "bright"),
    ("Hotel Indigone", r"hotel indigo", "h", 6, "brick"),
    ("Unsure Stay", r"sure ?stay", "l", 2, "white"),
    ("Mediocre Wolf Lodge", r"great wolf", "w", 4, "log"),
    ("No AC Hotels by Scarriott", r"^ac hotels?\b", "h", 7, "glass"),
    ("Aloof Hotels", r"\baloft\b", "h", 5, "bright"),
    ("Elephant by Wastin", r"^element\b", "s", 6, "bright"),
    ("Goner Hotels", r"^garner\b|garner hotel", "l", 3, "white"),
    ("OH NO Rooms", r"\boyo\b", "m", 2, "white"),
    ("HomeClowne Studios", r"hometowne studios", "s", 3, "tan"),
    ("The Ominous", r"\bomni\b", "h", 6, "brick"),
    ("Budget Ghost", r"budget host", "m", 1, "white"),
    ("Scottish Sins", r"scottish inns?", "m", 2, "white"),
    ("Cobbled Stone Hotel", r"cobblestone (hotel|inn)", "l", 3, "beige"),
    ("Grandstay... Away", r"grand ?stay", "s", 3, "beige"),
    ("Victory Sin", r"victory inn", "m", 2, "cream"),
    ("Magnuson't Hotel", r"magnuson", "l", 2, "white"),
    ("Value Lace", r"value ?place", "s", 4, "tan"),
    ("MGM Bland", r"\bmgm grand\b", "h", 17, "glass"),
    ("Ritz-Carcass", r"ritz[- ]carlton", "h", 10, "sand"),
    ("Atwell't Suites", r"^atwell|atwell suites", "l", 4, "bright"),
    ("So-Nasty Simply Suites", r"sonesta", "s", 3, "beige"),
    ("Windbag Garden", r"wyndham", "h", 5, "sand"),
]
# Under these a hotel goes by its own name.
OWN_NAME = re.compile(r"autograph|curio|tapestry|ascend|tribute|graduate|trademark|dolce|destination by|joie|unbound|luxury collection|design hotels|small luxury|vignette", re.I)
_RE = [re.compile(b[1], re.I) for b in BRANDS]


def brand_of(*texts):
    """Number of the chain that the first of the texts to name one names, or -1."""
    for t in texts:
        if not t or OWN_NAME.search(t):
            continue
        for k, r in enumerate(_RE):
            if r.search(t):
                return k
    return -1
