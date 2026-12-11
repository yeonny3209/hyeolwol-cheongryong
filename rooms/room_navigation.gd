class_name RoomNavigation
extends NavigationRegion2D
## 방의 지형을 읽어 Q가 틈을 따라 돌아갈 길을 만든다. (GDD 7.4 지형 처리 2차)
## 걷는 길이 아니라 몸 중심이 날아갈 수 있는 빈 공간 전체다.

## 충돌 레이어 GROUND, WALL_PASSABLE, BLOCK_STORY (3~5번째 = 4+8+16). Q는 어느 벽도 통과하지 못한다.
const WALL_MASK: int = 28
## 벽에서 띄우는 거리. Q 경로 폭 24px의 절반이라 이보다 좁은 틈으로는 지나가지 않는다.
const AGENT_RADIUS: float = 12.0


## 형제 지형들이 충돌 모양을 다 만든 뒤에 읽는다.
func _ready() -> void:
	rebuild.call_deferred()


## 지형이 바뀌면(문이 열리는 등) 다시 부른다.
func rebuild() -> void:
	var source := NavigationMeshSourceGeometryData2D.new()
	var bounds := Rect2()
	for body in _walls(get_parent()):
		for outline in _outlines(body):
			source.add_obstruction_outline(outline)
			for point in outline:
				bounds = bounds.expand(point) if bounds.has_area() else Rect2(point, Vector2.ONE)
	source.add_traversable_outline(PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]))
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = AGENT_RADIUS
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	navigation_polygon = polygon


## 얇은 발판은 벽이 아니므로 길을 막지 않는다.
func _walls(root: Node) -> Array[StaticBody2D]:
	var found: Array[StaticBody2D] = []
	for node in root.find_children("*", "StaticBody2D", true, false):
		var body: StaticBody2D = node as StaticBody2D
		if body.collision_layer & WALL_MASK and not body.is_in_group(TestBlock.ONE_WAY_GROUP):
			found.append(body)
	return found


func _outlines(body: StaticBody2D) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	var to_local_space: Transform2D = global_transform.affine_inverse() * body.global_transform
	for id in body.get_shape_owners():
		var at: Transform2D = to_local_space * body.shape_owner_get_transform(id)
		for i in body.shape_owner_get_shape_count(id):
			var shape: Shape2D = body.shape_owner_get_shape(id, i)
			if shape is RectangleShape2D:
				var half: Vector2 = (shape as RectangleShape2D).size * 0.5
				found.append(at * PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]))
			elif shape is ConvexPolygonShape2D:
				found.append(at * (shape as ConvexPolygonShape2D).points)
	return found
