extends Node3D

signal alignment_changed(new_alignment: float, label: String)
signal reinforcement_applied(is_pet: bool, behavior: int, new_weight: float)
signal behavior_performed(behavior: int)

enum BehaviorType {
	HELP_VILLAGER,
	EAT_GRAIN,
	THROW_ROCK,
	DANCE,
	HARVEST_WOOD,
}

const BEHAVIOR_NAMES: Dictionary = {
	BehaviorType.HELP_VILLAGER: "Help Villager",
	BehaviorType.EAT_GRAIN: "Eat Grain",
	BehaviorType.THROW_ROCK: "Throw Rock",
	BehaviorType.DANCE: "Dance",
	BehaviorType.HARVEST_WOOD: "Harvest Wood",
}

const BEHAVIOR_ALIGNMENT_BIAS: Dictionary = {
	BehaviorType.HELP_VILLAGER: 0.08,
	BehaviorType.EAT_GRAIN: 0.02,
	BehaviorType.THROW_ROCK: -0.09,
	BehaviorType.DANCE: 0.04,
	BehaviorType.HARVEST_WOOD: 0.03,
}

var creature_name: String = "Kibo"
var alignment: float = 0.0
var bond: float = 0.5
var traits: Dictionary = {
	"strength": 0.5,
	"curiosity": 0.6,
	"empathy": 0.5,
	"aggression": 0.2,
}
var action_weights: Dictionary = {
	BehaviorType.HELP_VILLAGER: 0.5,
	BehaviorType.EAT_GRAIN: 0.5,
	BehaviorType.THROW_ROCK: 0.5,
	BehaviorType.DANCE: 0.5,
	BehaviorType.HARVEST_WOOD: 0.5,
}
var last_behavior: int = BehaviorType.HELP_VILLAGER
var training_history_count: int = 0

var _body_mesh: MeshInstance3D = null
var _body_mat: StandardMaterial3D = null
var _aura_ring: MeshInstance3D = null

func _ready() -> void:
	_build_visuals()
	_update_alignment_visuals()

func _build_visuals() -> void:
	if _body_mesh != null:
		return
	_body_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.75
	cap.height = 2.4
	_body_mesh.mesh = cap
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color("#94A3B8")
	_body_mat.roughness = 0.55
	_body_mesh.material_override = _body_mat
	_body_mesh.position = Vector3(0.0, 1.2, 0.0)
	add_child(_body_mesh)

	_aura_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.0
	ring.outer_radius = 1.2
	_aura_ring.mesh = ring
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#E2E8F0")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#38BDF8")
	ring_mat.emission_energy_multiplier = 0.4
	_aura_ring.material_override = ring_mat
	_aura_ring.position = Vector3(0.0, 0.1, 0.0)
	add_child(_aura_ring)

func get_alignment_label() -> String:
	if alignment >= 0.25:
		return "Good"
	if alignment <= -0.25:
		return "Evil"
	return "Neutral"

func get_behavior_name(behavior: int) -> String:
	return str(BEHAVIOR_NAMES.get(behavior, "Idle"))

func get_behavior_weight(behavior: int) -> float:
	return float(action_weights.get(behavior, 0.5))

func get_trait(trait_name: String) -> float:
	return float(traits.get(trait_name, 0.5))

func choose_best_behavior() -> int:
	var best_behavior: int = BehaviorType.HELP_VILLAGER
	var best_weight: float = -1.0
	for b_key in action_weights.keys():
		var b: int = int(b_key)
		var w: float = float(action_weights.get(b, 0.0))
		if w > best_weight:
			best_weight = w
			best_behavior = b
	return best_behavior

func perform_behavior(behavior: int = -1) -> int:
	var chosen: int = behavior if behavior >= 0 else choose_best_behavior()
	last_behavior = chosen
	var bias: float = float(BEHAVIOR_ALIGNMENT_BIAS.get(chosen, 0.0))
	alignment = clampf(alignment + bias * 0.25, -1.0, 1.0)
	_update_alignment_visuals()
	behavior_performed.emit(chosen)
	alignment_changed.emit(alignment, get_alignment_label())
	return chosen

func apply_reinforcement(is_pet: bool, target_behavior: int = -1) -> float:
	var behavior: int = target_behavior if target_behavior >= 0 else last_behavior
	var current_weight: float = float(action_weights.get(behavior, 0.5))
	var delta_w: float = 0.25 if is_pet else -0.30
	var new_weight: float = clampf(current_weight + delta_w, 0.05, 2.0)
	action_weights[behavior] = new_weight
	training_history_count += 1

	if is_pet:
		bond = clampf(bond + 0.08, 0.0, 1.0)
		var empathy: float = clampf(float(traits.get("empathy", 0.5)) + 0.06, 0.0, 1.0)
		var aggr: float = clampf(float(traits.get("aggression", 0.2)) - 0.04, 0.0, 1.0)
		traits["empathy"] = empathy
		traits["aggression"] = aggr
		alignment = clampf(alignment + 0.12, -1.0, 1.0)
	else:
		bond = clampf(bond - 0.05, 0.0, 1.0)
		var aggr_slap: float = clampf(float(traits.get("aggression", 0.2)) + 0.08, 0.0, 1.0)
		var str_slap: float = clampf(float(traits.get("strength", 0.5)) + 0.03, 0.0, 1.0)
		traits["aggression"] = aggr_slap
		traits["strength"] = str_slap
		alignment = clampf(alignment - 0.14, -1.0, 1.0)

	_update_alignment_visuals()
	reinforcement_applied.emit(is_pet, behavior, new_weight)
	alignment_changed.emit(alignment, get_alignment_label())
	return new_weight

func _update_alignment_visuals() -> void:
	if _body_mat == null:
		return
	if alignment >= 0.25:
		_body_mat.albedo_color = Color("#38BDF8")
		_body_mat.emission_enabled = true
		_body_mat.emission = Color("#FACC15")
		_body_mat.emission_energy_multiplier = 0.25
	elif alignment <= -0.25:
		_body_mat.albedo_color = Color("#991B1B")
		_body_mat.emission_enabled = true
		_body_mat.emission = Color("#EF4444")
		_body_mat.emission_energy_multiplier = 0.35
	else:
		_body_mat.albedo_color = Color("#94A3B8")
		_body_mat.emission_enabled = false
