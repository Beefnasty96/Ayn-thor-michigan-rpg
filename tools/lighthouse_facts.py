"""What each lighthouse of Michigan looks like and where it stands: the hand made list behind tools/lighthouses.py.

Heights, shapes and colors: Wikipedia's articles and the Lighthouse Directory of Russ Rowlett (University of North Carolina).
Places: the coordinates there, moved onto the tower with the map's own buildings and the USGS's laser scans.
Heights are in feet, from the ground to the tip of the lantern, as the sources have them; everything else is in meters.
In a light's own space the tower stands at (0, 0), x to the right, z towards whoever looks at its front."""

LIGHTS = []

# Longitude and latitude as Wikipedia's list of lighthouses in Michigan has them. Many are some 50 m off: see `move` and `fit`.
PLACES = {
    'Detroit River Light': (-83.14068, 42.00075),
    'Mariners Memorial (River Rouge) Light': (-83.11128, 42.27101),
    'Tri-Centennial Light of Detroit': (-83.02509, 42.33229),
    'William Livingstone Memorial Light': (-82.95431, 42.34702),
    'Windmill Point Light': (-82.92996, 42.35756),
    'Peche Island Rear Range Light': (-82.9172, 42.3536),
    'Miller Memorial Light': (-82.87917, 42.46375),
    'St. Clair Flats Old Channel Front Range Light': (-82.69472, 42.5375),
    'St. Clair Flats Old Channel Rear Range Light': (-82.69472, 42.5375),
    'Fort Gratiot Light': (-82.42247, 43.0063),
    'Port Sanilac Light': (-82.5402, 43.42901),
    'Harbor Beach Light': (-82.63167, 43.845),
    'Pointe aux Barques Light': (-82.79333, 44.02333),
    'Caseville Harbor Light': (-83.27278, 43.94347),
    'Charity Island Light': (-83.43556, 44.03139),
    'Saginaw River Rear Range Light': (-83.85056, 43.6355),
    'Tawas Point Light': (-83.449, 44.254),
    'Au Sable North Pierhead Light': (-83.3165, 44.40662),
    'Sturgeon Point Light': (-83.27272, 44.71269),
    'Alpena Light': (-83.4229, 45.06042),
    'Middle Island Light': (-83.32111, 45.19306),
    'Presque Isle Light (old)': (-83.47828, 45.34203),
    'Forty Mile Point Light': (-83.91333, 45.48667),
    'Bois Blanc Light': (-84.422, 45.811),
    'Poe Reef Light': (-84.36167, 45.695),
    'Fourteen Foot Shoal Light': (-84.435, 45.67981),
    'Cheboygan Crib Light': (-84.465, 45.6568),
    'Cheboygan River Front Range Light': (-84.47276, 45.64739),
    'Martin Reef Light': (-84.14833, 45.91333),
    'DeTour Reef Light': (-83.90305, 45.94892),
    'Pipe Island Light': (-83.8993, 46.01633),
    "Round Island Light (St. Mary's River)": (-84.01993, 46.10897),
    'Winter Point Range Front Light': (-84.14409, 46.22608),
    'Vidal Shoals Channel Range Front Light': (-84.36374, 46.5045),
    'Round Island Light': (-84.61658, 45.83717),
    'Round Island Passage Light': (-84.615, 45.84333),
    'Old Mackinac Point Light': (-84.72944, 45.7875),
    'Wawatam Light': (-84.71527777777779, 45.865833333333335),
    'St. Helena Island Light': (-84.86333, 45.855),
    'Waugoshance Light': (-85.09111, 45.78611),
    'White Shoal Light': (-85.13528, 45.84222),
    'Grays Reef Light': (-85.15333, 45.76667),
    'Ile aux Galets Light': (-85.17306, 45.67639),
    'Little Traverse Light': (-84.97741, 45.41919),
    'Little Traverse Modern Light': (-84.97741, 45.41919),
    'Beaver Island Harbor Light': (-85.50861, 45.74278),
    'Squaw Island Light': (-85.58713, 45.8399),
    'North Manitou Shoal Light': (-85.95713, 45.021),
    'Grand Traverse Light': (-85.55, 45.21),
    'Mission Point Light': (-85.47947, 44.99131),
    'Point Betsie Light': (-86.2552, 44.6913),
    'Frankfort Light': (-86.2522, 44.6306),
    'Manistee North Pierhead Light': (-86.3464, 44.2517),
    'Big Sable Point Light': (-86.51444, 44.05772),
    'Ludington North Breakwater Light': (-86.46937, 43.95361),
    'Pentwater North Pierhead Light': (-86.44028, 43.78083),
    'Little Sable Point Light': (-86.53889, 43.65167),
    'White River Light': (-86.42433, 43.37473),
    'Muskegon Pier Light': (-86.34126, 43.22665),
    'Grand Haven South Pierhead Inner Light': (-86.25381, 43.05725),
    'Grand Haven South Pierhead Entrance Light': (-86.25592, 43.05694),
    'Grand Haven North Pierhead Light': (-86.25589, 43.05817),
    'Holland Harbor Light': (-86.21242, 42.77269),
    'St. Joseph North Pier Inner Light': (-86.49348, 42.1161),
    'St. Joseph North Pier Outer Light': (-86.49456, 42.11633),
    'Cedar River Light': (-87.35103, 45.40735),
    'Sand Point Light': (-87.04444, 45.74444),
    'Peninsula Point Light': (-86.9666, 45.6682),
    'Minneapolis Shoal Light': (-86.99833, 45.53611),
    'St. Martin Island Light': (-86.7575, 45.50278),
    'Poverty Island Light': (-86.66361, 45.52722),
    'Manistique East Breakwater Light': (-86.24765, 45.94478),
    'Seul Choix Light': (-85.91194, 45.92139),
    'Lansing Shoal Light': (-85.56167, 45.90333),
    'Naubinway Island Light': (-85.44497, 46.0756),
    'Whitefish Point Light': (-84.95667, 46.77056),
    'Crisp Point Light': (-85.25733, 46.75288),
    'Au Sable Light': (-86.13933, 46.67306),
    'Munising Rear Range Light': (-86.66396, 46.41254),
    'Marquette Harbor Light': (-87.37604, 46.54669),
    'Presque Isle Harbor Breakwater Light': (-87.374577, 46.574144),
    'Granite Island Light': (-87.41194, 46.72083),
    'Stannard Rock Light': (-87.22512, 47.18351),
    'Big Bay Point Light': (-87.68194, 46.84028),
    'Huron Island Light': (-87.99833, 46.96333),
    'Sand Point Light (Baraga)': (-88.46685, 46.78337),
    'Portage River (Jacobsville) Light': (-88.41399, 46.97803),
    'Keweenaw Waterway Lower Entrance Light': (-88.4311, 46.96879),
    'Keweenaw Waterway Upper Entrance Light': (-88.63029, 47.23454),
    'Rouleau Point Rear Range Light': (-88.61601, 47.19549),
    'Mendota (Bete Grise) Light': (-87.96667, 47.37417),
    'Gull Rock Light': (-87.66361, 47.41722),
    'Manitou Island Light': (-87.58722, 47.41972),
    'Copper Harbor Light': (-87.86025, 47.47447),
    'Copper Harbor Skeleton Light': (-87.86025, 47.47447),
    'Eagle Harbor Light': (-88.15917, 47.45972),
    'Eagle Harbor Rear Range Light': (-88.15339, 47.45562),
    'Eagle River Light': (-88.29828, 47.41369),
    'Sand Hills Light': (-88.37042, 47.39194),
    'Fourteen Mile Point Light': (-89.12573, 46.99285),
    'Ontonagon Harbor West Breakwater Light': (-89.33084, 46.87947),
    'Passage Island Light': (-88.36558, 48.2237),
    'Rock Harbor Light': (-88.57917, 48.08917),
    'Isle Royale Light': (-88.7612, 47.9479),
    'Rock of Ages Light': (-89.31333, 47.86667),
}

# Colors by name (lighthouse_kit.gd has them): white cream tan (yellow brick) brick red rust orange black gray green yellow
# stone (field stone) sand (sandstone) granite lime (limestone) concrete copper blue brown shingle darkred


def tower(sides, feet, foot, top, color, **more):
    """A tower with walls: `sides` (4, 6, 8, or more for round), half as wide as `foot` below and `top` under the gallery.
    more: lantern, roof, trim: colors; bands: [(from, to, color)] in shares of its height; spiral: a second color;
    lr: half the width of the lantern; brackets: it has an ornate gallery; bare: no lantern, only a lamp on a post"""
    return {"k": "tower", "n": sides, "ft": feet, "r": [foot, top], "c": color, **more}


def frame(feet, foot, top, color, **more):
    """A tower of steel bars. more: legs (4), column: half the width of a pipe with stairs in its middle, room: [from, to] what
    of its height is closed with plates, day: colors of its daymark, lantern: its color or none for a lamp on a post"""
    return {"k": "frame", "ft": feet, "r": [foot, top], "c": color, **more}


def house(where, wide, deep, floors, walls, roof, **more):
    """The keepers' house or fog signal building. where: "front" (the tower stands before its front wall), "in" (inside, at the
    front), "mid" (in the middle), "corner" (inside, at the front to the left), "side" (the tower stands at its left), or a number: a
    passage so many meters long joins them.
    more: half: the upper floor is under the roof, hip: a roof to four sides, flat: a flat one, ridge "x" or "z"; upper: color of its upper floor; plain: machines, nobody lives here"""
    return {"at": where, "w": wide, "d": deep, "f": floors, "c": walls, "roof": roof, **more}


def crib(sides, half, high, color="concrete", **more):
    """What it stands on in the water: so many sides, half as wide as `half`, its top so high over the water."""
    return {"n": sides, "r": half, "h": high, "c": color, **more}


def light(name, year, look, home=None, base=None, at=None, move=(0, 0), fit=None, face=None, **more):
    """at: longitude and latitude, if not those of Wikipedia's list. move: meters east and north from there to the tower.
    fit: meters east and north to the map's building that is this lighthouse: ours gets its middle and its direction.
    face: which way its front looks, in degrees from north."""
    LIGHTS.append({"name": name, "year": year, "tower": look, "house": home, "base": base, "at": at, "move": move, "fit": fit, "face": face, **more})


# ---------------------------------------------------------------- Lake Erie, Detroit River, Lake St. Clair, St. Clair River

light("Detroit River Light", 1885, tower(16, 49, 3.3, 2.5, "white", bands=[(.55, 1, "black")], lantern="black", roof="black"),
      house(0.8, 6.5, 6.0, 1, "white", "red", plain=1), crib(8, 12, 4.5, "granite", long=1.35), face=300)
light("Grosse Ile North Channel Front Range Light", 1906, tower(8, 50, 2.1, 1.45, "white", lantern="black", roof="green"), None, crib(4, 3.6, 1.6, "brown"),
      at=(-83.1378, 42.1690), move=(-212, -20), face=60)
light("Mariners Memorial (River Rouge) Light", 2003, tower(6, 41, 2.3, 1.6, "white", trim="red", lantern="red", roof="red"), None, crib(6, 3.0, .5, "stone", land=1), move=(-1, -3), face=140)
light("Tri-Centennial Light of Detroit", 2003, tower(16, 58, 2.7, 1.9, "white", lantern="white", roof="red", brackets=1), None, None, move=(10, -3), face=170)
light("William Livingstone Memorial Light", 1930, tower(8, 58, 1.75, 1.45, "marble", fluted=1, lantern="bronze", roof="bronze", nogallery=1), None, crib(8, 3.6, .5, "marble", land=1), face=180)
light("Windmill Point Light", 1933, tower(16, 42, 1.7, 1.3, "white", lantern="black", roof="black"), None, crib(8, 3.2, 2.2, "concrete", land=1), move=(7, 3), face=170)
light("Peche Island Rear Range Light", 1983, frame(114, 3.6, .9, "white", day=["red", "white"]), None, crib(16, 5.5, 3.0), face=200)
light("Old Peche Island Rear Range Light", 1908, tower(16, 66, 2.0, 1.3, "white", trim="black", lantern="black", roof="black"), None, crib(8, 2.8, .4, land=1), at=(-82.492, 42.719), move=(8, -4), face=100)
light("Miller Memorial Light", 1960, frame(22, .9, .5, "white"), None, None, move=(-5, -8), roofed=79.0)
light("Lake St. Clair Light", 1941, tower(16, 40, 1.6, 1.5, "white", bands=[(.35, .7, "green")], bare=1), house("mid", 8, 8, 1, "white", "white", flat=1, plain=1), crib(8, 7.0, 2.6), at=(-82.755, 42.465), face=180)
light("St. Clair Flats Old Channel Front Range Light", 1859, tower(16, 23, 1.75, 1.6, "tan", bare=1), None, crib(8, 4.0, 1.9, "stone"), move=(133, 50), face=240)
light("St. Clair Flats Old Channel Rear Range Light", 1859, tower(16, 44, 2.1, 1.5, "tan", lantern="black", roof="black"), None, crib(8, 4.6, 1.9, "stone"), move=(395, 235), face=240)

# ---------------------------------------------------------------- Lake Huron

light("Fort Gratiot Light", 1829, tower(16, 85, 3.8, 2.3, "white", lantern="white", roof="red", brackets=1), house("front", 4.6, 4.6, 1, "white", "red", plain=1), None, move=(3, 1), face=90)
light("Port Sanilac Light", 1886, tower(8, 59, 2.4, 1.6, "white", hour=1, lantern="white", roof="red", brackets=1), house(1.6, 8.2, 11.0, 2, "brick", "darkred", ridge="z", stepped=1, half=1), None, fit=(5, -4), face=90)
light("Harbor Beach Light", 1885, tower(16, 45, 3.3, 2.6, "white", lantern="white", roof="red", decks=[.5]), None, crib(8, 7.0, 3.0), move=(23, 81), face=250)
light("Pointe aux Barques Light", 1857, tower(16, 89, 2.8, 1.8, "white", lantern="white", roof="red", brackets=1), house(2.4, 9.3, 14.0, 2, "white", "red", ridge="z", half=1), None, fit=(-2, -53), face=90)
light("Port Austin Light", 1899, tower(4, 60, 2.45, 2.1, "tan", lantern="black", roof="red"), house("corner", 11.5, 10.0, 1, "tan", "red", hip=1), crib(8, 11.0, 4.5), at=(-82.9824, 44.0821), fit=(4, -10), face=0)
light("Caseville Harbor Light", 2001, tower(4, 38, 1.8, 1.6, "white", lantern="white", roof="red"), None, None, face=0, clear=1)
light("Gravelly Shoal Light", 1939, tower(4, 65, 2.5, 2.1, "white", deco=1, bare=1, mast="black"), None, crib(16, 7.6, 3.6), at=(-83.5383, 44.0200), face=200)
light("Charity Island Light", 1857, tower(16, 45, 2.2, 1.6, "white", lantern="black", roof="black"), None, None, face=0)
light("Saginaw River Rear Range Light", 1876, tower(4, 55, 2.3, 1.8, "white", lantern="white", roof="red"), house("front", 9.6, 9.4, 2, "white", "red", ridge="z"), None, fit=(10, -3), face=180)
light("Tawas Point Light", 1876, tower(16, 67, 2.45, 1.5, "white", lantern="gray", roof="red", brackets=1), house(3.0, 8.0, 10.0, 2, "brick", "darkred", ridge="z", half=1), None, fit=(-43, -19), face=165)
light("Au Sable North Pierhead Light", 1980, tower(12, 25, .95, .95, "white", bands=[(.45, .65, "green")], bare=1), None, crib(8, 2.4, 1.9), move=(-168, 12), face=90)
light("Sturgeon Point Light", 1869, tower(16, 71, 2.45, 1.55, "white", lantern="white", roof="red", gallery="red", brackets=1), house(2.2, 7.6, 9.6, 2, "white", "red", ridge="z", half=1), None, fit=(-3, 1), face=77)
light("Alpena Light", 1914, frame(34, 2.6, 1.3, "red", room=[.5, 1], lantern="red", roof="red"), None, crib(4, 4.2, 2.0), move=(-10, -7), face=180)
light("Thunder Bay Island Light", 1832, tower(16, 50, 2.7, 1.9, "white", lantern="red", roof="red", gallery="red"), house(3.2, 8.6, 11.0, 2, "white", "red", ridge="z"), None, at=(-83.1944, 45.0373), fit=(6, -3), face=72)
light("Middle Island Light", 1905, tower(16, 71, 2.7, 1.8, "white", bands=[(.42, .60, "orange")], lantern="black", roof="black", brackets=1), house("front", 3.6, 3.6, 1, "white", "red", plain=1), None, move=(7, 17), face=37)
light("Presque Isle Light (old)", 1840, tower(16, 38, 2.75, 1.7, "white", lower="stone", lantern="black", roof="black"), None, None, move=(1, 2), face=100)
light("Presque Isle Light (new)", 1871, tower(16, 109, 2.95, 1.9, "white", lantern="black", roof="red", gallery="black", brackets=1), house(3.0, 8.6, 8.6, 2, "brick", "darkred", ridge="z", half=1), None, at=(-83.4922, 45.3564), move=(-10, 13), face=237)
light("Forty Mile Point Light", 1897, tower(4, 52, 2.0, 1.85, "white", back="brick", lantern="black", roof="black"), house("in", 17.0, 10.5, 2, "brick", "darkred", ridge="x"), None, fit=(-25, -56), face=21)
light("Spectacle Reef Light", 1874, tower(16, 93, 4.9, 2.8, "lime", lantern="lime", roof="red", brackets=1), house(0.8, 7.0, 7.0, 1, "lime", "red", plain=1), crib(4, 14.0, 3.7), at=(-84.1406, 45.7729), face=0)
light("Bois Blanc Light", 1867, tower(4, 38, 1.75, 1.6, "tan", lantern="white", roof="black"), house("front", 7.6, 11.0, 2, "tan", "shingle", ridge="z", half=1), None, fit=(81, -47), face=85)
light("Poe Reef Light", 1929, tower(4, 60, 2.2, 2.0, "white", bands=[(0, .60, "black"), (.88, 1, "black")], lantern="black", roof="red"), house("mid", 9.2, 9.2, 3, "white", "white", flat=1, bands=[(0, .36, "black"), (.93, 1, "black")]), crib(4, 9.8, 5.8), face=0)
light("Fourteen Foot Shoal Light", 1930, tower(16, 55, 1.85, 1.35, "white", lantern="white", roof="red"), house("mid", 10.2, 8.6, 1, "white", "red", ridge="x", plain=1), crib(4, 7.7, 4.5), face=0)
light("Cheboygan Crib Light", 1884, tower(8, 25, 1.75, 1.35, "white", trim="red", lantern="red", roof="red"), None, crib(8, 3.0, .9, land=1), fit=None, move=(-39, -67), face=0)
light("Cheboygan River Front Range Light", 1880, tower(4, 45, 1.7, 1.6, "white", lantern="white", roof="red", stripe="red"), house("front", 7.6, 12.0, 2, "white", "darkred", ridge="z", half=1), None, fit=(2, -5), face=0)
light("Martin Reef Light", 1927, tower(4, 65, 2.45, 2.2, "white", lantern="white", roof="red"), house("mid", 8.6, 8.6, 3, "white", "red", flat=1), crib(4, 10.0, 5.0), face=180)
light("Calcite Pierhead Light", 1928, frame(45, 2.4, 1.0, "white", lantern="white", roof="red"), None, crib(4, 3.6, 2.4), at=(-83.7778, 45.4155), face=45)

# ---------------------------------------------------------------- St. Marys River

light("DeTour Reef Light", 1931, tower(4, 63, 2.3, 2.05, "white", lantern="black", roof="red"), house("mid", 9.6, 9.6, 2, "white", "white", flat=1), crib(4, 9.2, 6.2), face=180)
light("Frying Pan Island Light", 1882, tower(16, 18, 1.55, 1.4, "white", lantern="white", roof="red"), None, crib(8, 2.6, .4, land=1), face=0, at=(-84.3385, 46.4995), move=(-10, -10))
light("Pipe Island Light", 1888, tower(8, 44, 2.3, 2.1, "white", bare=1, mast="black", day=["red", "white"]), house(2.4, 9.0, 11.0, 2, "white", "shingle", ridge="z", half=1), None, fit=(-2, 8), face=180)
light("Round Island Light (St. Mary's River)", 1892, tower(4, 45, 1.75, 1.65, "white", lantern="white", roof="black"), house("front", 7.6, 9.0, 2, "white", "shingle", ridge="z", half=1), None, move=(0, 0), face=90)
light("Winter Point Range Front Light", 1892, frame(42, 1.5, 1.0, "gray", day=["red", "white"]), None, crib(8, 3.0, 2.0), move=(-1, 1), face=150)
light("Vidal Shoals Channel Range Front Light", 1899, frame(28, 1.4, .9, "gray", day=["red", "white"]), None, crib(4, 2.4, .4, land=1), move=(0, 1), face=300)
light("Six Mile Point Range Front Light", 1907, tower(16, 20, 1.6, 1.35, "white", bare=1), None, crib(8, 2.4, .3, land=1), at=(-83.9010, 45.9945), move=(15, -5), face=90)
light("Six Mile Point Range Rear Light", 1907, tower(16, 49, 1.6, 1.25, "white", lantern="white", roof="black"), None, crib(8, 2.4, .3, land=1), at=(-84.3560, 45.9985), move=(198, -60), face=180)

# ---------------------------------------------------------------- Straits of Mackinac

light("Round Island Light", 1895, tower(4, 53, 1.95, 1.75, "white", bands=[(0, .46, "red")], lantern="black", roof="black"), house("corner", 11.2, 9.6, 2, "red", "darkred", ridge="z", upper="white"), None, fit=(-25, 5), face=0)
light("Round Island Passage Light", 1947, tower(8, 60, 1.9, 1.6, "white", bands=[(0, .12, "red")], bare=1, deco=1), house("mid", 7.0, 7.0, 1, "white", "white", flat=1, plain=1), crib(4, 6.3, 3.4), move=(-38, -31), face=0)
light("Old Mackinac Point Light", 1892, tower(16, 50, 2.35, 2.1, "tan", lantern="black", roof="black", brackets=1), house("side", 14.0, 9.6, 2, "tan", "red", ridge="x"), None, fit=(-1, 1), face=0)
light("McGulpin Point Light", 1869, tower(8, 40, 1.75, 1.6, "tan", lantern="black", roof="red", corner=1), house("front", 8.6, 11.4, 2, "tan", "shingle", ridge="z", gothic=1, half=1), None, at=(-84.773056, 45.787077), fit=(5, -1), face=21)
light("Wawatam Light", 2006, tower(8, 52, 2.0, 1.5, "white", trim="red", lantern="white", roof="red"), None, crib(8, 3.6, 1.8), move=(-12, 12), face=90)
light("St. Helena Island Light", 1873, tower(16, 71, 2.4, 1.5, "white", lantern="red", roof="red", gallery="black", brackets=1), house(3.0, 7.2, 10.5, 2, "brick", "darkred", ridge="z", half=1), None, move=(-25, 1), face=87, turn=1)
light("Waugoshance Light", 1851, tower(16, 76, 3.0, 1.95, "ruin", lantern="rust", roof="rust", wreck=1), None, crib(8, 8.0, 2.2, "stone"), face=0)
light("White Shoal Light", 1910, tower(16, 121, 6.4, 3.1, "white", spiral="red", lantern="red", roof="red", lr=1.85, brackets=1), None, crib(4, 11.0, 6.0), face=0)
light("Grays Reef Light", 1937, tower(8, 64, 2.6, 1.75, "white", deco=1, lantern="black", roof="black"), house("mid", 9.2, 9.2, 1, "white", "white", flat=1), crib(4, 9.8, 5.0), face=180)
light("Ile aux Galets Light", 1888, tower(8, 58, 1.9, 1.6, "white", lantern="black", roof="black", brackets=1), None, None, move=(58, -8), face=0)

# ---------------------------------------------------------------- Lake Michigan, east shore

light("Little Traverse Light", 1884, tower(4, 40, 1.65, 1.6, "brick", lantern="white", roof="red"), house("front", 9.6, 11.0, 2, "brick", "darkred", ridge="z", half=1), None, fit=(-42, 42), face=178)
light("Little Traverse Modern Light", 1963, frame(72, 2.0, .9, "white"), None, crib(4, 2.8, .3, land=1), move=(1, 1), face=180)
light("Petoskey Pierhead Light", 1990, tower(12, 33, .95, .95, "white", bands=[(.45, .65, "red")], bare=1), None, crib(4, 2.6, 2.2), at=(-84.9620, 45.3800), move=(46, 26), face=0)
light("Charlevoix South Pier Light", 1948, frame(44, 2.4, 1.3, "red", room=[.34, 1], lantern="black", roof="black"), None, crib(4, 3.8, 2.2), at=(-85.2648, 45.3203), move=(60, -30), face=290)
light("Beaver Island Harbor Light", 1870, tower(16, 41, 2.1, 1.6, "white", lantern="black", roof="black", brackets=1), None, None, face=60)
light("Beaver Island Head Light", 1858, tower(16, 46, 2.35, 1.85, "tan", lantern="green", roof="red", brackets=1), house(2.0, 9.0, 12.0, 2, "tan", "red", ridge="z"), None, at=(-85.573432, 45.575563), fit=(0, 2), face=116)
light("Squaw Island Light", 1892, tower(8, 50, 1.8, 1.6, "brick", lantern="black", roof="red", corner=1), house("front", 9.0, 11.4, 2, "brick", "shingle", ridge="z", gothic=1, half=1), None, fit=(0, 8), face=180)
light("South Fox Island Light", 1867, tower(4, 45, 1.7, 1.6, "white", lantern="white", roof="red"), house("front", 7.4, 9.0, 2, "white", "red", ridge="z", half=1), None, at=(-85.837134, 45.378526), fit=(1, 4), face=201)
light("South Fox Island Skeleton Light", 1934, frame(100, 4.2, 1.5, "rust", column=1.15, lantern="black", roof="black"), None, crib(4, 5.2, .3, land=1), at=(-85.838571, 45.378044), move=(7, 0), face=200)
light("South Manitou Island Light", 1872, tower(16, 104, 2.75, 1.7, "white", lantern="black", roof="black", brackets=1), house(6.0, 10.4, 8.6, 2, "tan", "darkred", ridge="x"), None, at=(-86.093963, 45.007577), move=(9, -1), face=125)
light("North Manitou Shoal Light", 1935, tower(4, 63, 2.1, 1.95, "white", trim="black", lantern="black", roof="black"), house("mid", 9.2, 9.2, 2, "white", "white", flat=1), crib(4, 9.9, 5.6), move=(0, -4), face=46)
light("Grand Traverse Light", 1858, tower(4, 47, 1.7, 1.65, "white", lantern="black", roof="black"), house("in", 12.5, 9.4, 2, "tan", "red", ridge="x"), None, fit=(0, 29), face=351)
light("Mission Point Light", 1870, tower(4, 36, 1.65, 1.6, "white", lantern="white", roof="black"), house("in", 11.0, 9.0, 2, "white", "shingle", ridge="z", half=1), None, fit=(2, -5), face=356)
light("Mission Point Light (1933)", 1938, tower(16, 25, 1.5, 1.45, "white", bare=1), house("mid", 6.4, 6.4, 1, "white", "white", flat=1, plain=1), crib(16, 6.0, 2.6), at=(-85.506073, 45.018362), face=0)
light("Manning Memorial Light", 1990, tower(16, 38, 2.0, 1.45, "white", lantern="green", roof="green"), None, None, at=(-86.067243, 44.814256), move=(-1, 2), face=290)
light("Point Betsie Light", 1858, tower(16, 39, 2.1, 1.85, "white", lantern="black", roof="black", brackets=1), house("front", 9.6, 15.0, 2, "white", "red", ridge="z", gambrel=1), None, fit=(0, -4), face=274)
light("Frankfort Light", 1912, tower(4, 67, 2.8, 1.45, "white", lantern="black", roof="black", gallery="black", legs=1), None, crib(4, 5.0, 2.4), face=270)
light("Portage Lake North Pierhead Light", 1985, tower(12, 20, .95, .95, "white", bands=[(.45, .68, "green")], bare=1), None, crib(4, 2.6, 3.0), at=(-86.26821, 44.360333), face=270)
light("Manistee North Pierhead Light", 1927, tower(16, 39, 1.8, 1.4, "white", lantern="black", roof="black", gallery="black"), None, crib(8, 3.2, 2.0), move=(-44, 12), face=290, walk=[90, 110])
light("Big Sable Point Light", 1867, tower(16, 112, 4.6, 2.4, "white", bands=[(.34, .68, "black"), (.93, 1, "black")], lantern="black", roof="black", brackets=1), house(3.4, 10.0, 11.0, 2, "tan", "red", ridge="x", hip=1), None, move=(-1, 3), face=335)
light("Ludington North Breakwater Light", 1924, tower(4, 57, 3.1, 1.6, "white", lantern="black", roof="black"), None, crib(4, 5.6, 2.8, prow=1), move=(-5, 1), face=230)
light("Pentwater North Pierhead Light", 1987, tower(12, 35, .95, .95, "white", bands=[(.45, .65, "green")], bare=1), None, crib(4, 2.6, 2.0), move=(-135, 74), face=290)
light("Little Sable Point Light", 1874, tower(16, 107, 2.75, 1.7, "brick", lantern="black", roof="black", brackets=1), None, None, move=(-52, -30), face=90)
light("White River Light", 1875, tower(8, 38, 1.85, 1.7, "cream", lantern="black", roof="black", corner=1), house("front", 8.8, 10.4, 2, "cream", "darkred", ridge="z", gothic=1, half=1), None, fit=(-2, 3), face=180)
light("Muskegon Breakwater Light", 1930, tower(4, 53, 1.95, 1.45, "red", lantern="red", roof="red"), house("mid", 6.4, 6.4, 1, "red", "red", flat=1, plain=1), crib(4, 5.0, 2.4), at=(-86.346995, 43.224055), move=(8, 0), face=290)
light("Muskegon Pier Light", 1903, tower(16, 48, 1.95, 1.4, "red", lantern="red", roof="red"), None, crib(8, 3.2, 1.6), move=(-3, 2), face=240)
light("Grand Haven South Pierhead Inner Light", 1905, tower(16, 51, 1.95, 1.5, "red", lantern="red", roof="red", brackets=1), None, crib(8, 3.2, 1.6), move=(-2, -3), face=260, walk=[80, 170])
light("Grand Haven South Pierhead Entrance Light", 1905, tower(4, 36, 1.65, 1.6, "red", lantern="red", roof="red"), house("in", 6.6, 12.6, 2, "red", "red", ridge="z", plain=1), crib(4, 5.2, 2.2, "concrete", long=1.6, prow=1), fit=(-2, 2), face=260)
light("Grand Haven North Pierhead Light", 1990, frame(30, 1.3, .8, "white"), None, crib(4, 2.8, 2.0), move=(-6, 4), face=260)
light("Holland Harbor Light", 1907, tower(4, 45, 1.8, 1.7, "red", lantern="red", roof="red"), house("in", 11.0, 8.4, 2, "red", "red", ridge="x", twin=1, plain=1), crib(4, 6.6, 1.4, "concrete"), fit=(0, -1), face=358)
light("South Haven Light", 1903, tower(16, 35, 1.8, 1.4, "red", lantern="black", roof="black"), None, crib(8, 3.4, 1.8), at=(-86.288015, 42.40138), move=(5, 0), face=260, walk=[80, 160])
light("St. Joseph North Pier Inner Light", 1907, tower(8, 53, 1.6, 1.45, "white", lantern="black", roof="red", gallery="black"), house("mid", 7.6, 7.6, 1, "white", "red", hip=1, plain=1), crib(4, 5.4, 1.8), fit=(2, 0), face=287, walk=[107, 160])
light("St. Joseph North Pier Outer Light", 1906, tower(16, 31, 1.75, 1.4, "white", lantern="black", roof="black", gallery="black"), None, crib(8, 3.6, 1.8), move=(-1, 4), face=287, walk=[107, 78])

# ---------------------------------------------------------------- Lake Michigan, Green Bay and the north shore

light("Menominee Pier Light", 1927, tower(8, 34, 2.1, 1.55, "red", lantern="black", roof="black"), None, crib(4, 4.2, 3.4, "white"), at=(-87.5861, 45.0961), face=100)
light("Cedar River Light", 1980, tower(12, 26, .95, .95, "white", bands=[(.45, .65, "red")], bare=1), None, crib(8, 2.4, 1.8), face=160)
light("Escanaba Harbor Crib Light", 1938, tower(4, 40, 2.2, 1.6, "white", bands=[(.45, .62, "green")], bare=1, deco=1), None, crib(16, 6.0, 3.0), at=(-87.0374, 45.7465), face=90)
light("Sand Point Light", 1867, tower(4, 41, 1.65, 1.6, "white", lantern="white", roof="red"), house("front", 7.4, 9.6, 2, "white", "red", ridge="z", half=1), None, fit=(9, 27), face=87)
light("Gladstone Light", 2010, tower(8, 28, 1.9, 1.6, "stone", lantern="black", roof="black"), None, None, at=(-87.0137, 45.8375), move=(-330, 26), face=120)
light("Peninsula Point Light", 1866, tower(4, 40, 1.8, 1.65, "tan", lantern="black", roof="black"), None, None, move=(-30, -15), face=180)
light("Minneapolis Shoal Light", 1935, tower(8, 70, 2.6, 1.75, "white", bands=[(.80, .88, "red")], deco=1, lantern="black", roof="black"), house("mid", 9.2, 9.2, 1, "white", "white", flat=1), crib(4, 9.8, 5.0), face=180)
light("St. Martin Island Light", 1905, tower(6, 75, 1.35, 1.35, "white", exo=1, lantern="black", roof="black"), None, None, move=(-37, 86), face=90)
light("Poverty Island Light", 1874, tower(16, 60, 2.4, 1.65, "white", lantern="none", bare=1, wreck=1), house(3.0, 8.0, 10.0, 2, "brick", "shingle", ridge="z", ruin=1), None, face=200)
light("Manistique East Breakwater Light", 1916, tower(4, 38, 2.3, 1.5, "red", lantern="black", roof="black"), None, crib(4, 3.6, 1.8), move=(6, 5), face=200)
light("Seul Choix Light", 1892, tower(16, 78, 2.4, 1.6, "white", trim="black", lantern="black", roof="red", brackets=1), house(3.4, 9.6, 11.0, 2, "brick", "red", ridge="z"), None, move=(-20, -5), face=75)
light("Lansing Shoal Light", 1928, tower(4, 59, 2.1, 1.8, "concrete", lantern="gray", roof="gray"), house("mid", 11.2, 11.2, 1, "concrete", "concrete", flat=1), crib(4, 11.3, 6.0), face=180)
light("Naubinway Island Light", 1985, tower(12, 30, .95, .95, "white", bare=1), None, crib(8, 2.4, 1.8), face=180)

# ---------------------------------------------------------------- Lake Superior

light("Point Iroquois Light", 1871, tower(16, 65, 2.2, 1.55, "white", lantern="black", roof="black", brackets=1), house("front", 9.0, 13.0, 2, "white", "red", ridge="z"), None, at=(-84.6312, 46.4845), fit=(-76, -32), face=11)
light("Whitefish Point Light", 1861, frame(76, 4.0, 1.7, "white", column=1.2, lantern="black", roof="red", gallery="black"), house(3.0, 11.0, 9.6, 2, "white", "red", ridge="x"), None, move=(-62, 65), face=44)
light("Crisp Point Light", 1904, tower(16, 58, 2.15, 1.35, "white", lantern="black", roof="red", brackets=1), house("front", 3.4, 5.0, 1, "brick", "red", ridge="z", plain=1), None, fit=(-2, 5), face=86)
light("Grand Marais Harbor of Refuge Outer Light", 1895, frame(34, 2.6, 1.3, "white", room=[.58, .92], roof="white"), None, crib(4, 4.0, 2.2), at=(-85.97222, 46.6810), move=(36, 322), face=0)
light("Grand Marais Harbor of Refuge Inner Light", 1898, frame(47, 3.0, 1.4, "white", room=[.56, 1], lantern="white", roof="black"), None, crib(4, 4.4, 1.8), at=(-85.97222, 46.6810), move=(58, -45), face=0)
light("Au Sable Light", 1874, tower(16, 87, 2.45, 1.95, "white", trim="black", lantern="black", roof="black", brackets=1), house(4.0, 10.0, 12.0, 2, "brick", "red", ridge="x", hip=1), None, fit=(-3, -42), face=274)
light("Grand Island East Channel Light", 1868, tower(4, 45, 1.7, 1.6, "wood", lantern="wood", roof="shingle"), house("front", 6.4, 8.0, 2, "wood", "shingle", ridge="z", half=1), None, at=(-86.62308, 46.456635), move=(-3, 2), face=135)
light("Grand Island Harbor Rear Range Light", 1914, tower(12, 62, 1.6, 1.15, "black", front="white", lantern="black", roof="black"), None, crib(8, 2.4, .4, land=1), face=350, at=(-86.691326, 46.436861))
light("Grand Island North Light", 1867, tower(4, 40, 1.7, 1.6, "white", lantern="black", roof="black"), house("front", 7.6, 9.6, 2, "cream", "red", ridge="z", half=1), None, at=(-86.6803, 46.5592), face=0)
light("Munising Front Range Light", 1908, tower(16, 58, 1.6, 1.25, "white", lantern="white", roof="white"), None, crib(8, 2.4, .4, land=1), at=(-86.661347, 46.414959), move=(-1, 2), face=330)
light("Munising Rear Range Light", 1908, tower(16, 33, 1.6, 1.3, "white", lantern="white", roof="white"), None, crib(8, 2.4, .4, land=1), move=(-12, -32), face=330)
light("Marquette Breakwater Outer Light", 1985, tower(12, 30, .95, .95, "white", bands=[(.45, .65, "red")], bare=1), None, crib(4, 3.0, 3.0), at=(-87.374884, 46.533688), face=120)
light("Marquette Harbor Light", 1866, tower(4, 40, 1.8, 1.7, "red", lantern="white", roof="red", gallery="white"), house("front", 9.6, 11.6, 2, "red", "red", ridge="z"), None, fit=(-27, -16), face=86)
light("Presque Isle Harbor Breakwater Light", 1941, tower(16, 40, 1.35, 1.3, "white", bands=[(.5, .68, "red")], bare=1), house("mid", 5.6, 5.6, 1, "white", "white", flat=1, plain=1), crib(4, 4.6, 2.4), move=(0, -2), face=150)
light("Granite Island Light", 1869, tower(4, 40, 1.75, 1.65, "granite", lantern="black", roof="black"), house("front", 9.0, 10.4, 2, "granite", "shingle", ridge="z"), None, fit=(-11, -13), face=149)
light("Stannard Rock Light", 1882, tower(16, 110, 4.6, 2.75, "granite", lantern="black", roof="black", gallery="black", brackets=1), None, crib(16, 9.6, 7.0), face=180)
light("Big Bay Point Light", 1896, tower(4, 64, 2.2, 1.9, "brick", lantern="white", roof="red", gallery="white"), house("front", 15.0, 10.0, 2, "brick", "red", ridge="x"), None, fit=(122, 123), face=27)
light("Huron Island Light", 1868, tower(4, 39, 1.75, 1.65, "granite", lantern="white", roof="black"), house("front", 8.6, 10.4, 2, "granite", "shingle", ridge="z", half=1), None, fit=(-68, -23), face=62)
light("Sand Point Light (Baraga)", 1878, tower(4, 38, 1.65, 1.6, "brick", trim="white", lantern="white", roof="red"), house("in", 7.2, 9.4, 2, "brick", "shingle", ridge="z", half=1), None, fit=(-27, 3), face=104)
light("Portage River (Jacobsville) Light", 1870, tower(16, 45, 2.2, 1.6, "white", lantern="red", roof="red", gallery="red"), house("front", 8.6, 10.8, 2, "brick", "shingle", ridge="z", half=1), None, fit=(-12, 3), face=156)
light("Keweenaw Waterway Lower Entrance Light", 1920, tower(8, 45, 1.75, 1.4, "white", lantern="black", roof="red", gallery="black"), house("mid", 7.2, 7.2, 1, "concrete", "concrete", flat=1, plain=1), crib(4, 5.4, 2.8), fit=(-4, 3), face=174)
light("Keweenaw Waterway Upper Entrance Light", 1950, tower(8, 58, 1.8, 1.5, "white", bare=1, deco=1), house("mid", 9.0, 7.0, 1, "concrete", "concrete", flat=1, plain=1), crib(4, 6.2, 2.4), move=(2, 2), face=300)
light("Rouleau Point Rear Range Light", 1937, frame(35, 1.7, 1.0, "gray", day=["red", "white"]), None, crib(4, 2.4, .3, land=1), face=180)
light("Mendota (Bete Grise) Light", 1895, tower(4, 37, 1.75, 1.65, "white", trim="black", lantern="black", roof="red"), house("front", 8.0, 9.6, 2, "tan", "red", ridge="z", half=1), None, fit=(-13, -21), face=92)
light("Gull Rock Light", 1867, tower(4, 46, 1.7, 1.6, "white", lantern="black", roof="black"), house("front", 7.0, 8.6, 2, "white", "red", ridge="z", half=1), None, fit=(-20, -4), face=66)
light("Manitou Island Light", 1861, frame(80, 4.0, 1.7, "white", column=1.2, lantern="white", roof="black"), house(3.0, 11.0, 9.4, 2, "white", "shingle", ridge="x"), None, move=(9, -9), face=110)
light("Copper Harbor Light", 1866, tower(4, 42, 1.75, 1.65, "white", lantern="black", roof="black"), house("front", 8.0, 11.0, 2, "tan", "red", ridge="z", half=1), None, fit=(15, -26), face=97)
light("Copper Harbor Skeleton Light", 1933, frame(62, 2.6, 1.1, "white"), None, crib(4, 3.4, .3, land=1), move=(-11, -25), face=0)
light("Copper Harbor Front Range Light", 1927, frame(23, 1.2, .8, "white", day=["red", "white"]), None, crib(4, 2.0, .3, land=1), at=(-87.8670, 47.4688), face=0)
light("Eagle Harbor Light", 1871, tower(8, 44, 1.75, 1.6, "brick", front="white", lantern="black", roof="red", corner=1), house("front", 8.8, 11.0, 2, "brick", "red", ridge="z", gothic=1, half=1), None, fit=(-9, -8), face=357)
light("Eagle Harbor Rear Range Light", 1877, tower(4, 34, 1.65, 1.6, "white", lantern="white", roof="red"), house("in", 7.4, 10.8, 2, "white", "red", ridge="z", half=1), None, fit=(-2, 0), face=342)
light("Eagle River Light", 1857, tower(4, 38, 1.7, 1.65, "white", lantern="white", roof="red"), house("in", 14.0, 8.4, 2, "white", "red", ridge="x", half=1), None, fit=(-17, -11), face=325)
light("Sand Hills Light", 1919, tower(4, 91, 2.6, 2.4, "salmon", lantern="black", roof="black"), house("in", 16.6, 12.4, 2, "salmon", "red", ridge="x", hip=1), None, fit=(-12, -9), face=4)
light("Fourteen Mile Point Light", 1894, tower(4, 55, 2.0, 1.9, "brick", bare=1, wreck=1), house("in", 16.4, 9.6, 2, "brick", "none", ruin=1, ridge="x"), None, fit=(1, 2), face=2)
light("Ontonagon Light", 1866, tower(4, 39, 1.8, 1.65, "tan", lantern="black", roof="black"), house("front", 7.8, 10.4, 2, "tan", "shingle", ridge="z", half=1), None, at=(-89.3240, 46.8730), move=(-142.6, 59), face=320)
light("Ontonagon Harbor West Breakwater Light", 1900, frame(31, 2.4, 1.3, "white", room=[.45, 1], lantern="black", roof="black"), None, crib(4, 3.8, 1.8), move=(-8, -7), face=330)
light("Passage Island Light", 1882, tower(8, 44, 1.8, 1.65, "stone", lantern="white", roof="red", gallery="white", corner=1), house("front", 8.4, 10.4, 2, "stone", "red", ridge="z", gothic=1, half=1), None, fit=(-10, -19), face=212)
light("Rock Harbor Light", 1855, tower(16, 50, 2.35, 1.6, "white", lantern="black", roof="red"), house("front", 7.8, 10.0, 2, "white", "red", ridge="z", half=1), None, face=120)
light("Isle Royale Light", 1875, tower(8, 61, 2.4, 1.65, "white", lantern="black", roof="black", brackets=1), house(2.4, 8.6, 9.2, 2, "sand", "darkred", ridge="x", hip=1), None, move=(-5, -6), face=158)
light("Rock of Ages Light", 1910, tower(16, 117, 4.3, 2.3, "white", lantern="black", roof="black", gallery="black", bottle=1, bands=[(.90, 1, "black")], brackets=1), None, crib(16, 7.6, 7.2, "concrete", waist="black"), face=0)

# The lights with a pier or a breakwater, for tools/piers.py: "h", how high it lies over the water. "at": moved onto it so many meters.
# "k": what it is made of, if the map doesn't say: concrete or rock. "thin": not drawn on the map, only the shoreline goes round it
# (so far from the light). "wide": half as wide as a pier that is only a line on the map.
PIERS = {
    "Alpena Light": {"h": 1.9, "k": "r"},
    "Au Sable North Pierhead Light": {"more": [([(-176, 14), (-270, 24), (-335, 36)], 2.6, "c")], "at": (163, -13.5), "h": 1.8, "wide": 2.6},
    "Cedar River Light": {"side": 120, "h": 1.6, "k": "r", "thin": 420},
    "Charlevoix South Pier Light": {"at": (-84, 29.5), "h": 2.0},
    "Cheboygan Crib Light": {"h": 1.5},
    "Frankfort Light": {"at": (-1.2, 20.8), "h": 2.2},
    "Grand Haven North Pierhead Light": {"h": 1.9},
    "Grand Haven South Pierhead Entrance Light": {"h": 1.8},
    "Grand Haven South Pierhead Inner Light": {"h": 1.8},
    "Grand Marais Harbor of Refuge Inner Light": {"at": (-13.7, 9.6), "h": 1.8},
    "Grand Marais Harbor of Refuge Outer Light": {"at": (-9.7, -9.3), "h": 1.8},
    "Grosse Ile North Channel Front Range Light": {"k": "w", "more": [([(-8, -4), (0, 0)], 1.0, "w")], "h": 1.4, "wide": 1.0},
    "Harbor Beach Light": {"h": 2.4},
    "Holland Harbor Light": {"more": [([(-14, 2), (40, 5), (108, -8)], 3.0, "c")], "soft": 1, "side": 120, "h": 1.5, "thin": 600},
    "Keweenaw Waterway Lower Entrance Light": {"h": 2.4},
    "Keweenaw Waterway Upper Entrance Light": {"at": (-7.3, -3.1), "more": [([(3, 2), (17, 13)], 2.5, "c")], "h": 2.2},
    "Ludington North Breakwater Light": {"h": 2.4},
    "Manistee North Pierhead Light": {"h": 1.9},
    "Manistique East Breakwater Light": {"side": 120, "h": 1.8, "thin": 700},
    "Marquette Breakwater Outer Light": {"h": 2.4},
    "Menominee Pier Light": {"at": (1.4, -2.9), "h": 2.2},
    "Muskegon Breakwater Light": {"h": 2.2},
    "Muskegon Pier Light": {"h": 1.7},
    "Ontonagon Harbor West Breakwater Light": {"h": 1.8},
    "Pentwater North Pierhead Light": {"at": (-143.5, 99), "h": 1.8},
    "Petoskey Pierhead Light": {"more": [([(-94, -325), (-97, -352)], 3.0, "c")], "at": (-6.6, -5.8), "h": 2.0},
    "Portage Lake North Pierhead Light": {"at": (0.9, 6.8), "h": 2.0},
    "Presque Isle Harbor Breakwater Light": {"h": 2.2},
    "South Haven Light": {"h": 1.8},
    "St. Joseph North Pier Inner Light": {"h": 1.8},
    "St. Joseph North Pier Outer Light": {"h": 1.8},
    "Wawatam Light": {"at": (-6.2, -4.9), "h": 1.8},
}
