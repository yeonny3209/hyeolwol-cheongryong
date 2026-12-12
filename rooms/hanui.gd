@tool
class_name Hanui
extends RoomArea
## 바람의 아이 하늬 (GDD 2장). 쉼터 곁에 서 있고 전투에는 끼지 않으며 필드에서 따라다니지 않는다.
## 그 구역에서 처음 다가가면 만남 대사가 저절로 흐르고, 그 뒤로는 상호작용(W)으로 쉼터 대사를 한 줄씩 한다.
## 그림은 코드로 그린 임시 그림이다: 저고리와 치마, 바람에 날리는 긴 머리, 몸을 감도는 바람 띠.

const ACTION: StringName = &"interact"
const HINT_TEXT: String = "%s  이야기"
const HINT_SIZE: int = 9
const SKIN: Color = Color(0.97, 0.87, 0.78)
const HAIR: Color = Color(0.09, 0.09, 0.14)
const JEOGORI: Color = Color(0.93, 0.91, 0.86)
const CHIMA: Color = Color(0.46, 0.66, 0.84)
const GOREUM: Color = Color(0.82, 0.20, 0.22)
const RIBBON: Color = Color(0.55, 0.92, 0.88)
const SHOE: Color = Color(0.26, 0.20, 0.22)
const WIND: Color = Color(0.70, 0.95, 0.92)
const SWAY_SPEED: float = 1.7
const BOB_SPEED: float = 2.2
const WIND_SPEED: float = 1.3
## 대화를 닫은 키가 곧바로 다음 대화를 열지 않게 잠깐 쉰다
const REOPEN_GUARD: float = 0.35

static var _turn: int = 0

var _player: Player
var _hint: Label
var _clock: float = 0.0
var _talking: bool = false
var _facing: int = -1
var _rest: float = 0.0


func _ready() -> void:
	super()
	set_process(true)
	if Engine.is_editor_hint():
		return
	_hint = Label.new()
	_hint.add_theme_font_override(&"font", MenuType.TEXT)
	_hint.add_theme_font_size_override(&"font_size", HINT_SIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(100.0, 14.0)
	_hint.position = Vector2(size.x * 0.5 - 50.0, -16.0)
	_hint.visible = false
	add_child(_hint)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_rest = maxf(_rest - delta, 0.0)
	if _player != null:
		_facing = 1 if _player.global_position.x > global_position.x + size.x * 0.5 else -1
	_hint.visible = _player != null and not _talking
	_hint.text = HINT_TEXT % InputLabel.of(ACTION)
	if _player == null or _talking or _rest > 0.0 or _player.health <= 0:
		return
	if _should_meet():
		_talk(Story.meeting(zone(), GameState.concept), true)
	elif Input.is_action_just_pressed(ACTION):
		_turn += 1
		_talk(Story.shelter_line(zone(), GameState.concept, _turn), false)


func zone() -> int:
	var owner_room: Room = room()
	return owner_room.zone if owner_room != null else 1


## 세이브가 있는 게임에서 이 구역의 만남을 아직 보지 않았으면 다가가는 것만으로 시작한다.
func _should_meet() -> bool:
	return SaveManager.data != null and not SaveManager.data.has_seen(Story.SEEN_MEET % zone())


func _talk(lines: Array, meeting: bool) -> void:
	if lines.is_empty():
		return
	_talking = true
	# 대화 동안에는 게임이 멈춰 이 노드의 물리 처리가 돌지 않으므로 안내 글은 여기서 바로 숨긴다
	_hint.visible = false
	var box: DialogueBox = DialogueBox.play(self, lines, true)
	await box.finished
	if meeting and SaveManager.data != null:
		SaveManager.data.see(Story.SEEN_MEET % zone())
		SaveManager.save()
	_talking = false
	_rest = REOPEN_GUARD


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


func _draw() -> void:
	var bob: float = round(sin(_clock * BOB_SPEED) * 0.8)
	var sway: float = sin(_clock * SWAY_SPEED)
	draw_set_transform(Vector2(size.x * 0.5, size.y + bob), 0.0, Vector2(_facing, 1.0))
	_draw_wind(false)
	_draw_hair_tail(sway)
	_draw_body(sway)
	_draw_head()
	_draw_wind(true)
	draw_set_transform(Vector2.ZERO)


## 몸을 감도는 두 가닥 바람 띠. 뒤쪽 반은 몸 뒤에, 앞쪽 반은 몸 앞에 그린다.
func _draw_wind(front: bool) -> void:
	for strand in 2:
		var phase: float = _clock * WIND_SPEED + strand * PI
		var points := PackedVector2Array()
		for i in 9:
			var a: float = phase + i * 0.32
			var in_front: bool = sin(a) > 0.0
			if in_front != front:
				continue
			points.append(Vector2(cos(a) * (11.0 + strand * 2.0), -12.0 - strand * 9.0 + sin(a * 2.0) * 2.0))
		if points.size() >= 2:
			draw_polyline(points, Color(WIND, 0.35 if front else 0.18), 1.2)


func _draw_hair_tail(sway: float) -> void:
	var root := Vector2(-4.0, -28.0)
	var mid := Vector2(-8.0 + sway * 0.8, -22.0)
	var tip := Vector2(-11.0 + sway * 2.0, -15.0)
	draw_line(root, mid, HAIR, 3.0)
	draw_line(mid, tip, HAIR, 2.0)
	draw_rect(Rect2(tip + Vector2(-1.5, -1.0), Vector2(3.0, 4.0)), GOREUM)
	draw_rect(Rect2(Vector2(-6.0, -30.0), Vector2(2.0, 3.0)), RIBBON)


func _draw_body(sway: float) -> void:
	var hem: float = sway * 1.2
	draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -15.0), Vector2(4.0, -15.0), Vector2(8.0 + hem, -1.0), Vector2(-8.0 + hem, -1.0)]), CHIMA)
	draw_rect(Rect2(Vector2(-8.0 + hem, -3.0), Vector2(16.0, 2.0)), CHIMA.darkened(0.25))
	draw_line(Vector2(1.0, -14.0), Vector2(2.0 + hem, -3.0), CHIMA.lightened(0.18), 1.0)
	draw_rect(Rect2(Vector2(-4.0, -1.0), Vector2(3.0, 1.0)), SHOE)
	draw_rect(Rect2(Vector2(1.0, -1.0), Vector2(3.0, 1.0)), SHOE)
	draw_rect(Rect2(Vector2(-5.0, -22.0), Vector2(10.0, 8.0)), JEOGORI)
	draw_rect(Rect2(Vector2(-5.0, -15.0), Vector2(10.0, 1.0)), JEOGORI.darkened(0.15))
	draw_line(Vector2(-1.0, -22.0), Vector2(3.0, -18.0), Color.WHITE, 1.0)
	draw_line(Vector2(2.0, -18.0), Vector2(3.0 + sway, -11.0), GOREUM, 1.5)
	draw_rect(Rect2(Vector2(2.0, -21.0), Vector2(3.0, 6.0)), JEOGORI.darkened(0.06))
	draw_rect(Rect2(Vector2(3.0, -16.0), Vector2(2.0, 2.0)), SKIN)


func _draw_head() -> void:
	draw_circle(Vector2(0.0, -27.0), 5.5, HAIR)
	draw_circle(Vector2(1.6, -26.4), 3.9, SKIN)
	draw_rect(Rect2(Vector2(-1.0, -31.5), Vector2(5.5, 2.5)), HAIR)
	draw_rect(Rect2(Vector2(3.0, -27.5), Vector2(1.0, 1.6)), HAIR)
	draw_rect(Rect2(Vector2(3.2, -25.2), Vector2(1.6, 0.8)), Color(0.95, 0.55, 0.55, 0.8))
