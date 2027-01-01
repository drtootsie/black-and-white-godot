extends SceneTree

const MiracleSystemScript = preload("res://scripts/miracle_system.gd")
const TotemVillageScript = preload("res://scripts/totem_village.gd")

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
