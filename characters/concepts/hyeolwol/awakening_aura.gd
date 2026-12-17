class_name AwakeningAura
extends Node2D
## 붉은 달의 각성 동안 몸에 붙는 연출. 등 뒤의 달, 치솟는 기운, 표식이 새겨지는 범위를 보여 준다. (GDD 7.8, 10장)
## 등 뒤의 달은 보름에서 그믐으로 이지러져 남은 시간을 알려 준다. 따로 게이지를 보지 않아도 된다.

const BODY_CENTER: Vector2 = Vector2(0.0, -20.0)
const HALO_AT: Vector2 = Vector2(0.0, -13.0)
const HALO_RADIUS: float = 31.0
const HALO_CORONA: float = 17.0
const FLAME_SIZE: Vector2 = Vector2(78.0, 112.0)
const LIGHT_RADIUS: float = 150.0
const LIGHT_ENERGY: float = 0.75
const APPEAR_TIME: float = 0.5
## R의 큰 달이 부서질 때까지 후광과 기운을 미룬다. 달 두 개가 겹쳐 보이지 않게 한다.
const HALO_DELAY: float = 0.75
const FADE_TIME: float = 0.35
const EMBER_INTERVAL: float = 0.07
const WAVE_TIME: float = 0.7
## 마지막 이만큼 남으면 달이 깜빡여 곧 끝남을 알린다 (남은 비율)
const WARNING_RATIO: float = 0.2
const Z_FIELD: int = -3
const Z_BEHIND: int = -1

var _clock: float = 0.0
var _power: float = 0.0
var _halo_power: float = 0.0
var _ratio: float = 1.0
var _wave: float = -1.0
var _ember_left: float = 0.0
var _closing: bool = false
var _halo: FxQuad
var _flame: FxQuad
var _field: FxQuad
var _light: FxLight


static func attach(player: Player, radius: float) -> AwakeningAura:
	var aura := AwakeningAura.new()
	aura.position = BODY_CENTER
	aura._build(radius)
	player.add_child(aura)
	player.set_awakened_look(true)
	ScreenFx.set_awakened(player, true)
	return aura


## 남은 시간의 비율(1에서 0으로). 컨셉이 매 프레임 알려 준다.
func set_remaining(ratio: float) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)


## 1초마다 표식이 새겨질 때 안에서 밖으로 물결이 지나간다.
func pulse() -> void:
	_wave = 0.0


func detach() -> void:
	if _closing:
		return
	_closing = true
	(get_parent() as Player).set_awakened_look(false)
	ScreenFx.set_awakened(self, false)


func _build(radius: float) -> void:
	_field = FxQuad.attach(self, HyeolwolFx.FIELD, Vector2.ZERO, Vector2.ONE * (radius + 20.0) * 2.0, {&"radius": radius})
	_field.z_index = Z_FIELD
	_halo = FxQuad.attach(self, HyeolwolFx.MOON, HALO_AT, Vector2.ONE * (HALO_RADIUS + HALO_CORONA * 3.0) * 2.0, {
		&"radius": HALO_RADIUS, &"corona": HALO_CORONA, &"break_at": 2.0, &"shade": 0.55, &"tilt": PI - 0.3, &"glow_power": 0.8,
	})
	_halo.z_index = Z_BEHIND
	_flame = FxQuad.attach(self, HyeolwolFx.AURA, Vector2(0.0, 22.0 - FLAME_SIZE.y * 0.5), FLAME_SIZE)
	_flame.z_index = Z_BEHIND
	_light = FxLight.make(HyeolwolFx.RED, LIGHT_RADIUS, 0.0)
	add_child(_light)


func _process(delta: float) -> void:
	_clock += delta
	_power = move_toward(_power, 0.0 if _closing else 1.0, delta / (FADE_TIME if _closing else APPEAR_TIME))
	var halo_on: bool = _clock > HALO_DELAY and not _closing
	_halo_power = move_toward(_halo_power, 1.0 if halo_on else 0.0, delta / (FADE_TIME if _closing else APPEAR_TIME))
	if _closing and _power <= 0.0:
		queue_free()
		return
	if _wave >= 0.0:
		_wave += delta / WAVE_TIME
		if _wave >= 1.0:
			_wave = -1.0
	_apply_params()
	_drop_embers(delta)


func _apply_params() -> void:
	var flicker: float = 1.0
	if _ratio < WARNING_RATIO:
		flicker = 0.72 + 0.28 * sin(_clock * lerpf(17.0, 10.0, _ratio / WARNING_RATIO)) * GameState.flash_scale
	# 위상 1은 보름, 0은 그믐. 끝까지 실낱은 남겨 둔다.
	_halo.set_param(&"phase", Vector2.ONE * lerpf(0.06, 1.0, _ratio))
	_halo.set_param(&"opacity", _halo_power * flicker)
	_halo.position = HALO_AT + Vector2(0.0, sin(_clock * 1.6) * 1.5)
	_flame.set_param(&"clock", _clock)
	_flame.set_param(&"strength", _halo_power)
	_field.set_param(&"clock", _clock)
	_field.set_param(&"strength", _power)
	_field.set_param(&"wave", _wave)
	_light.energy = LIGHT_ENERGY * _power * (0.9 + 0.1 * sin(_clock * 9.0))


func _drop_embers(delta: float) -> void:
	_ember_left -= delta
	if _ember_left > 0.0 or _closing:
		return
	_ember_left = EMBER_INTERVAL
	var host: Node = get_parent().get_parent()
	var at: Vector2 = global_position + Vector2(FxKit.art_rng.randf_range(-16.0, 16.0), FxKit.art_rng.randf_range(-4.0, 20.0))
	FxField.embers(host, at, 1, 4.0, 22.0, HyeolwolFx.EMBER, 1.1)
