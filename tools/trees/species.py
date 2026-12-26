"""Every kind of tree that grows in Michigan, and the taller shrubs: what its leaves, bark and crown look like, how tall
it gets and where it stands.

Native trees after Barnes & Wagner, "Michigan Trees", and the list of Michigan Tech's forestry school
(mff.forest.mtu.edu/TreeBasics/TreeIDspplist.htm); the planted ones after the tree inventories of Michigan cities.

LEAVES  shape and options: see leaves.py. `size` is the length of a leaf (or needle) in meters.
BARK    a texture of bark.py and a tint.
CROWN   shape of the crown (grow.py), then height and width of a grown tree in the open, in meters.
WHERE   how common it is per region and community, see REGIONS and COMMUNITIES. Shares count among neighbours only.
"""

# South: below a line from Muskegon to Saginaw Bay. North: the rest of the Lower Peninsula. East and west: the Upper Peninsula.
REGIONS = ["south", "north", "east", "west"]

# What stands together. The game picks one for every stretch of woods (game/scripts/woods.gd).
COMMUNITIES = [
    "dry_oak",      # oaks and hickories on sandy or gravelly hills
    "mesic",        # beech, maple and their company on good soil
    "floodplain",   # along rivers
    "swamp",        # wet woods of broadleaf trees
    "aspen",        # young woods after a fire or a clearcut
    "pine",         # pine woods on sand
    "hemlock",      # shady hemlock and white pine
    "boreal",       # spruce, fir and birch
    "cedar_swamp",  # wet woods of conifers
    "bog",          # black spruce and tamarack
    "yard",         # gardens and streets
    "orchard",
    "scrub",        # shrubs on dry land
    "wet_scrub",    # shrubs on wet land
    "under",        # what grows below the big trees
]

SPECIES = []


def tree(key, name, latin, leaves, bark, crown, where, regions=(1, 1, 1, 1), shrub=False, stems=1):
    SPECIES.append(dict(key=key, name=name, latin=latin, leaves=leaves, bark=bark, crown=crown, where=where,
                        regions=regions, shrub=shrub, stems=stems))


def leaf(kind, size, color, **more):
    return dict(kind=kind, size=size, color=color, **more)


# ---------------------------------------------------------------- maples
G1, G2, G3 = (92, 128, 50), (78, 116, 46), (104, 140, 58)       # mid, dark and light green

tree("sugar_maple", "Sugar maple", "Acer saccharum", leaf("maple", .13, (84, 124, 44), depth=.50, teeth=1, pair=True),
     ("furrowed", (1.0, .98, .95)), ("oval", 25, 15), dict(mesic=30, dry_oak=2, hemlock=4, yard=7), (1, 1.3, 1.2, 1.7))
tree("black_maple", "Black maple", "Acer nigrum", leaf("maple", .14, (66, 104, 40), depth=.38, teeth=0, pair=True, droop=.5),
     ("furrowed", (.75, .73, .72)), ("oval", 24, 14), dict(mesic=2.5, floodplain=2), (1, .3, 0, 0))
tree("red_maple", "Red maple", "Acer rubrum", leaf("maple", .10, (96, 132, 56), depth=.42, teeth=3, pair=True, stalk=(150, 60, 50)),
     ("scaly", (.96, .96, .98)), ("oval", 22, 12), dict(mesic=8, dry_oak=8, swamp=18, aspen=8, pine=4, hemlock=6, boreal=3, cedar_swamp=3, yard=7))
tree("silver_maple", "Silver maple", "Acer saccharinum", leaf("maple", .13, (112, 146, 78), depth=.72, teeth=3, pair=True, under=(190, 204, 186)),
     ("shaggy", (.98, .98, 1.0)), ("vase", 27, 18), dict(floodplain=22, swamp=10, yard=6), (1.2, .7, .3, .2))
tree("norway_maple", "Norway maple", "Acer platanoides", leaf("maple", .14, (62, 100, 38), depth=.44, teeth=2, pair=True),
     ("ridged_fine", (.92, .92, .92)), ("round", 17, 14), dict(yard=16), (1.2, 1, .7, .5))
tree("crimson_maple", "Crimson King maple", "Acer platanoides 'Crimson King'", leaf("maple", .14, (92, 44, 46), depth=.44, teeth=2, pair=True),
     ("ridged_fine", (.86, .84, .84)), ("round", 14, 11), dict(yard=3), (1.2, .8, .3, .2))
tree("boxelder", "Boxelder", "Acer negundo", leaf("pinnate", .19, (118, 150, 66), leaflets=5, wide=.52, teeth=2, pair=True, keys=(168, 172, 96)),
     ("ridged_fine", (.98, .94, .86)), ("spreading", 14, 13), dict(floodplain=8, aspen=2, yard=2, scrub=1), (1.2, .8, .4, .3))
tree("striped_maple", "Striped maple", "Acer pensylvanicum", leaf("maple", .16, (106, 144, 58), depth=.22, teeth=2, three=True, pair=True),
     ("striped", (1, 1, 1)), ("vase", 8, 6), dict(under=6), (0, 1, 1.5, 1.2))
tree("mountain_maple", "Mountain maple", "Acer spicatum", leaf("maple", .10, (98, 134, 56), depth=.25, teeth=4, three=True, pair=True, berries=(190, 70, 52)),
     ("smooth", (.80, .74, .66)), ("shrub", 5.5, 4.5), dict(under=5), (0, .8, 1.4, 1.4), stems=4)
tree("hedge_maple", "Hedge maple", "Acer campestre", leaf("maple", .08, (80, 112, 46), depth=.5, teeth=0, pair=True),
     ("ridged_fine", (.94, .88, .78)), ("round", 10, 9), dict(yard=1.5), (1.2, .4, 0, 0))
tree("amur_maple", "Amur maple", "Acer ginnala", leaf("maple", .09, (92, 130, 50), depth=.3, teeth=3, three=True, long=1.35, pair=True, keys=(196, 92, 80)),
     ("smooth", (.86, .82, .76)), ("shrub", 6, 6), dict(yard=1.5, scrub=.3), stems=3)
tree("japanese_maple", "Japanese maple", "Acer palmatum", leaf("maple", .08, (128, 46, 44), depth=.78, teeth=2, pair=True),
     ("smooth", (.76, .70, .64)), ("spreading", 5.5, 6), dict(yard=1.2), (1.2, .4, 0, 0), stems=2)

# ---------------------------------------------------------------- oaks
tree("white_oak", "White oak", "Quercus alba", leaf("oak_round", .16, (96, 130, 66), lobes=4, depth=.55),
     ("plates_pale", (1, 1, 1)), ("spreading", 26, 22), dict(dry_oak=20, mesic=3, yard=1.5), (1.3, .8, .05, 0))
tree("bur_oak", "Bur oak", "Quercus macrocarpa", leaf("oak_bur", .20, (82, 116, 56), lobes=4, depth=.55),
     ("deep", (.92, .90, .88)), ("spreading", 25, 23), dict(dry_oak=2, floodplain=2.5, swamp=3, yard=1.5), (1.2, .4, .2, .2))
tree("swamp_white_oak", "Swamp white oak", "Quercus bicolor", leaf("oak_wavy", .15, (84, 118, 54), lobes=6, depth=.22, wide=.62, under=(186, 196, 172)),
     ("plates_pale", (.86, .85, .83)), ("round", 22, 17), dict(swamp=8, floodplain=5, yard=1.5), (1.2, .1, 0, 0))
tree("chinkapin_oak", "Chinkapin oak", "Quercus muehlenbergii", leaf("oak_wavy", .15, (98, 128, 52), lobes=9, depth=.14, wide=.42),
     ("plates_pale", (1, .98, .95)), ("round", 18, 15), dict(dry_oak=.8, floodplain=.6), (1, 0, 0, 0))
tree("dwarf_chinkapin_oak", "Dwarf chinkapin oak", "Quercus prinoides", leaf("oak_wavy", .11, (98, 126, 54), lobes=6, depth=.16, wide=.48),
     ("smooth", (.72, .68, .62)), ("shrub", 4, 4), dict(scrub=.8), (1, 0, 0, 0), True, stems=4)
tree("chestnut_oak", "Chestnut oak", "Quercus montana", leaf("oak_wavy", .16, (92, 122, 48), lobes=11, depth=.09, wide=.48),
     ("deep", (.80, .76, .72)), ("round", 20, 15), dict(dry_oak=.4), (1, 0, 0, 0))
tree("red_oak", "Northern red oak", "Quercus rubra", leaf("oak_pointed", .18, (74, 110, 42), lobes=4, depth=.42),
     ("ski_tracks", (1, 1, 1)), ("round", 26, 19), dict(dry_oak=16, mesic=9, pine=7, aspen=5, hemlock=2, yard=3))
tree("black_oak", "Black oak", "Quercus velutina", leaf("oak_pointed", .18, (62, 98, 36), lobes=3, depth=.52),
     ("deep", (.58, .56, .55)), ("round", 23, 17), dict(dry_oak=17, pine=1), (1.3, .6, 0, 0))
tree("scarlet_oak", "Scarlet oak", "Quercus coccinea", leaf("oak_pointed", .14, (76, 118, 44), lobes=3, depth=.74),
     ("ski_tracks", (.82, .80, .79)), ("round", 21, 14), dict(dry_oak=3, yard=.7), (1, .1, 0, 0))
tree("northern_pin_oak", "Northern pin oak (Hill's oak)", "Quercus ellipsoidalis", leaf("oak_pointed", .12, (82, 120, 46), lobes=3, depth=.70),
     ("ridged_fine", (.74, .72, .70)), ("oval", 17, 11), dict(dry_oak=5, pine=14, scrub=1), (.6, 1.4, .5, .8))
tree("pin_oak", "Pin oak", "Quercus palustris", leaf("oak_pointed", .12, (84, 124, 46), lobes=3, depth=.76),
     ("ridged_fine", (.80, .78, .76)), ("pyramid", 22, 13), dict(swamp=3, floodplain=1.5, yard=5), (1.2, .2, 0, 0))
tree("shingle_oak", "Shingle oak", "Quercus imbricaria", leaf("simple", .14, (76, 112, 42), wide=.30, teeth=0),
     ("ridged_fine", (.84, .80, .77)), ("round", 17, 14), dict(dry_oak=.5, floodplain=.4, yard=.4), (1, 0, 0, 0))
tree("shumard_oak", "Shumard oak", "Quercus shumardii", leaf("oak_pointed", .16, (72, 112, 44), lobes=4, depth=.68),
     ("ski_tracks", (.90, .88, .86)), ("oval", 24, 16), dict(floodplain=.8, swamp=.5), (1, 0, 0, 0))
tree("english_oak", "Columnar English oak", "Quercus robur 'Fastigiata'", leaf("oak_round", .11, (68, 102, 44), lobes=4, depth=.32),
     ("deep", (.84, .82, .80)), ("column", 15, 4.5), dict(yard=1.2), (1.2, .4, 0, 0))

# ---------------------------------------------------------------- hickories, walnuts
tree("shagbark_hickory", "Shagbark hickory", "Carya ovata", leaf("pinnate", .34, (96, 134, 50), leaflets=5, wide=.40, teeth=1, grow=1.6),
     ("shagbark", (1, 1, 1)), ("oval", 25, 13), dict(dry_oak=6, mesic=4, floodplain=2), (1.2, .05, 0, 0))
tree("shellbark_hickory", "Shellbark hickory", "Carya laciniosa", leaf("pinnate", .42, (88, 124, 48), leaflets=7, wide=.36, teeth=1, grow=1.4),
     ("shagbark", (.92, .90, .88)), ("oval", 25, 13), dict(floodplain=1.2, swamp=.5), (1, 0, 0, 0))
tree("pignut_hickory", "Pignut hickory", "Carya glabra", leaf("pinnate", .24, (98, 134, 50), leaflets=5, wide=.36, teeth=1),
     ("diamond", (.96, .95, .94)), ("oval", 24, 11), dict(dry_oak=9, mesic=1.5), (1.2, .05, 0, 0))
tree("bitternut_hickory", "Bitternut hickory", "Carya cordiformis", leaf("pinnate", .24, (110, 142, 56), leaflets=9, wide=.28, teeth=1),
     ("diamond", (1.04, 1.02, 1.0)), ("vase", 25, 13), dict(mesic=4, floodplain=4), (1.2, .1, 0, 0))
tree("mockernut_hickory", "Mockernut hickory", "Carya tomentosa", leaf("pinnate", .32, (90, 124, 48), leaflets=7, wide=.38, teeth=1),
     ("diamond", (.84, .83, .84)), ("oval", 21, 11), dict(dry_oak=1), (1, 0, 0, 0))
tree("black_walnut", "Black walnut", "Juglans nigra", leaf("pinnate", .46, (116, 148, 60), leaflets=17, wide=.30, teeth=1, nuts=(128, 158, 70)),
     ("deep", (.62, .58, .55)), ("round", 24, 18), dict(floodplain=5, mesic=1.5, yard=3), (1.2, .1, 0, 0))
tree("butternut", "Butternut", "Juglans cinerea", leaf("pinnate", .42, (120, 148, 70), leaflets=13, wide=.36, teeth=1),
     ("diamond", (1.10, 1.08, 1.05)), ("spreading", 17, 14), dict(mesic=.8, floodplain=1), (1, .4, 0, .2))

# ---------------------------------------------------------------- ashes, elms and others of rich woods
tree("white_ash", "White ash", "Fraxinus americana", leaf("pinnate", .27, (90, 128, 54), leaflets=7, wide=.44, teeth=0, pair=True, under=(176, 190, 162)),
     ("diamond", (.94, .93, .90)), ("oval", 25, 14), dict(mesic=6, dry_oak=1.5, aspen=1, yard=1), (1.1, .9, .4, .7))
tree("green_ash", "Green ash", "Fraxinus pennsylvanica", leaf("pinnate", .24, (100, 138, 54), leaflets=7, wide=.36, teeth=1, pair=True, keys=(166, 172, 96)),
     ("diamond", (.86, .84, .80)), ("oval", 19, 12), dict(swamp=9, floodplain=9, aspen=1.5, yard=4), (1.2, .7, .5, .5))
tree("black_ash", "Black ash", "Fraxinus nigra", leaf("pinnate", .30, (82, 118, 48), leaflets=11, wide=.28, teeth=1, pair=True),
     ("corky", (1.04, 1.03, 1.0)), ("oval", 18, 8), dict(swamp=9, cedar_swamp=5, floodplain=1.5), (.7, 1.1, 1.2, 1.3))
tree("blue_ash", "Blue ash", "Fraxinus quadrangulata", leaf("pinnate", .27, (106, 140, 58), leaflets=9, wide=.32, teeth=1, pair=True),
     ("shaggy", (1.02, 1.0, .95)), ("oval", 19, 11), dict(floodplain=.5, mesic=.2), (1, 0, 0, 0))
tree("pumpkin_ash", "Pumpkin ash", "Fraxinus profunda", leaf("pinnate", .34, (84, 118, 48), leaflets=7, wide=.44, teeth=0, pair=True),
     ("diamond", (.80, .78, .76)), ("oval", 23, 12), dict(swamp=.5, floodplain=.3), (1, 0, 0, 0))
tree("american_elm", "American elm", "Ulmus americana", leaf("simple", .12, (82, 116, 48), wide=.54, teeth=2, uneven=True, grow=1.2),
     ("furrowed", (.86, .84, .82)), ("vase", 24, 20), dict(floodplain=9, swamp=8, mesic=2, yard=3), (1.1, .8, .6, .6))
tree("slippery_elm", "Slippery elm", "Ulmus rubra", leaf("simple", .15, (76, 106, 42), wide=.52, teeth=2, uneven=True),
     ("furrowed", (.84, .74, .68)), ("vase", 18, 14), dict(mesic=1.5, floodplain=2.5), (1.1, .5, .1, .1))
tree("rock_elm", "Rock elm", "Ulmus thomasii", leaf("simple", .11, (78, 112, 44), wide=.50, teeth=2, uneven=True),
     ("corky", (.82, .80, .78)), ("oval", 21, 9), dict(mesic=.8, swamp=.6), (1, .5, .2, .2))
tree("siberian_elm", "Siberian elm", "Ulmus pumila", leaf("simple", .06, (92, 126, 56), wide=.42, teeth=1),
     ("furrowed", (.94, .90, .85)), ("round", 16, 13), dict(yard=5, scrub=1), (1.2, .8, .3, .3))
tree("hackberry", "Hackberry", "Celtis occidentalis", leaf("simple", .10, (100, 134, 58), wide=.48, teeth=1, uneven=True, tip=1.5),
     ("warty", (1, 1, 1)), ("round", 19, 14), dict(floodplain=4, yard=2), (1.2, .05, 0, 0))
tree("dwarf_hackberry", "Dwarf hackberry", "Celtis tenuifolia", leaf("simple", .06, (104, 134, 62), wide=.50, teeth=1),
     ("warty", (.92, .92, .92)), ("spreading", 6, 5), dict(scrub=.3), (1, 0, 0, 0))
tree("beech", "American beech", "Fagus grandifolia", leaf("simple", .11, (86, 126, 48), wide=.46, teeth=1, ribs=11, tier=.7),
     ("beech", (1, 1, 1)), ("oval", 25, 16), dict(mesic=20, hemlock=3, dry_oak=1), (1, 1.4, 1.2, .05))
tree("basswood", "American basswood", "Tilia americana", leaf("heart", .15, (98, 138, 58), teeth=1, uneven=True, bracts=(196, 206, 130)),
     ("furrowed", (.94, .94, .95)), ("oval", 25, 14), dict(mesic=8, floodplain=2, yard=1), (1, 1.1, .8, 1.2), stems=2)
tree("littleleaf_linden", "Littleleaf linden", "Tilia cordata", leaf("heart", .07, (74, 110, 44), teeth=1, bracts=(204, 208, 130)),
     ("ridged_fine", (.90, .87, .84)), ("pyramid", 16, 10), dict(yard=5), (1.2, .8, .3, .3))
tree("tulip_tree", "Tulip tree", "Liriodendron tulipifera", leaf("tulip", .14, (110, 152, 62)),
     ("furrowed", (.98, .97, .94)), ("pyramid", 32, 14), dict(mesic=4, yard=1), (1.1, 0, 0, 0))
tree("black_cherry", "Black cherry", "Prunus serotina", leaf("simple", .11, (70, 112, 40), wide=.34, teeth=1, shine=1.2, berries=(52, 22, 32)),
     ("cherry_plates", (1, 1, 1)), ("oval", 24, 12), dict(mesic=6, dry_oak=8, aspen=6, hemlock=1, scrub=2, yard=1), (1.1, 1, .7, .8))
tree("pin_cherry", "Pin cherry", "Prunus pensylvanica", leaf("simple", .10, (106, 148, 56), wide=.28, teeth=1, berries=(206, 44, 36)),
     ("cherry_young", (1.05, .88, .80)), ("oval", 9, 5), dict(aspen=4, boreal=1.5, scrub=1.5, pine=1), (.3, 1, 1.4, 1.4))
tree("choke_cherry", "Choke cherry", "Prunus virginiana", leaf("simple", .09, (84, 122, 46), wide=.52, teeth=1, berries=(110, 28, 40)),
     ("smooth", (.62, .58, .55)), ("shrub", 5, 4), dict(under=4, scrub=6, aspen=1), stems=4)
tree("cucumber_tree", "Cucumber magnolia", "Magnolia acuminata", leaf("simple", .20, (88, 126, 48), wide=.46, teeth=0),
     ("ridged_fine", (.86, .80, .72)), ("pyramid", 20, 11), dict(yard=.4, mesic=.05), (1, 0, 0, 0))
tree("sassafras", "Sassafras", "Sassafras albidum", leaf("mitten", .13, (114, 150, 60)),
     ("deep", (.84, .68, .56)), ("tiered", 15, 9), dict(dry_oak=8, mesic=1, scrub=3), (1.2, .3, 0, 0))
tree("black_gum", "Black gum (tupelo)", "Nyssa sylvatica", leaf("simple", .11, (72, 114, 42), wide=.46, teeth=0, shine=1.25),
     ("diamond", (.72, .69, .67)), ("tiered", 19, 10), dict(swamp=3.5, dry_oak=1, yard=.6), (1.1, .1, 0, 0))
tree("sycamore", "Sycamore", "Platanus occidentalis", leaf("maple", .19, (110, 146, 62), depth=.28, teeth=2, wide=1.15),
     ("sycamore", (1, 1, 1)), ("round", 30, 21), dict(floodplain=8, yard=.5), (1.1, 0, 0, 0))
tree("london_plane", "London plane", "Platanus x acerifolia", leaf("maple", .18, (98, 134, 56), depth=.42, teeth=1, wide=1.1),
     ("sycamore", (.84, .86, .72)), ("round", 23, 17), dict(yard=4), (1.2, .2, 0, 0))
tree("kentucky_coffeetree", "Kentucky coffeetree", "Gymnocladus dioicus", leaf("bipinnate", .60, (96, 136, 62), leaflets=11, wide=.45),
     ("scaly", (.86, .82, .76)), ("oval", 20, 13), dict(floodplain=1.2, yard=.8), (1, 0, 0, 0))
tree("honeylocust", "Honeylocust", "Gleditsia triacanthos", leaf("pinnate", .20, (134, 164, 66), leaflets=23, wide=.34, teeth=0, airy=1.2),
     ("plates_dark", (.92, .86, .80)), ("flat", 19, 16), dict(floodplain=1.2, yard=10), (1.2, .6, .1, .1))
tree("black_locust", "Black locust", "Robinia pseudoacacia", leaf("pinnate", .24, (102, 142, 74), leaflets=15, wide=.52, teeth=0),
     ("deep", (.90, .82, .72)), ("irregular", 20, 11), dict(aspen=2, dry_oak=1, scrub=2, yard=2), (1.1, 1, .3, .3))
tree("redbud", "Redbud", "Cercis canadensis", leaf("heart", .10, (92, 132, 62), teeth=0, round=1),
     ("scaly", (.60, .54, .50)), ("spreading", 7.5, 8), dict(floodplain=1, under=.8, yard=3), (1.1, .1, 0, 0), stems=2)
tree("flowering_dogwood", "Flowering dogwood", "Cornus florida", leaf("simple", .11, (92, 130, 50), wide=.56, teeth=0, ribs=6, pair=True, tier=.8, berries=(204, 40, 36)),
     ("blocky", (1, 1, 1)), ("tiered", 7.5, 8), dict(under=5, yard=2.5), (1.2, .2, 0, 0))
tree("alternate_dogwood", "Pagoda dogwood", "Cornus alternifolia", leaf("simple", .10, (88, 126, 50), wide=.54, teeth=0, ribs=5, tier=1, berries=(52, 56, 88)),
     ("smooth", (.72, .72, .60)), ("tiered", 6, 6), dict(under=4), (1, 1, 1, 1), stems=2)
tree("pawpaw", "Pawpaw", "Asimina triloba", leaf("simple", .26, (110, 148, 58), wide=.42, teeth=0, tip=1.3, droop=.6),
     ("smooth", (.84, .82, .78)), ("pyramid", 7.5, 4.5), dict(under=2.5), (1, 0, 0, 0), stems=2)
tree("red_mulberry", "Red mulberry", "Morus rubra", leaf("heart", .14, (86, 122, 46), teeth=1, long=1.2, berries=(96, 24, 44)),
     ("scaly", (.94, .82, .72)), ("round", 13, 11), dict(floodplain=.6), (1, 0, 0, 0))
tree("white_mulberry", "White mulberry", "Morus alba", leaf("mitten", .11, (98, 140, 50), shine=1.2, berries=(110, 40, 62)),
     ("furrowed", (1.05, .90, .72)), ("round", 11, 11), dict(yard=3, scrub=1.5), (1.2, .2, 0, 0))
tree("ironwood", "Ironwood (hop-hornbeam)", "Ostrya virginiana", leaf("simple", .09, (96, 132, 54), wide=.48, teeth=2, tier=.5, keys=(196, 206, 150)),
     ("shreddy", (1, 1, 1)), ("oval", 11, 7), dict(under=14, mesic=2), (1, 1.1, 1, 1))
tree("musclewood", "Musclewood (blue-beech)", "Carpinus caroliniana", leaf("simple", .08, (90, 128, 50), wide=.44, teeth=2, ribs=10, tier=.6),
     ("beech", (.80, .82, .82)), ("spreading", 8, 7), dict(under=7, floodplain=3), (1.2, .8, .3, .1), stems=2)
tree("ohio_buckeye", "Ohio buckeye", "Aesculus glabra", leaf("palmate", .21, (102, 140, 54), leaflets=5, wide=.36, pair=True),
     ("scaly", (.98, .95, .90)), ("round", 13, 10), dict(floodplain=1.2, yard=.6), (1, 0, 0, 0))
tree("horse_chestnut", "Horse-chestnut", "Aesculus hippocastanum", leaf("palmate", .28, (78, 114, 44), leaflets=7, wide=.42, pair=True, nuts=(132, 154, 70)),
     ("scaly", (.80, .74, .70)), ("round", 18, 14), dict(yard=2), (1.2, .8, .2, .2))
tree("american_chestnut", "American chestnut", "Castanea dentata", leaf("simple", .19, (104, 140, 52), wide=.30, teeth=3, ribs=14),
     ("furrowed", (.86, .78, .72)), ("round", 18, 15), dict(dry_oak=.3, mesic=.15), (1, .7, 0, 0))

# ---------------------------------------------------------------- birches, aspens, willows
tree("paper_birch", "Paper birch", "Betula papyrifera", leaf("simple", .08, (106, 146, 56), wide=.62, teeth=2, airy=1.1),
     ("birch_white", (1, 1, 1)), ("oval", 19, 9), dict(aspen=9, boreal=18, mesic=2, pine=2, cedar_swamp=3, yard=2), (.15, 1, 1.4, 1.5), stems=2)
tree("yellow_birch", "Yellow birch", "Betula alleghaniensis", leaf("simple", .10, (92, 134, 50), wide=.52, teeth=2, tier=.4),
     ("birch_yellow", (1, 1, 1)), ("oval", 22, 13), dict(mesic=6, hemlock=14, swamp=6, cedar_swamp=4), (.4, 1, 1.3, 1.5))
tree("river_birch", "River birch", "Betula nigra", leaf("simple", .07, (104, 144, 58), wide=.64, teeth=2),
     ("birch_river", (1, 1, 1)), ("oval", 15, 10), dict(yard=3.5), (1.2, .7, .1, .1), stems=3)
tree("sweet_birch", "Sweet birch", "Betula lenta", leaf("simple", .10, (88, 128, 48), wide=.50, teeth=2),
     ("cherry_young", (.66, .60, .58)), ("round", 17, 12), dict(mesic=.1), (1, 0, 0, 0))
tree("european_birch", "European white birch", "Betula pendula", leaf("simple", .06, (114, 150, 62), wide=.72, teeth=2, weep=.6),
     ("birch_white", (.98, .98, .98)), ("weeping", 13, 8), dict(yard=3), (1, 1.1, .8, .8))
tree("gray_birch", "Gray birch", "Betula populifolia", leaf("simple", .07, (110, 148, 56), wide=.66, teeth=2, tip=1.6),
     ("birch_white", (.86, .86, .85)), ("oval", 9, 4.5), dict(scrub=.4, yard=.4), (.6, 1, .6, .4), stems=4)
tree("quaking_aspen", "Quaking aspen", "Populus tremuloides", leaf("simple", .06, (116, 154, 70), wide=.96, teeth=1, round=1, under=(182, 198, 160), airy=1.2),
     ("aspen", (1, 1, 1)), ("aspen", 20, 7), dict(aspen=34, boreal=9, dry_oak=2, pine=3, swamp=2, scrub=3), (.6, 1.1, 1.4, 1.4))
tree("bigtooth_aspen", "Bigtooth aspen", "Populus grandidentata", leaf("simple", .09, (104, 138, 70), wide=.86, teeth=4, round=1, under=(196, 204, 180), airy=1.1),
     ("aspen", (.96, .92, .74)), ("aspen", 22, 8), dict(aspen=24, dry_oak=3, pine=4, mesic=2), (.9, 1.3, .9, .9))
tree("balsam_poplar", "Balsam poplar", "Populus balsamifera", leaf("simple", .11, (92, 128, 56), wide=.56, teeth=0, under=(196, 186, 140)),
     ("furrowed", (.82, .82, .80)), ("oval", 23, 9), dict(boreal=5, swamp=5, aspen=2, cedar_swamp=2), (.1, 1, 1.4, 1.2))
tree("cottonwood", "Eastern cottonwood", "Populus deltoides", leaf("delta", .10, (112, 150, 62), teeth=2, shine=1.2),
     ("deep", (1.06, 1.03, .97)), ("vase", 30, 21), dict(floodplain=12, swamp=3, aspen=1, yard=1.5, scrub=1), (1.2, .4, 0, 0))
tree("white_poplar", "White poplar", "Populus alba", leaf("maple", .08, (92, 122, 74), depth=.30, teeth=0, under=(226, 230, 222)),
     ("aspen", (1.06, 1.08, 1.02)), ("round", 18, 13), dict(yard=1.2, scrub=.5), (1, 1, .5, .4))
tree("lombardy_poplar", "Lombardy poplar", "Populus nigra 'Italica'", leaf("delta", .07, (96, 134, 54), teeth=1),
     ("furrowed", (.86, .84, .80)), ("column", 22, 4), dict(yard=1.2), (1, 1, .6, .5))
tree("black_willow", "Black willow", "Salix nigra", leaf("simple", .12, (112, 146, 66), wide=.13, teeth=1, narrow=True),
     ("deep", (.74, .68, .64)), ("irregular", 16, 13), dict(floodplain=8, swamp=5, wet_scrub=3), (1.2, .5, .3, .2), stems=2)
tree("peachleaf_willow", "Peachleaf willow", "Salix amygdaloides", leaf("simple", .11, (124, 154, 76), wide=.24, teeth=1, narrow=True, under=(190, 204, 180)),
     ("furrowed", (.90, .84, .76)), ("irregular", 13, 10), dict(floodplain=2, wet_scrub=2, swamp=1), (1.1, .6, .4, .3), stems=2)
tree("crack_willow", "Crack willow", "Salix x fragilis", leaf("simple", .13, (108, 144, 66), wide=.17, teeth=1, narrow=True),
     ("deep", (.90, .87, .82)), ("spreading", 19, 17), dict(floodplain=3, yard=.6, swamp=1), (1.1, .8, .4, .4))
tree("weeping_willow", "Weeping willow", "Salix x sepulcralis", leaf("strands", .11, (146, 172, 78), wide=.13),
     ("furrowed", (1.0, .95, .84)), ("weeping", 15, 15), dict(yard=3.5, floodplain=.5), (1.2, .8, .2, .2))
tree("bebb_willow", "Bebb's willow", "Salix bebbiana", leaf("simple", .06, (112, 136, 78), wide=.36, teeth=0, under=(190, 198, 178)),
     ("smooth", (.68, .62, .52)), ("shrub", 5, 4.5), dict(wet_scrub=10, scrub=1.5), (.8, 1.1, 1.2, 1.2), stems=5)
tree("pussy_willow", "Pussy willow", "Salix discolor", leaf("simple", .08, (96, 130, 62), wide=.32, teeth=1, under=(196, 206, 188)),
     ("smooth", (.70, .60, .48)), ("shrub", 4.5, 4), dict(wet_scrub=9, yard=.3), stems=5)
tree("sandbar_willow", "Sandbar willow", "Salix interior", leaf("simple", .11, (136, 160, 92), wide=.09, teeth=0, narrow=True),
     ("smooth", (.78, .66, .50)), ("shrub", 4, 3), dict(wet_scrub=6, floodplain=2), (1.1, .8, .6, .5), True, stems=6)
tree("tag_alder", "Tag alder", "Alnus incana", leaf("simple", .09, (78, 110, 48), wide=.64, teeth=2, ribs=9, cones=(74, 58, 42)),
     ("cherry_young", (.74, .68, .62)), ("shrub", 5, 4), dict(wet_scrub=22, cedar_swamp=2, swamp=2), (.3, 1.2, 1.5, 1.6), stems=6)
tree("black_alder", "European black alder", "Alnus glutinosa", leaf("simple", .08, (66, 98, 40), wide=.88, teeth=2, round=1, cones=(70, 54, 40)),
     ("ridged_fine", (.70, .66, .60)), ("oval", 14, 7), dict(floodplain=1.5, wet_scrub=2, yard=.4), (1, .3, 0, 0), stems=2)

# ---------------------------------------------------------------- small trees with flowers and fruit
tree("serviceberry", "Serviceberry (juneberry)", "Amelanchier laevis", leaf("simple", .06, (98, 134, 64), wide=.56, teeth=1, berries=(122, 42, 74)),
     ("beech", (.90, .88, .86)), ("vase", 8, 5.5), dict(under=7, scrub=4, pine=1, yard=2.5), (.8, 1.1, 1.2, 1.2), stems=4)
tree("mountain_ash", "American mountain-ash", "Sorbus americana", leaf("pinnate", .22, (92, 130, 52), leaflets=15, wide=.24, teeth=2, berries=(222, 84, 30)),
     ("cherry_young", (.92, .88, .82)), ("round", 9, 6), dict(boreal=4, under=2, yard=1.5), (0, .8, 1.5, 1.4), stems=2)
tree("rowan", "European mountain-ash (rowan)", "Sorbus aucuparia", leaf("pinnate", .19, (84, 118, 56), leaflets=13, wide=.32, teeth=2, berries=(232, 104, 34)),
     ("cherry_young", (1.0, .96, .90)), ("oval", 9, 6), dict(yard=2), (.6, 1, 1.2, 1.2))
tree("cockspur_hawthorn", "Cockspur hawthorn", "Crataegus crus-galli", leaf("simple", .05, (66, 102, 38), wide=.50, teeth=1, shine=1.25, flip=True, berries=(168, 48, 38)),
     ("scaly", (.84, .80, .76)), ("flat", 6.5, 7), dict(scrub=5, yard=1), (1.2, .5, .1, .1))
tree("downy_hawthorn", "Downy hawthorn", "Crataegus mollis", leaf("simple", .09, (100, 132, 62), wide=.86, teeth=4, berries=(200, 44, 40)),
     ("shreddy", (1.05, 1.03, 1.0)), ("round", 8, 8), dict(scrub=5, floodplain=1), (1.2, .6, .4, .3))
tree("apple", "Apple", "Malus domestica", leaf("simple", .08, (88, 122, 54), wide=.60, teeth=1, fruit=(196, 44, 38), under=(170, 184, 156)),
     ("scaly", (.96, .90, .86)), ("round", 5.5, 5.5), dict(orchard=60, yard=2, scrub=1.5), (1, 1, .8, .8))
tree("wild_crabapple", "Wild crabapple", "Malus coronaria", leaf("simple", .08, (98, 130, 56), wide=.66, teeth=4, fruit=(160, 176, 70)),
     ("scaly", (.82, .74, .70)), ("spreading", 6.5, 6.5), dict(scrub=2, under=.5), (1, .1, 0, 0))
tree("crabapple", "Flowering crabapple", "Malus 'Prairifire'", leaf("simple", .06, (92, 104, 58), wide=.52, teeth=1, berries=(176, 30, 44)),
     ("cherry_young", (.86, .76, .72)), ("round", 5.5, 5.5), dict(yard=8), (1.1, 1, .8, .7))
tree("callery_pear", "Callery pear", "Pyrus calleryana", leaf("simple", .07, (72, 112, 42), wide=.80, teeth=1, round=1, shine=1.3),
     ("ridged_fine", (.88, .84, .80)), ("egg", 12, 8), dict(yard=6, scrub=1.2), (1.3, .5, 0, 0))
tree("pear", "Pear", "Pyrus communis", leaf("simple", .07, (80, 118, 46), wide=.62, teeth=0, shine=1.2, fruit=(196, 190, 78)),
     ("blocky", (.98, .95, .92)), ("pyramid", 7, 4.5), dict(orchard=5, yard=.8), (1, 1, .3, .3))
tree("sweet_cherry", "Sweet cherry", "Prunus avium", leaf("simple", .12, (80, 118, 44), wide=.48, teeth=2, droop=.6, fruit=(150, 22, 34)),
     ("cherry_young", (.98, .82, .76)), ("pyramid", 7.5, 5.5), dict(orchard=9, yard=.8, mesic=.3), (.8, 1.4, .1, .1))
tree("tart_cherry", "Tart cherry", "Prunus cerasus", leaf("simple", .08, (74, 116, 42), wide=.54, teeth=1, shine=1.2, fruit=(214, 30, 34)),
     ("cherry_young", (.90, .76, .70)), ("round", 4.8, 5), dict(orchard=14, yard=.6), (.6, 3, .1, .1))
tree("peach", "Peach", "Prunus persica", leaf("simple", .13, (104, 144, 54), wide=.22, teeth=1, narrow=True, droop=.5, fruit=(226, 146, 74)),
     ("scaly", (.80, .66, .60)), ("spreading", 4.5, 5), dict(orchard=6, yard=.3), (1.5, .5, 0, 0))
tree("wild_plum", "Wild plum", "Prunus americana", leaf("simple", .08, (92, 126, 50), wide=.50, teeth=2, berries=(196, 76, 60)),
     ("shreddy", (.78, .70, .66)), ("shrub", 6, 6), dict(scrub=4, orchard=.8), (1.1, .5, .3, .3), stems=3)
tree("purpleleaf_plum", "Purpleleaf plum", "Prunus cerasifera", leaf("simple", .06, (88, 40, 54), wide=.54, teeth=1),
     ("smooth", (.50, .42, .42)), ("round", 6, 5.5), dict(yard=2), (1.2, .6, .1, .1))
tree("saucer_magnolia", "Saucer magnolia", "Magnolia x soulangeana", leaf("simple", .15, (98, 136, 56), wide=.54, teeth=0, flip=True),
     ("beech", (1.0, .98, .96)), ("spreading", 6.5, 7), dict(yard=1.2), (1.2, .4, 0, 0), stems=3)
tree("catalpa", "Northern catalpa", "Catalpa speciosa", leaf("heart", .27, (124, 162, 72), teeth=0, long=1.25, pair=True, pods=(110, 140, 62)),
     ("furrowed", (.98, .92, .86)), ("irregular", 18, 11), dict(yard=3, floodplain=.6), (1.2, .5, 0, 0))
tree("ginkgo", "Ginkgo", "Ginkgo biloba", leaf("fan", .07, (124, 158, 70)),
     ("furrowed", (1.02, .97, .88)), ("pyramid", 17, 9), dict(yard=2), (1.2, .4, 0, 0))
tree("tree_of_heaven", "Tree-of-heaven", "Ailanthus altissima", leaf("pinnate", .60, (112, 146, 62), leaflets=21, wide=.28, teeth=0, keys=(206, 160, 100)),
     ("beech", (.86, .82, .76)), ("umbrella", 17, 12), dict(yard=4, scrub=1), (1.3, .1, 0, 0))
tree("sweetgum", "Sweetgum", "Liquidambar styraciflua", leaf("star", .12, (92, 136, 54)),
     ("deep", (.92, .88, .82)), ("pyramid", 18, 10), dict(yard=1.6), (1.2, 0, 0, 0))
tree("russian_olive", "Russian olive", "Elaeagnus angustifolia", leaf("simple", .06, (152, 166, 142), wide=.22, teeth=0, narrow=True, under=(206, 212, 202)),
     ("shreddy", (.72, .62, .54)), ("irregular", 7, 7), dict(scrub=1.5, yard=1), (1, .8, .3, .3))

# ---------------------------------------------------------------- conifers
tree("white_pine", "Eastern white pine", "Pinus strobus", leaf("pine", .10, (92, 126, 88), bundle=5, soft=1, cones=(128, 98, 66)),
     ("plates_dark", (.86, .84, .84)), ("white_pine", 33, 13), dict(pine=18, hemlock=20, mesic=3, dry_oak=3, boreal=5, cedar_swamp=3, aspen=3, yard=4), (.6, 1.2, 1.2, 1.2))
tree("red_pine", "Red pine", "Pinus resinosa", leaf("pine", .14, (74, 106, 54), bundle=2, tuft=1),
     ("pine_red", (1, 1, 1)), ("red_pine", 26, 8), dict(pine=30, dry_oak=1.5, hemlock=1, yard=1.5), (.5, 1.4, 1.3, 1.1))
tree("jack_pine", "Jack pine", "Pinus banksiana", leaf("pine", .045, (110, 126, 58), bundle=2, twist=1, cones=(120, 104, 82)),
     ("pine_dark", (.96, .92, .90)), ("jack_pine", 16, 6), dict(pine=30, bog=1, scrub=.5), (.05, 1.4, 1.5, 1.2))
tree("scots_pine", "Scotch pine", "Pinus sylvestris", leaf("pine", .06, (104, 128, 104), bundle=2, twist=1),
     ("pine_orange", (.84, .87, .95)), ("irregular_pine", 16, 9), dict(pine=5, yard=3.5, scrub=1), (1.3, 1.2, .5, .4))
tree("austrian_pine", "Austrian pine", "Pinus nigra", leaf("pine", .13, (54, 84, 48), bundle=2, tuft=1),
     ("plates_pale", (.72, .69, .68)), ("red_pine", 15, 9), dict(yard=3.5, pine=.5), (1.2, .8, .3, .2))
tree("ponderosa_pine", "Ponderosa pine", "Pinus ponderosa", leaf("pine", .19, (96, 118, 58), bundle=3, tuft=1),
     ("pine_red", (1.05, .90, .78)), ("red_pine", 21, 7), dict(yard=.4), (.8, 1, .5, .4))
tree("white_spruce", "White spruce", "Picea glauca", leaf("spruce", .017, (92, 120, 94), cones=(150, 112, 74)),
     ("spruce", (1, 1, 1)), ("spruce", 23, 6.5), dict(boreal=20, cedar_swamp=3, pine=2, aspen=2, yard=5), (.1, 1, 1.5, 1.4))
tree("black_spruce", "Black spruce", "Picea mariana", leaf("spruce", .011, (68, 92, 76)),
     ("spruce", (.84, .78, .76)), ("black_spruce", 14, 2.8), dict(bog=55, cedar_swamp=8, boreal=4), (.1, 1, 1.4, 1.4))
tree("norway_spruce", "Norway spruce", "Picea abies", leaf("spruce", .020, (52, 86, 42), hang=1, cones=(156, 104, 62)),
     ("spruce", (1.0, .84, .74)), ("norway_spruce", 25, 9), dict(yard=8, pine=1), (1.2, 1, .5, .5))
tree("blue_spruce", "Colorado blue spruce", "Picea pungens", leaf("spruce", .024, (128, 154, 160)),
     ("spruce", (.90, .88, .88)), ("spruce", 16, 6.5), dict(yard=9), (1.1, 1.1, .7, .6))
tree("engelmann_spruce", "Engelmann spruce", "Picea engelmannii", leaf("spruce", .022, (104, 132, 116)),
     ("spruce", (1.0, .86, .78)), ("black_spruce", 18, 4.5), dict(yard=.4), (.6, 1, .8, .8))
tree("balsam_fir", "Balsam fir", "Abies balsamea", leaf("fir", .022, (58, 92, 52), under=(166, 186, 170), cones=(92, 84, 98)),
     ("fir", (1, 1, 1)), ("fir", 18, 5.5), dict(boreal=30, cedar_swamp=14, hemlock=4, aspen=5, under=2), (.05, 1, 1.5, 1.6))
tree("fraser_fir", "Fraser fir", "Abies fraseri", leaf("fir", .020, (62, 98, 70), under=(186, 204, 192)),
     ("fir", (.92, .92, .94)), ("fir", 8, 4), dict(yard=1.5), (1, 1.2, .6, .5))
tree("white_fir", "White fir", "Abies concolor", leaf("fir", .050, (134, 158, 144)),
     ("fir", (1.0, .99, .97)), ("spruce", 15, 6), dict(yard=2), (1.1, 1, .4, .3))
tree("hemlock", "Eastern hemlock", "Tsuga canadensis", leaf("hemlock", .013, (62, 94, 48), under=(160, 182, 158)),
     ("plates_dark", (1.0, .82, .72)), ("hemlock", 27, 10), dict(hemlock=38, mesic=5, cedar_swamp=4, yard=1), (.15, 1.1, 1.3, 1.4))
tree("douglas_fir", "Douglas-fir", "Pseudotsuga menziesii", leaf("fir", .028, (78, 112, 72), cones=(160, 116, 78)),
     ("fir", (.76, .70, .66)), ("spruce", 17, 6.5), dict(yard=2, pine=.3), (1.1, 1, .4, .3))
tree("white_cedar", "Northern white-cedar", "Thuja occidentalis", leaf("cedar", .25, (92, 122, 52)),
     ("cedar", (1, 1, 1)), ("cedar", 15, 5), dict(cedar_swamp=48, boreal=7, hemlock=3, swamp=2, yard=2), (.1, 1.2, 1.5, 1.2))
tree("arborvitae", "Arborvitae", "Thuja occidentalis 'Smaragd'", leaf("cedar", .20, (74, 116, 50)),
     ("cedar", (.94, .90, .86)), ("pencil", 5, 1.3), dict(yard=9), (1.2, 1, .8, .7))
tree("red_cedar", "Eastern redcedar", "Juniperus virginiana", leaf("juniper", .20, (76, 100, 60), berries=(116, 134, 170)),
     ("cedar", (1.04, .84, .74)), ("pencil", 10, 3.6), dict(scrub=8, dry_oak=1.5, yard=1.2), (1.3, .3, 0, 0))
tree("common_juniper", "Common juniper", "Juniperus communis", leaf("juniper", .16, (104, 126, 96)),
     ("cedar", (.84, .72, .64)), ("mat", 1.4, 3.2), dict(scrub=9, pine=.4), (.6, 1.3, 1.2, 1), True, stems=5)
tree("tamarack", "Tamarack", "Larix laricina", leaf("larch", .022, (132, 166, 92), airy=1.1),
     ("spruce", (1.02, .82, .72)), ("larch", 18, 5.5), dict(bog=26, cedar_swamp=6, swamp=3, wet_scrub=1), (.7, 1, 1.3, 1.3))
tree("european_larch", "European larch", "Larix decidua", leaf("larch", .030, (124, 162, 84), airy=1.0, cones=(136, 96, 64)),
     ("pine_red", (.90, .80, .76)), ("larch", 22, 8), dict(yard=1, pine=.4), (1, 1, .5, .4))
tree("bald_cypress", "Bald cypress", "Taxodium distichum", leaf("hemlock", .016, (122, 156, 72), feather=1),
     ("cedar", (1.02, .82, .70)), ("pyramid_conifer", 19, 7), dict(yard=1), (1.2, 0, 0, 0))
tree("dawn_redwood", "Dawn redwood", "Metasequoia glyptostroboides", leaf("hemlock", .022, (118, 156, 74), feather=1),
     ("cedar", (1.10, .80, .64)), ("pyramid_conifer", 22, 7.5), dict(yard=.8), (1.2, .2, 0, 0))
tree("canada_yew", "Canada yew", "Taxus canadensis", leaf("hemlock", .022, (54, 88, 40), berries=(210, 44, 40)),
     ("shreddy", (.90, .60, .50)), ("mat", 1.4, 2.6), dict(under=2.5, hemlock=1), (.2, 1, 1.3, 1.1), True, stems=5)

# ---------------------------------------------------------------- shrubs
tree("staghorn_sumac", "Staghorn sumac", "Rhus typhina", leaf("pinnate", .46, (98, 136, 54), leaflets=19, wide=.24, teeth=2, plume=(150, 34, 40)),
     ("smooth", (.66, .58, .50)), ("shrub", 4.6, 4.6), dict(scrub=14, yard=.6), (1.1, 1.1, .7, .7), True, stems=5)
tree("red_osier", "Red-osier dogwood", "Cornus sericea", leaf("simple", .09, (100, 136, 60), wide=.52, teeth=0, ribs=6, pair=True, berries=(226, 228, 222)),
     ("twigs_red", (1, 1, 1)), ("shrub", 2.6, 3), dict(wet_scrub=16, yard=.8), (1, 1, 1, 1), True, stems=7)
tree("gray_dogwood", "Gray dogwood", "Cornus racemosa", leaf("simple", .08, (102, 130, 70), wide=.42, teeth=0, ribs=4, pair=True, berries=(228, 228, 220)),
     ("smooth", (.82, .80, .76)), ("shrub", 3, 3), dict(scrub=9, wet_scrub=4), (1.2, .2, 0, 0), True, stems=6)
tree("witch_hazel", "Witch-hazel", "Hamamelis virginiana", leaf("simple", .11, (96, 130, 54), wide=.72, teeth=4, uneven=True, tier=.4),
     ("smooth", (.86, .80, .72)), ("shrub", 5, 5), dict(under=9, scrub=1), (1.1, 1.1, .3, .1), True, stems=4)
tree("spicebush", "Spicebush", "Lindera benzoin", leaf("simple", .10, (110, 150, 60), wide=.44, teeth=0, flip=True),
     ("smooth", (.66, .62, .54)), ("shrub", 2.8, 3), dict(under=8, swamp=1), (1, 0, 0, 0), True, stems=5)
tree("nannyberry", "Nannyberry", "Viburnum lentago", leaf("simple", .08, (80, 118, 46), wide=.54, teeth=1, pair=True, shine=1.2, berries=(60, 58, 90)),
     ("blocky", (.80, .76, .74)), ("shrub", 5, 4), dict(scrub=4, wet_scrub=5, under=1), (1, 1, .8, .8), True, stems=5)
tree("highbush_cranberry", "Highbush cranberry", "Viburnum opulus", leaf("maple", .09, (96, 136, 54), depth=.42, teeth=1, three=True, pair=True, berries=(214, 36, 34)),
     ("smooth", (.84, .82, .76)), ("shrub", 3.4, 3.4), dict(wet_scrub=4, yard=1), (.9, 1, 1, 1), True, stems=6)
tree("mapleleaf_viburnum", "Maple-leaved viburnum", "Viburnum acerifolium", leaf("maple", .10, (104, 138, 58), depth=.28, teeth=2, three=True, pair=True),
     ("smooth", (.70, .60, .54)), ("shrub", 1.6, 1.6), dict(under=8), (1.1, .9, .2, 0), True, stems=6)
tree("elderberry", "Elderberry", "Sambucus canadensis", leaf("pinnate", .24, (98, 138, 54), leaflets=7, wide=.36, teeth=1, pair=True, berries=(48, 30, 58)),
     ("warty", (1.02, .95, .84)), ("shrub", 3.2, 3.4), dict(wet_scrub=6, scrub=2, under=2), (1.1, .9, .4, .4), True, stems=6)
tree("american_hazelnut", "Hazelnut", "Corylus americana", leaf("simple", .11, (98, 130, 54), wide=.72, teeth=2, nuts=(166, 182, 96)),
     ("smooth", (.74, .66, .56)), ("shrub", 3, 3), dict(scrub=5, under=5), (1, 1, 1, 1.1), True, stems=7)
tree("buttonbush", "Buttonbush", "Cephalanthus occidentalis", leaf("simple", .12, (88, 128, 50), wide=.42, teeth=0, pair=True, shine=1.2, balls=(238, 236, 222)),
     ("shreddy", (.74, .68, .62)), ("shrub", 3, 3.2), dict(wet_scrub=7, swamp=.5), (1.2, .5, 0, 0), True, stems=6)
tree("winterberry", "Winterberry", "Ilex verticillata", leaf("simple", .07, (78, 116, 46), wide=.44, teeth=1, berries=(220, 32, 32)),
     ("smooth", (.62, .60, .56)), ("shrub", 3, 2.8), dict(wet_scrub=7, swamp=1, cedar_swamp=1), (1, 1, .9, .9), True, stems=6)
tree("lilac", "Common lilac", "Syringa vulgaris", leaf("heart", .09, (82, 122, 56), teeth=0, long=1.25, pair=True),
     ("shreddy", (.88, .84, .78)), ("shrub", 3.8, 3.6), dict(yard=4, scrub=.5), (1, 1.1, 1, 1), True, stems=7)
tree("honeysuckle", "Bush honeysuckle", "Lonicera maackii", leaf("simple", .06, (92, 126, 62), wide=.44, teeth=0, pair=True, tip=1.3, berries=(212, 40, 34)),
     ("shreddy", (1.0, .92, .80)), ("shrub", 3.6, 4), dict(scrub=8, under=4, yard=1), (1.4, .4, .1, .1), True, stems=7)
tree("autumn_olive", "Autumn olive", "Elaeagnus umbellata", leaf("simple", .06, (120, 144, 100), wide=.36, teeth=0, under=(204, 210, 198), berries=(196, 74, 58)),
     ("smooth", (.80, .74, .62)), ("shrub", 4, 5), dict(scrub=12), (1.3, .8, .1, .1), True, stems=5)
tree("buckthorn", "Common buckthorn", "Rhamnus cathartica", leaf("simple", .055, (66, 98, 38), wide=.64, teeth=1, round=1, berries=(36, 34, 40)),
     ("cherry_young", (.62, .56, .52)), ("shrub", 5.5, 4.5), dict(scrub=7, under=4, wet_scrub=3), (1.4, .4, .1, .1), stems=3)
tree("prickly_ash", "Prickly-ash", "Zanthoxylum americanum", leaf("pinnate", .18, (96, 134, 54), leaflets=9, wide=.46, teeth=0, berries=(168, 64, 44)),
     ("smooth", (.64, .60, .56)), ("shrub", 3.6, 3), dict(scrub=3, under=1.5), (1.1, .3, .3, .1), True, stems=5)
tree("ninebark", "Ninebark", "Physocarpus opulifolius", leaf("maple", .07, (104, 138, 58), depth=.3, teeth=2, three=True),
     ("shreddy", (1.06, .94, .80)), ("shrub", 2.4, 2.8), dict(wet_scrub=3, scrub=1, yard=1), (1, .8, .8, .8), True, stems=8)

BY_KEY = {s["key"]: s for s in SPECIES}

if __name__ == "__main__":
    t = [s for s in SPECIES if not s["shrub"]]
    print(len(t), "trees and", len(SPECIES) - len(t), "shrubs")
    print("leaves:", sorted({s["leaves"]["kind"] for s in SPECIES}))
    print("bark:", sorted({s["bark"][0] for s in SPECIES}))
    print("crowns:", sorted({s["crown"][0] for s in SPECIES}))
