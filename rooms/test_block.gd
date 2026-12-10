@tool
class_name TestBlock
extends StaticBody2D
## 프로토타입용 사각형 지형. 위치는 왼쪽 위 모서리 기준이고 크기만 정하면 충돌과 그림이 함께 맞춰진다.

@export var size: Vector2 = Vector2(64, 16):
	set(value):
		size = value
		_update_shape()
@export var color: Color = Color(0.3, 0.36, 0.34)

var _collision: CollisionShape2D


func _ready() -> void:
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	add_child(_collision)
	_update_shape()


func _update_shape() -> void:
	if _collision == null:
		return
	(_collision.shape as RectangleShape2D).size = size
	_collision.position = size * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
