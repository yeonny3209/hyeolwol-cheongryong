@tool
class_name Hazard
extends RoomArea
## 가시. 닿으면 피해를 받고 직전 안전 지점으로 돌아간다. (GDD 3.4, 11.2)

const GROUP: StringName = &"hazard"
const HAZARD_LAYER: int = 32
const SPIKE_WIDTH: float = 8.0
const SPIKE_COLOR: Color = Color(0.70, 0.68, 0.74)
const SPIKE_DARK: Color = Color(0.22, 0.20, 0.26)
const TIP_COLOR: Color = Color(1.0, 0.90, 0.67)


func _ready() -> void:
	super()
	collision_layer = HAZARD_LAYER
	add_to_group(GROUP)


func _player_entered(_player: Player) -> void:
	var owner_room: Room = room()
	if owner_room != null:
		owner_room.hurt_by_hazard(self)


## 아래쪽 바닥에 박힌 뾰족한 날들. 그림 에셋이 생기면 바꾼다.
func _draw() -> void:
	draw_rect(Rect2(0.0, size.y - 3.0, size.x, 3.0), SPIKE_DARK)
	var count: int = maxi(int(size.x / SPIKE_WIDTH), 1)
	var width: float = size.x / count
	for i in count:
		var left: float = i * width
		var tip := Vector2(left + width * 0.5, 0.0)
		draw_colored_polygon(PackedVector2Array([Vector2(left, size.y), tip, Vector2(left + width, size.y)]), SPIKE_DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(left + 1.5, size.y), tip + Vector2(0.0, 2.0), Vector2(left + width * 0.5, size.y)]), SPIKE_COLOR)
		draw_line(tip, tip + Vector2(-width * 0.25, size.y * 0.5), TIP_COLOR, 1.2)
