extends CanvasLayer
## 수련 전용 시작 장면에서만 실행한다. 본편의 슬롯, 진행과 엔딩에 관여하지 않는다.

const ROOMS := [
	"res://rooms/test_room.tscn",
	"res://rooms/zone_1/z1_09.tscn", "res://rooms/zone_2/z2_09.tscn",
	"res://rooms/zone_3/z3_09.tscn", "res://rooms/zone_4/z4_09.tscn",
	"res://rooms/zone_5/z5_09.tscn", "res://rooms/zone_6/z6_08.tscn",
	"res://rooms/zone_6/z6_10.tscn",
]
const NAMES := ["수련장", "한백", "소랑", "청연", "염무", "묵설", "천관", "천공"]
const PAPER := Color(0.92, 0.91, 0.84)
const GOLD := Color(1.0, 0.79, 0.33)
var _index := 0
var _switching := false
var _canvas := Control.new()
var _result := ""
var _concept: StringName


func _ready() -> void:
	layer = 14
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_draw_guide)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_choose(0)


func _unhandled_key_input(event: InputEvent) -> void:
	if _switching or get_tree().paused or SaveManager.data != null:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.is_command_or_control_pressed() or key.alt_pressed:
		return
	var number: int = key.keycode - KEY_0
	if number >= 0 and number < ROOMS.size():
		get_viewport().set_input_as_handled()
		_choose(number)


func _choose(index: int) -> void:
	if _switching or SaveManager.data != null:
		return
	_switching = true
	_index = index
	_result = ""
	GameState.arrival = &"" if index == 0 else (&"DoorL3" if index == 7 else &"DoorL2")
	GameState.carried_health = -1
	var error := get_tree().change_scene_to_file(ROOMS[index])
	if error != OK:
		_switching = false
		push_error("수련장 이동 실패 " + ROOMS[index])
		return
	await get_tree().scene_changed
	var room := get_tree().current_scene as Room
	_switching = false
	# 방을 벗어나거나 사망해도 본편으로 넘어가지 않는다.
	for child in room.get_children():
		if child is RoomDoor:
			child.target_room = ""
		elif child is ConceptSwitcher:
			child.hide()
	room.player.died.disconnect(room._on_player_died)
	room.player.died.connect(_retry.bind(room))
	if index != 0:
		HanuiFollower.attach(room, room.player)
		var boss := room.get_node("Boss") as Boss
		var arena := room.get_node("Arena") as BossArena
		boss.defeated.disconnect(arena._on_defeated)
		boss.defeated.connect(_won)
	_canvas.queue_redraw()


func _retry(room: Room) -> void:
	_result = "다시 도전"
	_canvas.queue_redraw()
	room.player.set_physics_process(false)
	await get_tree().create_timer(room.player.tuning.DEATH_RESPAWN_DELAY).timeout
	if is_instance_valid(room) and get_tree().current_scene == room:
		_choose(_index)


func _won(_boss: Boss) -> void:
	_result = "승리"
	_canvas.queue_redraw()


func _process(_delta: float) -> void:
	if not _switching and get_tree().current_scene != null and not get_tree().current_scene is Room:
		queue_free()
		return
	if _concept != GameState.concept:
		_concept = GameState.concept
		_canvas.queue_redraw()


func _draw_guide() -> void:
	var size := get_viewport().get_visible_rect().size
	var y := size.y - 2.0
	_canvas.draw_rect(Rect2(0, y - 10, size.x, 12), Color(0.025, 0.022, 0.055, 0.91))
	var name_text := "혈월" if GameState.concept == GameState.CONCEPT_HYEOLWOL else "청룡"
	MenuType.write(_canvas, MenuType.TEXT, name_text + "   Tab 전환", Vector2(8, y), 9, PAPER)
	for i in NAMES.size():
		MenuType.write(_canvas, MenuType.TEXT, "%d  %s" % [i, NAMES[i]], Vector2(116 + i * 54, y), 9, GOLD if _index == i else PAPER)
	MenuType.write(_canvas, MenuType.TEXT, _result if _result != "" else "Esc 설정", Vector2(578, y), 9, GOLD)
