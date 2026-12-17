class_name BrandSeal
extends Node2D
## G 붉은 낙인의 인장. 적을 따라다니며 터질 때까지 남은 시간을 테두리로 보여 준다. (GDD 7.6: 2초 뒤 자동 폭발)
## 폭발 여부는 스킬 쪽이 정한다. 이 노드는 시간만 세다가 사라지는 그림이다.

## 컨셉을 바꿀 때 남은 인장을 한꺼번에 지우는 그룹
const GROUP: StringName = &"brand_seal"
const BODY_CENTER: Vector2 = Vector2(0.0, -20.0)
const RADIUS: float = 31.0
const STAMP_SCALE: float = 2.1
const STAMP_TIME: float = 0.14
## 터지기 직전 빛을 빨아들이기 시작하는 시점 (남은 초)
const GATHER_TIME: float = 0.42
const GATHER_INTERVAL: float = 0.05
## 박동 횟수. 시간의 제곱에 비례해 빨라지므로 끝으로 갈수록 다급해진다.
const BEATS: float = 9.0

var _delay: float
var _age: float = 0.0
var _gather_left: float = 0.0
var _quad: FxQuad
var _light: FxLight
var _target: Enemy


static func attach(target: Node2D, delay: float) -> void:
	var seal := BrandSeal.new()
	seal._target = target as Enemy
	seal._delay = delay
	seal.position = BODY_CENTER
	target.add_child(seal)


func _ready() -> void:
	add_to_group(GROUP)
	_quad = FxQuad.attach(self, HyeolwolFx.SEAL, Vector2.ZERO, Vector2.ONE * (RADIUS + 12.0) * 2.0, {&"radius": RADIUS})
	_quad.z_index = -1
	_light = FxLight.make(HyeolwolFx.RED, 80.0, 0.5)
	add_child(_light)
	scale = Vector2.ONE * STAMP_SCALE
	create_tween().tween_property(self, "scale", Vector2.ONE, STAMP_TIME).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	if _target == null or _target.is_dead:
		queue_free()
		return
	_age += delta
	var count := _target.mark.count
	var k: float = clampf(_age / _delay, 0.0, 1.0)
	var beat: float = pow(1.0 - fposmod(k * k * BEATS, 1.0), 2.5)
	_quad.set_param(FxQuad.PROGRESS, k)
	_quad.set_param(&"clock", _age * (1.0 + 2.5 * k))
	_quad.set_param(&"charges", float(count))
	_quad.set_param(&"beat", beat * GameState.flash_scale)
	_light.energy = 0.15 if count == 0 else 0.35 + 0.9 * beat * (0.4 + 0.6 * k)
	if count > 0 and _delay - _age < GATHER_TIME:
		_gather(delta)
	if _age >= _delay:
		queue_free()


## 폭발 직전에 주변의 빛이 인장으로 빨려 든다. 숨을 들이쉬어야 터질 때 크게 느껴진다.
func _gather(delta: float) -> void:
	_gather_left -= delta
	if _gather_left > 0.0:
		return
	_gather_left = GATHER_INTERVAL
	FxField.gather(get_parent().get_parent(), global_position, 5, 74.0, HyeolwolFx.RED, 0.24)
