extends RefCounted
## 예고 시작 전에만 다음 적을 기다리게 한다. 이미 보여 준 공격의 박자와 연속기는 건드리지 않는다.
## 시간은 지금부터 단풍의 현재 위치가 위험해질 구간이다. 궤적은 매 물리 틱 실제 위치에서 다시 본다.

const HAZARDS: StringName = &"hostile_hazards"
const NONE: Vector2 = Vector2(INF, INF)


static func conflicts(actor: Monster, move: MonsterMove) -> bool:
	var body: Rect2 = actor.player_rect()
	var next: Vector2 = danger_window(actor, move, move.telegraph * actor.telegraph_scale, body)
	if next == NONE:
		return false
	for node in actor.get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Monster
		if other == null or other == actor or other.is_dead or other._player != actor._player:
			continue
		if other.phase != Monster.Phase.WINDUP and other.phase != Monster.Phase.ACTIVE:
			continue
		# 병사와 장군의 대검처럼 본래 한 패턴인 경우에만 합을 유지한다.
		if other in actor._summons or actor in other._summons:
			continue
		var start: float = other._phase_left if other.phase == Monster.Phase.WINDUP else 0.0
		var previous: Vector2 = danger_window(other, other._move, start, body)
		if overlaps(previous, next):
			return true
		# 벽·절벽 반대편에서 달려들면 단풍이 몸 너비만큼 빠져나갈 틈까지 본다.
		var gap: float = maxf(next.x - previous.y, previous.x - next.y)
		if previous != NONE and gap < body.size.x / maxf(actor.tuning.MOVE_SPEED, 1.0):
			var side: float = signf(actor.global_position.x - body.get_center().x)
			if side * (other.global_position.x - body.get_center().x) < 0.0 and _blocked_escape(actor, body, side):
				return true
	return incoming(actor, body, next)


static func _blocked_escape(actor: Monster, body: Rect2, side: float) -> bool:
	if not actor._player.is_on_floor():
		return false
	var from: Vector2 = body.get_center()
	var edge: Vector2 = from - Vector2(body.size.x * side, 0.0)
	if not actor._ray(from, edge, Monster.BODY_MASK).is_empty():
		return true
	return actor._ray(edge, edge + Vector2(0.0, body.size.y), Monster.BODY_MASK).is_empty()


static func incoming(actor: Monster, body: Rect2, window: Vector2, include_own: bool = false) -> bool:
	for node in actor.get_tree().get_nodes_in_group(HAZARDS):
		if node.is_queued_for_deletion():
			continue
		if node is EnemyProjectile:
			var shot := node as EnemyProjectile
			if not include_own and shot.shooter == actor:
				continue
			var radius: float = maxf(shot.burst_radius, EnemyProjectile.SIZE * 0.5)
			var velocity: Vector2 = shot.velocity
			# 포물선은 위험 구간 양 끝의 탄 위치를 잇는다. 구간 전의 낙하량은 중복해서 더하지 않는다.
			var origin: Vector2 = shot.global_position - Vector2(0.0, shot.fall_gravity * window.x * window.y * 0.5)
			velocity.y += shot.fall_gravity * (window.x + window.y) * 0.5
			if passes(body.grow(radius), origin, velocity, window):
				return true
		elif node is GroundWave:
			var wave := node as GroundWave
			if (not include_own and wave.source == actor) or wave._hit_done or wave._life < window.x:
				continue
			var target: Rect2 = body.grow_individual(GroundWave.HALF_WIDTH, 0.0, GroundWave.HALF_WIDTH, wave.height)
			if passes(target, wave.global_position, Vector2(wave.speed * wave.direction, 0.0), window):
				return true
		elif node is GroundBurst:
			var burst := node as GroundBurst
			if burst._hit_done or not burst.attack_rect().intersects(body):
				continue
			var start: float = 0.0 if burst._rising else burst._left
			var end: float = burst._left if burst._rising else start + GroundBurst.RISE_TIME
			if overlaps(Vector2(start, end), window):
				return true
		elif node is EnemyBeam:
			var beam := node as EnemyBeam
			if beam._hit_done or not beam._area().intersects(body):
				continue
			var start: float = 0.0 if beam._firing else beam._left
			var end: float = beam._left - EnemyBeam.FADE if beam._firing else start + beam.active
			if overlaps(Vector2(start, end), window):
				return true
	return false


static func passes(box: Rect2, origin: Vector2, velocity: Vector2, window: Vector2) -> bool:
	# 가로와 세로 각각에 들어오는 시간의 교집합을 구해 모서리를 스치는 대각선도 놓치지 않는다.
	for axis in 2:
		if is_zero_approx(velocity[axis]):
			if origin[axis] < box.position[axis] or origin[axis] > box.end[axis]:
				return false
			continue
		var entry: float = (box.position[axis] - origin[axis]) / velocity[axis]
		var exit_time: float = (box.end[axis] - origin[axis]) / velocity[axis]
		window.x = maxf(window.x, minf(entry, exit_time))
		window.y = minf(window.y, maxf(entry, exit_time))
		if window.x > window.y:
			return false
	return true


static func overlaps(a: Vector2, b: Vector2) -> bool:
	return a != NONE and b != NONE and a.x <= b.y and b.x <= a.y


static func danger_window(actor: Monster, move: MonsterMove, start: float, body: Rect2) -> Vector2:
	var duration: float = move.active
	var speed: float = maxf(move.speed, 1.0)
	var center: Vector2 = body.get_center()
	var dx: float = absf(center.x - actor.global_position.x)
	match move.kind:
		MonsterMove.Kind.MIRAGE, MonsterMove.Kind.SUMMON, MonsterMove.Kind.BLINK:
			return NONE
		MonsterMove.Kind.SHOOT, MonsterMove.Kind.RING:
			var travel: float = actor.muzzle().distance_to(center)
			start += maxf(travel - body.size.length() * 0.5, 0.0) / speed
			duration = body.size.length() / speed
		MonsterMove.Kind.LOB:
			start += Monster.LOB_TIME
		MonsterMove.Kind.RAIN:
			start += maxf(Monster.RAIN_HEIGHT - body.size.y, 0.0) / speed
			duration = body.size.y / speed
		MonsterMove.Kind.SWEEP:
			start += maxf(dx - (body.size.x + actor.data.body_size.x) * 0.5 - GroundWave.HALF_WIDTH, 0.0) / speed
			duration = (body.size.x + GroundWave.HALF_WIDTH * 2.0) / speed + Monster.SWEEP_BEAT * maxi(move.count - 1, 0)
		MonsterMove.Kind.ERUPT:
			duration = GroundBurst.RISE_TIME
		MonsterMove.Kind.SLASH:
			if dx > move.reach.x + body.size.x * 0.5:
				return NONE
		MonsterMove.Kind.CHARGE, MonsterMove.Kind.DIVE, MonsterMove.Kind.POUNCE, MonsterMove.Kind.THRUST:
			# 몸이 앞을 막는 동안은 양옆에서 동시에 밀어 넣지 않는다.
			duration = maxf(duration, dx / speed)
	return Vector2(start, start + duration)
