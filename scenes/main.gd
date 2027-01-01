extends Control

const GameWorld3DScript = preload("res://scripts/game_world_3d.gd")

var _world: Node3D = null
var _hud_label: Label = Label.new()
var _status_label: Label = Label.new()

func _ready() -> void:
	_world = GameWorld3DScript.new()
	_world.name = "GameWorld3D"
	_world.status_updated.connect(_on_world_status)
	_world.action_feedback.connect(_on_action_feedback)
	add_child(_world)

	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(top_bar)

	var vbox := VBoxContainer.new()
	top_bar.add_child(vbox)

	_hud_label.text = "Black & White Godot — God Hand | Left Stick/WASD: Move | A/Space: Grab/Drop | B/E: Throw | RB/Shift: Turbo"
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_hud_label)

	_status_label.text = "Move cursor over Villager, Tree, Rock, Fish, or Grain and press A / Space"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	GameState.start_new_run()

func _unhandled_input(event: InputEvent) -> void:
	if _world == null:
		return
	if event.is_action_pressed("action_primary"):
		_world.handle_primary_action()
	elif event.is_action_pressed("action_secondary"):
		_world.handle_secondary_action()

func _on_action_feedback(points: int) -> void:
	if points > 0:
		GameState.add_score(points)
	AudioManager.play_confirm()

func _on_world_status(text: String) -> void:
	_status_label.text = "%s | Score: %d" % [text, GameState.score]
