@tool
class_name Gate
extends StaticBody2D
## 쇠살 문. 닫혀 있으면 통과 불가 벽(BLOCK_STORY)이라 어떤 이동기로도 못 지난다. (GDD 3.3)
## 보스 싸움터를 잠그고, 다음 구역으로 가는 길을 보스 처치 전까지 막고(GDD 3.1), 지름길을 한쪽에서만 열게 한다.
## 위치는 왼쪽 위 모서리다.

enum Opens {
	ARENA,  ## 평소엔 열려 있고 보스 싸움 동안만 닫힌다
	BOSS,   ## boss_zone의 보스를 쓰러뜨리면 열린다 (구역 사이 문)
	LEVER,  ## 지렛대를 당기면 열린다. 열린 것은 key로 세이브에 남는다 (지름길)
	NEVER,  ## 늘 닫혀 있다
	CHOSEN, ## 프롤로그에서 비급을 고르면 열린다 (설송암을 떠나는 문, GDD 2.6)
}

const GROUP: StringName = &"gate"
const LAYER: int = 16
const SLIDE_TIME: float = 0.55
const IRON: Color = Color(0.16, 0.15, 0.19)
const IRON_LIT: Color = Color(0.40, 0.38, 0.46)
const FRAME: Color = Color(0.28, 0.20, 0.16)
const BAR_GAP: float = 6.0
const SEAL: Color = Color(0.85, 0.12, 0.12)

@export var size: Vector2 = Vector2(16, 80):
	set(value):
		size = value
		_fit_shape()
		queue_redraw()
@export var opens: Opens = Opens.ARENA
@export var boss_zone: int = 1
## 지름길 이름. 세이브의 해금 목록에 "gate:이름"으로 남는다
@export var key: String = ""

var is_open: bool = true
## 그림에서 쇠살이 올라간 정도 (0 닫힘, 1 열림)
var _lift: float = 1.0
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	add_to_group(GROUP)
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_fit_shape()
	if Engine.is_editor_hint():
		return
	is_open = _starts_open()
	_lift = 1.0 if is_open else 0.0
	_shape.disabled = is_open
	# 닫힌 채로 길을 막는 문 앞에서는 W로 여는 방법을 알려 준다 (싸움터 문은 보스전 동안만 닫히니 뺀다)
	if opens != Opens.ARENA:
		BlockerHint.attach(self, size)


func _fit_shape() -> void:
	if _shape == null:
		return
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size * 0.5


func save_key() -> String:
	return "gate:" + key


func _starts_open() -> bool:
	match opens:
		Opens.BOSS:
			return GameState.boss_defeated(boss_zone)
		Opens.LEVER:
			return SaveManager.data != null and SaveManager.data.has_unlocked(save_key())
		Opens.NEVER:
			return false
		Opens.CHOSEN:
			return GameState.concept_chosen()
	return true


func open() -> void:
	if is_open:
		return
	is_open = true
	_shape.set_deferred(&"disabled", true)
	_slide(1.0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_shape.set_deferred(&"disabled", false)
	_slide(0.0)


func _slide(to: float) -> void:
	Sfx.play(&"gate")
	ScreenFx.shake(self, 0.2)
	FxField.mist(get_parent(), global_position + Vector2(size.x * 0.5, size.y), 6, size.x, 40.0, Color(0.6, 0.55, 0.5, 0.45), 0.6, 10.0)
	set_process(true)
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"_lift", to, SLIDE_TIME).set_trans(Tween.TRANS_QUAD)
	tween.finished.connect(queue_redraw)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		queue_redraw()
		set_process(_lift > 0.0 and _lift < 1.0)


## 위 문틀은 늘 보이고, 쇠살만 위로 말려 올라간다. 보스가 열어 주는 문에는 붉은 봉인이 붙어 있다.
func _draw() -> void:
	var hidden: float = size.y * _lift
	draw_rect(Rect2(Vector2(-3, -6), Vector2(size.x + 6, 6)), FRAME)
	draw_rect(Rect2(Vector2(-3, -6), Vector2(size.x + 6, 1)), FRAME.lightened(0.25))
	var bottom: float = size.y - hidden
	if bottom <= 0.5:
		return
	var x: float = 1.0
	while x < size.x - 1.0:
		draw_rect(Rect2(Vector2(x, 0), Vector2(3, bottom)), IRON)
		draw_rect(Rect2(Vector2(x, 0), Vector2(1, bottom)), IRON_LIT)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 0.5, bottom), Vector2(x + 1.5, bottom + 4.0), Vector2(x + 3.5, bottom)]), IRON_LIT)
		x += BAR_GAP
	var y: float = 10.0
	while y < bottom - 2.0:
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, 2)), IRON.lightened(0.1))
		y += 24.0
	if opens == Opens.BOSS and bottom > size.y * 0.5:
		var center := Vector2(size.x * 0.5, minf(size.y * 0.45, bottom - 14.0))
		draw_rect(Rect2(center + Vector2(-4, -10), Vector2(8, 20)), Color(0.92, 0.84, 0.62))
		draw_rect(Rect2(center + Vector2(-1, -7), Vector2(2, 14)), SEAL)
		draw_rect(Rect2(center + Vector2(-3, -3), Vector2(6, 2)), SEAL)
