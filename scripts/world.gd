extends Node3D
## Chunked city block streamer.
## One chunk = CHUNK_SIZE x CHUNK_SIZE metres. Roads run along chunk borders,
## so a grid of streets emerges across chunks. Chunks are built from a seeded
## RNG, so the same coordinates always produce the same block.

const CHUNK_SIZE := 100.0
const LOAD_RADIUS := 1        # 3x3 chunks kept alive around the player
const UNLOAD_RADIUS := 2
const SIDEWALK_INSET := 8.0
const MAX_LOADS_PER_FRAME := 1

var chunks := {}              # Vector2i -> Node3D
var center := Vector2i(99999, 99999)
var loads_total := 0
var unloads_total := 0
var last_loaded_frame := -1

var _queue: Array = []
var _mats := {}
var _ground_body: StaticBody3D

func _ready() -> void:
	_make_materials()
	_make_ground()

func _make_materials() -> void:
	_mats["asphalt"] = _mat(Color(0.13, 0.13, 0.15), 0.9)
	_mats["sidewalk"] = _mat(Color(0.42, 0.42, 0.44), 0.85)
	_mats["line"] = _mat(Color(0.85, 0.78, 0.35), 0.6)
	var building_colors := [
		Color(0.30, 0.34, 0.40), Color(0.46, 0.36, 0.30),
		Color(0.24, 0.28, 0.32), Color(0.52, 0.47, 0.41),
		Color(0.36, 0.40, 0.34),
	]
	for i in building_colors.size():
		_mats["b%d" % i] = _mat(building_colors[i], 0.75)
	_mats["pole"] = _mat(Color(0.42, 0.43, 0.46), 0.4)
	_mats["curb"] = _mat(Color(0.58, 0.58, 0.60), 0.7)
	_mats["glass"] = _mat(Color(0.10, 0.13, 0.18), 0.25)
	var lamp := _mat(Color(1.0, 0.92, 0.7), 0.3)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.9, 0.6)
	lamp.emission_energy_multiplier = 0.8
	_mats["lamp"] = lamp
	_mats["package"] = _mat(Color(1.0, 0.75, 0.1), 0.3)
	_mats["dropoff"] = _mat(Color(0.2, 0.95, 0.55), 0.3)

func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _make_ground() -> void:
	# One huge collision floor: chunks only add visuals, so walking never
	# depends on which chunk happens to be loaded.
	_ground_body = StaticBody3D.new()
	_ground_body.name = "GroundBody"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20000, 2, 20000)
	shape.shape = box
	shape.position = Vector3(0, -1.0, 0)
	_ground_body.add_child(shape)
	add_child(_ground_body)

func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK_SIZE), floori(p.z / CHUNK_SIZE))

func chunk_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CHUNK_SIZE, 0.0, (c.y + 0.5) * CHUNK_SIZE)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var c := chunk_of(player.global_position)
	if c != center:
		center = c
		_rebuild_queue()
		_drop_far_chunks()
	if not _queue.is_empty():
		var budget := MAX_LOADS_PER_FRAME
		while budget > 0 and not _queue.is_empty():
			var next = _queue.pop_front()
			if not chunks.has(next):
				_load_chunk(next)
				loads_total += 1
				budget -= 1
				last_loaded_frame = Engine.get_process_frames()

func _rebuild_queue() -> void:
	_queue.clear()
	for dx in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for dz in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			var c := Vector2i(center.x + dx, center.y + dz)
			if not chunks.has(c):
				_queue.append(c)
	# nearest first so the block under the player appears immediately
	_queue.sort_custom(func(a, b):
		return chunk_center(a).distance_squared_to(chunk_center(center)) < chunk_center(b).distance_squared_to(chunk_center(center)))

func _drop_far_chunks() -> void:
	var drop: Array = []
	for c in chunks.keys():
		if absi(c.x - center.x) > UNLOAD_RADIUS or absi(c.y - center.y) > UNLOAD_RADIUS:
			drop.append(c)
	for c in drop:
		var n: Node3D = chunks[c]
		chunks.erase(c)
		n.queue_free()
		unloads_total += 1

func _load_chunk(c: Vector2i) -> void:
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [c.x, c.y]
	root.position = Vector3(c.x * CHUNK_SIZE, 0, c.y * CHUNK_SIZE)
	chunks[c] = root
	add_child(root)
	_build_block(root, c)

func _build_block(root: Node3D, c: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 73856093) ^ int(c.y * 19349663) ^ 0x5f3759df

	# asphalt pad for the chunk
	var pad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(CHUNK_SIZE, CHUNK_SIZE)
	pad.mesh = plane
	pad.material_override = _mats["asphalt"]
	pad.position = Vector3(CHUNK_SIZE * 0.5, 0.0, CHUNK_SIZE * 0.5)
	root.add_child(pad)

	# dashed centre lines down both streets (streets run on the chunk borders)
	for axis in 2:
		var t := 0.0
		while t < CHUNK_SIZE:
			var dash := MeshInstance3D.new()
			var db := BoxMesh.new()
			db.size = Vector3(3.2, 0.02, 0.32) if axis == 0 else Vector3(0.32, 0.02, 3.2)
			dash.mesh = db
			dash.material_override = _mats["line"]
			dash.position = Vector3(t + 1.6, 0.03, 0.0) if axis == 0 else Vector3(0.0, 0.03, t + 1.6)
			root.add_child(dash)
			t += 8.0

	# raised sidewalk block that fills the middle of the chunk
	var walk_w := CHUNK_SIZE - SIDEWALK_INSET * 2.0
	var walk := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(walk_w, 0.16, walk_w)
	walk.mesh = wb
	walk.material_override = _mats["sidewalk"]
	walk.position = Vector3(CHUNK_SIZE * 0.5, 0.08, CHUNK_SIZE * 0.5)
	root.add_child(walk)

	# curb ring so the pavement edge reads clearly from the street
	for i in 4:
		var curb := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(walk_w, 0.22, 0.6) if i < 2 else Vector3(0.6, 0.22, walk_w)
		curb.mesh = cb
		curb.material_override = _mats["curb"]
		var e := SIDEWALK_INSET + 0.3
		curb.position = Vector3(CHUNK_SIZE * 0.5, 0.11, e) if i == 0 else Vector3(CHUNK_SIZE * 0.5, 0.11, CHUNK_SIZE - e) if i == 1 else Vector3(e, 0.11, CHUNK_SIZE * 0.5) if i == 2 else Vector3(CHUNK_SIZE - e, 0.11, CHUNK_SIZE * 0.5)
		root.add_child(curb)

	# buildings on the pavement, with floor bands so they do not read as blank boxes
	var count := 3 + (absi(c.x * 3 + c.y * 7) % 2)
	for i in count:
		var w := rng.randf_range(12.0, 26.0)
		var d := rng.randf_range(12.0, 26.0)
		var h := rng.randf_range(12.0, 46.0)
		var px := rng.randf_range(SIDEWALK_INSET + w * 0.5 + 1.5, CHUNK_SIZE - SIDEWALK_INSET - w * 0.5 - 1.5)
		var pz := rng.randf_range(SIDEWALK_INSET + d * 0.5 + 1.5, CHUNK_SIZE - SIDEWALK_INSET - d * 0.5 - 1.5)
		var body := StaticBody3D.new()
		body.position = Vector3(px, h * 0.5, pz)
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, d)
		mesh.mesh = bm
		mesh.material_override = _mats["b%d" % rng.randi_range(0, 4)]
		body.add_child(mesh)
		var floors := int(h / 4.5)
		for f in floors:
			var band := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(w + 0.12, 1.7, d + 0.12)
			band.mesh = bb
			band.material_override = _mats["glass"]
			band.position = Vector3(0, -h * 0.5 + 2.6 + f * 4.5, 0)
			if band.position.y > h * 0.5 - 1.4:
				break
			body.add_child(band)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(w, h, d)
		cs.shape = bs
		body.add_child(cs)
		root.add_child(body)

	# street furniture: planters, crates and bollards on the pavement
	_mats["planter"] = _mat(Color(0.20, 0.32, 0.22), 0.9)
	_mats["crate"] = _mat(Color(0.48, 0.34, 0.20), 0.9)
	_mats["bollard"] = _mat(Color(0.70, 0.70, 0.72), 0.6)
	for i in 6:
		var prop := MeshInstance3D.new()
		var pm := BoxMesh.new()
		var kind := rng.randi_range(0, 2)
		if kind == 0:
			pm.size = Vector3(1.6, 0.9, 1.6)
			prop.material_override = _mats["planter"]
			prop.position = Vector3(rng.randf_range(SIDEWALK_INSET + 3.0, CHUNK_SIZE - SIDEWALK_INSET - 3.0), 0.6, SIDEWALK_INSET + 2.0)
		elif kind == 1:
			pm.size = Vector3(1.0, 1.0, 1.0)
			prop.material_override = _mats["crate"]
			prop.position = Vector3(SIDEWALK_INSET + 2.0, 0.66, rng.randf_range(SIDEWALK_INSET + 3.0, CHUNK_SIZE - SIDEWALK_INSET - 3.0))
		else:
			pm.size = Vector3(0.3, 1.0, 0.3)
			prop.material_override = _mats["bollard"]
			prop.position = Vector3(rng.randf_range(SIDEWALK_INSET + 3.0, CHUNK_SIZE - SIDEWALK_INSET - 3.0), 0.66, CHUNK_SIZE - SIDEWALK_INSET - 2.0)
		prop.mesh = pm
		root.add_child(prop)

	# street lamps along the pavement edge
	for i in 4:
		var pole := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.22, 6.0, 0.22)
		pole.mesh = pb
		pole.material_override = _mats["pole"]
		var edge := SIDEWALK_INSET + 1.2
		var span := CHUNK_SIZE - 2 * edge
		pole.position = Vector3(edge + span * (i % 2), 3.0, edge + span * float(i / 2))
		root.add_child(pole)
		var head := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.9, 0.22, 0.9)
		head.mesh = hb
		head.material_override = _mats["lamp"]
		head.position = pole.position + Vector3(0, 3.1, 0)
		root.add_child(head)

func loaded_count() -> int:
	return chunks.size()
