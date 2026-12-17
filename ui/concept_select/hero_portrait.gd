class_name HeroPortrait
extends PlayerVisual
## 선택 화면에 크게 서는 주인공. 뼈대와 자세는 게임 속 그림(PlayerVisual)을 그대로 쓰고, 커진 만큼 드러나는 잔선을 더 얹는다.
## 치수는 모두 게임 속 주인공 기준(키 약 40px)이고 확대는 scale로 한다.

const COAT_LINKS: int = 7
const COAT_SEGMENT: float = 3.6
const OBI_LINKS: int = 6
const OBI_SEGMENT: float = 2.6
const LOCK_LINKS: int = 7
const LOCK_SEGMENT: float = 3.0
const LONG_SCARF_LINKS: int = 15
const SWORD_LENGTH: float = 31.0
const SWORD_STEPS: int = 9
## 칼등 쪽으로 휜 정도(px)
const SWORD_BEND: float = 2.2
const BREEZE: Vector2 = Vector2(-104.0, -26.0)
const GUST: float = 46.0
const FALL: Vector2 = Vector2(0.0, 120.0)

## 이 자리에 세울 자세. 시계를 받아 숨 쉬듯 조금씩 움직이는 자세를 돌려준다.
var stance: Callable = BodyPose.idle

var _coat: ClothChain = ClothChain.new(COAT_LINKS, COAT_SEGMENT)
var _obi: ClothChain = ClothChain.new(OBI_LINKS, OBI_SEGMENT)
var _locks: ClothChain = ClothChain.new(LOCK_LINKS, LOCK_SEGMENT)
var _back_waist: Vector2 = Vector2(-3.0, 2.0)


static func stand(host: Node, concept: StringName, new_stance: Callable, size: float, side: float) -> HeroPortrait:
	var hero := HeroPortrait.new()
	hero._look = ConceptLook.of(concept)
	hero.stance = new_stance
	hero.scale = Vector2(size * side, size)
	# 발바닥이 무대의 원점에 닿게 한다
	hero.position = Vector2(0.0, -GROUND_Y * size)
	host.add_child(hero)
	return hero


func _ready() -> void:
	z_index = Z
	_awakened = true
	_scarf = ClothChain.new(LONG_SCARF_LINKS, SCARF_SEGMENT)
	_pose = stance.call(0.0)


func _process(delta: float) -> void:
	_clock += delta
	_pose = stance.call(_clock)
	_swing_cloth(delta)
	queue_redraw()


## 제자리에 서 있으므로 옷자락을 주인공 좌표 안에서 움직인다. 크게 그려도 흔들리는 폭이 몸에 맞는다.
func _swing_cloth(delta: float) -> void:
	var gust: float = sin(_clock * 1.1) * 0.6 + sin(_clock * 2.7 + 1.0) * 0.4
	var wind: Vector2 = BREEZE + Vector2(-GUST * gust, GUST * 0.4 * gust)
	_scarf.step(_neck, wind * 1.25, delta)
	_hair.step(_hair_root, wind + FALL * 0.4, delta)
	_locks.step(_hair_root + Vector2(0.6, 0.8), wind * 0.8 + FALL * 0.7, delta)
	_coat.step(_back_waist, wind * 0.9 + FALL, delta)
	_obi.step(_back_waist + Vector2(0.6, -0.4), wind * 0.8 + FALL * 1.5, delta)


func _local_chain(chain: ClothChain) -> PackedVector2Array:
	return chain.points


func _sink(front_leg: PackedVector2Array, back_leg: PackedVector2Array) -> float:
	return GROUND_Y - HIP.y - maxf(front_leg[1].y, back_leg[1].y)


func _draw() -> void:
	_batch.clear()
	_build(_batch, _pose, _scarf.points, _hair.points)
	# 크게 키워 그리므로 테두리는 화면에서 1px가 되도록 거리를 줄인다
	var offsets: Array[Vector2] = []
	for offset in OUTLINE:
		offsets.append(offset / absf(scale.y))
	_batch.draw_outlined(self, _look.rim_awake, offsets)


# --- 커진 만큼 더 그리는 것 ---

func _build(shape: ShapeBatch, pose: BodyPose, scarf: PackedVector2Array, hair: PackedVector2Array) -> void:
	_add_cloth(shape, _coat.points, 5.0, 11.0, _look.lining, 0.9)
	_add_cloth(shape, _coat.points, 5.0, 10.0, _look.robe_shade, 0.0)
	super(shape, pose, scarf, hair)


## 끝이 넓게 퍼지는 천 자락. drop만큼 내려 깔면 겉감 아래로 안감이 비친다.
func _add_cloth(shape: ShapeBatch, line: PackedVector2Array, from_width: float, to_width: float, tint: Color, drop: float) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	var moved := PackedVector2Array()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		moved.append(line[i] + Vector2(0.0, drop))
		widths.append(lerpf(from_width, to_width, k) * (1.0 if i < line.size() - 1 else 0.72))
		tints.append(tint.lerp(tint.lightened(0.10), k))
	shape.strip(moved, widths, tints)


func _add_hair_tail(shape: ShapeBatch, line: PackedVector2Array) -> void:
	_add_lock(shape, _locks.points, 3.4, HAIR)
	super(shape, line)
	_add_lock(shape, _shifted(line, Vector2(0.4, -0.7)), 1.1, HAIR_LIT)
	_add_lock(shape, _shifted(_locks.points, Vector2(0.2, -0.9)), 0.7, HAIR_LIT.lerp(HAIR, 0.3))
	shape.limb(line[0] + Vector2(0.2, -1.5), line[0] + Vector2(-0.6, 1.5), 1.5, 1.5, _look.sash)


func _add_lock(shape: ShapeBatch, line: PackedVector2Array, width: float, tint: Color) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		widths.append(width * (1.0 - k * k))
		tints.append(tint)
	shape.strip(line, widths, tints)


func _shifted(line: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * line


func _add_skirt(shape: ShapeBatch, hip: Vector2, front_leg: PackedVector2Array, back_leg: PackedVector2Array, hem: float, up: Vector2, front: Vector2) -> void:
	super(shape, hip, front_leg, back_leg, hem, up, front)
	var waist: Vector2 = hip + up * 1.6
	var front_low: Vector2 = hip + front_leg[0].lerp(front_leg[1], 0.40) + Vector2(2.0, 0.2)
	var back_low: Vector2 = hip + back_leg[0].lerp(back_leg[1], 0.40) + Vector2(-2.4 - hem * 4.6, 0.2 - hem * 2.2)
	# 아랫단 주름. 허리에서 한 점으로 모인다.
	for i in 5:
		var k: float = (i + 0.5) / 5.0
		var low: Vector2 = front_low.lerp(back_low, k) + Vector2(0.0, 1.1 * sin(k * PI))
		var tint: Color = _look.robe_lit if i % 2 == 0 else _look.robe_shade
		shape.limb(waist + front * lerpf(2.8, -2.8, k), low, 0.25, 0.75, tint)


func _add_torso(shape: ShapeBatch, hip: Vector2, neck: Vector2, up: Vector2, front: Vector2) -> void:
	_back_waist = hip + up * 2.4 - front * 3.0
	_add_scabbard(shape, hip, up, front)
	super(shape, hip, neck, up, front)
	var waist: Vector2 = hip + up * 2.0
	# 여민 깃과 가슴의 주름
	shape.limb(neck - front * 1.4 - up * 1.6, waist + front * 0.2 + up * 1.4, 0.9, 0.6, _look.robe_shade)
	shape.limb(neck + front * 2.2 - up * 2.2, waist + front * 1.6 + up * 1.2, 0.4, 0.9, _look.robe_lit.lightened(0.10))
	shape.limb(neck - front * 3.2 - up * 3.8, waist - front * 2.0 + up * 1.4, 0.35, 0.7, _look.robe_shade)
	# 허리띠의 결과 매듭
	shape.limb(waist - front * 3.5 + up * 0.5, waist + front * 3.5 + up * 0.5, 0.5, 0.5, _look.sash.lightened(0.28))
	shape.limb(waist - front * 3.5 - up * 1.5, waist + front * 3.5 - up * 1.5, 0.45, 0.45, _look.lining.darkened(0.25))
	_add_cloth(shape, _obi.points, 1.5, 2.3, _look.lining, 0.7)
	_add_cloth(shape, _obi.points, 1.5, 2.2, _look.sash, 0.0)
	shape.disc(_back_waist + up * 0.2, 1.7, _look.sash, 8)
	_add_wrap(shape, neck, up, front)


## 목에 겹겹이 두른 목도리. 턱을 덮어 눈매만 남긴다.
func _add_wrap(shape: ShapeBatch, neck: Vector2, up: Vector2, front: Vector2) -> void:
	for i in 3:
		var lift: float = -1.5 + i * 1.5
		var tint: Color = _look.scarf.darkened(0.30 - i * 0.12)
		shape.limb(neck - front * (4.1 - i * 0.3) + up * (lift + 0.3), neck + front * (4.2 - i * 0.2) + up * (lift - 0.4), 2.2, 2.0, tint)
		shape.limb(neck - front * 3.4 + up * (lift + 0.9), neck + front * 3.2 + up * (lift + 0.3), 0.4, 0.4, _look.scarf.lightened(0.22 - i * 0.04))


func _add_scabbard(shape: ShapeBatch, hip: Vector2, up: Vector2, front: Vector2) -> void:
	var mouth: Vector2 = hip + up * 2.2 + front * 2.6
	var tail: Vector2 = mouth - front * 24.0 - up * 7.5
	shape.limb(mouth, tail, 2.0, 1.5, _look.hilt.darkened(0.45))
	shape.limb(mouth - up * -0.5, tail - up * -0.4, 0.5, 0.3, _look.hilt.lightened(0.18))
	shape.limb(mouth.lerp(tail, 0.30), mouth.lerp(tail, 0.36), 2.5, 2.5, _look.sash)
	shape.limb(mouth.lerp(tail, 0.96), tail, 2.1, 1.9, _look.sash.darkened(0.2))


func _add_head(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	shape.disc(head, 4.4, HAIR, 20)
	# 이마에서 턱까지의 옆얼굴. 아래쪽은 목도리가 덮는다.
	shape.convex(PackedVector2Array([
		head + front * 3.5 + up * 1.6, head + front * 4.1 + up * 0.2, head + front * 4.6 - up * 0.9, head + front * 3.7 - up * 1.7,
		head + front * 3.2 - up * 3.2, head + front * 1.0 - up * 3.6, head - front * 0.2 - up * 0.4, head + front * 1.2 + up * 1.6,
	]), SKIN)
	shape.convex(PackedVector2Array([head + front * 1.6 - up * 0.6, head + front * 3.3 - up * 1.9, head + front * 3.1 - up * 3.3, head + front * 0.8 - up * 3.6, head - front * 0.2 - up * 0.6]), SKIN.darkened(0.30))
	_add_eye(shape, head, up, front)
	_add_bangs(shape, head, up, front)


## 가늘게 치켜뜬 눈과 눈꼬리에서 새는 빛
func _add_eye(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	var inner: Vector2 = head + front * 3.5 - up * 0.45
	var outer: Vector2 = head + front * 1.5 + up * 0.35
	shape.limb(inner + up * 0.55, outer + up * 0.75, 0.7, 0.5, HAIR)
	shape.limb(inner, outer, 1.0, 0.5, _look.eye_awake)
	shape.limb(inner, inner.lerp(outer, 0.5), 0.45, 0.3, Color.WHITE)
	shape.limb(outer, outer - front * 3.4 + up * 0.9, 0.5, 0.05, Color(_look.eye_awake, 0.75))


func _add_bangs(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	var sway: float = sin(_clock * 2.3) * 0.25
	shape.convex(PackedVector2Array([head - front * 4.0 + up * 1.8, head - front * 2.2 + up * 4.3, head + front * 0.8 + up * 4.9, head + front * 3.2 + up * 3.6, head + front * 4.0 + up * 1.9, head + front * 1.2 + up * 1.5]), HAIR)
	for lock: Vector4 in [Vector4(3.9, 2.2, 4.5, -0.2), Vector4(3.0, 2.6, 3.0, 0.2), Vector4(1.8, 2.6, 1.3, -0.4), Vector4(0.6, 2.4, 0.5, -2.6)]:
		var root: Vector2 = head + front * lock.x + up * lock.y
		var tip: Vector2 = head + front * (lock.z + sway) + up * lock.w
		shape.limb(root, tip, 1.5, 0.1, HAIR)
	shape.limb(head - front * 2.8 + up * 3.5, head + front * 1.8 + up * 4.2, 0.9, 0.5, HAIR_LIT)
	shape.limb(head - front * 3.6 + up * 1.8, head - front * 1.0 + up * 3.0, 0.5, 0.3, HAIR_LIT.lerp(HAIR, 0.35))
	# 뒤통수에서 뻗친 짧은 머리칼
	for i in 3:
		var from: Vector2 = head - front * (3.2 - i * 0.5) + up * (1.6 - i * 1.7)
		shape.limb(from, from - front * (2.6 + sway) - up * (0.2 + i * 0.7), 1.6, 0.1, HAIR)


## 넓은 소맷자락이 팔뚝 아래로 늘어진다.
func _add_arm(shape: ShapeBatch, shoulder: Vector2, reach: Vector2, tint: Color, is_front: bool, cutting: float) -> void:
	var hand: Vector2 = shoulder + reach
	var along: Vector2 = reach.normalized()
	var hang: Vector2 = Vector2(-0.18 + sin(_clock * 1.9) * 0.10, 1.0)
	var elbow: Vector2 = shoulder + reach * 0.42
	var cuff: Vector2 = shoulder + reach * 0.84
	shape.convex(PackedVector2Array([elbow, cuff, cuff + hang * 5.6, elbow + hang * 3.4]), _look.lining)
	shape.convex(PackedVector2Array([elbow, cuff - along * 0.3, cuff - along * 0.5 + hang * 4.9, elbow + hang * 2.8]), tint.darkened(0.16))
	super(shape, shoulder, reach, tint, is_front, cutting)
	shape.limb(shoulder + Vector2(0.0, -0.9), cuff + Vector2(0.0, -1.5), 0.5, 0.7, tint.lightened(0.12))
	shape.limb(cuff + hang * 1.0, cuff - along * 1.6 + hang * 4.4, 0.3, 0.5, tint.lightened(0.07))
	# 칼자루를 감아쥔 손가락
	for i in 3:
		var knuckle: Vector2 = hand + along * 0.5 + along.orthogonal() * (i - 1) * 0.95
		shape.limb(knuckle - along * 0.2, knuckle + along * 1.0, 0.8, 0.6, SKIN.darkened(0.06 + 0.08 * i))


## 살짝 휜 외날 칼. 날 쪽은 희게 빛나고 칼등은 어둡다.
func _add_sword(shape: ShapeBatch, hand: Vector2, angle: float) -> void:
	var along := Vector2.from_angle(angle)
	var side: Vector2 = along.orthogonal()
	var guard: Vector2 = hand + along * 2.6
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var steel := PackedColorArray()
	var edge := PackedVector2Array()
	var edge_widths := PackedFloat32Array()
	var bright := PackedColorArray()
	for i in SWORD_STEPS:
		var k: float = float(i) / (SWORD_STEPS - 1)
		var at: Vector2 = guard + along * SWORD_LENGTH * k - side * SWORD_BEND * k * k
		line.append(at)
		widths.append(1.9 * (1.0 - pow(k, 9.0)) + 0.05)
		steel.append(STEEL.darkened(0.48 - 0.16 * k))
		edge.append(at + side * 0.42)
		edge_widths.append(0.85 * (1.0 - pow(k, 9.0)) + 0.05)
		bright.append(STEEL.lerp(Color.WHITE, 0.5 + 0.5 * k))
	shape.strip(line, widths, steel)
	shape.strip(edge, edge_widths, bright)
	shape.limb(hand - along * 6.2, guard, 1.7, 1.9, _look.hilt)
	# 자루를 감은 끈
	for i in 4:
		var wrap: Vector2 = hand - along * (5.2 - i * 1.9)
		shape.limb(wrap - side * 0.8, wrap + along * 0.9 + side * 0.8, 0.45, 0.45, _look.sash.darkened(0.1))
	shape.limb(guard - side * 2.6, guard + side * 2.6, 1.1, 1.1, _look.sash)
	shape.limb(guard - side * 2.0 + along * 0.3, guard + side * 2.0 + along * 0.3, 0.4, 0.4, _look.sash.lightened(0.45))
