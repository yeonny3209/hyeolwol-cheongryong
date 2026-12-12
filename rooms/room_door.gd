@tool
class_name RoomDoor
extends RoomArea
## 다른 방으로 이어지는 문. 방 가장자리에 세로로 길게 두고, 닿으면 상대 방의 같은 짝 문 옆에 선다.
## 문 바닥(사각형 아래 변)이 바닥 높이와 맞아야 도착한 자리가 땅 위가 된다.

enum Wall { LEFT, RIGHT, TOP, BOTTOM }

## 문이 방의 어느 쪽 벽에 있는지. 도착할 때 이 반대쪽(방 안)으로 떨어져 선다.
## TOP은 천장의 구멍(사다리로 오른다), BOTTOM은 바닥의 구멍(덮개 아래로 내려간다)이다.
@export var side: Wall = Wall.RIGHT
@export_file("*.tscn") var target_room: String = ""
## 상대 방에서 도착할 문 노드 이름
@export var target_door: StringName = &""

const TUNING: Tuning = preload("res://data/tuning.tres")
const EDITOR_COLOR: Color = Color(0.4, 0.8, 1.0, 0.25)
## 위아래 문으로 도착할 때 문 사각형에서 띄우는 거리와 몸의 키 (GDD 5장: 캐릭터 약 24×40)
const VERTICAL_GAP: float = 8.0
const BODY_HEIGHT: float = 40.0
## 사다리 없이 아래 문으로 올라왔을 때 밀어 올리는 속도 배율 (점프 속도 기준)
const RISE_BOOST: float = 1.3


func _player_entered(_player: Player) -> void:
	var owner_room: Room = room()
	if owner_room != null and target_room != "":
		owner_room.travel(target_room, target_door)


## 이 문으로 들어온 사람이 설 자리 (발 위치). 문 사각형 밖이라 도착하자마자 되돌아가지 않는다.
func arrival_point() -> Vector2:
	match side:
		Wall.LEFT:
			return global_position + Vector2(size.x + TUNING.ROOM_ARRIVE_INSET, size.y)
		Wall.RIGHT:
			return global_position + Vector2(-TUNING.ROOM_ARRIVE_INSET, size.y)
		Wall.TOP:
			return global_position + Vector2(size.x * 0.5, size.y + BODY_HEIGHT + VERTICAL_GAP)
	return global_position + Vector2(size.x * 0.5, -VERTICAL_GAP)


## 0이면 바라보던 쪽을 그대로 둔다.
func arrival_facing() -> int:
	match side:
		Wall.LEFT:
			return 1
		Wall.RIGHT:
			return -1
	return 0


## 사다리가 없을 때 아래 문으로 올라오면 구멍 위로 밀어 올린다.
func arrival_velocity() -> Vector2:
	if side == Wall.BOTTOM:
		return Vector2(0.0, -TUNING.jump_speed() * RISE_BOOST)
	return Vector2.ZERO


## 게임에서는 보이지 않고 에디터에서만 자리를 표시한다.
func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), EDITOR_COLOR)
