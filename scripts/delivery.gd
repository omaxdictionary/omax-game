extends Node3D
## Pick up a package, drive it to the drop point, get paid. Repeats forever so
## the loop can be proven before any mission code exists.

signal delivered(total: int, cash: int)

const PICKUP_RADIUS := 3.2

var package_pos := Vector3.ZERO
var dropoff_pos := Vector3.ZERO
var carrying := false
var deliveries := 0
var cash := 0
var waiting_for_package := true

var _package: Node3D
var _dropoff: Node3D
var _world: Node

func setup(world: Node) -> void:
	_world = world

func _ready() -> void:
	_package = _make_marker(Color(1.0, 0.78, 0.15))
	_dropoff = _make_marker(Color(0.2, 0.95, 0.55))
	_dropoff.visible = false
	add_child(_package)
	add_child(_dropoff)

func _make_marker(c: Color) -> Node3D:
	var root := Node3D.new()
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 1.2, 1.2)
	box.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	box.material_override = m
	box.position = Vector3(0, 1.0, 0)
	root.add_child(box)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.35
	cyl.height = 30.0
	beam.mesh = cyl
	var bmm := StandardMaterial3D.new()
	bmm.albedo_color = Color(c.r, c.g, c.b, 0.25)
	bmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = bmm
	beam.position = Vector3(0, 15.0, 0)
	root.add_child(beam)
	return root

func _road_point_near(origin: Vector3, min_d: float, max_d: float) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for attempt in 40:
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(min_d, max_d)
		var p := origin + Vector3(cos(ang), 0, sin(ang)) * dist
		# snap onto the nearest street (chunk border) so it is always reachable
		var chunk := 100.0
		if rng.randf() < 0.5:
			p.x = roundf(p.x / chunk) * chunk
		else:
			p.z = roundf(p.z / chunk) * chunk
		p.y = 0.0
		return p
	return origin + Vector3(0, 0, min_d)

func spawn_loop(player_pos: Vector3) -> void:
	package_pos = _road_point_near(player_pos, 40.0, 110.0)
	_package.position = package_pos
	_package.visible = true
	carrying = false
	waiting_for_package = true
	_dropoff.visible = false

func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var p: Vector3 = player.global_position
	if waiting_for_package and not carrying:
		if Vector2(p.x - package_pos.x, p.z - package_pos.z).length() < PICKUP_RADIUS:
			carrying = true
			waiting_for_package = false
			_package.visible = false
			dropoff_pos = _road_point_near(package_pos, 90.0, 200.0)
			_dropoff.position = dropoff_pos
			_dropoff.visible = true
	elif carrying:
		if Vector2(p.x - dropoff_pos.x, p.z - dropoff_pos.z).length() < PICKUP_RADIUS:
			carrying = false
			deliveries += 1
			cash += 50 + deliveries * 10
			_dropoff.visible = false
			delivered.emit(deliveries, cash)
			spawn_loop(p)
