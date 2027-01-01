extends Node3D

signal status_updated(text: String)
signal action_feedback(points: int)

const GrabbableEntityScript = preload("res://scripts/grabbable_entity.gd")
const GodHandScript = preload("res://scripts/god_hand.gd")

var god_hand: GodHandScript = null
var entities: Array[GrabbableEntityScript] = []

var _camera: Camera3D = null

func _ready() -> void:
	_setup_environment()
	_setup_terrain()
	_setup_god_hand()
	_spawn_initial_entities()

func _setup_environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	light.light_energy = 1.1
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
	_camera.look_at_from_position(Vector3(0.0, 14.0, 16.0), Vector3.ZERO, Vector3.UP)

func _setup_terrain() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 40.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1E3A2F")
	mat.roughness = 0.9
	ground.material_override = mat
	add_child(ground)

	var pond := MeshInstance3D.new()
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 4.2
	pond_mesh.bottom_radius = 4.2
	pond_mesh.height = 0.08
	pond.mesh = pond_mesh
	var pond_mat := StandardMaterial3D.new()
	pond_mat.albedo_color = Color("#0284C7")
	pond_mat.roughness = 0.25
	pond.material_override = pond_mat
	pond.position = Vector3(-7.0, 0.02, 4.0)
	add_child(pond)

func _setup_god_hand() -> void:
	god_hand = GodHandScript.new()
	god_hand.name = "GodHand"
	add_child(god_hand)

func _spawn_initial_entities() -> void:
	spawn_entity(GrabbableEntityScript.EntityType.VILLAGER, Vector3(2.0, 0.0, 1.0), "Villager Maya")
	spawn_entity(GrabbableEntityScript.EntityType.VILLAGER, Vector3(-2.5, 0.0, -1.5), "Villager Leo")
	spawn_entity(GrabbableEntityScript.EntityType.TREE, Vector3(6.0, 0.0, -4.0), "Oak Tree")
	spawn_entity(GrabbableEntityScript.EntityType.ROCK, Vector3(-4.5, 0.0, -5.0), "Granite Rock")
	spawn_entity(GrabbableEntityScript.EntityType.FISH, Vector3(-7.0, 0.0, 4.0), "River Fish")
	spawn_entity(GrabbableEntityScript.EntityType.GRAIN, Vector3(4.0, 0.0, 5.0), "Grain Sack")

func spawn_entity(type_val: int, pos: Vector3, custom_name: String = "") -> GrabbableEntityScript:
	var ent: GrabbableEntityScript = GrabbableEntityScript.new()
	ent.configure(type_val, custom_name)
	ent.position = pos
	add_child(ent)
	entities.append(ent)
	return ent

func _process(delta: float) -> void:
	if god_hand == null:
		return
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var turbo: bool = Input.is_action_pressed("action_turbo")
	god_hand.move_cursor(input_vec, delta, turbo)

	for ent: GrabbableEntityScript in entities:
		ent.step_physics(delta)

	if _camera != null:
		var target_cam := Vector3(god_hand.position.x * 0.45, 14.0, god_hand.position.z * 0.45 + 16.0)
		_camera.position = _camera.position.lerp(target_cam, clampf(delta * 5.0, 0.0, 1.0))
		_camera.look_at(Vector3(god_hand.position.x * 0.6, 0.0, god_hand.position.z * 0.6), Vector3.UP)

func handle_primary_action() -> void:
	if god_hand == null:
		return
	if god_hand.held_entity != null:
		var dropped: GrabbableEntityScript = god_hand.release_held()
		if dropped != null:
			status_updated.emit("Dropped %s" % dropped.entity_name)
	else:
		var nearest: GrabbableEntityScript = god_hand.find_nearest_grabbable(entities)
		if nearest != null and god_hand.try_grab(nearest):
			action_feedback.emit(0)
			status_updated.emit("Holding %s (%.0f kg)" % [nearest.entity_name, nearest.mass_kg])
		else:
			status_updated.emit("No grabbable object in God Hand radius")

func handle_secondary_action() -> void:
	if god_hand == null:
		return
	if god_hand.held_entity != null:
		var thrown: GrabbableEntityScript = god_hand.throw_held()
		if thrown != null:
			action_feedback.emit(10)
			status_updated.emit("Threw %s! (%.1f m/s)" % [thrown.entity_name, thrown.last_throw_speed])
