"""Who wears the pieces of catalog_more.py, catalog_outer.py and catalog_gear.py: more slots for the themes of catalog.py, and new
themes. A theme says how likely each slot is filled and with which tags; `weight` is how often it turns up among zombies."""
from catalog import THEMES


def also(theme, **slots):
    THEMES[theme].update(slots)


also("winter", under=(0.4, "winter"), legs=(0.08, "winter"), arms=(0.04, "winter"))
also("casual", neck=(0.03, "party hippie"))
also("hunter", under=(0.4, "hunter"), legs=(0.15, "hunter"), arms=(0.04, "hunter"), face=(0.1, "hunter"), neck=(0.15, "hunter"))
also("farm", legs=(0.05, "farm"), back=(0.03, "farm"), under=(0.1, "farm"))
also("construction", legs=(0.15, "construction"), arms=(0.06, "construction"))
also("rock", arms=(0.3, "rock"), legs=(0.05, "rock"), neck=(0.1, "rock"), back=(0.04, "rock"))
also("biker", arms=(0.15, "biker"), legs=(0.3, "biker"), neck=(0.1, "biker"))
also("gym", arms=(0.25, "gym"), legs=(0.15, "gym"), back=(0.12, "gym"))
also("sport", arms=(0.15, "sport"), legs=(0.12, "sport"))
also("army", arms=(0.1, "army"), legs=(0.15, "army"), neck=(0.1, "army"), face=(0.12, "army"))
also("medical", hat=(0.2, "medical"), neck=(0.2, "medical"))
also("patient", neck=(0.1, "patient"), arms=(0.4, "patient"), face=(0.05, "patient"), legs=(0.08, "patient"))
also("home", under=(0.15, "home"), hat=(0.05, "home"), neck=(0.05, "home"))
also("undressed", under=(0.5, "home"))
also("hippie", outer=(0.2, "hippie"), hat=(0.25, "hippie"), back=(0.15, "hippie"), neck=(0.1, "hippie"), arms=(0.1, "hippie"))
also("formal", hat=(0.12, "formal"), neck=(0.15, "formal"), hands=(0.08, "formal"))
also("chef", hat=(0.6, "chef"))
also("prison", arms=(0.25, "prison"))
also("mechanic", outer=(0.15, "mechanic"), face=(0.1, "mechanic"))
also("mail", hat=(0.4, "mail"))
also("rain", hat=(0.3, "rain"))
also("ems", back=(0.2, "ems"), hat=(0.2, "ems"))
also("fire", back=(0.15, "fire"))
also("fisher", neck=(0.1, "fisher"))
also("golf", hat=(0.5, "golf"), hands=(0.3, "golf"))
also("wedding", hat=(0.6, "wedding"))
also("beach", neck=(0.08, "beach"))
also("student", arms=(0.05, "student"))
also("office", under=(0.1, "office"))
also("police", arms=(0.02, "police"), hands=(0.1, "police"))
also("sheriff", hands=(0.05, "police"))
also("ranger", outer=(0.3, "ranger"))
also("store", neck=(0.15, "store"), hat=(0.03, "casual"))

THEMES.update({
    # work and weather
    "snow": {"weight": 7, "under": (0.4, "snow winter"), "top": (1, "winter snow"), "bottom": (1, "snow"), "feet": (1, "snow"), "outer": (1, "snow"), "hat": (0.85, "snow"), "hands": (0.8, "snow"), "face": (0.35, "snow"), "neck": (0.35, "snow"), "legs": (0.1, "snow")},
    "lumberjack": {"weight": 3, "under": (0.3, "winter"), "top": (1, "lumberjack"), "bottom": (1, "farm work"), "feet": (1, "lumberjack"), "hat": (0.7, "lumberjack"), "hands": (0.4, "lumberjack"), "legs": (0.4, "lumberjack"), "outer": (0.15, "lumberjack"), "face": (0.05, "lumberjack")},
    "swat": {"weight": 1, "top": (1, "police plain"), "bottom": (1, "swat"), "feet": (1, "swat"), "outer": (0.95, "swat"), "hat": (0.9, "swat"), "hands": (0.9, "swat"), "arms": (0.4, "swat"), "legs": (0.5, "swat"), "face": (0.3, "swat"), "neck": (0.2, "swat")},
    "trooper": {"weight": 2, "top": (1, "trooper"), "bottom": (1, "trooper"), "feet": (1, "trooper"), "outer": (0.3, "trooper"), "hat": (0.7, "trooper"), "face": (0.25, "trooper")},
    "hazmat": {"weight": 1, "top": (1, "plain"), "bottom": (1, "casual"), "feet": (1, "hazmat"), "outer": (1, "hazmat"), "hat": (0.8, "hazmat"), "hands": (0.9, "hazmat"), "face": (0.6, "hazmat"), "back": (0.3, "hazmat")},
    "painter": {"weight": 1, "top": (1, "painter"), "bottom": (1, "painter"), "feet": (1, "work"), "face": (0.4, "painter"), "outer": (0.2, "painter")},
    "miner": {"weight": 1, "under": (0.4, "miner"), "top": (1, "work"), "bottom": (1, "work"), "feet": (1, "work"), "hat": (1, "miner"), "hands": (0.6, "work")},
    "lab": {"weight": 1, "top": (1, "office lab"), "bottom": (1, "office"), "feet": (1, "office"), "outer": (0.9, "lab"), "face": (0.6, "lab"), "hands": (0.4, "lab")},
    "butcher": {"weight": 1, "top": (1, "plain"), "bottom": (1, "work chef"), "feet": (1, "butcher"), "outer": (1, "butcher"), "hands": (0.7, "butcher"), "hat": (0.5, "butcher")},
    "pilot": {"weight": 1, "top": (1, "pilot"), "bottom": (1, "pilot"), "feet": (1, "pilot"), "outer": (0.5, "pilot"), "hat": (0.7, "pilot"), "hands": (0.1, "pilot"), "neck": (0.1, "pilot")},
    "sailor": {"weight": 1, "top": (1, "sailor"), "bottom": (1, "sailor"), "feet": (1, "sailor"), "hat": (0.8, "sailor"), "outer": (0.2, "sailor")},
    "judge": {"weight": 1, "top": (1, "formal"), "bottom": (1, "formal"), "feet": (1, "formal"), "outer": (1, "judge")},
    "clergy": {"weight": 1, "top": (1, "clergy"), "bottom": (1, "formal"), "feet": (1, "clergy"), "outer": (0.5, "clergy"), "neck": (0.3, "clergy")},
    "nun": {"weight": 1, "sex": "w", "top": (1, "nun"), "feet": (1, "clergy"), "hat": (0.95, "nun")},
    "amish": {"weight": 1, "top": (1, "amish"), "bottom": (1, "formal"), "feet": (0.9, "amish"), "outer": (0.3, "amish"), "hat": (0.7, "amish")},
    "homeless": {"weight": 2, "under": (0.5, "winter"), "top": (1, "winter work"), "bottom": (1, "casual home"), "feet": (0.8, "work home"), "outer": (0.9, "winter homeless farm"), "hat": (0.7, "winter homeless"), "hands": (0.5, "homeless"), "neck": (0.4, "winter"), "back": (0.4, "homeless tourist"), "arms": (0.05, "homeless"), "legs": (0.05, "homeless")},
    # games
    "hockey": {"weight": 3, "top": (1, "hockey"), "bottom": (1, "hockey"), "feet": (1, "hockey"), "hat": (0.85, "hockey"), "hands": (0.75, "hockey"), "legs": (0.5, "hockey"), "arms": (0.2, "hockey"), "face": (0.12, "hockey"), "neck": (0.2, "hockey"), "outer": (0.12, "hockey")},
    "football": {"weight": 3, "top": (1, "football"), "bottom": (1, "football"), "feet": (1, "football"), "hat": (0.7, "football"), "outer": (0.25, "football"), "arms": (0.3, "football"), "legs": (0.1, "football")},
    "baseball": {"weight": 2, "top": (1, "baseball"), "bottom": (1, "baseball"), "feet": (1, "baseball"), "hat": (0.9, "baseball"), "hands": (0.4, "baseball"), "outer": (0.12, "baseball"), "legs": (0.4, "baseball")},
    "soccer": {"weight": 2, "top": (1, "soccer"), "bottom": (1, "soccer"), "feet": (1, "soccer"), "legs": (0.8, "soccer")},
    "boxer": {"weight": 1, "top": (0.2, "gym"), "bottom": (1, "boxer"), "feet": (0.9, "boxer"), "hands": (0.8, "boxer"), "hat": (0.2, "boxer"), "outer": (0.2, "boxer")},
    "karate": {"weight": 1, "top": (1, "plain"), "bottom": (1, "karate"), "outer": (0.9, "karate"), "hat": (0.6, "karate"), "legs": (0.2, "karate")},
    "bike": {"weight": 2, "top": (1, "bike sport"), "bottom": (1, "bike"), "feet": (1, "bike"), "hat": (0.85, "bike"), "hands": (0.5, "bike"), "back": (0.2, "bike"), "arms": (0.15, "bike"), "legs": (0.1, "bike"), "face": (0.3, "summer")},
    "motocross": {"weight": 2, "top": (1, "motocross sport"), "bottom": (1, "motocross"), "feet": (1, "motocross"), "outer": (0.7, "motocross"), "hat": (0.85, "motocross"), "hands": (0.8, "motocross"), "legs": (0.5, "motocross"), "arms": (0.3, "motocross"), "neck": (0.2, "motocross"), "face": (0.2, "motocross"), "back": (0.1, "motocross")},
    "race": {"weight": 1, "top": (1, "race"), "bottom": (1, "work"), "feet": (1, "sport"), "hat": (0.6, "race"), "hands": (0.6, "biker"), "outer": (0.2, "race"), "neck": (0.2, "race")},
    "skate": {"weight": 2, "top": (1, "student rock"), "bottom": (1, "student"), "feet": (1, "skate"), "hat": (0.5, "skate"), "arms": (0.5, "skate"), "legs": (0.5, "skate")},
    "referee": {"weight": 1, "top": (1, "referee"), "bottom": (1, "formal"), "feet": (1, "sport"), "neck": (0.6, "referee"), "outer": (0.15, "referee"), "legs": (0.15, "referee"), "hat": (0.15, "referee")},
    "diver": {"weight": 1, "top": (1, "diver"), "feet": (0.2, "beach"), "hat": (0.5, "diver"), "face": (0.6, "diver"), "back": (0.5, "diver")},
    # a day with a program
    "party": {"weight": 5, "top": (1, "party"), "bottom": (1, "party"), "feet": (0.9, "party"), "outer": (0.3, "party"), "hat": (0.35, "party"), "face": (0.2, "party"), "neck": (0.3, "party"), "arms": (0.1, "party"), "back": (0.08, "party"), "hands": (0.08, "party")},
    "holiday": {"weight": 2, "top": (1, "holiday"), "bottom": (1, "casual"), "feet": (1, "casual winter"), "hat": (0.4, "holiday"), "neck": (0.2, "holiday"), "outer": (0.1, "holiday")},
    "scout": {"weight": 1, "top": (1, "scout"), "bottom": (1, "scout"), "feet": (1, "tourist"), "hat": (0.5, "scout"), "legs": (0.4, "scout"), "back": (0.3, "tourist")},
    "band": {"weight": 1, "top": (1, "plain"), "bottom": (1, "band"), "feet": (1, "band"), "outer": (1, "band"), "hat": (0.5, "band"), "hands": (0.6, "band"), "legs": (0.4, "band")},
    "graduate": {"weight": 1, "top": (1, "office formal"), "bottom": (1, "office"), "feet": (1, "formal"), "outer": (1, "graduate"), "hat": (0.8, "graduate"), "neck": (0.3, "graduate")},
    "kilt": {"weight": 1, "top": (1, "formal rock"), "bottom": (1, "kilt"), "feet": (1, "work"), "legs": (0.6, "kilt"), "hat": (0.2, "casual")},
    # dressed up
    "clown": {"weight": 2, "top": (1, "clown plain"), "bottom": (1, "clown"), "feet": (1, "clown"), "outer": (0.6, "clown"), "face": (0.8, "clown"), "neck": (0.5, "clown"), "hat": (0.3, "clown")},
    "mime": {"weight": 1, "top": (1, "mime"), "bottom": (1, "formal"), "feet": (1, "formal"), "hands": (0.9, "mime"), "hat": (0.5, "mime")},
    "circus": {"weight": 1, "top": (1, "circus"), "bottom": (1, "circus"), "feet": (1, "circus"), "outer": (0.8, "circus"), "hat": (0.8, "circus"), "neck": (0.5, "circus")},
    "mascot": {"weight": 2, "top": (1, "plain"), "bottom": (1, "gym"), "feet": (1, "sport"), "outer": (1, "mascot"), "hat": (0.7, "mascot"), "hands": (0.4, "mascot")},
    "santa": {"weight": 1, "top": (1, "plain"), "bottom": (1, "winter"), "feet": (1, "santa"), "outer": (1, "santa"), "hat": (0.9, "santa"), "face": (0.8, "santa")},
    "elf": {"weight": 1, "top": (1, "plain"), "bottom": (1, "gym"), "feet": (1, "elf"), "outer": (1, "elf"), "hat": (0.9, "elf")},
    "hero": {"weight": 1, "top": (1, "hero"), "feet": (1, "hero"), "hat": (0.4, "hero"), "neck": (0.8, "hero")},
    "pirate": {"weight": 1, "top": (1, "pirate"), "bottom": (1, "pirate"), "feet": (1, "pirate"), "outer": (0.5, "pirate"), "hat": (0.9, "pirate"), "face": (0.4, "pirate")},
    "wizard": {"weight": 1, "top": (1, "plain"), "bottom": (1, "home"), "feet": (1, "home renfaire"), "outer": (1, "wizard"), "hat": (0.9, "wizard"), "face": (0.4, "wizard")},
    "witch": {"weight": 1, "sex": "w", "under": (0.6, "witch"), "top": (1, "witch"), "feet": (1, "rock"), "hat": (0.9, "witch"), "arms": (0.2, "witch")},
    "reaper": {"weight": 1, "top": (1, "plain"), "bottom": (1, "rock"), "feet": (1, "rock"), "outer": (1, "reaper"), "hat": (1, "reaper")},
    "monk": {"weight": 1, "top": (1, "plain"), "bottom": (1, "home"), "feet": (1, "monk"), "outer": (1, "monk"), "hat": (0.7, "monk")},
    "cult": {"weight": 1, "top": (1, "plain"), "bottom": (1, "casual"), "feet": (1, "casual"), "outer": (1, "cult"), "hat": (0.9, "cult")},
    "costume": {"weight": 3, "top": (1, "costume"), "bottom": (1, "costume rock"), "feet": (1, "casual"), "outer": (0.3, "costume"), "hat": (0.5, "costume"), "face": (0.4, "costume"), "neck": (0.2, "costume"), "back": (0.15, "costume"), "hands": (0.15, "costume")},
    "knight": {"weight": 1, "top": (1, "knight"), "bottom": (1, "knight"), "feet": (1, "knight"), "outer": (0.9, "knight"), "hat": (0.8, "knight"), "hands": (0.7, "knight"), "arms": (0.7, "knight"), "legs": (0.7, "knight"), "neck": (0.25, "knight")},
    "renfaire": {"weight": 2, "top": (1, "renfaire"), "bottom": (1, "renfaire"), "feet": (1, "renfaire"), "outer": (0.4, "renfaire"), "hat": (0.4, "renfaire"), "arms": (0.4, "renfaire"), "legs": (0.15, "renfaire"), "neck": (0.35, "renfaire"), "back": (0.15, "renfaire")},
    "viking": {"weight": 1, "top": (1, "viking"), "bottom": (1, "viking renfaire"), "feet": (1, "viking"), "outer": (0.8, "viking"), "hat": (0.9, "viking"), "arms": (0.6, "viking"), "legs": (0.5, "viking"), "neck": (0.3, "viking"), "face": (0.3, "viking")},
    "gladiator": {"weight": 1, "top": (0.5, "knight"), "bottom": (1, "gladiator"), "feet": (1, "gladiator"), "outer": (0.8, "gladiator"), "arms": (0.8, "gladiator"), "legs": (0.8, "gladiator"), "neck": (0.2, "gladiator")},
    "raider": {"weight": 2, "top": (1, "rock work"), "bottom": (1, "rock work"), "feet": (1, "biker work"), "outer": (0.8, "raider"), "hat": (0.5, "raider"), "hands": (0.5, "raider"), "arms": (0.7, "raider"), "legs": (0.7, "raider"), "neck": (0.4, "raider"), "face": (0.4, "raider"), "back": (0.3, "raider")},
})
