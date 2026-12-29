class_name Books
extends RefCounted
## Everything there is to read: novels, picture books, magazines and comics, each with a title, a cover and what it does to
## boredom and sadness. They are written down in tools/books/*.txt; tools/make_books.py makes data/books.json, the covers
## to look at (data/covers.bin) and the small ones that lie about in the world (the layers BOOKS_* of WeedSkins).
## An item says which one it is with "book": its id. Without that (from an older game) it is always the same one for its look.

const FORMATS := ["book", "paperback", "picture_book", "magazine", "comic"]
## What each is called, the part of its effect that counts, and width, height (lying: depth) in meters.
const KINDS := {
	"book": ["Hardcover", 1.15, 0.15, 0.22], "paperback": ["Paperback", 1.0, 0.11, 0.17], "picture_book": ["Picture book", 0.6, 0.22, 0.26],
	"magazine": ["Magazine", 0.6, 0.21, 0.28], "comic": ["Comic", 0.55, 0.168, 0.258]}
const GENRES := {"hero": "superhero", "kids": "children's", "funny": "funny", "horror": "horror", "space": "space", "fantasy": "fantasy", "war": "war", "crime": "crime", "western": "western", "romance": "romance",
	"thriller": "thriller", "comedy": "comedy", "scifi": "science fiction", "classic": "classic", "history": "history", "reference": "how-to", "gossip": "gossip", "nature": "nature", "sad": "tearjerker", "memoir": "memoir",
	"cookbook": "cooking", "puzzle": "puzzles", "selfhelp": "self-help", "sports": "sports", "business": "business", "law": "law", "poetry": "poetry"}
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


## One of a format. likes: genre -> how much more often, for a place with a taste of its own.
static func pick(format: String, rng: RandomNumberGenerator, likes := {}) -> String:
	load_all()
	if format == "school_book":
		format = "book"
		likes = {"": 0.0}
		for g: String in SCHOOL:
			likes[g] = 1.0
	var list: Array = _pool[format]
	var other: float = likes.get("", 1.0)
	var sum := 0.0
	for k: int in list:
		sum += float(likes.get(all[k].g, other))
	var x := rng.randf() * sum
	for k: int in list:
		x -= float(likes.get(all[k].g, other))
		if x < 0.0:
			return all[k].id
	return all[list[-1]].id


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
	return minf(60.0 + 4.5 * pow(float(b.p), 0.75), 1200.0)


## [boredom, sadness] less from reading it for the first time. Below 0 there is more of it afterwards.
static func effect(id: String) -> Array:
	var b := get_book(id)
	var k: float = KINDS[b.f][1]
	return [float(b.fun) * k, float(b.joy) * k]


# ------------------------------------------------------------------ in words

static func title(it: Dictionary) -> String:
	return full_title(of(it))


static func full_title(b: Dictionary) -> String:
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
	return "%s, %s, %d pages, %s.   %s" % [kind(b), b.by, int(b.p), say_secs(secs(b.id) * (1.0 - float(mind.at.get(b.id, 0.0)))), say_effect(mind.effect(b.id))]


static func kind(b: Dictionary) -> String:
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
	return Color.from_hsv(float(h & 0xFF) / 255.0, 0.45, 0.22 + float((h >> 8) & 0xFF) / 255.0 * 0.25)


static func thick(id: String) -> float:
	var b := get_book(id)
	match b.f:
		"comic": return 0.004
		"magazine": return 0.006
		"picture_book": return 0.012
		"book": return 0.012 + float(b.p) * 0.000055
	return 0.004 + float(b.p) * 0.00006
