class_name WaterfallArt
extends Node2D
## 용의 폭포 그림. 예고 원이 그려지는 동안 용이 하늘에서 내려와 물속으로 들어가고, 그 자리에 물이 쏟아진다.
## 물기둥은 적의 뒤에 두고 앞에는 성긴 가닥만 겹쳐, 쏟아지는 동안에도 적과 주인공이 보인다.

const HEIGHT: float = 350.0
const MARGIN: float = 22.0
## 첫 틱이 들어가는 순간 물이 바닥에 닿도록 미리 떨어지기 시작하는 시간 (초)
const FALL_TIME: float = 0.14
const END_TIME: float = 0.30
const SPLASH_INTERVAL: float = 0.035
const SHAKE_INTERVAL: float = 0.16
const DIVE_TIME: float = 0.30
const LIGHT_ENERGY: float = 1.0
const Z_FRONT: int = 8

var _radius: float
var _warning: float
var _pour_time: float
var _age: float = 0.0
var _floor_y: float
var _pulse: float = 0.0
var _drained: bool = false
var _dragon: bool = false
var _splash_left: float = 0.0
var _shake_left: float = 0.0
var _seal: FxQuad
var _column: FxQuad
var _strands: FxQuad
var _light: FxLight


static func make(radius: float, warning: float, pour_time: float, dragon: bool = false) -> WaterfallArt:
	var art := WaterfallArt.new()
	art._radius = radius
	art._warning = warning
	art._pour_time = pour_time
	art._dragon = dragon
	return art


func _ready() -> void:
	_floor_y = _find_floor()
	_seal = _attach(CheongryongFx.RIPPLE_SEAL, Vector2.ZERO, Vector2.ONE * (_radius + 14.0) * 2.0, {&"radius": _radius}, CheongryongFx.Z_BEHIND)
	var size := Vector2((_radius + MARGIN) * 2.0, HEIGHT)
	var middle := Vector2(0.0, _floor_y - HEIGHT * 0.5)
	_column = _attach(CheongryongFx.WATERFALL, middle, size, {&"reach": _radius * 0.80, &"head": 0.0}, CheongryongFx.Z_BEHIND)
	_strands = _attach(CheongryongFx.WATERFALL, middle, size, {&"reach": _radius * 0.86, &"head": 0.0, &"sparse": 1.0}, Z_FRONT)
	_light = FxLight.make(CheongryongFx.BLUE, _radius * 2.6, 0.0)
	add_child(_light)
	_dive()
	Sfx.play(&"cr_fall_warn")
	FxField.gather(_host(), global_position, 14, _radius * 1.5, CheongryongFx.AQUA, _warning)


func _host() -> Node:
	return get_parent().get_parent()


func _attach(shader: Shader, at: Vector2, size: Vector2, params: Dictionary, z: int) -> FxQuad:
	params.merge(CheongryongFx.JADE if _dragon else CheongryongFx.AZURE)
	var quad: FxQuad = FxQuad.attach(self, shader, at, size, params)
	quad.z_index = z
	return quad


## 원 안에 땅이 있으면 물은 거기서 부서진다. 없으면 원의 아래 끝까지 떨어진다.
func _find_floor() -> float:
	var top: Vector2 = global_position - Vector2(0.0, _radius * 0.9)
	var query := PhysicsRayQueryParameters2D.create(top, global_position + Vector2(0.0, _radius), ConceptBase.WALL_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return _radius if hit.is_empty() else (hit["position"] as Vector2).y - global_position.y


## 용이 비스듬히 내려와 원 한가운데로 파고든다.
func _dive() -> void:
	var lean: float = -1.0 if FxKit.art_rng.randf() < 0.5 else 1.0
	var end: Vector2 = global_position + Vector2(0.0, _floor_y - 4.0)
	var line := PackedVector2Array([end + Vector2(lean * 96.0, -330.0), end + Vector2(-lean * 34.0, -210.0), end + Vector2(lean * 12.0, -96.0), end])
	var dragon: DragonFlight = DragonFlight.fly(_host(), line, DIVE_TIME, _radius * 0.21, _radius * 5.4, CheongryongFx.Z_BEHIND, CheongryongFx.JADE)
	dragon.dives = true
	dragon.jaw = 0.8
	dragon.wind = 1.0
	dragon.flare = 0.25


## 물리 판정이 들어간 틱을 그대로 받는다. 렌더 프레임이 밀려도 첫 충돌음이 늦어지지 않는다.
func beat(index: int) -> void:
	_pulse = 1.0
	if index == 1:
		CheongryongFx.waterfall_land(_host(), _foot(), _radius)


func flow(elapsed: float, delta: float) -> void:
	_age = elapsed
	var flowed: float = _age - _warning
	var ending: float = clampf((flowed - _pour_time) / END_TIME, 0.0, 1.0)
	_seal.set_param(FxQuad.PROGRESS, clampf(_age / _warning, 0.0, 1.0))
	_seal.set_param(&"clock", _age)
	_seal.set_param(&"pouring", clampf(flowed / 0.1, 0.0, 1.0))
	_seal.set_param(&"strength", 1.0 - ending)
	for water: FxQuad in [_column, _strands]:
		water.set_param(&"clock", _age)
		water.set_param(&"head", clampf((flowed + FALL_TIME) / FALL_TIME, 0.0, 1.0))
		water.set_param(&"tail", ending)
		water.set_param(&"impact", _pulse)
	_pulse = maxf(0.0, _pulse - delta / 0.083)
	_light.energy = LIGHT_ENERGY * clampf(flowed / 0.08, 0.0, 1.0) * (1.0 - ending) * (0.85 + _pulse * 0.15)
	if flowed >= _pour_time and not _drained:
		_drained = true
		Sfx.play(&"cr_fall_end")
		SkillStroke.paint(_host(), SkillStroke.Motif.DRAIN, _foot(), Vector2.RIGHT, END_TIME, _radius)
	if flowed >= 0.0 and flowed < _pour_time:
		_keep_splashing(delta)
	if ending >= 1.0:
		get_parent().queue_free()


func _foot() -> Vector2:
	return global_position + Vector2(0.0, _floor_y)


func _keep_splashing(delta: float) -> void:
	_splash_left -= delta
	if _splash_left <= 0.0:
		_splash_left = SPLASH_INTERVAL
		var side: float = FxKit.art_rng.randf_range(-1.0, 1.0)
		var at: Vector2 = _foot() + Vector2(side * _radius * 0.8, -2.0)
		FxField.drops(_host(), at, 3, Vector2(side * 0.7, -1.0), 70.0, 210.0, CheongryongFx.BLUE, 0.6)
		FxField.mist(_host(), at, 1, 6.0, 26.0, CheongryongFx.MIST, 0.6, _radius * 0.36)
	_shake_left -= delta
	if _shake_left <= 0.0:
		_shake_left = SHAKE_INTERVAL
		ScreenFx.shake(self, 0.13)
