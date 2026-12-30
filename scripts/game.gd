extends Node3D
## Slice orchestrator: world streaming, player, one car, the delivery loop,
## and the two scripted modes (--capture for screenshots, --selftest for CI).

const PLAYER_SCENE := "res://scripts/player.gd"
const CAR_SCENE := "res://scripts/car.gd"

var world: Node3D
var player: CharacterBody3D
var car: CharacterBody3D
var delivery: Node3D
var hud: CanvasLayer
var grid: Node3D

var driving := false
var auto_drive := false   # test/capture drive the car directly
var fps_acc := 0.0
var fps_frames := 0
var fps_shown := 0.0

func _ready() -> void:
	randomize()
	_build_environment()
	world = load("res://scripts/world.gd").new()
	world.name = "World"
	add_child(world)

	player = load(PLAYER_SCENE).new()
	player.name = "Player"
	player.position = Vector3(5.0, 1.2, 6.0)
	add_child(player)

	car = load(CAR_SCENE).new()
	car.name = "Car"
	car.position = Vector3(-2.0, 0.7, 14.0)
	car.rotation.y = 0.0
	add_child(car)

	delivery = load("res://scripts/delivery.gd").new()
	delivery.name = "Delivery"
	add_child(delivery)
	delivery.setup(world)

	hud = load("res://scripts/hud.gd").new()
	add_child(hud)
	hud.interact_pressed.connect(_on_interact)
	hud.enter_pressed.connect(_on_enter_car)
	hud.grid_toggled.connect(_toggle_grid)
	hud._look.connect(func(d): player.look(d.x, d.y))

	grid = _make_grid()
	grid.visible = false
	add_child(grid)

	await get_tree().process_frame
	delivery.spawn_loop(player.global_position)

	var args := OS.get_cmdline_user_args()
	if args.has("selftest"):
		_run_selftest()
	elif args.has("capture"):
		_run_capture()

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.40, 0.72)
	sky_mat.sky_horizon_color = Color(0.72, 0.80, 0.88)
	sky_mat.ground_bottom_color = Color(0.16, 0.17, 0.19)
	sky_mat.ground_horizon_color = Color(0.62, 0.66, 0.70)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.82)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.86)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false   # shadows are cut for now, cost on mobile
	add_child(sun)

func _make_grid() -> Node3D:
	var root := Node3D.new()
	root.name = "ChunkGrid"
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.25, 0.25)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 5:
		for axis in 2:
			var line := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(400, 0.05, 0.5) if axis == 0 else Vector3(0.5, 0.05, 400)
			line.mesh = bm
			line.material_override = m
			var off := (i - 2) * 100.0
			line.position = Vector3(off, 0.25, 0) if axis == 0 else Vector3(0, 0.25, off)
			root.add_child(line)
	return root

func _toggle_grid() -> void:
	grid.visible = not grid.visible

func _on_interact() -> void:
	pass

func _on_enter_car() -> void:
	if driving:
		_exit_car()
		return
	if player.global_position.distance_to(car.global_position) < 7.0:
		_enter_car()

func _enter_car() -> void:
	driving = true
	car.driven = true
	player.locked = true
	player.visible = false
	player.set_physics_process(false)
	var p: Vector3 = car.global_position + car.global_transform.basis.z * 4.5 + Vector3(0, 2.4, 0)
	player.global_position = p
	var c: Camera3D = player.cam
	c.current = true

func _exit_car() -> void:
	driving = false
	car.driven = false
	car.throttle = 0.0
	car.steer = 0.0
	player.locked = false
	player.visible = true
	player.set_physics_process(true)
	var side: Vector3 = car.global_transform.basis.x * 2.6
	player.global_position = car.global_position + side + Vector3(0, 0.6, 0)
	player.cam_yaw = car.rotation.y
	player.cam.current = true

func _process(delta: float) -> void:
	if driving and not auto_drive:
		var t := 0.0
		var s := 0.0
		if Input.is_action_pressed("move_forward"):
			t += 1.0
		if Input.is_action_pressed("move_back"):
			t -= 1.0
		if Input.is_action_pressed("move_left"):
			s -= 1.0
		if Input.is_action_pressed("move_right"):
			s += 1.0
		# touch: the stick drives the car too
		if hud.move_vec.length() > 0.15:
			t += -hud.move_vec.y
			s += hud.move_vec.x
		car.throttle = clampf(t, -1.0, 1.0)
		car.steer = clampf(s, -1.0, 1.0)
		car.brake = Input.is_action_pressed("run")
		player.global_position = car.global_position + car.global_transform.basis.z * 4.5 + Vector3(0, 2.4, 0)
	else:
		player.move_input = hud.move_vec
		player.want_run = hud.run_held

	if Input.is_action_just_pressed("enter_car"):
		_on_enter_car()
	if Input.is_action_just_pressed("toggle_grid"):
		_toggle_grid()

	grid.global_position = Vector3(player.global_position.x, 0, player.global_position.z)

	fps_acc += delta
	fps_frames += 1
	if fps_acc >= 0.5:
		fps_shown = fps_frames / fps_acc
		fps_acc = 0.0
		fps_frames = 0
	_update_status()

func _update_status() -> void:
	var chunk: Vector2i = world.chunk_of(player.global_position)
	var lines := []
	lines.append("$%d   deliveries %d" % [delivery.cash, delivery.deliveries])
	if driving:
		lines.append("%d km/h   in car" % int(car.speed_kmh()))
	elif delivery.carrying:
		lines.append("carrying package -> green beam")
	else:
		lines.append("find the yellow beam")
	lines.append("chunk %d,%d   loaded %d   fps %d" % [chunk.x, chunk.y, world.loaded_count(), int(fps_shown)])
	hud.set_status("\n".join(lines))

	if driving:
		hud.set_hint("stick = throttle/steer   CAR = get out")
	elif player.global_position.distance_to(car.global_position) < 7.0:
		hud.set_hint("CAR to drive   TAKE near a beam to collect")
	else:
		hud.set_hint("")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		player.look(event.relative.x, event.relative.y)

# ---------------------------------------------------------------- test modes

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := OS.get_environment("SHOT_DIR")
	if dir.is_empty():
		dir = "user://"
	img.save_png(dir.path_join(name + ".png"))
	print("SHOT ", name, " -> ", dir.path_join(name + ".png"))

func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame

func _run_capture() -> void:
	await _settle(20)
	# 1. the block, standing at a street crossing
	player.global_position = Vector3(6.0, 1.2, 20.0)
	player.cam_yaw = 0.0
	player.cam_pitch = 0.24
	await _settle(30)
	await _shot("1_block")

	# 2. the car, seen from the pavement
	player.global_position = Vector3(4.0, 1.2, 20.0)
	player.cam_yaw = 0.55
	await _settle(20)
	await _shot("2_car")

	# 3. chunk boundary with the debug grid on
	grid.visible = true
	player.global_position = Vector3(4.0, 1.2, 40.0)
	player.cam_yaw = -0.35
	player.cam_pitch = 0.32
	await _settle(20)
	await _shot("3_chunk_boundary")
	grid.visible = false

	# 4. the pickup beam
	player.global_position = delivery.package_pos + Vector3(10.0, 1.2, 10.0)
	player.cam_yaw = 0.785
	player.cam_pitch = 0.22
	await _settle(25)
	await _shot("4_pickup")

	# 5. driving
	player.global_position = car.global_position + Vector3(0, 1.5, 4)
	_enter_car()
	auto_drive = true
	car.throttle = 1.0
	car.steer = 0.25
	await _settle(90)
	await _shot("5_driving")

	print("CAPTURE DONE")
	get_tree().quit()

func _run_selftest() -> void:
	var fails: Array = []
	await _settle(40)
	if world.loaded_count() != 9:
		fails.append("expected 9 chunks after start, got %d" % world.loaded_count())
	var first_center: Vector2i = world.center
	var first_chunk_node = world.chunks.get(first_center)

	# walk
	var start := player.global_position
	Input.action_press("move_forward")
	await _settle(60)
	Input.action_release("move_forward")
	var walked: float = player.global_position.distance_to(start)
	if walked < 2.0:
		fails.append("player barely moved walking: %.2f m" % walked)

	# stream: jump two chunks over
	player.global_position = Vector3(650, 1.2, 650)
	await _settle(60)
	if world.center == first_center:
		fails.append("chunk center did not follow the player")
	if not world.chunks.has(first_center):
		pass
	else:
		fails.append("old chunk still loaded after moving away")
	if world.loaded_count() < 5:
		fails.append("not enough chunks around new position: %d" % world.loaded_count())

	# car
	player.global_position = car.global_position + Vector3(0, 1.0, 2.0)
	_enter_car()
	var car_start: Vector3 = car.global_position
	auto_drive = true
	car.throttle = 1.0
	car.steer = 0.4
	await _settle(150)
	var drove: float = car.global_position.distance_to(car_start)
	if drove < 15.0:
		fails.append("car did not drive: %.1f m" % drove)
	if car.speed_kmh() < 20.0:
		fails.append("car speed too low: %.1f km/h" % car.speed_kmh())
	car.throttle = 0.0
	car.steer = 0.0
	auto_drive = false
	_exit_car()
	await _settle(10)
	if driving:
		fails.append("still driving after exit")
	if not player.visible:
		fails.append("player still hidden after exit")

	# delivery loop
	player.global_position = delivery.package_pos + Vector3(0, 1.2, 0)
	await _settle(10)
	if not delivery.carrying:
		fails.append("package not picked up on contact")
	player.global_position = delivery.dropoff_pos + Vector3(0, 1.2, 0)
	await _settle(10)
	if delivery.deliveries != 1:
		fails.append("delivery not counted: %d" % delivery.deliveries)
	if delivery.cash <= 0:
		fails.append("no cash paid")

	if fails.is_empty():
		print("SELFTEST PASS")
		print("walked=%.1fm drove=%.1fm chunks_loaded=%d loads_total=%d unloads_total=%d cash=%d" % [walked, drove, world.loaded_count(), world.loads_total, world.unloads_total, delivery.cash])
		get_tree().quit(0)
	else:
		for f in fails:
			print("SELFTEST FAIL: ", f)
		get_tree().quit(1)
