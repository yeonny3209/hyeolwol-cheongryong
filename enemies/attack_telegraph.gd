extends Node2D
## 몸과 무기에서 시작한 예고가 실제 공격의 앞선으로 넘어간다.
## 솟구침·광선·낙하는 별도 판정 노드가 고정한 좌표에 직접 그린다.

const Edge = preload("res://enemies/danger_edge.gd")
const INK := Color(0.065, 0.045, 0.055, 0.84)
const GOLD := Color(1.0, 0.85, 0.39)
const WIND := Color(0.88, 1.0, 0.97)
const STREAKS := 12
## 플레이어의 잔상·접점보다 위, CanvasLayer HUD보다 아래.
const LAYER := 10


static func sound(kind: MonsterMove.Kind, art: StringName) -> void:
	if kind in [MonsterMove.Kind.SWEEP, MonsterMove.Kind.RING] and (art == &"bell" or (art == &"eye" and kind == MonsterMove.Kind.SWEEP)):
		Sfx.play(&"bell", 0.75, -7.0)
	else:
		Sfx.intent(kind)


func _ready() -> void:
	z_index = LAYER
	material = FxKit.unshaded()
	hide()


func _draw() -> void:
	var actor := get_parent() as Monster
	if actor == null or actor.is_dead or not actor._player_alive() or actor._move == null:
		return
	var move: MonsterMove = actor._move
	var from: Vector2 = actor.body_rect().get_center()
	var center: Vector2 = to_local(from)
	var k: float = clampf(1.0 - actor._phase_left / maxf(move.telegraph * actor.telegraph_scale, 0.001), 0.0, 1.0)
	if actor.phase == Monster.Phase.ACTIVE:
		if move.kind == MonsterMove.Kind.PULL:
			_streams(actor, move)
		else:
			_in_motion(actor, move, center)
		return
	if move.kind not in [MonsterMove.Kind.COLLAPSE, MonsterMove.Kind.SUMMON, MonsterMove.Kind.BLINK, MonsterMove.Kind.MIRAGE, MonsterMove.Kind.BEAM, MonsterMove.Kind.ERUPT, MonsterMove.Kind.RAIN]:
		var heading: Vector2 = actor.player_center() - from
		if move.kind == MonsterMove.Kind.DIVE:
			heading = actor._target - Vector2(0, 16) - actor.global_position
		elif move.kind == MonsterMove.Kind.CHARGE:
			heading = Vector2(actor.facing, 0)
		Edge.draw(self, from, heading, move.kind)
	var color := Color(GOLD, 0.52 + k * 0.48)
	var direction := Vector2(actor.facing, 0.0)
	var radius: float = actor.data.body_size.x * 0.5
	match move.kind:
		MonsterMove.Kind.SLASH, MonsterMove.Kind.SLAM, MonsterMove.Kind.THRUST:
			var box: Rect2 = actor.attack_rect()
			var foot: Vector2 = direction * box.size.x
			var mark: Vector2 = foot - Vector2(0, box.size.y * 0.5)
			draw_line(Vector2.ZERO, foot, INK, 3.0)
			draw_line(Vector2.ZERO, foot * k, color, 2.0)
			draw_line(foot, foot - Vector2(0.0, box.size.y), Color(color, k * 0.42), 1.0)
			if move.kind == MonsterMove.Kind.THRUST:
				_arrow(mark - foot, mark, color)
				for s: int in [-1, 1]:
					draw_line(mark - foot * 0.6 + Vector2(0, s * (1.0 - k) * 6.0), mark, color)
			elif move.kind == MonsterMove.Kind.SLAM:
				var wedge := foot * 0.5
				_arrow(wedge - Vector2(0, box.size.y * 0.85), wedge, color)
				for side: int in [-1, 1]:
					draw_line(wedge + Vector2(side * 3.0, -3), wedge + Vector2(side * (6 + k * 9), -6), color, 2.0)
			else:
				var a := 0.0 if actor.facing > 0 else PI
				draw_arc(mark - foot, box.size.x, a - 0.25, a + 0.25, 10, INK, 3.0)
				draw_arc(mark - foot, box.size.x, a - 0.25, a + 0.25, 10, color, 1.3)
				var hook: Vector2 = mark - foot + Vector2.from_angle(a + actor.facing * (k - 0.5) * 0.5) * box.size.x
				draw_line(hook, hook - Vector2(actor.facing * 4.0, 5), color, 2.0)
		MonsterMove.Kind.CHARGE:
			var extent: float = minf(move.speed * move.active, radius + 100.0)
			var reach: Vector2 = direction * extent
			draw_line(Vector2.ZERO, reach, INK, 2.0)
			draw_line(Vector2.ZERO, reach, color, 1.0)
			for i in 5:
				var p: Vector2 = reach * fposmod(k * 1.8 + i * 0.2, 1.0)
				draw_line(p + Vector2(-actor.facing * 6.0, -5), p, color, 1.5)
		MonsterMove.Kind.DIVE:
			var axis: Vector2 = to_local(actor._target - Vector2(0, 16)).normalized()
			var tip := center + axis * move.speed * move.active
			_arrow(center, tip, color)
			for side: int in [-1, 1]:
				var flank := center + axis.orthogonal() * radius * side * (1.0 - k * 0.6)
				draw_line(flank, center + axis * 18.0, color, 1.5)
		MonsterMove.Kind.POUNCE:
			var plan := actor.pounce_plan()
			var v := Vector2(plan.x, plan.y)
			for i in range(1, 10):
				var t: float = plan.z * i / 10.0
				var p := v * t + Vector2.DOWN * (Monster.GRAVITY * t * t * 0.5)
				draw_circle(p, 1.6, INK)
				draw_circle(p, 1.0, color)
			var land := v * plan.z + Vector2.DOWN * (Monster.GRAVITY * plan.z * plan.z * 0.5)
			_bracket(land, radius, k, color)
			if move.count > 0:
				for side: int in [-1, 1]:
					var heel := land + Vector2(radius * side, 0)
					draw_line(heel, heel + Vector2(7.0 * side, -4), color, 2)
		MonsterMove.Kind.SHOOT:
			var muzzle := to_local(actor.muzzle())
			var aim := muzzle.direction_to(to_local(actor.player_center()))
			for i in move.count:
				var spread: float = float(i) / maxf(move.count - 1, 1) - 0.5 if move.count > 1 else 0.0
				var ray := aim.rotated(deg_to_rad(move.spread) * spread)
				var tip := muzzle + ray * (13.0 + k * 16.0)
				draw_line(muzzle, tip, INK, 2.5)
				draw_line(muzzle, tip, color, 1.0)
				draw_circle(tip, 1.5, color)
		MonsterMove.Kind.RING:
			# 발사 직전까지 방향이 미정이다. 선의 빈틈을 안전지대로 착각하지 않게 연속적인 테를 유지한다.
			var r := radius + 4.0 + k * 7.0
			draw_arc(center, r, 0.0, TAU, 36, INK, 2.8)
			draw_arc(center, r, 0.0, TAU, 36, color, 1.0)
			for i in move.count:
				draw_circle(center + Vector2.from_angle(TAU * i / move.count + k * 4.0) * r, 1.0 + k, color)
		MonsterMove.Kind.LOB:
			var a := to_local(actor.muzzle())
			var b := to_local(actor._lob_landing)
			for i in 13:
				var f: float = float(i) / 12.0
				var p := a.lerp(b, f) - Vector2.DOWN * (Monster.GRAVITY * 0.4 * Monster.LOB_TIME * Monster.LOB_TIME * f * (1.0 - f))
				draw_circle(p, 1.9, INK)
				draw_circle(p, 1.0, color)
			_bracket(b, move.reach.x, k, color)
		MonsterMove.Kind.SPLASH:
			for i in move.count:
				var angle := lerpf(-PI * 0.85, -PI * 0.15, float(i) / maxf(move.count - 1, 1))
				var spot := center + Vector2.from_angle(angle) * (radius + 14.0 - 10.0 * k)
				draw_arc(spot, 2.0, 0.0, TAU, 6, color, 1.0)
		MonsterMove.Kind.MIRAGE:
			for i in move.count:
				var drift := Vector2((i - (move.count - 1) * 0.5) * radius * 1.7 * k, 0)
				draw_arc(center + drift, radius, PI + 0.2, TAU - 0.2, 14, color, 1.5)
				draw_line(center + drift - Vector2(0, radius), center + drift + Vector2(radius * 0.65, -1), color)
		MonsterMove.Kind.SWEEP:
			var floor_center: Vector2 = Vector2(0.0, actor._target.y - actor.global_position.y) if actor.data.flying else Vector2.ZERO
			for i in move.count:
				var offset := floor_center + Vector2(0.0, -4.0 - i * 5.0)
				var span := Vector2(move.reach.y * (1.0 + k), 0.0)
				draw_line(offset - span, offset + span, INK, 3.0)
				draw_line(offset - span, offset + span, color, 1.0)
				for side: int in [-1, 1]:
					var knot := offset + span * side * fposmod(k * 1.8 + i * 0.5, 1.0)
					draw_circle(knot, 2.0, color)
		MonsterMove.Kind.BLINK:
			var dest: Vector2 = to_local(actor._target)
			for d: int in [-1, 1]:
				var points := PackedVector2Array([dest + Vector2(d * 4.0, 0), dest + Vector2(d * radius * 0.72, -actor.data.body_size.y * 0.62), dest + Vector2(d * 3.0, -actor.data.body_size.y * 0.85)])
				draw_polyline(points, INK, 3.0)
				draw_polyline(points, color, 1.0)
				var tail := center.lerp(dest + center, k)
				draw_line(tail, tail.move_toward(center, 18.0) + Vector2(0, d * 3), color)
		MonsterMove.Kind.PULL:
			_streams(actor, move)
		MonsterMove.Kind.SUMMON:
			var spare: int = maxi(move.count - actor._alive_summons().size(), 0)
			for i in spare:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var spot := Vector2(side * (Monster.SUMMON_GAP + i * 12.0), -Monster.SUMMON_LIFT if move.summon != null and move.summon.flying else 0.0)
				draw_arc(spot, 9.0, PI, TAU, 12, color, 1.6)
				draw_line(center.lerp(spot, k), center.lerp(spot, maxf(k - 0.22, 0.0)), color, 1.2)
	# 다음 동작의 축만 보인다. 점멸·다음 추격의 최종 위치를 미리 확정하지 않는다.
	if move.follow >= 0 and move.follow < actor.moves.size():
		var axis := direction.rotated(0.62 * actor.facing) if actor.moves[move.follow].kind == MonsterMove.Kind.SLASH else direction
		var knot := center + Vector2(0, radius * 0.45)
		draw_line(knot - axis * 4.0, knot + axis * 4.0, INK, 4)
		draw_line(knot - axis * 4.0, knot + axis * 4.0, color, 2)


func _bracket(at: Vector2, radius: float, k: float, color: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(1, 0.32))
	for side: float in [0.0, PI]:
		var arc: float = 0.45 + 0.75 * k
		draw_arc(Vector2.ZERO, radius, side - arc, side + arc, 16, INK, 3.0)
		draw_arc(Vector2.ZERO, radius, side - arc, side + arc, 16, color, 1.0)
	draw_set_transform(Vector2.ZERO)


func _in_motion(actor: Monster, move: MonsterMove, center: Vector2) -> void:
	var axis: Vector2 = actor.velocity.normalized()
	if axis.is_zero_approx():
		return
	if not actor._hit_done:
		Edge.draw(self, actor.body_rect().get_center(), axis, move.kind)
	var half: float = minf(actor.data.body_size.x, actor.data.body_size.y) * 0.44
	var length: float = minf(actor.velocity.length() * 0.1, 42.0)
	for i: int in [-1, 0, 1]:
		var start := center + axis.orthogonal() * half * i
		draw_line(start, start - axis * length * (1.0 if i == 0 else 0.68), Color(INK, 0.45), 2)
		draw_line(start, start - axis * length * 0.66, Color(actor.accent().lightened(0.5), 0.65))
	if move.kind == MonsterMove.Kind.THRUST:
		var box := actor.attack_rect()
		var point := Vector2(0, -box.size.y * 0.5)
		draw_line(point, point + Vector2(actor.facing * box.size.x, 0), Color(WIND, 0.8), 2.0)
	else:
		draw_arc(center, half, axis.angle() - 0.9, axis.angle() + 0.9, 12, GOLD, 1.3)


func _arrow(start: Vector2, end: Vector2, color: Color) -> void:
	var direction: Vector2 = start.direction_to(end)
	if direction.is_zero_approx():
		return
	draw_line(start, end, Color(INK, 0.45), 2.5)
	draw_line(start, end, color, 1.0)
	for side: int in [-1, 1]:
		draw_line(end, end - direction * 6.0 + direction.orthogonal() * 3.0 * side, color, 1.5)


func _streams(actor: Monster, move: MonsterMove) -> void:
	var center: Vector2 = to_local(actor.body_rect().get_center())
	var duration: float = move.active if actor.phase == Monster.Phase.ACTIVE else move.telegraph * actor.telegraph_scale
	var clock: float = duration - actor._phase_left
	for i in STREAKS:
		var k: float = fposmod(clock + float(i) / STREAKS, 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var x: float = (1.0 - k) * move.reach.x * side
		var y: float = sin(float(i) * 4.0 + k * PI) * actor.data.body_size.y
		var spot := center + Vector2(x, y)
		if i % 3 == 0:
			spot.y = -4.0 - i
		var end := spot + Vector2(-side * minf(absf(x), 18.0), 0.0)
		draw_line(spot, end, Color(INK, sin(PI * k) * 0.58), 3.0)
		draw_line(spot, end, Color(WIND, sin(PI * k) * 0.85), 1.25)
	if actor.phase == Monster.Phase.ACTIVE:
		for side: int in [-1, 1]:
			var start := center + Vector2(actor.data.body_size.x * 0.5 * side, 0)
			draw_line(start - Vector2(0, 5), start + Vector2(0, 5), GOLD, 2)

