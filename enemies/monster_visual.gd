class_name MonsterVisual
extends EnemyVisual
## 구역 적의 그림. 몸(MonsterData.Body)마다 그리는 함수가 하나씩 있고 빛깔은 MonsterData.palette를 쓴다.
## 걸음, 예고(움츠림, 치켜듦), 공격(뻗음), 공중 자세가 몸마다 다르게 보인다. 원점은 발, 앞은 +x다.
## 그림 에셋이 생기면 이 파일만 스프라이트로 바꾼다. (GDD 12장: 생성형 AI 그림은 쓰지 않는다)

## 1px 걸을 때마다 걸음 위상이 나아가는 정도
const STRIDE_SCALE: float = 0.16
const PHASE_WINDUP: int = 2
const PHASE_ACTIVE: int = 3
const WALKING: float = 6.0
const LAND_SQUASH: Vector2 = Vector2(0.18, -0.16)

## 무릎을 꿇을 때 몸이 내려앉는 높이 (몸 그림 좌표)
const KNEEL_DROP: float = 6.0

var data: MonsterData
var motion: Vector2 = Vector2.ZERO
var grounded: bool = true
var phase: int = 0
var move_kind: int = -1
var attack_index: int = -1
var pending_beat: bool = false
## 보스 2단계: 몸 둘레에 기운이 일렁인다
var enraged: bool = false
## 사슬이 끊겨 무릎을 꿇은 모습 (천관)
var kneeling: bool = false
## 묵설의 자세: 방향을 바꿔도 혈월은 화면 왼쪽, 청룡은 오른쪽 반신이 빛난다
var stance: int = 0
## 소랑의 칼이 운다: 진짜만 칼날이 푸르게 떨린다
var trembling: bool = false
## 갑주가 드러나 피해를 두 배로 받는 동안 금빛이 감돈다 (천관)
var exposed: bool = false
var _stride: float = 0.0
var _was_grounded: bool = true
var _vanish_left: float = 0.0
var _vanish_time: float = 0.0
var _tip: Vector2 = Vector2(8, -24)
var _main: Color
var _lit: Color
var _shade: Color
var _accent: Color
var _eye: Color
var _part: ShapeBatch = ShapeBatch.new()
## 2단계 기운은 테두리를 두르지 않고 몸 뒤에 따로 그린다
var _glow: ShapeBatch = ShapeBatch.new()


func setup(new_data: MonsterData) -> void:
	data = new_data
	# 사람 모양 적처럼 숨 쉬며 다시 그린다 (EnemyVisual의 쉬는 그림 주기)
	kind = Kind.SWORDSMAN
	var colors: PackedColorArray = data.palette
	_main = colors[0] if colors.size() > 0 else Color.GRAY
	_lit = colors[1] if colors.size() > 1 else _main.lightened(0.2)
	_shade = colors[2] if colors.size() > 2 else _main.darkened(0.3)
	_accent = colors[3] if colors.size() > 3 else Color(0.8, 0.2, 0.2)
	_eye = colors[4] if colors.size() > 4 else Color(1, 0.85, 0.4)
	if _shadow != null:
		_shadow.half_width = data.body_size.x * 0.5


## 순간이동: 잠깐 옅어졌다 돌아온다.
func flicker(time: float) -> void:
	_vanish_time = time
	_vanish_left = time
	Sfx.play(&"mon_blink")


func _process(delta: float) -> void:
	super(delta)
	if _death_time > 0.0:
		return
	if pending_beat or trembling or exposed:
		queue_redraw()
	_stride += absf(motion.x) * delta * STRIDE_SCALE
	# 공중에서 내려앉는 순간 몸이 눌린다
	if grounded and not _was_grounded and data != null and not data.flying:
		_kick(LAND_SQUASH)
	_was_grounded = grounded
	if _vanish_left > 0.0:
		_vanish_left = maxf(_vanish_left - delta, 0.0)
		modulate.a *= 1.0 - sin(PI * _vanish_left / _vanish_time) * 0.9


func _rim_color() -> Color:
	return _lit.lerp(RIM, 0.45) if data != null else RIM


func _weapon_tip() -> Vector2:
	return _tip


const STANCE_RED: Color = Color(1.0, 0.22, 0.24)
const STANCE_BLUE: Color = Color(0.30, 0.80, 1.0)
const TREMBLE_BLUE: Color = Color(0.50, 0.85, 1.0)
const EXPOSED_GOLD: Color = Color(1.0, 0.84, 0.40)


func _draw() -> void:
	if data != null and _death_time <= 0.0 and (enraged or exposed):
		_glow.clear()
		if enraged:
			_aura(_glow)
		if exposed:
			_exposed_glow(_glow)
		_glow.draw(self)
	super()
	if data != null and _death_time <= 0.0:
		_draw_regalia()
	if data != null and _death_time <= 0.0 and stance != 0:
		_glow.clear()
		_stance_glow(_glow)
		_glow.draw(self)


## 보스의 고유 단서는 피격 플래시나 몸 틀기에 가려지지 않게 별도로 그린다.
func _draw_regalia() -> void:
	if data.art == &"bell" and (pending_beat or _wind() > 0.0 or _strike_left > 0):
		var ring := Vector2(0.6 * sin(_clock * 43.0), -19)
		var gap := 1.1 if pending_beat else 0.17
		var radius: float = 7.0 + sin(_clock * 31.0) * 0.4
		draw_arc(ring, radius, -PI * 0.5 + gap, PI * 1.5 - gap, 22, _shade, 2.0)
		draw_arc(ring, radius, -PI * 0.5 + gap, PI * 1.5 - gap, 22, EXPOSED_GOLD, 0.8)
		if pending_beat:
			draw_arc(ring, radius + 2.0, -1.85, 1.5, 14, Color(EXPOSED_GOLD, 0.7), 0.8)
	if exposed:
		var chest := Vector2(0, -25.0 + (KNEEL_DROP if kneeling else 0.0))
		for side: int in [-1, 1]:
			var shape := PackedVector2Array([chest + Vector2(side * 1.5, -6), chest + Vector2(side * 5, -2), chest + Vector2(side * 3, 1), chest + Vector2(side * 5, 3), chest + Vector2(side, 6)])
			draw_polyline(shape, _shade, 2.3)
			draw_polyline(shape, EXPOSED_GOLD, 1.0)
		draw_line(chest + Vector2(0, -3), chest + Vector2(0, 3), Color.WHITE, 0.8)
	if trembling:
		for side: int in [-1, 1]:
			var shift := Vector2(1, side * (2.6 + sin(_clock * 37.0)))
			draw_line(_tip + shift, _tip + shift + Vector2(4, 6), TREMBLE_BLUE, 0.9)
	if stance != 0:
		draw_circle(_tip, 2.1, _shade)
		draw_circle(_tip, 1.2, EXPOSED_GOLD)


## 쓰는 자세의 반신이 빛난다 (몸 그림 좌표에서 등 쪽이 음수다)
func _stance_glow(shape: ShapeBatch) -> void:
	var tall: float = _height()
	var side: float = (-1.0 if stance == 1 else 1.0) * signf(scale.x)
	var color: Color = STANCE_RED if stance == 1 else STANCE_BLUE
	var pulse: float = 0.22 + 0.08 * sin(_clock * 6.0)
	_ellipse(shape, Vector2(side * 4.0, -tall * 0.55), Vector2(5.0, tall * 0.45), Color(color, pulse), 12)
	# 색이 약해도 혈월의 날카로운 획과 청룡의 물결이 다르게 보인다.
	var point := Vector2(side * 7.0, -tall * 0.72)
	if stance == 1:
		for i in 3:
			var slash := point + Vector2(side * i * 2.0, 7.0 - i * 6.0)
			shape.limb(slash, slash + Vector2(side * 1.6, -4.5), 2.1, 0.2, color.lightened(pulse))
	else:
		for i in 3:
			var wave := point + Vector2(side * (i % 2) * 2.0, i * 4.0)
			shape.strip(PackedVector2Array([wave - Vector2(4, 1), wave, wave + Vector2(4, -1)]), PackedFloat32Array([0.2, 1.8, 0.4]), PackedColorArray([color, color.lightened(pulse), color]))


func _exposed_glow(shape: ShapeBatch) -> void:
	var tall: float = _height()
	var pulse: float = 1.0 + 0.1 * sin(_clock * 8.0)
	_ellipse(shape, Vector2(0, -tall * 0.5), Vector2(data.body_size.x / data.art_scale * 0.8, tall * 0.6) * pulse, Color(EXPOSED_GOLD, 0.18), 16)


func _build(shape: ShapeBatch) -> void:
	if data == null:
		return
	match data.body:
		MonsterData.Body.QUADRUPED: _build_beast(shape)
		MonsterData.Body.BIRD:
			if data.id == &"paper_charm":
				_build_paper(shape)
			else:
				_build_bird(shape)
		MonsterData.Body.WISP: _build_wisp(shape)
		MonsterData.Body.SHOOT_SPROUT: _build_sprout(shape)
		MonsterData.Body.SLIME: _build_slime(shape)
		MonsterData.Body.STATUE: _build_statue(shape)
		MonsterData.Body.SERPENT: _build_serpent(shape)
		MonsterData.Body.CRAB: _build_crab(shape)
		_: _build_person(shape)


# --- 공통 도움 ---

func _aura(shape: ShapeBatch) -> void:
	var tall: float = _height()
	var pulse: float = 1.0 + 0.08 * sin(_clock * 7.0)
	var center := Vector2(0, -tall * 0.5)
	_ellipse(shape, center, Vector2(data.body_size.x / data.art_scale * 0.9, tall * 0.62) * pulse, Color(_accent, 0.10), 16)
	_ellipse(shape, center, Vector2(data.body_size.x / data.art_scale * 0.7, tall * 0.5) * pulse, Color(_accent, 0.10), 16)
	for i in 6:
		var a: float = _clock * 2.0 + TAU * i / 6.0
		var base: Vector2 = center + Vector2(cos(a) * tall * 0.4, tall * 0.4)
		shape.convex(PackedVector2Array([base + Vector2(-2, 0), base + Vector2(sin(_clock * 5.0 + i) * 2.0, -8.0 - 4.0 * sin(_clock * 6.0 + i)), base + Vector2(2, 0)]), Color(_accent.lightened(0.2), 0.45))

func _wind() -> float:
	return _warning


## 공격이 나간 직후 1에서 0으로 줄어든다
func _swing() -> float:
	return _strike_left / SWING_RECOVER


func _striking() -> bool:
	return phase == PHASE_ACTIVE or _strike_left > 0.0


func _walking() -> bool:
	return grounded and absf(motion.x) > WALKING


func _breath() -> float:
	return sin(_clock * 2.4)


func _height() -> float:
	return data.body_size.y / data.art_scale


func _ellipse(shape: ShapeBatch, center: Vector2, radii: Vector2, color: Color, steps: int = 12) -> void:
	var points := PackedVector2Array()
	for i in steps:
		points.append(center + Vector2.from_angle(TAU * i / steps) * radii)
	shape.convex(points, color)


## 그늘진 아래, 몸빛, 빛 받은 윗등을 겹쳐 둥근 몸을 만든다.
func _round_body(shape: ShapeBatch, center: Vector2, radii: Vector2) -> void:
	_ellipse(shape, center, radii, _shade)
	_ellipse(shape, center + Vector2(0, -radii.y * 0.16), radii * Vector2(0.94, 0.8), _main)
	_ellipse(shape, center + Vector2(-radii.x * 0.12, -radii.y * 0.46), radii * Vector2(0.58, 0.34), _lit)


func _eye_dot(shape: ShapeBatch, at: Vector2, radius: float = 1.3) -> void:
	shape.disc(at, radius + 1.0, Color(_eye, 0.3), 8)
	shape.disc(at, radius, _eye, 6)


# --- 짐승 (멧돼지, 늑대, 거북) ---

func _build_beast(shape: ShapeBatch) -> void:
	var art: StringName = data.art
	var crouch: float = _wind() * (5.0 if move_kind == MonsterMove.Kind.POUNCE else 2.2)
	if move_kind == MonsterMove.Kind.SLAM:
		crouch = -_wind() * 3.0
	if move_kind == MonsterMove.Kind.CHARGE and data.id == &"boar_king":
		crouch += _wind() * 2.2
	var lunge: float = 3.0 if phase == PHASE_ACTIVE else 0.0
	var leg: float = 13.0 if art == &"wolf" else (6.0 if art == &"turtle" else (14.0 if art == &"tiger" else 8.0))
	var radii: Vector2 = Vector2(15, 7) if art == &"wolf" else (Vector2(19, 11) if art == &"turtle" else (Vector2(21, 11) if art == &"tiger" else Vector2(16, 10)))
	var center := Vector2(lunge - crouch * 0.7, -(leg + radii.y * 0.8) + crouch)
	var reaction: float = clampf(_tilt_velocity * signf(scale.x) * 0.44, -2.2, 2.2) if _wind() <= 0.0 else 0.0
	center.x += reaction
	_beast_legs(shape, center, radii, leg, _stride + PI, _shade.darkened(0.35))
	if art == &"wolf":
		var wag: float = sin(_clock * 3.0) * 2.0
		shape.limb(center + Vector2(-radii.x + 2, -2), center + Vector2(-radii.x - 9, -9 + wag), 5.0, 2.0, _shade)
		shape.limb(center + Vector2(-radii.x - 6, -7 + wag), center + Vector2(-radii.x - 11, -11 + wag), 3.0, 1.0, _lit)
	elif art == &"boar":
		shape.limb(center + Vector2(-radii.x + 1, -3), center + Vector2(-radii.x - 4, -1 + sin(_clock * 6.0)), 1.6, 1.0, _shade)
	elif art == &"tiger":
		var flick: float = sin(_clock * 2.0) * 3.0
		shape.limb(center + Vector2(-radii.x + 2, -3), center + Vector2(-radii.x - 10, -12 + flick), 4.0, 3.0, _main)
		shape.limb(center + Vector2(-radii.x - 10, -12 + flick), center + Vector2(-radii.x - 14, -22 + flick * 1.5), 3.0, 2.4, _main)
		shape.limb(center + Vector2(-radii.x - 13, -19 + flick * 1.5), center + Vector2(-radii.x - 14, -22 + flick * 1.5), 2.6, 2.4, _shade.darkened(0.5))
	if art == &"turtle":
		_turtle_shell(shape, center, radii)
	else:
		_round_body(shape, center, radii)
	if art == &"tiger":
		_stripes(shape, center, radii)
	if art == &"boar":
		_bristles(shape, center, radii)
	if data.id == &"war_hound":
		shape.limb(center + Vector2(9, -6), center + Vector2(7, 5), 3.0, 3.5, _shade.darkened(0.3))
		for i in 3:
			shape.disc(center + Vector2(8.5 - i * 0.5, -5 + i * 4), 1.0, STEEL, 5)
	if data.id == &"corrupt_boar":
		for i in 4:
			var tuft := center + Vector2(i * 5 - 8, -7)
			shape.limb(tuft, tuft - Vector2(5 + _wind() * 4.0, 10.0 + sin(_clock * 5.0 + i)), 2.2, 0.2, _shade.darkened(0.48))
	_beast_head(shape, center - Vector2(reaction * 0.7, 0), radii, crouch)
	_beast_legs(shape, center, radii, leg, _stride, _main)


func _beast_legs(shape: ShapeBatch, center: Vector2, radii: Vector2, length: float, step: float, color: Color) -> void:
	var girth: float = 1.6 if data.art == &"tiger" else (1.3 if data.art == &"turtle" else 1.0)
	for front: float in [-1.0, 1.0]:
		var hip: Vector2 = center + Vector2(front * radii.x * 0.55, radii.y * 0.4)
		var swing: float = sin(step + (0.0 if front > 0.0 else PI)) * (0.55 if _walking() else 0.0)
		if not grounded:
			swing = 0.7 * front
		var foot: Vector2 = Vector2(hip.x + swing * length * 0.8, 0.0 if grounded else hip.y + length * 0.8)
		if grounded and front > 0 and move_kind == MonsterMove.Kind.CHARGE:
			foot.x -= _wind() * (2.5 + 3.0 * sin(_clock * 27.0))
		elif grounded and front > 0 and move_kind == MonsterMove.Kind.SLASH:
			foot += Vector2(4.0 * _swing(), -7 * _wind())
		var knee: Vector2 = hip.lerp(foot, 0.5) + Vector2(-front * 1.5, 0.0)
		shape.limb(hip, knee, 4.6 * girth, 3.4 * girth, color)
		shape.limb(knee, foot, 3.4 * girth, 2.4 * girth, color)
		shape.limb(foot + Vector2(-1, 0), foot + Vector2(2, 0) * girth, 2.0 * girth, 2.0 * girth, color.darkened(0.4))


## 호랑이 줄무늬: 등에서 배 쪽으로 가늘어지는 검은 띠
func _stripes(shape: ShapeBatch, center: Vector2, radii: Vector2) -> void:
	_ellipse(shape, center + Vector2(2, radii.y * 0.45), Vector2(radii.x * 0.7, radii.y * 0.35), Color(0.92, 0.88, 0.80), 10)
	for i in 6:
		var x: float = center.x - radii.x * 0.75 + i * radii.x * 0.3
		var top: float = center.y - radii.y * (0.95 - absf(i - 2.5) * 0.05)
		shape.convex(PackedVector2Array([Vector2(x - 1.6, top), Vector2(x + 1.6, top), Vector2(x + 2.5, top + radii.y * 0.9), Vector2(x + 1.0, top + radii.y * 1.0)]), _shade.darkened(0.55))


func _bristles(shape: ShapeBatch, center: Vector2, radii: Vector2) -> void:
	for i in 6:
		var x: float = center.x - radii.x * 0.6 + i * radii.x * 0.25
		var base_y: float = center.y - radii.y * (0.95 - absf(i - 2.5) * 0.06)
		var tip: Vector2 = Vector2(x - 2.5, base_y - 4.0 - (i % 2) * 1.5)
		shape.convex(PackedVector2Array([Vector2(x - 2.0, base_y + 1.0), tip, Vector2(x + 2.0, base_y + 1.0)]), _shade.darkened(0.3))


func _turtle_shell(shape: ShapeBatch, center: Vector2, radii: Vector2) -> void:
	var dome := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * i / 12.0
		dome.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y * 1.5 + radii.y * 0.5))
	shape.convex(dome, _shade)
	_ellipse(shape, center + Vector2(0, -radii.y * 0.3), Vector2(radii.x * 0.86, radii.y * 0.95), _main)
	for i in 3:
		var at: Vector2 = center + Vector2((i - 1) * radii.x * 0.55, -radii.y * 0.45)
		_ellipse(shape, at, Vector2(radii.x * 0.24, radii.y * 0.42), _lit, 6)
		_ellipse(shape, at + Vector2(0, 1), Vector2(radii.x * 0.14, radii.y * 0.22), _accent, 6)
	shape.limb(center + Vector2(-radii.x, radii.y * 0.5), center + Vector2(radii.x, radii.y * 0.5), 2.4, 2.4, _shade.darkened(0.3))


func _beast_head(shape: ShapeBatch, center: Vector2, radii: Vector2, crouch: float) -> void:
	var art: StringName = data.art
	var bite: float = _swing() if art == &"wolf" or art == &"tiger" else 0.0
	if art == &"tiger":
		var head: Vector2 = center + Vector2(radii.x + 2.0, -radii.y + 1.0 + crouch * 1.5)
		_ellipse(shape, center + Vector2(radii.x * 0.6, -1), Vector2(9, 10), _main, 12)
		_ellipse(shape, head + Vector2(-3, 3), Vector2(8, 7), Color(0.92, 0.88, 0.80), 12)
		_ellipse(shape, head, Vector2(9.5, 8), _main, 12)
		_ellipse(shape, head + Vector2(-1, -2), Vector2(7, 4.5), _lit, 10)
		shape.convex(PackedVector2Array([head + Vector2(2, 0), head + Vector2(11, 1), head + Vector2(11, 4), head + Vector2(3, 6)]), Color(0.92, 0.88, 0.80))
		shape.convex(PackedVector2Array([head + Vector2(3, 4), head + Vector2(10, 4.0 + bite * 5.0), head + Vector2(4, 7.0 + bite * 3.0)]), _shade.darkened(0.4))
		if bite > 0.0 or _wind() > 0.0:
			shape.convex(PackedVector2Array([head + Vector2(8, 3), head + Vector2(9, 6 + bite * 3.0), head + Vector2(10, 3)]), Color(1, 1, 0.95))
		for side: float in [-4.0, 2.0]:
			shape.convex(PackedVector2Array([head + Vector2(side - 2, -5), head + Vector2(side, -10), head + Vector2(side + 3, -5)]), _main)
			shape.disc(head + Vector2(side + 0.5, -6.5), 1.0, _shade.darkened(0.5), 5)
		for i in 3:
			shape.rect(Rect2(head + Vector2(-5 + i * 3.0, -6), Vector2(1.2, 3)), _shade.darkened(0.55))
		shape.rect(Rect2(head + Vector2(10, 0), Vector2(2, 2)), _shade.darkened(0.6))
		_eye_dot(shape, head + Vector2(4, -2), 1.3)
		_tip = head + Vector2(11, 2)
	elif art == &"wolf":
		var head: Vector2 = center + Vector2(radii.x + 2.0, -radii.y - 3.0 + crouch)
		shape.convex(PackedVector2Array([head + Vector2(-6, -5), head + Vector2(2, -6), head + Vector2(11, -1), head + Vector2(11, 1), head + Vector2(-4, 4)]), _main)
		shape.convex(PackedVector2Array([head + Vector2(-4, 2), head + Vector2(10, 1), head + Vector2(8, 3.0 + bite * 4.0), head + Vector2(-2, 5)]), _shade)
		shape.convex(PackedVector2Array([head + Vector2(-5, -4), head + Vector2(-3, -11), head + Vector2(0, -5)]), _shade)
		shape.convex(PackedVector2Array([head + Vector2(-1, -5), head + Vector2(1, -12), head + Vector2(4, -5)]), _main)
		shape.convex(PackedVector2Array([head + Vector2(-4, -3), head + Vector2(4, -5), head + Vector2(2, -2)]), _lit)
		_eye_dot(shape, head + Vector2(3, -3), 1.1)
		_tip = head + Vector2(11, 0)
	elif art == &"turtle":
		var head: Vector2 = center + Vector2(radii.x + 3.0 + _wind() * -3.0 + _swing() * 4.0, radii.y * 0.2)
		shape.limb(center + Vector2(radii.x - 4, radii.y * 0.3), head, 6.0, 5.0, _shade)
		shape.disc(head, 4.5, _main, 10)
		shape.convex(PackedVector2Array([head + Vector2(2, -2), head + Vector2(7, 0), head + Vector2(2, 3)]), _accent.darkened(0.2))
		_eye_dot(shape, head + Vector2(1, -2), 1.0)
		_tip = head + Vector2(6, 0)
	else:
		var head: Vector2 = center + Vector2(radii.x - 1.0, -2.0 + crouch * 1.5)
		shape.convex(PackedVector2Array([head + Vector2(-5, -7), head + Vector2(4, -6), head + Vector2(10, -1), head + Vector2(10, 3), head + Vector2(2, 6), head + Vector2(-5, 4)]), _main)
		shape.convex(PackedVector2Array([head + Vector2(-3, 1), head + Vector2(10, 1), head + Vector2(10, 3), head + Vector2(2, 6), head + Vector2(-4, 4)]), _shade)
		shape.rect(Rect2(head + Vector2(9, -1), Vector2(2.5, 3.5)), _lit.darkened(0.2))
		shape.convex(PackedVector2Array([head + Vector2(5, 2), head + Vector2(9, -4), head + Vector2(7, 3)]), Color(0.95, 0.92, 0.82))
		shape.convex(PackedVector2Array([head + Vector2(-4, -6), head + Vector2(-2, -11), head + Vector2(1, -6)]), _shade)
		_eye_dot(shape, head + Vector2(2, -3), 1.1)
		_tip = head + Vector2(10, 1)


# --- 새 (까마귀, 매) ---

## 부적은 날개 대신 접힌 한지 두 장과 붉은 낙관으로 방향을 보인다.
func _build_paper(shape: ShapeBatch) -> void:
	var center := Vector2(0, -8 + _breath() * 1.4)
	var seal := Color(0.75, 0.15, 0.09)
	var silk := Color(0.99, 0.89, 0.64)
	var fold: float = _wind() * 3.6
	var sag := sin(_clock * 6.0) * 1.5 + clampf(_tilt_velocity, -3.0, 3.0)
	for side: float in [-1.0, 1.0]:
		var a := center + Vector2(-3, side * 3.0)
		var b := center + Vector2(-10 + fold, side * (7.0 - fold) + sag)
		var c := center + Vector2(-16 + fold * 2.0, side * (5.0 + fold) - sag)
		shape.limb(a, b, 4.8, 4.2, silk.darkened(0.25))
		shape.limb(b, c, 4.2, 2.7, silk)
		shape.limb(a, b, 1.0, 1.0, seal)
	shape.rect(Rect2(center + Vector2(-4, -8), Vector2(10, 16)), silk)
	shape.rect(Rect2(center + Vector2(-3, -7), Vector2(8, 14)), seal)
	shape.rect(Rect2(center + Vector2(-2, -6), Vector2(6, 12)), silk)
	shape.limb(center + Vector2(1, -5), center + Vector2(1, 4), 1.4, 1.2, seal)
	for i in 3:
		shape.limb(center + Vector2(-1, i * 3 - 4), center + Vector2(3, i * 3 - 3), 1.2, 0.8, seal)
	_tip = center + Vector2(5 + fold, 0)
	_eye_dot(shape, _tip)


func _build_bird(shape: ShapeBatch) -> void:
	var diving: bool = phase == PHASE_ACTIVE and move_kind == MonsterMove.Kind.DIVE
	var flap: float = sin(_clock * 13.0)
	if phase == PHASE_WINDUP:
		flap = lerpf(flap, -0.2 if move_kind == MonsterMove.Kind.SHOOT else 1.0, _wind())
	if diving:
		flap = -1.2
	_part.clear()
	var radii: Vector2 = Vector2(9, 5.5) if data.art == &"hawk" else (Vector2(11, 7) if data.art == &"cheongu" else Vector2(8, 5))
	_bird_wing(_part, flap + 0.25, _shade.darkened(0.35), 0.85)
	_part.convex(PackedVector2Array([Vector2(-radii.x + 2, -1), Vector2(-radii.x - 8, -4), Vector2(-radii.x - 9, 1), Vector2(-radii.x - 7, 3)]), _shade)
	_round_body(_part, Vector2.ZERO, radii)
	var head := Vector2(radii.x - 1.0, -radii.y * 0.6)
	_part.disc(head, 4.2, _main, 10)
	var beak: Color = Color(0.92, 0.78, 0.35) if data.art == &"hawk" else (Color(0.95, 0.85, 0.40) if data.art == &"cheongu" else Color(0.32, 0.30, 0.36))
	if data.art == &"cheongu":
		# 천구: 붉은 얼굴과 흰 갈기, 길게 늘어진 꼬리깃
		for i in 3:
			_part.limb(Vector2(-radii.x, 0), Vector2(-radii.x - 16 - i * 4.0, 4 + i * 3.0 + sin(_clock * 3.0 + i) * 2.0), 2.4, 0.8, [_accent, _lit, _main][i])
		_part.disc(head + Vector2(-2, 1), 5.5, Color(0.92, 0.90, 0.86), 10)
		_part.disc(head + Vector2(1, -0.5), 3.6, _accent, 10)
	var open: float = _wind() * 2.0
	_part.convex(PackedVector2Array([head + Vector2(2, -2), head + Vector2(9, 0), head + Vector2(3, 0.5)]), beak)
	_part.convex(PackedVector2Array([head + Vector2(2, 0.5), head + Vector2(8, 1.0 + open), head + Vector2(3, 2)]), beak.darkened(0.3))
	_eye_dot(_part, head + Vector2(1, -1), 1.0)
	_part.limb(Vector2(1, radii.y - 1), Vector2(-1, radii.y + 4), 1.2, 1.0, beak.darkened(0.2))
	if data.id == &"cliff_vulture":
		_part.disc(head + Vector2(-3, 1), 3.3, STEEL, 8)
		_part.limb(head + Vector2(3, 1), head + Vector2(6, 4), 2.0, 0.4, beak)
	_bird_wing(_part, flap - clampf(absf(_tilt_velocity) * 0.1, 0, 0.82), _main, 1.0)
	var lift: float = _height() * 0.5
	var angle: float = 0.0
	if diving and motion.length() > 1.0:
		angle = atan2(motion.y, absf(motion.x))
	elif phase == PHASE_WINDUP:
		angle = -0.35 * _wind()
	shape.append(_part, Transform2D(angle, Vector2(0, -lift)))
	_tip = Vector2(radii.x + 9, -lift - radii.y * 0.6).rotated(angle)


func _bird_wing(shape: ShapeBatch, flap: float, color: Color, size: float) -> void:
	var shoulder := Vector2(-1, -3)
	var fold: float = _wind() if move_kind == MonsterMove.Kind.DIVE else 0.0
	var reach: float = (17.0 - 6.0 * fold) * size
	var direction: Vector2 = Vector2.from_angle(-PI * 0.5 - 0.9 + flap * -0.9)
	direction.x = -absf(direction.x) - 0.25
	direction = direction.normalized()
	var tip: Vector2 = shoulder + direction * reach
	shape.convex(PackedVector2Array([shoulder + Vector2(4, 0), tip, shoulder + Vector2(-5, 1)]), color)
	shape.convex(PackedVector2Array([shoulder + Vector2(-5, 1), tip, tip + Vector2(-5, 3) * size]), color.darkened(0.15))


# --- 떠도는 기운 (도깨비불, 바람 정령, 균열의 눈) ---

func _build_wisp(shape: ShapeBatch) -> void:
	var center := Vector2(0, -_height() * 0.5 + sin(_clock * 2.2) * 2.0)
	var swell: float = 1.0 + _wind() * 0.25 + _swing() * 0.2
	if data.id == &"jellyfish":
		var radius := 10.0 - _wind() * 3.0 + _swing() * 2.0
		_ellipse(shape, center + Vector2(0,-2), Vector2(radius, 6), _main)
		for i in 5:
			var base := center + Vector2((i - 2) * radius * 0.4, 1)
			shape.limb(base, base + Vector2(sin(_clock * 4.0 + i), 7 + i % 2 * 3), 1.8, 0.4, _lit)
			shape.disc(base + Vector2(0,-4), 0.8, _eye, 5)
		_tip = center
		return
	match data.art:
		&"wind": _wind_spirit(shape, center, swell)
		&"eye": _rift_eye(shape, center, swell)
		&"cloud": _cloud_hand(shape, center, swell)
		_: _ghost_fire(shape, center, swell)
	_tip = center


func _ghost_fire(shape: ShapeBatch, center: Vector2, swell: float) -> void:
	for layer in 3:
		var size: float = (9.0 - layer * 2.6) * swell
		var color: Color = [_shade, _main, _lit][layer]
		var flame := PackedVector2Array()
		for i in 10:
			var a: float = TAU * i / 10.0
			var radius: float = size * (1.0 + 0.12 * sin(_clock * 9.0 + i * 1.7))
			var point: Vector2 = center + Vector2.from_angle(a) * radius
			if point.y < center.y:
				point.x += (center.y - point.y) * (_wind() * -0.65 + clampf(_tilt_velocity, -5.0, 5.0) * 0.15)
				point.y -= (center.y - point.y) * (0.9 + 0.3 * sin(_clock * 7.0 + i))
			flame.append(point)
		shape.convex(flame, color)
	var core := center + Vector2(_wind() * 4.0, 2)
	shape.disc(core, 3.4 * swell, _shade.darkened(0.5), 8)
	shape.disc(core, 2.6 * swell, Color(1, 1, 0.95), 8)
	for side: float in [-1.0, 1.0]:
		shape.rect(Rect2(center + Vector2(side * 3.0 - 0.8 + 1.0, -2.0), Vector2(1.6, 2.4)), _shade.darkened(0.6))


func _wind_spirit(shape: ShapeBatch, center: Vector2, swell: float) -> void:
	for i in 3:
		var turn: float = _clock * 3.0 + TAU * i / 3.0
		var line := PackedVector2Array()
		var widths := PackedFloat32Array()
		var colors := PackedColorArray()
		for s in 8:
			var k: float = float(s) / 7.0
			line.append(center + Vector2.from_angle(turn + k * 2.4) * (4.0 + k * 9.0) * swell)
			widths.append(lerpf(3.5, 0.5, k))
			colors.append(_lit.lerp(_main, k))
		shape.strip(line, widths, colors)
	_ellipse(shape, center, Vector2(5.5, 7.0) * swell, Color(0.92, 0.94, 0.95), 10)
	_ellipse(shape, center + Vector2(1, 1), Vector2(4.0, 5.0) * swell, Color(0.80, 0.84, 0.86), 10)
	for side: float in [-1.0, 1.0]:
		shape.convex(PackedVector2Array([center + Vector2(side * 2.5 - 1.5 + 1.0, -2), center + Vector2(side * 2.5 + 1.5 + 1.0, -2.5), center + Vector2(side * 2.5 + 1.0, 0)]), _shade.darkened(0.5))


func _rift_eye(shape: ShapeBatch, center: Vector2, swell: float) -> void:
	for i in 8:
		var a: float = TAU * i / 8.0 + _clock * 0.8
		var base: Vector2 = center + Vector2.from_angle(a) * 7.0 * swell
		shape.convex(PackedVector2Array([base + Vector2.from_angle(a + 1.4) * 2.5, center + Vector2.from_angle(a) * (13.0 + 2.0 * sin(_clock * 5.0 + i)) * swell, base + Vector2.from_angle(a - 1.4) * 2.5]), _shade)
	shape.disc(center, 8.0 * swell, _main, 14)
	_ellipse(shape, center, Vector2(7.0, 4.5) * swell, Color(0.95, 0.88, 0.85), 12)
	shape.disc(center + Vector2(2.0, 0), 3.2 * swell, _accent, 10)
	var pupil := Vector2(1.4, 1.4)
	if move_kind == MonsterMove.Kind.SHOOT or move_kind == MonsterMove.Kind.BEAM:
		pupil = pupil.lerp(Vector2(0.75, 3.8), _wind())
	elif move_kind == MonsterMove.Kind.RING:
		pupil *= 1.0 + _wind() * 0.7
	_ellipse(shape, center + Vector2(2.5, 0), pupil * swell, Color(0.05, 0.0, 0.02), 8)


## 천공의 구름 손: 뭉게구름에서 긴 손가락 넷이 뻗어 나와 움켜쥐려 한다
func _cloud_hand(shape: ShapeBatch, center: Vector2, swell: float) -> void:
	for i in 5:
		var puff: Vector2 = center + Vector2(-6.0 + i * 3.0, 3.0 + sin(_clock * 2.0 + i) * 1.2)
		shape.disc(puff, (4.5 + (i % 2) * 1.5) * swell, _main if i % 2 == 0 else _lit, 10)
	var grip: float = _wind() * (0.25 if move_kind == MonsterMove.Kind.DIVE else -0.28) - _swing() * 0.4
	for i in 4:
		var root: Vector2 = center + Vector2(-4.5 + i * 3.0, -2.0)
		var angle: float = -PI * 0.5 + (i - 1.5) * 0.25 + grip * (1.0 if i < 2 else -1.0)
		var tip: Vector2 = root + Vector2.from_angle(angle) * (8.0 + (1 if i in [1, 2] else 0) * 2.0) * swell
		shape.limb(root, tip, 2.4, 1.2, _lit)
		shape.disc(tip, 0.9, _accent, 5)
	shape.disc(center + Vector2(0, 1), 2.0, _accent, 8)


# --- 죽순 도깨비 ---

func _build_sprout(shape: ShapeBatch) -> void:
	var squash: float = 1.0 - _wind() * 0.28 + (0.18 if not grounded else 0.0) + _breath() * 0.02
	var tall: float = 26.0 * squash
	var half: float = 10.0 / sqrt(squash)
	for side: float in [-1.0, 1.0]:
		var swing: float = sin(_stride + (0.0 if side > 0.0 else PI)) * (2.5 if _walking() else 0.0)
		shape.limb(Vector2(side * 4.0, -3), Vector2(side * 4.0 + swing, 0), 2.6, 2.2, _shade.darkened(0.3))
	for layer in 4:
		var k: float = float(layer) / 4.0
		var bottom: float = -2.0 - tall * k * 0.8
		var width: float = half * (1.0 - k * 0.72)
		var top: float = bottom - tall * 0.42
		var lean: float = (2.0 if layer % 2 == 0 else -1.0) * (1.0 + _swing())
		var color: Color = _main if layer % 2 == 0 else _lit
		shape.convex(PackedVector2Array([Vector2(-width, bottom), Vector2(lean, top), Vector2(width, bottom)]), color)
		shape.convex(PackedVector2Array([Vector2(lean * 0.5, bottom - 1.0), Vector2(lean, top), Vector2(width, bottom)]), color.darkened(0.2))
	var face: float = -tall * 0.32
	shape.convex(PackedVector2Array([Vector2(-5, face - 3), Vector2(6, face - 3), Vector2(5, face - 1), Vector2(-4, face - 1)]), _shade.darkened(0.4))
	_eye_dot(shape, Vector2(-1.5, face), 1.2)
	_eye_dot(shape, Vector2(3.5, face), 1.2)
	shape.rect(Rect2(Vector2(-1, face + 3), Vector2(5, 1.2 + _wind() * 1.5)), _shade.darkened(0.5))
	for side: float in [-1.0, 1.0]:
		var leaf := Vector2(2, -tall + 3)
		shape.limb(leaf, leaf + Vector2(side * (8 - _wind() * 6.0), -5.5), 4.0, 0.2, _lit)
	_tip = Vector2(2, -tall)


# --- 물방울 요괴 ---

func _build_slime(shape: ShapeBatch) -> void:
	var squash: float = 1.0 - _wind() * 0.3 + (0.25 if not grounded else 0.0) + _breath() * 0.04
	var tall: float = 18.0 * squash
	var half: float = 12.0 / sqrt(squash)
	var dome := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * i / 12.0
		dome.append(Vector2(cos(a) * half, sin(a) * tall))
	shape.convex(dome, _shade)
	var inner := PackedVector2Array()
	for point in dome:
		inner.append(point * Vector2(0.86, 0.86) + Vector2(0, -1))
	shape.convex(inner, _main)
	_ellipse(shape, Vector2(-half * 0.35, -tall * 0.62), Vector2(half * 0.22, tall * 0.14), Color(_lit, 0.9), 8)
	shape.disc(Vector2(-half * 0.42, -tall * 0.7), 1.3, Color(1, 1, 1, 0.9), 6)
	_eye_dot(shape, Vector2(half * 0.1, -tall * 0.45), 1.3)
	_eye_dot(shape, Vector2(half * 0.5, -tall * 0.45), 1.3)
	shape.rect(Rect2(Vector2(-half, -1.5), Vector2(half * 2.0, 1.5)), _shade.darkened(0.25))
	if data.id == &"toad":
		var breath := _wind() * 4.0 if move_kind == MonsterMove.Kind.LOB else 0.0
		_ellipse(shape, Vector2(half * 0.73, -tall * 0.24), Vector2(4, 3) + Vector2.ONE * breath, _lit)
		for side: int in [-1, 1]:
			var eye := Vector2(side * half * 0.54, -tall * 0.84)
			shape.disc(eye, 3.2, _main)
			_eye_dot(shape, eye + Vector2.RIGHT, 1.1)
	elif data.id == &"void_slime":
		for i in range(2, 10):
			shape.limb(dome[i], dome[i + 1], 0.9, 0.9, _lit.lightened(0.45))
	_tip = Vector2(0, -tall)


# --- 석상 ---

func _build_statue(shape: ShapeBatch) -> void:
	if data.art == &"buddha":
		_build_buddha(shape)
		return
	if data.art == &"bell" or data.id == &"bell_ghost":
		_build_bell(shape)
		return
	var stomp: float = absf(sin(_stride)) * (1.0 if _walking() else 0.0)
	var crouch: float = _wind() * 2.0
	var hip := Vector2(0, -15 + crouch)
	for side: float in [-1.0, 1.0]:
		var swing: float = sin(_stride + (0.0 if side > 0.0 else PI)) * (3.0 if _walking() else 0.0)
		var color: Color = _main if side > 0.0 else _shade
		shape.rect(Rect2(Vector2(side * 5.0 - 3.5 + swing, hip.y + 2), Vector2(7, -hip.y - 4)), color)
		shape.rect(Rect2(Vector2(side * 5.0 - 4.5 + swing, -4), Vector2(9, 4)), color.darkened(0.2))
	var top: float = hip.y - 18.0 - stomp
	shape.convex(PackedVector2Array([Vector2(-9, hip.y + 2), Vector2(-11, top), Vector2(11, top), Vector2(9, hip.y + 2)]), _main)
	shape.convex(PackedVector2Array([Vector2(1, hip.y + 2), Vector2(1, top), Vector2(11, top), Vector2(9, hip.y + 2)]), _lit)
	shape.rect(Rect2(Vector2(-10, hip.y - 2), Vector2(20, 3)), _shade.darkened(0.2))
	shape.limb(Vector2(-6, top + 6), Vector2(-2, top + 12), 1.0, 0.8, _shade.darkened(0.4))
	shape.limb(Vector2(4, top + 9), Vector2(8, top + 4), 1.0, 0.8, _shade.darkened(0.4))
	for side: float in [-1.0, 1.0]:
		shape.convex(PackedVector2Array([Vector2(side * 8.0 - 5, top + 4), Vector2(side * 8.0 - 6, top - 2), Vector2(side * 8.0 + 6, top - 3), Vector2(side * 8.0 + 5, top + 4)]), _shade if side < 0.0 else _main)
	var head := Vector2(1, top - 6)
	shape.rect(Rect2(head + Vector2(-6, -6), Vector2(12, 11)), _main)
	shape.rect(Rect2(head + Vector2(0, -6), Vector2(6, 11)), _lit)
	shape.rect(Rect2(head + Vector2(-6, -8), Vector2(12, 3)), _shade)
	shape.rect(Rect2(head + Vector2(-1, -1), Vector2(7, 2)), _shade.darkened(0.6))
	_eye_dot(shape, head + Vector2(2, 0), 1.0)
	_eye_dot(shape, head + Vector2(5, 0), 1.0)
	_add_moss(shape, Vector2(-9, top + 2))
	if data.id == &"temple_guardian":
		var second := Vector2(-8, top + 2)
		var raised := 12.0 if move_kind == MonsterMove.Kind.SLAM else -7.0
		shape.limb(second, second - Vector2(3, raised * _wind() + 2), 5.5, 4.8, _shade)
	_heavy_arm(shape, Vector2(6, top + 3))


## 석불 수호신: 등 뒤의 광배, 나발 머리, 늘어진 가사, 내미는 손바닥
func _build_buddha(shape: ShapeBatch) -> void:
	var hover: float = sin(_clock * 1.6) * 1.5
	var head := Vector2(0, -44 + hover)
	var glow: float = 0.35 + 0.25 * _wind()
	shape.disc(head + Vector2(-2, 2), 15.0, Color(_accent, glow * 0.5), 20)
	shape.disc(head + Vector2(-2, 2), 12.0, Color(_accent, glow * 0.4), 18)
	for i in 12:
		var a: float = TAU * i / 12.0 + _clock * 0.4
		shape.disc(head + Vector2(-2, 2) + Vector2.from_angle(a) * 14.0, 1.2, Color(_accent.lightened(0.3), glow + 0.2), 5)
	shape.convex(PackedVector2Array([Vector2(-14, 0), Vector2(-11, -32 + hover), Vector2(11, -32 + hover), Vector2(15, 0)]), _shade)
	shape.convex(PackedVector2Array([Vector2(-10, 0), Vector2(-8, -32 + hover), Vector2(9, -32 + hover), Vector2(12, 0)]), _main)
	shape.convex(PackedVector2Array([Vector2(0, 0), Vector2(1, -32 + hover), Vector2(9, -32 + hover), Vector2(12, 0)]), _lit)
	shape.limb(Vector2(-9, -28 + hover), Vector2(9, -6), 3.0, 4.0, _accent.darkened(0.3))
	shape.rect(Rect2(Vector2(-14, -3), Vector2(29, 3)), _shade.darkened(0.3))
	_ellipse(shape, head, Vector2(7, 8), _main, 14)
	_ellipse(shape, head + Vector2(2, 1), Vector2(5, 6), _lit, 12)
	for i in 7:
		shape.disc(head + Vector2(-5 + i * 1.8, -7 + absf(i - 3) * 0.6), 1.5, _shade, 5)
	shape.disc(head + Vector2(0, -10), 2.4, _shade, 6)
	shape.rect(Rect2(head + Vector2(1, -1), Vector2(5, 1)), _shade.darkened(0.5))
	_eye_dot(shape, head + Vector2(4, -1), 0.9)
	shape.limb(head + Vector2(-6, -2), head + Vector2(-7, 5), 1.4, 1.6, _shade)
	var push: float = -4.0 * _wind() + 10.0 * _swing()
	var shoulder := Vector2(4, -26 + hover)
	var palm: Vector2 = shoulder + Vector2(12 + push, -4.0 - _wind() * 6.0)
	shape.limb(shoulder, palm, 5.0, 4.0, _main)
	shape.convex(PackedVector2Array([palm + Vector2(-2, -6), palm + Vector2(3, -7), palm + Vector2(4, 4), palm + Vector2(-2, 4)]), _lit)
	if _wind() > 0.0 or _striking():
		shape.disc(palm + Vector2(4, -1), 4.0 + 6.0 * maxf(_wind(), _swing()), Color(_accent, 0.45), 12)
	shape.limb(Vector2(-6, -24 + hover), Vector2(-2, -14 + hover), 4.0, 3.5, _shade)
	_tip = palm + Vector2(4, -1)


## 한백(종귀): 몸통에 박힌 청동 종, 그 위의 창백한 얼굴, 두 손에 든 종메.
## 예고하면 종메를 뒤로 크게 당기고, 치면 종을 울려 몸 둘레에 소리 고리가 번진다.
func _build_bell(shape: ShapeBatch) -> void:
	var sway: float = sin(_clock * 1.4) * 1.0
	var hem: float = 0.0
	shape.convex(PackedVector2Array([Vector2(-9, hem), Vector2(-7, -12), Vector2(7, -12), Vector2(10, hem)]), _shade)
	var bell_top := Vector2(sway * 0.5, -34)
	shape.convex(PackedVector2Array([Vector2(-12, -10), Vector2(-8, -30), bell_top + Vector2(-4, -2), bell_top + Vector2(4, -2), Vector2(8, -30), Vector2(12, -10)]), _main)
	shape.convex(PackedVector2Array([Vector2(1, -10), Vector2(1, -32), bell_top + Vector2(4, -2), Vector2(8, -30), Vector2(12, -10)]), _lit)
	shape.rect(Rect2(Vector2(-13, -12), Vector2(26, 3)), _accent.darkened(0.2))
	for row in 3:
		for col in 3:
			shape.disc(Vector2(-6 + col * 6, -26 + row * 4), 0.9, _accent, 5)
	shape.rect(Rect2(Vector2(-2, -36), Vector2(4, 3)), _shade)
	var head := Vector2(1 + sway, -42)
	_ellipse(shape, head, Vector2(5.0, 5.5), Color(0.86, 0.88, 0.84), 12)
	shape.rect(Rect2(head + Vector2(0.5, -1.5), Vector2(1.6, 2.4)), _shade.darkened(0.6))
	shape.rect(Rect2(head + Vector2(3.0, -1.5), Vector2(1.6, 2.4)), _shade.darkened(0.6))
	for i in 4:
		shape.limb(head + Vector2(-3 + i, -4), head + Vector2(-7 - i * 1.5, -2 + sin(_clock * 2.0 + i) * 2.0), 1.2, 0.5, _shade.darkened(0.3))
	var pull: float = minf(_wind() * 2.0, 1.0)
	var angle: float = lerpf(-0.6, -2.6, pull)
	if _striking():
		angle = lerpf(0.2, -0.6, 1.0 - _swing())
	var hand: Vector2 = Vector2(6, -24) + Vector2.from_angle(angle + 1.0) * 8.0
	shape.limb(Vector2(6, -26), hand, 3.0, 2.6, _main)
	var along := Vector2.from_angle(angle)
	shape.limb(hand - along * 4.0, hand + along * 16.0, 3.2, 3.2, Color(0.36, 0.26, 0.18))
	_tip = hand + along * 16.0
	if _striking():
		var ring: float = 14.0 + 20.0 * (1.0 - _swing())
		_ellipse(shape, Vector2(0, -22), Vector2(ring, ring * 0.8), Color(_accent, 0.25 * _swing()), 18)


func _add_moss(shape: ShapeBatch, at: Vector2) -> void:
	for i in 4:
		shape.rect(Rect2(at + Vector2(i * 2.5, (i % 2) * 1.5), Vector2(3, 2 + (i % 3))), _accent.darkened(0.15 * i))


## 석상의 굵은 팔과 몽둥이. 예고하면 머리 위로 치켜들고, 내려치면 앞으로 떨어진다.
func _heavy_arm(shape: ShapeBatch, shoulder: Vector2) -> void:
	var tip_angle := -2.9
	if move_kind == MonsterMove.Kind.CHARGE:
		tip_angle = 0.35
	elif move_kind == MonsterMove.Kind.SHOOT:
		tip_angle = -0.3
	var angle: float = lerpf(-1.3, tip_angle, minf(_wind() * 2.0, 1.0))
	if _striking():
		angle = lerpf(0.7, -1.3, 1.0 - _swing())
	var hand: Vector2 = shoulder + Vector2.from_angle(angle + 0.9) * 11.0
	shape.limb(shoulder, hand, 6.0, 5.0, _main)
	var along: Vector2 = Vector2.from_angle(angle)
	var head: Vector2 = hand + along * 20.0
	shape.limb(hand - along * 3.0, hand + along * 14.0, 3.0, 3.0, _shade.darkened(0.2))
	shape.convex(PackedVector2Array([head + along.orthogonal() * 5.0 - along * 7.0, head + along.orthogonal() * 5.0 + along * 2.0, head - along.orthogonal() * 5.0 + along * 2.0, head - along.orthogonal() * 5.0 - along * 7.0]), _lit.darkened(0.1))
	shape.disc(hand, 3.2, _lit, 8)
	_tip = head


# --- 물뱀 ---

func _build_serpent(shape: ShapeBatch) -> void:
	var sway: float = sin(_clock * 2.6) * 2.0
	var head_at := Vector2(5 + sway, -30)
	if phase == PHASE_WINDUP:
		var goal := Vector2(-5, -27)
		match move_kind:
			MonsterMove.Kind.THRUST: goal = Vector2(-8, -20) if data.id == &"leech" else Vector2(-4, -21)
			MonsterMove.Kind.SHOOT, MonsterMove.Kind.BEAM: goal = Vector2(7, -23)
			MonsterMove.Kind.ERUPT: goal = Vector2(5, -17)
			MonsterMove.Kind.RAIN: goal = Vector2(2, -34)
		head_at = head_at.lerp(goal, _wind())
	if _striking():
		head_at = Vector2(16, -21).lerp(head_at, 1.0 - _swing())
	var line := PackedVector2Array([Vector2(-17, -1), Vector2(-9, -2), Vector2(-2, -6), Vector2(1 + sway * 0.5, -14), head_at.lerp(Vector2(1, -14), 0.5) + Vector2(-2, 0), head_at])
	var widths := PackedFloat32Array([2.5, 5.0, 7.0, 7.5, 6.5, 6.0])
	if data.art == &"imugi":
		# 이무기: 등지느러미가 몸을 따라 돋는다
		for i in range(1, line.size() - 1):
			var at: Vector2 = line[i]
			shape.convex(PackedVector2Array([at + Vector2(-3, -2), at + Vector2(-4, -8 - sin(_clock * 4.0 + i) * 1.5), at + Vector2(1, -3)]), _accent.darkened(0.15))
	var colors := PackedColorArray([_shade, _main, _main, _main, _main, _main])
	shape.strip(line, widths, colors)
	var belly := PackedVector2Array()
	for point in line:
		belly.append(point + Vector2(1.5, 0.5))
	shape.strip(belly, PackedFloat32Array([1.0, 2.0, 2.6, 2.8, 2.4, 2.0]), PackedColorArray([_lit, _lit, _lit, _lit, _lit, _lit]))
	for i in range(1, line.size() - 1):
		shape.disc(line[i] + Vector2(-1.5, -1.5), 1.2, _accent.darkened(0.2), 5)
	var bite: float = _swing() * 3.0
	shape.convex(PackedVector2Array([head_at + Vector2(-4, -4), head_at + Vector2(5, -3), head_at + Vector2(10, 0), head_at + Vector2(4, 2), head_at + Vector2(-3, 3)]), _main)
	shape.convex(PackedVector2Array([head_at + Vector2(-2, 2), head_at + Vector2(9, 1.0 + bite), head_at + Vector2(3, 4.0 + bite)]), _shade)
	if _wind() > 0.0 or _striking():
		shape.convex(PackedVector2Array([head_at + Vector2(6, 0), head_at + Vector2(7, 3), head_at + Vector2(8, 0)]), Color(0.95, 0.95, 0.9))
	_eye_dot(shape, head_at + Vector2(2, -2), 1.0)
	if data.art == &"imugi":
		shape.limb(head_at + Vector2(-2, -3), head_at + Vector2(-8, -9), 1.6, 0.6, _lit)
		shape.limb(head_at + Vector2(0, -3), head_at + Vector2(-4, -10), 1.6, 0.6, _lit)
		shape.limb(head_at + Vector2(8, 1), head_at + Vector2(13, 6 + sin(_clock * 3.0) * 2.0), 0.8, 0.4, _accent)
	_tip = head_at + Vector2(10, 0)
	if move_kind in [MonsterMove.Kind.SHOOT, MonsterMove.Kind.BEAM] and _wind() > 0.0:
		shape.disc(_tip, 4.6 * _wind(), _shade)
		shape.disc(_tip, 3.0 * _wind(), _eye)


# --- 바위게 ---

func _build_crab(shape: ShapeBatch) -> void:
	var scuttle: float = _stride * 1.6
	var shell := Vector2(0, -11 + absf(sin(scuttle)) * (1.0 if _walking() else 0.0))
	for i in 3:
		_crab_leg(shape, shell + Vector2(-6 + i * 5.0, 3), -1.0, scuttle + i * 2.0, _shade.darkened(0.3))
	if data.id == &"deep_crab":
		_claw(shape, shell + Vector2(6, -7), true)
	_round_body(shape, shell, Vector2(14, 8 - _wind() * (2.0 if move_kind == MonsterMove.Kind.CHARGE else 0.0)))
	for i in 4:
		shape.convex(PackedVector2Array([shell + Vector2(-9 + i * 5.0, -6), shell + Vector2(-8 + i * 5.0, -10), shell + Vector2(-6 + i * 5.0, -6)]), _shade)
	for i in 3:
		_crab_leg(shape, shell + Vector2(-5 + i * 5.0, 4), 1.0, scuttle + i * 2.0 + PI, _main)
	for side: float in [0.0, 3.0]:
		var stalk: Vector2 = shell + Vector2(6 + side, -7)
		shape.limb(stalk, stalk + Vector2(0, -4), 1.2, 1.2, _shade)
		_eye_dot(shape, stalk + Vector2(0, -5), 1.1)
	_claw(shape, shell + Vector2(11, -2))


func _crab_leg(shape: ShapeBatch, hip: Vector2, side: float, step: float, color: Color) -> void:
	var lift: float = maxf(sin(step), 0.0) * (2.0 if _walking() else 0.0)
	var knee: Vector2 = hip + Vector2(side * 3.0 + cos(step) * 1.5, -4.0)
	var foot := Vector2(hip.x + side * 5.0 + cos(step) * 2.0, -lift)
	shape.limb(hip, knee, 2.2, 1.8, color)
	shape.limb(knee, foot, 1.8, 1.0, color)


func _claw(shape: ShapeBatch, root: Vector2, far: bool = false) -> void:
	var drive: float = 1.0 if data.id != &"deep_crab" or (attack_index % 2 == 1) == far else 0.4
	var reach: float = (-3.0 * _wind() + 7.0 * _swing()) * drive
	var height: float = 8.0 if move_kind == MonsterMove.Kind.CHARGE else -6.0
	var wrist: Vector2 = root + Vector2(6 + reach, -4 + height * _wind() * drive)
	shape.limb(root, wrist, 3.4, 3.0, _main)
	var open: float = lerpf(0.25, 0.9, _wind()) * (1.0 - _swing())
	var upper: Vector2 = Vector2.from_angle(-open)
	var lower: Vector2 = Vector2.from_angle(open * 0.6)
	shape.convex(PackedVector2Array([wrist + Vector2(-1, -4), wrist + upper * 10.0 + Vector2(0, -1), wrist + Vector2(2, 1)]), _lit)
	shape.convex(PackedVector2Array([wrist + Vector2(-1, 3), wrist + lower * 8.0, wrist + Vector2(2, -1)]), _main)
	_tip = wrist + Vector2(9, -1)


# --- 사람 ---

func _build_person(shape: ShapeBatch) -> void:
	var art: StringName = data.art
	var lean: float = -_wind() * 1.5 + (2.0 if _striking() else 0.0)
	# 첫 충격에 어깨가 먼저 밀리고 머리가 뒤따른다. 공격 예고 중에는 기존 자세를 지킨다.
	var recoil: float = clampf(_tilt_velocity * 0.35, -2.0, 2.0) * signf(scale.x) if _warning <= 0.0 else 0.0
	lean += recoil
	if move_kind == MonsterMove.Kind.THRUST:
		lean += _swing() * 2.4
	elif move_kind == MonsterMove.Kind.LOB:
		lean -= _swing() * 3.0
	var drop: float = KNEEL_DROP if kneeling else 0.0
	var hip := Vector2(lean * 0.4, -14 + drop)
	_person_legs(shape, hip)
	var heavy: bool = art in [&"spear", &"crossbow", &"cannon", &"mace", &"glaive"]
	if art == &"rift_lord":
		_cape(shape, lean)
	var sway: float = sin(_clock * 1.8) * 0.6
	if move_kind in [MonsterMove.Kind.SLASH, MonsterMove.Kind.BLINK, MonsterMove.Kind.THRUST]:
		sway -= _wind() * 3.5 + _swing() * 2.5
		var scarf := Vector2(lean - 3, -27.5 + drop)
		var end := scarf + Vector2(-9 + sway, 6.5 + sin(_clock * 4.1) * 1.7 - _wind() * 4.5)
		shape.limb(scarf, end, 2.5, 1.5, _accent)
		shape.limb(end, end + Vector2(-4, -2.0 + _swing() * 6.0), 1.5, 0.2, _accent.darkened(0.25))
	var top: float = -29.0 + drop
	shape.convex(PackedVector2Array([Vector2(-5.5 + lean, top), Vector2(5.0 + lean, top), Vector2(6.2 + lean * 0.5, -18 + drop), Vector2(8.0 + sway, -6 + drop * 0.5), Vector2(-10.0 + sway, -6 + drop * 0.5), Vector2(-5.6 + lean * 0.5, -18 + drop)]), _main)
	shape.convex(PackedVector2Array([Vector2(1.0 + lean, top), Vector2(5.0 + lean, top), Vector2(6.2 + lean * 0.5, -18 + drop), Vector2(8.0 + sway, -6 + drop * 0.5), Vector2(1.0, -6 + drop * 0.5)]), _lit)
	shape.limb(Vector2(-6.0 + lean * 0.5, -18 + drop), Vector2(6.4 + lean * 0.5, -18 + drop), 2.4, 2.4, _accent)
	if heavy:
		shape.convex(PackedVector2Array([Vector2(-5 + lean, top + 1), Vector2(6 + lean, top + 1), Vector2(6 + lean * 0.5, -20), Vector2(-5 + lean * 0.5, -20)]), _shade.lightened(0.15))
		for row in 3:
			shape.rect(Rect2(Vector2(-4 + lean, top + 3 + row * 3), Vector2(9, 1)), _shade)
		shape.convex(PackedVector2Array([Vector2(-8 + lean, top + 4), Vector2(-7 + lean, top - 1), Vector2(-1 + lean, top - 1), Vector2(-2 + lean, top + 4)]), _shade)
	var head := Vector2(1.0 + lean - recoil * 0.8, -33 + drop)
	shape.disc(head, 4.4, Color(0.62, 0.50, 0.44) if art != &"twin" else _shade.darkened(0.4))
	_person_head(shape, head, art)
	var shoulder := Vector2(-1.0 + lean, -26.0 + drop)
	if move_kind == MonsterMove.Kind.RAIN:
		shoulder.y -= _wind() * 6.0
	elif move_kind == MonsterMove.Kind.ERUPT:
		shoulder.y += _wind() * 6.0
	_person_weapon(shape, shoulder, art)
	if data.id == &"shield_guard":
		var shift: float = 4.0 * _wind() if move_kind == MonsterMove.Kind.CHARGE else -6.0 * _wind()
		var center := shoulder + Vector2(9 + shift, 6)
		_ellipse(shape, center, Vector2(5, 11), _shade.darkened(0.25), 8)
		_ellipse(shape, center, Vector2(4, 10), _lit, 8)
		shape.limb(center - Vector2(0, 7), center + Vector2(0, 7), 1.2, 1.2, _shade)
		shape.disc(center, 2, _accent, 6)
	if data.id == &"lantern_monk":
		var lamp := shoulder + Vector2(-7, 7 + 1.5 * _breath())
		shape.limb(shoulder, lamp, 3.0, 2.0, _lit)
		_ellipse(shape, lamp, Vector2(4.5, 5.5), _shade.darkened(0.4), 8)
		_ellipse(shape, lamp, Vector2(3.5, 4.5), _accent, 8)
		var wick := Vector2(_wind() * (2 if move_kind == MonsterMove.Kind.SHOOT else -1), -3.0)
		shape.limb(lamp + Vector2(0, 2), lamp + wick, 1.6, 0.5, _eye)


func _person_legs(shape: ShapeBatch, hip: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var swing: float = sin(_stride + (0.0 if side > 0.0 else PI)) * (5.0 if _walking() else 0.0)
		var spread: float = 4.0 if _wind() > 0.0 or _striking() else 2.5
		if move_kind == MonsterMove.Kind.POUNCE:
			spread += _wind() * 3.0
		var foot := Vector2(side * spread + swing, 0)
		if not grounded:
			foot = hip + Vector2(side * 3.0, 11.0)
		var knee: Vector2 = hip.lerp(foot, 0.5) + Vector2(2.0, -1.0)
		var color: Color = _main if side > 0.0 else _shade
		shape.limb(hip + Vector2(side * 2.5, 0), knee, 5.0, 4.0, color)
		shape.limb(knee, foot, 4.0, 3.0, color)
		shape.limb(foot + Vector2(-2, -0.5), foot + Vector2(3, -0.5), 2.2, 2.0, _shade.darkened(0.4))


func _person_head(shape: ShapeBatch, head: Vector2, art: StringName) -> void:
	match art:
		&"palm":
			shape.disc(head + Vector2(0, -1), 4.6, Color(0.70, 0.60, 0.55))
			for i in 3:
				shape.disc(head + Vector2(-2 + i * 2.0, -5.5), 0.8, _accent.lightened(0.3), 4)
			_eye_dot(shape, head + Vector2(2.5, -1), 0.9)
		&"twin":
			shape.convex(PackedVector2Array([head + Vector2(-6, 3), head + Vector2(-5, -5), head + Vector2(1, -7), head + Vector2(6, -3), head + Vector2(6, 3)]), _shade.darkened(0.3))
			shape.rect(Rect2(head + Vector2(1, -2), Vector2(5, 1.6)), _eye)
		&"fan":
			shape.convex(PackedVector2Array([head + Vector2(-4.4, 0), head + Vector2(5.6, 0.6), head + Vector2(5.0, 4.4), head + Vector2(-4.4, 4.4)]), _shade)
			shape.rect(Rect2(head + Vector2(-9, -4), Vector2(19, 1.6)), Color(0.1, 0.08, 0.1))
			shape.rect(Rect2(head + Vector2(-4, -11), Vector2(9, 7)), Color(0.12, 0.10, 0.12))
			_eye_dot(shape, head + Vector2(3, -1), 0.9)
		&"master":
			var white := Color(0.86, 0.87, 0.90)
			shape.disc(head + Vector2(-1.5, -2.5), 4.0, white)
			shape.disc(head + Vector2(-1.0, -7.5), 1.8, white, 8)
			shape.rect(Rect2(head + Vector2(-5, -3.5), Vector2(10, 1.4)), _accent)
			shape.convex(PackedVector2Array([head + Vector2(1.5, 2.0), head + Vector2(5.5, 2.2), head + Vector2(3.0, 10.0)]), white)
			shape.rect(Rect2(head + Vector2(1.5, -2.6), Vector2(4, 1)), white)
			_eye_dot(shape, head + Vector2(3, -1), 0.8)
		&"rift_lord":
			shape.disc(head, 4.6, _shade.darkened(0.5))
			for i in 5:
				var a: float = -PI * 0.5 + (i - 2) * 0.45
				var shard: Vector2 = head + Vector2.from_angle(a) * (7.0 + sin(_clock * 3.0 + i) * 1.0)
				shape.convex(PackedVector2Array([shard + Vector2(-1.2, 0), shard + Vector2.from_angle(a) * 5.0, shard + Vector2(1.2, 0)]), _accent)
			shape.rect(Rect2(head + Vector2(0, -1.5), Vector2(5, 2)), _eye)
		&"glaive":
			shape.convex(PackedVector2Array([head + Vector2(-6, 1), head + Vector2(-5, -6), head + Vector2(0, -9), head + Vector2(6, -6), head + Vector2(7, 1)]), _shade.lightened(0.15))
			shape.rect(Rect2(head + Vector2(-7, 0), Vector2(15, 2)), _accent.darkened(0.2))
			for i in 3:
				shape.limb(head + Vector2(-1, -9), head + Vector2(-6 - i * 2.0, -16 + i * 2.0 + sin(_clock * 4.0 + i)), 1.6, 0.6, _accent)
			shape.rect(Rect2(head + Vector2(1, -2), Vector2(6, 2)), _shade.darkened(0.6))
			_eye_dot(shape, head + Vector2(4, -1), 1.0)
		&"spear", &"crossbow", &"cannon", &"mace":
			shape.convex(PackedVector2Array([head + Vector2(-5.5, 1), head + Vector2(-5, -5), head + Vector2(0, -8), head + Vector2(5.5, -5), head + Vector2(6, 1)]), _shade.lightened(0.1))
			shape.rect(Rect2(head + Vector2(-6, 0), Vector2(13, 1.6)), _shade.darkened(0.2))
			shape.limb(head + Vector2(0, -8), head + Vector2(-3, -12 + sin(_clock * 4.0)), 1.5, 0.8, _accent)
			_eye_dot(shape, head + Vector2(3, -1), 0.9)
		_:
			shape.convex(PackedVector2Array([head + Vector2(-3.4, 0), head + Vector2(5.6, 0.6), head + Vector2(5.0, 4.4), head + Vector2(-3.4, 4.4)]), _shade)
			shape.convex(PackedVector2Array([head + Vector2(-11, -1.4), head + Vector2(0, -8), head + Vector2(12, -1.4), head + Vector2(0, 0.6)]), _lit.darkened(0.25))
			shape.convex(PackedVector2Array([head + Vector2(0, -8), head + Vector2(12, -1.4), head + Vector2(0, 0.6)]), _shade)
			_eye_dot(shape, head + Vector2(3, -1), 0.9)


## 손에 든 것과 그 움직임. 예고하면 뒤로 당기거나 치켜들고, 공격하면 앞으로 뻗는다.
func _person_weapon(shape: ShapeBatch, shoulder: Vector2, art: StringName) -> void:
	match art:
		&"spear": _spear(shape, shoulder)
		&"crossbow": _crossbow(shape, shoulder)
		&"cannon": _cannon(shape, shoulder)
		&"palm": _palm(shape, shoulder)
		&"fan": _fan(shape, shoulder)
		&"twin": _blades(shape, shoulder, 2)
		&"mace": _blade(shape, shoulder, 3.0, 20.0, true)
		&"glaive": _glaive(shape, shoulder)
		&"rift_lord": _blades(shape, shoulder, 2)
		_: _blade(shape, shoulder, 2.6, 24.0, false)


## 언월도: 긴 자루 끝에 휜 날. 예고하면 머리 위로 크게 돌려 든다.
func _glaive(shape: ShapeBatch, shoulder: Vector2) -> void:
	var hand: Vector2 = shoulder + Vector2(6, 3)
	var along: Vector2 = Vector2.from_angle(_blade_angle())
	shape.limb(hand - along * 14.0, hand + along * 22.0, 2.2, 2.2, Color(0.30, 0.20, 0.14))
	var root: Vector2 = hand + along * 22.0
	var side: Vector2 = along.orthogonal()
	shape.convex(PackedVector2Array([root - side * 2.0, root + along * 14.0 + side * 3.0, root + along * 10.0 + side * 6.0, root + side * 3.0]), STEEL)
	shape.limb(root - along * 1.0, root + along * 1.0, 4.0, 4.0, _accent)
	shape.limb(shoulder, hand, 5.0, 4.6, _lit)
	shape.disc(hand, 2.0, Color(0.62, 0.50, 0.44), 6)
	_tip = root + along * 14.0


## 균열의 주인의 망토: 바람 없이 일렁이며 끝이 갈라진다
func _cape(shape: ShapeBatch, lean: float) -> void:
	var top := Vector2(-3 + lean, -29)
	var points := PackedVector2Array([top + Vector2(6, 0), top])
	for i in 5:
		var k: float = float(i) / 4.0
		points.append(Vector2(-6 - k * 10.0 + sin(_clock * 3.0 + k * 4.0) * 3.0, -2.0 - k * 2.0 + (i % 2) * 4.0))
	shape.convex(PackedVector2Array([points[0], points[1], points[2], points[6]]), _shade.darkened(0.3))
	for i in range(2, 6):
		shape.convex(PackedVector2Array([top, points[i], points[i + 1]]), _shade.darkened(0.2 + 0.05 * i))


func _blade_angle() -> float:
	# 무릎을 꿇으면 검 끝으로 땅을 짚는다
	if kneeling:
		return PI * 0.5 - 0.1
	if _wind() > 0.0:
		match move_kind:
			MonsterMove.Kind.THRUST: return lerpf(SWORD_IDLE, -0.08, minf(_wind() * 2.0, 1.0))
			MonsterMove.Kind.SLAM: return lerpf(SWORD_IDLE, -1.60, _wind())
			MonsterMove.Kind.ERUPT: return lerpf(SWORD_IDLE, 1.4, _wind())
			MonsterMove.Kind.CHARGE: return lerpf(SWORD_IDLE, -0.62, _wind())
	if move_kind == MonsterMove.Kind.THRUST and _strike_left > 0.0:
		return lerpf(SWORD_IDLE, -0.04, smoothstep(0.05, 0.6, _swing()))
	if _striking() and _wind() == 0.0:
		return lerpf(SWORD_SWUNG, SWORD_IDLE, pow(1.0 - _swing(), 2.0)) if _strike_left > 0.0 else SWORD_SWUNG
	if _wind() > 0.0:
		return lerpf(SWORD_IDLE, SWORD_RAISED, minf(_wind() * 3.0, 1.0))
	return SWORD_IDLE + 0.05 * sin(_clock * 2.2)


func _blade(shape: ShapeBatch, shoulder: Vector2, girth: float, length: float, is_mace: bool) -> void:
	var hand: Vector2 = shoulder + Vector2(6, 3)
	# 우는 칼은 날이 잘게 떨린다
	var shiver: float = sin(_clock * 46.0) * 0.07 if trembling else 0.0
	var along: Vector2 = Vector2.from_angle(_blade_angle() + shiver)
	shape.limb(hand - along * 4.0, hand + along * 3.0, 2.2, 2.2, Color(0.34, 0.24, 0.18))
	if is_mace:
		shape.limb(hand + along * 3.0, hand + along * length, 2.0, 2.0, Color(0.34, 0.24, 0.18))
		var head: Vector2 = hand + along * length
		for i in 6:
			var a: float = TAU * i / 6.0
			shape.convex(PackedVector2Array([head + Vector2.from_angle(a - 0.5) * 4.0, head + Vector2.from_angle(a) * 8.0, head + Vector2.from_angle(a + 0.5) * 4.0]), STEEL.darkened(0.35))
		shape.disc(head, 5.0, STEEL.darkened(0.2), 10)
		_tip = head
	else:
		shape.limb(hand + along * 3.0, hand + along * length, girth, 1.2, STEEL.lerp(TREMBLE_BLUE, 0.6) if trembling else STEEL)
		_tip = hand + along * length
		if trembling:
			shape.disc(_tip, 3.0 + sin(_clock * 23.0), Color(TREMBLE_BLUE, 0.5), 8)
			shape.limb(hand + along * 6.0, _tip, girth + 2.0, 1.5, Color(TREMBLE_BLUE, 0.22))
	shape.limb(shoulder, hand, 4.6, 4.4, _lit)
	shape.disc(hand, 1.8, Color(0.62, 0.50, 0.44), 6)


func _blades(shape: ShapeBatch, shoulder: Vector2, count: int) -> void:
	for i in count:
		var hand: Vector2 = shoulder + Vector2(5 - i * 7, 3 + i)
		var split: float = 0.9
		if move_kind == MonsterMove.Kind.THRUST:
			split = lerpf(split, 0.08, maxf(_wind(), _swing()))
		elif move_kind == MonsterMove.Kind.RING:
			split += _wind() * 1.7
		var angle: float = _blade_angle() + (0.0 if i == 0 else split)
		var along: Vector2 = Vector2.from_angle(angle)
		var blade: Color = STEEL.lerp(_eye, 0.3)
		if move_kind == MonsterMove.Kind.SLASH and i == attack_index % 2:
			blade = blade.lerp(WARN, _wind())
		shape.limb(hand + along * 2.0, hand + along * 15.0, 2.0, 0.8, blade)
		shape.limb(shoulder, hand, 4.0, 3.6, _lit if i == 0 else _shade)
		if i == 0:
			_tip = hand + along * 15.0


func _spear(shape: ShapeBatch, shoulder: Vector2) -> void:
	var pull: float = -6.0 * _wind() + 10.0 * _swing()
	var hand: Vector2 = shoulder + Vector2(4 + pull, 4)
	var tilt: float = 0.85 * _wind() if move_kind == MonsterMove.Kind.ERUPT else 0.0
	var along: Vector2 = Vector2.from_angle(-0.08 + tilt)
	shape.limb(hand - along * 18.0, hand + along * 22.0, 2.0, 2.0, Color(0.40, 0.28, 0.20))
	var tip: Vector2 = hand + along * 22.0
	shape.convex(PackedVector2Array([tip + Vector2(0, -2.5), tip + Vector2(9, 0), tip + Vector2(0, 2.5)]), STEEL)
	shape.rect(Rect2(tip + Vector2(-2, -2), Vector2(2, 4)), _accent)
	shape.limb(shoulder, hand, 4.6, 4.4, _lit)
	shape.disc(hand, 1.8, Color(0.62, 0.50, 0.44), 6)
	_tip = tip + Vector2(9, 0)


func _crossbow(shape: ShapeBatch, shoulder: Vector2) -> void:
	var hand: Vector2 = shoulder + Vector2(8, 2 - _swing() * 2.0)
	shape.limb(hand + Vector2(-10, 0), hand + Vector2(6, 0), 2.6, 2.6, Color(0.40, 0.28, 0.20))
	var bend: float = 2.0 + _wind() * 2.0
	shape.limb(hand + Vector2(4, -8), hand + Vector2(6 - bend * 0.3, 0), 1.6, 1.6, Color(0.30, 0.22, 0.16))
	shape.limb(hand + Vector2(6 - bend * 0.3, 0), hand + Vector2(4, 8), 1.6, 1.6, Color(0.30, 0.22, 0.16))
	var nock: Vector2 = hand + Vector2(-2 - _wind() * 4.0, 0)
	shape.limb(hand + Vector2(4, -8), nock, 0.6, 0.6, STEEL)
	shape.limb(hand + Vector2(4, 8), nock, 0.6, 0.6, STEEL)
	if _wind() > 0.0:
		shape.limb(nock, hand + Vector2(10, 0), 1.0, 1.0, STEEL)
	shape.limb(shoulder, hand + Vector2(-4, 0), 4.4, 4.0, _lit)
	_tip = hand + Vector2(10, 0)


func _cannon(shape: ShapeBatch, shoulder: Vector2) -> void:
	var recoil: float = _swing() * 6.0
	var along: Vector2 = Vector2.from_angle(-0.7)
	var base: Vector2 = shoulder + Vector2(-2, -1) - along * recoil
	shape.limb(base - along * 6.0, base + along * 16.0, 5.0, 4.0, Color(0.22, 0.20, 0.22))
	shape.limb(base + along * 14.0, base + along * 17.0, 5.6, 5.6, Color(0.40, 0.36, 0.36))
	shape.limb(base - along * 2.0, base + along * 2.0, 6.0, 6.0, _accent.darkened(0.2))
	shape.limb(shoulder + Vector2(2, 2), base + along * 4.0, 4.0, 3.6, _lit)
	_tip = base + along * 17.0


func _palm(shape: ShapeBatch, shoulder: Vector2) -> void:
	var push: float = -5.0 * _wind() + 9.0 * _swing()
	var hand: Vector2 = shoulder + Vector2(9 + push, 2)
	shape.limb(shoulder, hand, 4.4, 3.8, _lit)
	shape.disc(hand, 2.6, Color(0.70, 0.60, 0.55), 8)
	if _wind() > 0.0 or _striking():
		shape.disc(hand + Vector2(2, 0), 3.0 + _wind() * 3.0 + _swing() * 4.0, Color(_accent, 0.55), 10)
	shape.limb(shoulder + Vector2(-3, 1), shoulder + Vector2(1, 8), 4.0, 3.4, _shade)
	_tip = hand + Vector2(3, 0)


func _fan(shape: ShapeBatch, shoulder: Vector2) -> void:
	var raise: float = _wind() * 1.2 - _swing() * 1.6
	var hand: Vector2 = shoulder + Vector2(7, 1 - raise * 4.0)
	shape.limb(shoulder, hand, 4.4, 3.8, _lit)
	var spread := PackedVector2Array([hand])
	for i in 6:
		spread.append(hand + Vector2.from_angle(-1.9 + i * 0.32 - raise * 0.4) * 13.0)
	shape.convex(spread, Color(0.88, 0.84, 0.72))
	for i in 5:
		shape.limb(hand, hand + Vector2.from_angle(-1.75 + i * 0.32 - raise * 0.4) * 12.0, 0.6, 0.6, _accent.darkened(0.2))
	_tip = hand + Vector2.from_angle(-1.1 - raise * 0.4) * 13.0
