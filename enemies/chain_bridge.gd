class_name ChainBridge
extends Node2D
## 청룡이 이은 사슬이 만든 발판 (GDD 3.5 천관): 사슬 아래 끝에서 갑주의 가슴 높이까지 비스듬히 이어진 금빛 디딤돌.
## 아래에서 뛰어올라 지나갈 수 있고, 정한 시간이 지나면 흩어진다.

const STEPS: int = 4
const STEP_SIZE: Vector2 = Vector2(36.0, 6.0)
const LAYER: int = 4
const GOLD: Color = Color(0.96, 0.80, 0.36)
const FADE_TIME: float = 0.6

var _life: float = 0.0
var _clock: float = 0.0
var _spots: Array[Vector2] = []


## from(사슬 아래 끝)에서 to(갑주의 가슴)까지 디딤돌을 놓는다.
static func lay(host: Node, from: Vector2, to: Vector2, life: float) -> ChainBridge:
	var bridge := ChainBridge.new()
	bridge._life = life
	host.add_child(bridge)
	bridge.global_position = from
	for i in STEPS:
		var t: float = float(i + 1) / (STEPS + 1)
		var spot: Vector2 = (to - from) * t
		bridge._spots.append(spot)
		bridge._add_step(spot)
	return bridge


func _add_step(spot: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	var rect := RectangleShape2D.new()
	rect.size = STEP_SIZE
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.one_way_collision = true
	body.add_child(shape)
	body.position = spot
	add_child(body)


func _process(delta: float) -> void:
	_clock += delta
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha: float = minf(_life / FADE_TIME, 1.0)
	for spot in _spots:
		draw_rect(Rect2(spot - STEP_SIZE * 0.5, STEP_SIZE), Color(GOLD, 0.8 * alpha))
		draw_rect(Rect2(spot - STEP_SIZE * 0.5, Vector2(STEP_SIZE.x, 1.5)), Color(1, 1, 1, 0.6 * alpha))
		draw_circle(spot, 10.0 + sin(_clock * 4.0) * 2.0, Color(GOLD, 0.10 * alpha))
