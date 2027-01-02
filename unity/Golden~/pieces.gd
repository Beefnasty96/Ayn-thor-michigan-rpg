extends SceneTree
## How every ordinary design of furniture is drawn, three times each, as sums over its corners, for FurnishTests.cs. See golden.ps1.

const KINDS := ["bag","beam_seat","bed","big_boiler","bin","board","boiler","booth","breakers","briefcase","bunk_bed","canning","carton","case","chair","chest","coats","computer","cooler","copier","crate","darts","dehumidifier","desk","deskset","desktray","dishwasher","drafting","easel","filebox","floorthing","foosball","fridge","frontdesk","furnace","gadget","garment_rack","genset","guest_chair","hall_tree","ho_counter","ho_fire","ho_keys","hood","hp_laundrycart","jars","keg","lamp","lectern","litrack","loose_mattress","meeting_table","mk_kit","octopus","office_cart","office_chair","oven_box","overhead","partition","pedestal_sink","piano","picture","pingpong","plant","plotter","pool","poster","pressure","printer","rack","recycler","rug","safe","server_rack","shredder","sofa","softener","stove","suitcase","sump","swivel","table","tall_clock","time_clock","toilet","tote","treadmill","tub","tub_sink","tv","vending","wall_shelf","wallbox","washer","weights","wheelie","wine","workdesk","worktop","sc_dumbbells","sc_benchpress","hp_ballrack","hp_linencart","mf_mirror","mf_arcade","mf_claw","ho_bar","ho_table","gp_bikes","ml_drums","ml_guitars"]
func _sum(b: PackedVector3Array) -> float:
	var s := 0.0
	for i in b.size():
		s += (b[i].x * 1.1 + b[i].y * 1.7 + b[i].z * 2.3) * (i % 13 + 1)
	return s
func _buf(b: FurnitureKit.Buf) -> Array:
	var c := 0.0
	var u := 0.0
	var t := 0.0
	for i in b.c.size():
		c += (b.c[i].r + 2.0 * b.c[i].g + 3.0 * b.c[i].b + 5.0 * b.c[i].a) * (i % 13 + 1)
		u += (b.uv[i].x + 3.0 * b.uv[i].y) * (i % 13 + 1)
	for i in b.idx.size():
		t += b.idx[i] * (i % 13 + 1)
	return [b.v.size(), b.idx.size(), _sum(b.v), _sum(b.n), c, u, t]
func _init() -> void:
	var tools: GDScript = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var out := PackedByteArray()
	var many := 0
	var r := RandomNumberGenerator.new()
	var t0 := Time.get_ticks_msec()
	for d: Dictionary in FurnitureCatalog.all():
		if not d.k in KINDS or String(d.id).begins_with("c_") or String(d.id).begins_with("bq_") or String(d.id).begins_with("ts_") or String(d.id).begins_with("s_"):
			continue
		for q in 3:
			r.seed = hash([d.id, q])
			var style: String = FurnitureStyles.pick(r, FurnitureStyles.HOUSEHOLDS if q < 2 and not String(d.id).begins_with("o_") else FurnitureStyles.OFFICES)
			var size := FurnitureCatalog.size(r, d)
			var l := FurnitureCatalog.look(r, d, style)
			if String(d.k).begins_with("ho_"):
				l["site"] = {"n": "Pine Lodge 7"}
				l["theme"] = q
			var m := StorageMaker.new()
			m.make(d, size, l, Transform3D(Basis(Vector3.UP, 0.7 * q), Vector3(10 + q, 2, 5)), 1000 + q)
			many += 1
			tools.put(out, PackedFloat32Array([hash(d.id) % 65536, q, size.x, size.y, size.z] + _buf(m.main) + _buf(m.fine) + _buf(m.shadow) + [m.solid.size(), _sum(m.solid), m.containers.size(), m.things.size(), m.rng.state % 1000000]))
	tools.save(out, "pieces.bytes")
	print("GOLDEN pieces ok, ", many)
	quit()
