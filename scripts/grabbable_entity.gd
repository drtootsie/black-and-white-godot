class_name GrabbableEntity
extends Node3D

enum EntityType {
	VILLAGER,
	TREE,
	ROCK,
	FISH,
	GRAIN,
}

const TYPE_CONFIG: Dictionary = {
	EntityType.VILLAGER: {"label": "Villager", "mass": 70.0, "color": Color("#38BDF8"), "radius": 0.45, "height": 1.4},
	EntityType.TREE: {"label": "Tree", "mass": 240.0, "color": Color("#22C55E"), "radius": 0.65, "height": 2.4},
	EntityType.ROCK: {"label": "Rock", "mass": 180.0, "color": Color("#94A3B8"), "radius": 0.55, "height": 0.9},
	EntityType.FISH: {"label": "Fish", "mass": 12.0, "color": Color("#F97316"), "radius": 0.35, "height": 0.4},
	EntityType.GRAIN: {"label": "Grain", "mass": 25.0, "color": Color("#EAB308"), "radius": 0.45, "height": 0.7},
}

@export var entity_type: EntityType = EntityType.VILLAGER
@export var entity_name: String = "Villager"

var mass_kg: float = 70.0
var is_grabbed: bool = false
var is_grounded: bool = true
var velocity: Vector3 = Vector3.ZERO
var times_thrown: int = 0
var last_throw_speed: float = 0.0
var _visual_mesh: MeshInstance3D = null

func _ready() -> void:
	_apply_type_config()
	_build_visual()

func configure(type_val: EntityType, custom_name: String = "") -> void:
	entity_type = type_val
	_apply_type_config()
	if custom_name != "":
		entity_name = custom_name
	if is_inside_tree() and _visual_mesh == null:
		_build_visual()

func _apply_type_config() -> void:
	var cfg: Dictionary = TYPE_CONFIG.get(entity_type, {}) as Dictionary
	var default_label: String = str(cfg.get("label", "Object"))
	if entity_name == "" or entity_name == "Villager":
		entity_name = default_label
	mass_kg = float(cfg.get("mass", 50.0))

func _build_visual() -> void:
	if _visual_mesh != null:
		return
	var cfg: Dictionary = TYPE_CONFIG.get(entity_type, {}) as Dictionary
	var col: Color = cfg.get("color", Color.WHITE) as Color
	var radius: float = float(cfg.get("radius", 0.5))
	var height: float = float(cfg.get("height", 1.0))

	_visual_mesh = MeshInstance3D.new()
	match entity_type:
		EntityType.VILLAGER:
			var cap := CapsuleMesh.new()
			cap.radius = radius
			cap.height = height
			_visual_mesh.mesh = cap
		EntityType.TREE:
			var cyl := CylinderMesh.new()
			cyl.top_radius = radius * 0.2
			cyl.bottom_radius = radius
			cyl.height = height
			_visual_mesh.mesh = cyl
		EntityType.ROCK:
			var sph := SphereMesh.new()
			sph.radius = radius
			sph.height = height
			_visual_mesh.mesh = sph
		EntityType.FISH:
			var box := BoxMesh.new()
			box.size = Vector3(radius * 2.0, height, radius * 1.1)
			_visual_mesh.mesh = box
		EntityType.GRAIN:
			var cyl_g := CylinderMesh.new()
			cyl_g.top_radius = radius * 0.9
			cyl_g.bottom_radius = radius
			cyl_g.height = height
			_visual_mesh.mesh = cyl_g

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.65
	_visual_mesh.material_override = mat
	_visual_mesh.position = Vector3(0.0, height * 0.5, 0.0)
	add_child(_visual_mesh)

func grab() -> void:
	is_grabbed = true
	is_grounded = false
	velocity = Vector3.ZERO

func release(throw_velocity: Vector3 = Vector3.ZERO) -> void:
	is_grabbed = false
	velocity = throw_velocity
	if throw_velocity.length() > 0.5:
		times_thrown += 1
		last_throw_speed = throw_velocity.length()
		is_grounded = false

func step_physics(delta: float, ground_y: float = 0.0, arena_half_extent: float = 18.0) -> void:
	if is_grabbed:
		return
	if not is_grounded or velocity.length_squared() > 0.001:
		var gravity_accel: float = 22.0
		velocity.y -= gravity_accel * delta
		position += velocity * delta

		position.x = clampf(position.x, -arena_half_extent, arena_half_extent)
		position.z = clampf(position.z, -arena_half_extent, arena_half_extent)

		if position.y <= ground_y:
			position.y = ground_y
			if absf(velocity.y) > 3.0:
				velocity.y = -velocity.y * 0.28
				velocity.x *= 0.65
				velocity.z *= 0.65
			else:
				velocity = Vector3.ZERO
				is_grounded = true
