@tool
class_name MasterNpc
extends Node2D
## 설송 (GDD 2.3): 예순 중반, 흰 머리, 마른 몸, 지팡이. 프롤로그의 설송암에만 서 있다.
## 단풍이 산을 내려가면(1구역의 방을 한 번이라도 지나면) 설송암에서 보이지 않는다. 설송은 지름길로 천문에 먼저 갔다.
## 이따금 기침을 하고, 기침 직후 하늘의 금이 잠시 줄어든다 (GDD 2.9: 하늘 그림이 "sky_crack" 무리로 듣는다).
## 최종 보스 2페이즈에서는 마지막 힘으로 구름 손을 붙든 모습(holding)으로 하늘에 떠 있다 (GDD 3.5 천공).

const ROBE: Color = Color(0.80, 0.80, 0.78)
const ROBE_SHADE: Color = Color(0.58, 0.58, 0.60)
const SASH: Color = Color(0.32, 0.36, 0.42)
const SKIN: Color = Color(0.90, 0.78, 0.68)
const HAIR: Color = Color(0.94, 0.94, 0.92)
const CANE: Color = Color(0.36, 0.25, 0.16)
const COUGH_MIN: float = 6.0
const COUGH_MAX: float = 10.0
const COUGH_TIME: float = 0.6
const SKY_GROUP: StringName = &"sky_crack"

## 천공의 구름 손을 붙든 모습
var holding: bool = false
var _clock: float = 0.0
var _cough_left: float = COUGH_MIN
var _coughing: float = 0.0
var _facing: int = 1


func _ready() -> void:
	if Engine.is_editor_hint() or holding:
		return
	visible = not _left_the_mountain()


## 1구역의 방을 지난 적이 있으면 설송은 이미 떠났다.
static func _left_the_mountain() -> bool:
	if SaveManager.data == null:
		return false
	return SaveManager.data.visited_rooms.any(func(id: String) -> bool: return id.begins_with("z1_"))


func _process(delta: float) -> void:
	_clock += delta
	if not Engine.is_editor_hint() and visible and not holding:
		_cough_left -= delta
		_coughing = maxf(_coughing - delta, 0.0)
		if _cough_left <= 0.0:
			_cough()
		var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
		if player != null and absf(player.global_position.x - global_position.x) > 6.0:
			_facing = 1 if player.global_position.x > global_position.x else -1
	queue_redraw()


func _cough() -> void:
	_cough_left = randf_range(COUGH_MIN, COUGH_MAX)
	_coughing = COUGH_TIME
	get_tree().call_group(SKY_GROUP, &"cough")


func _draw() -> void:
	if holding:
		_draw_holding()
		return
	var bend: float = sin(_coughing / COUGH_TIME * PI * 3.0) * 1.5 if _coughing > 0.0 else 0.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing, 1.0))
	# 지팡이
	draw_line(Vector2(9.0, -34.0), Vector2(11.0, 0.0), CANE, 1.6)
	# 다리와 긴 도포
	draw_colored_polygon(PackedVector2Array([Vector2(-6.0, -30.0 + bend), Vector2(5.0, -30.0 + bend), Vector2(8.0, -1.0), Vector2(-8.0, -1.0)]), ROBE)
	draw_colored_polygon(PackedVector2Array([Vector2(0.5, -30.0 + bend), Vector2(5.0, -30.0 + bend), Vector2(8.0, -1.0), Vector2(1.0, -1.0)]), ROBE_SHADE)
	draw_rect(Rect2(Vector2(-6.0, -19.0 + bend), Vector2(12.0, 2.0)), SASH)
	draw_line(Vector2(4.0, -26.0 + bend), Vector2(9.0, -22.0), ROBE_SHADE, 2.2)
	# 머리: 흰 상투, 흰 수염
	var head := Vector2(1.5, -35.0 + bend * 1.4)
	draw_circle(head, 4.4, SKIN)
	draw_circle(head + Vector2(-1.5, -2.6), 3.8, HAIR)
	draw_circle(head + Vector2(-1.0, -6.8), 1.8, HAIR)
	draw_colored_polygon(PackedVector2Array([head + Vector2(1.0, 1.8), head + Vector2(5.0, 2.0), head + Vector2(2.6, 9.0)]), HAIR)
	draw_rect(Rect2(head + Vector2(2.0, -1.4), Vector2(1.2, 1.2)), Color(0.15, 0.12, 0.12))
	draw_set_transform(Vector2.ZERO)
	if _coughing > 0.0:
		MenuType.write_over_art(self, MenuType.TEXT, "콜록", Vector2(0.0, -52.0), 9, Color(MenuType.SOFT, minf(_coughing * 3.0, 1.0)), 2)


## 두 팔을 들어 구름 손을 붙들고 버틴다. 도포 자락이 아래로 흩날린다.
func _draw_holding() -> void:
	var strain: float = sin(_clock * 9.0) * 0.8
	var cloud := Vector2(0.0, -58.0)
	for i in 5:
		draw_circle(cloud + Vector2(-12.0 + i * 6.0, sin(_clock * 2.0 + i) * 1.5), 7.0 + (i % 2) * 2.0, Color(0.92, 0.90, 0.80, 0.9))
	for i in 4:
		var root: Vector2 = cloud + Vector2(-6.0 + i * 4.0, 6.0)
		draw_line(root, root + Vector2(-2.0 + i * 1.3, 10.0), Color(0.92, 0.90, 0.80), 2.0)
	draw_line(Vector2(-3.0, -30.0), Vector2(-6.0 + strain, -48.0), ROBE, 2.4)
	draw_line(Vector2(3.0, -30.0), Vector2(6.0 - strain, -48.0), ROBE, 2.4)
	var hem: float = sin(_clock * 6.0) * 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(-5.0, -32.0), Vector2(5.0, -32.0), Vector2(7.0 + hem, -4.0), Vector2(-7.0 + hem, -2.0)]), ROBE)
	draw_rect(Rect2(Vector2(-5.0, -22.0), Vector2(10.0, 2.0)), SASH)
	var head := Vector2(0.0, -36.0)
	draw_circle(head, 4.2, SKIN)
	draw_circle(head + Vector2(-1.0, -2.4), 3.6, HAIR)
	draw_colored_polygon(PackedVector2Array([head + Vector2(0.5, 1.8), head + Vector2(4.0, 2.0), head + Vector2(2.0, 8.0 + hem * 0.3)]), HAIR)
