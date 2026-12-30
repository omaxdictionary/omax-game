extends CharacterBody3D
## Arcade car: predictable on a touchscreen, no physics tuning to fight.
## Throttle accelerates, steering turns with speed, sideways slip is damped.

const MAX_SPEED := 24.0
const REVERSE_SPEED := 8.0
const ACCEL := 11.0
const BRAKE := 24.0
const ROLL_DRAG := 3.2
const STEER_RATE := 1.9
const GRIP := 7.0

var throttle := 0.0     # -1..1
var steer := 0.0        # -1..1
var speed_mps := 0.0
var driven := false
var brake := false

var _wheels: Array = []

func _ready() -> void:
	add_to_group("car")
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.9, 1.1, 4.2)
	cs.shape = bs
	cs.position = Vector3(0, 0.75, 0)
	add_child(cs)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.9, 0.75, 4.2)
	body.mesh = bm
	body.material_override = _mat(Color(0.72, 0.14, 0.16))
	body.position = Vector3(0, 0.75, 0)
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.65, 0.62, 2.0)
	cabin.mesh = cm
	cabin.material_override = _mat(Color(0.12, 0.14, 0.18))
	cabin.position = Vector3(0, 1.38, 0.15)
	add_child(cabin)

	var blob := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 4.8)
	blob.mesh = quad
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0, 0, 0, 0.3)
	blob.material_override = bmat
	blob.rotation.x = -PI * 0.5
	blob.position = Vector3(0, 0.03, 0)
	add_child(blob)

	for p in [Vector3(-0.95, 0.42, -1.35), Vector3(0.95, 0.42, -1.35), Vector3(-0.95, 0.42, 1.35), Vector3(0.95, 0.42, 1.35)]:
		var w := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.42
		wm.bottom_radius = 0.42
		wm.height = 0.28
		wm.radial_segments = 10
		w.mesh = wm
		w.material_override = _mat(Color(0.08, 0.08, 0.09))
		w.rotation.z = PI * 0.5
		w.position = p
		add_child(w)
		_wheels.append(w)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.metallic = 0.15
	return m

func _physics_process(delta: float) -> void:
	var t := throttle
	if not driven:
		t = 0.0
		steer = 0.0
	if t > 0.05:
		speed_mps = minf(speed_mps + ACCEL * t * delta, MAX_SPEED)
	elif t < -0.05:
		speed_mps = maxf(speed_mps + ACCEL * t * delta, -REVERSE_SPEED)
	else:
		speed_mps = move_toward(speed_mps, 0.0, ROLL_DRAG * delta)
	if brake:
		speed_mps = move_toward(speed_mps, 0.0, BRAKE * delta)

	# steering scales with speed, and reverses when backing up
	var grip_speed := clampf(absf(speed_mps) / 6.0, 0.0, 1.0)
	var yaw_delta := steer * STEER_RATE * delta * grip_speed * signf(speed_mps if absf(speed_mps) > 0.1 else 1.0)
	rotate_y(yaw_delta)

	var fwd := -global_transform.basis.z
	var vel := fwd * speed_mps
	# blend sideways velocity away so it feels like tyres, not ice
	var lateral := global_transform.basis.x * velocity.dot(global_transform.basis.x)
	vel -= lateral * clampf(GRIP * delta, 0.0, 1.0)
	velocity.x = vel.x
	velocity.z = vel.z
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	move_and_slide()

	for w in _wheels:
		w.rotate_x(speed_mps * delta * 1.2)

func speed_kmh() -> float:
	return absf(speed_mps) * 3.6

func forward() -> Vector3:
	return -global_transform.basis.z
