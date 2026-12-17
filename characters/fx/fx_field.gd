class_name FxField
extends Node2D
## 불꽃, 불씨, 먹방울, 단풍잎, 파편, 물방울, 비늘을 한 노드에서 한꺼번에 굴리고 그린다.
## 조각마다 노드를 만들지 않아 R과 5연속 Q가 겹쳐도 가볍다. (GDD 10장: 이펙트가 겹치는 구간의 성능)

enum Kind { SPARK, EMBER, SHARD, INK, LEAF, MOTE, DROP, MIST, SCALE, CHIP }

const MAX_PARTICLES: int = 420
const DECORATION_LIMIT: int = 350
var dropped := 0
## 불티는 주인공(7)보다 뒤. 도착한 자리에서 터진 불티가 몸을 하얗게 덮지 않게 한다.
const Z_GLOW: int = 6
const Z_SOLID: int = 7
const NAME_GLOW: StringName = &"FxFieldGlow"
const NAME_SOLID: StringName = &"FxFieldSolid"

## 불꽃 꼬리 길이 = 속도 × 이 시간(초)
const SPARK_STRETCH: float = 0.045
const SPARK_MIN_LENGTH: float = 3.0
const LEAF_HALF: float = 4.5
const SCALE_HALF: float = 3.5
## 물방울 꼬리 길이 = 속도 × 이 시간(초)
const DROP_STRETCH: float = 0.020
const DROP_LIGHT: Color = Color(0.90, 1.0, 1.0)

## 종류별 중력(px/s²)과 공기 저항(1/s)
const GRAVITY: Array[float] = [240.0, -26.0, 190.0, 420.0, 34.0, 0.0, 640.0, -18.0, 52.0, 560.0]
const DRAG: Array[float] = [4.2, 1.6, 2.4, 1.2, 2.2, 0.0, 0.9, 2.8, 1.9, 0.8]

var _kind: PackedInt32Array = PackedInt32Array()
var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _rot: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _color: PackedColorArray = PackedColorArray()
## 막 튀었을 때의 흰빛. 혈월은 따뜻하고 청룡은 차갑다.
var _hot: Color = Color.WHITE
## MOTE(빨려 드는 빛)가 향하는 곳
var _goal: PackedVector2Array = PackedVector2Array()


# --- 뿌리기 ---

## 타격 불꽃. direction 쪽으로 spread_deg 안에서 튄다.
static func sparks(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, color: Color, life: float = 0.32) -> void:
	var field: FxField = _layer(host, true)
	for i in count:
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.35, 1.0)
		field._add(Kind.SPARK, at, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(1.0, 2.0), color)


## 천천히 떠오르는 불씨. radius 안에서 생긴다.
static func embers(host: Node, at: Vector2, count: int, radius: float, speed: float, color: Color, life: float = 0.9) -> void:
	var field: FxField = _layer(host, true)
	for i in count:
		var offset: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * sqrt(FxKit.art_rng.randf())
		var velocity: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * speed * FxKit.art_rng.randf_range(0.3, 1.0)
		field._add(Kind.EMBER, at + offset, velocity, life * FxKit.art_rng.randf_range(0.5, 1.0), FxKit.art_rng.randf_range(1.0, 2.2), color)


## 유리처럼 깨지는 달 조각
static func shards(host: Node, at: Vector2, count: int, speed: float, color: Color, life: float = 0.55, direction: Vector2 = Vector2.RIGHT, spread_deg: float = 360.0) -> void:
	var field: FxField = _layer(host, true)
	for i in count:
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.4, 1.0)
		field._add(Kind.SHARD, at, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(2.5, 6.0), color)


## 먹방울. 검정 바탕이 있어야 붉은빛이 산다. (GDD 10장: 혈월의 색은 검정 + 빨강)
static func ink(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, color: Color, life: float = 0.5) -> void:
	var field: FxField = _layer(host, false)
	for i in count:
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.3, 1.0)
		field._add(Kind.INK, at, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(1.2, 3.2), color)


## 흩날리는 단풍잎
static func leaves(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, radius: float = 4.0, life: float = 1.1) -> void:
	var field: FxField = _layer(host, false)
	for i in count:
		var offset: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * FxKit.art_rng.randf()
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.35, 1.0)
		var tint: Color = Color(0.62, 0.03, 0.07).lerp(Color(1.0, 0.32, 0.2), FxKit.art_rng.randf())
		field._add(Kind.LEAF, at + offset, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(0.55, 0.95), tint)


## 튀어 오르는 물방울. 포물선을 그리며 떨어지고 빠를수록 길게 늘어난다.
static func drops(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, color: Color, life: float = 0.6, radius: float = 3.0) -> void:
	var field: FxField = _layer(host, false)
	for i in count:
		var offset: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * FxKit.art_rng.randf()
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.3, 1.0)
		field._add(Kind.DROP, at + offset, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(0.8, 2.2), color)


## 물안개. 커지면서 옅어진다.
static func mist(host: Node, at: Vector2, count: int, radius: float, speed: float, color: Color, life: float = 0.8, size: float = 13.0) -> void:
	var field: FxField = _layer(host, true)
	for i in count:
		var offset: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * sqrt(FxKit.art_rng.randf())
		var velocity: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * speed * FxKit.art_rng.randf_range(0.3, 1.0)
		field._add(Kind.MIST, at + offset, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), size * FxKit.art_rng.randf_range(0.6, 1.2), color)


## 용의 몸에서 떨어져 반짝이며 흩날리는 비늘
static func scales(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, radius: float = 4.0, life: float = 1.2) -> void:
	var field: FxField = _layer(host, false)
	for i in count:
		var offset: Vector2 = Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * FxKit.art_rng.randf()
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.35, 1.0)
		var tint: Color = Color(0.04, 0.44, 0.86).lerp(Color(0.34, 0.98, 0.74), FxKit.art_rng.randf())
		field._add(Kind.SCALE, at + offset, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(0.5, 0.95), tint)


## 깨진 항아리나 무너진 벽의 조각. 제 색 그대로 빙글 돌며 떨어진다.
static func chips(host: Node, at: Vector2, count: int, direction: Vector2, spread_deg: float, speed: float, color: Color, life: float = 0.7) -> void:
	var field: FxField = _layer(host, false)
	for i in count:
		var velocity: Vector2 = _cone(direction, spread_deg) * speed * FxKit.art_rng.randf_range(0.35, 1.0)
		field._add(Kind.CHIP, at, velocity, life * FxKit.art_rng.randf_range(0.6, 1.0), FxKit.art_rng.randf_range(1.5, 3.5), color.darkened(FxKit.art_rng.randf() * 0.25))


## 바깥에서 한 점으로 빨려 드는 빛 (폭발 직전의 숨 고르기)
static func gather(host: Node, at: Vector2, count: int, radius: float, color: Color, life: float = 0.3) -> void:
	var field: FxField = _layer(host, true)
	for i in count:
		var from: Vector2 = at + Vector2.from_angle(FxKit.art_rng.randf() * TAU) * radius * FxKit.art_rng.randf_range(0.6, 1.0)
		field._add(Kind.MOTE, from, Vector2.ZERO, life * FxKit.art_rng.randf_range(0.7, 1.0), FxKit.art_rng.randf_range(1.0, 2.0), color, at)


static func _cone(direction: Vector2, spread_deg: float) -> Vector2:
	return direction.rotated(deg_to_rad(FxKit.art_rng.randf_range(-spread_deg, spread_deg) * 0.5)).normalized()


## 빛나는 조각과 어두운 조각은 겹치는 방식이 달라 층을 둘로 나눈다. 방마다 하나씩만 만든다.
static func _layer(host: Node, glowing: bool) -> FxField:
	var node_name: StringName = NAME_GLOW if glowing else NAME_SOLID
	var field: FxField = host.get_node_or_null(NodePath(node_name)) as FxField
	if field == null:
		field = FxField.new()
		field.name = node_name
		# 조각 위치를 월드 좌표로 그대로 쓰려고 부모의 이동과 떼어 놓는다
		field.top_level = true
		field.z_index = Z_GLOW if glowing else Z_SOLID
		field.material = FxKit.additive() if glowing else FxKit.unshaded()
		host.add_child(field)
	return field


func _add(kind: Kind, at: Vector2, velocity: Vector2, life: float, size: float, color: Color, goal: Vector2 = Vector2.ZERO) -> void:
	# 장식이 먼저 찬 경우에도 새 접촉의 불꽃·파편 몫은 남긴다.
	if _pos.size() >= MAX_PARTICLES or (_pos.size() >= DECORATION_LIMIT and kind in [Kind.MIST, Kind.EMBER, Kind.MOTE, Kind.LEAF, Kind.SCALE]):
		dropped += 1
		return
	_kind.append(kind)
	_pos.append(at)
	_vel.append(velocity)
	_age.append(0.0)
	_life.append(life)
	_size.append(size)
	_rot.append(FxKit.art_rng.randf() * TAU)
	_spin.append(FxKit.art_rng.randf_range(-9.0, 9.0))
	_color.append(color)
	_goal.append(goal)


# --- 움직임 ---

func _process(delta: float) -> void:
	if _pos.is_empty():
		return
	var i: int = 0
	while i < _pos.size():
		_age[i] += delta
		if _age[i] >= _life[i]:
			_remove(i)
			continue
		_step(i, delta)
		i += 1
	queue_redraw()


func _step(i: int, delta: float) -> void:
	var kind: int = _kind[i]
	if kind == Kind.MOTE:
		# 끝으로 갈수록 빨라져 빨려 드는 느낌을 낸다
		var k: float = _age[i] / _life[i]
		_vel[i] = (_goal[i] - _pos[i]) * (2.0 + 16.0 * k * k)
	else:
		var velocity: Vector2 = _vel[i] * exp(-DRAG[kind] * delta)
		velocity.y += GRAVITY[kind] * delta
		if kind == Kind.EMBER or kind == Kind.LEAF or kind == Kind.SCALE:
			velocity.x += sin(_age[i] * 6.0 + _rot[i]) * 46.0 * delta
		_vel[i] = velocity
	_pos[i] += _vel[i] * delta
	if kind == Kind.LEAF or kind == Kind.SHARD or kind == Kind.SCALE or kind == Kind.CHIP:
		_rot[i] += _spin[i] * delta


## 순서가 중요하지 않으므로 맨 끝 조각을 빈자리에 옮겨 담는다. 배열을 당기는 것보다 빠르다.
func _remove(i: int) -> void:
	var last: int = _pos.size() - 1
	_kind[i] = _kind[last]
	_pos[i] = _pos[last]
	_vel[i] = _vel[last]
	_age[i] = _age[last]
	_life[i] = _life[last]
	_size[i] = _size[last]
	_rot[i] = _rot[last]
	_spin[i] = _spin[last]
	_color[i] = _color[last]
	_goal[i] = _goal[last]
	_kind.resize(last)
	_pos.resize(last)
	_vel.resize(last)
	_age.resize(last)
	_life.resize(last)
	_size.resize(last)
	_rot.resize(last)
	_spin.resize(last)
	_color.resize(last)
	_goal.resize(last)


# --- 그리기 ---

func _draw() -> void:
	_hot = ConceptLook.current().spark_hot
	for i in _pos.size():
		var k: float = _age[i] / _life[i]
		match _kind[i]:
			Kind.SPARK: _draw_spark(i, k)
			Kind.EMBER: _draw_ember(i, k)
			Kind.SHARD: _draw_shard(i, k)
			Kind.INK: _draw_ink(i, k)
			Kind.LEAF: _draw_leaf(i, k)
			Kind.MOTE: _draw_mote(i, k)
			Kind.DROP: _draw_drop(i, k)
			Kind.MIST: _draw_mist(i, k)
			Kind.SCALE: _draw_scale(i, k)
			Kind.CHIP: _draw_chip(i, k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 모난 조각. 끝 무렵에만 옅어져 단단해 보인다.
func _draw_chip(i: int, k: float) -> void:
	var axis: Vector2 = Vector2.from_angle(_rot[i]) * _size[i]
	var side: Vector2 = axis.orthogonal() * 0.6
	var tint: Color = _color[i]
	tint.a = 1.0 - maxf(k - 0.7, 0.0) / 0.3
	draw_primitive(PackedVector2Array([_pos[i] + axis, _pos[i] + side, _pos[i] - axis * 0.8, _pos[i] - side * 0.7]), PackedColorArray([tint, tint, tint, tint]), PackedVector2Array())


## 빠를수록 길고, 하얗게 달아올랐다가 제 색으로 식는다.
func _draw_spark(i: int, k: float) -> void:
	var heat: Color = _hot.lerp(_color[i], minf(k * 2.2, 1.0))
	heat.a = 1.0 - k * k
	var tail: Vector2 = _vel[i] * SPARK_STRETCH * (1.0 - k * 0.5)
	if tail.length() < SPARK_MIN_LENGTH:
		tail = tail.normalized() * SPARK_MIN_LENGTH
	draw_line(_pos[i], _pos[i] - tail, heat, 2.0 if _size[i] > 1.6 and k < 0.45 else -1.0)


func _draw_ember(i: int, k: float) -> void:
	var flicker: float = 0.65 + 0.35 * sin(_age[i] * 24.0 + _rot[i] * 7.0)
	var heat: Color = _hot.lerp(_color[i], minf(k * 1.8, 1.0))
	heat.a = (1.0 - k) * flicker
	var side: float = 2.0 if _size[i] > 1.6 and k < 0.6 else 1.0
	draw_rect(Rect2(_pos[i].floor(), Vector2(side, side)), heat)


func _draw_shard(i: int, k: float) -> void:
	var length: float = _size[i] * (1.0 - k * 0.6)
	var axis: Vector2 = Vector2.from_angle(_rot[i]) * length
	var side: Vector2 = axis.orthogonal() * 0.32
	var heat: Color = _hot.lerp(_color[i], minf(k * 2.0, 1.0))
	heat.a = 1.0 - k * k
	draw_primitive(PackedVector2Array([_pos[i] + axis, _pos[i] + side, _pos[i] - axis * 0.7]), PackedColorArray([heat, heat, heat]), PackedVector2Array())


func _draw_ink(i: int, k: float) -> void:
	var side: float = maxf(roundf(_size[i] * (1.0 - k)), 1.0)
	var stain: Color = _color[i]
	stain.a *= 1.0 - k * k * k
	draw_rect(Rect2((_pos[i] - Vector2.ONE * side * 0.5).floor(), Vector2(side, side)), stain)


## 잎이 뒤집히며 떨어지는 것처럼 한쪽 폭을 줄였다 늘린다.
func _draw_leaf(i: int, k: float) -> void:
	var flip: float = cos(_age[i] * 7.0 + _rot[i] * 3.0)
	var fade: Color = _color[i].darkened(0.35 * (1.0 - absf(flip)))
	fade.a = 1.0 - smoothstep(0.7, 1.0, k)
	draw_set_transform(_pos[i], _rot[i], Vector2(maxf(absf(flip), 0.25), 1.0) * _size[i])
	draw_texture(FxKit.leaf(), -Vector2.ONE * LEAF_HALF, fade)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 앞머리가 밝고 꼬리가 제 색으로 가라앉는 물방울
func _draw_drop(i: int, k: float) -> void:
	var tint: Color = _color[i]
	tint.a *= 1.0 - k * k * k
	var tail: Vector2 = _vel[i] * DROP_STRETCH
	var wide: float = 2.0 if _size[i] > 1.5 and k < 0.6 else -1.0
	if tail.length() > 1.5:
		draw_line(_pos[i], _pos[i] - tail, tint, wide)
	var side: float = 2.0 if _size[i] > 1.5 else 1.0
	draw_rect(Rect2((_pos[i] - Vector2.ONE * side * 0.5).floor(), Vector2(side, side)), Color(DROP_LIGHT, tint.a))


func _draw_mist(i: int, k: float) -> void:
	var tint: Color = _color[i]
	tint.a *= sin(minf(k * 1.6 + 0.2, 1.0) * PI * 0.5) * (1.0 - k) * (1.0 - k)
	FxKit.draw_glow(self, _pos[i], _size[i] * (0.7 + 0.9 * k), tint)


## 뒤집힐 때마다 한 번씩 하얗게 반짝인다.
func _draw_scale(i: int, k: float) -> void:
	var flip: float = cos(_age[i] * 9.0 + _rot[i] * 3.0)
	var tint: Color = _color[i].lerp(DROP_LIGHT, pow(absf(flip), 6.0) * 0.85).darkened(0.35 * (1.0 - absf(flip)))
	tint.a = 1.0 - smoothstep(0.65, 1.0, k)
	draw_set_transform(_pos[i], _rot[i], Vector2(maxf(absf(flip), 0.22), 1.0) * _size[i])
	draw_texture(FxKit.dragon_scale(), -Vector2.ONE * SCALE_HALF, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_mote(i: int, k: float) -> void:
	var glow: Color = _color[i].lerp(_hot, k)
	glow.a = smoothstep(0.0, 0.3, k)
	draw_line(_pos[i], _pos[i] - _vel[i] * 0.03, glow, -1.0)
