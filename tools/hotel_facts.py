"""What is known of famous hotels in Michigan, by hand, for tools/hotels.py. Years are when the building (or its oldest part) opened.

FACTS: [what the name looks like, town or "", name in the game or "" for the one it has, year, kind or "", walls or "", [(latitude, longitude) of each of
its buildings] or [] where the lists and the map already agree]. A chain keeps the parody name of hotel_brands.py; "+" before a name
puts the real name of the building behind it.

Kinds as in hotel_brands.py, and "i" a small inn like a house, "c" a casino with a hotel, "r" a big resort. Walls: LOOKS in hotels.gd."""

FACTS = [
    # Mackinac Island: no cars, all wood and white paint.
    (r"^grand hotel$", "mackinac", "", 1887, "h", "victorian", [(45.85100, -84.62620)]),
    (r"^mission point resort$", "mackinac", "", 1954, "r", "victorian", [(45.85164, -84.60513), (45.85133, -84.60659), (45.85092, -84.60633), (45.85116, -84.60876)]),
    (r"^island house hotel$", "mackinac", "", 1852, "h", "victorian", [(45.85118, -84.61387)]),
    (r"^murray hotel$", "", "", 1882, "l", "victorian", []),
    (r"^chippewa hotel$", "", "", 1902, "l", "victorian", []),
    (r"^lake view hotel$", "mackinac", "", 1858, "h", "victorian", []),
    (r"^iroquois hotel$", "", "", 1902, "l", "victorian", []),
    (r"^lilac tree", "", "", 0, "l", "victorian", []),
    (r"stonecliffe", "", "", 1904, "l", "tudor", []),
    (r"^windermere", "mackinac", "", 1904, "l", "victorian", []),
    # Detroit
    (r"westin|book[- ]cadillac", "detroit", "+Book Cadillac", 1924, "h", "brick", [(42.33205, -83.05021)]),
    (r"whitney|aloft hotels?$", "detroit", "Hotel David Whitney", 1915, "h", "stone", [(42.33557, -83.05022)]),
    (r"^detroit foundation hotel$", "", "", 1929, "h", "stone", []),
    (r"^shinola hotel$", "", "", 2018, "h", "brick", [(42.33440, -83.04846), (42.33454, -83.04857)]),
    (r"^the siren hotel$", "", "", 1926, "l", "brick", []),
    (r"^element", "detroit", "+Metropolitan Building", 1925, "s", "stone", [(42.33555, -83.04897)]),
    (r"fort shelby", "detroit", "+Fort Shelby", 1917, "h", "brick", []),
    (r"fort pontchartrain", "", "Fort Pontchartrain Hotel", 1965, "h", "glass", []),
    (r"^the atheneum|^atheneum suite", "detroit", "", 1993, "h", "sand", []),
    (r"^roberts riverwalk", "", "", 1900, "h", "brick", []),
    (r"^trumbull and porter|trumbell", "detroit", "Trumbull & Porter Hotel", 1965, "h", "brick", [(42.32705, -83.06509)]),
    (r"^leland hotel$", "", "", 1927, "h", "brick", []),
    (r"^hotel st\.? regis", "detroit", "", 1965, "h", "stone", []),
    (r"^mgm grand detroit$", "detroit", "", 2007, "c", "glass", []),
    (r"^motorcity casino", "detroit", "", 1915, "c", "glass", []),
    (r"greektown", "detroit", "Greektown Casino", 2000, "c", "sand", [(42.33474, -83.04113), (42.33484, -83.04185)]),
    # Around Detroit
    (r"dearborn inn|^edisons", "dearborn", "The Dearborn Inn", 1931, "h", "brick", [(42.29679, -83.22788), (42.29624, -83.22755)]),
    (r"^the henry\b", "dearborn", "The Henry", 1989, "h", "glass", [(42.32031, -83.21690)]),
    (r"townsend hotel", "birmingham", "The Townsend Hotel", 1988, "h", "brick", []),
    (r"^daxton", "birmingham", "Daxton Hotel", 2021, "h", "stone", []),
    (r"^royal park hotel$", "", "", 2004, "h", "brick", []),
    (r"^st\.? john.?s", "plymouth", "The Inn at St. John's", 1948, "r", "brick", []),
    (r"^botsford inn$", "", "", 1836, "i", "victorian", []),
    (r"^holly hotel$", "", "", 1891, "i", "brick", []),
    (r"somerset inn", "troy", "Somerset Inn", 0, "h", "brick", []),
    # Ann Arbor, Lansing, Jackson, Kalamazoo
    (r"^bell tower hotel$", "ann arbor", "", 1946, "l", "brick", []),
    (r"^weber", "", "Weber's Hotel", 1970, "h", "stone", []),
    (r"dahlmann campus inn|graduate", "ann arbor", "Graduate Ann Arbor", 1970, "h", "brick", [(42.28145, -83.74151)]),
    (r"^kensington hotel|^the kensington", "ann arbor", "", 0, "h", "brick", []),
    (r"^kellogg hotel", "", "Kellogg Hotel & Conference Center", 1951, "h", "brick", []),
    (r"^english inn", "", "", 1928, "i", "tudor", []),
    (r"^henderson castle$", "", "", 1895, "i", "stone", []),
    (r"radisson plaza", "kalamazoo", "", 1975, "h", "brick", []),
    (r"national house", "marshall", "National House Inn", 1835, "i", "brick", []),
    (r"doubletree|mccamly", "battle creek", "+McCamly Plaza", 1981, "h", "brick", [(42.31869, -85.18439)]),
    # The west side
    (r"amway grand", "", "Amway Grand Plaza", 1913, "h", "brick", [(42.96680, -85.67299), (42.96681, -85.67251), (42.96670, -85.67419)]),
    (r"^cityflatshotel", "grand rapids", "CityFlats Hotel", 1920, "l", "brick", []),
    (r"^canopy", "grand rapids", "", 2020, "h", "brick", [(42.96008, -85.67046)]),
    (r"^haworth hotel$", "", "", 1997, "h", "brick", []),
    (r"^the warm friend$", "", "The Warm Friend Hotel", 1925, "h", "tudor", []),
    (r"^(historic )?hotel nichols$", "", "", 1924, "l", "victorian", []),
    (r"boulevard inn", "joseph", "The Boulevard Inn", 0, "l", "brick", [(42.10781, -86.48438)]),
    (r"harbor grand", "", "The Harbor Grand", 1994, "l", "shingle", []),
    (r"inn at harbor shores", "", "", 2014, "h", "stone", []),
    (r"^portage point (inn|resort)$", "", "", 1903, "r", "victorian", []),
    # Frankenmuth, Midland, the middle
    (r"bavarian inn lodge", "", "", 1986, "w", "alpine", [(43.32682, -83.73701)]),
    (r"zehnder.*splash", "", "Zehnder's Splash Village", 2005, "w", "alpine", []),
    (r"^the h hotel$", "", "", 1968, "h", "brick", []),
    (r"^doherty hotel$", "", "", 1924, "h", "brick", []),
    (r"^soaring eagle casino & resort", "", "", 1998, "c", "sand", []),
    # Up north
    (r"^grand traverse resort", "", "Grand Traverse Resort & Spa", 1980, "r", "glass", [(44.77834, -85.48798)]),
    (r"^park place hotel", "", "Park Place Hotel", 1930, "h", "brick", []),
    (r"^perry hotel$|stafford.s perry", "petoskey", "Stafford's Perry Hotel", 1899, "h", "yellow", []),
    (r"bay view inn", "bear creek", "Stafford's Bay View Inn", 1886, "l", "victorian", []),
    (r"terrace inn", "petoskey", "The Terrace Inn", 1911, "l", "victorian", [(45.38357, -84.93719)]),
    (r"inn at bay harbor", "", "The Inn at Bay Harbor", 1998, "h", "victorian", []),
    (r"^crystal mountain", "", "Inn at the Mountain, Crystal Mountain", 0, "l", "log", [(44.51941, -85.99093)]),
    (r"shanty creek.*legend", "", "Lakeview Hotel, Shanty Creek", 1962, "h", "log", [(44.94883, -85.18538)]),
    (r"^treetops resort", "", "Treetops Resort", 1954, "r", "log", []),
    (r"^garland", "", "Garland Lodge", 1985, "r", "log", []),
    (r"^otsego resort", "", "", 1939, "r", "log", []),
    (r"douglas lake|^hotel douglas|douglas house", "lovells", "", 1916, "i", "log", []),
    # The Upper Peninsula
    (r"^(ramada .*|hotel )ojibway", "sault", "Hotel Ojibway", 1927, "h", "brick", []),
    (r"^landmark inn$", "marquette", "", 1930, "h", "brick", []),
    (r"^house of ludington", "", "", 1865, "i", "tudor", []),
    (r"^laurium manor", "", "", 1908, "i", "stone", []),
    (r"^keweenaw mountain lodge", "", "", 1934, "r", "log", []),
    (r"^thunder bay inn$", "", "", 1911, "i", "victorian", []),
    (r"big bay (point )?lighthouse", "", "Big Bay Point Lighthouse Inn", 1896, "i", "brick", []),
    (r"^island resort", "", "Island Resort & Casino", 1987, "c", "glass", []),
    (r"^firekeepers", "", "FireKeepers Casino Hotel", 2009, "c", "sand", []),
    (r"^four winds casino new buffalo", "", "", 2007, "c", "log", []),
    (r"^gun lake casino", "", "", 2011, "c", "sand", []),
]

# In the lists, but these buildings are something else (latitude, longitude).
NOT_THESE = [(43.32680, -83.73984), (42.33488, -83.04841)]
