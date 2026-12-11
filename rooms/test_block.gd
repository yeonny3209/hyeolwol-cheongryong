@tool
class_name TestBlock
extends StaticBody2D
## 프로토타입용 사각형 지형. 위치는 왼쪽 위 모서리 기준이고 크기만 정하면 충돌과 그림이 함께 맞춰진다.

const ONE_WAY_GROUP: StringName = &"one_way_platform"
const TILE: int = 16
const RIM_HEIGHT: float = 2.0
const SHADE_BANDS: int = 5
const TUFT_STEP: float = 7.0

@export var size: Vector2 = Vector2(64, 16):
	set(value):
		size = value
		_update_shape()
@export var color: Color = Color(0.3, 0.36, 0.34)
## 위에서만 밟히고 아래에서는 통과되는 얇은 발판 (S+Space로 내려갈 수 있다)
@export var one_way: bool = false

var _collision: CollisionShape2D


func _ready() -> void:
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	_collision.one_way_collision = one_way
	if one_way:
		add_to_group(ONE_WAY_GROUP)
	add_child(_collision)
	_update_shape()


func _update_shape() -> void:
	if _collision == null:
		return
	(_collision.shape as RectangleShape2D).size = size
	_collision.position = size * 0.5
	queue_redraw()


## 위는 달빛을 받고 아래로 갈수록 어두워지는 돌. 붉은 조명이 비칠 바탕이 되도록 채도를 낮춘다.
func _draw() -> void:
	var stone: Color = color.lerp(Color(0.20, 0.19, 0.27), 0.65)
	for i in SHADE_BANDS:
		var top: float = minf(i * TILE * 0.75, size.y)
		var band := Rect2(0.0, top, size.x, size.y - top)
		draw_rect(band, stone.darkened(0.18 + 0.13 * i))
	_draw_seams(stone.darkened(0.62))
	draw_rect(Rect2(0.0, 0.0, size.x, RIM_HEIGHT), stone.lightened(0.24))
	draw_rect(Rect2(0.0, RIM_HEIGHT, size.x, 1.0), stone.darkened(0.05))
	_draw_tufts(stone.lightened(0.10))


## 돌 사이 줄눈. 위치로 정해지는 값을 써서 다시 그려도 무늬가 바뀌지 않는다.
func _draw_seams(shade: Color) -> void:
	for row in int(size.y / TILE) + 1:
		var y: float = row * TILE + 9.0
		if y >= size.y:
			break
		var shift: float = float(posmod(row * 7, TILE * 2))
		var x: float = shift - TILE * 2
		while x < size.x:
			var from: float = maxf(x, 0.0)
			var to: float = minf(x + TILE * 2 - 3, size.x)
			if to > from:
				draw_rect(Rect2(from, y, to - from, 1.0), shade)
			if x > 0.0:
				draw_rect(Rect2(x - 2.0, y - TILE + 4.0, 1.0, TILE - 5.0), Color(shade, 0.6))
			x += TILE * 2


func _draw_tufts(shade: Color) -> void:
	if size.x < TILE * 2:
		return
	var count: int = int(size.x / TUFT_STEP)
	for i in count:
		var pick: int = posmod(int(position.x) * 13 + i * 37, 11)
		if pick > 5:
			continue
		var x: float = i * TUFT_STEP + pick
		var tall: float = 1.0 + pick % 3
		draw_rect(Rect2(x, -tall, 1.0, tall), shade)
