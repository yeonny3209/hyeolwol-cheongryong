class_name AzureAura
extends Node2D
## 푸른 용의 각성 동안 몸에 붙는 연출. 등 뒤의 여의주와 치솟는 푸른 기운이다. (GDD 8.4 R, 10장)
## 여의주에 담긴 물이 줄어드는 만큼 시간이 지난 것이다. 따로 게이지를 보지 않아도 된다.

const PEARL_AT: Vector2 = Vector2(0.0, -15.0)
const PEARL_RADIUS: float = 29.0
const PEARL_MARGIN: float = 26.0
const FLAME_SIZE: Vector2 = Vector2(78.0, 112.0)
const FLAME_FOOT: float = 22.0
const LIGHT_RADIUS: float = 150.0
const LIGHT_ENERGY: float = 0.72
const APPEAR_TIME: float = 0.5
const FADE_TIME: float = 0.35
## R의 큰 용이 지나갈 때까지 여의주를 미룬다
const PEARL_DELAY: float = 0.62
const MOTE_INTERVAL: float = 0.07
## 마지막 이만큼 남으면 깜빡여 곧 끝남을 알린다 (남은 비율)
const WARNING_RATIO: float = 0.2
const Z_BEHIND: int = -1

var _clock: float = 0.0
var _power: float = 0.0
var _ratio: float = 1.0
var _mote_left: float = 0.0
var _closing: bool = false
var _pearl: FxQuad
var _flame: FxQuad
var _light: FxLight


static func attach(parent: Node2D) -> AzureAura:
	var aura := AzureAura.new()
	parent.add_child(aura)
	return aura


func _ready() -> void:
	_pearl = FxQuad.attach(self, CheongryongFx.PEARL, PEARL_AT, Vector2.ONE * (PEARL_RADIUS + PEARL_MARGIN) * 2.0, _merged({&"radius": PEARL_RADIUS}))
	_pearl.z_index = Z_BEHIND
	_flame = FxQuad.attach(self, CheongryongFx.AURA, Vector2(0.0, FLAME_FOOT - FLAME_SIZE.y * 0.5), FLAME_SIZE, CheongryongFx.AZURE)
	_flame.z_index = Z_BEHIND
	_light = FxLight.make(CheongryongFx.BLUE, LIGHT_RADIUS, 0.0)
	add_child(_light)


func _merged(params: Dictionary) -> Dictionary:
	params.merge(CheongryongFx.AZURE)
	return params


## 남은 시간의 비율(1에서 0으로). 컨셉이 매 프레임 알려 준다.
func set_remaining(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)


func detach() -> void:
	_closing = true


func _process(delta: float) -> void:
	_clock += delta
	var shown: bool = _clock > PEARL_DELAY and not _closing
	_power = move_toward(_power, 1.0 if shown else 0.0, delta / (FADE_TIME if _closing else APPEAR_TIME))
	if _closing and _power <= 0.0:
		queue_free()
		return
	var flicker: float = 1.0
	if _ratio < WARNING_RATIO:
		flicker = 0.72 + 0.28 * sin(_clock * lerpf(17.0, 10.0, _ratio / WARNING_RATIO)) * GameState.flash_scale
	_pearl.set_param(&"clock", _clock)
	_pearl.set_param(&"level", _ratio)
	_pearl.set_param(&"opacity", _power * flicker)
	_pearl.position = PEARL_AT + Vector2(0.0, sin(_clock * 1.6) * 1.8)
	_flame.set_param(&"clock", _clock)
	_flame.set_param(&"strength", _power)
	_light.energy = LIGHT_ENERGY * _power * (0.9 + 0.1 * sin(_clock * 7.0))
	_raise_motes(delta)


## 발밑에서 물방울이 거꾸로 떠오른다.
func _raise_motes(delta: float) -> void:
	_mote_left -= delta
	if _mote_left > 0.0 or _closing:
		return
	_mote_left = MOTE_INTERVAL
	var host: Node = get_parent().get_parent().get_parent()
	var at: Vector2 = global_position + Vector2(FxKit.art_rng.randf_range(-17.0, 17.0), FxKit.art_rng.randf_range(-4.0, 20.0))
	FxField.embers(host, at, 1, 4.0, 22.0, CheongryongFx.AQUA, 1.1)
