extends Node2D
## 전투 결과만 읽는 접점 레이어. 월드에 남기는 획은 타깃 수만큼, 소리와 카메라는 한 번.
## 캐릭터의 자식이므로 사망/방 이동 때 같이 걷힌다. 지연 큐에 적이나 플레이어를 저장하지 않는다.

const LIMIT := 44
const INK := Color("130f23")
const STEEL := Color("ffc565")
const PAPER := Color("fff8dc")
const WATER := Color("50eee0")
const BLOOD := Color("ff344e")
const MATERIAL := {
	&"cloth": Color("e9c690"), &"metal": STEEL, &"stone": Color("ffd7a8"),
	&"spirit": Color("c4acff"), &"paper": PAPER, &"water": WATER,
	&"flesh": Color("ff9479"), &"wood": Color("dea363")
}
enum Style { CHALK, INK_CUT, SURF, DEFLECT, COUNTER, BREAK, GALE, STEP, LEAP, RIPPLE }

class Stroke:
	var point: Vector2
	var axis: Vector2
	var style: Style
	var age := 0.0
	var life: float
	var power: float
	var tint: Color
	var grain: Color
	var detail := true
	var burst := false
	var order := 0

var _marks: Array[Stroke] = []
var _rank := -1
var _surface: StringName
var _resisted := false
var _queued := false
var _kick := Vector2.ZERO
var _hit := ScreenFx.Hit.NORMAL
var _focus := Vector2.ZERO
var _echo := 0.0
var _id := 0
var latest := ""
var contacts := 0
var groups := 0
var reduced := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 9
	material = FxKit.unshaded()
	set_process(false)


func clear() -> void:
	_marks.clear()
	_rank = -1
	_echo = 0.0
	latest = ""
	contacts = 0
	groups = 0
	reduced = 0
	set_process(false)
	queue_redraw()


func count() -> int:
	return _marks.size()


func _new(point: Vector2, axis: Vector2, style: Style, tint: Color, power: float, life: float) -> Stroke:
	if _marks.size() >= LIMIT:
		_marks.pop_front()
		reduced += 1
	var mark := Stroke.new()
	mark.style = style
	mark.point = point
	mark.axis = Vector2.RIGHT if axis.is_zero_approx() else axis.normalized()
	mark.tint = tint
	mark.grain = tint
	mark.life = life
	mark.power = power
	mark.order = _id
	_id = (_id + 1) % 997
	_marks.append(mark)
	queue_redraw()
	set_process(true)
	return mark


func strike(target: Enemy, before: float, point: Vector2, direction: Vector2, action: StringName, primary: bool, burst: bool, final: bool = false) -> void:
	if not is_inside_tree() or not point.is_finite():
		return
	var surface := target.impact_material()
	var obj := target is BossChain
	var blocked := target.hp >= before and not target.is_dead and not obj
	var counter := action == &"guard"
	var hit := ScreenFx.Hit.NORMAL
	if not blocked:
		if target.is_dead:
			hit = ScreenFx.Hit.BOSS_KILL if target is Boss else ScreenFx.Hit.KILL
		elif counter:
			hit = ScreenFx.Hit.COUNTER
		elif burst:
			hit = ScreenFx.Hit.BURST
		elif final:
			hit = ScreenFx.Hit.FINISHER
	var style := Style.INK_CUT
	var tint := BLOOD
	if blocked:
		style = Style.DEFLECT
		tint = STEEL
	elif counter:
		style = Style.COUNTER
		tint = STEEL
	elif GameState.concept == GameState.CONCEPT_CHEONGRYONG:
		style = Style.SURF
		tint = WATER
	elif GameState.concept == GameState.CONCEPT_PLAIN:
		style = Style.CHALK
		tint = Color("dfdef7")
	var heavy := not blocked and hit != ScreenFx.Hit.NORMAL
	var small := action == &"skill_shift" and not burst
	var size := 1.34 if heavy else (0.67 if small else 1.0)
	if not primary:
		size *= 0.68
	var life := 0.245 if heavy else (0.115 if small else 0.175)
	var mark := _new(point, direction, style, tint, size, life)
	mark.grain = MATERIAL.get(surface, STEEL)
	mark.burst = burst and not blocked
	# 많은 대상이 겹쳐도 중심과 적중 획은 항상 그린다.
	mark.detail = primary and _marks.size() <= 16
	if not mark.detail:
		reduced += 1
	contacts += 1
	var rank := 0 if blocked else 2 + int(hit) * 2
	if primary:
		rank += 1
	if rank <= _rank:
		return
	_rank = rank
	_surface = surface
	if target is Monster and target.data != null and target.data.id in [&"river_turtle", &"deep_crab", &"rock_crab"]:
		_surface = &"shell"
	_resisted = blocked
	_focus = point
	_hit = hit
	var pixels := 5.0 if action == &"attack" else (2.45 if small else 4.6)
	if blocked:
		pixels = -2.2
	elif heavy:
		pixels = 8.8 if final or hit >= ScreenFx.Hit.KILL else 6.6
	_kick = mark.axis * pixels
	if counter:
		# 공통 막기 쪽이 받는 방향을 정한다. 무효가 된 원거리 반격도 마찬가지다.
		_kick = Vector2.ZERO
	latest = "%s · %s · %s" % [action, _surface, "방어" if blocked else ("장치" if obj else ScreenFx.Hit.keys()[hit])]
	if not _queued:
		_queued = true
		_flush.call_deferred()


func _flush() -> void:
	_queued = false
	if _rank < 0 or not is_inside_tree():
		return
	_rank = -1
	if get_tree().paused:
		return
	groups += 1
	Sfx.contact(_surface, _resisted)
	if _kick.is_zero_approx():
		return
	ScreenFx.kick(self, _kick, _kick.length(), _hit)
	if _resisted:
		return
	var heavy := _hit != ScreenFx.Hit.NORMAL
	if heavy or _kick.length() > 3.0:
		ScreenFx.accent(self, _focus, _kick, 1.0 if heavy else 0.56)
	ScreenFx.punch(self, (0.019 if heavy else 0.008) * minf(1.0, _kick.length() / 4.0))
	# 뒤따르는 얕은 물결은 기존 광역 굴절을 밀어내지 않는다.
	var fx := ScreenFx.of(self)
	if _echo <= 0.0 and fx._shocks.size() < ScreenFx.MAX_SHOCKS - 1 and _hit == ScreenFx.Hit.NORMAL:
		ScreenFx.shock(self, _focus, 34.0, 1.2, 0.115, 8.0)
		_echo = 0.09


func defense(point: Vector2, incoming: Vector2, broken: bool) -> void:
	_new(point, incoming, Style.BREAK if broken else Style.COUNTER, Color("ff624e") if broken else STEEL, 1.24, 0.235)
	ScreenFx.accent(self, point, -incoming, 0.95)


func movement(point: Vector2, axis: Vector2, style: Style, strength: float = 1.0) -> void:
	var tint := Color("ebe6d4") if GameState.concept == GameState.CONCEPT_PLAIN else ConceptLook.current().accent
	if style == Style.RIPPLE:
		tint = WATER
	_new(point, axis, style, tint, strength, 0.22 if style != Style.GALE else 0.145)


func _process(delta: float) -> void:
	_echo = maxf(0.0, _echo - delta)
	for i in range(_marks.size() - 1, -1, -1):
		var m := _marks[i]
		m.age += delta
		if m.age >= m.life:
			_marks.remove_at(i)
	queue_redraw()
	if _marks.is_empty() and _echo == 0.0:
		set_process(false)


## 끝은 한 픽셀까지 가늘어지고 뿌리는 먹색으로 남는 붓획.
func _point(a: Vector2, b: Vector2, width: float, tone: Color) -> void:
	var delta := b - a
	if delta.length_squared() < 0.35 or width < 0.15:
		return
	var knee := a + delta * 0.29
	var offset := delta.orthogonal().normalized() * width
	draw_primitive(PackedVector2Array([a, knee + offset, b, knee - offset * 0.65]),
		PackedColorArray([tone, tone, Color(tone, tone.a * 0.45), tone]), PackedVector2Array())


func _draw() -> void:
	for m in _marks:
		var k := m.age / m.life
		var fade := 1.0 - smoothstep(0.14, 1.0, k)
		var rise := 1.0 - (1.0 - k) ** 3
		if m.style >= Style.GALE:
			_footprint(m, fade, rise)
		else:
			_impact(m, k, fade, rise)


func _impact(m: Stroke, k: float, fade: float, rise: float) -> void:
	var p := m.point
	var d := m.axis
	var n := d.orthogonal()
	var s := m.power
	var bright := clampf(GameState.flash_scale, 0.0, 1.0)
	var pigment := Color(m.tint, fade)
	var core := Color(m.tint.lerp(PAPER, 0.52 + 0.48 * bright), fade)
	var ink := Color(INK, fade * 0.91)
	var w := (1.0 - k * 0.7) * s
	if m.style == Style.DEFLECT or m.style == Style.BREAK:
		# 긁힌 갑주는 진행 방향을 꺾고, 붕괴는 손 앞에서 양쪽으로 분리한다.
		for sign_dir in [-1.0, 1.0]:
			var side: Vector2 = n * sign_dir
			var q: Vector2 = p + side * rise * 9.0
			_point(q - d * 4.0, q + (side * 17.0 - d * 6.0) * s, 3.3 * w, ink)
			_point(q, q + (side * 22.0 - d * 11.0) * s, 2.0 * w, pigment)
			_point(q, q + (side * 13.0 - d * 8.0) * s, 1.2 * w, core)
			if m.style == Style.BREAK:
				draw_line(q + side * 2.0, q + side * 6.0 + d * 7.0, pigment, 2.0)
		return
	var long := s * (20.0 + 24.0 * rise)
	var a := p - d * long * (0.68 - 0.38 * rise)
	var b := p + d * long
	_point(a - d * 3.0, b + d * 5.0, w * 4.3, ink)
	_point(a, b, w * 3.0, pigment)
	_point(a, b - n, w * 1.3, core)
	_point(p - n * 11.0 * s, p + n * 13.0 * s, w * 1.85, core)
	if not m.detail:
		return
	if m.style == Style.SURF:
		# 물막의 양 끝이 뒤쪽으로 휘며 부서진다.
		for sign_dir in [-1.0, 1.0]:
			var curve := PackedVector2Array()
			for j in 8:
				var u := j / 7.0
				curve.append(p + (d * (rise * 9.0 - u * u * 12.0) + n * sign_dir * u * (9.0 + rise * 14.0)) * s)
			draw_polyline(curve, ink, 3.8 * w)
			draw_polyline(curve, pigment, 2.3 * w)
			draw_polyline(curve, core, 0.9 * w)
	elif m.style == Style.COUNTER:
		for j in 4:
			var angle := d.angle() + j * PI * 0.5 + rise * 0.7
			draw_arc(p, 8.0 + 20.0 * rise, angle, angle + 1.1, 10, pigment, w * 1.6)
	elif m.style == Style.CHALK:
		_point(a + n * 4.0, b * 0.76 + p * 0.24 + n * 2.0, w, core)
	else:
		_point(p + n * 4.0, b + n * (4.5 + 5.0 * rise), w * 1.9, ink)
		_point(p + n * 4.0 + d * 3.0, b + n * 5.0, w, pigment)
	# 한 타마다 다른 결. 적 추첨의 전역 난수를 소비하지 않는다.
	var rays := 10 if m.burst else 6
	for i in rays:
		var grain := sin(m.order * 8.73 + i * 17.19)
		var angle := (i + 0.5) * TAU / rays if m.burst else (i - 2.5) * 0.49
		var v := d.rotated(angle + grain * 0.19)
		var start := p + v * s * (4.0 + rise * (16.0 + grain * 8.0))
		var tip := start + v * (13.0 + grain * 7.0) * s
		_point(start, tip, (1.15 + grain * 0.5) * w, Color(m.grain if i % 2 == 0 else m.tint, fade))
		if m.style == Style.SURF:
			draw_circle(tip + Vector2.DOWN * k * k * 9.0, 1.3 * w, core)


func _footprint(m: Stroke, fade: float, rise: float) -> void:
	var d := m.axis
	var n := d.orthogonal()
	var p := m.point
	var s := m.power
	if m.style == Style.STEP or m.style == Style.GALE:
		for i in 3:
			var a := p + n * ((i - 1) * (6.0 if m.style == Style.GALE else 1.4)) - d * rise * (5 + i * 4)
			var b := a - d * (16 + (3 - i) * 8) * s
			_point(a, b, (1.6 - i * 0.32) * fade, Color(PAPER if i == 1 else m.tint, fade * 0.79))
		return
	for side in [-1.0, 1.0]:
		var path := PackedVector2Array()
		for j in 9:
			var u := j / 8.0
			var fold := sin(u * PI) * (4.0 if m.style == Style.RIPPLE else 8.0)
			path.append(p + (n * u * side * (10.0 + rise * 16.0) - d * (rise * 6.0 - fold)) * s)
		draw_polyline(path, Color(m.tint, fade * 0.78), fade * 1.9)
		_point(path[6], path[8] + d * 3.0, fade * 1.5, Color(PAPER, fade))
