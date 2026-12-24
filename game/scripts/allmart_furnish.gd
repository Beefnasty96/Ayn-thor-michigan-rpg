class_name AllMartFurnish
extends McFatFurnish
## The rooms of an All-Mart, a Weijer or a Speedball. The sales floor and the stock room come as finished blocks from
## AllMartFloor; the crew's room, the office, the cooler and the restrooms are arranged like McFatface's.


func furnish(e: Dictionary) -> Array:
	if e.has("pieces"):
		s = e.room
		return e.pieces
	return super(e)


func _taste(e: Dictionary) -> Dictionary:
	_store = {"style": int(e.home) % 4, "seed": e.home, "front": 0, "lane": Vector2.ZERO, "restrooms": [], "share": true}
	return company(e.home, "restaurant")


func _fill(e: Dictionary) -> void:
	match String(e.use):
		"am_crew":
			_crew_room()
			_add("vending", 1.0)
			_add("vending", 0.7)
			if s.area > 30.0:
				_table(["breaktable"], "stackchair", 0.38, "tableset", _anywhere())
		"am_back":
			_stock_room()
			_add_all([["am_coolerrack", 0.7], ["mf_boxes", 0.8], ["mf_milk", 0.6], ["janitorsmall", 0.6]])
		"am_restroom":
			_restroom()
			_add("mf_stall", 1.0, "corner")
			_add("mf_stall", 0.8)
		"am_cooler":
			for _n in clampi(int(s.area / 5.0), 2, 9):
				_add("am_coolerrack", 1.0)
			_add_all([["mf_milk", 1.0], ["mf_boxes", 0.9], ["mf_milk", 0.6]])
		_: _manager()
