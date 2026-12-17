class_name DragonFlight
extends DragonSerpent
## 정해진 길을 따라 한 번 날고 사라지는 용. 큰 기술마다 길과 크기만 바꿔 쓴다.
## 몸은 길의 시작점에서 풀려 나오고, 끝에서는 머물거나(포효) 물속으로 들어간다(폭포).

## 등뼈 점 사이의 간격(px)과 가장 많은 점의 수. 큰 용도 점이 늘지 않게 간격을 넓힌다.
const SPACING: float = 5.0
const MAX_BONES: int = 56
const BAKE_STEP: float = 4.0
## 길의 꺾인 점을 둥글게 펴는 정도
const SMOOTH: float = 0.32
const ROAR_SHAKE: float = 1.6
## 나사처럼 감을 때 고리가 기우는 정도와, 길 끝에서 고리가 오므라드는 거리(px)
const COIL_TILT: float = 0.30
const COIL_CLOSE: float = 110.0

## 길 끝에 닿은 뒤 머무는 시간과, 그 뒤 흩어지는 시간 (초)
var hold: float = 0.0
var fade: float = 0.28
var wait: float = 0.0
## 헤엄치는 물결의 크기(px)와 길이(px)
var sway: float = 5.0
var sway_length: float = 95.0
## true면 길 끝에서 멈추지 않고 그대로 물속으로 들어간다
var dives: bool = false
## true면 머무는 동안 입을 벌리고 떤다
var roars: bool = false
## 처음의 빠르기를 정하는 값. 1이면 고르고 클수록 튀어 나갔다가 느려진다.
var rush: float = 1.6
## 길을 나사처럼 감는 반지름(px)과 한 바퀴에 나아가는 거리(px). 반지름이 0이면 감지 않는다.
var coil_radius: float = 0.0
var coil_pitch: float = 130.0
## 지나가며 흘리는 비늘의 간격(초). 0이면 흘리지 않는다.
var shed_interval: float = 0.0

var _route: Curve2D = Curve2D.new()
var _time: float
var _age: float = 0.0
var _shed_left: float = 0.0


## line은 거쳐 갈 점들(월드 좌표), time은 머리가 끝까지 가는 시간이다.
static func fly(host: Node, line: PackedVector2Array, time: float, new_girth: float, length: float, z: int, palette: Dictionary) -> DragonFlight:
	return _launch(host, line, time, new_girth, length, z, z, palette)


## 물기둥 같은 곧은 길을 나사처럼 감고 간다. 뒤로 돌아간 몸은 z_back 층에 그려 기둥에 가려진다.
static func spiral(host: Node, line: PackedVector2Array, time: float, new_girth: float, length: float, z_back: int, z_front: int, palette: Dictionary) -> DragonFlight:
	return _launch(host, line, time, new_girth, length, z_back, z_front, palette)


static func _launch(host: Node, line: PackedVector2Array, time: float, new_girth: float, length: float, z_back: int, z_front: int, palette: Dictionary) -> DragonFlight:
	var dragon := DragonFlight.new()
	dragon._time = time
	dragon._lay_route(line)
	host.add_child(dragon)
	dragon.add_to_group(CheongryongFx.LINGER_GROUP)
	dragon.setup(new_girth, length, z_back, z_front, palette)
	return dragon


## 이미 그만큼 날아온 것으로 친다. 나타나는 순간 몸이 화면에 걸쳐 있어야 할 때 쓴다.
func advance(seconds: float) -> void:
	_age = seconds


func _lay_route(line: PackedVector2Array) -> void:
	_route.bake_interval = BAKE_STEP
	for i in line.size():
		var along: Vector2 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var before: float = line[i].distance_to(line[maxi(i - 1, 0)])
		var after: float = line[i].distance_to(line[mini(i + 1, line.size() - 1)])
		var direction: Vector2 = along.normalized()
		_route.add_point(line[i], -direction * before * SMOOTH, direction * after * SMOOTH)


func _process(delta: float) -> void:
	super(delta)
	_age += delta
	var t: float = _age - wait
	if t < 0.0:
		return
	var k: float = t / _time
	var total: float = _route.get_baked_length()
	var reached: float = total * (1.0 - pow(1.0 - minf(k, 1.0), rush))
	if dives:
		# 끝을 지난 만큼은 물속이다. 꼬리까지 다 들어가면 끝난다.
		reached = total * k
		sunk = maxf(reached - total, 0.0)
		if sunk >= body_length:
			queue_free()
			return
	else:
		_update_rest(t - _time)
	_lay_spine(reached, total)
	_shed(delta)


## 길 끝에 닿은 뒤: 머무는 동안 포효하고, 그 뒤 흩어진다.
func _update_rest(rested: float) -> void:
	if rested < 0.0:
		return
	if roars:
		jaw = minf(rested / 0.06, 1.0) * (1.0 - smoothstep(hold, hold + fade, rested) * 0.6)
		flare = 0.55 * exp(-rested * 5.0)
	var gone: float = (rested - hold) / fade
	dissolve = clampf(gone, 0.0, 1.0)
	if gone >= 1.0:
		queue_free()


## 머리가 지나온 길을 거슬러 등뼈를 깐다. 아직 나오지 않은 몸은 길의 시작점 뒤에 남는다.
func _lay_spine(reached: float, total: float) -> void:
	var step: float = maxf(SPACING, body_length / MAX_BONES)
	var spine := PackedVector2Array()
	var depths := PackedFloat32Array()
	# 감은 몸은 길보다 길다. 그만큼 길 위에서는 촘촘히 놓아야 몸길이가 맞는다.
	var stretch: float = sqrt(1.0 + 0.5 * pow(TAU * coil_radius / coil_pitch, 2.0))
	var s: float = minf(reached, total)
	var back: float = sunk
	while s > 0.0 and back <= body_length:
		var at: Vector2 = _route.sample_baked(s)
		var along: Vector2 = (_route.sample_baked(minf(s + 2.0, total)) - _route.sample_baked(maxf(s - 2.0, 0.0))).normalized()
		# 머리는 길을 똑바로 따르고 뒤로 갈수록 크게 물결친다
		var swing: float = sway * smoothstep(0.0, body_length * 0.3, back) * sin(s / sway_length * TAU - _clock * 9.0)
		at += along.orthogonal() * swing
		if coil_radius > 0.0:
			var angle: float = s / coil_pitch * TAU
			var radius: float = coil_radius * smoothstep(0.0, COIL_CLOSE, total - s)
			at += along.orthogonal() * cos(angle) * radius + along * sin(angle) * radius * COIL_TILT
			depths.append(sin(angle))
		spine.append(at)
		s -= step / stretch
		back += step
	if roars and not spine.is_empty():
		spine[0] += Vector2(FxKit.art_rng.randf_range(-1.0, 1.0), FxKit.art_rng.randf_range(-1.0, 1.0)) * ROAR_SHAKE * jaw
	pose(spine, depths)


func _shed(delta: float) -> void:
	if shed_interval <= 0.0 or _spine.is_empty():
		return
	_shed_left -= delta
	if _shed_left > 0.0:
		return
	_shed_left = shed_interval
	var at: Vector2 = _spine[FxKit.art_rng.randi() % _spine.size()]
	FxField.scales(get_parent(), at, 1, Vector2.DOWN, 240.0, 70.0, girth, 1.3)
	FxField.drops(get_parent(), at, 1, Vector2.UP, 200.0, 90.0, CheongryongFx.BLUE, 0.5, girth)
