extends Node2D
## 적의 표면에서만 일어나는 반응. 본타와 같은 틱에 적용된 추가타에는 한 겹만 남긴다.
## 적을 따라가므로 전환·강제 소멸 시 사라지고, 카메라와 전투 난수에는 관여하지 않는다.

const INK := Color(0.065, 0.045, 0.09)
const PALE := Color(1.0, 0.95, 0.79)
const SHARDS := 5
const LIFE := 0.21
const DEATH_LIFE := 0.43

var _life: float
var _age: float
var _surface: StringName
var _color: Color
var _size: Vector2
var _power: float
var _death: bool
var _boss: bool
var _frame: int = -1


func show_hit(actor: Enemy, direction: float, force: float, surface: StringName) -> void:
	var frame := Engine.get_physics_frames()
	if frame == _frame and actor.hp > 0:
		_power = maxf(_power, force)
		return
	_frame = frame
	_surface = surface
	_power = force
	_size = Vector2(24, 40)
	_color = PALE
	if actor is Monster:
		_size = actor.data.body_size
		_color = actor.accent().lightened(0.3)
	elif actor is BossFlag:
		_size = actor.BODY_SIZE
		_color = BossPropVisual.BANNER_MARK
	_boss = actor.is_boss
	_death = actor.hp <= 0
	_age = 0.0
	_life = DEATH_LIFE if _death else LIFE
	position = Vector2(0, -_size.y * (0.66 if actor is BossFlag else 0.54))
	scale.x = direction if direction != 0.0 else 1.0
	z_index = 1
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		hide()
		set_process(false)
	else:
		queue_redraw()


func _draw() -> void:
	var k: float = clampf(_age / _life, 0.0, 1.0)
	var spread: float = (1.0 - pow(1.0 - k, 3.0)) * (2.0 if _death else 1.0)
	var half: float = _size.x * 0.41
	var at := Vector2(-half, 0)
	var fade: float = 1.0 - smoothstep(0.16, 1.0, k)
	var light := Color(_color.lerp(PALE, 0.48), fade)
	var dim := Color(INK, fade * 0.86)
	# 고정된 상대는 흔들지 않는다. 부딪힌 쪽에서 가슴까지 장식을 가로지르는 울림.
	if _boss:
		var line: Vector2 = at.lerp(Vector2(0, -_size.y * 0.14), minf(1.0, spread * 1.5))
		draw_line(at, line, dim, 3.0)
		draw_line(at, line, light, 1.0)
		draw_arc(line, 3.0 + spread * 6.0, -2.5, 0.8, 12, light, 1.0)
	if _surface == &"stone" or _surface == &"metal":
		var zig := PackedVector2Array([at + Vector2(-1, -6), at + Vector2(4, -2), at + Vector2(1, 1), at + Vector2(6, 5)])
		draw_polyline(zig, dim, 2.4)
		draw_polyline(zig, light, 1.0)
	elif _surface == &"water" or _surface == &"spirit":
		draw_arc(at, half * (0.6 + spread), 1.7, 4.4, 14, dim, 2.6)
		draw_arc(at, half * (0.6 + spread), 1.7, 4.4, 14, light, 1.0)
	var amount: int = SHARDS * 2 if _death else SHARDS
	for i in amount:
		var fan: float = float(i) / (amount - 1) - 0.5
		var throw_dir: Vector2 = Vector2.from_angle(fan * (4.0 if _death else 2.1) - 0.42)
		var reach: float = 6.0 + fmod(i * 7.5, 13.0)
		var origin: Vector2 = Vector2(half * 0.45, fan * 5.0)
		var p: Vector2 = origin + throw_dir * spread * reach * _power
		var lift: float = k * k * (27.0 if _death else 9.0)
		var color: Color = light if i % 2 == 0 else Color(_color, fade)
		match _surface:
			&"water":
				p.y += lift
				draw_arc(p, 1.0 + float(i % 3) * fade, 0.9, 5.6, 8, color, 1.1)
			&"stone":
				p.y += lift
				var edge := throw_dir.rotated(k * 3.0) * (2.4 + i % 2)
				draw_colored_polygon(PackedVector2Array([p - edge, p + edge, p + edge.orthogonal()]), dim)
				draw_line(p, p + edge, light, 1.5)
			&"paper", &"cloth":
				p.y += lift * 0.5
				var tail: Vector2 = p - throw_dir.rotated(k * 1.7) * (3.0 + i % 4)
				draw_line(p, tail, color, 2.0 if _surface == &"paper" else 1.0)
				draw_line(tail, tail - throw_dir * 3.0, dim, 1.2)
			&"spirit":
				p.y -= lift
				draw_arc(p, 2.0 + k * 3.0, fan * PI, fan * PI + 1.5, 6, color, 1.2)
			_:
				var tail := p - throw_dir * (9.0 if _surface == &"metal" else 4.0) * fade
				if _surface == &"wood":
					tail.y -= lift * 0.4
				draw_line(tail, p, dim, 2.2)
				draw_line(tail, p, light, 1.0)
