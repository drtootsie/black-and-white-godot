class_name GodHand
extends Node3D

const GrabbableEntityScript = preload("res://scripts/grabbable_entity.gd")

signal entity_grabbed(entity: GrabbableEntityScript)
signal entity_dropped(entity: GrabbableEntityScript)
signal entity_thrown(entity: GrabbableEntityScript, velocity: Vector3)

@export var move_speed: float = 14.0
@export var turbo_multiplier: float = 1.85
@export var grab_radius: float = 3.2
@export var arena_half_extent: float = 18.0
@export var hover_height: float = 1.2
@export var carry_height: float = 2.6

var held_entity: GrabbableEntityScript = null
var last_move_dir: Vector3 = Vector3(0.0, 0.0, -1.0)

var _cursor_ring: MeshInstance3D = null
var _hand_orb: MeshInstance3D = null

func _ready() -> void:
	_build_visuals()

func _build_visuals() -> void:
	if _cursor_ring != null:
		return
	_cursor_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.85
	ring_mesh.outer_radius = 1.05
	_cursor_ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#FACC15")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#FACC15")
	ring_mat.emission_energy_multiplier = 0.7
	_cursor_ring.material_override = ring_mat
	_cursor_ring.position = Vector3(0.0, 0.12, 0.0)
	add_child(_cursor_ring)

	_hand_orb = MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.35
	orb_mesh.height = 0.7
	_hand_orb.mesh = orb_mesh
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color("#E2E8F0")
	orb_mat.emission_enabled = true
	orb_mat.emission = Color("#38BDF8")
	orb_mat.emission_energy_multiplier = 0.5
	_hand_orb.material_override = orb_mat
	_hand_orb.position = Vector3(0.0, hover_height, 0.0)
	add_child(_hand_orb)

func move_cursor(input_vec: Vector2, delta: float, turbo: bool = false) -> void:
	if input_vec.length_squared() > 0.001:
		var speed: float = move_speed * (turbo_multiplier if turbo else 1.0)
		var move_3d := Vector3(input_vec.x, 0.0, input_vec.y)
		if move_3d.length() > 1.0:
			move_3d = move_3d.normalized()
		last_move_dir = move_3d.normalized()
		position.x = clampf(position.x + move_3d.x * speed * delta, -arena_half_extent, arena_half_extent)
		position.z = clampf(position.z + move_3d.z * speed * delta, -arena_half_extent, arena_half_extent)
	_sync_held_position()

func _sync_held_position() -> void:
	if _hand_orb != null:
		_hand_orb.position.y = carry_height + 0.6 if held_entity != null else hover_height
	if held_entity != null:
		held_entity.position = Vector3(position.x, carry_height, position.z)

func find_nearest_grabbable(entities: Array) -> GrabbableEntityScript:
	var best: GrabbableEntityScript = null
	var best_dist_sq: float = grab_radius * grab_radius
	var cursor_xz := Vector2(position.x, position.z)
	for ent in entities:
		if ent == null or ent.is_grabbed:
			continue
		var ent_xz := Vector2(ent.position.x, ent.position.z)
		var dist_sq: float = cursor_xz.distance_squared_to(ent_xz)
		if dist_sq <= best_dist_sq:
			best_dist_sq = dist_sq
			best = ent
	return best

func try_grab(target: GrabbableEntityScript) -> bool:
	if held_entity != null or target == null or target.is_grabbed:
		return false
	held_entity = target
	held_entity.grab()
	_sync_held_position()
	entity_grabbed.emit(held_entity)
	return true

func release_held() -> GrabbableEntityScript:
	if held_entity == null:
		return null
	var dropped: GrabbableEntityScript = held_entity
	held_entity = null
	dropped.release(Vector3.ZERO)
	_sync_held_position()
	entity_dropped.emit(dropped)
	return dropped

func throw_held(aim_dir: Vector3 = Vector3.ZERO, base_power: float = 14.0) -> GrabbableEntityScript:
	if held_entity == null:
		return null
	var thrown: GrabbableEntityScript = held_entity
	held_entity = null
	var dir: Vector3 = aim_dir if aim_dir.length_squared() > 0.01 else last_move_dir
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	# Lighter objects (fish, grain) fly farther than heavy trees/rocks
	var mass_factor: float = clampf(70.0 / maxf(thrown.mass_kg, 10.0), 0.55, 1.5)
	var launch_vel := Vector3(dir.x * base_power * mass_factor, 7.5 * mass_factor, dir.z * base_power * mass_factor)
	thrown.release(launch_vel)
	_sync_held_position()
	entity_thrown.emit(thrown, launch_vel)
	return thrown
