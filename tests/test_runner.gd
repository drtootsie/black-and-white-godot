extends SceneTree

const MiracleSystemScript = preload("res://scripts/miracle_system.gd")
const TotemVillageScript = preload("res://scripts/totem_village.gd")
const CreatureCompanionScript = preload("res://scripts/creature_companion.gd")
const CreatureSandboxScript = preload("res://scripts/creature_sandbox.gd")
const GrabbableEntityScript = preload("res://scripts/grabbable_entity.gd")
const GodHandScript = preload("res://scripts/god_hand.gd")
const GameWorld3DScript = preload("res://scripts/game_world_3d.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_miracle_radial_wheel_selection",
		"test_miracle_stick_gesture_recognition",
		"test_miracle_casting_consumes_belief",
		"test_totem_worship_generates_belief",
		"test_totem_village_miracle_reaction",
		"test_creature_initial_traits_and_alignment",
		"test_creature_pet_reinforcement",
		"test_creature_slap_reinforcement",
		"test_creature_behavior_selection_adapts",
		"test_creature_sandbox_actions",
		"test_god_hand_entity_types",
		"test_god_hand_cursor_movement",
		"test_god_hand_grab_and_drop",
		"test_god_hand_throw_physics",
		"test_god_hand_world_spawns_all_types",
	]:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)

func test_autoloads() -> bool:
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	assert_true(gs != null, "GameState autoload present")
	assert_true(am != null, "AudioManager autoload present")
	gs.start_new_run(42)
	assert_true(gs.run_active and gs.run_seed == 42, "GameState start_new_run works")
	return true

func test_input_actions() -> bool:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "action_primary", "action_secondary", "action_special", "action_turbo", "pause"]:
		assert_true(InputMap.has_action(action), "InputMap has %s" % action)
	return true

func test_main_scene_instantiates() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert_true(packed != null, "main.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "main.tscn instantiates")
	inst.queue_free()
	return true

func test_miracle_radial_wheel_selection() -> bool:
	var ms := MiracleSystemScript.new()
	var m1: int = ms.select_by_stick(Vector2(1.0, 0.2))
	var m2: int = ms.select_by_stick(Vector2(-1.0, -0.2))
	assert_true(m1 != m2, "Radial wheel selects distinct miracles for opposite stick angles")
	var cycled: int = ms.cycle_miracle(1)
	assert_true(cycled != m2, "Cycle miracle advances radial wheel")
	ms.free()
	return true

func test_miracle_stick_gesture_recognition() -> bool:
	var ms := MiracleSystemScript.new()
	ms.record_stick_vector(Vector2(0.0, -1.0)) # UP
	ms.record_stick_vector(Vector2(1.0, 0.0))  # RIGHT -> HEAL
	var matched: int = ms.match_gesture()
	assert_true(matched == MiracleSystemScript.MiracleType.HEAL, "UP+RIGHT stick gesture matches HEAL")
	ms.clear_gesture()
	ms.record_stick_vector(Vector2(-1.0, 0.0)) # LEFT
	ms.record_stick_vector(Vector2(1.0, 0.0))  # RIGHT -> LIGHTNING
	assert_true(ms.match_gesture() == MiracleSystemScript.MiracleType.LIGHTNING, "LEFT+RIGHT stick gesture matches LIGHTNING")
	ms.free()
	return true

func test_miracle_casting_consumes_belief() -> bool:
	var ms := MiracleSystemScript.new()
	var fail_res: Dictionary = ms.cast_miracle(MiracleSystemScript.MiracleType.LIGHTNING, 10.0)
	assert_true(not bool(fail_res.get("cast", true)), "Cast fails when belief is insufficient")
	var ok_res: Dictionary = ms.cast_miracle(MiracleSystemScript.MiracleType.HEAL, 50.0)
	assert_true(bool(ok_res.get("cast", false)), "Cast succeeds when belief is sufficient")
	assert_true(is_equal_approx(float(ok_res.get("remaining_belief", 0.0)), 35.0), "Cast deducts exact belief cost")
	ms.free()
	return true

func test_totem_worship_generates_belief() -> bool:
	var tv := TotemVillageScript.new()
	var start_belief: float = tv.belief
	tv.step_worship(2.0)
	assert_true(tv.belief > start_belief, "Totem worship generates belief over time")
	var before_pulse: float = tv.belief
	tv.pulse_totem(0.5)
	assert_true(tv.totem_height > 1.0 and tv.belief > before_pulse, "Pulsing totem raises height and grants belief")
	tv.free()
	return true

func test_totem_village_miracle_reaction() -> bool:
	var tv := TotemVillageScript.new()
	root.add_child(tv)
	tv.belief = 50.0
	var res: Dictionary = tv.cast_selected_miracle(MiracleSystemScript.MiracleType.HEAL)
	assert_true(bool(res.get("cast", false)), "TotemVillage casts HEAL miracle")
	assert_true(tv.miracles_cast_count == 1 and tv.alignment > 0.0, "Casting HEAL increments count and shifts alignment positive")
	tv.queue_free()
	return true

func test_creature_initial_traits_and_alignment() -> bool:
	var c := CreatureCompanionScript.new()
	assert_true(c.get_alignment_label() == "Neutral", "Creature starts Neutral")
	assert_true(c.get_trait("empathy") >= 0.0 and c.get_trait("aggression") >= 0.0, "Creature traits initialized")
	c.free()
	return true

func test_creature_pet_reinforcement() -> bool:
	var c := CreatureCompanionScript.new()
	var b: int = CreatureCompanionScript.BehaviorType.HELP_VILLAGER
	var before_w: float = c.get_behavior_weight(b)
	for i: int in range(3):
		c.apply_reinforcement(true, b)
	assert_true(c.get_behavior_weight(b) > before_w, "Petting increases behavior weight")
	assert_true(c.alignment >= 0.25 and c.get_alignment_label() == "Good", "Petting shifts alignment to Good")
	assert_true(c.get_trait("empathy") > 0.5, "Petting increases empathy trait")
	c.free()
	return true

func test_creature_slap_reinforcement() -> bool:
	var c := CreatureCompanionScript.new()
	var b: int = CreatureCompanionScript.BehaviorType.THROW_ROCK
	var before_w: float = c.get_behavior_weight(b)
	for i: int in range(3):
		c.apply_reinforcement(false, b)
	assert_true(c.get_behavior_weight(b) < before_w, "Slapping decreases behavior weight")
	assert_true(c.alignment <= -0.25 and c.get_alignment_label() == "Evil", "Slapping shifts alignment to Evil")
	assert_true(c.get_trait("aggression") > 0.2, "Slapping increases aggression trait")
	c.free()
	return true

func test_creature_behavior_selection_adapts() -> bool:
	var c := CreatureCompanionScript.new()
	var dance: int = CreatureCompanionScript.BehaviorType.DANCE
	c.apply_reinforcement(true, dance)
	c.apply_reinforcement(true, dance)
	assert_true(c.choose_best_behavior() == dance, "Creature prefers reinforced behavior")
	c.free()
	return true

func test_creature_sandbox_actions() -> bool:
	var sb := CreatureSandboxScript.new()
	root.add_child(sb)
	sb.handle_trigger_behavior()
	sb.handle_pet()
	assert_true(sb.creature.training_history_count == 1, "Sandbox pet records training")
	sb.handle_slap()
	assert_true(sb.creature.training_history_count == 2, "Sandbox slap records training")
	sb.queue_free()
	return true

func test_god_hand_entity_types() -> bool:
	var types: Array[int] = [
		GrabbableEntityScript.EntityType.VILLAGER,
		GrabbableEntityScript.EntityType.TREE,
		GrabbableEntityScript.EntityType.ROCK,
		GrabbableEntityScript.EntityType.FISH,
		GrabbableEntityScript.EntityType.GRAIN,
	]
	for t: int in types:
		var ent := GrabbableEntityScript.new()
		ent.configure(t)
		assert_true(ent.mass_kg > 0.0, "Entity type %d has positive mass" % t)
		ent.free()
	return true

func test_god_hand_cursor_movement() -> bool:
	var hand := GodHandScript.new()
	hand.position = Vector3.ZERO
	hand.move_cursor(Vector2(1.0, 0.0), 0.5, false)
	assert_true(hand.position.x > 5.0, "GodHand moves right with stick input")
	hand.move_cursor(Vector2(1.0, 0.0), 10.0, true)
	assert_true(is_equal_approx(hand.position.x, hand.arena_half_extent), "GodHand clamps to arena bounds")
	hand.free()
	return true

func test_god_hand_grab_and_drop() -> bool:
	var hand := GodHandScript.new()
	var ent := GrabbableEntityScript.new()
	ent.configure(GrabbableEntityScript.EntityType.GRAIN, "Test Grain")
	ent.position = Vector3(1.0, 0.0, 0.0)
	var list: Array = [ent]
	var found: GrabbableEntityScript = hand.find_nearest_grabbable(list)
	assert_true(found == ent, "GodHand finds nearest grabbable within radius")
	assert_true(hand.try_grab(found), "GodHand grabs target")
	assert_true(ent.is_grabbed and hand.held_entity == ent, "Held entity state set")
	hand.move_cursor(Vector2(0.0, 1.0), 0.25, false)
	assert_true(is_equal_approx(ent.position.z, hand.position.z), "Held entity follows cursor")
	var dropped: GrabbableEntityScript = hand.release_held()
	assert_true(dropped == ent and not ent.is_grabbed and hand.held_entity == null, "Release drops held entity")
	ent.free()
	hand.free()
	return true

func test_god_hand_throw_physics() -> bool:
	var hand := GodHandScript.new()
	var fish := GrabbableEntityScript.new()
	fish.configure(GrabbableEntityScript.EntityType.FISH, "Trout")
	fish.position = Vector3.ZERO
	hand.try_grab(fish)
	var thrown: GrabbableEntityScript = hand.throw_held(Vector3(1.0, 0.0, 0.0), 12.0)
	assert_true(thrown == fish and fish.times_thrown == 1, "Throw increments times_thrown")
	assert_true(fish.velocity.x > 10.0 and fish.velocity.y > 5.0, "Throw imparts arc velocity")
	for i: int in range(120):
		fish.step_physics(0.05)
	assert_true(fish.is_grounded and is_equal_approx(fish.position.y, 0.0), "Thrown entity settles back on ground")
	fish.free()
	hand.free()
	return true

func test_god_hand_world_spawns_all_types() -> bool:
	var world := GameWorld3DScript.new()
	root.add_child(world)
	var seen: Dictionary = {}
	for ent in world.entities:
		seen[int(ent.entity_type)] = true
	assert_true(seen.size() == 5, "GameWorld3D spawns all 5 grabbable entity types")
	assert_true(world.god_hand != null, "GameWorld3D creates GodHand")
	world.queue_free()
	return true
