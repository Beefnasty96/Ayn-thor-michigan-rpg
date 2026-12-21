class_name BuildingKinds
extends RefCounted
## What a building is used for, from the map: its OpenStreetMap / Overture building class
## ("house", "school", "retail" ...) and the businesses and places listed inside it
## (Overture places: "grocery_store", "dental_clinic", "christian_place_of_worship" ...).
## The kind picks the interior layout, the furniture and the facade.

## Kinds, roughly from most to least specific. A building with several listings takes the
## highest ranked one (a hospital with a pharmacy inside is a hospital).
const RANK := ["hospital", "school", "church", "fire_station", "police", "hotel", "grocery", "library",
	"museum", "theater", "gym", "bank", "clinic", "restaurant", "bar", "cafe", "convenience", "salon",
	"auto_service", "store", "warehouse", "office", "apartment", "commercial", "lobby", "house", "garage",
	"barn", "greenhouse", "shed"]

## Interior layout per kind: "rooms" (split into rooms), "hall" (one big room, back rooms
## behind it), "corridor" (rooms both sides of a central corridor).
const LAYOUT := {
	"house": "rooms", "office": "rooms", "bank": "hall", "clinic": "rooms", "police": "rooms",
	"salon": "hall", "commercial": "rooms", "garage": "hall", "shed": "hall", "barn": "hall",
	"store": "hall", "grocery": "hall", "convenience": "hall", "restaurant": "hall", "cafe": "hall",
	"bar": "hall", "church": "hall", "gym": "hall", "library": "hall", "museum": "hall",
	"theater": "hall", "warehouse": "hall", "greenhouse": "hall", "fire_station": "hall",
	"auto_service": "hall", "lobby": "hall", "apartment": "corridor", "school": "corridor",
	"hospital": "corridor", "hotel": "corridor",
}

## Kinds that are businesses with a storefront (glass at street level, a name sign).
const STOREFRONT := ["store", "grocery", "convenience", "restaurant", "cafe", "bar", "bank", "salon",
	"clinic", "office", "gym", "library", "museum", "auto_service", "police", "fire_station", "lobby",
	"theater", "commercial"]

const RESIDENTIAL := ["house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm",
	"static_caravan", "houseboat", "residential"]

## Listing categories that don't describe a building's use.
const IGNORE := ["", "atm", "park", "historic_site", "ev_charging_station", "parking", "food_truck_stand",
	"landmark_and_historical_building", "bus_stop", "public_utility", "farm", "marina", "structure_and_geography",
	"monument", "beach", "playground", "trail", "lake", "river", "mountain", "garden", "cemetery", "dog_park",
	"golf_course", "campground", "boat_ramp", "bike_rental", "parking_lot", "home_service", "taxi_or_ride_share_service",
	"parking_garage", "bridge", "public_plaza", "sculpture_statue", "nature_reserve", "skate_park", "public_fountain",
	"national_park", "pier", "fort", "lighthouse", "memorial_site", "geographic_entities", "amusement_park", "zoo",
	"fairgrounds", "rv_park", "military_base", "military_site", "building", "public_restroom", "sport_field",
	"recreational_trail_or_path", "sport_court", "festival_venue", "amusement_attraction", "animal_attraction"]


## Kind for one listing category ("" if it says nothing about the building).
static func of_category(cat: String) -> String:
	if cat in IGNORE:
		return ""
	var c := cat
	var tokens := c.split("_")
	if c.contains("juice") or c.contains("smoothie"):
		return "cafe"
	for pair in [
		[["hospital", "emergency"], "hospital"],
		[["school", "place_of_learning", "college", "university", "education", "preschool", "kindergarten",
			"campus", "tutoring", "day_care", "child_care"], "school"],
		[["worship", "church", "religious_organization", "mosque", "synagogue", "temple"], "church"],
		[["fire_station"], "fire_station"],
		[["police", "jail_or_prison"], "police"],
		[["hotel", "lodging", "motel", "inn", "hostel", "bed_and_breakfast", "resort"], "hotel"],
		[["bar", "pub", "brewery", "distillery", "winery", "lounge", "night_club", "dance_club", "tavern", "brewpub", "alcoholic_beverage_venue", "nightlife"], "bar"],
		[["grocery", "supermarket", "food_and_beverage_store", "warehouse_club", "farmers_market", "market",
			"butcher", "food_bank"], "grocery"],
		[["library"], "library"],
		[["museum", "gallery", "art"], "museum"],
		[["theatre", "theater", "cinema", "movie", "music_venue", "event_venue", "performing_arts",
			"concert", "arts_and_entertainment", "arcade", "casino", "gaming_venue", "comedy_club"], "theater"],
		[["gym", "fitness", "sport", "sports", "recreation", "yoga", "martial_arts", "dance_studio", "bowling", "pilates", "swimming_pool", "skating_rink"], "gym"],
		[["bank", "credit_union", "financial_service"], "bank"],
		[["gas_station", "fueling", "convenience", "pharmacy", "drug", "laundry", "liquor", "tobacco", "vape"], "convenience"],
		[["coffee", "cafe", "tea", "smoothie", "smoothie_juice_bar", "juice", "dessert", "ice_cream", "bakery", "donut", "bagel",
			"non_alcoholic_beverage"], "cafe"],
		[["restaurant", "eatery", "fast_food", "pizza", "diner", "food_service", "buffet", "deli",
			"sandwich", "burger", "steakhouse", "grill", "catering", "food_court", "food_and_drink"], "restaurant"],
		[["dental", "dentist", "clinic", "health", "medical", "surgery", "imaging", "diagnostic", "rehabilitation",
			"therapy", "optometr", "vision", "chiropract", "physical_medicine", "perinatal", "pediatric",
			"veterinar", "animal_hospital", "urgent_care", "outpatient", "senior_care", "doctor"], "clinic"],
		[["salon", "beauty", "barber", "barbershop", "spa", "nail", "nails", "tattoo", "massage", "personal_or_beauty"], "salon"],
		[["automotive", "auto_repair", "car_wash", "tire", "vehicle_service", "oil_change", "body_shop",
			"auto_body", "mechanic"], "auto_service"],
		[["store", "superstore", "kiosk", "shopping", "shop", "retail", "dealer", "boutique", "mall", "outlet", "florist",
			"bookstore", "rental_service", "pawn"], "store"],
		[["manufacturer", "warehouse", "storage", "wholesaler", "supplier", "distributor", "industrial",
			"shipping", "freight", "b2b_transportation", "moving", "factory", "recycling", "printing_service"], "warehouse"],
		[["apartment", "condominium", "senior_living", "residential", "housing"], "apartment"],
		[["train_station", "bus_station", "airport", "terminal", "transit"], "lobby"],
	]:
		for key: String in pair[0]:
			if _matches(c, tokens, key):
				return pair[1]
	return "office"


## A key with "_" matches anywhere; a word matches a whole word of the category, or the
## start of one if it is 6+ letters ("optometr" -> "optometrist", but "bar" not "barber").
static func _matches(c: String, tokens: PackedStringArray, key: String) -> bool:
	if key.contains("_"):
		return c.contains(key)
	for tk in tokens:
		if tk == key or (key.length() >= 6 and tk.begins_with(key)):
			return true
	return false


## Kind from the building class alone ("" if the class says nothing).
static func of_class(cls: String, area: float, height: float) -> String:
	match cls:
		"house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm", "static_caravan", "houseboat":
			return "house"
		"residential":
			return "house" if area < 300.0 else "apartment"
		"apartments", "dormitory":
			return "apartment"
		"garage", "garages", "carport":
			return "garage"
		"shed", "hut", "allotment_house":
			return "shed"
		"barn", "stable", "cowshed", "farm_auxiliary", "sty", "chicken_coop":
			return "barn"
		"greenhouse", "glasshouse":
			return "greenhouse"
		"retail", "commercial", "kiosk":
			return "store" if cls == "retail" else "commercial"
		"supermarket":
			return "grocery"
		"industrial", "warehouse", "manufacture", "factory", "hangar", "storage_tank", "service":
			return "warehouse"
		"office":
			return "office"
		"school", "kindergarten", "college", "university", "education":
			return "school"
		"hospital":
			return "hospital"
		"medical", "clinic":
			return "clinic"
		"church", "chapel", "cathedral", "religious", "mosque", "temple", "synagogue", "shrine", "monastery":
			return "church"
		"hotel":
			return "hotel"
		"fire_station":
			return "fire_station"
		"police":
			return "police"
		"library":
			return "library"
		"sports_hall", "sports_centre", "stadium_building":
			return "gym"
		"entertainment", "theatre", "cinema":
			return "theater"
		"civic", "government", "public", "post_office", "courthouse", "townhall":
			return "office"
		"train_station", "transportation", "bus_station":
			return "lobby"
	return ""


static func rank(kind: String) -> int:
	var r := RANK.find(kind)
	return r if r >= 0 else RANK.size()


## The building's kind. `listings`: the places inside it ({"n": name, "k": category}).
static func classify(cls: String, listings: Array, area: float, height: float) -> String:
	var by_class := of_class(cls, area, height)
	# OpenStreetMap houses stay houses even with a home business registered there.
	if cls in RESIDENTIAL and by_class == "house":
		return "house"
	var best := ""
	for p in listings:
		var k := of_category(String(p.k))
		if k != "" and (best == "" or rank(k) < rank(best)):
			best = k
	if best != "":
		if by_class in ["hospital", "school", "church", "hotel"] and rank(by_class) < rank(best):
			return by_class
		return best
	if by_class != "" and by_class != "commercial":
		return by_class
	# No class and no listing: guess from size and height.
	if by_class == "commercial":
		return "commercial" if area < 1500.0 else "warehouse"
	if area < 45.0:
		return "garage"
	if area < 260.0:
		return "house"
	if area < 1200.0:
		return "apartment" if height >= 7.5 else "commercial"
	return "office" if height >= 9.0 else "warehouse"


## Wall colour and facade style for a kind ([] to keep the generic look).
static func facade(kind: String, rnd: int) -> Array:
	match kind:
		"hospital":
			return [Color(0.90, 0.90, 0.87, MapTileBuilder.FACADE_GRID)]
		"school":
			return [Color(0.62, 0.34, 0.26, MapTileBuilder.FACADE_BRICK)]
		"church":
			var c: Array = [Color(0.66, 0.60, 0.52), Color(0.58, 0.32, 0.25), Color(0.80, 0.78, 0.72)]
			return [Color(c[rnd % 3], MapTileBuilder.FACADE_BRICK)]
		"warehouse", "barn", "auto_service", "fire_station":
			var m: Array = [Color(0.72, 0.73, 0.74), Color(0.78, 0.74, 0.64), Color(0.60, 0.64, 0.68), Color(0.55, 0.24, 0.20)]
			if kind == "barn":
				return [Color(0.55, 0.18, 0.14, MapTileBuilder.FACADE_PLAIN)]
			return [Color(m[rnd % 4], MapTileBuilder.FACADE_PLAIN)]
		"hotel", "apartment", "office":
			return []
		"greenhouse":
			return [Color(0.80, 0.88, 0.88, MapTileBuilder.FACADE_GRID)]
	return []
