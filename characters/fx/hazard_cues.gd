extends Node2D
## 가시와 낭떠러지는 막기와 무관한 지형 위험이다. 맵이나 판정을 바꾸지 않고 실제 바닥 끝을 표시한다.

const INK: Color = Color(0.08, 0.03, 0.04, 0.88)
const PAPER: Color = Color(1.0, 0.86, 0.61, 0.96)
const LEAF: Color = Color(0.86, 0.24, 0.10, 0.96)
const LEAF_DRIFT: float = 0.85
const DROP_LENGTH: float = 32.0

var _player: Player
var _spikes: Array[Rect2] = []
var _edges: Array[Vector3] = []
var _near: StringName = &""
var _clock: float = 0.0


static func attach(room: Room) -> void:
	var cues := new()
	cues._player = room.player
	var exits: Array[Rect2] = []
	for node in room.get_children():
		if node is Hazard:
			cues._spikes.append(Rect2(node.position, node.size))
		elif node is RoomDoor and node.side == RoomDoor.Wall.BOTTOM:
			exits.append(Rect2(node.position, node.size))
	var terrain := room.get_node_or_null("Terrain") as RoomTerrain
	if terrain != null:
		cues._find_edges(terrain, room.size, exits)
	if cues._spikes.is_empty() and cues._edges.is_empty():
		cues.free()
		return
	cues.name = &"HazardCues"
	cues.z_index = 1
	room.add_child(cues)


## 아래에 놓인 발판·수면 아래 지면·가시 구덩이·아래 방으로 가는 문을 낭떠러지로 오인하지 않는다.
func _find_edges(terrain: RoomTerrain, bounds: Vector2, exits: Array[Rect2]) -> void:
	var surfaces: Array[Rect2] = terrain.solids + terrain.platforms + terrain.story_walls
	for block in terrain.solids:
		if block.position.y <= 0.0 or block.position.y >= bounds.y:
			continue
		for side: float in [-1.0, 1.0]:
			var edge: float = block.end.x if side > 0.0 else block.position.x
			var x: float = edge + side * Player.HALF_WIDTH
			if x <= 0.0 or x >= bounds.x:
				continue
			if _has_floor(x, block.position.y, surfaces) or _has_floor(x, block.position.y, exits):
				continue
			_edges.append(Vector3(edge, block.position.y, side))


static func _has_floor(x: float, y: float, surfaces: Array[Rect2]) -> bool:
	for surface in surfaces:
		if x >= surface.position.x and x <= surface.end.x and surface.end.y >= y:
			return true
	return false


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var next: StringName = _nearby(_player.position)
	if next != _near:
		if next != &"":
			Sfx.play(next)
		_near = next
	if not _edges.is_empty():
		_clock = fmod(_clock + delta, LEAF_DRIFT)
		queue_redraw()


func _nearby(feet: Vector2) -> StringName:
	var near: float = _player.tuning.JUMP_HEIGHT
	for spikes in _spikes:
		if spikes.grow(near).has_point(feet):
			return &"spike_warn"
	for edge in _edges:
		if feet.distance_squared_to(Vector2(edge.x, edge.y)) < near * near:
			return &"fall_warn"
	return &""


func _draw() -> void:
	for edge in _edges:
		var start := Vector2(edge.x, edge.y)
		var outward := Vector2(edge.z, 0.0)
		draw_line(start - outward * 7.0, start, INK, 4.0)
		draw_line(start - outward * 7.0, start, PAPER, 1.5)
		draw_line(start, start + Vector2.DOWN * 9.0, INK, 3.0)
		draw_line(start + Vector2.DOWN * 12.0, start + Vector2.DOWN * 16.0, INK, 1.5)
		# 방 좌표는 정수라서 거리로 나누어야 발판마다 잎이 어긋나 떨어진다.
		var t: float = fposmod(_clock / LEAF_DRIFT + edge.x / DROP_LENGTH, 1.0)
		var at: Vector2 = start + outward * (4.0 + sin(TAU * t) * 2.0) + Vector2.DOWN * DROP_LENGTH * t
		var stem := Vector2.from_angle(t * TAU) * 2.0
		draw_line(at - stem, at + stem, Color(LEAF, 1.0 - t), 2.0)
