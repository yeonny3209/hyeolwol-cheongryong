@tool
class_name RoomDoor
extends RoomArea
## 다른 방으로 이어지는 문. 방 가장자리에 세로로 길게 두고, 닿으면 상대 방의 같은 짝 문 옆에 선다.
## 문 바닥(사각형 아래 변)이 바닥 높이와 맞아야 도착한 자리가 땅 위가 된다.

enum Wall { LEFT, RIGHT }

## 문이 방의 어느 쪽 벽에 있는지. 도착할 때 이 반대쪽(방 안)으로 떨어져 선다.
@export var side: Wall = Wall.RIGHT
@export_file("*.tscn") var target_room: String = ""
## 상대 방에서 도착할 문 노드 이름
@export var target_door: StringName = &""

const TUNING: Tuning = preload("res://data/tuning.tres")
const EDITOR_COLOR: Color = Color(0.4, 0.8, 1.0, 0.25)


func _player_entered(_player: Player) -> void:
	var owner_room: Room = room()
	if owner_room != null and target_room != "":
		owner_room.travel(target_room, target_door)


## 이 문으로 들어온 사람이 설 자리 (발 위치)
func arrival_point() -> Vector2:
	var inward: float = 1.0 if side == Wall.LEFT else -1.0
	var edge: float = size.x if side == Wall.LEFT else 0.0
	return global_position + Vector2(edge + inward * TUNING.ROOM_ARRIVE_INSET, size.y)


func arrival_facing() -> int:
	return 1 if side == Wall.LEFT else -1


## 게임에서는 보이지 않고 에디터에서만 자리를 표시한다.
func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), EDITOR_COLOR)
