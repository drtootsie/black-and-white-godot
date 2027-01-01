extends SceneTree

const CreatureCompanionScript = preload("res://scripts/creature_companion.gd")
const CreatureSandboxScript = preload("res://scripts/creature_sandbox.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_creature_initial_traits_and_alignment",
		"test_creature_pet_reinforcement",
		"test_creature_slap_reinforcement",
		"test_creature_behavior_selection_adapts",
		"test_creature_sandbox_actions",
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
