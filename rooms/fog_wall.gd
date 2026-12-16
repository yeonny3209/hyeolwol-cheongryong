@tool
class_name FogWall
extends StaticBody2D
## 안개 벽 (GDD 3.3): 길을 삼킨 짙은 안개. 통과 불가 벽(BLOCK_STORY)처럼 막아 혈월 Shift로도 지나가지 못한다.
## 하늬가 안개 길을 열면(2구역 보스 뒤) 걷힌다. 위치는 왼쪽 위 모서리다.

const LAYER: int = 16
const PUFFS: int = 9
const FOG: Color = Color(0.62, 0.74, 0.86)
const CLEAR_TIME: float = 1.2

@export var size: Vector2 = Vector2(16, 96):
	set(value):
		size = value
		queue_redraw()

var _clock: float = 0.0
var _thick: float = 1.0


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	if GameState.has_ability(GameState.ABILITY_FOG_PATH):
		_thick = 0.0
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)
	BlockerHint.attach(self, size)


func _process(delta: float) -> void:
	_clock += delta
	if _thick > 0.0:
		queue_redraw()


func _draw() -> void:
	if _thick <= 0.0:
		return
	for i in PUFFS:
		var t: float = float(i) / (PUFFS - 1)
		var at := Vector2(size.x * 0.5 + sin(_clock * 0.9 + i * 1.9) * 10.0, size.y * t)
		var radius: float = 18.0 + sin(_clock * 1.3 + i) * 4.0
		draw_circle(at, radius, Color(FOG, 0.16 * _thick))
		draw_circle(at, radius * 0.6, Color(FOG.lightened(0.2), 0.14 * _thick))
