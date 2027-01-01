extends Control

const CreatureSandboxScript = preload("res://scripts/creature_sandbox.gd")

var _sandbox: Node3D = null
var _hud_label: Label = Label.new()
var _status_label: Label = Label.new()

func _ready() -> void:
	_sandbox = CreatureSandboxScript.new()
	_sandbox.name = "CreatureSandbox"
	_sandbox.status_updated.connect(_on_status_updated)
	_sandbox.action_feedback.connect(_on_action_feedback)
	add_child(_sandbox)

	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(top_bar)

	var vbox := VBoxContainer.new()
	top_bar.add_child(vbox)

	_hud_label.text = "Black & White Godot — Creature Companion | Left Stick/WASD: Move | A/Space: Pet | B/E: Slap | X/Q: Perform Behavior"
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_hud_label)

	_status_label.text = "Kibo is Neutral (0.00) | Press X/Q to trigger a behavior, then Pet (A) or Slap (B)"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	GameState.start_new_run()

func _unhandled_input(event: InputEvent) -> void:
	if _sandbox == null:
		return
	if event.is_action_pressed("action_primary"):
		_sandbox.handle_pet()
	elif event.is_action_pressed("action_secondary"):
		_sandbox.handle_slap()
	elif event.is_action_pressed("action_special"):
		_sandbox.handle_trigger_behavior()

func _on_action_feedback(points: int) -> void:
	if points > 0:
		GameState.add_score(points)
	AudioManager.play_confirm()

func _on_status_updated(text: String) -> void:
	_status_label.text = "%s | Score: %d" % [text, GameState.score]
