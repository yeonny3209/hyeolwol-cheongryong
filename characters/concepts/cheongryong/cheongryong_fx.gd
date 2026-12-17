class_name CheongryongFx
extends RefCounted
## 청룡 스킬 연출을 한곳에 모은다. 붓으로 그린 물결이 바탕이고 큰 기술마다 푸른 용이 함께 나온다. (GDD 10장: 파랑 + 초록)
## 게임 규칙과 무관한 그림 효과만 두고, 판정과 수치는 건드리지 않는다.

const WATER_SLASH: Shader = preload("res://characters/fx/shaders/water_slash.gdshader")
const WAVE: Shader = preload("res://characters/fx/shaders/wave.gdshader")
const WATER_JET: Shader = preload("res://characters/fx/shaders/water_jet.gdshader")
const WATERFALL: Shader = preload("res://characters/fx/shaders/waterfall.gdshader")
const RIPPLE_SEAL: Shader = preload("res://characters/fx/shaders/ripple_seal.gdshader")
const PEARL: Shader = preload("res://characters/fx/shaders/pearl.gdshader")
const AURA: Shader = preload("res://characters/fx/shaders/aura.gdshader")
const RIBBON: Shader = preload("res://characters/fx/shaders/ribbon.gdshader")
const CUT: Shader = preload("res://characters/fx/shaders/cut.gdshader")
const BURST: Shader = preload("res://characters/fx/shaders/burst.gdshader")
const RING: Shader = preload("res://characters/fx/shaders/ring.gdshader")
const SPLASH: Shader = preload("res://characters/fx/shaders/splash.gdshader")

## 연출 셰이더에 넘기는 색 묶음. 파랑이 바탕이고, 용의 힘이 실린 것은 초록으로 기운다.
const AZURE: Dictionary = {
	&"c_hot": Vector3(0.94, 1.0, 0.99), &"c_bright": Vector3(0.42, 0.95, 0.96), &"c_mid": Vector3(0.05, 0.50, 0.90),
	&"c_deep": Vector3(0.0, 0.14, 0.36), &"c_ink": Vector3(0.0, 0.012, 0.028),
}
const JADE: Dictionary = {
	&"c_hot": Vector3(0.95, 1.0, 0.95), &"c_bright": Vector3(0.50, 1.0, 0.78), &"c_mid": Vector3(0.06, 0.66, 0.66),
	&"c_deep": Vector3(0.0, 0.20, 0.28), &"c_ink": Vector3(0.0, 0.014, 0.024),
}
const BLUE: Color = Color(0.10, 0.56, 1.0)
const AQUA: Color = Color(0.42, 0.95, 0.96)
const GREEN: Color = Color(0.34, 0.96, 0.70)
const MIST: Color = Color(0.16, 0.50, 0.78, 0.30)

## 컨셉을 바꿀 때 아직 남아 있는 물과 용을 한꺼번에 거두는 그룹
const LINGER_GROUP: StringName = &"cheongryong_linger"
## 몸 중심에서 발까지의 거리(px)
const FOOT: Vector2 = Vector2(0.0, 20.0)
## 청기 최대치. 세기의 비율을 잴 때만 쓴다.
const FULL: float = 7.0

## 기본 공격 타마다 칼이 지나는 각도(도), 굵기, 남는 시간
const SLASH_FROM: Array[float] = [-130.0, 34.0]
const SLASH_HEIGHT: Array[float] = [36.0, 38.0]
const SLASH_THICKNESS: Array[float] = [15.0, 17.0]
const SLASH_LIFE: Array[float] = [0.24, 0.29]
const SLASH_TILT: Array[float] = [-9.0, 11.0]
## 판정 끝(몸 앞 끝 12px + 사거리)에 날 끝이 닿게 하는 여유
const SLASH_BODY: float = 13.0
const SLASH_MARGIN: float = 28.0
const HIT_ANGLE: Array[float] = [34.0, -44.0]

## 물줄기의 폭(px, 물보라가 들어갈 여백까지)과 남는 시간. 청기가 많을수록 굵어진다.
const JET_WIDTH: Vector2 = Vector2(42.0, 66.0)
const JET_LIFE: float = 0.44
## 청기가 이만큼 쌓이면 물줄기를 감아 도는 용이 함께 날아간다
const JET_DRAGON_FROM: int = 4

const TRANSFORM_WAIT: float = 0.34
const AWAKEN_WAIT: float = 0.06
const WARM_UP_TIME: float = 0.25

## 겹치는 순서: 큰 용 → 먹과 물 → 적 → 물줄기 → 날아가는 용 → 주인공 → 칼날. 주인공은 늘 물 위에 남는다.
const Z_GIANT: int = -3
const Z_BEHIND: int = -2
const Z_STREAM: int = 5
const Z_RIDER: int = 6
const Z_BLADE: int = 8


# --- 조각 하나씩 ---

## 색을 따로 주지 않으면 푸른 물빛으로 그린다.
static func _quad(host: Node, shader: Shader, at: Vector2, size: Vector2, life: float, params: Dictionary = {}, wait: float = 0.0) -> FxQuad:
	params.merge(AZURE)
	return FxQuad.spawn(host, shader, at, size, life, params, wait)


static func _ribbon(host: Node, shader: Shader, line: PackedVector2Array, width: float, life: float, params: Dictionary = {}, wait: float = 0.0) -> FxRibbon:
	params.merge(AZURE)
	return FxRibbon.along(host, shader, line, width, life, params, wait)


static func _cut(host: Node, at: Vector2, angle: float, length: float, thickness: float, life: float, wait: float = 0.0) -> void:
	var quad: FxQuad = _quad(host, CUT, at, Vector2(length, thickness * 2.2 + 14.0), life, {&"thickness": thickness}, wait)
	quad.rotation = angle
	quad.z_index = Z_BLADE


static func _burst(host: Node, at: Vector2, radius: float, life: float, direction: Vector2, bias: float = 0.0, spikes: float = 13.0, wait: float = 0.0) -> FxQuad:
	var quad: FxQuad = _quad(host, BURST, at, Vector2.ONE * radius * 2.0, life, {&"bias": bias, &"spikes": spikes}, wait)
	quad.rotation = direction.angle()
	return quad


static func _ring(host: Node, at: Vector2, from: float, to: float, band: float, life: float, flatten: Vector2 = Vector2.ONE, wait: float = 0.0) -> FxQuad:
	return _quad(host, RING, at, Vector2.ONE * (maxf(from, to) + 14.0) * 2.0, life, {&"radius_from": from, &"radius_to": to, &"band": band, &"flatten": flatten}, wait)


## 발밑에 눕는 물결
static func _ground_ring(host: Node, foot: Vector2, to: float, life: float, wait: float = 0.0) -> void:
	_quad(host, RING, foot, Vector2.ONE * (to + 14.0) * 2.0, life, {
		&"radius_from": to * 0.25, &"radius_to": to, &"band": 8.0, &"flatten": Vector2(1.0, 0.22), &"even": 1.0,
	}, wait)


## 물이 튄 자국. 몸들의 뒤에 깔아 하얀 물거품을 또렷하게 한다.
static func _splash(host: Node, at: Vector2, radius: float, life: float, direction: Vector2, bias: float = 0.5, water: float = 0.75, wait: float = 0.0) -> void:
	var quad: FxQuad = _quad(host, SPLASH, at, Vector2.ONE * radius * 2.0, life, {&"bias": bias, &"blood": water}, wait)
	quad.rotation = direction.angle()
	quad.z_index = Z_BEHIND


## 발밑에서 솟구치는 물기둥. 폭포를 뒤집은 것이다.
static func _pillar(host: Node, foot: Vector2, reach: float, height: float, life: float, wait: float = 0.0) -> void:
	var size := Vector2((reach + 20.0) * 2.0, height)
	var quad: FxQuad = _quad(host, WATERFALL, foot - Vector2(0.0, height * 0.5), size, life, {&"reach": reach, &"self_timed": 1.0}, wait)
	quad.scale.y = -1.0
	quad.z_index = Z_BEHIND


# --- 기본 공격 ---

static func slash(host: Node, center: Vector2, facing: int, step: AttackStep, index: int) -> FxQuad:
	var i: int = clampi(index, 0, SLASH_FROM.size() - 1)
	Sfx.play(StringName("cr_swing_%d" % i))
	var radii := Vector2(step.reach + SLASH_BODY, SLASH_HEIGHT[i])
	var quad: FxQuad = _quad(host, WATER_SLASH, center, (radii + Vector2.ONE * SLASH_MARGIN) * 2.0, SLASH_LIFE[i], {
		&"angle_from": deg_to_rad(SLASH_FROM[i]),
		&"radii": radii, &"thickness": SLASH_THICKNESS[i], &"sweep_end": step.hit_time / SLASH_LIFE[i],
	})
	quad.prepare_swing(step, i, true, SLASH_TILT[i], radii)
	quad.scale.x = facing
	quad.rotation = deg_to_rad(SLASH_TILT[i]) * facing
	quad.z_index = Z_BLADE
	var up: float = -0.5 if i == 1 else 0.3
	FxField.drops(host, center + Vector2(facing * radii.x * 0.7, up * 24.0), 6, Vector2(facing, up - 0.5), 60.0, 200.0, BLUE, 0.5, 10.0)
	return quad


## 맞은 자리에서 물이 터져 벤 쪽으로 튄다.
static func basic_hit(host: Node, at: Vector2, facing: int, index: int) -> void:
	Sfx.play(&"cr_hit", 1.0 + 0.08 * index)
	var angle: float = deg_to_rad(HIT_ANGLE[clampi(index, 0, HIT_ANGLE.size() - 1)])
	var direction := Vector2(cos(angle) * facing, sin(angle))
	var finish := index == HIT_ANGLE.size() - 1
	_cut(host, at, direction.angle(), 92.0 if finish else 64.0, 6.0 if finish else 4.5, 0.18)
	_burst(host, at, 27.0 if finish else 18.0, 0.16, direction, 0.65)
	_splash(host, at, 34.0, 0.36, direction, 0.7)
	FxField.drops(host, at, 12, direction + Vector2(0.0, -0.35), 95.0, 290.0, BLUE)
	FxField.sparks(host, at, 7, direction, 90.0, 300.0, AQUA, 0.24)
	FxLight.flash(host, at, BLUE, 80.0, 0.85, 0.2)
	ScreenFx.kick(host, direction, 6.0 if finish else 3.7, ScreenFx.Hit.FINISHER if finish else ScreenFx.Hit.NORMAL)
	ScreenFx.shake(host, 0.22 if finish else 0.12)
	if finish:
		_ring(host, at, 6.0, 42.0, 5.0, 0.22, _across(direction, 0.50))
		ScreenFx.shock(host, at, 54.0, 1.6, 0.18, 12.0)
		ScreenFx.punch(host, 0.014)


# --- 디버프 청기 ---

## 푸른 문양이 새로 새겨진다.
static func debuff_apply(host: Node, at: Vector2) -> void:
	Sfx.play(&"cr_apply")
	_ring(host, at, 21.0, 7.0, 3.5, 0.24)
	_ring(host, at, 14.0, 5.0, 2.0, 0.22, Vector2.ONE, 0.06)
	FxField.drops(host, at, 5, Vector2.UP, 200.0, 90.0, AQUA, 0.4)


## 문양이 깨지며 그 아래의 몸에서 물이 솟구친다. 용 상태나 각성 중이면 더 크다.
static func debuff_burst(host: Node, at: Vector2, body: Vector2, strong: bool) -> void:
	Sfx.play(&"cr_burst", 0.88 if strong else 1.0)
	var power: float = 1.35 if strong else 1.0
	SkillStroke.recall(host, body, [at], AQUA)
	SkillStroke.paint(host, SkillStroke.Motif.SURF, body, Vector2.DOWN, 0.26, power * 0.82, GREEN if strong else BLUE)
	var glint: FxQuad = _burst(host, at, 19.0 * power, 0.22, Vector2.UP, 0.0, 4.0)
	glint.rotation = PI * 0.25
	_ring(host, at, 5.0, 24.0 * power, 6.0, 0.30)
	FxField.shards(host, at, 7, 190.0, AQUA, 0.45)
	_pillar(host, body + FOOT, 12.0 * power, 104.0 * power, 0.42)
	_splash(host, body, 54.0 * power, 0.5, Vector2.UP, 0.25, 0.8)
	_burst(host, body, 33.0 * power, 0.24, Vector2.UP, 0.4, 15.0)
	_ground_ring(host, body + FOOT, 46.0 * power, 0.4)
	FxField.drops(host, body, int(16 * power), Vector2.UP, 120.0, 330.0 * power, BLUE, 0.75, 8.0)
	FxField.mist(host, body, 3, 12.0, 40.0, MIST, 0.6, 22.0)
	FxLight.flash(host, body, BLUE, 110.0 * power, 1.15, 0.32)
	ScreenFx.kick(host, Vector2.UP, 4.0 * power)
	ScreenFx.shake(host, 0.30 * power)
	if strong:
		_ring(host, body, 16.0, 60.0, 12.0, 0.42).z_index = Z_BEHIND
		FxField.scales(host, body, 7, Vector2.UP, 160.0, 210.0, 8.0)


# --- Q 청기 에너지 ---

## 물줄기는 누르는 순간 끝까지 뻗는다. 청기가 많을수록 굵어지고, 넷부터는 용이 감아 돌며 함께 날아간다.
static func jet(host: Node, from: Vector2, to: Vector2, count: int, hit: bool, ahead: Vector2, blocked: bool) -> void:
	var power: float = count / FULL
	var along: Vector2 = ahead
	var reach := from.distance_to(to)
	Sfx.play(&"cr_q_up" if ahead.y < 0.0 else &"cr_q", 1.06 - 0.16 * power, 2.0 * power)
	var start: Vector2 = from + along * minf(13.0, reach * 0.25)
	if reach >= 1.0:
		_ribbon(host, WATER_JET, PackedVector2Array([start, to]), lerpf(JET_WIDTH.x, JET_WIDTH.y, power), JET_LIFE, {&"charge": power}).z_index = Z_STREAM
	_ring(host, start, 6.0, 25.0 + 12.0 * power, 8.0, 0.30, _across(along, 0.36))
	_burst(host, start, 22.0 + 10.0 * power, 0.18, along, 0.7, 11.0)
	for i in mini(2 + int(2.0 * power), int(reach / 26.0)):
		var at: Vector2 = start.lerp(to, 0.28 + 0.22 * i)
		_ring(host, at, 5.0, 15.0 + 8.0 * power, 5.0, 0.28, _across(along, 0.34), 0.02 + 0.03 * i)
	FxField.drops(host, start, 8, -along + Vector2(0.0, -0.6), 120.0, 170.0, BLUE, 0.5)
	_jet_end(host, to, along, power, hit, blocked)
	if count >= JET_DRAGON_FROM and reach >= 34.0:
		_jet_dragon(host, from, to, along, count)
	ScreenFx.kick(host, along, 6.0 + 4.0 * power if hit else 1.8)
	if hit:
		ScreenFx.shake(host, 0.23 + 0.22 * power)
	if hit and count >= int(FULL):
		ScreenFx.impact(host, to, 0.05)
		ScreenFx.shock(host, to, 110.0, 7.0, 0.42)
		ScreenFx.chroma(host, to, 6.0, 0.22)


## 물줄기를 가로지르는 쪽. 옆으로 쏘면 아래, 위로 쏘면 오른쪽이다.
static func _side(along: Vector2) -> Vector2:
	return Vector2.DOWN if absf(along.x) >= absf(along.y) else Vector2.RIGHT


## 물줄기에 가로놓이는 고리의 납작한 비율. 옆으로 쏘면 세로로 길고, 위로 쏘면 가로로 길다.
static func _across(along: Vector2, thin: float) -> Vector2:
	return Vector2(thin, 1.0) if _side(along) == Vector2.DOWN else Vector2(1.0, thin)


static func _jet_end(host: Node, to: Vector2, along: Vector2, power: float, hit: bool, blocked: bool) -> void:
	var size: float = (1.0 if hit else 0.72) * (1.0 + 0.55 * power)
	if blocked:
		SkillStroke.paint(host, SkillStroke.Motif.SURF, to, along, 0.30, size, AQUA)
		_ring(host, to, 8.0, 32.0 * size, 9.0, 0.34, _across(along, 0.45))
		_splash(host, to, 46.0 * size, 0.46, -along, 0.72, 0.8)
	# 부딪힌 물은 되튀고, 빗나간 물은 앞으로 흩어진다
	var spray: Vector2 = (-along if blocked else along) + Vector2(0.0, -0.7)
	FxField.drops(host, to, int(18 * size), spray, 150.0, 300.0 * size, BLUE, 0.7, 6.0)
	FxField.mist(host, to, 3, 9.0, 46.0, MIST, 0.6, 20.0 * size)
	if not hit:
		return
	_burst(host, to, 34.0 * size, 0.24, along, 0.45, 15.0)
	_cut(host, to, along.angle() + 1.25, 92.0 * size, 7.0, 0.24)
	FxField.sparks(host, to, int(12 * size), along, 120.0, 380.0, AQUA)
	FxLight.flash(host, to, BLUE, 110.0 * size, 1.1, 0.28)


static func _jet_dragon(host: Node, from: Vector2, to: Vector2, along: Vector2, count: int) -> void:
	var k: float = float(count - JET_DRAGON_FROM) / (FULL - JET_DRAGON_FROM)
	# 용은 물줄기를 가로질러 굽이친다 (위로 쏘면 좌우로)
	var side: Vector2 = _side(along)
	var line := PackedVector2Array([from - along * 10.0 + side * 12.0, from.lerp(to, 0.35) - side * 7.0, from.lerp(to, 0.72) + side * 5.0, to])
	var dragon: DragonFlight = DragonFlight.fly(host, line, 0.24, lerpf(4.6, 7.8, k), lerpf(120.0, 190.0, k), Z_RIDER, JADE)
	dragon.dives = true
	dragon.sway = 9.0
	dragon.sway_length = 78.0
	dragon.jaw = 1.0
	dragon.wind = 1.0
	dragon.flare = 0.35


## 용 상태: 감도는 용의 입에서 물이 갈라져 나와 적마다 휘어 날아간다. 적이 많으면 하나하나는 가볍게 그린다.
static func jet_volley(host: Node, mouth: Vector2, targets: Array[Vector2], facing: int, count: int, hits: PackedByteArray) -> void:
	var power: float = count / FULL
	Sfx.play(&"cr_q_dragon", 1.04 - 0.12 * power, 1.5 * power)
	_burst(host, mouth, 30.0, 0.20, Vector2(facing, 0.0), 0.3, 13.0)
	_ring(host, mouth, 8.0, 44.0, 10.0, 0.34)
	FxLight.flash(host, mouth, AQUA, 130.0, 1.0, 0.3)
	if targets.is_empty():
		var ahead := Vector2(facing, 0.0)
		# 목표가 없으면 입가로 흩어지는 물안개만 남긴다.
		FxField.drops(host, mouth, 10, ahead, 110.0, 155.0, GREEN, 0.35)
		FxField.mist(host, mouth, 4, 12.0, 55.0, MIST, 0.5, 20.0)
		return
	var share: float = 1.0 / sqrt(float(targets.size()))
	for i in targets.size():
		_volley_stream(host, mouth, targets[i], i, power, share, hits[i] != 0)
	if not hits.has(1):
		return
	ScreenFx.shake(host, 0.36 + 0.30 * power)
	ScreenFx.kick(host, targets[0] - mouth, 6.0 + 4.0 * power)
	ScreenFx.punch(host, 0.03)


static func _volley_stream(host: Node, mouth: Vector2, target: Vector2, index: int, power: float, share: float, hit: bool) -> void:
	var lift: float = (12.0 + 7.0 * (index % 3)) * minf(mouth.distance_to(target) / 90.0, 1.0)
	var line: PackedVector2Array = FxRibbon.arc_points(mouth, target, lift, 14)
	var params := JADE.duplicate()
	params[&"charge"] = power
	_ribbon(host, WATER_JET, line, lerpf(JET_WIDTH.x, JET_WIDTH.y, power) * lerpf(0.49, 0.82, share), JET_LIFE, params).z_index = Z_STREAM
	if not hit:
		return
	var along: Vector2 = (line[-1] - line[-2]).normalized()
	var size: float = 1.0 + 0.4 * power
	_burst(host, target, 34.0 * size, 0.24, along, 0.35, 13.0)
	_ring(host, target, 8.0, 34.0 * size, 6.0, 0.32).z_index = Z_BEHIND
	_splash(host, target, 48.0 * size, 0.45, along, 0.4, 0.8)
	FxField.drops(host, target, maxi(int(18 * share * size), 4), -along + Vector2(0.0, -0.7), 170.0, 300.0, BLUE, 0.7, 6.0)
	FxField.scales(host, target, maxi(int(6 * share), 1), Vector2.UP, 200.0, 160.0)
	if index < 3:
		SkillStroke.paint(host, SkillStroke.Motif.SURF, target, along, 0.24, size * 0.72, GREEN)
		FxLight.flash(host, target, BLUE, 100.0, 0.9, 0.28)


# --- F 물결 베기 ---

static func wave_cast(host: Node, center: Vector2, facing: int) -> void:
	Sfx.play(&"cr_wave")
	var radii := Vector2(40.0, 30.0)
	var quad: FxQuad = _quad(host, WATER_SLASH, center, (radii + Vector2.ONE * SLASH_MARGIN) * 2.0, 0.24, {
		&"angle_from": deg_to_rad(-118.0), &"angle_to": deg_to_rad(70.0), &"radii": radii, &"thickness": 15.0, &"sweep_end": 0.16,
	})
	quad.scale.x = facing
	quad.z_index = Z_BLADE
	_ring(host, center + Vector2(facing * 16.0, 0.0), 6.0, 28.0, 6.0, 0.26, Vector2(0.36, 1.0))
	FxField.drops(host, center + Vector2(facing * 18.0, 0.0), 8, Vector2(facing, -0.6), 100.0, 210.0, BLUE, 0.5, 8.0)
	ScreenFx.kick(host, Vector2(facing, 0.0), 3.5)
	ScreenFx.shake(host, 0.16)


static func wave_hit(host: Node, at: Vector2, facing: int) -> void:
	Sfx.play(&"cr_wave_hit", 0.92)
	var along := Vector2(facing, 0.0)
	SkillStroke.paint(host, SkillStroke.Motif.SURF, at, along, 0.28, 0.88, AQUA)
	_cut(host, at, deg_to_rad(80.0), 84.0, 7.0, 0.24)
	_burst(host, at, 29.0, 0.22, along, 0.6, 13.0)
	_splash(host, at, 42.0, 0.42, along, 0.7, 0.8)
	FxField.drops(host, at, 14, -along + Vector2(0.0, -0.6), 120.0, 310.0, BLUE, 0.65, 8.0)
	FxField.sparks(host, at, 8, along, 80.0, 330.0, AQUA, 0.26)
	FxLight.flash(host, at, BLUE, 92.0, 0.95, 0.24)
	ScreenFx.kick(host, along, 5.0)
	ScreenFx.shake(host, 0.27)


## 힘이 다한 물결이 앞으로 무너진다.
static func wave_break(host: Node, at: Vector2, facing: int) -> void:
	_ring(host, at, 10.0, 34.0, 6.0, 0.30, Vector2(0.42, 1.0))
	FxField.drops(host, at, 16, Vector2(facing, -1.0), 110.0, 220.0, BLUE, 0.6, 14.0)
	FxField.mist(host, at, 2, 12.0, 30.0, MIST, 0.5, 18.0)


# --- G 용의 포효 ---

## 등 뒤에서 커다란 용의 머리가 솟아 울부짖는다. 먹선 고리가 실제 범위(radius)까지 퍼진다.
static func roar(host: Node, center: Vector2, facing: int, radius: float, is_dragon: bool) -> void:
	Sfx.play(&"cr_roar", 0.9 if is_dragon else 1.0, 1.5 if is_dragon else 0.0)
	_roar_head(host, center, facing, is_dragon)
	_ring(host, center, radius, radius * 0.35, 16.0, 0.50).z_index = Z_BEHIND
	for i in 3:
		_ring(host, center, radius * (0.62 + 0.14 * i), radius * 0.18, 12.0 - 2.5 * i, 0.46, Vector2.ONE, 0.07 + 0.08 * i).z_index = Z_BEHIND
	# 어두운 옷이 묻히지 않도록 등 뒤에는 먹 대신 밝은 물빛을 깐다
	_burst(host, center, radius * 0.52, 0.42, Vector2.UP, 0.15, 17.0).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, radius, 0.55)
	_ground_ring(host, center + FOOT, radius * 0.7, 0.45, 0.10)
	FxField.drops(host, center + FOOT, 34, Vector2.UP, 150.0, 360.0, BLUE, 0.85, 26.0)
	FxField.mist(host, center + FOOT, 8, 46.0, 60.0, MIST, 0.8, 30.0)
	FxField.scales(host, center, 14, Vector2.UP, 200.0, 240.0, 24.0, 1.4)
	FxLight.flash(host, center, BLUE, radius * 1.6, 1.25, 0.6)
	ScreenFx.shock(host, center, radius * 1.5, 11.0, 0.6, 34.0)
	ScreenFx.shake(host, 0.85)
	ScreenFx.punch(host, 0.07)
	ScreenFx.chroma(host, center, 7.0, 0.32)
	ScreenFx.zoom_blur(host, center, 0.35, 0.2)
	ScreenFx.darken(host, center, 0.42, 0.10, 0.5)
	if is_dragon:
		ScreenFx.impact(host, center, 0.06)


static func _roar_head(host: Node, center: Vector2, facing: int, is_dragon: bool) -> void:
	var size: float = 1.28 if is_dragon else 1.0
	var line := PackedVector2Array()
	for point: Vector2 in [Vector2(-10.0, 34.0), Vector2(-50.0, 2.0), Vector2(-46.0, -48.0), Vector2(-6.0, -74.0), Vector2(26.0, -62.0)]:
		line.append(center + Vector2(point.x * facing, point.y) * size)
	var dragon: DragonFlight = DragonFlight.fly(host, line, 0.11, 12.5 * size, 560.0 * size, Z_BEHIND, JADE if is_dragon else AZURE)
	dragon.hold = 0.44
	dragon.fade = 0.30
	dragon.roars = true
	dragon.tail_fade = 60.0 * size
	dragon.sway = 0.0
	dragon.rush = 2.2
	dragon.wind = 0.8


## 속박이 풀려 물줄기가 끊어진다.
static func bind_snap(host: Node, at: Vector2) -> void:
	_ring(host, at, 12.0, 27.0, 5.0, 0.26, Vector2(1.0, 0.5))
	FxField.drops(host, at, 14, Vector2.UP, 300.0, 150.0, BLUE, 0.6, 14.0)


# --- Shift 용의 폭포 ---

## 첫 물이 바닥에 닿는 순간
static func waterfall_land(host: Node, foot: Vector2, radius: float) -> void:
	Sfx.play(&"cr_fall")
	_ground_ring(host, foot, radius * 1.7, 0.5)
	_ground_ring(host, foot, radius * 1.2, 0.4, 0.07)
	_splash(host, foot, radius * 1.7, 0.6, Vector2.UP, 0.55, 0.85)
	_burst(host, foot - Vector2(0.0, 6.0), radius * 1.1, 0.24, Vector2.UP, 0.6, 17.0)
	FxField.drops(host, foot, 30, Vector2.UP, 130.0, 400.0, BLUE, 0.9, radius * 0.5)
	FxField.mist(host, foot, 8, radius * 0.8, 60.0, MIST, 0.8, radius * 0.6)
	FxField.scales(host, foot, 8, Vector2.UP, 130.0, 260.0, radius * 0.3, 1.2)
	ScreenFx.shock(host, foot, radius * 2.2, 8.0, 0.45)
	ScreenFx.kick(host, Vector2.DOWN, 9.0)
	ScreenFx.shake(host, 0.55)
	ScreenFx.chroma(host, foot, 4.0, 0.2)


## 물이 몸을 때릴 때마다. 처음 닿을 때만 크게 튄다.
static func pour_hit(host: Node, at: Vector2, first: bool) -> void:
	var spot: Vector2 = at
	Sfx.play(&"cr_drop_hit", 0.89 if first else 1.09, 0.0 if first else -4.0)
	SkillStroke.paint(host, SkillStroke.Motif.DROP, at, Vector2.RIGHT, 0.15 if first else 0.095, 1.2 if first else 0.82)
	_burst(host, spot, 27.0 if first else 13.0, 0.20 if first else 0.14, Vector2.UP, 0.4, 11.0)
	FxField.drops(host, spot, 12 if first else 3, Vector2.UP, 170.0, 250.0 if first else 170.0, AQUA, 0.5, 6.0)
	if first:
		_cut(host, at, PI * 0.5, 92.0, 7.0, 0.24)


## 용 상태에서 폭포를 부르면 발밑의 물살이 몸을 밀어 준다. (이동 속도 증가)
static func haste(player: Player) -> void:
	var host: Node = player.get_parent()
	_ground_ring(host, player.global_position, 42.0, 0.36)
	FxField.drops(host, player.global_position, 12, Vector2.UP, 160.0, 190.0, GREEN, 0.5, 10.0)


## 빨라진 동안 달리는 발밑에 이는 물살
static func wake(host: Node, foot: Vector2, direction: float) -> void:
	FxField.drops(host, foot + Vector2(-direction * 4.0, -1.0), 2, Vector2(-direction, -0.8), 50.0, 120.0, GREEN, 0.4, 2.0)
	FxField.mist(host, foot + Vector2(-direction * 8.0, -3.0), 1, 3.0, 14.0, MIST, 0.4, 11.0)


# --- 쿨타임 초기화 (청기 일곱 개) ---

## 돌던 구슬이 몸으로 빨려 들고, 작은 용이 몸을 타고 하늘로 오른다.
static func reset(host: Node, center: Vector2, orbs: Array[Vector2], gained: bool) -> void:
	Sfx.play(&"cr_reset")
	for at in orbs:
		_ribbon(host, RIBBON, FxRibbon.arc_points(at, center, 8.0, 8), 9.0, 0.26, {&"ink": 0.0, &"root": 0.4, &"tip": 0.3})
		FxField.sparks(host, at, 3, center - at, 40.0, 160.0, AQUA, 0.2)
	_burst(host, center, 46.0, 0.26, Vector2.UP, 0.3, 17.0, 0.05)
	_ring(host, center, 12.0, 66.0, 13.0, 0.46, Vector2.ONE, 0.05).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, 72.0, 0.45, 0.05)
	_pillar(host, center + FOOT, 17.0, 180.0, 0.50, 0.04)
	_climbing_dragon(host, center, gained)
	FxField.drops(host, center + FOOT, 22, Vector2.UP, 120.0, 320.0, BLUE, 0.8, 14.0)
	FxField.scales(host, center, 16 if gained else 7, Vector2.UP, 220.0, 200.0, 12.0, 1.4)
	FxLight.flash(host, center, GREEN if gained else BLUE, 150.0, 1.2, 0.45)
	ScreenFx.shock(host, center, 110.0, 7.0, 0.42)
	ScreenFx.chroma(host, center, 4.0, 0.22)
	ScreenFx.punch(host, 0.045)
	ScreenFx.shake(host, 0.42)


## 몸의 앞뒤를 번갈아 지나며 감아 오른다. 뒤로 돌아간 동안은 주인공에게 가려진다.
static func _climbing_dragon(host: Node, center: Vector2, gained: bool) -> void:
	var line := PackedVector2Array([center + Vector2(0.0, 34.0), center + Vector2(0.0, -130.0), center + Vector2(0.0, -360.0)])
	var dragon: DragonFlight = DragonFlight.spiral(host, line, 0.80, 6.4 if gained else 4.6, 210.0 if gained else 150.0, Z_STREAM, Z_BLADE, JADE if gained else AZURE)
	dragon.coil_radius = 30.0
	dragon.coil_pitch = 84.0
	dragon.sway = 0.0
	dragon.rush = 1.0
	dragon.fade = 0.12
	dragon.jaw = 0.7
	dragon.wind = 1.0
	dragon.flare = 0.3
	dragon.shed_interval = 0.05


# --- R 푸른 용의 각성 ---

## 세상이 한 컷 뒤집혀 거대한 용의 그림자 앞에 주인공만 선다. 그 정적이 끝나는 순간 물기둥이 솟는다.
static func awaken(host: Node, center: Vector2, facing: int) -> void:
	Sfx.play(&"cr_awaken")
	var current := SkillStroke.paint(host, SkillStroke.Motif.REWIND, center, Vector2.RIGHT, 0.66)
	current.z_index = Z_BEHIND
	ScreenFx.impact(host, center, 0.10)
	ScreenFx.punch(host, 0.06)
	var line := PackedVector2Array()
	for point: Vector2 in [Vector2(-330.0, 190.0), Vector2(-200.0, 70.0), Vector2(-40.0, 10.0), Vector2(120.0, -40.0), Vector2(150.0, -130.0), Vector2(10.0, -190.0), Vector2(-120.0, -280.0), Vector2(-60.0, -480.0), Vector2(0.0, -900.0)]:
		line.append(center + Vector2(point.x * facing, point.y))
	var dragon: DragonFlight = DragonFlight.fly(host, line, 2.3, 21.0, 640.0, Z_GIANT, AZURE)
	# 반전 컷에 이미 몸이 화면을 가로지르고 있도록 조금 날아온 상태에서 시작한다
	dragon.advance(0.62)
	dragon.rush = 1.0
	dragon.sway = 12.0
	dragon.sway_length = 260.0
	dragon.jaw = 0.85
	dragon.wind = 0.9
	dragon.fade = 0.2
	dragon.shed_interval = 0.02
	current.create_tween().tween_callback(_awaken_release.bind(host, center)).set_delay(AWAKEN_WAIT)


static func _awaken_release(host: Node, center: Vector2) -> void:
	_pillar(host, center + FOOT, 30.0, 330.0, 0.85)
	_burst(host, center, 62.0, 0.24, Vector2.UP, 0.2, 19.0)
	_splash(host, center, 106.0, 0.75, Vector2.UP, 0.2, 0.75)
	_ring(host, center, 30.0, 150.0, 22.0, 0.62).z_index = Z_BEHIND
	_ring(host, center, 20.0, 100.0, 12.0, 0.5, Vector2.ONE, 0.10).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, 150.0, 0.6)
	FxField.drops(host, center + FOOT, 48, Vector2.UP, 130.0, 470.0, BLUE, 1.1, 24.0)
	FxField.scales(host, center, 40, Vector2.UP, 200.0, 330.0, 24.0, 2.2)
	FxField.embers(host, center, 30, 70.0, 100.0, AQUA, 1.5)
	FxField.mist(host, center + FOOT, 10, 60.0, 80.0, MIST, 1.0, 34.0)
	FxLight.flash(host, center, BLUE, 270.0, 1.45, 0.8)
	ScreenFx.shock(host, center, 300.0, 12.0, 0.7, 40.0)
	ScreenFx.shake(host, 1.0)
	ScreenFx.punch(host, 0.09)
	ScreenFx.chroma(host, center, 8.0, 0.35)
	ScreenFx.zoom_blur(host, center, 0.45, 0.2)
	ScreenFx.darken(host, center, 0.5, 0.12, 0.7)


## 여의주의 물이 다 빠져 깨진다.
static func awaken_end(host: Node, center: Vector2) -> void:
	Sfx.play(&"cr_awaken_end")
	_ring(host, center, 20.0, 80.0, 10.0, 0.5).z_index = Z_BEHIND
	FxField.shards(host, center + Vector2(0.0, -15.0), 18, 180.0, AQUA, 0.8)
	FxField.drops(host, center + Vector2(0.0, -15.0), 24, Vector2.UP, 300.0, 190.0, BLUE, 0.9, 20.0)
	ScreenFx.shock(host, center, 90.0, 7.0, 0.45)
	ScreenFx.shake(host, 0.28)


# --- T 용 변신 ---

## 물기둥이 솟고 하늘에서 온 용이 그것을 감아 내려온다. 용이 몸에 깃드는 순간 세상이 한 번 뒤집힌다.
static func transform(host: Node, center: Vector2, lock_time: float, scales: int) -> void:
	Sfx.play(&"cr_transform")
	var spine := SkillStroke.paint(host, SkillStroke.Motif.SCALES, center, Vector2.RIGHT, lock_time, scales)
	_pillar(host, center + FOOT, 26.0, 330.0, 0.80)
	var dragon: DragonFlight = DragonFlight.spiral(host, PackedVector2Array([center + Vector2(0.0, -420.0), center + Vector2(0.0, -200.0), center]), TRANSFORM_WAIT, 10.5, 380.0, Z_GIANT, Z_BLADE, JADE)
	dragon.dives = true
	dragon.coil_radius = 50.0
	dragon.coil_pitch = 150.0
	dragon.sway = 0.0
	dragon.jaw = 0.9
	dragon.wind = 1.0
	dragon.flare = 0.2
	dragon.advance(0.06)
	_ground_ring(host, center + FOOT, 84.0, 0.5)
	_ground_ring(host, center + FOOT, 60.0, 0.4, 0.16)
	FxField.gather(host, center, 46, 110.0, AQUA, TRANSFORM_WAIT)
	FxField.drops(host, center + FOOT, 26, Vector2.UP, 90.0, 420.0, BLUE, 0.9, 18.0)
	FxLight.flash(host, center, AQUA, 190.0, 0.9, 0.5)
	ScreenFx.darken(host, center, 0.62, TRANSFORM_WAIT, 0.5)
	ScreenFx.shake(host, 0.4)
	spine.create_tween().tween_callback(_transform_release.bind(host, center)).set_delay(TRANSFORM_WAIT)


static func _transform_release(host: Node, center: Vector2) -> void:
	_burst(host, center, 72.0, 0.28, Vector2.UP, 0.15, 21.0)
	_splash(host, center, 92.0, 0.5, Vector2.UP, 0.1, 0.95)
	_ring(host, center, 24.0, 132.0, 24.0, 0.6).z_index = Z_BEHIND
	_ring(host, center, 16.0, 84.0, 12.0, 0.5, Vector2.ONE, 0.08).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, 140.0, 0.6)
	for i in 8:
		var direction: Vector2 = Vector2.from_angle(TAU * (i + FxKit.art_rng.randf_range(-0.25, 0.25)) / 8.0)
		_ribbon(host, RIBBON, PackedVector2Array([center + direction * 22.0, center + direction * FxKit.art_rng.randf_range(90.0, 130.0)]), FxKit.art_rng.randf_range(12.0, 20.0), 0.42, {&"tip": 0.5, &"root": 0.5}, (i % 3) * 0.02).z_index = Z_BEHIND
	FxField.scales(host, center, 44, Vector2.UP, 360.0, 300.0, 16.0, 2.0)
	FxField.drops(host, center, 34, Vector2.UP, 300.0, 380.0, BLUE, 0.9, 16.0)
	FxLight.flash(host, center, GREEN, 240.0, 1.4, 0.7)
	ScreenFx.impact(host, center, 0.08)
	ScreenFx.shock(host, center, 260.0, 12.0, 0.65, 38.0)
	ScreenFx.shake(host, 1.0)
	ScreenFx.punch(host, 0.10)
	ScreenFx.chroma(host, center, 8.0, 0.35)


## 용이 몸에서 풀려 하늘로 돌아간다.
static func form_end(host: Node, center: Vector2) -> void:
	Sfx.play(&"cr_form_end")
	_ring(host, center, 24.0, 96.0, 12.0, 0.55).z_index = Z_BEHIND
	_ground_ring(host, center + FOOT, 80.0, 0.5)
	FxField.scales(host, center, 30, Vector2.UP, 220.0, 190.0, 22.0, 1.9)
	FxField.drops(host, center, 20, Vector2.UP, 160.0, 240.0, BLUE, 0.9, 16.0)
	FxLight.flash(host, center, GREEN, 150.0, 0.9, 0.5)
	ScreenFx.shock(host, center, 110.0, 7.0, 0.5)
	ScreenFx.shake(host, 0.35)


# --- 준비 ---

## 셰이더는 처음 그려질 때 컴파일되어 화면이 순간 멈춘다. 시작할 때 보이지 않게 한 번씩 그려 그 멈칫함을 없앤다.
static func warm_up(host: Node, at: Vector2) -> void:
	for shader: Shader in [WATER_SLASH, WAVE, WATERFALL, RIPPLE_SEAL, PEARL, AURA, CUT, BURST, RING, SPLASH]:
		_quad(host, shader, at, Vector2(2.0, 2.0), WARM_UP_TIME).z_index = -50
	for shader: Shader in [WATER_JET, RIBBON]:
		_ribbon(host, shader, PackedVector2Array([at, at + Vector2(2.0, 0.0)]), 2.0, WARM_UP_TIME).z_index = -50
	var dragon: DragonFlight = DragonFlight.fly(host, PackedVector2Array([at, at + Vector2(30.0, 0.0)]), 0.01, 0.5, 20.0, -50, AZURE)
	dragon.hold = WARM_UP_TIME
	var hidden := Color(BLUE, 0.0)
	FxField.drops(host, at, 1, Vector2.DOWN, 0.0, 1.0, hidden, WARM_UP_TIME)
	FxField.mist(host, at, 1, 0.0, 1.0, hidden, WARM_UP_TIME)
	FxField.sparks(host, at, 1, Vector2.DOWN, 0.0, 1.0, hidden, WARM_UP_TIME)
	FxLight.flash(host, at, BLUE, 1.0, 0.01, WARM_UP_TIME)
	ScreenFx.of(host)
