class_name SkillStroke
extends Node2D
## 스킬의 판정에 붙는 짧은 붓획. 한 접점의 여러 선은 ShapeBatch 한 장으로 그린다.
## 시전자의 상태를 다시 읽지 않는다. 이동·사망 뒤에도 처음 받은 좌표와 방향으로 끝난다.

enum Motif { CUT, RETURN, FOLD, STEP, ECLIPSE, SPLIT, SURF, BIND_MISS, DROP, REWIND, SCALES, DRAIN }
const GROUP: StringName = &"skill_strokes"
const INK := Color("100916")
const WHITE := Color("fff1db")
const COOL := Color("d8ffff")
const JADE := Color("7dffcd")
const WATER := Color("18c2ff")
const ROSE := Color("fa425b")
const OCEAN := Color("041939")

var _batch := ShapeBatch.new()
var _motif: Motif
var _life: float
var _time: float
var _tint: Color
var _strength: float
var _points: Array[Vector2]
var _final: bool


## 이미 판정에 들어온 대상의 면을 찾는다. 긴 사슬과 군기의 원점은 피격 지점과 다르다.
static func surface(enemy: Enemy, from: Vector2) -> Vector2:
	var nearest := enemy.global_position + Vector2.UP * 20.0
	var best := INF
	for id in enemy.get_shape_owners():
		var shape := enemy.shape_owner_get_owner(id) as CollisionShape2D
		if shape == null or shape.disabled or shape.shape == null:
			continue
		var rect: Rect2 = shape.global_transform * shape.shape.get_rect()
		var point := from.clamp(rect.position, rect.end)
		var d := point.distance_squared_to(from)
		if d < best:
			nearest = point
			best = d
	return nearest


static func paint(host: Node, art: Motif, at: Vector2, direction: Vector2, duration: float, power: float = 1.0, tint: Color = WHITE, final: bool = false) -> SkillStroke:
	var stroke := SkillStroke.new()
	stroke._motif = art
	stroke._life = duration
	stroke._strength = power
	stroke._tint = tint
	stroke._final = final
	stroke.material = FxKit.unshaded()
	stroke.z_index = 9
	host.add_child(stroke)
	stroke.add_to_group(GROUP)
	stroke.global_position = at
	stroke.rotation = direction.angle()
	return stroke


## 머리 위에서 실제로 소모한 글자만 각자 한 가닥씩 몸으로 꺾인다.
static func recall(host: Node, body: Vector2, marks: Array[Vector2], color: Color) -> void:
	if marks.is_empty():
		return
	var threads := paint(host, Motif.RETURN, body, Vector2.RIGHT, 0.21, 1.0, color)
	for point in marks:
		threads._points.append(point - body)


func _process(delta: float) -> void:
	_time += delta
	if _time >= _life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_time / _life, 0.0, 1.0)
	var out := 1.0 - (1.0 - t) * (1.0 - t)
	self_modulate.a = (1.0 - smoothstep(0.48, 1.0, t)) * lerpf(0.68, 1.0, GameState.flash_scale)
	_batch.clear()
	match _motif:
		Motif.CUT: _closing_cut(t, out)
		Motif.RETURN: _recall(t)
		Motif.FOLD: _silk(t, out)
		Motif.STEP: _step(t, out)
		Motif.ECLIPSE: _eclipse(t, out)
		Motif.SPLIT: _split(t, out)
		Motif.SURF: _pressure(t, out)
		Motif.BIND_MISS: _part(t, out)
		Motif.DROP: _drop(t, out)
		Motif.REWIND: _rewind(t, out)
		Motif.SCALES: _scales(t)
		Motif.DRAIN: _drain(t, out)
	_batch.draw(self)


## 실루엣을 먼저 긋고 그 안에 가는 채색선을 끼운다.
func _stroke(a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	_batch.limb(a, b, width + 1.7, 0.8, INK)
	_batch.limb(a, b, width, 0.18, tint)


func _arc(center: Vector2, radii: Vector2, start: float, sweep: float, width: float, color: Color, steps: int = 18) -> void:
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in steps + 1:
		var k := float(i) / steps
		points.append(center + Vector2.from_angle(start + k * sweep) * radii)
		widths.append(0.35 + width * sin(PI * k))
		colors.append(Color(color, color.a * minf(k * 5.0, 1.0)))
	_batch.strip(points, widths, colors)


## 붉은 이동. 앞뒤가 떨어져 있던 먹선을 오므린다. 5연속과 마지막 한 획은 따로 판단한다.
func _closing_cut(t: float, out: float) -> void:
	var chain := int(_strength)
	var gap := 9.0 * (1.0 - smoothstep(0.0, 0.43, t))
	var lean := -0.36 if chain % 2 == 0 else 0.36
	var axis := Vector2.from_angle(lean)
	var side := axis.orthogonal()
	for signum: float in [-1.0, 1.0]:
		var root := side * signum * gap
		var tip := root + axis * signum * (47.0 + 4.0 * chain) * (1.0 - 0.38 * t)
		_stroke(root, tip, (5.0 + chain * 0.6) * (1.0 - t), _tint)
		_batch.limb(root, tip, 1.8, 0.2, WHITE)
		if chain == 2 or chain >= 6:
			_stroke(root + side * signum * (12.0 - 10.0 * out), tip + side * signum * 4.0, 2.0, ROSE)
		if chain == 3 or chain == 7:
			_stroke(root, tip.rotated(-lean * 2.3), 3.0, WHITE)
		if chain == 4 or chain == 7:
			for i in 4:
				var spray := axis.rotated(0.53 - i * 0.31) * signum
				_stroke(spray * (9.0 + out * 15.0), spray * (55.0 - 7.0 * i + 24.0 * out), 4.3 * (1.0 - t), ROSE)
		if chain >= 5 or _final:
			var radius := 16.0 + (38.0 if chain == 7 else 19.0) * (1.0 - out)
			var angle := (PI if signum < 0 else 0.0) + lean + out
			_arc(Vector2.ZERO, Vector2.ONE * radius, angle, PI * (1.06 if _final else 0.72), 4.0, _tint)
			_arc(Vector2.ZERO, Vector2.ONE * (radius - 2.0), angle + 0.28, 2.0, 1.2, WHITE)
	if t > 0.26:
		_stroke(Vector2.ZERO, side * 13.0, 2.5, WHITE)
		_stroke(Vector2.ZERO, -side * 13.0, 2.5, WHITE)


func _recall(t: float) -> void:
	for i in _points.size():
		var from := _points[i]
		var bend := from * 0.44 + Vector2(5.0 if i % 2 == 0 else -5.0, 0.0)
		var trail := from.lerp(bend, smoothstep(0.18, 0.65, t))
		var tip := bend.lerp(Vector2.ZERO, smoothstep(0.0, 0.55, t))
		_stroke(trail, bend, 1.8, _tint)
		_stroke(bend.lerp(tip, smoothstep(0.48, 1.0, t)), tip, 2.6, WHITE)


## 잔영은 접혀 사라지는 두 옷자락, 이동은 발을 받치는 납작한 초승달.
func _silk(t: float, out: float) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * (9.0 + out * 12.0 if _final else 19.0 * (1.0 - out))
		var hem := Vector2(x * 1.35, 17.0 - t * 8.0)
		var shoulder := Vector2(x * 0.55, -15.0 - 6.0 * t)
		var elbow := Vector2(x * 1.18, -4.0)
		_stroke(shoulder, elbow, 5.0, ROSE)
		_stroke(elbow, hem, 6.0, ROSE)
		_stroke(elbow, hem + Vector2(6.0 * s, -6.0), 2.0, WHITE)


func _step(t: float, out: float) -> void:
	for i in 2:
		var center := Vector2(-6.0 + out * 6.0, -3.0 - i * 3.0)
		var radius := Vector2((17.0 + out * 28.0) * (1.0 - i * 0.2), 6.0 + out * 3.0)
		_arc(center, radius, -0.38, PI * (1.24 - t * 0.22), 5.0 - i * 2.0, ROSE)
		_arc(center, radius + Vector2.DOWN * 1.5, 0.0, PI, 1.5, WHITE)
	for j in 4:
		var along := Vector2(-1.0, -0.2 - j * 0.22)
		_stroke(along * (12.0 + 9.0 * out), along * (44.0 - j * 6.0 + 10.0 * out), 3.0, WHITE)


func _eclipse(t: float, out: float) -> void:
	for i in 6:
		var angle := TAU * i / 6.0 + out * 0.8
		var arm := Vector2.from_angle(angle)
		var radius := _strength * (0.66 + 0.44 * out)
		var accent := ROSE if i % 2 == 0 else WHITE
		_arc(Vector2.ZERO, Vector2.ONE * radius, angle, 0.91, 4.0 * (1.0 - t), accent)
		var blade := arm * radius
		_stroke(blade, blade + arm * 13.0 * (1.0 - t), 5.0, accent)
		_stroke(blade, blade - arm * 11.0, 2.0, WHITE)


func _split(t: float, out: float) -> void:
	var count := maxi(1, int(_strength))
	for i in count:
		var arm := Vector2.from_angle(TAU * i / count + 0.41 * i + 0.55)
		var inner := arm * (1.0 - out) * 26.0
		var elbow := arm.rotated(0.29) * (20.0 + (i % 2) * 4.0)
		var outer := arm * (47.0 - 16.0 * out + 3.0 * count)
		_stroke(outer, elbow, 5.0 * (1.0 - t), ROSE)
		_stroke(elbow, inner, 4.0, WHITE)


## 물은 닿은 면에서 역방향으로 갈라진다. 진행방향은 +x, 상향 Q도 같은 좌표계를 돌린다.
func _pressure(t: float, out: float) -> void:
	for s: float in [-1.0, 1.0]:
		var center := Vector2(-6.0 - 11.0 * out, s * 9.0) * _strength
		var radii := Vector2(14.0, 16.0 + 10.0 * out) * _strength
		_arc(center, radii, -0.34 * s, s * 3.35, 6.5, OCEAN)
		_arc(center, radii, -0.34 * s, s * 3.14, 4.0, _tint)
		_arc(center, radii + Vector2.ONE * 1.0, -0.1 * s, s * 2.85, 1.8, COOL)
		for j in 4:
			var ray := Vector2(-0.2 - 0.25 * j, s * (1.0 - j * 0.18)) * _strength
			var tip := ray * (25.0 + 22.0 * out)
			_stroke(ray * (4.0 + 27.0 * t), tip, 2.4 * (1.0 - t), COOL)
			_batch.disc(tip + ray * (5.0 + j * 2.0), 1.6 - 0.7 * t, _tint, 6)


func _part(t: float, out: float) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * (10.0 + 21.0 * out), -3.0)
		_arc(at, Vector2(17.0, 6.0), PI * 0.5, -2.97 * s, 3.6, WATER)
		_stroke(at, at + Vector2(s * 16.0, -13.0 * (1.0 - t)), 2.7, COOL)


func _drop(t: float, out: float) -> void:
	var shift := Vector2.DOWN * (out * 14.0 - 4.0)
	_stroke(shift, shift + Vector2.UP * (25.0 - t * 11.0) * _strength, 3.5, COOL)
	for s: float in [-1.0, 1.0]:
		_stroke(shift, shift + Vector2(s * (11.0 + out * 6.0), -5.0) * _strength, 2.8, WATER)
	_arc(shift, Vector2(12.0 + 7.0 * out, 4.0) * _strength, -0.3, PI + 0.6, 2.0, COOL, 10)


## 각성은 거꾸로 감기는 나선, 변신은 척추에 차례로 걸리는 네 비늘로 시작한다.
func _rewind(t: float, out: float) -> void:
	for i in 3:
		var angle := TAU * i / 3.0 - TAU * out
		var radius := 35.0 + 61.0 * (1.0 - out) + i * 3.0
		_arc(Vector2.ZERO, Vector2.ONE * radius, angle, -1.98, 8.0, OCEAN)
		_arc(Vector2.ZERO, Vector2.ONE * radius, angle, -1.9, 5.0, WATER)
		_arc(Vector2.ZERO, Vector2.ONE * (radius - 3.0), angle, -1.8, 2.1, COOL)
		var head := Vector2.from_angle(angle - 1.95) * radius
		_batch.disc(head, 4.4 - t * 1.5, COOL, 8)
		_batch.disc(head * 0.92, 2.2, JADE, 8)


func _scales(t: float) -> void:
	for i in int(_strength):
		var k := smoothstep(0.12 * i, 0.12 * i + 0.44, t)
		var at := Vector2((1.0 - k) * (-44.0 if i % 2 == 0 else 44.0), 33.0 - 15.0 * i - 11.0 * k)
		var extent := 18.0 - k * 8.0
		for s: float in [-1.0, 1.0]:
			var tip := at + Vector2(extent * s, -extent * 0.7)
			_stroke(at, tip, 9.0, JADE)
			_stroke(at + Vector2(0.0, -3.0), tip + Vector2(0.0, -1.5), 3.0, COOL)


func _drain(t: float, out: float) -> void:
	for i in 3:
		var width := _strength * (1.05 - 0.82 * out) * (1.0 - i * 0.25)
		_arc(Vector2.DOWN * (i * 2.0 + 3.0 * t), Vector2(width, width * 0.23), i * 1.6 + 3.0 * out, 4.7, 3.2, JADE if i == 1 else COOL)
