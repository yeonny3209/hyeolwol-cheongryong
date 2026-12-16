@tool
class_name WindPlatform
extends StaticBody2D
## 바람 발판 (GDD 3.3): 하늘을 흐르는 바람이 뭉쳐 만든 얇은 발판. 바람 읽기를 얻어야 보이고 밟힌다.
## 아래에서 뛰어올라 지나갈 수 있다(한쪽 방향 충돌). 위치는 왼쪽 위 모서리다.

## 얇은 발판(땅과 같은 3번 레이어)
const LAYER: int = 4
const STREAKS: int = 4
const FLOW_SPEED: float = 26.0
const CORE: Color = Color(0.78, 0.97, 0.94, 0.55)
const EDGE: Color = Color(0.55, 0.90, 0.88, 0.30)
## 아직 바람을 읽지 못할 때 아주 가끔 스치는 기척 (편집기에서는 늘 보인다)
const HINT_ALPHA: float = 0.0

@export var size: Vector2 = Vector2(64, 8):
	set(value):
		size = value
		queue_redraw()

var _clock: float = 0.0
var _active: bool = true


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	_active = GameState.has_ability(GameState.ABILITY_WIND_READ)
	if not _active:
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	shape.one_way_collision = true
	add_child(shape)


## 바람 읽기로 보이고 밟히는 상태인가
func is_active() -> bool:
	return _active


func _process(delta: float) -> void:
	_clock += delta
	if _active or Engine.is_editor_hint():
		queue_redraw()


func _draw() -> void:
	if not _active and not Engine.is_editor_hint():
		return
	draw_rect(Rect2(Vector2(0.0, 1.0), Vector2(size.x, 3.0)), Color(CORE, 0.25))
	for i in STREAKS:
		var length: float = size.x * 0.35
		var x: float = fmod(_clock * FLOW_SPEED + i * size.x / STREAKS, size.x + length) - length
		var y: float = 1.0 + float(i % 2) * 2.0 + sin(_clock * 3.0 + i) * 0.6
		var a: float = maxf(x, 0.0)
		var b: float = minf(x + length, size.x)
		if b > a:
			draw_line(Vector2(a, y), Vector2(b, y), CORE if i % 2 == 0 else EDGE, 1.2)
