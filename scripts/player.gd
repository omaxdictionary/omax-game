extends CharacterBody3D
## Third-person walker. Movement is camera relative; the camera pivot is
## independent of the body so looking around never turns the character.

const WALK_SPEED := 4.6
const RUN_SPEED := 8.2
const ACCEL := 26.0
const JUMP := 4.2

var move_input := Vector2.ZERO      # x = strafe, y = forward (from HUD or keys)
var want_run := false
var cam_yaw := 0.0
var cam_pitch := 0.30   # higher value = camera higher and looking down
var locked := false                 # true while driving
var carrying := false

var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var _bob := 0.0
var _smooth_yaw := 0.0
var _body: Node3D

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	_body = Node3D.new()
	add_child(_body)
	var torso := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.62, 0.95, 0.36)
	torso.mesh = tb
	torso.material_override = _mat(Color(0.16, 0.42, 0.72))
	torso.position = Vector3(0, 1.15, 0)
	_body.add_child(torso)
	var head := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.34, 0.34, 0.32)
	head.mesh = hb
	head.material_override = _mat(Color(0.78, 0.62, 0.48))
	head.position = Vector3(0, 1.8, 0)
	_body.add_child(head)
	for sx in [-0.4, 0.4]:
		var arm := MeshInstance3D.new()
		var ab := BoxMesh.new()
		ab.size = Vector3(0.16, 0.72, 0.2)
		arm.mesh = ab
		arm.material_override = _mat(Color(0.14, 0.38, 0.66))
		arm.position = Vector3(sx, 1.16, 0)
		_body.add_child(arm)
	var legs := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.44, 0.75, 0.3)
	legs.mesh = lb
	legs.material_override = _mat(Color(0.12, 0.13, 0.16))
	legs.position = Vector3(0, 0.45, 0)
	_body.add_child(legs)
	# facing marker so you can read which way he faces
	var nose := MeshInstance3D.new()
	var nb := BoxMesh.new()
	nb.size = Vector3(0.14, 0.14, 0.2)
	nose.mesh = nb
	nose.material_override = _mat(Color(0.95, 0.85, 0.2))
	nose.position = Vector3(0, 1.8, -0.22)
	_body.add_child(nose)

	# fake contact shadow: real-time shadows are cut for mobile cost
	var blob := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	blob.mesh = quad
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(0, 0, 0, 0.32)
	blob.material_override = bm
	blob.rotation.x = -PI * 0.5
	blob.position = Vector3(0, 0.03, 0)
	add_child(blob)

	cam = Camera3D.new()
	cam.top_level = true
	cam.fov = 66.0
	cam.current = true
	add_child(cam)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m

func look(delta_x: float, delta_y: float) -> void:
	cam_yaw -= delta_x * 0.0055
	cam_pitch = clampf(cam_pitch + delta_y * 0.004, -0.15, 1.0)

func _physics_process(delta: float) -> void:
	if locked:
		_update_camera(delta)
		return
	var input := move_input
	if input == Vector2.ZERO:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3(input.x, 0, input.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	dir = dir.rotated(Vector3.UP, cam_yaw)
	var target := (RUN_SPEED if (want_run or Input.is_action_pressed("run")) else WALK_SPEED) * dir
	var horiz := Vector3(velocity.x, 0, velocity.z)
	horiz = horiz.move_toward(target, ACCEL * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
	move_and_slide()
	if dir.length() > 0.1:
		var facing := atan2(-dir.x, -dir.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, facing, 12.0 * delta)
		_bob += delta * (10.0 if want_run else 6.0)
		_body.position.y = sin(_bob) * 0.05
	else:
		_body.position.y = lerpf(_body.position.y, 0.0, 8.0 * delta)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	# Camera placed by hand, not by a spring arm: the distance is exactly what
	# is set here, so framing never depends on what the arm happens to hit.
	_smooth_yaw = lerp_angle(_smooth_yaw, cam_yaw, 14.0 * delta)
	var dist := 6.4
	var target := global_position + Vector3(0, 1.5, 0)
	var offset := Vector3(0, sin(cam_pitch) * dist + 0.6, cos(cam_pitch) * dist)
	offset = offset.rotated(Vector3.UP, _smooth_yaw)
	cam.global_position = target + offset
	cam.look_at(target + Vector3(0, 0.2, 0), Vector3.UP)

func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()
