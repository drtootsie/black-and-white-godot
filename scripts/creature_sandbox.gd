extends Node3D

signal status_updated(text: String)
signal action_feedback(points: int)

const CreatureCompanionScript = preload("res://scripts/creature_companion.gd")

var creature: Node3D = null
var _camera: Camera3D = null
var _cycle_index: int = 0

func _ready() -> void:
	_setup_environment()
	_setup_terrain()
	_setup_creature()

func _setup_environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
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
	_camera.look_at_from_position(Vector3(0.0, 8.0, 11.0), Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _setup_terrain() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#1E3A2F")
	mat.roughness = 0.9
	ground.material_override = mat
	add_child(ground)

func _setup_creature() -> void:
	creature = CreatureCompanionScript.new()
	creature.name = "CreatureCompanion"
	add_child(creature)

func _process(delta: float) -> void:
	if creature == null:
		return
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vec.length_squared() > 0.01:
		var speed: float = 8.0 * (1.7 if Input.is_action_pressed("action_turbo") else 1.0)
		creature.position.x = clampf(creature.position.x + input_vec.x * speed * delta, -10.0, 10.0)
		creature.position.z = clampf(creature.position.z + input_vec.y * speed * delta, -10.0, 10.0)

func handle_pet() -> void:
	if creature == null:
		return
	var new_w: float = creature.apply_reinforcement(true)
	action_feedback.emit(10)
	status_updated.emit("Petted %s on [%s] -> weight %.2f | Align: %s (%.2f) | Bond: %.2f" % [
		creature.creature_name,
		creature.get_behavior_name(creature.last_behavior),
		new_w,
		creature.get_alignment_label(),
		creature.alignment,
		creature.bond,
	])

func handle_slap() -> void:
	if creature == null:
		return
	var new_w: float = creature.apply_reinforcement(false)
	action_feedback.emit(5)
	status_updated.emit("Slapped %s on [%s] -> weight %.2f | Align: %s (%.2f) | Aggr: %.2f" % [
		creature.creature_name,
		creature.get_behavior_name(creature.last_behavior),
		new_w,
		creature.get_alignment_label(),
		creature.alignment,
		creature.get_trait("aggression"),
	])

func handle_trigger_behavior() -> void:
	if creature == null:
		return
	var behaviors: Array[int] = [
		CreatureCompanionScript.BehaviorType.HELP_VILLAGER,
		CreatureCompanionScript.BehaviorType.EAT_GRAIN,
		CreatureCompanionScript.BehaviorType.THROW_ROCK,
		CreatureCompanionScript.BehaviorType.DANCE,
		CreatureCompanionScript.BehaviorType.HARVEST_WOOD,
	]
	var chosen: int = behaviors[_cycle_index % behaviors.size()]
	_cycle_index += 1
	creature.perform_behavior(chosen)
	action_feedback.emit(0)
	status_updated.emit("%s performed [%s] (weight %.2f) — Press A/Space to Pet or B/E to Slap" % [
		creature.creature_name,
		creature.get_behavior_name(chosen),
		creature.get_behavior_weight(chosen),
	])
