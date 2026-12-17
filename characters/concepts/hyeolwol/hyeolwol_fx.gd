class_name HyeolwolFx
extends RefCounted
## 혈월 스킬 연출을 한곳에 모은다. 붓으로 그은 붉은 검기와 붉은 달이 기조다. (GDD 10장: 검정 + 빨강)
## 게임 규칙과 무관한 그림 효과만 두고, 판정과 수치는 건드리지 않는다.

const SLASH: Shader = preload("res://characters/fx/shaders/slash.gdshader")
const RIBBON: Shader = preload("res://characters/fx/shaders/ribbon.gdshader")
const CUT: Shader = preload("res://characters/fx/shaders/cut.gdshader")
const BURST: Shader = preload("res://characters/fx/shaders/burst.gdshader")
const RING: Shader = preload("res://characters/fx/shaders/ring.gdshader")
const MOON: Shader = preload("res://characters/fx/shaders/moon.gdshader")
const BEAM: Shader = preload("res://characters/fx/shaders/beam.gdshader")
const WARD: Shader = preload("res://characters/fx/shaders/ward.gdshader")
const SEAL: Shader = preload("res://characters/fx/shaders/seal.gdshader")
const AURA: Shader = preload("res://characters/fx/shaders/aura.gdshader")
const FIELD: Shader = preload("res://characters/fx/shaders/field.gdshader")
const SPLASH: Shader = preload("res://characters/fx/shaders/splash.gdshader")

const RED: Color = Color(1.0, 0.13, 0.15)
const EMBER: Color = Color(1.0, 0.42, 0.26)
const INK: Color = Color(0.045, 0.0, 0.02, 0.95)
const PALE: Color = Color(1.0, 0.74, 0.72)
## 달의 이동(Shift)에만 쓰는 달빛 색. Q의 핏빛 검기와 한눈에 구분되게 한다.
const MOONLIGHT: Dictionary = {
	&"c_hot": Vector3(1.0, 0.98, 0.96), &"c_bright": Vector3(1.0, 0.76, 0.74), &"c_mid": Vector3(0.96, 0.30, 0.36),
	&"c_deep": Vector3(0.48, 0.05, 0.14), &"c_ink": Vector3(0.07, 0.0, 0.035),
}
## 몸 중심에서 발까지의 거리(px)
const FOOT: Vector2 = Vector2(0.0, 20.0)

## 기본 공격 타마다 칼이 지나는 각도(도), 굵기, 남는 시간. 3타는 머리 위에서 크게 내려친다.
const SLASH_FROM: Array[float] = [-130.0, 34.0, -168.0]
const SLASH_HEIGHT: Array[float] = [37.0, 38.0, 50.0]
const SLASH_THICKNESS: Array[float] = [14.0, 12.0, 20.0]
const SLASH_LIFE: Array[float] = [0.22, 0.22, 0.32]
const SLASH_TILT: Array[float] = [-9.0, 11.0, 0.0]
## 판정 끝(몸 앞 끝 12px + 사거리)에 날 끝이 닿게 하는 여유. 보이는 것과 맞는 범위가 어긋나지 않게 한다.
const SLASH_BODY: float = 14.0
const SLASH_MARGIN: float = 26.0

const HIT_POWER: Array[float] = [1.0, 1.12, 1.85]
const HIT_ANGLE: Array[float] = [38.0, -46.0, 30.0]

## 연출의 연속 여부만 판단한다. 쿨타임과 실제 표식 소모에는 관여하지 않는다.
const CHAIN_WINDOW: float = 1.4
const CHAIN_NOTES: Array[int] = [0, 2, 4, 7, 9, 12, 14]
const CHAIN_COLORS: Array[Color] = [
	Color("ae2038"), Color("da2541"), Color("ff3941"), Color("ff592b"),
	Color("ff9343"), Color("ffc2a4"), Color("fff5ed"),
]
const CHAIN_PHASE: Array[float] = [0.08, 0.17, 0.38, 0.55, 0.72, 0.86, 1.0]
const CHAIN_MOON_RADIUS: float = 34.0
const CHAIN_MOON_TILT: float = -0.5
const Q_WIDTH: float = 30.0
const Q_LIFE: float = 0.30
const Q_OVERSHOOT: float = 12.0

const SHIFT_LIFT: float = 17.0
const SHIFT_MOONS: int = 5

const BEAM_SIZE: Vector2 = Vector2(58.0, 260.0)
const R_MOON_RADIUS: float = 74.0
const R_MOON_LIFE: float = 1.25
const R_MOON_LIFT: Vector2 = Vector2(0.0, -46.0)
const R_BLADES: int = 14
## 반전 컷(실제 0.10초) 동안은 붉은 달 앞의 그림자만 보이고, 그 뒤에 검기가 터진다. 히트스톱을 뺀 시간이다.
const R_RELEASE_WAIT: float = 0.06
const WARM_UP_TIME: float = 0.25

## 겹치는 순서: 달 → 먹 → 잔영 → 몸 → 검기. 주인공과 적의 윤곽은 늘 먹 위에 남는다.
const Z_MOON: int = -3
const Z_BEHIND: int = -2
const Z_BLADE: int = 8

static var _chain_moon: FxQuad


# --- 조각 하나씩 ---

static func _cut(host: Node, at: Vector2, angle: float, length: float, thickness: float, life: float, wait: float = 0.0) -> void:
	var quad: FxQuad = FxQuad.spawn(host, CUT, at, Vector2(length, thickness * 2.2 + 14.0), life, {&"thickness": thickness}, wait)
	quad.rotation = angle
	quad.z_index = Z_BLADE


## bias가 클수록 direction 쪽 가시가 길어진다.
static func _burst(host: Node, at: Vector2, radius: float, life: float, direction: Vector2, bias: float = 0.0, spikes: float = 13.0, wait: float = 0.0) -> void:
	var quad: FxQuad = FxQuad.spawn(host, BURST, at, Vector2.ONE * radius * 2.0, life, {&"bias": bias, &"spikes": spikes}, wait)
	quad.rotation = direction.angle()


static func _ring(host: Node, at: Vector2, from: float, to: float, band: float, life: float, flatten: Vector2 = Vector2.ONE, wait: float = 0.0) -> FxQuad:
	var params: Dictionary = {&"radius_from": from, &"radius_to": to, &"band": band, &"flatten": flatten}
	return FxQuad.spawn(host, RING, at, Vector2.ONE * (to + 14.0) * 2.0, life, params, wait)


## 발밑에 눕는 물결. 충격이 땅에 닿았음을 보여 준다.
static func _ground_ring(host: Node, foot: Vector2, to: float, life: float, wait: float = 0.0) -> void:
	var params: Dictionary = {&"radius_from": to * 0.3, &"radius_to": to, &"band": 8.0, &"flatten": Vector2(1.0, 0.22), &"even": 1.0}
	FxQuad.spawn(host, RING, foot, Vector2.ONE * (to + 14.0) * 2.0, life, params, wait)


static func _moon(host: Node, at: Vector2, radius: float, life: float, params: Dictionary = {}, wait: float = 0.0) -> FxQuad:
	var grown: Vector2 = params.get(&"scale_range", Vector2.ONE)
	var corona: float = params.get(&"corona", 9.0)
	var all: Dictionary = {&"radius": radius, &"corona": corona}
	all.merge(params, true)
	return FxQuad.spawn(host, MOON, at, Vector2.ONE * (radius * maxf(grown.x, grown.y) + corona * 3.0) * 2.0, life, all, wait)


## 먹이 튄 자국. 몸들의 뒤에 깔아 주인공과 적의 윤곽을 가리지 않으면서 하얀 날을 또렷하게 한다.
static func _splash(host: Node, at: Vector2, radius: float, life: float, direction: Vector2, bias: float = 0.5, blood: float = 0.3, wait: float = 0.0) -> void:
	var quad: FxQuad = FxQuad.spawn(host, SPLASH, at, Vector2.ONE * radius * 2.0, life, {&"bias": bias, &"blood": blood}, wait)
	quad.rotation = direction.angle()
	quad.z_index = Z_BEHIND


## 몸들의 뒤에서 번쩍이고 이지러지는 초승달. tilt는 빛나는 쪽이 향하는 각도다.
static func _crescent(host: Node, at: Vector2, radius: float, life: float, tilt: float, phase: float, wait: float = 0.0) -> void:
	var moon: FxQuad = _moon(host, at, radius, life, {
		&"phase": Vector2(phase, phase * 0.7), &"tilt": tilt, &"shade": 0.0, &"break_at": 0.34, &"corona": 8.0, &"scale_range": Vector2(0.94, 1.14),
	}, wait)
	moon.z_index = Z_MOON


# --- 기본 공격 ---

## 플레이어가 판정까지 실제로 이동한 궤적을 따라간다.
static func slash(host: Node, center: Vector2, facing: int, step: AttackStep, index: int) -> FxQuad:
	var i: int = clampi(index, 0, SLASH_FROM.size() - 1)
	Sfx.play(StringName("swing_%d" % i))
	var radii := Vector2(step.reach + SLASH_BODY, SLASH_HEIGHT[i])
	var quad: FxQuad = FxQuad.spawn(host, SLASH, center, (radii + Vector2.ONE * SLASH_MARGIN) * 2.0, SLASH_LIFE[i], {
		&"angle_from": deg_to_rad(SLASH_FROM[i]),
		&"radii": radii, &"thickness": SLASH_THICKNESS[i], &"sweep_end": step.hit_time / SLASH_LIFE[i],
	})
	quad.prepare_swing(step, i, false, SLASH_TILT[i], radii)
	quad.scale.x = facing
	quad.rotation = deg_to_rad(SLASH_TILT[i]) * facing
	quad.z_index = Z_BLADE
	return quad


## 맞은 자리에 베인 자국과 불꽃 별이 남고, 카메라가 벤 방향으로 밀린다.
static func basic_hit(host: Node, at: Vector2, facing: int, index: int, grounded: bool = true) -> void:
	var i: int = clampi(index, 0, HIT_POWER.size() - 1)
	Sfx.play(&"hit_heavy" if i == HIT_POWER.size() - 1 else StringName("hit_%d" % mini(i, 1)))
	var power: float = HIT_POWER[i]
	var angle: float = deg_to_rad(HIT_ANGLE[i])
	var direction := Vector2(cos(angle) * facing, sin(angle))
	var finish := i == HIT_POWER.size() - 1
	_cut(host, at, direction.angle(), 71.0 * power, 5.0 * power, 0.17)
	_burst(host, at, 20.0 * power, 0.14, direction, 0.66)
	FxField.sparks(host, at, int(10 * power), direction, 56.0, 340.0, RED)
	FxField.ink(host, at, int(6 * power), direction, 89.0, 220.0, INK)
	FxLight.flash(host, at, RED, 76.0 * power, 0.79 * power, 0.15)
	ScreenFx.kick(host, direction, 3.8 * power, ScreenFx.Hit.FINISHER if finish else ScreenFx.Hit.NORMAL)
	ScreenFx.shake(host, 0.15 * power)
	if finish:
		_heavy_hit(host, at, direction, facing, grounded)


static func _heavy_hit(host: Node, at: Vector2, direction: Vector2, facing: int, grounded: bool) -> void:
	_splash(host, at, 62.0, 0.55, direction, 0.45, 0.45)
	_cut(host, at, -direction.angle() * 0.8, 112.0, 6.0, 0.26, 0.04)
	if grounded:
		_ground_ring(host, at + FOOT, 66.0, 0.36)
	FxField.leaves(host, at, 7, Vector2(facing, -0.6), 100.0, 190.0)
	FxField.embers(host, at, 12, 16.0, 70.0, EMBER)
	ScreenFx.shock(host, at, 54.0, 1.7, 0.17, 12.0)
	ScreenFx.chroma(host, at, 2.0, 0.12)
	ScreenFx.punch(host, 0.018)


# --- Q 붉은 이동 ---

static func chain_color(chain: int) -> Color:
	return Color(CHAIN_COLORS[mini(chain, CHAIN_COLORS.size()) - 1] if chain > 0 else RED, 0.85)


## 경로와 달에 같은 색이 들어가야 피격 이펙트가 겹칠 때에도 몇 번째인지 알아볼 수 있다.
static func _chain_ink(chain: int) -> Dictionary:
	if chain == 0:
		return {}
	var tint: Color = chain_color(chain)
	var mid := Vector3(tint.r, tint.g, tint.b)
	return {&"c_mid": mid, &"c_bright": mid.lerp(Vector3.ONE, 0.42)}


## 표식이 없으면 이동음만, 소모하면 도·레·미·솔·라·높은 도·높은 레로 이어진다.
static func q_path(host: Node, line: PackedVector2Array, hit_points: Array[Vector2], facing: int, target: Vector2, chain: int, last: bool, target_hit: bool = true) -> void:
	var start: Vector2 = line[0]
	var arrival: Vector2 = line[-1]
	var index: int = clampi(chain - 1, 0, CHAIN_NOTES.size() - 1)
	var power: float = 1.0 + 0.10 * index
	var inks: Dictionary = _chain_ink(chain)
	Sfx.play(&"q")
	if chain > 0:
		Sfx.q_string(index, pow(2.0, CHAIN_NOTES[index] / 12.0))
	if last:
		Sfx.play(&"q_last")
	var along: Vector2 = (arrival - line[-2]).normalized()
	if along == Vector2.ZERO:
		along = Vector2(facing, 0.0)
	if line.size() == 2:
		_q_ribbons(host, start, arrival, along, power, inks)
	else:
		FxRibbon.along(host, RIBBON, line, Q_WIDTH * power, Q_LIFE, inks).z_index = Z_BEHIND
	# Q의 소리와 큰 검흔은 선택한 대상에 맞춘다. 경로상의 적은 제때 가벼운 선으로 표시한다.
	if not hit_points.is_empty():
		Sfx.play(&"hit_1", 1.0, -3.0)
	if target_hit:
		_q_wound(host, target, along, power, chain)
		SkillStroke.paint(host, SkillStroke.Motif.CUT, target, along, 0.23, chain, chain_color(chain), last)
	for at: Vector2 in hit_points:
		if at.is_equal_approx(target):
			continue
		_cut(host, at, along.angle(), 60.0 * power, 4.0, 0.18)
		FxField.sparks(host, at, 6, along, 56.0, 300.0, RED)
	_q_arrival(host, start, arrival, along, power)
	_q_moon(host, target, chain, last, inks)
	if target_hit and last and chain > 1:
		_q_finisher(host, target, along)


## 마지막 표식을 터뜨리는 실제 대상 뒤에서 달이 닫힌다. 경로에 맞은 다른 적은 종지가 아니다.
static func _q_moon(host: Node, target: Vector2, chain: int, last: bool, inks: Dictionary) -> void:
	# 이전 달을 치우지 않으면 후광이 겹쳐 하얗게 탄다
	if is_instance_valid(_chain_moon):
		_chain_moon.queue_free()
	if chain <= 0:
		return
	# 일곱 연속이어도 각성 틱으로 표식이 남았다면 보름달은 아직 닫지 않는다.
	var phase: float = 1.0 if last else minf(0.89, CHAIN_PHASE[mini(chain, CHAIN_PHASE.size()) - 1])
	var look: Dictionary = {
		&"phase": Vector2.ONE * phase, &"tilt": CHAIN_MOON_TILT, &"shade": 0.45, &"corona": 9.0, &"glow_power": 0.45,
		&"scale_range": Vector2(0.92, 1.06), &"break_at": 0.30 if last else 0.45, &"crack": Vector2(0.15, 1.0) if last else Vector2.ZERO,
	}
	look.merge(inks)
	_chain_moon = _moon(host, target + Vector2(0.0, -6.0), CHAIN_MOON_RADIUS + 2.0 * chain, 0.85 if last else 0.55, look)
	_chain_moon.z_index = Z_MOON


static func _q_ribbons(host: Node, start: Vector2, arrival: Vector2, along: Vector2, power: float, inks: Dictionary) -> void:
	var tip: Vector2 = arrival + along * Q_OVERSHOOT
	FxRibbon.straight(host, RIBBON, start - along * 14.0, tip, Q_WIDTH * power, Q_LIFE, inks).z_index = Z_BEHIND
	for side: float in [-1.0, 1.0]:
		var offset: Vector2 = along.orthogonal() * side * FxKit.art_rng.randf_range(11.0, 17.0) * power
		var from: Vector2 = start.lerp(arrival, FxKit.art_rng.randf_range(0.05, 0.35)) + offset
		FxRibbon.straight(host, RIBBON, from, start.lerp(tip, FxKit.art_rng.randf_range(0.86, 1.0)) + offset * 0.5, 7.0 * power, Q_LIFE * 0.62, {&"tip": 0.6}, 0.015).z_index = Z_BEHIND


static func _q_wound(host: Node, at: Vector2, along: Vector2, power: float, chain: int) -> void:
	# 오가는 박자마다 검흔의 기울기와 불꽃 색을 바꾼다. 다음 소모 전에 이전 획은 가늘어진다.
	var lean := -0.36 if chain % 2 == 0 else 0.36
	var travel := along.rotated(lean)
	_cut(host, at, travel.angle(), 104.0 * power, 6.0 * power, 0.16)
	_burst(host, at, 23.0 * power, 0.15, travel, 0.68, 11.0)
	_splash(host, at, 36.0 * power, 0.28, along, 0.75, 0.35)
	FxField.sparks(host, at, int(10 * power), travel, 53.0, 380.0, chain_color(chain))
	FxField.ink(host, at, int(6 * power), along, 80.0, 250.0, INK)


static func _q_arrival(host: Node, start: Vector2, arrival: Vector2, along: Vector2, power: float) -> void:
	_ground_ring(host, arrival + FOOT, 40.0 * power, 0.32)
	FxField.leaves(host, arrival, int(6 * power), along + Vector2(0.0, -0.5), 130.0, 170.0)
	FxField.leaves(host, start, 4, -along + Vector2(0.0, -0.4), 160.0, 70.0)
	FxLight.flash(host, arrival, RED, 120.0 * power, 0.9 * power, 0.24)
	ScreenFx.kick(host, along, 5.7 * power)
	ScreenFx.shake(host, 0.19 * power)
	ScreenFx.chroma(host, arrival, 1.6 * power, 0.12)


## 연속 사용 중 마지막 한 획을 소비했을 때만 보름달이 갈라진다.
static func _q_finisher(host: Node, at: Vector2, along: Vector2) -> void:
	for angle: float in [-0.62, 0.62]:
		_cut(host, at, along.angle() + angle, 230.0, 13.0, 0.40, 0.05 + (angle + 0.62) * 0.04)
	_splash(host, at, 76.0, 0.6, along, 0.2, 0.4, 0.04)
	FxField.shards(host, at, 22, 320.0, EMBER, 0.7)
	FxField.leaves(host, at, 16, Vector2.UP, 300.0, 250.0, 12.0, 1.5)
	ScreenFx.impact(host, at, 0.05)
	ScreenFx.shock(host, at, 130.0, 6.0, 0.4)


# --- 표식 ---

## 네 갈래로 반짝이는 빛
static func _glint(host: Node, at: Vector2, radius: float, life: float, wait: float = 0.0) -> FxQuad:
	var quad: FxQuad = FxQuad.spawn(host, BURST, at, Vector2.ONE * radius * 2.0, life, {&"spikes": 4.0, &"inner": 0.8}, wait)
	quad.rotation = PI * 0.25
	return quad


## 표식이 깨지는 순간(소모할 때마다). 달 조각이 튀고 기운이 흩어진다. (GDD 10장: 소모 시 터지는 이펙트)
static func mark_shatter(host: Node, points: Array[Vector2]) -> void:
	Sfx.play(&"shatter")
	for at in points:
		_glint(host, at, 17.0, 0.20)
		_ring(host, at, 5.0, 17.0, 5.0, 0.26)
		FxField.shards(host, at, 6, 170.0, RED, 0.45)
		FxField.sparks(host, at, 4, Vector2.UP, 360.0, 150.0, EMBER, 0.24)


## 붉은 기운(E)이 Q를 되돌려 준 순간, 칼 쥔 손에 빛이 맺힌다.
static func q_ready(host: Node2D, offset: Vector2) -> void:
	_glint(host, host.global_position + offset, 10.0, 0.26, 0.12).z_index = Z_BLADE


# --- Shift 달의 이동 ---

## 휘어진 달빛을 타고 옮겨 간다. 궤적을 따라 달이 그믐에서 보름으로 차오른다.
static func shift(host: Node, start: Vector2, arrival: Vector2, facing: int) -> void:
	Sfx.play(&"shift")
	SkillStroke.paint(host, SkillStroke.Motif.STEP, arrival + FOOT - Vector2(0, 3), Vector2.RIGHT, 0.33).scale.x = facing
	var line: PackedVector2Array = FxRibbon.arc_points(start, arrival, SHIFT_LIFT)
	var glow: Dictionary = {&"ink": 0.0, &"root": 0.3, &"tip": 0.45, &"core": 0.8}
	glow.merge(MOONLIGHT)
	FxRibbon.along(host, RIBBON, line, 15.0, 0.42, glow).z_index = Z_BEHIND
	for i in SHIFT_MOONS:
		var k: float = float(i + 1) / SHIFT_MOONS
		var at: Vector2 = line[int(k * (line.size() - 1) * 0.92)]
		var look: Dictionary = {&"phase": Vector2.ONE * lerpf(0.14, 1.0, k * k), &"tilt": -0.35, &"corona": 6.0, &"break_at": 0.45, &"shade": 0.35}
		look.merge(MOONLIGHT)
		_moon(host, at, 4.5 + 3.5 * k, 0.34 + 0.16 * k, look, i * 0.016).z_index = FxQuad.DEFAULT_Z + 1
	_shift_gates(host, start, arrival, facing)
	FxLight.flash(host, arrival, PALE, 90.0, 0.8, 0.3)
	ScreenFx.kick(host, arrival - start, 5.0)
	ScreenFx.shake(host, 0.24)


## 떠난 자리의 달은 이지러지고 도착한 자리의 달은 차오른다.
static func _shift_gates(host: Node, start: Vector2, arrival: Vector2, facing: int) -> void:
	var closing: Dictionary = {&"phase": Vector2(0.62, 0.02), &"tilt": 0.0 if facing < 0 else PI, &"scale_range": Vector2(1.0, 0.86), &"break_at": 0.5, &"shade": 0.25}
	closing.merge(MOONLIGHT)
	_moon(host, start, 25.0, 0.32, closing).z_index = -1
	var opening: Dictionary = {&"phase": Vector2(0.30, 0.42), &"tilt": -0.5 if facing > 0 else PI + 0.5, &"scale_range": Vector2(0.82, 1.18), &"break_at": 0.28, &"shade": 0.0}
	opening.merge(MOONLIGHT)
	_moon(host, arrival, 27.0, 0.44, opening).z_index = -1
	FxField.shards(host, start, 6, 110.0, PALE, 0.4)
	FxField.sparks(host, arrival, 12, Vector2(facing, 0.0), 360.0, 200.0, PALE)
	FxField.leaves(host, arrival, 4, Vector2(facing, -0.4), 160.0, 120.0)


## 도착하자마자 달빛 한 줄기가 가까운 적에게 꽂혀 표식이 된다.
static func shift_mark(host: Node, arrival: Vector2, target: Vector2) -> void:
	Sfx.play(&"shift_mark")
	var glow: Dictionary = {&"ink": 0.0, &"root": 0.35, &"tip": 0.2}
	glow.merge(MOONLIGHT)
	FxRibbon.along(host, RIBBON, FxRibbon.arc_points(arrival, target, 9.0, 12), 11.0, 0.32, glow, 0.04)
	_burst(host, target, 19.0, 0.22, target - arrival, 0.3, 9.0, 0.05)
	FxField.sparks(host, target, 8, target - arrival, 120.0, 190.0, PALE)


# --- G 붉은 낙인 ---

## 하늘에서 달빛이 내리꽂히고 적의 몸에 인장이 찍힌다.
static func brand_cast(host: Node, target: Enemy, delay: float) -> void:
	Sfx.play(&"brand_cast")
	var center: Vector2 = target.global_position - FOOT
	FxQuad.spawn(host, BEAM, target.global_position + Vector2(0.0, 6.0 - BEAM_SIZE.y * 0.5), BEAM_SIZE, 0.42)
	_ground_ring(host, target.global_position, 56.0, 0.36)
	_burst(host, center, 34.0, 0.22, Vector2.DOWN, 0.2, 11.0)
	FxField.sparks(host, center, 18, Vector2.UP, 150.0, 260.0, RED)
	FxField.embers(host, center, 14, 18.0, 60.0, EMBER)
	FxLight.flash(host, center, RED, 130.0, 1.1, 0.34)
	ScreenFx.kick(host, Vector2.DOWN, 7.0)
	ScreenFx.shake(host, 0.32)
	BrandSeal.attach(target, delay)


## 표식이 한꺼번에 터지는 자리. 터진 개수가 많을수록 크다. (G, R 공통)
## with_moon이 false면 달과 동그라미를 뺀다. R은 주인공 뒤의 큰 달 하나가 주인공이라 적마다 달이 뜨면 어지럽다.
static func mark_burst(host: Node, at: Vector2, count: int, with_moon: bool) -> void:
	var power: float = 0.7 + 0.16 * count
	SkillStroke.paint(host, SkillStroke.Motif.SPLIT, at, Vector2.UP, 0.32, count)
	_splash(host, at, 60.0 * power, 0.55, Vector2.UP, 0.0, 0.4)
	if with_moon:
		_moon(host, at, 17.0 * power, 0.42, {&"crack": Vector2(0.45, 1.0), &"scale_range": Vector2(1.0, 1.55), &"break_at": 0.12, &"corona": 14.0})
		_burst(host, at, 44.0 * power, 0.24, Vector2.UP, 0.0, 17.0)
		_ring(host, at, 26.0 * power, 62.0 * power, 15.0, 0.44).z_index = Z_BEHIND
	for i in count:
		_cut(host, at, FxKit.art_rng.randf() * TAU, 92.0 * power, 5.0, 0.24, 0.03 + i * 0.028)
	FxField.shards(host, at, 7 + count * 3, 300.0 * power, RED)
	FxField.sparks(host, at, 12 + count * 4, Vector2.UP, 360.0, 380.0, EMBER)
	FxField.ink(host, at, 8 + count * 2, Vector2.UP, 300.0, 240.0, INK)
	FxLight.flash(host, at, RED, 130.0 * power, 1.3, 0.4)


## G의 자동 폭발에만 더해지는 화면 전체의 충격
static func brand_burst(host: Node, at: Vector2, count: int) -> void:
	Sfx.play(&"brand_burst")
	var power: float = 0.7 + 0.12 * count
	_ground_ring(host, at + FOOT, 104.0 * power, 0.5)
	FxField.leaves(host, at, 6 + count * 2, Vector2.UP, 220.0, 260.0, 10.0, 1.4)
	ScreenFx.impact(host, at, 0.05)
	ScreenFx.shock(host, at, 170.0 * power, 8.0, 0.5, 30.0)
	ScreenFx.shake(host, 0.62 * power)
	ScreenFx.punch(host, 0.05)
	ScreenFx.chroma(host, at, 6.0 * power, 0.24)
	ScreenFx.darken(host, at, 0.45, 0.04, 0.35)


# --- F 붉은 잔영 ---

## 초승달 두 개가 몸을 감싸 돌며 자세가 끝날 때까지 닫혀 간다. 남은 시간이 눈에 보인다.
static func stance(body: Node2D, offset: Vector2, time: float) -> FxQuad:
	Sfx.play(&"veil_open")
	var ward: FxQuad = FxQuad.spawn(body, WARD, body.global_position + offset, Vector2(96.0, 96.0), time, {&"radius": 31.0})
	ward.scale.x = 0.67
	ward.rotation = 0.26 * (body as Player).facing if body is Player else 0.26
	FxField.gather(body.get_parent(), body.global_position + offset, 14, 52.0, EMBER, 0.2)
	FxField.sparks(body.get_parent(), body.global_position + offset, 8, Vector2.UP, 360.0, 130.0, RED, 0.22)
	return ward


## 헛돌고 끝났을 때 조용히 흩어진다.
static func stance_fade(host: Node, at: Vector2) -> void:
	Sfx.play(&"veil_fold")
	SkillStroke.paint(host, SkillStroke.Motif.FOLD, at, Vector2.RIGHT, 0.27)
	_ring(host, at, 26.0, 38.0, 4.0, 0.22)
	FxField.embers(host, at, 8, 24.0, 30.0, RED, 0.5)


## 반격: 베인 것은 잔영뿐이다. 원래 자리에는 단풍잎이 흩어지고, 적의 등 뒤에서 한 박자 늦게 베인 자국이 벌어진다.
static func counter(host: Node, from: Vector2, target: Vector2, arrival: Vector2, facing: int) -> void:
	Sfx.play(&"counter")
	var along: Vector2 = (arrival - from).normalized()
	_cut(host, from, -0.5 * facing, 92.0, 6.0, 0.26)
	_burst(host, from, 30.0, 0.22, Vector2(-facing, -0.4), 0.3, 11.0)
	FxField.leaves(host, from, 22, Vector2.UP, 360.0, 200.0, 12.0, 1.5)
	FxField.ink(host, from, 12, Vector2.UP, 360.0, 160.0, INK)
	FxRibbon.along(host, RIBBON, FxRibbon.arc_points(from, arrival, 12.0), 24.0, 0.42).z_index = Z_BEHIND
	for i in 3:
		_cut(host, target, along.angle() + deg_to_rad([-38.0, 34.0, 4.0][i]), [120.0, 120.0, 168.0][i], [7.0, 7.0, 11.0][i], 0.30, 0.05 + i * 0.05)
	_crescent(host, target + Vector2(0.0, -4.0), 44.0, 0.55, along.angle() - 0.4 * facing, 0.36, 0.05)
	_splash(host, target, 62.0, 0.55, along, 0.6, 0.4, 0.05)
	_burst(host, target, 44.0, 0.26, along, 0.5, 17.0, 0.05)
	_ground_ring(host, target + FOOT, 70.0, 0.4, 0.05)
	FxField.sparks(host, target, 26, along, 120.0, 400.0, RED)
	FxLight.flash(host, target, RED, 170.0, 1.2, 0.36)
	ScreenFx.impact(host, from, 0.07)
	ScreenFx.kick(host, along, 9.0)
	ScreenFx.shake(host, 0.5)
	ScreenFx.chroma(host, target, 6.0, 0.2)


# --- R 붉은 달의 폭발과 각성 ---

## 세상이 한 컷 뒤집혀 붉은 달 앞에 그림자만 선다. 그 정적이 끝나는 순간 검기가 사방을 벤다.
static func moon_burst(host: Node, center: Vector2, radius: float) -> void:
	Sfx.play(&"moon_impact")
	ScreenFx.impact(host, center, 0.10)
	ScreenFx.punch(host, 0.06)
	var moon: FxQuad = _moon(host, center + R_MOON_LIFT, R_MOON_RADIUS, R_MOON_LIFE, {&"scale_range": Vector2(0.80, 1.04), &"corona": 22.0, &"break_at": 0.50, &"crack": Vector2(0.0, 0.6), &"glow_power": 0.7, &"limb_from": R_RELEASE_WAIT / R_MOON_LIFE})
	moon.z_index = Z_MOON
	SkillStroke.paint(host, SkillStroke.Motif.ECLIPSE, center + R_MOON_LIFT, Vector2.RIGHT, 0.86, R_MOON_RADIUS).z_index = Z_BEHIND
	# 방이 사라지면 함께 멈추도록 host에 묶인 Tween으로 미룬다
	moon.add_to_group(SkillStroke.GROUP)
	moon.create_tween().tween_callback(_moon_release.bind(host, center, radius)).set_delay(R_RELEASE_WAIT)


static func _moon_release(host: Node, center: Vector2, radius: float) -> void:
	Sfx.play(&"moon_release")
	_r_screen(host, center, radius)
	_splash(host, center, 104.0, 0.75, Vector2.UP, 0.1, 0.25)
	_burst(host, center, 58.0, 0.22, Vector2.UP, 0.0, 19.0)
	for i in R_BLADES:
		_r_blade(host, center, radius, TAU * (i + FxKit.art_rng.randf_range(-0.28, 0.28)) / R_BLADES, i)
	# 땅 아래로 내려간 쪽은 지형에 가려 둥근 막이 땅에서 솟은 것처럼 보인다
	_ring(host, center, radius * 0.4, radius, 24.0, 0.62).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, radius, 0.6)
	FxField.sparks(host, center, 46, Vector2.UP, 360.0, 520.0, RED, 0.5)
	FxField.shards(host, center, 22, 380.0, EMBER, 0.7)
	FxField.embers(host, center, 40, 70.0, 110.0, EMBER, 1.5)
	FxField.leaves(host, center, 34, Vector2.UP, 300.0, 330.0, 20.0, 2.0)
	FxField.ink(host, center, 26, Vector2.UP, 300.0, 300.0, INK, 0.7)
	FxLight.flash(host, center, RED, radius * 1.7, 1.5, 0.8)


static func _r_screen(host: Node, center: Vector2, radius: float) -> void:
	ScreenFx.shock(host, center, radius * 1.9, 12.0, 0.7, 40.0)
	ScreenFx.shake(host, 1.0)
	ScreenFx.punch(host, 0.10)
	ScreenFx.chroma(host, center, 9.0, 0.35)
	ScreenFx.zoom_blur(host, center, 0.5, 0.2)
	ScreenFx.darken(host, center, 0.6, 0.12, 0.7)


static func _r_blade(host: Node, center: Vector2, radius: float, angle: float, index: int) -> void:
	var direction: Vector2 = Vector2.from_angle(angle)
	var reach: float = radius * FxKit.art_rng.randf_range(0.72, 1.0)
	FxRibbon.straight(host, RIBBON, center + direction * 20.0, center + direction * reach, FxKit.art_rng.randf_range(12.0, 22.0), 0.42, {&"tip": 0.5, &"root": 0.5}, (index % 4) * 0.022).z_index = Z_BEHIND


## 각성이 끝나는 순간. 이지러진 달이 깨져 흩어진다.
static func awake_end(host: Node, center: Vector2) -> void:
	Sfx.play(&"awake_end")
	_ring(host, center, 20.0, 84.0, 10.0, 0.5).z_index = Z_BEHIND
	FxField.shards(host, center + Vector2(0.0, -12.0), 22, 190.0, RED, 0.8)
	FxField.embers(host, center, 22, 30.0, 50.0, EMBER, 1.2)
	FxField.leaves(host, center, 12, Vector2.UP, 300.0, 130.0, 14.0, 1.6)
	ScreenFx.shock(host, center, 90.0, 7.0, 0.45)
	ScreenFx.shake(host, 0.3)


# --- 준비 ---

## 셰이더는 처음 그려질 때 컴파일되어 화면이 순간 멈춘다. 시작할 때 보이지 않게 한 번씩 그려 그 멈칫함을 없앤다.
static func warm_up(host: Node, at: Vector2) -> void:
	for shader: Shader in [SLASH, CUT, BURST, RING, MOON, BEAM, WARD, SEAL, AURA, FIELD, SPLASH]:
		_hide(FxQuad.spawn(host, shader, at, Vector2(2.0, 2.0), WARM_UP_TIME))
	# 띠 모양 조각은 네모 조각과 그리는 방식이 달라 따로 컴파일된다
	_hide(FxRibbon.straight(host, RIBBON, at, at + Vector2(2.0, 0.0), 2.0, WARM_UP_TIME))
	FxField.sparks(host, at, 1, Vector2.DOWN, 0.0, 1.0, Color(RED, 0.0), WARM_UP_TIME)
	FxField.leaves(host, at, 1, Vector2.DOWN, 0.0, 1.0, 0.0, WARM_UP_TIME)
	FxField.ink(host, at, 1, Vector2.DOWN, 0.0, 1.0, Color(INK, 0.0), WARM_UP_TIME)
	FxLight.flash(host, at, RED, 1.0, 0.01, WARM_UP_TIME)
	ScreenFx.of(host)


static func _hide(quad: FxQuad) -> void:
	quad.z_index = -50
