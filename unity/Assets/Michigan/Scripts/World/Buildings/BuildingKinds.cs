using System;
using System.Collections.Concurrent;
using System.Collections.Generic;

namespace Michigan
{
    /// What a building is used for, from its class on the map and the businesses listed inside it (building_kinds.gd).
    public static class BuildingKinds
    {
        /// Roughly from most to least specific: a building with several listings takes the highest ranked one.
        static readonly string[] order = {
            "hospital", "school", "church", "fire_station", "police", "hotel", "grocery", "library",
            "museum", "theater", "gym", "bank", "clinic", "restaurant", "bar", "cafe", "convenience", "salon",
            "auto_service", "mechanic", "store", "warehouse", "office", "apartment", "commercial", "lobby", "mcfatface", "allmart", "mall", "capitol", "stadium", "weed", "gunpawn", "dealer", "storage", "house", "garage",
            "barn", "greenhouse", "shed" };
        /// Businesses with a storefront.
        public static readonly HashSet<string> Storefront = new HashSet<string> {
            "store", "grocery", "convenience", "restaurant", "cafe", "bar", "bank", "salon",
            "clinic", "office", "gym", "library", "museum", "auto_service", "police", "fire_station", "lobby",
            "theater", "commercial", "mechanic" };
        /// Those with a plan for their rooms (LAYOUT).
        public static bool Planned(string kind) => Storefront.Contains(kind) || planned.Contains(kind);
        static readonly HashSet<string> planned = new HashSet<string> { "house", "garage", "shed", "barn", "church", "warehouse", "greenhouse", "apartment", "school", "hospital", "hotel", "mcfatface", "allmart", "weed", "gunpawn", "dealer", "storage" };
        public static bool Residential(string cls) => residential.Contains(cls);
        static readonly HashSet<string> residential = new HashSet<string> {
            "house", "detached", "semidetached_house", "bungalow", "terrace", "cabin", "farm",
            "static_caravan", "houseboat", "residential" };
        /// Listing categories that don't describe a building's use.
        static readonly HashSet<string> ignore = new HashSet<string> {
            "", "atm", "park", "historic_site", "ev_charging_station", "parking", "food_truck_stand",
            "landmark_and_historical_building", "bus_stop", "public_utility", "farm", "marina", "structure_and_geography",
            "monument", "beach", "playground", "trail", "lake", "river", "mountain", "garden", "cemetery", "dog_park",
            "golf_course", "campground", "boat_ramp", "bike_rental", "parking_lot", "home_service", "taxi_or_ride_share_service",
            "parking_garage", "bridge", "public_plaza", "sculpture_statue", "nature_reserve", "skate_park", "public_fountain",
            "national_park", "pier", "fort", "lighthouse", "memorial_site", "geographic_entities", "amusement_park", "zoo",
            "fairgrounds", "rv_park", "military_base", "military_site", "building", "public_restroom", "sport_field",
            "recreational_trail_or_path", "sport_court", "festival_venue", "amusement_attraction", "animal_attraction" };

        static readonly (string[] words, string kind)[] table =
        {
            (new[] { "hospital", "emergency" }, "clinic"),
            (new[] { "school", "place_of_learning", "college", "university", "education", "preschool", "kindergarten", "campus", "tutoring", "day_care", "child_care" }, "school"),
            (new[] { "worship", "church", "religious_organization", "mosque", "synagogue", "temple" }, "church"),
            (new[] { "fire_station" }, "fire_station"),
            (new[] { "police", "jail_or_prison" }, "police"),
            (new[] { "hotel", "lodging", "motel", "inn", "hostel", "bed_and_breakfast", "resort" }, "hotel"),
            (new[] { "bar", "pub", "brewery", "distillery", "winery", "lounge", "night_club", "dance_club", "tavern", "brewpub", "alcoholic_beverage_venue", "nightlife" }, "bar"),
            (new[] { "grocery", "supermarket", "food_and_beverage_store", "warehouse_club", "farmers_market", "market", "butcher", "food_bank" }, "grocery"),
            (new[] { "library" }, "library"),
            (new[] { "museum", "gallery", "art" }, "museum"),
            (new[] { "theatre", "theater", "cinema", "movie", "music_venue", "event_venue", "performing_arts", "concert", "arts_and_entertainment", "arcade", "casino", "gaming_venue", "comedy_club" }, "theater"),
            (new[] { "gym", "fitness", "sport", "sports", "recreation", "yoga", "martial_arts", "dance_studio", "bowling", "pilates", "swimming_pool", "skating_rink" }, "gym"),
            (new[] { "bank", "credit_union", "financial_service" }, "bank"),
            (new[] { "gas_station", "fueling", "convenience", "pharmacy", "drug", "laundry", "liquor", "tobacco", "vape" }, "convenience"),
            (new[] { "coffee", "cafe", "tea", "smoothie", "smoothie_juice_bar", "juice", "dessert", "ice_cream", "bakery", "donut", "bagel", "non_alcoholic_beverage" }, "cafe"),
            (new[] { "restaurant", "eatery", "fast_food", "pizza", "diner", "food_service", "buffet", "deli", "sandwich", "burger", "steakhouse", "grill", "catering", "food_court", "food_and_drink" }, "restaurant"),
            (new[] { "dental", "dentist", "clinic", "health", "medical", "surgery", "imaging", "diagnostic", "rehabilitation", "therapy", "optometr", "vision", "chiropract", "physical_medicine", "perinatal", "pediatric", "veterinar", "animal_hospital", "urgent_care", "outpatient", "senior_care", "doctor" }, "clinic"),
            (new[] { "salon", "beauty", "barber", "barbershop", "spa", "nail", "nails", "tattoo", "massage", "personal_or_beauty" }, "salon"),
            (new[] { "automotive", "auto_repair", "car_wash", "tire", "vehicle_service", "oil_change", "body_shop", "auto_body", "mechanic" }, "auto_service"),
            (new[] { "store", "superstore", "kiosk", "shopping", "shop", "retail", "dealer", "boutique", "mall", "outlet", "florist", "bookstore", "rental_service", "pawn" }, "store"),
            (new[] { "manufacturer", "warehouse", "storage", "wholesaler", "supplier", "distributor", "industrial", "shipping", "freight", "b2b_transportation", "moving", "factory", "recycling", "printing_service" }, "warehouse"),
            (new[] { "apartment", "condominium", "senior_living", "residential", "housing" }, "apartment"),
            (new[] { "train_station", "bus_station", "airport", "terminal", "transit" }, "lobby"),
        };

        static readonly ConcurrentDictionary<string, string> known = new ConcurrentDictionary<string, string>();

        /// Kind for one listing category ("" if it says nothing about the building).
        public static string OfCategory(string category) => known.GetOrAdd(category, Find);

        static string Find(string c)
        {
            if (ignore.Contains(c)) return "";
            switch (c) { case WeedShop.LISTING: return WeedShop.KIND; case GunPawn.LISTING: return GunPawn.KIND; case Vulvalean.CATEGORY: return "mechanic"; }
            if (c.Contains("juice") || c.Contains("smoothie")) return "cafe";
            string[] words = c.Split('_');
            foreach (var (keys, kind) in table) foreach (string key in keys) if (Matches(c, words, key)) return kind;
            return "office";
        }

        /// A key with "_" matches anywhere; a word matches a whole word, or the start of one if it has 6 letters or more.
        static bool Matches(string c, string[] words, string key)
        {
            if (key.IndexOf('_') >= 0) return c.Contains(key);
            foreach (string w in words) if (w == key || key.Length >= 6 && w.StartsWith(key, StringComparison.Ordinal)) return true;
            return false;
        }

        /// Kind from the building's class alone ("" if the class says nothing).
        static string OfClass(string cls, double area)
        {
            switch (cls)
            {
                case "house": case "detached": case "semidetached_house": case "bungalow": case "terrace": case "cabin": case "farm": case "static_caravan": case "houseboat":
                    return "house";
                case "residential":
                    return area < 300.0 ? "house" : "apartment";
                case "apartments": case "dormitory":
                    return "apartment";
                case "garage": case "garages": case "carport":
                    return "garage";
                case "shed": case "hut": case "allotment_house":
                    return "shed";
                case "barn": case "stable": case "cowshed": case "farm_auxiliary": case "sty": case "chicken_coop":
                    return "barn";
                case "storage":
                    return "storage";
                case "greenhouse": case "glasshouse":
                    return "greenhouse";
                case "retail": case "commercial": case "kiosk":
                    return cls == "retail" ? "store" : "commercial";
                case "supermarket":
                    return "grocery";
                case "industrial": case "warehouse": case "manufacture": case "factory": case "hangar": case "storage_tank": case "service":
                    return "warehouse";
                case "office":
                    return "office";
                case "school": case "kindergarten": case "college": case "university": case "education":
                    return "school";
                case "hospital":
                    return "hospital";
                case "medical": case "clinic":
                    return "clinic";
                case "church": case "chapel": case "cathedral": case "religious": case "mosque": case "temple": case "synagogue": case "shrine": case "monastery":
                    return "church";
                case "hotel":
                    return "hotel";
                case "fire_station":
                    return "fire_station";
                case "police":
                    return "police";
                case "library":
                    return "library";
                case "sports_hall": case "sports_centre": case "stadium_building":
                    return "gym";
                case "entertainment": case "theatre": case "cinema":
                    return "theater";
                case "civic": case "government": case "public": case "post_office": case "courthouse": case "townhall":
                    return "office";
                case "train_station": case "transportation": case "bus_station":
                    return "lobby";
            }
            return "";
        }

        public static int Rank(string kind) { int k = Array.IndexOf(order, kind); return k >= 0 ? k : order.Length; }

        /// `categories`: of the places inside it.
        public static string Classify(string cls, List<Listing> listings, double area, double height)
        {
            string own = OfClass(cls, area);
            // Houses stay houses even with a home business registered there.
            if (own == "house" && residential.Contains(cls)) return "house";
            string best = "";
            if (listings != null)
                foreach (var p in listings) { string k = OfCategory(p.Category); if (k != "" && (best == "" || Rank(k) < Rank(best))) best = k; }
            if (best != "") return (own == "hospital" || own == "school" || own == "church" || own == "hotel") && Rank(own) < Rank(best) ? own : best;
            if (own == "commercial") return area < 1500 ? "commercial" : "warehouse";
            if (own != "") return own;
            // No class and no listing: guess from size and height.
            if (area < 45) return "garage";
            if (area < 260) return "house";
            if (area < 1200) return height >= 7.5 ? "apartment" : "commercial";
            return height >= 9 ? "office" : "warehouse";
        }
    }
}