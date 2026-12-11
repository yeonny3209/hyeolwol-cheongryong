@tool
class_name RoomArea
extends Area2D
## 방 안의 사각 감지 구역(문, 가시, 쉼터, 아이템)의 공통 부분. 위치는 왼쪽 위 모서리, 크기만 정하면 충돌이 맞춰진다.
## 플레이어(레이어 PLAYER)만 감지하고 자기 자신은 아무것도 막지 않는다.

const PLAYER_LAYER: int = 1

@export var size: Vector2 = Vector2(32, 32):
	set(value):
		size = value
		_fit_shape()
		queue_redraw()

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER
	monitorable = false
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_fit_shape()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _fit_shape() -> void:
	if _shape == null:
		return
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size * 0.5


## 이 구역이 속한 방. 시험 장면처럼 방 밖에 놓였으면 null이다.
func room() -> Room:
	var node: Node = get_parent()
	while node != null and not node is Room:
		node = node.get_parent()
	return node as Room


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_entered(body as Player)


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_exited(body as Player)


func _player_entered(_player: Player) -> void:
	pass


func _player_exited(_player: Player) -> void:
	pass
