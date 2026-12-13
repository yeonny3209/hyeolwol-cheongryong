@tool
class_name RoomTerrain
extends Node2D
## 방의 지형. 사각형 목록만 적어 두면 충돌과 그림을 함께 만든다. 구역(zone)마다 흙, 돌, 장식이 다르다.
## 그림은 한 번 만들어 한 번에 그리고, 지형이 바뀔 때만 다시 만든다. (웹에서는 그리는 호출 수가 곧 비용이다)
## 사각형끼리 맞닿은 면에는 풀이나 테두리를 그리지 않아 여러 사각형이 한 덩어리처럼 보인다.

## 충돌 레이어 (GDD 11.2): GROUND 4, WALL_PASSABLE 8, BLOCK_STORY 16
const GROUND_LAYER: int = 4
const PASSABLE_LAYER: int = 8
const STORY_LAYER: int = 16
const BACK_Z: int = -3

@export_range(0, 6) var zone: int = 1:
	set(value):
		zone = value
		_refresh()
## 밟고 막히는 땅과 벽 (GROUND)
@export var solids: Array[Rect2] = []:
	set(value):
		solids = value
		_refresh()
## 위에서만 밟히는 얇은 발판 (S+Space로 내려간다)
@export var platforms: Array[Rect2] = []:
	set(value):
		platforms = value
		_refresh()
## 혈월 Shift로만 지나는 얇은 벽 (WALL_PASSABLE, GDD 3.3: 두께는 96px보다 얇게)
@export var thin_walls: Array[Rect2] = []:
	set(value):
		thin_walls = value
		_refresh()
## 어떤 이동기로도 못 지나는 진행 차단 벽 (BLOCK_STORY)
@export var story_walls: Array[Rect2] = []:
	set(value):
		story_walls = value
		_refresh()
## 겉으로는 땅처럼 그리지만 속이 빈 곳 (금 간 벽 뒤의 숨은 방). 충돌은 없고, 벽이 무너지면 어두운 굴로 다시 그린다.
@export var hollows: Array[Rect2] = []:
	set(value):
		hollows = value
		_refresh()
## 구역 안에서 모습을 바꾸는 이름 (예: village는 대숲 대신 초가집과 울타리를 그린다)
@export var theme: StringName = &"":
	set(value):
		theme = value
		_refresh()
## 뒤쪽 장식(대나무, 기둥, 종유석...)을 흩는 씨앗. 같은 값이면 늘 같은 자리에 놓인다.
@export var decor_seed: int = 1:
	set(value):
		decor_seed = value
		_refresh()

var _front: ShapeBatch = ShapeBatch.new()
var _back_layer: TerrainBack
var _foliage: RoomFoliage
var _bodies: Array[Node] = []
## 무너진 벽 뒤로 드러난 숨은 방
var _opened: Array[Rect2] = []
## 지금 땅으로 칠하는 사각형 (닫힌 숨은 방은 바로 위 땅과 한 덩어리)
var _painted: Array[Rect2] = []


func _ready() -> void:
	_back_layer = TerrainBack.new()
	_back_layer.z_index = BACK_Z
	_back_layer.terrain = self
	add_child(_back_layer)
	_foliage = RoomFoliage.new()
	add_child(_foliage)
	if not Engine.is_editor_hint():
		_build_collision()
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	_front.clear()
	if _foliage != null:
		_foliage.batch.clear()
	var look: TerrainLook = TerrainLook.of(zone)
	_painted = _painted_solids()
	for area in _opened:
		look.paint_hollow(_front, area, decor_seed)
	for area in _painted:
		_paint_solid(area, look)
	for area in platforms:
		look.paint_platform(_front, area)
	for area in thin_walls:
		look.paint_thin_wall(_front, area)
	for area in story_walls:
		TerrainLook.paint_story_wall(_front, area)
	queue_redraw()
	if _foliage != null:
		_foliage.refresh(ZoneMood.of(zone).wind)
	if _back_layer != null:
		_back_layer.rebuild(look)


func _draw() -> void:
	_front.draw(self)


## 숨은 방을 연다 (금 간 벽이 무너졌을 때). 덮어 그리던 땅을 걷고 어두운 굴로 다시 그린다.
func open_hollow(area: Rect2) -> void:
	if area in hollows and not area in _opened:
		_opened.append(area)
		_refresh()


## 닫힌 숨은 방은 바로 위 땅과 같은 너비면 한 덩어리로 칠해야 띠 무늬가 이어져 감쪽같다.
func _painted_solids() -> Array[Rect2]:
	var painted: Array[Rect2] = solids.duplicate()
	for hollow in hollows:
		if hollow in _opened:
			continue
		var merged: bool = false
		for i in painted.size():
			var above: Rect2 = painted[i]
			if above.end.y == hollow.position.y and above.position.x == hollow.position.x and above.size.x == hollow.size.x:
				painted[i] = above.merge(hollow)
				merged = true
				break
		if not merged:
			painted.append(hollow)
	return painted


# --- 충돌 ---

func _build_collision() -> void:
	_add_body(solids, GROUND_LAYER, false)
	_add_body(thin_walls, PASSABLE_LAYER, false)
	_add_body(story_walls, STORY_LAYER, false)
	# 얇은 발판은 하나씩 따로 둔다. 내려가기는 밟은 발판 하나만 잠깐 통과시킨다.
	for area in platforms:
		_add_body([area], GROUND_LAYER, true)


func _add_body(areas: Array[Rect2], layer: int, one_way: bool) -> void:
	if areas.is_empty():
		return
	var body := StaticBody2D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	# 발판은 몸의 자리가 왼쪽 위 모서리여야 스킬의 "머리 위 발판" 검사가 맞는다 (TestBlock과 같은 약속)
	var origin: Vector2 = areas[0].position if one_way else Vector2.ZERO
	body.position = origin
	for area in areas:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = area.size
		shape.shape = rect
		shape.position = area.position - origin + area.size * 0.5
		shape.one_way_collision = one_way
		body.add_child(shape)
	if one_way:
		body.add_to_group(TestBlock.ONE_WAY_GROUP)
	add_child(body)
	_bodies.append(body)


# --- 그림 ---

## 위가 드러난 곳에는 풀(이끼, 눈...)을, 옆이 드러난 곳에는 그늘진 테두리를, 아래가 드러난 곳에는 늘어진 것을 그린다.
func _paint_solid(area: Rect2, look: TerrainLook) -> void:
	look.paint_body(_front, area, decor_seed)
	for span in _open_spans(area, true):
		look.paint_top(_front, _foliage.batch if _foliage != null else FoliageBatch.new(), span, decor_seed)
	for span in _open_spans(area, false):
		look.paint_under(_front, span, decor_seed)
	for side: float in [-1.0, 1.0]:
		for span in _open_sides(area, side):
			look.paint_side(_front, span, side)


## 윗변(top) 또는 아랫변에서 다른 땅에 덮이지 않은 구간. 반환값은 높이 0인 사각형(가로 구간)이다.
func _open_spans(area: Rect2, top: bool) -> Array[Rect2]:
	var y: float = area.position.y - 1.0 if top else area.end.y + 1.0
	var spans: Array[Vector2] = [Vector2(area.position.x, area.end.x)]
	for other in _painted:
		if other == area or y < other.position.y or y > other.end.y:
			continue
		spans = _subtract(spans, Vector2(other.position.x, other.end.x))
	var found: Array[Rect2] = []
	for span in spans:
		if span.y - span.x >= 2.0:
			found.append(Rect2(span.x, y + (1.0 if top else -1.0), span.y - span.x, 0.0))
	return found


## 왼쪽(-1) 또는 오른쪽(+1) 변에서 드러난 세로 구간. 반환값은 너비 0인 사각형이다.
func _open_sides(area: Rect2, side: float) -> Array[Rect2]:
	var x: float = area.position.x - 1.0 if side < 0.0 else area.end.x + 1.0
	var spans: Array[Vector2] = [Vector2(area.position.y, area.end.y)]
	for other in _painted:
		if other == area or x < other.position.x or x > other.end.x:
			continue
		spans = _subtract(spans, Vector2(other.position.y, other.end.y))
	var found: Array[Rect2] = []
	for span in spans:
		if span.y - span.x >= 2.0:
			found.append(Rect2(x + (1.0 if side < 0.0 else -1.0), span.x, 0.0, span.y - span.x))
	return found


## 구간 목록에서 cut 구간을 뺀다. (x=시작, y=끝)
static func _subtract(spans: Array[Vector2], cut: Vector2) -> Array[Vector2]:
	var left: Array[Vector2] = []
	for span in spans:
		if cut.y <= span.x or cut.x >= span.y:
			left.append(span)
			continue
		if cut.x > span.x:
			left.append(Vector2(span.x, cut.x))
		if cut.y < span.y:
			left.append(Vector2(cut.y, span.y))
	return left


## 방 크기. 뒤쪽 장식이 방 전체에 흩어지도록 부모 방에게서 읽는다.
func room_size() -> Vector2:
	var parent: Node = get_parent()
	var value: Variant = parent.get(&"size") if parent != null else null
	return value if value is Vector2 else Vector2(640, 360)
