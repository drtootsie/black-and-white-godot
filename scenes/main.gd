extends Control

const GameWorld3DScript = preload("res://scripts/game_world_3d.gd")
const CreatureSandboxScript = preload("res://scripts/creature_sandbox.gd")
const TotemVillageScript = preload("res://scripts/totem_village.gd")

var _world: Node3D = null
var _sandbox: Node3D = null
var _village: Node3D = null
var _hud_label: Label = Label.new()
var _status_label: Label = Label.new()

func _ready() -> void:
	_world = GameWorld3DScript.new()
	_world.name = "GameWorld3D"
	_world.status_updated.connect(_on_status_updated)
	_world.action_feedback.connect(_on_action_feedback)
	add_child(_world)

	_sandbox = CreatureSandboxScript.new()
	_sandbox.name = "CreatureSandbox"
	_sandbox.status_updated.connect(_on_status_updated)
	_sandbox.action_feedback.connect(_on_action_feedback)
	add_child(_sandbox)

	_village = TotemVillageScript.new()
	_village.name = "TotemVillage"
	_village.status_updated.connect(_on_status_updated)
	_village.action_feedback.connect(_on_action_feedback)
	add_child(_village)

	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(top_bar)

	var vbox := VBoxContainer.new()
	top_bar.add_child(vbox)

	_hud_label.text = "Black & White Godot | Stick/WASD: Move | A/Space: Grab/Pet/Cast | B/E: Throw/Slap/Worship | X/Q: Wheel/Behavior | RB/Shift: Turbo"
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_hud_label)

	_status_label.text = "God Hand, Creature Kibo, and Totem Village active | A/B/X to interact"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	GameState.start_new_run()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("action_primary"):
		if _world != null:
			_world.handle_primary_action()
		if _sandbox != null:
			_sandbox.handle_pet()
		if _village != null:
			_village.handle_cast_miracle()
	elif event.is_action_pressed("action_secondary"):
		if _world != null:
			_world.handle_secondary_action()
		if _sandbox != null:
			_sandbox.handle_slap()
		if _village != null:
			_village.handle_worship_totem()
	elif event.is_action_pressed("action_special"):
		if _sandbox != null:
			_sandbox.handle_trigger_behavior()
		if _village != null:
			_village.handle_toggle_wheel()

func _on_action_feedback(points: int) -> void:
	if points > 0:
		GameState.add_score(points)
	AudioManager.play_confirm()

func _on_status_updated(text: String) -> void:
	_status_label.text = "%s | Score: %d" % [text, GameState.score]
