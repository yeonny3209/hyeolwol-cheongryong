class_name EnemyVisual
extends Node2D
## 임시 적 그림. 스프라이트가 생기기 전까지 코드로 그린 실루엣이 맞는 반응과 공격 예고를 보여 준다.
## 원점은 발이고 앞은 +x다. 판정과는 무관하다.

enum Kind { DUMMY, SWORDSMAN, ARCHER }

const FLASH_SHADER: Shader = preload("res://enemies/impact_glint.gdshader")
const FLASH_HOLD: float = 0.03
const FLASH_FADE: float = 0.055
const FLASH_STRENGTH: float = 0.88

## 맞으면 발끝을 축으로 휘청였다가 되돌아온다 (용수철: 세기, 되돌리는 힘, 잦아드는 힘)
const TILT_SNAP: float = 0.088
const TILT_PUSH: float = 4.7
const TILT_STIFFNESS: float = 360.0
const TILT_DAMPING: float = 19.0
const TILT_LIMIT: float = 0.32
const FLASH_WARM: Color = Color(1.0, 0.94, 0.88)
const GLINT_SPAN: float = 14.0

const RIM: Color = Color(0.46, 0.43, 0.60)
const STRAW: Color = Color(0.80, 0.63, 0.38)
const STRAW_SHADE: Color = Color(0.50, 0.37, 0.22)
const WOOD: Color = Color(0.34, 0.24, 0.18)
const ROPE: Color = Color(0.58, 0.12, 0.13)
const CLOTH: Color = Color(0.20, 0.24, 0.30)
const CLOTH_LIT: Color = Color(0.33, 0.38, 0.46)
const CLOTH_SHADE: Color = Color(0.11, 0.13, 0.18)
const FACE: Color = Color(0.62, 0.50, 0.44)
const STEEL: Color = Color(0.84, 0.87, 0.95)
const WARN: Color = Color(1.0, 0.84, 0.36)
## 디버프 청기가 걸린 적의 테두리, 속박된 적의 테두리와 몸에 도는 빛
const WET_RIM: Color = Color(0.14, 0.52, 0.86)
const BOUND_RIM: Color = Color(0.52, 0.96, 1.0)
const BOUND_TINT: Color = Color(0.50, 0.78, 1.0)
const STATE_FADE: float = 0.12
## 묶인 채 버둥거리는 떨림 (라디안, 1초에 떠는 횟수)
const STRUGGLE: float = 0.035
const STRUGGLE_RATE: float = 9.0
const OUTLINE: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]
## 서 있는 동안의 숨결은 이 간격(초)으로만 다시 그린다. 도트 그림이라 차이가 보이지 않고, 적이 많을 때 값이 크게 준다.
const REST_FRAME: float = 0.05
## 화면이 크게 끊겨도 휘청이는 용수철이 거꾸로 커지지 않게 하는 윗선 (초)
const MAX_STEP: float = 0.05

## 쓰러질 때 가라앉는 깊이(px)와 기우는 힘
const DEATH_SINK: float = 8.0
const DEATH_ANGLE: float = 1.28
const DEATH_INK: Color = Color(0.22, 0.15, 0.28)

## 늘고 눌리는 몸: 예고하면 움츠리고, 공격하면 앞으로 늘고, 맞으면 눌린다. 용수철처럼 돌아온다.
const SQUASH_SPRING: float = 300.0
const SQUASH_DAMP: float = 16.0
const WINDUP_SQUASH: Vector2 = Vector2(0.07, -0.08)
const STRIKE_STRETCH: Vector2 = Vector2(0.16, -0.10)
const HIT_SQUASH: Vector2 = Vector2(-0.14, 0.10)
## 빛을 등진 쪽 테두리를 누르는 정도
const SHADE_RIM: float = 0.45
const SHADOW_HALF: float = 10.0

const SWORD_IDLE: float = -2.2
const SWORD_RAISED: float = -2.75
const SWORD_SWUNG: float = 0.55
const SWING_RECOVER: float = 0.35

@export var kind: Kind = Kind.DUMMY

var _tilt: float = 0.0
var _tilt_velocity: float = 0.0
var _flash_left: float = 0.0
var _flash_side: float = 1.0
var _flash_power: float = 0.0
var _death_time: float = 0.0
var _death_left: float = 0.0
## 쓰러지는 쪽(+1, -1)
var _death_lean: float = 0.0
## 공격 예고 진행도 (0이면 예고 중이 아님)
var _warning: float = 0.0
var _strike_left: float = 0.0
var _is_bound: bool = false
var _is_wet: bool = false
## 상태가 켜지고 꺼지는 정도 (0~1)
var _bound_power: float = 0.0
var _wet_power: float = 0.0
var _clock: float = FxKit.art_rng.randf() * 10.0
var _shape: ShapeBatch = ShapeBatch.new()
var _squash: Vector2 = Vector2.ONE
var _squash_speed: Vector2 = Vector2.ZERO
var _shadow: GroundShadow
## 방의 해(달) 빛: 테두리에 섞는 색과 오는 쪽 (-1 왼쪽, 1 오른쪽)
var _sun_rim: Color = Color.WHITE
var _sun_side: float = 0.0
var _has_sun: bool = false
var _rest_left: float = 0.0
## 마지막으로 그렸을 때의 예고, 속박, 디버프 정도
var _drawn_mood: Vector3 = Vector3.ZERO
var _flash_material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	add_to_group(ScreenFx.SILHOUETTE_GROUP)
	var body := get_parent() as Node2D
	if body != null:
		_shadow = GroundShadow.attach(body, SHADOW_HALF)
	_read_mood.call_deferred()


func _read_mood() -> void:
	var room: Room = null
	var node: Node = get_parent()
	while node != null and room == null:
		room = node as Room
		node = node.get_parent()
	if room == null:
		return
	var mood: ZoneMood = ZoneMood.of(room.zone)
	_sun_rim = mood.rim
	_sun_side = clampf((mood.sun_pos.x - 320.0) / 160.0, -1.0, 1.0)
	_has_sun = true


# --- 바깥에서 부르는 함수 ---

## 쓰러지며 time초 동안 몸을 낮추고 옅어져 사라진다.
func die(time: float, direction: float) -> void:
	_warning = 0.0
	_strike_left = 0.0
	_death_lean = direction
	_death_time = time
	_death_left = time
	_flash_power = FLASH_STRENGTH
	_update_flash(0.0)
	queue_redraw()


## direction은 밀려나는 쪽(+1, -1). strength가 클수록 크게 휘청인다.
func hit(direction: float, strength: float, impact: ScreenFx.Hit = ScreenFx.Hit.NORMAL) -> void:
	if _death_time > 0.0:
		return
	var force: float = clampf(strength, 0.3, 1.5)
	var tint: Color = FLASH_WARM
	match impact:
		ScreenFx.Hit.COUNTER:
			tint = GuardRing.GOLD
			force = maxf(force, 1.45)
		ScreenFx.Hit.BURST:
			tint = ConceptLook.current().accent
		ScreenFx.Hit.FINISHER:
			force = maxf(force, 1.3)
	# 한 프레임의 본타와 추가타는 한 번의 빛으로 보인다.
	_flash_side = direction if direction != 0.0 else 1.0
	_flash_power = FLASH_STRENGTH if impact != ScreenFx.Hit.NORMAL else FLASH_STRENGTH * 0.78
	_flash_material.set_shader_parameter(&"flash_color", tint)
	_flash_left = FLASH_HOLD + FLASH_FADE
	_update_flash(0.0)
	# 예고 자세와 고정된 보스는 빛만 낸다. 피격 시점에 먼저 꺾어 히트 스톱 동안에도 힘의 방향이 보인다.
	if strength <= 0.0 or _warning > 0.0:
		return
	_tilt = clampf(_tilt * 0.25 + direction * TILT_SNAP * force, -TILT_LIMIT, TILT_LIMIT)
	_tilt_velocity = direction * TILT_PUSH * force
	rotation = _tilt
	_kick(HIT_SQUASH * force)
	queue_redraw()


func _update_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	var k: float = 1.0 - _flash_left / (FLASH_HOLD + FLASH_FADE)
	var power: float = _flash_power * GameState.flash_scale * minf(_flash_left / FLASH_FADE, 1.0)
	_flash_material.set_shader_parameter(&"amount", power * (0.35 if _warning > 0.0 else 1.0))
	_flash_material.set_shader_parameter(&"side", _flash_side * signf(global_transform.x.x))
	_flash_material.set_shader_parameter(&"sweep", lerpf(-GLINT_SPAN * 0.5, GLINT_SPAN, k))


func set_warning(progress: float) -> void:
	if _death_time > 0.0:
		return
	if progress > 0.0 and _warning <= 0.0:
		_tilt_velocity = 0.0
		_tilt *= 0.25
	_warning = clampf(progress, 0.0, 1.0)


## 속박되면 몸이 굳고 푸른빛이 돈다. 디버프 청기가 걸리면 테두리만 물든다.
func set_state(is_bound: bool, is_wet: bool) -> void:
	_is_bound = is_bound
	_is_wet = is_wet


## 반전 컷 동안 검은 그림자로 선다. (ScreenFx가 부른다)
func set_silhouette(active: bool) -> void:
	self_modulate = ScreenFx.SILHOUETTE_BOOST if active else Color.WHITE


func strike() -> void:
	_warning = 0.0
	_strike_left = SWING_RECOVER
	_kick(STRIKE_STRETCH)


## 몸을 한 번 늘이거나 누른다. amount는 (가로, 세로) 늘어나는 비율이다.
func _kick(amount: Vector2) -> void:
	_squash = Vector2.ONE + amount
	_squash_speed = Vector2.ZERO


# --- 움직임 ---

func _process(delta: float) -> void:
	# 묶인 동안은 숨 쉬고 흔들리는 움직임도 멈춘다
	if not _is_bound:
		_clock += delta
	_bound_power = move_toward(_bound_power, 1.0 if _is_bound else 0.0, delta / STATE_FADE)
	_wet_power = move_toward(_wet_power, 1.0 if _is_wet else 0.0, delta / STATE_FADE)
	_update_flash(delta)
	_strike_left = maxf(_strike_left - delta, 0.0)
	var step: float = minf(delta, MAX_STEP)
	_tilt_velocity += (-TILT_STIFFNESS * _tilt - TILT_DAMPING * _tilt_velocity) * step
	_tilt = clampf(_tilt + _tilt_velocity * step, -TILT_LIMIT, TILT_LIMIT)
	rotation = _tilt + sin(Time.get_ticks_msec() * 0.001 * TAU * STRUGGLE_RATE) * STRUGGLE * _bound_power
	modulate = Color.WHITE.lerp(BOUND_TINT, _bound_power)
	_fall_away(delta)
	_update_squash(step)
	_redraw_if_changed(delta)


## 예고하는 동안은 움츠린 모양을 향해, 그 밖에는 제 모양을 향해 당겨진다.
func _update_squash(step: float) -> void:
	var goal: Vector2 = Vector2.ONE + WINDUP_SQUASH * _warning
	var force: Vector2 = (goal - _squash) * SQUASH_SPRING - _squash_speed * SQUASH_DAMP
	_squash_speed += force * step
	_squash += _squash_speed * step


func _squashing() -> bool:
	return (_squash - Vector2.ONE).length() > 0.004 or _squash_speed.length() > 0.02


## 죽는 동안 뒤로 눕듯 기울고 가라앉으며 옅어진다.
func _fall_away(delta: float) -> void:
	if _death_time <= 0.0:
		return
	_death_left = maxf(_death_left - delta, 0.0)
	var k: float = 1.0 - _death_left / _death_time
	# 몸이 먼저 꺾이고 바닥에 닿으면서 가라앉는다. 물리 본체의 위치와 속도에는 관여하지 않는다.
	var fall: float = smoothstep(0.03, 0.72, k)
	rotation += _death_lean * DEATH_ANGLE * fall
	position.y = DEATH_SINK * smoothstep(0.48, 1.0, k)
	modulate = modulate.lerp(DEATH_INK, fall * 0.85)
	modulate.a = 1.0 - smoothstep(0.36, 1.0, k)
	if is_instance_valid(_shadow):
		_shadow.modulate.a = modulate.a


## 기울기, 번쩍임, 빛깔은 다시 그리지 않아도 바뀐다. 모양이나 테두리 색이 달라질 때만 새로 그린다.
func _redraw_if_changed(delta: float) -> void:
	_rest_left -= delta
	var mood := Vector3(_warning, _bound_power, _wet_power)
	var is_acting: bool = _warning > 0.0 or _strike_left > 0.0 or mood != _drawn_mood or _squashing()
	var is_breathing: bool = kind != Kind.DUMMY and not _is_bound and _rest_left <= 0.0
	if not is_acting and not is_breathing:
		return
	_rest_left = REST_FRAME
	_drawn_mood = mood
	queue_redraw()


# --- 그리기 ---

func _draw() -> void:
	_shape.clear()
	_build(_shape)
	# 발을 붙인 채 늘고 눌리도록 원점(발)을 축으로 크기를 바꾼다
	draw_set_transform(Vector2.ZERO, 0.0, _squash)
	_shape.draw_rimmed(self, OUTLINE, _rim_colors())
	if _warning > 0.0:
		_draw_warning()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## OUTLINE 순서(위, 왼쪽, 오른쪽)에 맞춘 테두리 색. 예고, 속박, 젖음처럼 알려야 하는 상태는 사방을 같은 색으로 두른다.
func _rim_colors() -> PackedColorArray:
	var rim: Color = _rim_color().lerp(WET_RIM, _wet_power).lerp(BOUND_RIM, _bound_power).lerp(WARN, _warning)
	if not _has_sun or _warning > 0.0 or _bound_power > 0.0 or _wet_power > 0.0:
		return PackedColorArray([rim, rim, rim])
	var lit: Color = rim.lerp(_sun_rim, 0.35)
	var shade: Color = rim.darkened(SHADE_RIM)
	# 그림은 바라보는 쪽으로 뒤집혀 있으므로 빛이 오는 쪽도 그만큼 뒤집어 본다
	var side: float = _sun_side * signf(get_global_transform().x.x)
	var left: Color = lit.lerp(shade, clampf(0.5 + side, 0.0, 1.0))
	var right: Color = lit.lerp(shade, clampf(0.5 - side, 0.0, 1.0))
	return PackedColorArray([lit, left, right])


## 몸 모양을 쌓는다. 다른 적 그림은 이 함수와 _weapon_tip만 바꾼다.
func _build(shape: ShapeBatch) -> void:
	match kind:
		Kind.DUMMY: _build_dummy(shape)
		Kind.SWORDSMAN: _build_swordsman(shape)
		Kind.ARCHER: _build_archer(shape)


func _rim_color() -> Color:
	return RIM


## 공격이 나오기 직전일수록 무기 끝의 섬광이 커진다.
func _draw_warning() -> void:
	var at: Vector2 = _weapon_tip()
	var size: float = lerpf(2.0, 11.0, _warning * _warning) * (0.85 + 0.15 * sin(_clock * 50.0))
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var long: Vector2 = axis * size
		var short: Vector2 = axis.orthogonal() * maxf(size * 0.13, 0.8)
		draw_colored_polygon(PackedVector2Array([at + long, at + short, at - long, at - short]), WARN.lightened(0.4 * _warning))


func _weapon_tip() -> Vector2:
	if kind == Kind.ARCHER:
		return Vector2(12.0, -23.0)
	return Vector2(5.0, -23.0) + Vector2.from_angle(_sword_angle()) * 24.0


## 짚을 묶어 세운 허수아비. 삿갓을 쓰고 있다.
func _build_dummy(shape: ShapeBatch) -> void:
	shape.limb(Vector2(-9, -1), Vector2(9, -1), 3.0, 3.0, WOOD)
	shape.limb(Vector2(0, 0), Vector2(0, -34), 4.0, 3.4, WOOD)
	shape.limb(Vector2(-15, -25), Vector2(15, -25), 3.0, 3.0, WOOD)
	for side: float in [-1.0, 1.0]:
		shape.limb(Vector2(side * 9.0, -25), Vector2(side * 16.5, -24.5), 5.0, 7.0, STRAW_SHADE)
		shape.limb(Vector2(side * 9.0, -25.5), Vector2(side * 10.5, -25.5), 5.6, 5.6, ROPE)
	shape.convex(PackedVector2Array([Vector2(-8.5, -28), Vector2(8.5, -28), Vector2(9.5, -18), Vector2(7.0, -7), Vector2(-7.0, -7), Vector2(-9.5, -18)]), STRAW)
	shape.convex(PackedVector2Array([Vector2(1.5, -28), Vector2(8.5, -28), Vector2(9.5, -18), Vector2(7.0, -7), Vector2(2.5, -7)]), STRAW_SHADE)
	for x: float in [-5.5, -2.0, 4.5]:
		shape.limb(Vector2(x, -26), Vector2(x * 0.8, -8), 0.9, 0.9, STRAW_SHADE.darkened(0.25))
	shape.limb(Vector2(-9.4, -22), Vector2(9.4, -22), 2.2, 2.2, ROPE)
	shape.limb(Vector2(-8.4, -12), Vector2(8.4, -12), 2.2, 2.2, ROPE)
	shape.disc(Vector2(0, -32), 4.8, STRAW.lightened(0.12))
	# 삿갓이 짚기둥을 한 박자 늦게 따라오며 반대로 살짝 들린다.
	var lag: float = clampf(_tilt_velocity * 0.48, -2.8, 2.8) * signf(scale.x)
	_add_hat(shape, Vector2(-lag, -33.5 - absf(lag)), 12.5, 7.0, STRAW_SHADE.lightened(0.10), STRAW_SHADE.darkened(0.30))


func _add_hat(shape: ShapeBatch, at: Vector2, half: float, height: float, lit: Color, shade: Color) -> void:
	shape.convex(PackedVector2Array([at + Vector2(-half, 0.6), at + Vector2(0, -height), at + Vector2(half, 0.6), at + Vector2(0, 2.2)]), lit)
	shape.convex(PackedVector2Array([at + Vector2(0, -height), at + Vector2(half, 0.6), at + Vector2(0, 2.2)]), shade)


## 도포를 걸친 몸통과 다리 (칼잡이, 활잡이 공통)
func _add_robe(shape: ShapeBatch, sway: float) -> void:
	shape.limb(Vector2(-2.5, -14), Vector2(-5.5, -1), 5.0, 3.6, CLOTH_SHADE)
	shape.limb(Vector2(2.0, -14), Vector2(5.0, -1), 5.0, 3.6, CLOTH)
	shape.limb(Vector2(-7.0, -1), Vector2(-2.5, -1), 2.2, 2.0, CLOTH_SHADE)
	shape.limb(Vector2(3.5, -1), Vector2(8.5, -1), 2.2, 2.0, CLOTH_SHADE)
	shape.convex(PackedVector2Array([Vector2(-5.5, -29), Vector2(5.0, -29), Vector2(6.2, -18), Vector2(8.0 + sway, -6), Vector2(-10.0 + sway, -6), Vector2(-5.6, -18)]), CLOTH)
	shape.convex(PackedVector2Array([Vector2(1.0, -29), Vector2(5.0, -29), Vector2(6.2, -18), Vector2(8.0 + sway, -6), Vector2(1.0, -6)]), CLOTH_LIT)
	shape.limb(Vector2(-6.0, -18), Vector2(6.4, -18), 2.4, 2.4, CLOTH_SHADE)
	shape.disc(Vector2(1.0, -33), 4.4, FACE)
	shape.convex(PackedVector2Array([Vector2(-3.4, -33), Vector2(5.6, -32.4), Vector2(5.0, -28.6), Vector2(-3.4, -28.6)]), CLOTH_SHADE)


func _sword_angle() -> float:
	if _strike_left > 0.0:
		return lerpf(SWORD_IDLE, SWORD_SWUNG, pow(_strike_left / SWING_RECOVER, 0.4))
	if _warning > 0.0:
		return lerpf(SWORD_IDLE, SWORD_RAISED, minf(_warning * 3.0, 1.0))
	return SWORD_IDLE + 0.05 * sin(_clock * 2.2)


func _build_swordsman(shape: ShapeBatch) -> void:
	_add_robe(shape, sin(_clock * 1.8) * 0.6)
	_add_hat(shape, Vector2(1.0, -35), 11.0, 6.0, CLOTH_LIT.darkened(0.15), CLOTH_SHADE)
	var hand := Vector2(5.0, -23.0)
	var along := Vector2.from_angle(_sword_angle())
	shape.limb(hand - along * 4.0, hand + along * 3.0, 2.2, 2.2, WOOD)
	shape.limb(hand + along * 3.0, hand + along * 24.0, 3.2, 1.4, STEEL)
	shape.limb(Vector2(-1.0, -26), hand, 4.6, 4.8, CLOTH_LIT)
	shape.disc(hand, 1.8, FACE, 6)


## 예고하는 동안 시위가 당겨지고, 쏘면 튕겨 돌아온다.
func _build_archer(shape: ShapeBatch) -> void:
	_add_robe(shape, sin(_clock * 1.6) * 0.6)
	_add_hat(shape, Vector2(1.0, -35), 11.0, 6.0, WOOD.lightened(0.12), WOOD.darkened(0.2))
	var grip := Vector2(11.0, -23.0)
	var pull: float = 7.5 * minf(_warning * 1.6, 1.0)
	var top: Vector2 = grip + Vector2(-3.5, -13.0)
	var bottom: Vector2 = grip + Vector2(-3.5, 13.0)
	var nock: Vector2 = grip + Vector2(-4.0 - pull, 0.0)
	shape.limb(top, nock, 0.8, 0.8, STEEL)
	shape.limb(bottom, nock, 0.8, 0.8, STEEL)
	shape.limb(top, grip + Vector2(0.4, -6.0), 1.5, 2.2, WOOD.lightened(0.15))
	shape.limb(grip + Vector2(0.4, -6.0), grip + Vector2(0.4, 6.0), 2.2, 2.2, WOOD.lightened(0.15))
	shape.limb(grip + Vector2(0.4, 6.0), bottom, 2.2, 1.5, WOOD.lightened(0.15))
	if _warning > 0.0:
		shape.limb(nock, grip + Vector2(5.0, 0.0), 1.2, 1.2, STEEL)
	shape.limb(Vector2(-1.0, -26), nock, 4.0, 3.6, CLOTH_SHADE)
	shape.limb(Vector2(1.0, -26), grip, 4.2, 3.8, CLOTH_LIT)
	shape.disc(grip, 1.7, FACE, 6)
