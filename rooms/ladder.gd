@tool
class_name Ladder
extends RoomArea
## 사다리. 위(W)로 잡아 오르고 아래(S)로 내려간다. 꼭대기에는 보통 얇은 발판(덮개)을 두어 올라선 뒤 설 수 있게 한다.
## 사각형 위쪽 GRAB_ABOVE px은 꼭대기에 선 채로 사다리를 잡을 수 있게 덮개 위로 올려 둔 손잡이 자리다.

const GROUP: StringName = &"ladder"
const GRAB_ABOVE: float = 24.0
## 꼭대기에 섰다고 보는 높이 차(px)
const TOP_BAND: float = 6.0
const RAIL: Color = Color(0.36, 0.25, 0.17)
const RAIL_LIT: Color = Color(0.52, 0.38, 0.25)
const RUNG: Color = Color(0.46, 0.33, 0.22)
const RUNG_STEP: float = 10.0
const HALF_WIDTH: float = 9.0


func _ready() -> void:
	super()
	add_to_group(GROUP)
	z_index = -1


## 점이 들어 있는 사다리. 문으로 도착했을 때 사다리에 매달린 채 시작할지 고른다.
static func find_at(tree: SceneTree, point: Vector2) -> Ladder:
	for node in tree.get_nodes_in_group(GROUP):
		var ladder: Ladder = node as Ladder
		if ladder != null and Rect2(ladder.global_position, ladder.size).has_point(point):
			return ladder
	return null


func center_x() -> float:
	return global_position.x + size.x * 0.5


## 사다리 꼭대기(덮개 발판의 윗면) 높이
func top_y() -> float:
	return global_position.y + GRAB_ABOVE


func is_top_at(feet: Vector2) -> bool:
	return absf(feet.y - top_y()) <= TOP_BAND


func reaches_above(feet: Vector2) -> bool:
	return feet.y > top_y() + 2.0


func _player_entered(player: Player) -> void:
	player.set_ladder(self)


func _player_exited(player: Player) -> void:
	player.clear_ladder(self)


func _draw() -> void:
	var cx: float = size.x * 0.5
	var top: float = GRAB_ABOVE - 10.0
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(cx + side * HALF_WIDTH - 1.5, top, 3.0, size.y - top), RAIL)
		draw_rect(Rect2(cx + side * HALF_WIDTH - 1.5, top, 1.0, size.y - top), RAIL_LIT)
	var y: float = top + 4.0
	while y < size.y:
		draw_rect(Rect2(cx - HALF_WIDTH, y, HALF_WIDTH * 2.0, 2.0), RUNG)
		y += RUNG_STEP
