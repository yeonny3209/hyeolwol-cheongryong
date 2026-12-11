class_name EnemyVisual
extends Node2D
## 임시 적 그림. 스프라이트가 생기기 전까지 코드로 그린 실루엣이 맞는 반응과 공격 예고를 보여 준다.
## 원점은 발이고 앞은 +x다. 판정과는 무관하다.

enum Kind { DUMMY, SWORDSMAN, ARCHER }

const FLASH_SHADER: Shader = preload("res://characters/fx/shaders/hit_flash.gdshader")
const FLASH_HOLD: float = 0.03
const FLASH_FADE: float = 0.055
const FLASH_STRENGTH: float = 0.88

## 맞으면 발끝을 축으로 휘청였다가 되돌아온다 (용수철: 세기, 되돌리는 힘, 잦아드는 힘)
const TILT_PUSH: float = 5.4
const TILT_STIFFNESS: float = 260.0
const TILT_DAMPING: float = 11.0
const TILT_LIMIT: float = 0.42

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

const SWORD_IDLE: float = -2.2
const SWORD_RAISED: float = -2.75
const SWORD_SWUNG: float = 0.55
const SWING_RECOVER: float = 0.35

@export var kind: Kind = Kind.DUMMY

var _tilt: float = 0.0
var _tilt_velocity: float = 0.0
var _flash_left: float = 0.0
## 공격 예고 진행도 (0이면 예고 중이 아님)
var _warning: float = 0.0
var _strike_left: float = 0.0
var _clock: float = randf() * 10.0
var _shape: ShapeBatch = ShapeBatch.new()
var _rim: ShapeBatch = ShapeBatch.new()
var _flash_material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_flash_material.shader = FLASH_SHADER
	material = _flash_material
	add_to_group(ScreenFx.SILHOUETTE_GROUP)


# --- 바깥에서 부르는 함수 ---

## direction은 밀려나는 쪽(+1, -1). strength가 클수록 크게 휘청인다.
func hit(direction: float, strength: float) -> void:
	_flash_left = FLASH_HOLD + FLASH_FADE
	_tilt_velocity += direction * TILT_PUSH * strength


func set_warning(progress: float) -> void:
	_warning = clampf(progress, 0.0, 1.0)


## 반전 컷 동안 검은 그림자로 선다. (ScreenFx가 부른다)
func set_silhouette(active: bool) -> void:
	self_modulate = ScreenFx.SILHOUETTE_BOOST if active else Color.WHITE


func strike() -> void:
	_warning = 0.0
	_strike_left = SWING_RECOVER


# --- 움직임 ---

func _process(delta: float) -> void:
	_clock += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	_strike_left = maxf(_strike_left - delta, 0.0)
	_tilt_velocity += (-TILT_STIFFNESS * _tilt - TILT_DAMPING * _tilt_velocity) * delta
	_tilt = clampf(_tilt + _tilt_velocity * delta, -TILT_LIMIT, TILT_LIMIT)
	rotation = _tilt
	_flash_material.set_shader_parameter(&"amount", minf(_flash_left / FLASH_FADE, 1.0) * FLASH_STRENGTH)
	queue_redraw()


# --- 그리기 ---

func _draw() -> void:
	_shape.clear()
	match kind:
		Kind.DUMMY: _build_dummy(_shape)
		Kind.SWORDSMAN: _build_swordsman(_shape)
		Kind.ARCHER: _build_archer(_shape)
	_draw_rim()
	_shape.draw(self)
	if _warning > 0.0:
		_draw_warning()


func _draw_rim() -> void:
	_rim.points = _shape.points
	_rim.indices = _shape.indices
	_rim.colors.resize(_shape.colors.size())
	_rim.colors.fill(RIM.lerp(WARN, _warning))
	for offset: Vector2 in [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
		draw_set_transform(offset)
		_rim.draw(self)
	draw_set_transform(Vector2.ZERO)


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
	_add_hat(shape, Vector2(0, -33.5), 12.5, 7.0, STRAW_SHADE.lightened(0.10), STRAW_SHADE.darkened(0.30))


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
