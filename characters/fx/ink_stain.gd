class_name InkStain
extends Node2D
## 쓰러진 적이 땅에 남기는 먹 자국. 번진 채 잠시 남았다가 천천히 옅어진다. 방마다 MAX_STAINS개까지만 남긴다.

const LIFE: float = 9.0
const FADE: float = 2.5
const MAX_STAINS: int = 10
## 지형(0) 위, 풀(1)과 같은 높이
const Z: int = 1
const GROUP: StringName = &"ink_stain"
## 땅(3번 층)만 찾는다
const GROUND_MASK: int = 4
const REACH: float = 160.0
## 땅에 번진 모양은 납작하다
const FLAT: float = 0.22
const BLOBS: int = 7

var _size: float = 14.0
var _color: Color = Color.BLACK
var _age: float = 0.0
var _shape: ShapeBatch = ShapeBatch.new()


## at 아래의 땅을 찾아 자국을 남긴다. 아래에 땅이 없으면(구덩이 위) 남기지 않는다.
static func spill(host: Node2D, at: Vector2, size: float, color: Color) -> void:
	var query := PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, REACH), GROUND_MASK)
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var stains: Array[Node] = host.get_tree().get_nodes_in_group(GROUP)
	if stains.size() >= MAX_STAINS:
		stains[0].queue_free()
	var stain := InkStain.new()
	stain.position = (hit["position"] as Vector2).round()
	stain._size = size
	stain._color = color
	host.add_child(stain)


func _ready() -> void:
	z_index = Z
	add_to_group(GROUP)
	_paint()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	modulate.a = clampf((LIFE - _age) / FADE, 0.0, 1.0)


func _draw() -> void:
	_shape.draw(self)


## 가운데 큰 번짐과 양옆으로 튄 방울들. 땅 위에 납작하게 눕힌다.
func _paint() -> void:
	_shape.clear()
	_flat_disc(Vector2.ZERO, _size, _color)
	for i in BLOBS:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var reach: float = _size * FxKit.art_rng.randf_range(0.7, 1.6)
		var r: float = _size * FxKit.art_rng.randf_range(0.12, 0.3)
		_flat_disc(Vector2(side * reach, FxKit.art_rng.randf_range(-0.5, 0.5)), r, _color)
	_flat_disc(Vector2(_size * 0.2, -0.5), _size * 0.5, _color.lightened(0.08))
	queue_redraw()


func _flat_disc(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 10:
		var a: float = TAU * k / 10.0
		var wobble: float = FxKit.art_rng.randf_range(0.8, 1.15)
		points.append(center + Vector2(cos(a) * radius * wobble, sin(a) * radius * FLAT * wobble))
	_shape.convex(points, color)
