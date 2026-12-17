@tool
class_name Breakable
extends StaticBody2D
## 칼로 베면 깨지는 항아리. 길을 막지 않는 층(8번 BREAKABLE)에만 있어 주인공과 적은 그대로 지나간다.
## 깨지면 조각이 튀고 엽전이 떨어진다. 방에 다시 들어오면 되살아난다. (GDD 3.7 엽전)
## 구역마다 모양이 다르다: 1 옹기, 2 청자 향 단지, 3 나무 궤짝, 4 짚 바구니, 5 수정 덩이, 6 뼈 단지

const LAYER: int = 128
const INK: Color = Color(0.035, 0.03, 0.045)
const OUTLINE: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
## 몸 빛깔: 몸, 그늘, 빛, 무늬
const COLORS: Dictionary = {
	1: [Color(0.40, 0.25, 0.15), Color(0.22, 0.13, 0.08), Color(0.62, 0.44, 0.28), Color(0.80, 0.70, 0.50)],
	2: [Color(0.46, 0.58, 0.52), Color(0.26, 0.34, 0.32), Color(0.70, 0.80, 0.72), Color(0.24, 0.30, 0.42)],
	3: [Color(0.48, 0.34, 0.22), Color(0.26, 0.17, 0.11), Color(0.66, 0.50, 0.32), Color(0.30, 0.30, 0.34)],
	4: [Color(0.66, 0.56, 0.36), Color(0.40, 0.32, 0.20), Color(0.82, 0.72, 0.50), Color(0.30, 0.24, 0.14)],
	5: [Color(0.30, 0.78, 0.86), Color(0.12, 0.36, 0.48), Color(0.80, 1.0, 1.0), Color(0.45, 0.95, 1.0)],
	6: [Color(0.22, 0.10, 0.12), Color(0.10, 0.04, 0.06), Color(0.42, 0.22, 0.22), Color(0.86, 0.80, 0.70)],
}

@export var size: Vector2 = Vector2(14, 18):
	set(value):
		size = value
		_paint()
@export var coins: int = 1
## 같은 방 안의 항아리끼리 조금씩 다르게 생기도록 고르는 값
@export var variant: int = 0

var _zone: int = 1
var _batch: ShapeBatch = ShapeBatch.new()
var _broken: bool = false
var _wobble: float = 0.0


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	var room := get_parent() as Room
	# 구역의 항아리 모양 (TerrainLook.jar): 1 옹기, 2 청자, 3 궤짝, 4 바구니, 5 수정, 6 뼈 단지
	var jar_style: int = TerrainLook.of(room.zone).jar if room != null else 1
	_zone = jar_style if COLORS.has(jar_style) else 1
	var rect := RectangleShape2D.new()
	rect.size = size
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = Vector2(0.0, -size.y * 0.5)
	add_child(shape)
	_paint()


## 주인공의 칼에 맞았을 때 부른다. direction은 벤 쪽(-1 왼쪽, 1 오른쪽)이다.
func smash(direction: float) -> void:
	if _broken:
		return
	_broken = true
	var center: Vector2 = global_position + Vector2(0.0, -size.y * 0.5)
	var c: Array = COLORS[_zone]
	var host: Node = get_parent()
	FxField.chips(host, center, 10, Vector2(direction, -1.3).normalized(), 130.0, 170.0, c[0])
	FxField.chips(host, center, 6, Vector2(direction * 0.6, -1.0).normalized(), 160.0, 120.0, c[1])
	FxField.mist(host, center, 4, 6.0, 14.0, Color(c[2], 0.3), 0.5, 9.0)
	if _zone == 5:
		FxField.sparks(host, center, 8, Vector2.UP, 300.0, 120.0, c[3])
	Sfx.play(&"pot_break", FxKit.art_rng.randf_range(0.9, 1.15) * (1.3 if _zone == 5 else 1.0))
	if coins > 0:
		CoinDrop.scatter(host, center, coins)
	queue_free()


func _draw() -> void:
	_batch.draw_outlined(self, INK, OUTLINE)


func _paint() -> void:
	_batch.clear()
	match _zone:
		3: _crate()
		4: _basket()
		5: _crystal()
		_: _jar()
	queue_redraw()


## 배가 불룩한 항아리. variant마다 목 높이와 배 너비가 다르다.
func _jar() -> void:
	var c: Array = COLORS.get(_zone, COLORS[1])
	var w: float = size.x
	var h: float = size.y
	var belly_y: float = -h * (0.42 + (variant % 3) * 0.04)
	var belly_r: float = w * 0.5
	_batch.rect(Rect2(-w * 0.32, -h * 0.12, w * 0.64, h * 0.12), c[1])
	_batch.disc(Vector2(0.0, belly_y), belly_r, c[0], 12)
	_batch.disc(Vector2(belly_r * 0.25, belly_y + belly_r * 0.2), belly_r * 0.75, c[1].lerp(c[0], 0.4), 10)
	_batch.disc(Vector2(-belly_r * 0.3, belly_y - belly_r * 0.25), belly_r * 0.38, c[2].lerp(c[0], 0.35), 8)
	var neck_w: float = w * (0.42 if variant % 2 == 0 else 0.32)
	_batch.rect(Rect2(-neck_w * 0.5, -h, neck_w, h - (-belly_y + belly_r * 0.6)), c[0])
	_batch.rect(Rect2(-neck_w * 0.5 - 1.0, -h, neck_w + 2.0, 2.0), c[2])
	# 어깨를 두르는 띠 무늬 (옹기의 손자국, 청자의 구름무늬, 뼈 단지의 뼈 띠)
	_batch.rect(Rect2(-belly_r * 0.8, belly_y - 1.0, belly_r * 1.6, 1.0), c[3])
	if _zone == 6:
		_batch.disc(Vector2(0.0, belly_y + 2.0), 2.2, c[3], 6)
		_batch.rect(Rect2(-1.5, belly_y + 1.5, 1.0, 1.0), c[1])
		_batch.rect(Rect2(0.5, belly_y + 1.5, 1.0, 1.0), c[1])


## 쇠띠를 두른 나무 궤짝
func _crate() -> void:
	var c: Array = COLORS[3]
	var area := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	_batch.rect(area, c[0])
	var y: float = area.position.y + 4.0
	while y < area.end.y - 1.0:
		_batch.rect(Rect2(area.position.x, y, area.size.x, 1.0), c[1])
		y += 4.0
	_batch.rect(Rect2(area.position.x, area.position.y, area.size.x, 1.0), c[2])
	for x: float in [area.position.x + 2.0, area.end.x - 4.0]:
		_batch.rect(Rect2(x, area.position.y, 2.0, area.size.y), c[3])
	_batch.limb(area.position + Vector2(3.0, 2.0), area.end - Vector2(3.0, 2.0), 1.2, 1.2, c[1])


## 엮어 짠 짚 바구니와 덮은 천
func _basket() -> void:
	var c: Array = COLORS[4]
	var w: float = size.x
	var h: float = size.y
	_batch.convex(PackedVector2Array([Vector2(-w * 0.5, -h * 0.8), Vector2(w * 0.5, -h * 0.8), Vector2(w * 0.4, 0.0), Vector2(-w * 0.4, 0.0)]), c[0])
	var y: float = -h * 0.8 + 2.0
	var row: int = 0
	while y < -1.0:
		var x: float = -w * 0.5 + (2.0 if row % 2 == 0 else 0.0)
		while x < w * 0.45:
			_batch.rect(Rect2(x, y, 2.0, 1.0), c[1])
			x += 4.0
		y += 3.0
		row += 1
	_batch.convex(PackedVector2Array([Vector2(-w * 0.55, -h * 0.8), Vector2(-w * 0.2, -h), Vector2(w * 0.3, -h * 0.95), Vector2(w * 0.55, -h * 0.8)]), Color(0.55, 0.20, 0.16))
	_batch.rect(Rect2(-w * 0.55, -h * 0.82, w * 1.1, 2.0), c[2])


## 바닥에서 솟은 빛나는 수정 덩이
func _crystal() -> void:
	var c: Array = COLORS[5]
	var h: float = size.y
	var spikes: Array = [[-4.0, 0.7, -0.25], [0.0, 1.0, 0.05], [4.0, 0.6, 0.3]]
	for s: Array in spikes:
		var base := Vector2(s[0], 0.0)
		var tip: Vector2 = base + Vector2(s[2] * h, -h * s[1])
		_batch.convex(PackedVector2Array([base + Vector2(-3.0, 0.0), tip, base + Vector2(3.0, 0.0)]), c[0])
		_batch.limb(base + Vector2(-1.0, -1.0), tip.lerp(base, 0.25), 1.2, 0.4, c[2])
	_batch.rect(Rect2(-size.x * 0.5, -2.0, size.x, 2.0), c[1])
