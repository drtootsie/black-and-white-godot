extends Control

const TotemVillageScript = preload("res://scripts/totem_village.gd")

var _village: Node3D = null
var _hud_label: Label = Label.new()
var _status_label: Label = Label.new()

func _ready() -> void:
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

	_hud_label.text = "Black & White Godot — Miracles & Totem | X/Q: Wheel | Stick: Select | RB+Stick: Gesture | A/Space: Cast | B/E: Worship Totem"
	_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_hud_label)

	_status_label.text = "Worshippers generating Belief at Totem | Press X/Q for Radial Wheel or A/Space to Cast"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	GameState.start_new_run()

func _unhandled_input(event: InputEvent) -> void:
	if _village == null:
		return
	if event.is_action_pressed("action_special"):
		_village.handle_toggle_wheel()
	elif event.is_action_pressed("action_primary"):
		_village.handle_cast_miracle()
	elif event.is_action_pressed("action_secondary"):
		_village.handle_worship_totem()

func _on_action_feedback(points: int) -> void:
	if points > 0:
		GameState.add_score(points)
	AudioManager.play_confirm()

func _on_status_updated(text: String) -> void:
	_status_label.text = "%s | Score: %d" % [text, GameState.score]
