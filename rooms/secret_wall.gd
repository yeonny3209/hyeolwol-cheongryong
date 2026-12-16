@tool
class_name SecretWall
extends StaticBody2D
## 금 간 벽. 칼로 세 번 베면 무너져 숨은 방이 드러난다. 무너뜨린 벽은 세이브에 남아 다시 막히지 않는다.
## 숨은 방은 RoomTerrain이 땅처럼 덮어 그리고(hollows), 이 벽은 들어가는 자리의 충돌과 가는 금, 흘러내리는 흙만 맡는다.
## 금 사이로 이따금 흙이 흘러 "벨 수 있는 벽"임을 귀띔한다.

## 하늬가 바람 읽기로 찾아 알려 주는 무리 (HanuiFollower)
const GROUP: StringName = &"secret_wall"
## 땅(3번)이라 막히고, 깨지는 것(8번)이라 칼에 맞는다
const LAYER: int = 4 | 128
const HITS: int = 3
const SHAKE_TIME: float = 0.22
const SHAKE_PIXELS: float = 1.5
## 흙이 흘러내리는 간격(초)과 한 번 흐르는 시간
const DUST_EVERY: float = 2.4
const DUST_TIME: float = 0.7
const DUST_FALL: float = 26.0
const Z: int = 1

@export var size: Vector2 = Vector2(16, 64):
	set(value):
		size = value
		queue_redraw()
## 이 벽 뒤에 숨은 방 (방 좌표). RoomTerrain.hollows 가운데 하나와 같아야 한다.
@export var hollow: Rect2 = Rect2()

var _hits_left: int = HITS
var _shake_left: float = 0.0
var _clock: float = 0.0
var _hidden: Array[Node2D] = []


func _ready() -> void:
	z_index = Z
	collision_layer = LAYER
	collision_mask = 0
	if Engine.is_editor_hint():
		return
	if _already_broken():
		_open_room.call_deferred()
		queue_free()
		return
	add_to_group(GROUP)
	var rect := RectangleShape2D.new()
	rect.size = size
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = size * 0.5
	add_child(shape)
	_hide_inside.call_deferred()


func key() -> String:
	var room := get_parent() as Room
	return (room.room_id() if room != null else "") + "/" + String(name)


func _already_broken() -> bool:
	return SaveManager.data != null and key() in SaveManager.data.broken_walls


## 덮인 방 안의 것(보물함)은 벽이 무너질 때까지 감춘다. 옆에서 보는 그림이라 감추지 않으면 땅 위로 비친다.
func _hide_inside() -> void:
	for child in get_parent().get_children():
		var item := child as Node2D
		if item == null or item == self or item is RoomTerrain:
			continue
		if hollow.has_point(item.position + Vector2.ONE):
			item.visible = false
			_hidden.append(item)


## 주인공의 칼에 맞았을 때 부른다. direction은 벤 쪽(-1 왼쪽, 1 오른쪽)이다.
func smash(direction: float) -> void:
	if _hits_left <= 0:
		return
	_hits_left -= 1
	_shake_left = SHAKE_TIME
	var look: TerrainLook = TerrainLook.of(_zone())
	var face: Vector2 = global_position + Vector2(size.x * (0.5 - direction * 0.5), size.y * 0.5)
	FxField.chips(get_parent(), face, 6, Vector2(-direction, -1.0).normalized(), 120.0, 140.0, look.body_top)
	FxField.mist(get_parent(), face, 3, 8.0, 10.0, Color(look.speck, 0.3), 0.6, 10.0)
	queue_redraw()
	if _hits_left > 0:
		Sfx.play(&"wall_knock", 1.0 + (HITS - _hits_left) * 0.08)
		ScreenFx.shake(self, 0.12)
		return
	_crumble(direction)


func _crumble(direction: float) -> void:
	var look: TerrainLook = TerrainLook.of(_zone())
	var host: Node = get_parent()
	for i in 4:
		var at: Vector2 = global_position + Vector2(size.x * 0.5, size.y * (0.15 + i * 0.25))
		FxField.chips(host, at, 7, Vector2(direction, -0.6).normalized(), 160.0, 170.0, look.body_top.lerp(look.speck, randf()))
	FxField.mist(host, global_position + size * 0.5, 10, size.y * 0.4, 18.0, Color(look.speck.lightened(0.2), 0.35), 1.0, 16.0)
	Sfx.play(&"wall_crumble")
	Sfx.play(&"secret")
	ScreenFx.shake(self, 0.35)
	if SaveManager.data != null and not key() in SaveManager.data.broken_walls:
		SaveManager.data.broken_walls.append(key())
		SaveManager.save()
	_open_room()
	queue_free()


func _open_room() -> void:
	var terrain := get_parent().get_node_or_null(^"Terrain") as RoomTerrain
	if terrain != null:
		terrain.open_hollow(hollow)
	for item in _hidden:
		if is_instance_valid(item):
			item.visible = true


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	_shake_left = maxf(_shake_left - delta, 0.0)
	queue_redraw()


func _zone() -> int:
	var room := get_parent() as Room
	return room.zone if room != null else 1


func _draw() -> void:
	var look: TerrainLook = TerrainLook.of(_zone())
	var crack: Color = TerrainLook.INK.lerp(look.seam, 0.25)
	draw_polyline(_crack(0, 1.0), crack, 1.0)
	# 벨 때마다 금이 하나씩 더 갈라진다
	for i in HITS - _hits_left:
		draw_polyline(_crack(i + 1, 0.5 + i * 0.2), crack, 1.0)
	_draw_dust(look)


## 위에서 아래로 갈라진 금. 같은 번호면 늘 같은 모양이고, reach는 벽 높이에서 금이 닿는 비율이다.
func _crack(index: int, reach: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	var x: float = size.x * (0.35 + TerrainLook.noise(index, 3.0, 91) * 0.3)
	var y: float = size.y * TerrainLook.noise(index, 5.0, 93) * 0.3
	line.append(Vector2(x, y))
	while y < size.y * reach:
		y += 5.0 + TerrainLook.noise(x, y, 95 + index) * 7.0
		x = clampf(x + (TerrainLook.noise(y, x, 97 + index) - 0.5) * 8.0, 2.0, size.x - 2.0)
		line.append(Vector2(x, minf(y, size.y - 1.0)))
	if _shake_left > 0.0:
		line = Transform2D(0.0, Vector2(randf_range(-1.0, 1.0) * SHAKE_PIXELS, 0.0)) * line
	return line


## 금 끝에서 흙 몇 알이 흘러내린다
func _draw_dust(look: TerrainLook) -> void:
	var phase: float = fmod(_clock, DUST_EVERY)
	if phase > DUST_TIME:
		return
	var from := Vector2(size.x * (0.35 + TerrainLook.noise(0.0, 3.0, 91) * 0.3), size.y * 0.35)
	for i in 3:
		var t: float = phase - i * 0.12
		if t < 0.0:
			continue
		var at: Vector2 = from + Vector2(i - 1.0, t * t * DUST_FALL * 4.0)
		if at.y < size.y:
			draw_rect(Rect2(at.floor(), Vector2.ONE), look.speck.lightened(0.15))
