class_name StorageOddities
extends RefCounted
## The whackier storage units: SCENES are more themes for SelfStorage, in the words of StorageFurnish.STUFF. And two that are never the
## same: mix() makes up what somebody was into, odd() puts things together that have no business with each other.
##   odds: how often (SelfStorage.THEMES)    need: [width, depth] a unit has to have
##   ring: {"mid": what is in the middle, "of": these around it, looking at it, "n": [from, to]}
##   rows: {"of": these, looking at the back wall, "n": at most so many rows}
##   most: things along the walls, for the ones with many corners
##   free: may be longer: [what, how many, what, how many ...]    cram, open: see StorageFurnish.CRAMMED and NO_LANE

const SCENES := {
	# ---- crowds
	"geese": {"odds": 0.8, "free": ["su_goose", 16], "fill": ["su_goose"], "full": [0.2, 0.7], "hang": [["su_rule", 0.7]], "open": true},
	"flamingos": {"odds": 0.7, "free": ["su_flamingo", 26], "fill": [], "full": [0.0, 0.0], "hang": [["su_rule", 0.4]], "open": true},
	"cats": {"odds": 0.6, "rows": {"of": ["su_cat"], "n": 9, "face": true}, "fill": ["su_cat"], "full": [0.9, 1.0], "open": true},
	"scarecrows": {"odds": 0.5, "free": ["su_scarecrow", 7], "fill": ["su_scarecrow"], "full": [0.3, 0.6], "hang": [["su_rule", 0.5]]},
	"robots": {"odds": 0.7, "need": [2.2, 2.8], "show": "su_robot", "fill": ["su_robot", "su_toolrack", "su_robot", "su_boxes_one", "su_console"], "full": [0.5, 0.9], "free": ["su_robot", 2], "hang": [["su_rule", 0.6], ["su_board", 0.2]]},
	"mascots": {"odds": 0.5, "need": [2.6, 4.0], "ring": {"mid": "m_table_round", "of": ["c_statue", "ts_statue", "m_mascot", "wd_mascot", "gp_mascot", "bq_statue", "su_teddy"], "n": [4, 6]}, "fill": ["st_costume", "st_heads", "su_boxes_one"], "full": [0.1, 0.5], "hang": [["su_rule", 0.8]]},
	"costumes": {"odds": 0.5, "fill": ["st_costume", "st_heads", "c_costumes", "su_dummy", "c_wigs"], "full": [0.8, 1.0], "hang": [["c_mirror", 0.5]]},
	"lunch": {"odds": 0.6, "need": [2.5, 3.0], "ring": {"mid": "su_teaset", "of": ["su_teddy", "su_teddy", "su_horse", "su_skeleton", "su_goose"], "n": [4, 6]}, "fill": ["su_teddy", "ml_bears"], "full": [0.0, 0.4], "hang": [["su_lights", 0.7]]},
	"poker": {"odds": 0.7, "need": [2.6, 3.4], "ring": {"mid": "m_table_round", "of": ["su_skeleton"], "n": [3, 5]}, "fill": ["fridge", "s_beerstack", "su_boxes_one", "stereo_console"], "full": [0.1, 0.4], "hang": [["su_rule", 0.7], ["cl_darts", 0.6]]},
	"pinatas": {"odds": 0.4, "free": ["su_pinata", 14], "fill": ["su_pinata", "su_boxes_one"], "full": [0.2, 0.6], "hang": [["su_lights", 0.8]]},
	"spiders": {"odds": 0.5, "need": [2.2, 2.8], "show": "su_spider", "free": ["su_spider", 3], "fill": ["cl_halloween", "su_boxes_one", "su_coffinup"], "full": [0.1, 0.5], "hang": [["su_rule", 0.6]]},
	"pods": {"odds": 0.6, "free": ["su_pod", 9], "fill": ["su_pod"], "full": [0.3, 0.7], "hang": [["su_rule", 0.5]]},
	"giants": {"odds": 0.6, "need": [2.6, 4.0], "show": "su_bigthing", "free": ["su_bigthing", 3], "fill": ["su_boxes_one"], "full": [0.0, 0.2], "open": true},
	# ---- somebody built that
	"rocket": {"odds": 0.6, "need": [2.4, 2.8], "show": "su_rocket", "fill": ["su_toolrack", "bk_fuel", "su_console", "su_boxes_one"], "full": [0.3, 0.7], "free": ["su_astronaut", 1], "hang": [["su_board", 0.5], ["su_rule", 0.7]]},
	"submarine": {"odds": 0.5, "need": [2.6, 5.0], "show": "su_submarine", "fill": ["su_toolrack", "su_boxes_one", "su_barrels"], "full": [0.2, 0.5], "hang": [["su_rule", 0.6], ["su_lights", 0.3]]},
	"ufo": {"odds": 0.5, "need": [2.6, 3.4], "show": "su_ufo", "fill": ["su_toolrack", "su_oldtv", "su_boxes_one", "su_console"], "full": [0.2, 0.5], "hang": [["su_board", 0.6], ["su_rule", 0.8]]},
	"foil": {"odds": 0.6, "show": "su_foil", "fill": ["su_oldtv", "su_oldtv", "bk_radio", "su_papers", "su_jars", "su_preprack"], "full": [0.4, 0.8], "hang": [["su_board", 0.7], ["su_rule", 1.0], ["su_doomsign", 0.7]]},
	"organ": {"odds": 0.5, "need": [2.2, 2.8], "show": "su_organ", "rows": {"of": ["chair", "chair", "su_dummy"], "n": 3}, "fill": ["su_boxes_one", "v_exhausts", "sc_tuba"], "full": [0.0, 0.3], "hang": [["su_lights", 0.4]]},
	"tunnel": {"odds": 0.6, "need": [2.2, 2.8], "show": "su_hole", "fill": ["su_buckets", "su_toolrack", "garagefloor", "su_bags"], "full": [0.2, 0.6], "hang": [["su_board", 0.3], ["su_rule", 0.7]]},
	"bomb": {"odds": 0.5, "show": "su_bomb", "rows": {"of": ["ts_chair_fold", "chair"], "n": 2}, "free": ["su_button", 1], "fill": ["su_console", "su_boxes_one", "bk_batteries"], "full": [0.1, 0.4], "hang": [["su_rule", 1.0]]},
	"buttons": {"odds": 0.4, "free": ["su_button", 9], "fill": ["su_console"], "full": [0.0, 0.3], "hang": [["su_rule", 1.0]]},
	"trains": {"odds": 0.7, "need": [2.2, 2.8], "show": "su_trains", "free": ["su_trains", 1], "fill": ["su_boxes_one", "kidshelf", "su_toolrack", "su_clocks"], "full": [0.2, 0.6], "hang": [["su_lights", 0.4]]},
	"tiny": {"odds": 0.6, "show": "su_tiny", "fill": ["su_tiny", "su_boxes_one"], "full": [0.0, 0.5], "hang": [["su_rule", 0.4], ["su_joke", 0.6]]},
	"dinosaur": {"odds": 0.7, "need": [2.3, 4.2], "show": "su_dino", "fill": ["su_boxes_one", "su_jars", "attic", "su_smallbeast"], "full": [0.1, 0.5], "hang": [["su_rule", 0.4], ["gp_trophy", 0.4]]},
	# ---- places that don't belong here
	"throne": {"odds": 0.6, "need": [2.2, 2.8], "show": "su_throne", "rows": {"of": ["su_dummy", "su_goose", "su_dummy"], "n": 3}, "fill": ["bq_candelabra"], "full": [0.0, 0.3], "hang": [["su_rule", 0.7]]},
	"tomb": {"odds": 0.6, "first": ["su_sarcophagus"], "fill": ["su_sarcophagus", "su_jars", "su_boxes_one", "su_sarcophagus", "su_cat"], "full": [0.5, 0.9], "free": ["su_cat", 3], "hang": [["su_rule", 0.6]]},
	"freezers": {"odds": 0.8, "first": ["su_freezer", "su_freezer"], "fill": ["su_freezer", "su_freezer", "freezer_upright", "su_boxes_one"], "full": [0.7, 1.0], "hang": [["su_rule", 0.6]]},
	"moon": {"odds": 0.6, "need": [2.5, 3.6], "show": "su_moonset", "free": ["su_astronaut", 1, "su_spot", 2, "cp_camera", 1], "fill": ["su_boxes_one", "su_astronaut"], "full": [0.0, 0.3], "hang": [["su_rule", 0.4]]},
	"wedding": {"odds": 0.6, "show": "su_cake", "free": ["su_bride", 1], "rows": {"of": ["ts_chair_fold"], "n": 3}, "fill": ["su_boxes_one", "bq_candelabra", "su_junkrack"], "full": [0.1, 0.4], "hang": [["su_lights", 0.9]]},
	"brides": {"odds": 0.4, "open": true, "free": ["su_bride", 7], "fill": ["su_bride", "su_cake"], "full": [0.3, 0.6]},
	"wrestling": {"odds": 0.5, "need": [2.6, 3.4], "show": "su_wrestling", "rows": {"of": ["su_cat", "su_goose", "su_teddy", "su_blowmold", "su_smallbeast"], "n": 5}, "fill": [], "full": [0.0, 0.0], "hang": [["su_lights", 0.8]], "open": true},
	"fort": {"odds": 0.7, "show": "su_fort", "fill": ["kidfloor", "su_teddy", "su_boxes_one", "sc_beanbag"], "full": [0.2, 0.6], "free": ["kidfloor", 2], "hang": [["su_lights", 0.7], ["su_rule", 0.6]]},
	"beans": {"odds": 0.5, "show": "su_beans", "fill": ["ts_shelf_cans", "su_buckets", "su_barrels"], "full": [0.4, 0.9], "free": ["chair", 1], "hang": [["su_rule", 0.8]]},
	"twine": {"odds": 0.5, "need": [2.3, 2.8], "show": "su_twine", "fill": ["su_boxes_one"], "full": [0.0, 0.3], "free": ["cp_rope", 1], "hang": [["su_rule", 0.6]]},
	"potato": {"odds": 0.5, "show": "su_bigpotato", "rows": {"of": ["su_cushion"], "n": 5}, "fill": ["cl_potatoes", "bq_candelabra", "c_spuds"], "full": [0.1, 0.5], "hang": [["su_rule", 0.8]]},
	"disco": {"odds": 0.7, "need": [2.4, 3.0], "ring": {"mid": "su_dancefloor", "of": ["su_dummy", "su_skeleton", "su_dummy"], "n": [2, 5]}, "show": "su_discoball", "fill": ["su_amp", "su_lava", "su_amp"], "full": [0.2, 0.6], "hang": [["su_lights", 1.0], ["su_lights", 1.0]]},
	"minigolf": {"odds": 0.5, "need": [2.4, 3.6], "show": "su_windmill", "free": ["su_flamingo", 3, "su_smallbeast", 1], "fill": ["su_boxes_one", "su_bigthing"], "full": [0.0, 0.3], "hang": [["su_rule", 0.4]]},
	"balloons": {"odds": 0.4, "free": ["su_balloons", 8], "fill": ["su_balloons"], "full": [0.4, 0.8], "hang": [["su_rule", 0.4]], "open": true},
	"museum": {"odds": 0.5, "need": [2.4, 3.0], "free": ["su_plinth", 6], "fill": ["su_plinth", "su_frames"], "full": [0.2, 0.5], "hang": [["su_rule", 0.4]]},
	# ---- one thing, a lot of it
	"lava": {"most": 9, "odds": 0.5, "fill": ["su_lava"], "full": [0.8, 1.0], "free": ["sc_beanbag", 1]},
	"mayo": {"most": 9, "odds": 0.5, "fill": ["su_mayo"], "full": [0.9, 1.0], "free": ["chair", 1], "hang": [["su_rule", 0.5]]},
	"cheese": {"most": 9, "odds": 0.5, "fill": ["su_cheese"], "full": [0.8, 1.0], "free": ["su_bigcheese", 1]},
	"shoes": {"most": 10, "odds": 0.6, "fill": ["su_leftshoes"], "full": [0.8, 1.0], "hang": [["su_rule", 0.6]]},
	"heads": {"most": 8, "odds": 0.6, "fill": ["su_heads"], "full": [0.8, 1.0], "free": ["chair", 1]},
	"clocks": {"most": 9, "odds": 0.6, "first": ["clock"], "fill": ["su_clocks", "clock", "su_clocks"], "full": [0.8, 1.0], "free": ["armchair", 1]},
	"roadworks": {"odds": 0.7, "first": ["su_roadsigns", "su_trafficlight"], "fill": ["su_cones", "su_roadsigns", "pd_barricades", "su_trafficlight", "su_cones"], "full": [0.6, 1.0], "free": ["su_cones", 4]},
	"carts": {"odds": 0.6, "fill": ["su_shopcart"], "full": [0.7, 1.0], "free": ["su_shopcart", 9]},
	"payphones": {"odds": 0.5, "fill": ["ml_payphone", "ml_payphone", "cp_phones"], "full": [0.8, 1.0]},
	"arcade": {"odds": 0.8, "fill": ["m_arcade", "m_claw", "ml_crane", "m_arcade", "c_gumball", "s_slots"], "full": [0.6, 1.0], "hang": [["su_lights", 0.4]]},
	"vending": {"odds": 0.5, "fill": ["ts_vending", "bq_vending", "wd_munchies", "s_lottery", "s_atm", "ml_ride"], "full": [0.6, 1.0]},
	"pianos": {"odds": 0.5, "need": [2.4, 3.0], "fill": ["piano", "piano", "bq_piano", "sc_xylophone"], "full": [0.8, 1.0], "free": ["piano", 2]},
	"screens": {"odds": 0.6, "show": "gp_tvwall", "fill": ["su_oldtv"], "full": [0.6, 1.0], "free": ["armchair", 1], "hang": [["su_rule", 0.4]]},
	"globes": {"odds": 0.3, "fill": ["cp_globe", "sc_globe", "sc_map"], "full": [0.6, 0.9], "free": ["sc_globe", 6]},
	"instruments": {"odds": 0.5, "fill": ["sc_tuba", "sc_cases", "sc_timpani", "sc_bassdrum", "ml_guitars", "sc_xylophone"], "full": [0.6, 1.0]},
	# ---- whole places, moved in
	"courtroom": {"odds": 0.6, "need": [2.8, 4.6], "show": "cp_highchair", "rows": {"of": ["su_dummy", "su_goose", "su_teddy", "su_scarecrow", "cp_chair"], "n": 4}, "fill": ["cp_books", "pd_flagmi"], "full": [0.1, 0.3], "hang": [["su_rule", 1.0]]},
	"surgery": {"odds": 0.6, "need": [2.6, 3.4], "ring": {"mid": "hp_ortable", "of": ["su_dummy", "hp_ivpole", "hp_anesthesia", "su_teddy", "hp_mayo"], "n": [3, 5]}, "fill": ["hp_skeleton", "hp_supplyshelf", "su_jars", "hp_monitor"], "full": [0.3, 0.7], "hang": [["su_rule", 0.8], ["hp_eyechart", 0.6]]},
	"dentist": {"odds": 0.5, "need": [2.4, 3.0], "show": "pd_dentchair", "free": ["su_bigtooth", 1], "fill": ["hp_supplyshelf", "su_heads", "su_jars", "chair"], "full": [0.2, 0.6], "hang": [["su_rule", 0.8]]},
	"cinema": {"odds": 0.6, "need": [2.6, 4.0], "show": "su_screen", "rows": {"of": ["ml_seats"], "n": 5}, "fill": ["st_popcorn", "su_dummy"], "full": [0.0, 0.2], "hang": [["su_lights", 0.5]]},
	"classroom": {"odds": 0.6, "need": [2.4, 3.6], "show": "sc_teacherdesk", "rows": {"of": ["sc_desk_combo", "sc_desk_lift"], "n": 6}, "fill": ["sc_globe", "hp_skeleton"], "full": [0.0, 0.2], "hang": [["sc_board_chalk", 1.0], ["sc_clock", 0.6], ["su_rule", 0.5]]},
	"cell": {"odds": 0.5, "first": ["pd_bunk", "pd_combi"], "fill": ["pd_celldesk", "pd_tote"], "full": [0.3, 0.6], "hang": [["pd_tally", 1.0], ["pd_photos", 0.8], ["su_rule", 0.3]]},
	"casino": {"odds": 0.7, "need": [2.8, 4.0], "show": "ho_cards", "fill": ["s_slots", "s_slots", "ho_slots", "s_atm"], "full": [0.5, 0.9], "hang": [["su_lights", 0.8], ["ho_sign_casino", 0.7]]},
	"spa": {"odds": 0.5, "need": [2.7, 3.6], "show": "ho_tub", "free": ["ho_lounger", 2], "fill": ["ho_towels", "su_flamingo", "su_flamingo"], "full": [0.1, 0.4], "hang": [["ho_sign_pool", 1.0], ["su_lights", 0.8]]},
	"saloon": {"odds": 0.7, "need": [2.8, 3.4], "show": "gp_sp_bar", "free": ["m_table_round", 1, "chair", 3], "fill": ["s_beerstack", "su_barrels", "piano", "stereo_console"], "full": [0.2, 0.5], "hang": [["gp_neon", 0.8], ["cl_darts", 0.7], ["gp_trophy", 0.5]]},
	"salon": {"odds": 0.5, "need": [2.0, 2.8], "fill": ["ml_salonchair", "ml_salonchair", "su_heads", "bq_vanity"], "full": [0.5, 0.9], "free": ["su_dummy", 2], "hang": [["c_mirror", 0.6]]},
	"gym": {"odds": 0.5, "need": [2.6, 3.4], "fill": ["cl_treadmill", "cl_weights", "pd_dumbbells", "cl_bag"], "full": [0.5, 0.9], "free": ["su_teddy", 2], "hang": [["c_mirror", 0.8], ["su_rule", 0.8]]},
	"laundry": {"odds": 0.5, "fill": ["washer", "washer", "hp_washer", "su_clothes"], "full": [0.8, 1.0], "free": ["su_clothes", 3], "hang": [["su_rule", 0.7]]},
	"aquarium": {"odds": 0.4, "need": [2.2, 2.8], "fill": ["hp_aquarium", "gp_sp_tank", "sc_bubbles"], "full": [0.6, 1.0], "free": ["armchair", 1]},
	"meeting": {"odds": 0.7, "need": [2.6, 3.6], "ring": {"mid": "m_table_big", "of": ["su_dummy", "office_chair", "su_goose", "su_skeleton", "office_chair"], "n": [5, 8]}, "fill": ["files", "sc_easel", "su_boxes_one"], "full": [0.1, 0.4], "hang": [["sc_board_math", 0.8], ["su_rule", 0.6]]},
	"jury": {"odds": 0.4, "need": [2.4, 3.2], "rows": {"of": ["su_oldtv", "su_teddy", "su_scarecrow", "su_wax", "su_robot", "su_dummy"], "n": 6, "face": true}, "fill": [], "full": [0.0, 0.0], "hang": [["su_rule", 0.8]]},
	"altar": {"odds": 0.5, "need": [2.4, 3.2], "show": ["gp_sp_jar", "c_statue", "su_bigtooth", "su_oldtv", "fridge_retro", "su_bigduck", "ml_payphone"], "rows": {"of": ["hp_pew", "su_cushion"], "n": 6}, "fill": ["bq_candelabra"], "full": [0.0, 0.3], "hang": [["hp_window", 0.8], ["su_rule", 0.8]]},
}

## What people are into: a unit is about two to four of these.
const HOBBIES := [
	["cl_weights", "cl_treadmill", "cl_bag", "sports_bin", "pd_dumbbells"], ["su_toolrack", "garagefloor", "toolchest", "v_box_old", "v_compressor", "gp_drillpress"], ["piano", "su_amp", "ml_drums", "stereo_console", "sc_tuba", "cl_records"],
	["cl_christmas", "su_blowmold", "su_tree", "cl_christmas_tote", "su_blowmold"], ["cl_halloween", "su_coffinup", "su_spider", "su_jars", "su_blowmold_pumpkin", "hp_skeleton"], ["kidfloor", "kidshelf", "su_horse", "sc_playkitchen", "ml_bears", "sc_bookbin"],
	["bookcase", "su_papers", "cl_magazines", "barrister", "cl_books", "sc_spinner"], ["cl_wine", "cl_keg_2", "su_barrels", "s_beerstack", "cl_crock"], ["cl_canning", "cl_potatoes", "cl_crock", "su_buckets"], ["cl_camping", "su_canoe", "gp_bikes", "a_kayaks", "su_nest"],
	["m_arcade", "su_oldtv", "tv_stand", "ml_monitors"], ["su_dummy", "a_rail", "su_clothes", "garment_rack", "sc_sewing"], ["su_rugs", "su_frames", "clock", "curio", "chifforobe", "dresser_mirror"], ["hp_wheelchair", "hp_walker", "hp_commode", "hp_recliner"],
	["files", "lateral", "o_desk_tanker", "o_chair_task", "su_boxrack", "s_safe"], ["washer", "fridge", "stove_electric", "dishwasher", "microwave_cart"], ["sc_easel", "sc_arttable", "sc_kiln", "sc_wheel", "su_frames"], ["wd_fan", "wd_pot", "wd_soil", "wd_couch"],
	["gp_crates", "bk_footlocker", "bk_ammo_crate", "cl_army_trunk", "gp_shelf_camo"], ["st_gear", "st_sticks", "st_trophies", "st_jerseys"], ["v_tirestack", "v_enginestand", "v_bumpers", "v_hubcaps", "v_radios"], ["sc_globe", "cp_bust", "su_jars", "attic", "gp_trophy"],
	["ts_table_spool", "ts_chair_fold", "ts_fan", "ts_shelf_packets"], ["c_unicycles", "c_trunk", "c_balloons", "c_popcorn"], ["s_firewood", "a_grill", "a_patio", "gp_mower", "su_flamingo"], ["su_clocks", "clock", "su_lava", "sc_terrarium"],
	["ml_salonchair", "bq_wigs", "bq_vanity", "su_heads"], ["hp_labbench", "su_console", "bk_batteries", "su_jars"], ["bq_hatboxes", "bq_trunk", "steamer_trunk", "ho_suitcase"], ["su_cones", "su_roadsigns", "pd_barricades"],
]
const BULK := ["su_boxes", "su_boxes_one", "su_boxes_one", "tote", "su_bags", "su_wardrobe", "su_boxrack", "su_junkrack", "su_tabletop", "su_chairs", "su_mattress", "sofa", "dresser", "su_junk"]
const ON_WALLS := ["su_rule", "su_rule", "su_lights", "su_homesign", "su_joke", "gp_trophy", "c_mirror", "cl_darts", "sc_map", "gp_poster", "wd_neon", "v_hubcaps", "bq_portrait", "hp_eyechart", "su_doomsign"]
## What a unit nobody can explain is about, who came, and how they stand.
const CENTERS := ["su_throne", "su_bigthing", "su_bigduck", "su_shrine", "su_bomb", "su_cake", "su_robot", "su_rocket", "su_organ", "su_foil", "su_fort", "su_teddy", "su_pod", "su_tank", "su_bear", "toilet", "su_oldtv", "m_claw", "ml_payphone", "su_beans",
	"su_twine", "su_ufo", "su_plinth", "su_windmill", "su_sarcophagus", "su_freezer", "gp_sp_jar", "su_discoball", "su_hole", "su_bigpotato", "c_cannon", "su_tiny", "su_trafficlight", "hp_scale", "sc_podium", "su_wax", "fridge_retro", "su_machine"]
const CROWDS := ["su_goose", "su_flamingo", "su_cat", "su_dummy", "su_skeleton", "su_teddy", "su_robot", "su_scarecrow", "su_wax", "su_smallbeast", "su_blowmold", "su_horse", "su_cones", "toilet", "chair", "su_pinata", "su_sheet_ghost", "su_shopcart", "hp_wheelchair",
	"st_costume", "su_oldtv", "su_plinth", "sc_beanbag", "ho_lounger", "su_pod", "su_astronaut", "su_gnomes", "su_button", "hp_skeleton"]
const SHELVES := ["su_mayo", "su_cheese", "su_leftshoes", "su_heads", "su_lava", "su_clocks", "su_jars", "su_dolls", "su_ducks", "su_boxes_one", "su_boxes", "su_papers", "su_barrels", "su_amp"]
## One of these may stand among anybody's boxes.
const STRAYS := ["su_goose", "su_cat", "su_flamingo", "su_robot", "su_dummy", "su_skeleton", "su_teddy", "su_sheet_ghost", "su_bigtooth", "su_freezer", "su_pinata", "su_trafficlight", "su_plinth", "su_pod", "su_smallbeast", "hp_skeleton", "su_coffinup", "su_sarcophagus",
	"su_foil", "su_button", "st_costume", "su_scarecrow", "su_shopcart", "su_astronaut", "su_headrack", "ml_payphone", "su_wax", "su_blowmold"]
const MIX := {"mix": 17.0, "odd": 5.0}


static func _of(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## How often each of these themes is taken.
static func odds() -> Dictionary:
	var out := MIX.duplicate()
	for k: String in SCENES:
		out[k] = SCENES[k].odds
	return out


## Would it fit in a unit this wide and deep?
static func fits(theme: String, wide: float, deep: float) -> bool:
	if theme == "odd":
		return wide > 2.2 and deep > 2.4
	var need: Array = SCENES.get(theme, {}).get("need", [0.0, 0.0])
	return wide >= float(need[0]) - 0.15 and deep >= float(need[1]) - 0.15


## Nobody took anything from these.
static func strange(theme: String) -> bool:
	return theme == "odd" or SCENES.has(theme)


static func list_of(theme: String, rng: RandomNumberGenerator) -> Dictionary:
	return mix(rng) if theme == "mix" else odd(rng) if theme == "odd" else SCENES.get(theme, {})


## Somebody's things, made up: never the same twice.
static func mix(rng: RandomNumberGenerator) -> Dictionary:
	var fill := []
	var first := []
	for _n in rng.randi_range(2, 4):
		var hobby: Array = _of(rng, HOBBIES)
		first.append(_of(rng, hobby))
		for _k in rng.randi_range(2, 4):
			fill.append(_of(rng, hobby))
	for _n in rng.randi_range(2, 6):
		fill.append(_of(rng, BULK))
	var low := rng.randf_range(0.3, 0.95)
	var out := {"first": first.slice(0, 3), "fill": fill, "full": [low, minf(low + 0.2, 1.0)], "on": [["box", "tote"], ["box_small", "suitcase"], ["hat_box", "box"], ["cooler", "toolbox"]][rng.randi() % 4], "hang": []}
	for _n in rng.randi() % 3:
		out.hang.append([_of(rng, ON_WALLS), 1.0])
	if rng.randf() < 0.35:
		out["free"] = [_of(rng, fill), rng.randi_range(1, 3)]
	if rng.randf() < 0.55:
		out["cram"] = true
	return out


## A thing in the middle of it, and those who came to see it.
static func odd(rng: RandomNumberGenerator) -> Dictionary:
	var crowd := []
	for _n in rng.randi_range(1, 2):
		crowd.append(_of(rng, CROWDS))
	var low := rng.randf_range(0.0, 0.5)
	var out := {"fill": [_of(rng, SHELVES), _of(rng, crowd)], "full": [low, low + 0.3], "hang": [["su_rule", 0.85], [_of(rng, ON_WALLS), 0.7], ["su_lights", 0.3]], "open": rng.randf() < 0.3}
	var center: String = _of(rng, CENTERS)
	match rng.randi() % 4:
		0: out["ring"] = {"mid": center, "of": crowd, "n": [4, 8]}
		1:
			out["show"] = center
			out["rows"] = {"of": crowd, "n": rng.randi_range(2, 6)}
		2:
			out["show"] = center
			out["free"] = [crowd[0], rng.randi_range(3, 9), crowd[-1], rng.randi_range(0, 3)]
		3: out["rows"] = {"of": crowd + [_of(rng, CROWDS)], "n": 8, "face": true}
	return out
