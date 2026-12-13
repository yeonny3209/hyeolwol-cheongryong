@tool
class_name Shelter
extends RoomArea
## 쉼터(저장 지점). 앞에서 상호작용(W)하면 체력이 가득 차고, 기록되며, 쓰러지면 여기서 다시 선다. (GDD 3.1, 3.4)
## 그림은 임시로 그린 돌 등롱이다.

const ACTION: StringName = &"interact"
const LANTERN_WIDTH: float = 16.0
const LANTERN_HEIGHT: float = 30.0
const STONE: Color = Color(0.42, 0.42, 0.48)
const STONE_DARK: Color = Color(0.22, 0.22, 0.28)
const FLAME: Color = Color(1.0, 0.78, 0.40)
const GLOW_RADIUS: float = 26.0
const FLARE_TIME: float = 0.8
const HINT_FONT_SIZE: int = 9
const HINT_RISE: float = 12.0
const DONE_TEXT: String = "쉬었다 · 기록했다"
const DONE_TIME: float = 1.6
const REST_SOUND: StringName = &"awake_end"
## 등롱 불빛이 주변 지형과 인물을 비춘다. 쉬면 잠깐 환해진다.
const LIGHT_REACH: float = 96.0
const LIGHT_POWER: float = 0.9
const LIGHT_FLARE: float = 1.2
const LIGHT_WAVER: float = 0.2

var _player: Player
var _hint: Label
var _flare: float = 0.0
var _done_left: float = 0.0
var _light: FxLight


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_hint = Label.new()
	_hint.add_theme_font_override(&"font", MenuType.TEXT)
	_hint.add_theme_font_size_override(&"font_size", HINT_FONT_SIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(120.0, 14.0)
	_hint.position = Vector2(size.x * 0.5 - 60.0, size.y - LANTERN_HEIGHT - HINT_RISE - 14.0)
	_hint.visible = false
	add_child(_hint)
	_light = FxLight.ambient(self, Vector2(size.x * 0.5, size.y - 20.0), FLAME, LIGHT_REACH, LIGHT_POWER, LIGHT_WAVER)


## 쉼터의 저장 이름. 어느 방의 어느 쉼터인지 알 수 있게 방 씬 경로를 붙인다.
func place_id() -> String:
	var owner_room: Room = room()
	var scene: String = owner_room.scene_file_path if owner_room != null else ""
	return scene + Room.PLACE_SEPARATOR + String(name)


func arrival_point() -> Vector2:
	return global_position + Vector2(size.x * 0.5, size.y)


func arrival_facing() -> int:
	return 1


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_flare = maxf(_flare - delta / FLARE_TIME, 0.0)
	_done_left = maxf(_done_left - delta, 0.0)
	if _player != null and _player.health > 0 and Input.is_action_just_pressed(ACTION):
		rest(_player)
	_update_hint()
	_light.energy = LIGHT_POWER + _flare * LIGHT_FLARE
	queue_redraw()


## 체력을 채우고 이 자리를 세이브에 적는다.
func rest(player: Player) -> void:
	player.set_health(player.max_health)
	if SaveManager.data != null:
		SaveManager.data.rest_at(place_id())
		SaveManager.save()
	_flare = 1.0
	_done_left = DONE_TIME
	Sfx.play(REST_SOUND)


## 플레이어가 쉼터 앞에 서 있는가 (부적을 바꿔 낄 수 있는가)
func occupied() -> bool:
	return _player != null


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


func _update_hint() -> void:
	_hint.visible = _player != null or _done_left > 0.0
	_hint.text = DONE_TEXT if _done_left > 0.0 else "%s  쉬기" % InputLabel.of(ACTION)


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	var light: float = 0.55 + 0.45 * _flare
	draw_circle(base + Vector2(0.0, -LANTERN_HEIGHT + 9.0), GLOW_RADIUS * (1.0 + _flare * 0.6), Color(FLAME, 0.10 * light))
	# 받침, 기둥, 불집, 지붕 순서로 쌓는다
	draw_rect(Rect2(base + Vector2(-LANTERN_WIDTH * 0.5, -4.0), Vector2(LANTERN_WIDTH, 4.0)), STONE_DARK)
	draw_rect(Rect2(base + Vector2(-3.0, -16.0), Vector2(6.0, 12.0)), STONE)
	draw_rect(Rect2(base + Vector2(-6.0, -24.0), Vector2(12.0, 8.0)), STONE_DARK)
	draw_rect(Rect2(base + Vector2(-3.0, -22.0), Vector2(6.0, 5.0)), Color(FLAME, light))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-9.0, -24.0), base + Vector2(0.0, -LANTERN_HEIGHT), base + Vector2(9.0, -24.0)]), STONE)
