class_name MapView
extends Control
## 세계 지도 (GDD 3.1). 가 본 방만 그리고, 가 보지 않은 방으로 나가는 문은 바깥으로 삐친 짧은 선으로 남겨 갈 곳을 알린다.
## 쉼터, 보스, 아직 줍지 않은 체력 증가 아이템을 표시하고 지금 방과 단풍의 자리를 깜빡여 보여 준다.
## 초점을 받으면 이동 키로 둘러보고 점프(확인) 키나 마우스 휠로 확대 단계를 바꾼다. 끌어서 옮길 수도 있다.

signal back

const ZOOMS: Array[float] = [4.0, 8.0, 14.0]
const START_ZOOM: int = 1
const CELL_RATIO: float = 180.0 / 320.0
const PAN_SPEED: float = 240.0
const BLINK_SPEED: float = 4.0
const FILL: Color = Color(0.03, 0.03, 0.045, 0.94)
const LINE: Color = Color(0.85, 0.82, 0.78, 0.9)
const LANTERN: Color = Color(1.0, 0.70, 0.30)
const BOSS: Color = Color(0.95, 0.20, 0.18)
const BOSS_DONE: Color = Color(0.45, 0.42, 0.44)
const HEART: Color = Color(0.96, 0.35, 0.42)
const PLAYER_DOT: Color = Color(1.0, 1.0, 1.0)
## 구역마다 방을 칠하는 색 (0은 수련장)
## 0 설송암(새벽 산), 1 풍령촌(주홍), 2 월죽림(푸른 밤), 3 수몰 사원(청록), 4 적월성(핏빛), 5 천수문 옛터(잿빛), 6 천문(금빛)
const ZONE_TINTS: Array[Color] = [
	Color(0.56, 0.46, 0.40), Color(0.66, 0.40, 0.24), Color(0.30, 0.40, 0.58),
	Color(0.26, 0.54, 0.52), Color(0.64, 0.24, 0.24), Color(0.52, 0.52, 0.54), Color(0.70, 0.60, 0.32),
]
const TEXT_SIZE: int = 10

var _center: Vector2 = Vector2.ZERO
var _zoom: int = START_ZOOM
var _clock: float = 0.0
var _here: String = ""
var _here_spot: Vector2 = Vector2(0.5, 0.5)
var _dragging: bool = false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_find_here()
	recenter()


## 지금 있는 방을 가운데에 둔다
func recenter() -> void:
	if WorldMap.ROOMS.has(_here):
		var cell: Array = WorldMap.ROOMS[_here]["cell"]
		_center = Vector2(cell[0] + cell[2] * _here_spot.x, cell[1] + cell[3] * _here_spot.y)


func _find_here() -> void:
	var room := get_tree().current_scene as Room
	if room == null:
		return
	_here = room.room_id()
	if room.player != null and room.size.x > 0.0:
		_here_spot = (room.player.global_position / room.size).clamp(Vector2.ZERO, Vector2.ONE)


func _process(delta: float) -> void:
	_clock += delta
	if has_focus():
		_pan(delta)
	queue_redraw()


func _pan(delta: float) -> void:
	var push := Vector2(
		Input.get_axis(&"move_left", &"move_right") + Input.get_axis(&"ui_left", &"ui_right"),
		Input.get_axis(&"interact", &"move_down") + Input.get_axis(&"ui_up", &"ui_down"))
	if push != Vector2.ZERO:
		_center += push.limit_length(1.0) * PAN_SPEED * delta / _cell_size().x * Vector2(1.0, 1.0 / CELL_RATIO)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		accept_event()
		back.emit()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"jump"):
		accept_event()
		_zoom = (_zoom + 1) % ZOOMS.size()
		Sfx.play(&"ui_move")
	elif event is InputEventMouseButton:
		_mouse(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		_center -= (event as InputEventMouseMotion).relative / _cell_size()
		accept_event()


func _mouse(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_zoom = mini(_zoom + 1, ZOOMS.size() - 1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom = maxi(_zoom - 1, 0)
		MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if event.pressed:
				grab_focus()
	accept_event()


func _cell_size() -> Vector2:
	return Vector2(ZOOMS[_zoom], ZOOMS[_zoom] * CELL_RATIO)


func _to_screen(cell: Vector2) -> Vector2:
	return size * 0.5 + (cell - _center) * _cell_size()


func _visited() -> Array:
	if SaveManager.data == null:
		return [_here]
	return SaveManager.data.visited_rooms


# --- 그리기 ---

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FILL)
	var seen: Array = _visited()
	for id: String in WorldMap.ROOMS:
		if id in seen:
			_draw_room(id, WorldMap.ROOMS[id], seen)
	for id: String in WorldMap.ROOMS:
		if id in seen:
			_draw_marks(id, WorldMap.ROOMS[id])
	_draw_here()
	_draw_caption()


func _room_rect(room: Dictionary) -> Rect2:
	var cell: Array = room["cell"]
	return Rect2(_to_screen(Vector2(cell[0], cell[1])), Vector2(cell[2], cell[3]) * _cell_size())


func _draw_room(id: String, room: Dictionary, seen: Array) -> void:
	var rect: Rect2 = _room_rect(room).grow(-0.5)
	var tint: Color = ZONE_TINTS[clampi(int(room["zone"]), 0, ZONE_TINTS.size() - 1)]
	draw_rect(rect, tint.darkened(0.45 if id != _here else 0.1))
	draw_rect(rect, Color(tint.lightened(0.35), 0.9), false, 1.0)
	for door: Array in room["doors"]:
		_draw_door(room, door, String(door[2]) in seen)


## 문: 가 본 방끼리는 이음매를 밝히고, 안 가 본 쪽으로는 바깥으로 짧게 삐친다
func _draw_door(room: Dictionary, door: Array, known: bool) -> void:
	var cell: Array = room["cell"]
	var k: float = float(door[1]) + 0.5
	var at := Vector2.ZERO
	var out := Vector2.ZERO
	match String(door[0]):
		"L": at = Vector2(cell[0], cell[1] + k); out = Vector2.LEFT
		"R": at = Vector2(cell[0] + cell[2], cell[1] + k); out = Vector2.RIGHT
		"T": at = Vector2(cell[0] + k, cell[1]); out = Vector2.UP
		"B": at = Vector2(cell[0] + k, cell[1] + cell[3]); out = Vector2.DOWN
	var p: Vector2 = _to_screen(at)
	var reach: float = maxf(_cell_size().x * 0.25, 2.0)
	if known:
		draw_line(p - out * 1.5, p + out * 1.5, LINE, 2.0)
	else:
		draw_line(p, p + out * reach, Color(LINE, 0.75), 1.0)


func _draw_marks(id: String, room: Dictionary) -> void:
	var center: Vector2 = _room_rect(room).get_center()
	var s: float = clampf(_cell_size().x * 0.22, 2.0, 4.0)
	var offset: float = 0.0
	if room["shelter"]:
		draw_rect(Rect2(center + Vector2(offset - s * 0.5, -s * 0.7), Vector2(s, s * 1.4)), LANTERN)
		offset += s * 2.0
	if room["boss"]:
		var done: bool = GameState.boss_defeated(int(room.get("boss_id", room["zone"])))
		var c: Vector2 = center + Vector2(offset, 0.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), BOSS_DONE if done else BOSS)
		offset += s * 2.0
	if room["item"] and not _item_taken(id):
		var c: Vector2 = center + Vector2(offset, 0.0)
		draw_rect(Rect2(c - Vector2(s * 0.5, s * 0.15), Vector2(s, s * 0.3)), HEART)
		draw_rect(Rect2(c - Vector2(s * 0.15, s * 0.5), Vector2(s * 0.3, s)), HEART)


func _item_taken(id: String) -> bool:
	if SaveManager.data == null:
		return false
	for taken in SaveManager.data.health_items:
		if taken.begins_with(id + "/"):
			return true
	return false


func _draw_here() -> void:
	if not WorldMap.ROOMS.has(_here):
		return
	var rect: Rect2 = _room_rect(WorldMap.ROOMS[_here])
	var pulse: float = 0.55 + 0.45 * sin(_clock * BLINK_SPEED)
	var accent: Color = ConceptLook.current().accent
	draw_rect(rect.grow(1.0), Color(accent, pulse), false, 2.0)
	var dot: Vector2 = rect.position + rect.size * _here_spot
	draw_circle(dot, 2.5, Color(PLAYER_DOT, pulse))


func _draw_caption() -> void:
	if not WorldMap.ROOMS.has(_here):
		return
	var room: Dictionary = WorldMap.ROOMS[_here]
	var zone: String = WorldMap.ZONE_NAMES[clampi(int(room["zone"]), 0, WorldMap.ZONE_NAMES.size() - 1)]
	MenuType.write_over_art(self, MenuType.TEXT, "%s · %s" % [zone, room["name"]], Vector2(size.x * 0.5, 18.0), TEXT_SIZE + 1, MenuType.PAPER, 3)
