class_name Books
extends RefCounted
## Everything there is to read: novels, picture books, magazines, comics, old newspapers and rare books that teach a skill, each with a title, a cover and what it does to
## boredom and sadness. They are written down in tools/books/*.txt; tools/make_books.py makes data/books.json, the covers
## to look at (data/covers.bin) and the small ones that lie about in the world (the layers BOOKS_* of WeedSkins).
## An item says which one it is with "book": its id. Without that (from an older game) it is always the same one for its look.

const FORMATS := ["book", "paperback", "picture_book", "magazine", "comic", "newspaper", "manual"]
## What each is called, the part of its effect that counts, and width, height (lying: depth) in meters.
const KINDS := {
	"book": ["Hardcover", 1.15, 0.15, 0.22], "paperback": ["Paperback", 1.0, 0.11, 0.17], "picture_book": ["Picture book", 0.6, 0.22, 0.26],
	"magazine": ["Magazine", 0.6, 0.21, 0.28], "comic": ["Comic", 0.55, 0.168, 0.258],
	"newspaper": ["Newspaper", 0.55, 0.28, 0.21], "manual": ["Skill book", 0.5, 0.18, 0.24]}
## Of a book that teaches a skill, by its volume: what level it takes to understand it, and from what level on it has nothing new.
## Read to the end for the first time it raises the skill by a level.
const VOLUMES := {1: [0, 3], 2: [2, 6], 3: [5, 10]}
const LOCAL := 70.0                  ## kilometers: how far a newspaper is read
const GENRES := {"hero": "superhero", "kids": "children's", "funny": "funny", "horror": "horror", "space": "space", "fantasy": "fantasy", "war": "war", "crime": "crime", "western": "western", "romance": "romance",
	"thriller": "thriller", "comedy": "comedy", "scifi": "science fiction", "classic": "classic", "history": "history", "reference": "how-to", "gossip": "gossip", "nature": "nature", "sad": "tearjerker", "memoir": "memoir",
	"cookbook": "cooking", "puzzle": "puzzles", "selfhelp": "self-help", "sports": "sports", "business": "business", "law": "law", "poetry": "poetry", "news": "news", "skill": "skill"}
const ROWS := ["books", "paperbacks", "magazines", "picture_books"]      ## in ItemKinds.GOODS
const SCHOOL := ["reference", "history", "classic", "nature", "poetry"]
## A layer of small covers: so many across and down, each so many of its 256 pixels.
const ACROSS := 9
const DOWN := 6
const CELL := Vector2(28, 40)

static var all: Array = []           ## as in books.json
static var mind := Mood.new()        ## of the player: what they have read
static var _by := {}                 ## id -> its number
static var _pool := {}               ## format -> numbers
static var _covers := {}             ## id -> Texture2D, the last few


static func load_all() -> void:
	if not all.is_empty():
		return
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/books.json"))
	var pool := {}
	for f: String in FORMATS:
		pool[f] = []
	for k in list.size():
		_by[list[k].id] = k
		pool[list[k].f].append(k)
	_pool = pool
	all = list


## Can this be read?
static func is_a(it: Dictionary) -> bool:
	return it.id in FORMATS or it.id == "school_book"


## A handful of books that are one thing until somebody goes through them.
static func pile(it: Dictionary) -> bool:
	return it.id == "few_books"


static func has(id: String) -> bool:
	load_all()
	return _by.has(id)


static func number(id: String) -> int:
	load_all()
	return _by.get(id, 0)


## What is known about a book: {"id", "n", "by", "f", "g", "joy", "fun", "p", "x", "s", "no"}.
static func get_book(id: String) -> Dictionary:
	return all[number(id)]


static func id_of(it: Dictionary) -> String:
	if not it.has("book") or not has(it.book):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([it.id, int(it.get("v", 0))])
		it["book"] = pick(it.id, rng)
	return it.book


static func of(it: Dictionary) -> Dictionary:
	return get_book(id_of(it))


## One of a format. likes: genre (or the id of a skill) -> how much more often, for a place with a taste of its own; "" is for all others,
## "at" where that place is, in kilometers: people read the paper of their own town.
static func pick(format: String, rng: RandomNumberGenerator, likes := {}) -> String:
	load_all()
	if format == "school_book":
		format = "book"
		likes = {"": 0.0}
		for g: String in SCHOOL:
			likes[g] = 1.0
	var list: Array = _pool[format]
	var sum := 0.0
	for k: int in list:
		sum += _odds(all[k], likes)
	var x := rng.randf() * sum
	for k: int in list:
		x -= _odds(all[k], likes)
		if x < 0.0:
			return all[k].id
	return all[list[-1]].id


static func _odds(b: Dictionary, likes: Dictionary) -> float:
	match b.f:
		"newspaper":
			if not likes.has("at"):
				return 1.0
			return 0.06 + exp(-pow((likes.at as Vector2).distance_to(Vector2(b.w[0], b.w[1])) / LOCAL, 2.0))
		"manual":
			# (What the game has no such skill for yet stays out of it. The higher, the rarer.)
			return float(likes.get(b.skill, likes.get("", 1.0))) * [1.0, 0.8, 0.45][int(b.vol) - 1] if Skills.LIST.has(b.skill) else 0.0
	return float(likes.get(b.g, likes.get("", 1.0)))


## Where somebody is who has something with this key (of a container, a car), in kilometers, or INF: they all begin with their tile.
static func place(key: String) -> Vector2:
	var p := key.split("_")
	return Vector2(int(p[0]) + 0.5, int(p[1]) + 0.5) if p.size() > 1 and p[0].is_valid_int() and p[1].left(3).is_valid_int() else Vector2.INF


## Gives everything to read in a list that has no title yet one. The same for the same seed.
static func name_all(list: Array, seed_: int, likes := {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for it: Dictionary in list:
		if is_a(it) and not it.has("book"):
			it["book"] = pick(it.id, rng, likes)


## The issues of a series, in order.
static func series(name_: String) -> Array:
	load_all()
	return (_pool.comic as Array).filter(func(k): return all[k].s == name_).map(func(k): return all[k].id)


## What a handful of books turns out to be.
static func open_pile(it: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([it.get("v", 0), it.get("of", {}).get("r", 0), it.get("of", {}).get("n", 0), "pile"])
	var out := []
	var left: float = Items.info(it.id).lb
	while left > 0.4:
		var id: String = ["book", "book", "paperback", "picture_book"][rng.randi() % 4] if left > 1.4 else "paperback"
		out.append(Items.make(id, {"v": rng.randi() % 8}))
		left -= Items.info(id).lb
	name_all(out, rng.seed + 1)
	return out


# ------------------------------------------------------------------ reading

## Seconds it takes from cover to cover.
static func secs(id: String) -> float:
	var b := get_book(id)
	match b.f:
		"comic": return 90.0
		"picture_book": return 45.0
		"magazine": return 120.0
		"newspaper": return 75.0
		"manual": return [420.0, 660.0, 900.0][int(b.vol) - 1]
	return minf(60.0 + 4.5 * pow(float(b.p), 0.75), 1200.0)


## [boredom, sadness] less from reading it for the first time. Below 0 there is more of it afterwards.
static func effect(id: String) -> Array:
	var b := get_book(id)
	var k: float = KINDS[b.f][1]
	return [float(b.fun) * k, float(b.joy) * k]


# ------------------------------------------------------------------ skills

## Why this book is too hard for somebody, or "".
static func too_hard(id: String, skills: Skills) -> String:
	var b := get_book(id)
	if b.f != "manual" or not Skills.LIST.has(b.skill) or skills.level(b.skill) >= int(VOLUMES[int(b.vol)][0]):
		return ""
	return "You don't understand a word of it yet. It takes %s %d." % [String(Skills.LIST[b.skill].name).to_lower(), int(VOLUMES[int(b.vol)][0])]


## Would they learn something from it?
static func teaches(id: String, skills: Skills) -> bool:
	var b := get_book(id)
	return b.f == "manual" and Skills.LIST.has(b.skill) and not mind.read.has(id) and skills.level(b.skill) < int(VOLUMES[int(b.vol)][1]) and too_hard(id, skills) == ""


static func say_skill(b: Dictionary) -> String:
	var v: Array = VOLUMES[int(b.vol)]
	return "%s, volume %d of 3. %s" % [Skills.LIST[b.skill].name if Skills.LIST.has(b.skill) else String(b.skill).capitalize(), int(b.vol),
		"You have learned what is in it." if mind.read.has(b.id) else "Read it all to go up a level. For levels %d to %d." % [v[0], int(v[1]) - 1]]


# ------------------------------------------------------------------ in words

static func title(it: Dictionary) -> String:
	return full_title(of(it))


static func full_title(b: Dictionary) -> String:
	if b.f == "newspaper":
		return "%s, %s" % [b.by, b.day]
	return "%s #%d: %s" % [b.s, int(b.no), b.n] if b.has("s") else b.n


## "Hardcover, 342 pages", or how far somebody is.
static func note(it: Dictionary) -> String:
	var id := id_of(it)
	if mind.at.has(id):
		return "page %d of %d" % [page(id, mind.at[id]), int(get_book(id).p)]
	if mind.read.has(id):
		return "read"
	return String(KINDS[get_book(id).f][0]).to_lower()


static func page(id: String, share: float) -> int:
	var p := int(get_book(id).p)
	return clampi(int(share * p) + 1, 1, p)


## "A romance by Marguerite Dunnaway, 342 pages, 7 min."
static func about(it: Dictionary) -> String:
	var b := of(it)
	if b.f == "newspaper":
		return "\"%s\"   %s" % [b.n, say_effect(mind.effect(b.id))]
	if b.f == "manual":
		return "%s   %s." % [say_skill(b), say_secs(secs(b.id) * (1.0 - float(mind.at.get(b.id, 0.0))))]
	return "%s, %s, %d pages, %s.   %s" % [kind(b), b.by, int(b.p), say_secs(secs(b.id) * (1.0 - float(mind.at.get(b.id, 0.0)))), say_effect(mind.effect(b.id))]


static func kind(b: Dictionary) -> String:
	if b.f in ["newspaper", "manual"]:
		return KINDS[b.f][0]
	return "%s (%s)" % [KINDS[b.f][0], GENRES.get(b.g, b.g)]


static func say_secs(s: float) -> String:
	return "%d s" % (ceili(s / 5.0) * 5) if s < 90.0 else "%d min" % roundi(s / 60.0)


## "Boredom -34, sadness -18"
static func say_effect(e: Array) -> String:
	return "Boredom %s, sadness %s" % [_signed(-e[0]), _signed(-e[1])]


static func _signed(x: float) -> String:
	var n := roundi(x)
	return "+%d" % n if n > 0 else str(n)


# ------------------------------------------------------------------ covers

static func cover(id: String) -> Texture2D:
	if not _covers.has(id):
		if _covers.size() > 12:
			_covers.clear()
		var at: Array = get_book(id).at
		var f := FileAccess.open("res://data/covers.bin", FileAccess.READ)
		f.seek(int(at[0]))
		var im := Image.new()
		im.load_webp_from_buffer(f.get_buffer(int(at[1])))
		im.generate_mipmaps()
		_covers[id] = ImageTexture.create_from_image(im)
	return _covers[id]


## The small cover: [layer of WeedSkins, its part of that as x and y from the top left, 0 to 1].
static func small(id: String) -> Array:
	var n := number(id)
	var q := n % (ACROSS * DOWN)
	@warning_ignore("integer_division")
	var cell := Vector2(q % ACROSS, q / ACROSS) * CELL
	@warning_ignore("integer_division")
	return [WeedSkins.BOOKS_0 + n / (ACROSS * DOWN), Rect2((cell + Vector2(0.5, 0.5)) / 256.0, (CELL - Vector2.ONE) / 256.0)]


## What the covers are bound in, for the back and the edges: something dark that goes with it.
static func binding(id: String) -> Color:
	var h := hash(id)
	if get_book(id).f == "newspaper":
		return Color(0.80, 0.77, 0.68)
	return Color.from_hsv(float(h & 0xFF) / 255.0, 0.45, 0.22 + float((h >> 8) & 0xFF) / 255.0 * 0.25)


static func thick(id: String) -> float:
	var b := get_book(id)
	match b.f:
		"comic": return 0.004
		"magazine": return 0.006
		"newspaper": return 0.014
		"manual": return 0.022
		"picture_book": return 0.012
		"book": return 0.012 + float(b.p) * 0.000055
	return 0.004 + float(b.p) * 0.00006
