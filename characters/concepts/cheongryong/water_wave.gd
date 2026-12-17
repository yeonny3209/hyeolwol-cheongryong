class_name WaterWave
extends Node2D
## F 물결 베기가 날리는 물결. 곧게 나아가다 처음 닿은 적에게서 부서지고, 용 상태에서는 꿰뚫고 지나간다. (GDD 8.4)
## 닿은 적을 알리기만 한다. 피해와 디버프는 스킬 쪽이 정한다.

signal hit(enemy: Enemy)

const MAX_HITS: int = 16
const QUAD_SIZE: Vector2 = Vector2(96.0, 84.0)
## 그림의 맨 앞이 판정의 맨 앞에 오도록 조각의 중심을 뒤로 물리는 거리(px)
const QUAD_BACK: float = 27.0
const APPEAR_TIME: float = 0.05
const BREAK_TIME: float = 0.22
const DROP_INTERVAL: float = 0.02

## 몸 중심에서 물결 맨 앞까지의 거리(px)와 갈 수 있는 끝
var _front: float = 0.0
var swept_area := Rect2()
var _reach: float
var _facing: int
var _pierce: bool
var _speed: float
var _size: Vector2
var _origin: Vector2
var _met: Array[Enemy] = []
var _age: float = 0.0
var _broken_for: float = -1.0
var _drop_left: float = 0.0
var _quad: FxQuad
var _light: FxLight
var _fold: float = 0.0


## from은 몸 중심, reach는 지형에 막히지 않고 갈 수 있는 거리(px)
static func launch(host: Node, from: Vector2, facing: int, reach: float, pierce: bool, tuning: Tuning) -> WaterWave:
	var wave := WaterWave.new()
	wave._origin = from
	wave._facing = facing
	wave._reach = reach
	wave._pierce = pierce
	wave._speed = tuning.CR_F_SPEED
	wave._size = tuning.CR_F_SIZE
	host.add_child(wave)
	wave.global_position = from
	return wave


func _ready() -> void:
	add_to_group(CheongryongFx.LINGER_GROUP)
	z_index = CheongryongFx.Z_BLADE
	var look: Dictionary = {&"fury": 1.0 if _pierce else 0.0}
	look.merge(CheongryongFx.JADE if _pierce else CheongryongFx.AZURE)
	_quad = FxQuad.attach(self, CheongryongFx.WAVE, Vector2(-QUAD_BACK * _facing, 0.0), QUAD_SIZE, look)
	_quad.scale.x = _facing
	_light = FxLight.make(CheongryongFx.BLUE, 78.0, 0.7)
	add_child(_light)


func _physics_process(delta: float) -> void:
	if _broken_for >= 0.0:
		return
	var from: float = _front
	_front = minf(_front + _speed * delta, _reach)
	global_position = _origin + Vector2(_facing * _front, 0.0)
	for enemy in _touched(from):
		_met.append(enemy)
		hit.emit(enemy)
		if not _pierce:
			_break()
			return
	if _front >= _reach:
		_break()


## 이번 프레임에 물결이 쓸고 간 네모 안의 새 적을 가까운 순서로 돌려준다. 빨라도 적을 건너뛰지 않는다.
func _touched(from: float) -> Array[Enemy]:
	var back: float = maxf(from - _size.x, 0.0)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(_front - back, 1.0), _size.y)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = ConceptBase.ENEMY_MASK
	query.transform = Transform2D(0.0, _origin + Vector2(_facing * (_front + back) * 0.5, 0.0))
	swept_area = Rect2(query.transform.origin - shape.size * 0.5, shape.size)
	var found: Array[Enemy] = []
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_HITS):
		var enemy: Enemy = result["collider"] as Enemy
		if enemy != null and not _met.has(enemy):
			found.append(enemy)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return (a.global_position.x - b.global_position.x) * _facing < 0.0)
	return found


func fold_crest(at: Vector2) -> void:
	_fold = 1.0
	_quad.set_param(&"contact_y", at.y - global_position.y)
	_quad.set_param(&"strength", 1.0)


func _process(delta: float) -> void:
	_age += delta
	_quad.set_param(&"clock", _age)
	if _fold > 0.0:
		_quad.set_param(&"compression", _fold)
		_fold = maxf(_fold - delta / 0.12, 0.0)
		if _fold <= 0.0:
			_quad.set_param(&"compression", 0.0)
	if _broken_for < 0.0:
		_quad.set_param(&"strength", minf(_age / APPEAR_TIME, 1.0))
		_drip(delta)
		return
	_broken_for += delta
	_quad.set_param(FxQuad.PROGRESS, minf(_broken_for / BREAK_TIME, 1.0))
	_light.energy = 0.7 * (1.0 - _broken_for / BREAK_TIME)
	if _broken_for >= BREAK_TIME:
		queue_free()


## 부서진 물결은 판정 없이 물거품으로 흩어진다.
func _break() -> void:
	_broken_for = 0.0
	CheongryongFx.wave_break(get_parent(), global_position, _facing)


func _drip(delta: float) -> void:
	_drop_left -= delta
	if _drop_left > 0.0:
		return
	_drop_left = DROP_INTERVAL
	var at: Vector2 = global_position + Vector2(-_facing * FxKit.art_rng.randf_range(4.0, 22.0), FxKit.art_rng.randf_range(-24.0, 24.0))
	FxField.drops(get_parent(), at, 1, Vector2(-_facing * 0.4, -1.0), 70.0, 90.0, CheongryongFx.BLUE, 0.45)
