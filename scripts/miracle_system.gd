extends Node

signal wheel_selection_changed(miracle_type: int, miracle_name: String)
signal gesture_matched(miracle_type: int, miracle_name: String)
signal miracle_cast(miracle_type: int, miracle_name: String, remaining_belief: float)

enum MiracleType {
	HEAL,
	FOOD,
	RAIN,
	FIREBALL,
	LIGHTNING,
	SHIELD,
}

enum GestureDir {
	UP,
	DOWN,
	LEFT,
	RIGHT,
}

const MIRACLE_ORDER: Array[int] = [
	MiracleType.HEAL,
	MiracleType.FOOD,
	MiracleType.RAIN,
	MiracleType.FIREBALL,
	MiracleType.LIGHTNING,
	MiracleType.SHIELD,
]

const MIRACLE_DATA: Dictionary = {
	MiracleType.HEAL: {"name": "Heal", "cost": 15.0, "align": 0.08, "gesture": [GestureDir.UP, GestureDir.RIGHT]},
	MiracleType.FOOD: {"name": "Food", "cost": 20.0, "align": 0.05, "gesture": [GestureDir.DOWN, GestureDir.LEFT]},
	MiracleType.RAIN: {"name": "Rain", "cost": 25.0, "align": 0.04, "gesture": [GestureDir.UP, GestureDir.DOWN]},
	MiracleType.FIREBALL: {"name": "Fireball", "cost": 30.0, "align": -0.12, "gesture": [GestureDir.RIGHT, GestureDir.LEFT]},
	MiracleType.LIGHTNING: {"name": "Lightning", "cost": 40.0, "align": -0.15, "gesture": [GestureDir.LEFT, GestureDir.RIGHT]},
	MiracleType.SHIELD: {"name": "Shield", "cost": 35.0, "align": 0.10, "gesture": [GestureDir.DOWN, GestureDir.RIGHT]},
}

var wheel_open: bool = false
var selected_miracle: int = MiracleType.HEAL
var gesture_buffer: Array[int] = []

func get_miracle_name(miracle_type: int) -> String:
	var data: Dictionary = MIRACLE_DATA.get(miracle_type, {}) as Dictionary
	return str(data.get("name", "Unknown"))

func get_miracle_cost(miracle_type: int) -> float:
	var data: Dictionary = MIRACLE_DATA.get(miracle_type, {}) as Dictionary
	return float(data.get("cost", 20.0))

func get_miracle_alignment_delta(miracle_type: int) -> float:
	var data: Dictionary = MIRACLE_DATA.get(miracle_type, {}) as Dictionary
	return float(data.get("align", 0.0))

func select_by_stick(stick_vec: Vector2) -> int:
	if stick_vec.length() < 0.35:
		return selected_miracle
	var angle: float = atan2(stick_vec.y, stick_vec.x)
	if angle < 0.0:
		angle += TAU
	var sector_size: float = TAU / float(MIRACLE_ORDER.size())
	var idx: int = int(floor(angle / sector_size)) % MIRACLE_ORDER.size()
	selected_miracle = MIRACLE_ORDER[idx]
	wheel_selection_changed.emit(selected_miracle, get_miracle_name(selected_miracle))
	return selected_miracle

func cycle_miracle(step: int = 1) -> int:
	var cur_idx: int = MIRACLE_ORDER.find(selected_miracle)
	if cur_idx < 0:
		cur_idx = 0
	var next_idx: int = posmod(cur_idx + step, MIRACLE_ORDER.size())
	selected_miracle = MIRACLE_ORDER[next_idx]
	wheel_selection_changed.emit(selected_miracle, get_miracle_name(selected_miracle))
	return selected_miracle

func record_gesture_dir(dir: int) -> void:
	if gesture_buffer.size() > 0 and gesture_buffer[gesture_buffer.size() - 1] == dir:
		return
	gesture_buffer.append(dir)
	if gesture_buffer.size() > 4:
		gesture_buffer.pop_front()

func record_stick_vector(vec: Vector2) -> int:
	if vec.length() < 0.55:
		return -1
	var dir: int = GestureDir.RIGHT
	if absf(vec.x) >= absf(vec.y):
		dir = GestureDir.RIGHT if vec.x > 0.0 else GestureDir.LEFT
	else:
		dir = GestureDir.DOWN if vec.y > 0.0 else GestureDir.UP
	record_gesture_dir(dir)
	return dir

func match_gesture() -> int:
	if gesture_buffer.size() < 2:
		return -1
	var prev_dir: int = gesture_buffer[gesture_buffer.size() - 2]
	var last_dir: int = gesture_buffer[gesture_buffer.size() - 1]
	for m_type: int in MIRACLE_ORDER:
		var data: Dictionary = MIRACLE_DATA.get(m_type, {}) as Dictionary
		var pattern: Array = data.get("gesture", []) as Array
		if pattern.size() == 2 and int(pattern[0]) == prev_dir and int(pattern[1]) == last_dir:
			selected_miracle = m_type
			gesture_matched.emit(m_type, get_miracle_name(m_type))
			return m_type
	return -1

func clear_gesture() -> void:
	gesture_buffer.clear()

func cast_miracle(miracle_type: int, current_belief: float) -> Dictionary:
	var cost: float = get_miracle_cost(miracle_type)
	var m_name: String = get_miracle_name(miracle_type)
	if current_belief < cost:
		return {
			"cast": false,
			"cost": cost,
			"remaining_belief": current_belief,
			"alignment_delta": 0.0,
			"miracle_name": m_name,
		}
	var remaining: float = current_belief - cost
	var align_delta: float = get_miracle_alignment_delta(miracle_type)
	miracle_cast.emit(miracle_type, m_name, remaining)
	return {
		"cast": true,
		"cost": cost,
		"remaining_belief": remaining,
		"alignment_delta": align_delta,
		"miracle_name": m_name,
	}
