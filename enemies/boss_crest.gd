extends Node2D
## 보스의 첫 등장·전환·마지막 일격에 대응하는 문양. 방과 수명을 같이한다.
## 위험 신호보다 뒤에서만 움직이고 공격 선택이나 피격 시간에는 관여하지 않는다.

const PAPER := Color(1.0, 0.92, 0.69)
const INK := Color(0.045, 0.025, 0.08, 0.8)
const BLUE := Color(0.48, 0.86, 0.98)
const RED := Color(0.95, 0.34, 0.31)
const LIFETIME := 0.9
const FINALE := 0.54

var _mechanic: StringName
var _stage: int
var _hue: Color
var _elapsed: float = 0.0
var _radius: float
var _span: float
var _link := Vector2.ZERO
var _linked := false
var _alpha: float


func unfold(boss: Boss, phase: int) -> void:
	_mechanic = boss.mechanic()
	_stage = phase
	_hue = boss.accent().lightened(0.27)
	_radius = maxf(boss.data.body_size.length() * 0.56, 36.0)
	_span = FINALE if phase == 0 else LIFETIME
	z_index = 1
	boss.get_parent().add_child(self)
	global_position = boss.body_rect().get_center()
	queue_redraw()


## 군기·사슬·구름 손처럼 실제 영향을 주고받을 때만 한 방향으로 연결한다.
func tether(host: Node, start: Vector2, end: Vector2, tint: Color) -> void:
	_linked = true
	_hue = tint
	_span = 0.32
	_link = end - start
	z_index = 1
	host.add_child(self)
	global_position = start
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _span:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var f := clampf(_elapsed / _span, 0.0, 1.0)
	var t := 1.0 - pow(1.0 - f, 3.0)
	_alpha = (1.0 - smoothstep(0.30, 1.0, f)) * (0.62 + 0.38 * GameState.flash_scale)
	if _linked:
		var lead := minf(1.0, f * 1.8)
		var arc := Vector2.UP * minf(_link.length() * 0.16, 22.0)
		var curve := PackedVector2Array()
		for i in 9:
			var ratio: float = lerpf(maxf(0, f * 1.2 - 0.2), lead, float(i) / 8.0)
			curve.append(_link * ratio + arc * sin(PI * ratio))
		_edge(curve, _hue)
		draw_circle(curve[-1], 3.0, Color(PAPER, _alpha))
		return
	var radius: float = _radius * (0.65 + t * (1.1 if _stage == 0 else 0.72))
	# 문양을 따라가는 팽창과 수축의 방향을 보스마다 다르게 둔다.
	match _mechanic:
		BossData.BEAT: _bell(t, radius)
		BossData.CLONES: _bamboo(t, radius)
		BossData.WHIRLPOOL: _ripples(t, radius)
		BossData.FLAG: _streamers(t, radius)
		BossData.STANCE: _twins(t, radius)
		BossData.CHAINS: _links(t, radius)
		BossData.SKY: _eye(t, radius)


func _edge(line: PackedVector2Array, tint: Color) -> void:
	draw_polyline(line, Color(INK, _alpha * 0.68), 3.2)
	draw_polyline(line, Color(tint, _alpha), 1.2)


func _bell(t: float, r: float) -> void:
	draw_set_transform(Vector2(0, _radius * 0.52), 0.0, Vector2(1.0, 0.48))
	for i in 3:
		var rim := r * (1.0 - i * 0.17)
		var offset := t * i * 0.25
		draw_arc(Vector2.ZERO, rim, offset, TAU - offset, 42, Color(INK, _alpha * 0.58), 4)
		draw_arc(Vector2.ZERO, rim, offset, TAU - offset, 42, Color(PAPER, _alpha), 1.4)
	draw_set_transform(Vector2.ZERO)
	for i in 12:
		var along := Vector2.from_angle(TAU * i / 12.0 + t * 0.35)
		draw_line(along * (r - 3), along * (r + 4), Color(_hue, _alpha), 2.0)


func _bamboo(t: float, r: float) -> void:
	var axis := Vector2(0.76, -1.0).normalized()
	for i in range(-2, 3):
		var pivot: Vector2 = axis.orthogonal() * i * r * 0.26
		var blade := axis * (r + i * 4.0)
		var edge := PackedVector2Array([pivot - blade, pivot, pivot + blade])
		_edge(edge, BLUE if i == 0 else _hue)
		for side: int in [-1, 1]:
			var p := pivot + blade * side * 0.57
			var drift := Vector2(-13 * side, i * 3.0) * t
			draw_colored_polygon(PackedVector2Array([p, p + drift + axis * 4.0, p + drift * 1.8]), Color(_hue, _alpha * 0.68))


func _ripples(t: float, r: float) -> void:
	for i in 4:
		var line := PackedVector2Array()
		for j in 18:
			var a := PI * (i % 2) + t + j * 0.16
			var radial := (0.38 + j * 0.045) * (1.0 if i < 2 else 0.72)
			var at := Vector2.from_angle(a) * r * radial
			line.append(Vector2(at.x, at.y * 0.45 + _radius * 0.34 + i * 3.0))
		_edge(line, BLUE if i < 2 else _hue)
		draw_arc(line[-1], 2.3 + t, 0.0, 5.2, 8, Color(PAPER, _alpha), 1.0)


func _streamers(t: float, r: float) -> void:
	for i in range(-3, 4):
		var x := i * r * 0.29
		var line := PackedVector2Array()
		for j in 8:
			var k := float(j) / 7.0
			var sag := t * t * 34.0 if _stage == 0 else -t * 14.0
			line.append(Vector2(x + sin(k * PI * 2.0 + t * 4.0 + i) * k * 13, r * (k * 1.64 - 0.82) + sag))
		draw_polyline(line, Color(RED.darkened(0.28), _alpha * 0.72), 4.0)
		draw_polyline(line, Color(PAPER, _alpha * 0.8), 1.0)


func _twins(t: float, r: float) -> void:
	for side: int in [-1, 1]:
		for i in 4:
			var start: float = PI * (0.50 if side < 0 else -0.50) + i * 0.72
			var line := PackedVector2Array()
			for j in 10:
				var u := float(j) / 9.0
				var distance := r * (0.85 + u * 0.16)
				if side > 0:
					distance += 3.0 * sin(u * TAU + t * 4.0)
				line.append(Vector2.from_angle(start + u * 0.65) * distance)
			_edge(line, RED if side < 0 else BLUE)


func _links(t: float, r: float) -> void:
	for i in 3:
		var axis := Vector2.from_angle(TAU * i / 3.0 - PI * 0.5 + t * 0.35)
		for j in range(1, 6):
			var center := axis * r * 0.21 * j
			if _stage == 0:
				center += Vector2(0, 26.0 * t * j / 5.0)
			draw_set_transform(center, axis.angle(), Vector2(1.0, 0.48))
			draw_arc(Vector2.ZERO, 6, 0.0, TAU, 12, Color(INK, _alpha), 3)
			draw_arc(Vector2.ZERO, 6, 0.0, TAU, 12, Color(PAPER, _alpha), 1.4)
	draw_set_transform(Vector2.ZERO)


func _eye(t: float, r: float) -> void:
	var lift := r * (1.0 - t) if _stage == 0 else r * t
	for side: int in [-1, 1]:
		var lid := PackedVector2Array()
		for i in 23:
			var x := (float(i) / 22.0 - 0.5) * 2.0
			lid.append(Vector2(x * r * 1.45, side * lift * 0.62 * (1.0 - x * x)))
		_edge(lid, _hue)
	for i in 16:
		var axis := Vector2.from_angle(i * TAU / 16.0)
		var radius := r * (1.06 - t * 0.65 if _stage == 3 else 1.0)
		draw_line(axis * radius, axis * (radius + 7.0 + 5.0 * sin(i)), Color(PAPER, _alpha), 1.4)
