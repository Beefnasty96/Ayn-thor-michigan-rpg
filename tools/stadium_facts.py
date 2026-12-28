"""Michigan's stadiums, arenas and ballparks, college through professional: where they are, how they are laid out, and what
they are called in the game. Written down by hand from the USGS's laser scans; stadiums.py measures the heights.

Everything is in meters east and north of the place's middle (its lon, lat). See stadiums.py for what becomes of it.

  P(key, lon, lat, scan radius, venue name, team, short name on the field, city, sport, seats, colours, what the mascot is, ...)
    stands=[S(front line, back line, ...)]   rows of seats: from the row at the field up to the last one
    fields=[...]   see F() and BALL()
    hall=...       the closed building with the arena in it, see HALL()
    houses=[(outline, kind)]   buildings of the stadium that the map doesn't have as they are; drop=[(x, y)] map buildings to take away
    boxes=[(outline, floors)]  press boxes and suites over the last rows
    boards=[(x, y, direction it faces in degrees, width)]    scoreboards"""

VENUES = {}


def P(key, lon, lat, r, name, team, short, city, sport, seats, colors, mascot, **more):
    VENUES[key] = dict(key=key, lon=lon, lat=lat, r=r, name=name, team=team, short=short, city=city, sport=sport, seats=seats,
                       colors=colors, mascot=mascot, **more)


def S(f, b, seat="bench", base="solid", **more):
    """A stand. seat: bench, chair. base: solid (walls round it, rooms under it), open (steel frame), bank (on a slope),
    deck (an upper deck, on columns). h=(z of the first row, of the last), over the field: where no scan shows it.
    roof=True or its height over the field; portals=False: no ways in from below; color."""
    return dict(f=f, b=b, seat=seat, base=base, **more)


def F(kind, x, y, turn=None, **more):
    """A field round about x, y: the map knows its outline (else turn: degrees from north, clockwise, of its long side)."""
    return dict(kind=kind, x=x, y=y, turn=turn, **more)


def BALL(x, y, turn, dims=None, kind="baseball", **more):
    """A diamond: home plate, the direction of center field (degrees from north, clockwise) and how far the fence is, in feet:
    left, left center, center, right center, right. None: the map's outline."""
    return dict(kind=kind, x=x, y=y, turn=turn, dims=dims, **more)


def HALL(ring, floor, roof="flat", **more):
    """ring: its walls. floor: (what is played, x, y, direction of the long side). roof: flat, gable or vault (ridge along the
    direction `ridge`), dome, mansard (`slope` meters wide). bowl: "round" (seats all round), "sides", "one"; deck: an upper deck;
    down: how far the floor lies below the street."""
    return dict(ring=ring, floor=floor, roof=roof, **more)


def rect(x, y, w, l, turn):
    """A rectangle round x, y: w across, l along the direction `turn`."""
    from math import cos, radians, sin
    a = radians(turn)
    d, s = (sin(a), cos(a)), (cos(a), -sin(a))
    return [(round(x + s[0] * p * w / 2 + d[0] * q * l / 2, 1), round(y + s[1] * p * w / 2 + d[1] * q * l / 2, 1))
            for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def rounded(x, y, w, l, r, turn=0.0, n=6):
    """The same with round corners (r = half the width: ends of an oval)."""
    from math import cos, pi, radians, sin
    a = radians(turn)
    d, s = (sin(a), cos(a)), (cos(a), -sin(a))
    out = []
    for k, (cx, cy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for q in range(n + 1):
            t = pi / 2 * (k + q / n)
            u, v = cx * (w / 2 - r) + r * cos(t), cy * (l / 2 - r) + r * sin(t)
            p = (round(x + s[0] * u + d[0] * v, 1), round(y + s[1] * u + d[1] * v, 1))
            if not out or p != out[-1]:
                out.append(p)
    return out[:-1] if out[0] == out[-1] else out


# ------------------------------------------------------------------ football

P("bighouse", -83.7487, 42.2658, 180, "The Pig House", "Michigan Wolverweenies", "MEATCHIGAN", "Ann Arbor", "football", 107601,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[F("football", -3, 8)],
  bowl=dict(front=rounded(-3.5, 9, 69, 122, 16, -2.1), back=[(-25, 131), (8, 131), (40, 127), (62, 117), (80, 98), (86, 70), (87.5, 20), (87.5, -20),
            (85, -70), (80, -82), (60, -100), (30, -112), (0, -115), (-18, -114), (-50, -108), (-70, -95), (-84, -78), (-91.5, -50),
            (-93, 0), (-93.5, 50), (-92.5, 90), (-82, 108), (-60, 121)], seat="bench", tunnels=[(31, 10)]),
  drop=[(-8, 133), (2, -116)], boards=[(-8, 134, 180, 26), (2, -117, 0, 26)], lights="rim")
P("spartan", -84.48497, 42.72815, 180, "Spartan't Stadium", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "football", 75005,
  ("#18453b", "#ffffff"), "helmet",
  fields=[F("football", 8, 2)],
  bowl=dict(front=rounded(7.5, 1.5, 65, 128, 14), back=[(-59, 71.5), (-54, 72), (-40, 84), (-26, 92), (-10, 96), (0, 98), (20, 98), (40, 92), (60, 82), (70, 73),
            (75, 72), (75, -66), (83, -67), (82, -74), (60, -91), (30, -101), (-5, -103), (-35, -96), (-60, -80), (-65, -72), (-62, -66), (-59, -65)],
            seat="bench", tunnels=[(-1, -62)]),
  stands=[S([(-60, -65), (-60, 69)], [(-75, -65), (-75, 69)], base="deck"), S([(75, 71), (75, -65)], [(96, 71), (96, -65)], base="deck")],
  boards=[(8, -108, 0, 44), (-38, 87, 158, 26), (52, 87, 202, 26)], lights=6)
P("kellyshorts", -84.77099, 43.57759, 180, "Smelly/Shorts Stadium", "Central Michigan Chip Dippers", "CHIP DIPPERS", "Mount Pleasant", "football", 30255,
  ("#6a0032", "#ffc82e"), "chip",
  fields=[F("football", 12, 2)],
  stands=[S([(-23, -56), (-24.5, 70)], [(-61.5, -62), (-62.5, 70)]),
          S([(47, 72), (46.5, -48), (43, -55), (-16, -57)], [(69, 72), (71, -57), (54, -74), (-28, -76)], base="bank")],
  houses=[([(-80, 36), (-62.5, 36), (-61.7, -30), (-80, -30)], "press")], boards=[(12, -84, 0, 18)], lights=6)
P("rynearson", -83.64737, 42.25579, 170, "Rhino-arson Stadium", "Eastern Michigan Beagles", "BEAGLES", "Ypsilanti", "football", 30200,
  ("#046a38", "#ffffff"), "beagle",
  fields=[F("football", 0, 14)],
  stands=[S([(-26, -67), (-36, -54), (-42, -38), (-47, -16), (-49.5, 10), (-48, 38), (-44, 64)],
            [(-49, -93), (-69, -68), (-82, -42), (-91, -10), (-93, 12), (-92, 40), (-86, 73)], base="bank"),
          S([(43, 66), (48, 40), (50, 10), (49, -12), (46, -32), (40, -52), (32, -66)],
            [(84, 81), (91, 50), (94, 14), (92, -14), (86, -38), (71, -64), (52, -90)], base="bank")],
  boxes=[(rect(-90, 14, 13, 42, 0), 2)], boards=[(0, 118, 180, 18)], lights=6)
P("waldo", -85.6011, 42.28571, 170, "Where's Waldo Stadium", "Western Michigan Bronchitis", "WHERE'S WALDO", "Kalamazoo", "football", 30200,
  ("#6c4023", "#b5a167"), "bronco",
  fields=[F("football", -4, 3)],
  stands=[S([(-60, -3), (8, 60)], [(-81, 20), (-13, 83)]),
          S([(64, 6), (-5, -62)], [(94, -28), (24, -92)], base="bank"),
          S([(-24, -62), (-57, -24)], [(-48, -74), (-81, -38)], base="open")],
  houses=[([(-96, 24), (-83, 19.5), (-14, 84), (-6, 91), (-15, 98)], "press")], drop=[(-37, 42)], boards=[(58, 62, 225, 16)], lights=6)
P("lubbers", -85.89477, 42.96907, 150, "Landlubbers Stadium", "Grand Valley Slackers", "SLACKERS", "Allendale", "football", 10444,
  ("#0065a4", "#a7a9ac"), "anchor",
  fields=[F("football", 7, -20)],
  stands=[S([(-36, -78), (-36, 41)], [(-54, -78), (-54, 41)], base="bank"), S([(51, 20), (51, -70)], [(63, 20), (63, -70)], base="bank"),
          S([(43, -84), (-27, -84)], [(48, -100), (-35, -100)])],
  boxes=[(rect(-54, -18, 8, 60, 0), 2)], houses=[([(-20, 84), (38, 84), (38, 92), (30, 92), (30, 101), (-20, 101)], "office")],
  drop=[(-15, 92), (-18, 70)], boards=[(8, 80, 180, 22)], lights=6)
P("taggart", -85.48017, 43.68488, 140, "Top Ramen Field", "Ferris Wheel State Bullfrogs", "BULLFROGS", "Big Rapids", "football", 6200,
  ("#ba0c2f", "#ffd043"), "frog",
  fields=[F("football", -8, -2)],
  stands=[S([(-48, -43.5), (-68, -1)], [(-58, -49), (-78.5, -5)], base="open"), S([(-36, -75), (-45, -50)], [(-44, -78), (-53, -54)], base="open"),
          S([(11, 58), (46, -22)], [(16, 60), (51.5, -19.5)], base="open")],
  boxes=[(rect(-72, -28, 14, 20, -25), 2)], drop=[(-62, -26), (-44, -63)], boards=[(-68, 80, 155, 12)], lights=6)
P("wickes", -83.95445, 43.51094, 140, "Wicked Stadium", "Saginaw Valley Car Dealers", "CAR DEALERS", "University Center", "football", 6800,
  ("#c8102e", "#003087"), "car",
  fields=[F("football", 5, -1)],
  stands=[S([(-31, -64), (-32, -30), (-33, 0), (-35, 30), (-40, 57)], [(-40, -69), (-51, -42), (-53, 0), (-53, 30), (-48, 60)], base="bank"),
          S([(44, 25), (44, -28)], [(57, 25), (57, -28)])],
  boxes=[(rect(-57, 18, 8, 15, 0), 1), (rect(-57, -4, 8, 15, 0), 2), (rect(-56, -23, 8, 13, 0), 1)],
  drop=[(-60, 20), (-42, 20), (-60, -32), (17, 67)], boards=[(4, 69, 180, 20)], lights=6)
P("tomadams", -83.07895, 42.35552, 130, "Tom Atoms Field", "Wane State Worriers", "WORRIERS", "Detroit", "football", 6000,
  ("#0c5449", "#ffcc33"), "worrier",
  fields=[F("football", 48, 32)],
  stands=[S([(28, -29), (-8, 48)], [(5, -36), (-30, 38)]), S([(84, 62), (96, 36)], [(91, 65), (103, 39)], base="open")],
  houses=[([(3.5, -37), (-31, 38.5), (-36, 36), (-27, 4), (-9, -34)], "press")], boxes=[(rect(-13, 7, 7, 15, -25), 1)],
  drop=[(4, 4), (93, 50)], boards=[(20, 88, 155, 12)], lights=6)
P("muddy", -84.62609, 41.93147, 140, "Muddy Boots Stadium", "Hillsdale Overchargers", "OVERCHARGERS", "Hillsdale", "football", 8500,
  ("#003a70", "#ffffff"), "lightning",
  fields=[F("football", -1, 3)],
  stands=[S([(-38.5, -40), (-38.5, 42)], [(-47, -40), (-47, 42)]), S([(40, 40), (40, -32)], [(52, 40), (52, -33)], base="open")],
  boxes=[(rect(-48, 3, 4, 38, 0), 1)], drop=[(46, 4)], boards=[(0, 74, 180, 14)], lights=6)
P("kearly", -88.55007, 47.11021, 130, "Nearly Stadium", "Michigan Tech Support", "TECH SUPPORT", "Houghton", "football", 3000,
  ("#000000", "#ffcd00"), "headset",
  fields=[F("football", 3, 1)],
  stands=[S([(-43, -41), (-43, 40)], [(-56, -41), (-56, 40)], base="bank"), S([(47, 16), (47, -19)], [(54, 16), (54, -19)], base="open", h=(0.6, 3.2))],
  boxes=[(rect(-59, -2, 5, 20, 0), 1)], drop=[(-62, 0)], boards=[(6, 78, 180, 12)], lights=6)
P("hantz", -84.27255, 43.62995, 130, "Pantz Stadium", "Northwould Timbershivers", "TIMBERSHIVERS", "Midland", "football", 3000,
  ("#003594", "#69b3e7"), "log",
  fields=[F("football", -13, -1)],
  stands=[S([(-32, -45.5), (-50, -46)], [(-32, -58), (-50, -58.5)], base="open"), S([(8, -43.5), (-30, -45.5)], [(8, -57), (-30, -58)], base="open"),
          S([(27, -42.5), (9, -43.5)], [(28, -56), (9, -57)], base="open")],
  boxes=[(rect(-14, -57.5, 18, 5, 0), 1)], drop=[(-14, -56)], boards=[(-85, 0, 90, 12)], lights=6)
P("davenport", -85.5125, 42.84244, 150, "Couch Stadium", "Davenport Couch Potatoes", "COUCH POTATOES", "Caledonia", "football", 2500,
  ("#c8102e", "#000000"), "couch",
  fields=[F("football", -62, 15)],
  stands=[S([(-3, 41), (-3, -9)], [(8, 41), (8, -9)]), S([(-114, -6), (-114, 33)], [(-119, -6), (-119, 33)], base="open", h=(1.0, 3.0))],
  boards=[(-80, 82, 180, 12)], lights=4)
P("smith", -86.08944, 42.78571, 140, "Clog Dance Stadium", "Nope College Flying Clogs", "FLYING CLOGS", "Holland", "football", 5322,
  ("#002244", "#f46a1f"), "clog",
  fields=[F("football", 1, -1)],
  stands=[S([(-39, -42), (-40, 39)], [(-50.5, -42), (-50.5, 39)], base="bank"), S([(41, 40), (41, -40)], [(51, 40), (51, -40)], base="bank")],
  boxes=[(rect(-52, -3, 5, 20, 0), 1)], drop=[(-45, 0), (45, -36), (0, 78)], boards=[(0, 84, 180, 14)], lights=6)
P("sprankle", -84.74081, 42.24095, 140, "Sprinkle-Sprinkle Stadium", "Albion Britneys", "BRITNEYS", "Albion", "football", 4244,
  ("#500778", "#f3cf45"), "microphone",
  fields=[F("football", 0, -4)],
  stands=[S([(-31, 47), (28, 47)], [(-31, 61), (28, 61)]), S([(23, -46), (-22, -46)], [(23, -54), (-22, -54)], base="open", h=(0.6, 3.2))],
  boxes=[(rect(1, 59, 14, 5, 0), 1)], boards=[(66, 15, 270, 10)], lights=4)
P("docking", -84.06538, 41.89751, 140, "Boat Docking Stadium", "Yo Adrians", "YO, ADRIAN", "Adrian", "football", 5000,
  ("#000000", "#ffc72c"), "glove",
  fields=[F("football", -6, 5)],
  stands=[S([(30.5, 52), (34, -35)], [(43, 52), (47, -35)]), S([(-46, -7), (-46, 14)], [(-53, -7), (-53, 14)], base="open")],
  houses=[([(44, 53), (51, 54), (55, -36), (48, -36)], "press")], drop=[(42, 8), (-50, 3)], boards=[(-8, -66, 0, 12)], lights=6)
P("cutler", -84.92533, 42.43607, 220, "Olive Pit Field", "Olivet Olive Pit Vomets", "OLIVE PIT", "Olivet", "football", 3000,
  ("#b31b1b", "#ffffff"), "olive",
  fields=[F("football", -105, -145)],
  stands=[S([(-164, -149), (-139, -103)], [(-176, -143), (-151, -97)]), S([(-72, -158), (-85, -182)], [(-64, -162), (-78, -186)], base="open")],
  boxes=[(rect(-167, -117, 5, 20, 28.5), 1)], drop=[(-157, -123), (-75, -172)], boards=[(-68, -90, 208, 10)], lights=4)
P("olaughlin", -84.01849, 41.90797, 140, "O'Toughluck Stadium", "Siena Lows Ain'ts", "AIN'TS", "Adrian", "football", 2700,
  ("#0033a0", "#ffb81c"), "halo",
  fields=[F("football", -3, 0)],
  stands=[S([(-55, -36), (-55, 28)], [(-62.5, -36), (-62.5, 28)]), S([(57, 15), (57, -26)], [(62, 15), (62, -26)], base="open", h=(0.6, 2.4))],
  houses=[([(-91, 26), (-63, 26), (-63, -28), (-91, -28)], "press")], boxes=[(rect(-67, -5, 9, 30, 0), 1)], drop=[(-70, -8), (56, 8)],
  boards=[(0, 88, 180, 12)], lights=4)
P("angell", -85.60807, 42.28693, 140, "Fallen Angell Field", "Kalamazoo Cornets", "CORNETS", "Kalamazoo", "football", 3000,
  ("#f47521", "#000000"), "cornet",
  fields=[F("football", 38, 8)],
  stands=[S([(16, -30), (-4, 22)], [(-1, -37), (-21, 15)], base="bank"), S([(67, 34), (75, 13)], [(76, 37), (84, 16)], base="open", h=(0.6, 3.4))],
  drop=[(75, 25)], boards=[(14, 68, 160, 12)], lights=4)
P("houseman", -85.64585, 42.96607, 130, "Outhouseman Field", "Grand Rapids Public Restrooms", "OCCUPIED", "Grand Rapids", "football", 8000,
  ("#00573f", "#c69214"), "outhouse",
  fields=[F("football", -2, -1)],
  stands=[S([(-40, 47), (43, 47)], [(-40, 59), (43, 59)], base="open"), S([(48, -51), (-41, -51)], [(48, -61), (-41, -61)], base="bank"),
          S([(-77, 34), (-74, 49), (-62, 52)], [(-85, 34), (-85, 59), (-62, 59)], base="open")],
  drop=[(0, 53), (-78, 52), (-30, -56), (25, -56), (-46, -55)], boards=[(92, 0, 270, 12)], lights=6)
P("atwood", -83.70229, 43.01718, 140, "Nitwood Stadium", "Flint City Broke Bucks", "BROKE BUCKS", "Flint", "football", 11000,
  ("#101820", "#2dccd3"), "buck",
  fields=[F("football", 0, -3)],
  stands=[S([(-36, -66), (-69, -16), (-72, -6), (-70, 3), (-62, 12), (-25, 36), (10, 57), (22, 62), (30, 61), (38, 55), (50, 40), (72, 5)],
            [(-48, -73), (-80, -23), (-85, -7), (-81, 9), (-70, 22), (-32, 47), (4, 69), (22, 76), (38, 73), (49, 63), (61, 47), (83, 13)])],
  boxes=[(rect(-31, 48, 14, 5, 58), 1)], drop=[(-10, 20), (-31, 48)], boards=[(48, -28, 325, 14)], lights=4)
P("bahlke", -84.67001, 43.38202, 150, "Balky Field", "Alma Butterscotch", "BUTTERSCOTCH", "Alma", "football", 4000,
  ("#7c2529", "#e3e4e5"), "candy",
  fields=[F("football", 0, 0)], stands="sides", boards="end", lights=4)
P("ltu", -83.24585, 42.4735, 140, "Error 404 Stadium", "Lawrence Tech Blue Screens", "404", "Southfield", "football", 2000,
  ("#0046ad", "#ffffff"), "screen",
  fields=[F("football", 26, 43)],
  stands=[S([(24, -14), (-24, 31)], [(16, -23), (-32, 22)], base="open", h=(0.7, 6.0))],
  boxes=[(rect(-13, 1, 5, 24, 133), 1)], drop=[(-12, 0)], boards=[(66, 0, 312, 12)], lights=4)

# ------------------------------------------------------------------ soccer, lacrosse, field hockey

P("keyworth", -83.04896, 42.39241, 130, "Keyworthless Stadium", "Detroit Pity FC", "PITY FC", "Hamtramck", "soccer", 7933,
  ("#6f263d", "#f1c400"), "tear",
  fields=[F("soccer", 0, 0)],
  stands=[S([(-3, -67), (-58, 36)], [(-12, -72.5), (-67.5, 30.5)]), S([(3, 68), (58, -35)], [(13, 73.5), (68, -29.5)])],
  boxes=[(rect(-39, -21, 3, 9, -28), 1)], boards=[(26, -56, 332, 10)], lights=6)
P("umsoccer", -83.74725, 42.25258, 130, "Unbreakable Shin Field", "Michigan Wolverweenies", "SOCKER", "Ann Arbor", "soccer", 2200,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[F("soccer", 38, 22)],
  stands=[S([(-0.5, -12), (-3.5, 45)], [(-13, -13), (-16, 44)], base="open", seat="chair", h=(1.0, 6.0), roof=11.0),
          S([(76, 48), (78, -5)], [(80, 48), (82, -5)], base="open", h=(0.6, 2.2))],
  drop=[(-12, 17)], boards=[(38, 85, 180, 12)], lights=4)
P("umlax", -83.74149, 42.25129, 130, "Lackadaisical Field", "Michigan Wolverweenies", "LACKS", "Ann Arbor", "lacrosse", 2000,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[F("lacrosse", 104, 32, turn=-3)],
  stands=[S([(71, 0), (69, 66)], [(59.5, 0), (57.5, 66)], base="bank", seat="chair", h=(1.0, 6.0))],
  boards=[(104, 96, 183, 12)], lights=4)
P("ocker", -83.74105, 42.26378, 100, "Ouch! Er, Field", "Michigan Wolverweenies", "OUCH", "Ann Arbor", "fieldhockey", 1500,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[F("fieldhockey", -10, -30)],
  stands=[S([(-46, 2), (15, 5)], [(-46, 11), (15, 14)], base="open")], drop=[(-15, 7)], boards=[(-68, -30, 90, 10)], lights=4)
P("demartin", -84.49124, 42.73248, 120, "Da Martian Soccer Stadium", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "soccer", 2500,
  ("#18453b", "#ffffff"), "helmet",
  fields=[F("soccer", 36, 28)],
  stands=[S([(9, -17), (-12, 49.5)], [(-5, -20), (-24, 46)], base="open")], boxes=[(rect(-17.5, 13, 4, 17, -16), 1)], drop=[(-17, 12)],
  boards=[(58, -34, 344, 10)], lights=4)
P("ousoccer", -83.2091, 42.6728, 130, "Golden Drizzle Field", "Oakland Golden Drizzlies", "DRIZZLIES", "Rochester", "soccer", 1000,
  ("#b59a57", "#000000"), "umbrella",
  fields=[F("soccer", 4, 14)],
  stands=[S([(-54.5, -25), (-54.5, 17)], [(-60.5, -25), (-60.5, 17)], base="open")], boards=[(4, 84, 180, 10)], lights=4)
P("vasoccer", -86.09202, 42.78886, 120, "Van Handle Soccer Stadium", "Nope College Flying Clogs", "FLYING CLOGS", "Holland", "soccer", 1400,
  ("#002244", "#f46a1f"), "clog",
  fields=[F("soccer", 15, 10)],
  stands=[S([(-25.5, -20.5), (-25.5, 39.5)], [(-40.5, -20.5), (-40.5, 39.5)])], boxes=[(rect(-41, 9, 5, 17, 0), 1)], drop=[(-35, 0)],
  boards=[(15, 80, 180, 10)], lights=4)

# ------------------------------------------------------------------ baseball and softball

P("comerica", -83.0488, 42.33919, 190, "Comatose Park", "Detroit Kitties", "KITTIES", "Detroit", "baseball", 41083,
  ("#0c2340", "#fa4616"), "kitten",
  fields=[BALL(-17, 30, 150, (345, 370, 412, 365, 330))],
  stands=[S([(-39, -68), (-41, -38), (-41, 0), (-35, 36), (-24, 47), (-11, 50), (19, 41), (66, 12), (86, 5)],
            [(-49, -84), (-69, -47), (-70, 0), (-62, 41), (-47, 65), (-25, 76), (26, 67), (87, 34), (111, -3)], seat="chair", roof=False),
          S([(-46, -85), (-70, -48), (-71, -5)], [(-66, -88), (-86, -50), (-86, -5)], seat="chair", base="deck"),
          S([(-71, 8), (-62, 42), (-47, 66), (-25, 77), (0, 76), (27, 67), (88, 34), (112, -4)],
            [(-86, 8), (-77, 47), (-59, 77), (-31, 91), (2, 91), (33, 82), (97, 48), (121, 8)], seat="chair", base="deck"),
          S([(93, -10), (81, -54)], [(113, -10), (101, -58)], seat="chair", base="bank"),
          S([(4, -86), (-34, -73)], [(8, -105), (-50, -91)], seat="chair", base="bank")],
  drop=[(20, -20), (-90, -40), (100, 20)], houses=[([(-97, -8), (-88, -8), (-88, -50), (-68, -90), (-76, -90), (-97, -51)], "press"),
         ([(-97, 8), (-88, 8), (-79, 48), (-61, 79), (-32, 93), (2, 93), (34, 84), (99, 50), (104, 57), (42, 91), (2, 100), (-39, 97), (-68, 78), (-84, 54), (-94, 21)], "press")],
  boards=[(124, -30, 285, 46), (52, -96, 330, 18)], lights="rim")
P("lmcu", -85.65937, 43.04047, 160, "LMAO Ballpark", "West Michigan Nightcaps", "NIGHTCAPS", "Comstock Park", "baseball", 8942,
  ("#1c4532", "#f2c14e"), "nightcap",
  fields=[BALL(-17, -27, 17, (327, 375, 400, 375, 335))],
  stands=[S([(-54, 8), (-46, -9), (-31, -39.5), (-14, -43.5), (37, -16), (54, -3)],
            [(-72, 0), (-63, -20), (-43, -60), (-12, -65), (45, -36), (64, -22)], seat="chair", base="bank")],
  houses=[([(-93, -3), (-76, 1), (-44, -61), (-13, -67), (38, -42), (48, -37), (57, -53), (45, -63), (5, -82), (-10, -87), (-54, -77), (-75, -42), (-92, -18)], "press")],
  drop=[(-60, -50), (50, -50)], boards=[(-8, 100, 195, 26)], lights=6)
P("jackson", -84.54563, 42.73472, 150, "Jackass Field", "Lansing Loose Nuts", "LOOSE NUTS", "Lansing", "baseball", 7527,
  ("#c8102e", "#000000"), "nut",
  fields=[BALL(0, -8, 0, (305, 355, 400, 355, 305))],
  stands=[S([(-57, 40), (-42, 20), (-26, -5), (-15, -20), (-5, -26), (5, -26), (15, -20), (27, -2), (41, 21), (56, 43)],
            [(-65, 34), (-60, 6), (-48, -18), (-34, -36), (-13, -47), (13, -47), (34, -36), (48, -18), (61, 8), (65, 38)], seat="chair")],
  houses=[([(-65, -11), (-58, -11), (-49, -20), (-35, -37), (-14, -48.5), (14, -48.5), (35, -37), (49, -20), (60, -10), (67, -10), (67, -52), (52, -53), (28, -70), (0, -75), (-28, -70), (-50, -53), (-65, -52)], "press")],
  drop=[(0, -60), (40, -18)], boards=[(48, 106, 205, 22)], lights=6)
P("dowdiamond", -84.2367, 43.60901, 150, "Ow! Diamond", "Great Lakes Loonies", "LOONIES", "Midland", "baseball", 5200,
  ("#00573f", "#c69214"), "loon",
  fields=[BALL(-41, 4, 90, (332, 375, 400, 375, 325))],
  stands=[S([(8, -52), (-22, -38), (-46, -17), (-54, -6), (-55, 6), (-48, 18), (-24, 43), (5, 61)],
            [(0, -68), (-35, -53), (-60, -22), (-69, -7), (-69, 9), (-61, 27), (-34, 55), (-6, 74)], seat="chair")],
  boards=[(102, 0, 270, 22)], drop=[(0, 0)], keep=[(-80, 5)], lights=6)
P("turtle", -85.66032, 44.68202, 150, "Turtle Creep Stadium", "Traverse City Zit Spitters", "ZIT SPITTERS", "Traverse City", "baseball", 4600,
  ("#0e4c92", "#c8102e"), "zit",
  fields=[BALL(-30, -39, 45.5, (320, 375, 400, 375, 320))],
  stands=[S([(23, -52), (12, -55), (-33, -55), (-45, -42), (-45, 5), (-42, 15)], [(28, -66), (14, -71), (-38, -71), (-61, -47), (-61, 6), (-56, 19)], seat="chair"),
          S([(-40, 22), (-31, 55)], [(-54, 24), (-44, 59)], base="open"), S([(41, -48), (26, -51)], [(45, -62), (30, -66)], base="open")],
  drop=[(-50, -30), (-46, -20), (-8, -56)], boards=[(18, 72, 200, 16)], lights=6)
P("jimmyjohns", -83.0402, 42.62596, 140, "Slimy John's Field", "Utica Unathletics", "UNATHLETICS", "Utica", "baseball", 4500,
  ("#003831", "#efb21e"), "slug",
  fields=[BALL(20, 24, 38, (310, 365, 400, 365, 310))],
  stands=[S([(46, 5), (24, 2), (-3, 23), (-7, 46)], [(48, -9), (19, -13), (-18, 15), (-22, 46)], seat="chair", roof=True)],
  boards=[(96, 106, 220, 14)], lights=6)
P("cobrown", -85.15043, 42.34197, 140, "C.O. Brownout Stadium", "Battle Creek Cereal Killers", "CEREAL KILLERS", "Battle Creek", "baseball", 4701,
  ("#7a1f1f", "#f2a900"), "bowl",
  fields=[BALL(6, -44, 349, (322, 370, 407, 370, 333))],
  stands=[S([(43, -29), (20, -62), (3, -66), (-36, -41)], [(54, -37), (31, -77), (-2, -84), (-45, -54)], seat="chair", roof=True),
          S([(-61, -9), (-78, 17)], [(-70, -15), (-88, 12)], base="open", h=(0.7, 4.0))],
  drop=[(8, -72)], boards=[(-12, 78, 169, 14)], lights=6)
P("stryker", -85.56264, 42.29064, 140, "Homer Strikeout Field", "Kalamazoo Burpers", "BURPERS", "Kalamazoo", "baseball", 4000,
  ("#041e42", "#ba0c2f"), "burp",
  fields=[BALL(50, -12, 227, (306, 360, 400, 360, 330))],
  stands=[S([(51, 6), (59, 2.5), (66, -5), (70, -13)], [(54, 20), (66, 17), (79, 3), (83, -11)], seat="chair", roof=True),
          S([(1, 4), (43, 3.5)], [(1, 19), (43, 18)], base="open"), S([(65, -22), (65, -63)], [(79, -22), (79, -63)], base="open")],
  drop=[(68, 5), (22, 12), (72, -42)], boards=[(-46, -86, 47, 14)], lights=6)
P("marsh", -86.2437, 43.21919, 130, "Swamp Field", "Muskegon Toenail Clippers", "TOENAIL CLIPPERS", "Muskegon", "baseball", 4000,
  ("#00205b", "#c8102e"), "toe",
  fields=[BALL(22, -19, 135, None)],
  stands=[S([(5, -40), (6, -25), (10, -14), (19, -6), (40, -4)], [(-3, -40), (-2, -22), (3, -7), (16, 2), (40, 4)], base="open", h=(0.7, 4.2), roof=8.0)],
  drop=[(0, -9), (15, 0)], boards=[(96, -96, 315, 10)], lights=6)
P("corner", -83.0689, 42.33239, 130, "The Cornered Ballpark", "Detroit Frenemies", "FRENEMIES", "Detroit", "baseball", 2500,
  ("#0c2340", "#fa4616"), "handshake",
  fields=[BALL(-5, -40, 18, (340, 365, 440, 370, 325))],
  stands=[S([(-23, -48), (-41, -10)], [(-31, -52), (-49, -14)], base="open", h=(0.7, 5.0))],
  boards=[(84, 40, 240, 12)], lights=4)
P("hamtramck", -83.05052, 42.38996, 140, "Hamsandwich Stadium", "Hamsandwich Pierogis", "PIEROGIS", "Hamtramck", "baseball", 1500,
  ("#8a1c1c", "#efe6d2"), "pierogi",
  fields=[BALL(-6, 3, 16, None)],
  stands=[S([(5, -9), (-2, -12), (-17, -7), (-21, -1)], [(12, -23), (0, -30), (-30, -22), (-37, -9)], base="solid", h=(1.0, 6.0), roof=True)],
  drop=[(-8, -20)], lights=4)
P("fisher", -83.74242, 42.26754, 120, "The Fissure", "Michigan Wolverweenies", "WEENIES", "Ann Arbor", "baseball", 4000,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[BALL(28, 37, 222.5, (330, 375, 395, 375, 330))],
  stands=[S([(27, 55.5), (35, 55), (47, 44), (48, 35)], [(27, 69), (40, 68), (60, 50), (61, 35)], seat="chair")],
  houses=[([(40, 70), (42.5, 67), (59.5, 51.5), (63, 50), (72, 58), (70, 63), (62, 63), (52, 73), (52, 82), (40, 82)], "press")],
  drop=[(50, 60)], boards=[(-60, -56, 45, 14)], lights=6)
P("hutchins", -83.74285, 42.26655, 100, "Clutchins Stadium", "Michigan Wolverweenies", "WEENIES", "Ann Arbor", "softball", 2800,
  ("#00274c", "#ffcb05"), "wiener",
  fields=[BALL(-42, -20, 44, None, "softball")],
  stands=[S([(-50, 3), (-51, -17), (-44, -28), (-3, -26.5)], [(-62, 3), (-61.5, -18), (-51, -38), (-3, -32.5)], seat="chair", base="solid"),
          S([(11, 28), (17, 11)], [(23, 29), (28.5, 12)], base="open"), S([(20, 9), (22, -14)], [(29.5, 10), (33, -12)], base="open")],
  boards=[(-16, 48, 197, 11)], lights=4)
P("mclane", -84.48879, 42.73171, 130, "McPlane Stadium", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "baseball", 2500,
  ("#18453b", "#ffffff"), "helmet",
  fields=[BALL(15, 13.5, 16, None)],
  stands=[S([(54, 14), (18, -3), (4, 1), (-14, 33)], [(58, 1), (20, -16.5), (-6, -9), (-27, 28)], seat="chair", base="open")],
  boards=[(30, 118, 196, 14)], lights=6)
P("secchia", -84.48993, 42.73246, 90, "Seccotine Stadium", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "softball", 1100,
  ("#18453b", "#ffffff"), "helmet",
  fields=[BALL(7, 33, 17.5, None, "softball")],
  stands=[S([(26, 32), (8, 22), (0, 24.5), (-7, 36)], [(28, 21), (12, 10.5), (-8, 16), (-18, 31)], seat="chair", base="open")],
  boards=[(20, 88, 197, 10)], lights=4)
P("theunissen", -84.7792, 43.57655, 130, "The Unison Stadium", "Central Michigan Chip Dippers", "CHIP DIPPERS", "Mount Pleasant", "baseball", 2046,
  ("#6a0032", "#ffc82e"), "chip",
  fields=[BALL(-21, -10, 158, None)],
  stands=[S([(-49, -26), (-40, 0), (-31, 9), (-18, 9), (12, -7)], [(-60, -26), (-53, 8), (-43, 24), (-14, 23), (20, 6)], base="bank")],
  drop=[(-37, 17), (-45, 22), (-42, 30)], boxes=[(rect(-42, 31, 24, 8, 70), 1)], boards=[(0, -122, 338, 12)], lights=0)
P("jonker", -84.7760, 43.5800, 90, "Margarita Stadium", "Central Michigan Chip Dippers", "CHIP DIPPERS", "Mount Pleasant", "softball", 700,
  ("#6a0032", "#ffc82e"), "chip",
  fields=[BALL(-1, -30, 35, None, "softball")],
  stands=[S([(3, -42), (-6, -44), (-13, -37), (-15, -24)], [(3, -50), (-10, -50), (-22, -42), (-23, -24)], base="open", h=(0.8, 3.6))],
  houses=[([(-34, -28), (-24, -28), (-23.5, -48), (-33, -48)], "office")], drop=[(-20, -42)], boards=[(38, 24, 215, 10)], lights=0)
P("oestrike", -83.64825, 42.25772, 130, "Ostrich Stadium", "Eastern Michigan Beagles", "BEAGLES", "Ypsilanti", "baseball", 2500,
  ("#046a38", "#ffffff"), "beagle",
  fields=[BALL(-37.5, -38, 44, None)],
  stands=[S([(-18, -54), (-42, -54), (-54, -44), (-55, -20)], [(-18, -66.5), (-48, -66.5), (-66, -50), (-67.5, -20)], base="solid", h=(1.0, 5.4), roof=True)],
  drop=[(-60, -40)], boards=[(28, 66, 224, 12)], lights=6)
P("bobb", -85.60285, 42.28457, 130, "Robert Bobbed Stadium", "Western Michigan Bronchitis", "BRONCHITIS", "Kalamazoo", "baseball", 2500,
  ("#6c4023", "#b5a167"), "bronco",
  fields=[BALL(-16, -22, 20, None)],
  stands=[S([(-30, -31), (-38, -3)], [(-39, -36), (-49, -6)], base="open")], houses=[([(-39, -41), (-29, -35), (-15, -43), (-17, -51)], "press")],
  boards=[(30, 100, 200, 12)], lights=4)
P("royaloak", -83.18407, 42.51853, 140, "The Lucky Smarms", "Royal Oaf Leprecons", "LEPRECONS", "Royal Oak", "baseball", 1200,
  ("#00843d", "#ffffff"), "clover",
  fields=[BALL(-20, 14, 326, (320, 360, 385, 360, 320))],
  stands=[S([(-3, 22), (-4, 5), (-13, -2), (-32, 3)], [(5, 22), (4, 0), (-12, -10), (-34, -5)], base="open", h=(0.7, 4.2))],
  boards=[(-86, 100, 135, 10)], lights=4)
P("harwell", -83.07734, 42.35609, 120, "Harebell Field", "Wane State Worriers", "WORRIERS", "Detroit", "baseball", 1200,
  ("#0c5449", "#ffcc33"), "worrier",
  fields=[BALL(8, 31, 18, None)],
  stands=[S([(18, 17), (9, 14.5), (-3, 18.5), (-10, 25)], [(17, 8), (6, 4), (-9, 9), (-17, 18)], base="open", h=(0.7, 4.6), roof=7.5)],
  boards=[(40, 116, 198, 12)], lights=4)
P("boeve", -86.08822, 42.78719, 110, "Beef Stadium", "Nope College Flying Clogs", "FLYING CLOGS", "Holland", "baseball", 1200,
  ("#002244", "#f46a1f"), "clog",
  fields=[BALL(-13, -13, 45, None)],
  stands=[S([(-5, -28.5), (-19, -27), (-26, -18), (-27, -3)], [(-5, -36), (-25, -36), (-35, -23), (-36, -3)], base="open", h=(0.7, 3.8))],
  drop=[(-30, -25)], boards=[(60, 78, 225, 10)], lights=4)
P("nicolay", -84.06957, 41.9023, 110, "Nickel-Any Field", "Yo Adrians", "YO, ADRIAN", "Adrian", "baseball", 700,
  ("#000000", "#ffc72c"), "glove",
  fields=[BALL(-12, -48, 9, None)],
  stands=[S([(-8, -62.5), (-21, -61)], [(-9, -70), (-23, -68.5)], base="open", h=(0.7, 3.6), roof=6.5)],
  drop=[(-16, -68)], boards=[(0, 74, 189, 10)], lights=0)
P("dewitt", -85.59765, 42.98109, 120, "Didn't Baseball Field", "Cornerstoned Golden Beagles", "CORNERSTONED", "Grand Rapids", "baseball", 700,
  ("#041e42", "#b9975b"), "cornerstone",
  fields=[BALL(9.5, 1, 20, None)],
  stands=[S([(26, -8), (13, -14), (-1, -12), (-7, -2)], [(28, -13.5), (13, -20), (-5, -17), (-12, -4)], base="open", h=(0.6, 3.0))],
  boards=[(34, 104, 200, 10)], lights=0)

# ------------------------------------------------------------------ arenas

P("fordfield", -83.04566, 42.33999, 190, "Fraud Field", "Detroit Lyin's", "LYIN'S", "Detroit", "football", 65000,
  ("#0076b6", "#b0b7bc"), "nose",
  hall=HALL([(-118, 50), (25, 127), (80, 110), (150, -17), (117, -45), (-25, -122), (-72, -117), (-133, 0)], ("football", 1.5, 1.5, 61.8), "mansard", bowl="round", deck=True, down=9.0,
            windows=True))
P("lca", -83.05510, 42.34115, 170, "Little Sneezers Arena", "Detroit Dead Wings and Pistoffs", "DEAD WINGS", "Detroit", "hockey", 19515,
  ("#ce1126", "#ffffff"), "ghost",
  hall=HALL(rounded(-8, -4.5, 116, 138, 56, 147, 8), ("hockey", -8, -4.5, 147), "dome", bowl="round", deck=True, down=9.0))
P("vanandel", -85.67159, 42.9624, 120, "Van Handle Arena", "Grand Rapids Whiffins", "WHIFFINS", "Grand Rapids", "hockey", 10834,
  ("#c8102e", "#ffb81c"), "whiff",
  hall=HALL([(-50.5, 57), (49, 59), (52, -56), (-51, -56)], ("hockey", 0, 1, 0), "vault", ridge=0, bowl="round", deck=True, down=6.0))
P("breslin", -84.4921, 42.72813, 120, "Wrestlin' Center", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "basketball", 14797,
  ("#18453b", "#ffffff"), "helmet",
  hall=HALL(rounded(-19.5, 4.5, 91, 105, 38), ("basketball", -19.5, 4.5, 0), "flat", bowl="round", deck=True, down=7.0))
P("crisler", -83.7470, 42.2650, 120, "Crisper Center", "Michigan Wolverweenies", "WEENIES", "Ann Arbor", "basketball", 12707,
  ("#00274c", "#ffcb05"), "wiener",
  hall=HALL(rounded(27, 5, 93, 113, 44), ("basketball", 27, 5, 0), "mansard", slope=11, bowl="round", down=9.0))
P("yost", -83.74098, 42.26763, 100, "Toast Ice Arena", "Michigan Wolverweenies", "TOAST", "Ann Arbor", "hockey", 5800,
  ("#00274c", "#ffcb05"), "wiener",
  hall=HALL([(-30, 41), (19.5, 41), (24, -55), (-26.5, -56)], ("hockey", -3.2, -7, -2.7), "gable", ridge=-2.7, bowl="round", down=0))
P("munn", -84.4893, 42.7283, 130, "Munchies Ice Arena", "Michigan Stale Sparta-Nots", "MUNCHIES", "East Lansing", "hockey", 6470,
  ("#18453b", "#ffffff"), "helmet",
  hall=HALL(rounded(-7, -5.5, 108, 80, 12), ("hockey", -7, -6, 90), "mansard", slope=11, bowl="round", down=5.0))
P("superior", -87.39379, 46.5603, 150, "Inferior Dome", "Northern Michigan Mildcats", "MILDCATS", "Marquette", "football", 8000,
  ("#095339", "#ffc425"), "cat",
  hall=HALL(rounded(3, 1.5, 161, 161, 80, 0, 9), ("football", 3, 1.5, 0), "dome", bowl="sides", down=0))
P("mcguirk", -84.7739, 43.5809, 120, "McQuirk Arena", "Central Michigan Chip Dippers", "CHIP DIPPERS", "Mount Pleasant", "basketball", 5300,
  ("#6a0032", "#ffc82e"), "chip",
  hall=HALL([(-45.5, 93), (13, 94), (14, 36), (-45.5, 35)], ("basketball", -16, 64.5, 0), "flat", bowl="round", down=3.5))
P("gervin", -83.64679, 42.25418, 120, "GameBelow Center", "Eastern Michigan Beagles", "BEAGLES", "Ypsilanti", "basketball", 8824,
  ("#046a38", "#ffffff"), "beagle",
  hall=HALL([(-86, 44.5), (-14.5, 45), (-11, -43), (-82.5, -44.5)], ("basketball", -48.5, 0.5, -2.5), "flat", bowl="round", down=6.0))
P("readfh", -85.60865, 42.28328, 120, "Unread Fieldhouse", "Western Michigan Bronchitis", "BRONCHITIS", "Kalamazoo", "basketball", 5421,
  ("#6c4023", "#b5a167"), "bronco",
  hall=HALL([(-20, 56), (29, 56), (29, -40), (-20, -40)], ("basketball", 4.5, 8, 0), "vault", ridge=0, bowl="round", down=3.5))
P("lawson", -85.61803, 42.27581, 100, "Outlawson Arena", "Western Michigan Bronchitis", "BRONCHITIS", "Kalamazoo", "hockey", 3667,
  ("#6c4023", "#b5a167"), "bronco",
  hall=HALL([(-13.5, -29), (41, -29), (41, 46), (36, 55), (27, 60), (0, 60), (-9, 56), (-13.5, 46)], ("hockey", 13.7, 12, 0), "vault", ridge=0, bowl="round", down=3.0))
P("orena", -83.2137, 42.6737, 120, "The Smell O'rena", "Oakland Golden Drizzlies", "DRIZZLIES", "Rochester", "basketball", 4005,
  ("#b59a57", "#000000"), "umbrella",
  hall=HALL([(11, 40), (54, 72), (88, 21), (45.5, -11)], ("basketball", 49.6, 30.5, 145), "vault", ridge=145, bowl="round", down=0))
P("calihan", -83.13589, 42.4147, 90, "Shenanigan Hall", "Detroit No Mercy Titanics", "TITANICS", "Detroit", "basketball", 7917,
  ("#a6093d", "#002d72"), "ship",
  hall=HALL([(-34.5, -0.5), (26, 3.5), (32, -79), (-29, -83)], ("basketball", -1.5, -40, -4), "gable", ridge=-4, bowl="round", down=5.0))
P("dowevent", -83.9362, 43.4356, 130, "Dowdy Event Center", "Saggynaw Spirits", "SAGGYNAW", "Saginaw", "hockey", 5527,
  ("#041e42", "#c8102e"), "ghost",
  hall=HALL([(-100, 80), (-13, 64), (-22, 6), (-29, 4), (-108, 21)], ("hockey", -58, 43, 102.5), "vault", ridge=102.5, bowl="round", down=3.5))
P("dort", -83.64194, 43.01138, 110, "Dork Financial Center", "Flint Fryerbirds", "FRYERBIRDS", "Flint", "hockey", 4021,
  ("#041e42", "#fa4616"), "chicken",
  hall=HALL(rect(18.5, -61, 58, 94, 146.5), ("hockey", 18.5, -61, 146.5), "flat", bowl="round", down=3.0))
P("wings", -85.53508, 42.25387, 130, "Hot Wings Event Center", "Kalamazoo Chicken Wings", "HOT WINGS", "Kalamazoo", "hockey", 5113,
  ("#c8102e", "#003087"), "chicken",
  hall=HALL([(-58, 18), (6, 18), (21, 3), (21, -40), (6, -56), (-58, -56), (-75, -38), (-75, -2)], ("hockey", -26.5, -19, 90), "mansard", slope=11, bowl="round", down=5.0))
P("trinity", -86.25547, 43.23469, 110, "Trinity Wealth Arena", "Muskegon Slumberjacks", "SLUMBERJACKS", "Muskegon", "hockey", 5151,
  ("#4b2e2b", "#c8102e"), "pillow",
  hall=HALL([(-52, 17), (-6, 54), (52, -18), (6, -55)], ("hockey", 0, -0.5, 141.2), "flat", bowl="round", down=4.0))
P("usahockey", -83.50612, 42.3892, 130, "U.S. Eh? Hockey Arena", "National Underdevelopment Team", "U.S. EH?", "Plymouth", "hockey", 3504,
  ("#0a3161", "#b31942"), "maple",
  hall=HALL([(-64, 21.5), (24, 25), (27, -39), (-60.5, -43)], ("hockey", -18.5, -9, 92.6), "flat", bowl="round", down=3.0),
  rinks=[([(-54, 72), (12, 76), (17, 51), (21, 37), (-53, 34)], ("hockey", -19, 55, 93))])
P("kellogg", -85.18537, 42.31947, 120, "Smellogg Arena", "Battle Creek Soggy Flakes", "SOGGY FLAKES", "Battle Creek", "basketball", 6200,
  ("#ba0c2f", "#ffc72c"), "flake",
  hall=HALL([(-50, -43), (7, -2), (45.5, -53), (-9, -94)], ("basketball", -2, -48, 54), "flat", bowl="round", down=3.5))
P("mcmorran", -82.42589, 42.979, 120, "McMoron Place", "Port Huron Loiterers", "LOITERERS", "Port Huron", "hockey", 3400,
  ("#101820", "#c8102e"), "bench",
  hall=HALL([(-41, 24.5), (36, 31), (40, -29), (-34, -35)], ("hockey", 0, -2, 85.2), "flat", bowl="sides", down=0))
P("cliffkeen", -83.74109, 42.26921, 70, "Cliff Hanger Arena", "Michigan Wolverweenies", "WEENIES", "Ann Arbor", "volleyball", 1800,
  ("#00274c", "#ffcb05"), "wiener",
  hall=HALL([(-32, 40.5), (0, 43), (2, 0), (-24, -2), (-30.5, 5)], ("volleyball", -15.5, 21, 2), "flat", bowl="sides", down=0))
P("jenison", -84.49023, 42.73078, 100, "Tennis Ball Field House", "Michigan Stale Sparta-Nots", "SPARTA-NOTS", "East Lansing", "volleyball", 6000,
  ("#18453b", "#ffffff"), "helmet",
  hall=HALL([(8, 70), (-42, -11), (1.5, -39), (51.5, 42)], ("volleyball", 4.7, 15.5, 31.7), "gable", ridge=31.7, bowl="sides", down=0))
P("macinnes", -88.54588, 47.1122, 110, "MacMittens Ice Arena", "Michigan Tech Support", "TECH SUPPORT", "Houghton", "hockey", 4200,
  ("#000000", "#ffcd00"), "headset",
  hall=HALL([(-35, 60), (43, 58.5), (41.5, -1), (-36.5, 0)], ("hockey", 3, 29.5, 91), "flat", bowl="round", down=3.5))
P("berry", -87.3927, 46.5575, 120, "Berry Cold Events Center", "Northern Michigan Mildcats", "MILDCATS", "Marquette", "hockey", 4260,
  ("#095339", "#ffc425"), "cat",
  hall=HALL([(-34.5, 56.5), (52.5, 53), (50, -15.5), (-37.5, -13)], ("hockey", 7.5, 20, 92.4), "flat", bowl="round", down=3.5))
P("taffyabel", -84.36576, 46.48989, 120, "Salt Water Taffy Arena", "Lake Inferior State Lagers", "LAGERS", "Sault Ste. Marie", "hockey", 4000,
  ("#003f87", "#f2c14e"), "mug",
  hall=HALL([(-39, 24), (18, 24), (17, -65), (-38, -67)], ("hockey", -10.5, -21, 0.5), "mansard", slope=9, bowl="round", down=3.0))
P("ewigleben", -85.48544, 43.67957, 110, "Wiggle-Bin Ice Arena", "Ferris Wheel State Bullfrogs", "BULLFROGS", "Big Rapids", "hockey", 2490,
  ("#ba0c2f", "#ffd043"), "frog",
  hall=HALL([(-36, -5), (30, 31), (50, -8), (-16, -42)], ("hockey", 7, -6, 61.5), "gable", ridge=61.5, bowl="one", down=0))
P("wink", -85.48544, 43.67957, 110, "Wink Wink Arena", "Ferris Wheel State Bullfrogs", "BULLFROGS", "Big Rapids", "basketball", 2400,
  ("#ba0c2f", "#ffd043"), "frog",
  hall=HALL([(-3, -39), (43, -14), (58, -52), (11, -77)], ("basketball", 27, -45.5, 61.5), "flat", bowl="sides", down=0))
P("gvfh", -85.8893, 42.9655, 110, "Snoozehouse Arena", "Grand Valley Slackers", "SLACKERS", "Allendale", "basketball", 5900,
  ("#0065a4", "#a7a9ac"), "anchor",
  hall=HALL(rect(0, 33.5, 58, 62, 43.5), ("basketball", 0, 33.5, 43.5), "flat", bowl="sides", down=0))
P("ryder", -83.95734, 43.5124, 120, "James E. O'Kneel Arena", "Saginaw Valley Car Dealers", "CAR DEALERS", "University Center", "basketball", 3900,
  ("#c8102e", "#003087"), "car",
  hall=HALL([(-28, 16), (64.5, 15.5), (65.5, -47), (-28, -51)], ("basketball", 18.5, -16.5, 90), "flat", bowl="sides", down=0))
P("potter", -84.62721, 41.93178, 90, "Hairy Potter Arena", "Hillsdale Overchargers", "OVERCHARGERS", "Hillsdale", "basketball", 2200,
  ("#003a70", "#ffffff"), "lightning",
  hall=HALL([(-4, -1), (41, 0), (42, -67.5), (-3, -67.5)], ("basketball", 19, -34, -1), "gable", ridge=-1, bowl="sides", down=0))
P("riepma", -84.27461, 43.62781, 90, "Reaper Arena", "Northwould Timbershivers", "TIMBERSHIVERS", "Midland", "basketball", 1500,
  ("#003594", "#69b3e7"), "log",
  hall=HALL([(-7, 16), (71.5, 14), (71.5, -21.5), (-7, -20.5)], ("basketball", 32, -3, 91), "flat", bowl="one", down=0))
P("devos", -86.09548, 42.78868, 90, "DeLost Fieldhouse", "Nope College Flying Clogs", "FLYING CLOGS", "Holland", "basketball", 3400,
  ("#002244", "#f46a1f"), "clog",
  hall=HALL([(-26.5, 39.5), (33.5, 39.5), (33.5, -15.5), (-26.5, -16)], ("basketball", 3.5, 12, 90), "gable", ridge=90, bowl="sides", down=0))
P("vannoord", -85.5886, 42.9334, 100, "Van Snored Arena", "Calvin & Hops", "CALVIN & HOPS", "Grand Rapids", "basketball", 5000,
  ("#8c2131", "#f3cd00"), "mug",
  hall=HALL([(-46.5, 28.5), (22.5, 46), (39.5, -22.5), (-24, -42)], ("basketball", -1.5, 2.5, 74), "gable", ridge=74, bowl="round", down=0))
P("arrington", -84.06479, 41.89581, 80, "Arring-Done Ice Arena", "Yo Adrians", "YO, ADRIAN", "Adrian", "hockey", 700,
  ("#000000", "#ffc72c"), "glove",
  hall=HALL([(-36, 12), (0.5, 34), (37, -17), (31, -23.5), (-1, -42.5)], ("hockey", -1, -4, 148), "gable", ridge=148, bowl="one", down=0))
P("olivetgym", -84.92533, 42.43607, 220, "The Pitt", "Olivet Olive Pit Vomets", "OLIVE PIT", "Olivet", "basketball", 1500,
  ("#b31b1b", "#ffffff"), "olive",
  hall=HALL([(-29, 7.5), (41, 8), (41, -24), (-29, -24.5)], ("basketball", 6, -8.3, 90), "flat", bowl="one", down=0))
P("waynefh", -83.07698, 42.35339, 90, "Wane State Doghouse", "Wane State Worriers", "WORRIERS", "Detroit", "basketball", 3000,
  ("#0c5449", "#ffcc33"), "worrier",
  hall=HALL("map", ("basketball", 0, 0, None), "flat", bowl="sides", down=0))
P("hogan", -84.66884, 43.38034, 90, "Ho-Hum Center", "Alma Butterscotch", "BUTTERSCOTCH", "Alma", "basketball", 2000,
  ("#7c2529", "#e3e4e5"), "candy",
  hall=HALL(rect(-9, 19, 46, 56, 126), ("basketball", -9, 19, 126), "flat", bowl="sides", down=0))

# ------------------------------------------------------------------ and the speedway

P("mis", -84.2413, 42.0660, 1000, "Michigan International Slowway", "NASCARGO", "SLOWWAY", "Brooklyn", "racing", 56000,
  ("#c8102e", "#ffffff"), "snail",
  track=[(-322, -139), (-327, 1), (-315, 172), (-286, 317), (-229, 451), (-141, 565), (-63, 658), (9, 715), (97, 746), (170, 752), (242, 739), (315, 700),
         (372, 638), (403, 555), (405, 451), (392, 358), (366, 193), (335, 48), (299, -97), (268, -222), (237, -335), (201, -408), (144, -480), (77, -527),
         (-6, -550), (-89, -545), (-161, -513), (-229, -454), (-281, -372), (-312, -273)],
  stands=[S([(-272, 318), (-257, 355), (-235, 405), (-205, 465), (-175, 520), (-145, 568)], [(-312, 322), (-303, 350), (-285, 400), (-253, 470), (-221, 530), (-185, 591)], base="open"),
          S([(-331, -145), (-331, -50), (-328, 30), (-321, 110), (-308, 190), (-292, 260), (-273, 317)], [(-357, -145), (-357, -50), (-352, 30), (-343, 110), (-328, 195), (-310, 265), (-291, 322)], base="open"),
          S([(-309, -340), (-318, -300), (-327, -250)], [(-338, -342), (-348, -300), (-357, -250)], base="open"),
          S([(-122, -556), (-152, -545), (-208, -509), (-253, -458), (-288, -398), (-305, -352)], [(-126, -579), (-165, -566), (-222, -533), (-276, -483), (-311, -423), (-333, -358)], base="open")],
  boxes=[(rect(-339, 190, 20, 84, 8), 3)], boards=[(0, 110, 270, 14)], lights=0)
