extends Node3D

signal belief_changed(new_belief: float, worshippers: int)
signal status_updated(text: String)
signal action_feedback(points: int)

const MiracleSystemScript = preload("res://scripts/miracle_system.gd")

var miracle_system: Node = null
var belief: float = 40.0
var max_belief: float = 200.0
var worshippers: int = 6
var totem_height: float = 1.0
var belief_rate_per_worshipper: float = 0.6
var miracles_cast_count: int = 0
var alignment: float = 0.0

var _totem_mesh: MeshInstance3D = null
var _camera: Camera3D = null

func _ready() -> void:
	miracle_system = MiracleSystemScript.new()
	miracle_system.name = "MiracleSystem"
	add_child(miracle_system)
	_setup_environment()
	_setup_village_scene()

func _setup_environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-46.0, 32.0, 0.0)
	light.light_energy = 1.15
	add_child(light)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0F172A")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#94A3B8")
	environment.ambient_light_energy = 0.55
	env.environment = environment
	add_child(env)

	_camera = Camera3D.new()
	add_child(_camera)
	_camera.look_at_from_position(Vector3(0.0, 9.0, 13.0), Vector3(0.0, 1.5, 0.0), Vector3.UP)

func _setup_village_scene() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(32.0, 32.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1E3A2F")
	mat.roughness = 0.9
	ground.material_override = mat
	add_child(ground)

	_totem_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.8
	cyl.height = 3.0
	_totem_mesh.mesh = cyl
	var totem_mat := StandardMaterial3D.new()
	totem_mat.albedo_color = Color("#D97706")
	totem_mat.emission_enabled = true
	totem_mat.emission = Color("#FACC15")
	totem_mat.emission_energy_multiplier = 0.25
	_totem_mesh.material_override = totem_mat
	_totem_mesh.position = Vector3(0.0, 1.5, 0.0)
	add_child(_totem_mesh)

	for i: int in range(worshippers):
		var angle: float = TAU * float(i) / float(worshippers)
		var v := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.3
		cap.height = 1.1
		v.mesh = cap
		var v_mat := StandardMaterial3D.new()
		v_mat.albedo_color = Color("#38BDF8")
		v.material_override = v_mat
		v.position = Vector3(cos(angle) * 4.2, 0.55, sin(angle) * 4.2)
		add_child(v)

func step_worship(delta: float) -> float:
	var generated: float = float(worshippers) * totem_height * belief_rate_per_worshipper * delta
	belief = clampf(belief + generated, 0.0, max_belief)
	belief_changed.emit(belief, worshippers)
	return generated

func pulse_totem(boost: float = 0.25) -> float:
	totem_height = clampf(totem_height + boost, 0.5, 3.0)
	var burst: float = 8.0 * totem_height
	belief = clampf(belief + burst, 0.0, max_belief)
	if _totem_mesh != null:
		_totem_mesh.scale = Vector3(1.0, totem_height, 1.0)
		_totem_mesh.position.y = 1.5 * totem_height
	belief_changed.emit(belief, worshippers)
	return burst

func cast_selected_miracle(miracle_type: int = -1) -> Dictionary:
	if miracle_system == null:
		return {"cast": false}
	var target_type: int = miracle_type if miracle_type >= 0 else miracle_system.selected_miracle
	var result: Dictionary = miracle_system.cast_miracle(target_type, belief)
	var did_cast: bool = bool(result.get("cast", false))
	if did_cast:
		belief = float(result.get("remaining_belief", belief))
		var align_delta: float = float(result.get("alignment_delta", 0.0))
		alignment = clampf(alignment + align_delta, -1.0, 1.0)
		miracles_cast_count += 1
		# Village awe generates a small belief echo
		var awe_bonus: float = 8.0 if align_delta >= 0.0 else 5.0
		belief = clampf(belief + awe_bonus, 0.0, max_belief)
		belief_changed.emit(belief, worshippers)
	return result

func _process(delta: float) -> void:
	step_worship(delta)
	if miracle_system == null:
		return
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if miracle_system.wheel_open and stick.length() >= 0.35:
		miracle_system.select_by_stick(stick)
	elif Input.is_action_pressed("action_turbo") and stick.length() >= 0.55:
		miracle_system.record_stick_vector(stick)
		var matched: int = miracle_system.match_gesture()
		if matched >= 0:
			miracle_system.clear_gesture()
			handle_cast_miracle(matched)

func handle_toggle_wheel() -> void:
	if miracle_system == null:
		return
	miracle_system.wheel_open = not miracle_system.wheel_open
	var m_name: String = miracle_system.get_miracle_name(miracle_system.selected_miracle)
	status_updated.emit("Miracle Wheel %s | Selected: %s (%.0f Belief)" % [
		"OPEN" if miracle_system.wheel_open else "CLOSED",
		m_name,
		miracle_system.get_miracle_cost(miracle_system.selected_miracle),
	])

func handle_cast_miracle(explicit_type: int = -1) -> void:
	var res: Dictionary = cast_selected_miracle(explicit_type)
	var m_name: String = str(res.get("miracle_name", "Miracle"))
	if bool(res.get("cast", false)):
		action_feedback.emit(15)
		status_updated.emit("Cast %s! | Belief: %.1f | Totem: %.2fx" % [m_name, belief, totem_height])
	else:
		status_updated.emit("Not enough Belief for %s (need %.0f, have %.1f)" % [
			m_name,
			float(res.get("cost", 0.0)),
			belief,
		])

func handle_worship_totem() -> void:
	var burst: float = pulse_totem(0.25)
	action_feedback.emit(5)
	status_updated.emit("Totem Worshipped! +%.1f Belief (Total: %.1f) | Height: %.2fx" % [burst, belief, totem_height])
