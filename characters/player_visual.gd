class_name PlayerVisual
extends Node2D
## 임시 주인공 그림. 캐릭터 스프라이트가 생기기 전까지 코드로 그린 실루엣이 자세를 잡는다.
## 플레이어의 상태를 읽기만 하므로 판정과 조작에는 영향이 없다. 스프라이트가 생기면 이 노드만 갈아 끼우면 된다.

const ROBE: Color = Color(0.105, 0.085, 0.140)
const ROBE_LIT: Color = Color(0.205, 0.165, 0.255)
const ROBE_SHADE: Color = Color(0.060, 0.048, 0.085)
const LINING: Color = Color(0.66, 0.05, 0.10)
const SASH: Color = Color(0.92, 0.11, 0.15)
const SCARF: Color = Color(1.0, 0.16, 0.17)
const SCARF_END: Color = Color(0.46, 0.02, 0.07)
const SKIN: Color = Color(0.98, 0.84, 0.76)
const HAIR: Color = Color(0.085, 0.060, 0.105)
const HAIR_LIT: Color = Color(0.24, 0.19, 0.30)
const STEEL: Color = Color(0.86, 0.88, 1.0)
const HILT: Color = Color(0.40, 0.05, 0.08)
const RIM: Color = Color(0.50, 0.46, 0.68)
const RIM_AWAKE: Color = Color(1.0, 0.16, 0.16)
const EYE: Color = Color(0.20, 0.05, 0.10)
const EYE_AWAKE: Color = Color(1.0, 0.25, 0.20)

## 폭발과 번짐(6)보다 앞, 칼날(8)보다 뒤. 붉은 빛 속에서도 주인공의 검은 윤곽이 남아야 어디 있는지 놓치지 않는다.
const Z: int = 7
## 붉은 빛이 강할 때 몸에 곱하는 색. 옷은 검은 그림자로 가라앉고 테두리만 빛을 받아 붉게 선다.
const BACKLIT: Color = Color(0.32, 0.30, 0.38)

const HIP: Vector2 = Vector2(0.0, 4.0)
const THIGH: float = 8.2
const SHIN: float = 8.0
const TORSO: float = 12.5
const GROUND_Y: float = 20.0
const BLADE_LENGTH: float = 27.0

const SCARF_LINKS: int = 10
const SCARF_SEGMENT: float = 3.7
const HAIR_LINKS: int = 6
const HAIR_SEGMENT: float = 2.7

const BLEND_RATE: float = 20.0
const SNAP_RATE: float = 60.0
const RUN_THRESHOLD: float = 14.0
## 걸음 한 바퀴에 나아가는 거리(px). 발이 미끄러져 보이지 않게 속도와 맞춘다.
const STRIDE_LENGTH: float = 62.0
const WIND: Vector2 = Vector2(-120.0, 46.0)
## 휘두르는 박자. 검기 셰이더(slash.gdshader)의 머리도 같은 값으로 나간다.
const SWING_POWER: float = 1.8

var _player: Player
var _pose: BodyPose = BodyPose.idle(0.0)
var _held: BodyPose
var _held_left: float = 0.0
var _clock: float = 0.0
var _run_phase: float = 0.0
var _awakened: bool = false
var _silhouetted: bool = false
var _scarf: ClothChain = ClothChain.new(SCARF_LINKS, SCARF_SEGMENT)
var _hair: ClothChain = ClothChain.new(HAIR_LINKS, HAIR_SEGMENT)
var _batch: ShapeBatch = ShapeBatch.new()
var _rim: ShapeBatch = ShapeBatch.new()
## 마지막으로 세운 자세의 관절 위치 (끈을 매다는 자리)
var _neck: Vector2 = Vector2(0.0, -9.0)
var _hair_root: Vector2 = Vector2(-4.0, -15.0)


func _ready() -> void:
	_player = get_parent() as Player
	z_index = Z
	add_to_group(ScreenFx.SILHOUETTE_GROUP)


# --- 바깥에서 부르는 함수 ---

## 기술을 쓰는 동안 잠깐 정해진 자세로 고정한다.
func hold(pose: BodyPose, time: float) -> void:
	_held = pose
	_held_left = time
	_pose = BodyPose.between(_pose, pose, 1.0)


func release() -> void:
	_held_left = 0.0


func set_awakened(active: bool) -> void:
	_awakened = active


## 반전 컷 동안 검은 그림자로 선다. (ScreenFx가 부른다)
func set_silhouette(active: bool) -> void:
	_silhouetted = active
	_apply_light()


## 지금 모습(또는 정해 준 자세)을 본뜬 그림 묶음. 잔영이 이것을 받아 그린다.
func snapshot(pose: BodyPose = null) -> ShapeBatch:
	var shape := ShapeBatch.new()
	if pose == null:
		_build(shape, _pose, _local_chain(_scarf), _local_chain(_hair))
	else:
		_build(shape, pose, _streaming(Vector2(-1.0, -9.0), SCARF_LINKS, SCARF_SEGMENT), _streaming(Vector2(1.0, -15.0), HAIR_LINKS, HAIR_SEGMENT))
	return shape


# --- 자세 고르기 ---

func _process(delta: float) -> void:
	_clock += delta
	_held_left = maxf(_held_left - delta, 0.0)
	_run_phase += absf(_player.velocity.x) * delta / STRIDE_LENGTH * TAU
	var rate: float = SNAP_RATE if _is_snappy() else BLEND_RATE
	_pose.blend(_target_pose(), 1.0 - exp(-rate * delta))
	_swing_cloth(delta)
	_apply_light()
	queue_redraw()


## 후처리 조명이 옷까지 붉게 물들이면 주인공이 빛에 묻힌다. 빛이 셀수록 몸을 눌러 윤곽을 남긴다.
func _apply_light() -> void:
	if _silhouetted:
		self_modulate = ScreenFx.SILHOUETTE_BOOST
		return
	self_modulate = Color.WHITE.lerp(BACKLIT, minf(FxLight.level_at(get_tree(), global_position), 1.0))


func _is_snappy() -> bool:
	return _held_left > 0.0 or _player.state == Player.State.ATTACK or _player.state == Player.State.DASH


func _target_pose() -> BodyPose:
	if _held_left > 0.0:
		return _held
	match _player.state:
		Player.State.ATTACK:
			return BodyPose.slash(_player.attack_index(), _swing_curve(_player.attack_swing()))
		Player.State.DASH:
			return BodyPose.dash()
		Player.State.AIR:
			return BodyPose.rise() if _player.velocity.y < 0.0 else BodyPose.fall()
	if absf(_player.velocity.x) > RUN_THRESHOLD:
		return BodyPose.run(_run_phase)
	return BodyPose.idle(_clock)


## 치켜든 채 한 박자 머물다가 판정 직전에 확 휘두른다.
func _swing_curve(t: float) -> float:
	return pow(clampf(t, 0.0, 1.0), SWING_POWER)


func _swing_cloth(delta: float) -> void:
	var wind := Vector2(WIND.x * signf(scale.x), WIND.y + sin(_clock * 1.3) * 24.0)
	if _awakened:
		# 각성 중에는 아래에서 치솟는 기운에 옷자락이 떠오른다
		wind.y -= 150.0
	_scarf.step(to_global(_neck), wind, delta)
	_hair.step(to_global(_hair_root), wind * 0.7 + Vector2(0.0, 120.0), delta)


# --- 그리기 ---

func _draw() -> void:
	_batch.clear()
	_build(_batch, _pose, _local_chain(_scarf), _local_chain(_hair))
	_draw_rim()
	_batch.draw(self)


## 어두운 배경에 묻히지 않도록 달빛 테두리를 두른다.
func _draw_rim() -> void:
	_rim.points = _batch.points
	_rim.indices = _batch.indices
	_rim.colors.resize(_batch.colors.size())
	_rim.colors.fill(RIM_AWAKE if _awakened else RIM)
	for offset: Vector2 in [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
		draw_set_transform(offset)
		_rim.draw(self)
	draw_set_transform(Vector2.ZERO)


func _local_chain(chain: ClothChain) -> PackedVector2Array:
	var inverse: Transform2D = global_transform.affine_inverse()
	return inverse * chain.points


## 잔영용으로 뒤로 곧게 나부끼는 끈 모양
func _streaming(from: Vector2, count: int, segment: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in count:
		line.append(from + Vector2(-segment * i, sin(i * 0.8) * 0.5 * i * 0.6))
	return line


func _build(shape: ShapeBatch, pose: BodyPose, scarf: PackedVector2Array, hair: PackedVector2Array) -> void:
	var up := Vector2(sin(pose.lean), -cos(pose.lean))
	var front := Vector2(cos(pose.lean), sin(pose.lean))
	var front_leg: PackedVector2Array = _leg(pose.front_leg)
	var back_leg: PackedVector2Array = _leg(pose.back_leg)
	var hip: Vector2 = HIP + Vector2(0.0, _sink(front_leg, back_leg))
	var neck: Vector2 = hip + up * TORSO
	var head: Vector2 = neck + up * 5.0 + front * 1.2
	if shape == _batch:
		_neck = neck - front * 1.0
		_hair_root = head - front * 3.6 + up * 2.0
	_add_scarf_tails(shape, scarf, neck - front)
	_add_arm(shape, neck - up * 2.0 - front * 1.5, pose.back_hand, ROBE_SHADE)
	_add_leg(shape, back_leg, hip, ROBE_SHADE)
	_add_hair_tail(shape, hair)
	_add_leg(shape, front_leg, hip, ROBE)
	_add_skirt(shape, hip, front_leg, back_leg, pose.hem, up, front)
	_add_torso(shape, hip, neck, up, front)
	_add_head(shape, head, up, front)
	_add_sword(shape, neck - up * 2.0 + front * 1.5 + pose.front_hand, pose.blade)
	_add_arm(shape, neck - up * 2.0 + front * 1.5, pose.front_hand, ROBE_LIT)


## 엉덩이 기준 무릎과 발 위치
func _leg(angles: Vector2) -> PackedVector2Array:
	var knee := Vector2(sin(angles.x), cos(angles.x)) * THIGH
	var shin_angle: float = angles.x - angles.y
	return PackedVector2Array([knee, knee + Vector2(sin(shin_angle), cos(shin_angle)) * SHIN])


## 다리를 벌리면 그만큼 몸을 낮춰 발이 땅에 붙어 있게 한다. 공중에서는 그대로 둔다.
func _sink(front_leg: PackedVector2Array, back_leg: PackedVector2Array) -> float:
	if not _player.is_on_floor():
		return 0.0
	return GROUND_Y - HIP.y - maxf(front_leg[1].y, back_leg[1].y)


func _add_scarf_tails(shape: ShapeBatch, line: PackedVector2Array, root: Vector2) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	var second := PackedVector2Array()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		widths.append(lerpf(3.4, 5.4, sin(k * PI)) * (1.0 - k * k * 0.75))
		tints.append(SCARF.lerp(SCARF_END, k * 0.85))
		second.append(root + (line[i] - line[0]) * 0.72 + Vector2(0.0, 3.2 * sin(k * PI)))
	var shade := PackedColorArray()
	for tint in tints:
		shade.append(tint.darkened(0.38))
	shape.strip(second, widths, shade)
	shape.strip(line, widths, tints)


func _add_hair_tail(shape: ShapeBatch, line: PackedVector2Array) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		widths.append(lerpf(2.2, 4.2, sin(minf(k * 1.4, 1.0) * PI * 0.5)) * (1.0 - k * k))
		tints.append(HAIR_LIT.lerp(HAIR, minf(k * 1.6, 1.0)))
	shape.strip(line, widths, tints)
	shape.disc(line[0], 1.3, SASH, 6)


func _add_leg(shape: ShapeBatch, leg: PackedVector2Array, hip: Vector2, tint: Color) -> void:
	var knee: Vector2 = hip + leg[0]
	var foot: Vector2 = hip + leg[1]
	shape.limb(hip, knee, 5.6, 4.4, tint)
	shape.limb(knee, foot, 4.0, 2.8, tint.lightened(0.06))
	shape.limb(foot + Vector2(-1.4, -0.8), foot + Vector2(3.4, -0.2), 2.4, 1.6, ROBE_SHADE)


## 하카마처럼 넓은 아랫단. 붉은 안감이 단 아래로 살짝 비친다.
func _add_skirt(shape: ShapeBatch, hip: Vector2, front_leg: PackedVector2Array, back_leg: PackedVector2Array, hem: float, up: Vector2, front: Vector2) -> void:
	var waist: Vector2 = hip + up * 2.0
	var front_low: Vector2 = hip + front_leg[0].lerp(front_leg[1], 0.42) + Vector2(2.6, 0.4)
	var back_low: Vector2 = hip + back_leg[0].lerp(back_leg[1], 0.42) + Vector2(-3.0 - hem * 5.0, 0.6 - hem * 2.4)
	var middle: Vector2 = front_low.lerp(back_low, 0.5) + Vector2(-0.6, 1.4)
	var drop := Vector2(-hem * 1.5, 1.7)
	shape.convex(PackedVector2Array([waist, waist + front * 3.4, front_low + drop, middle + drop, back_low + drop, waist - front * 3.4]), LINING)
	shape.convex(PackedVector2Array([waist, waist + front * 3.6, front_low, middle]), ROBE_LIT.lerp(ROBE, 0.45))
	shape.convex(PackedVector2Array([waist, middle, back_low, waist - front * 3.6]), ROBE)


func _add_torso(shape: ShapeBatch, hip: Vector2, neck: Vector2, up: Vector2, front: Vector2) -> void:
	var waist: Vector2 = hip + up * 2.0
	var chest: Vector2 = neck - up * 2.6
	shape.convex(PackedVector2Array([neck - front * 2.2, chest - front * 4.6, waist - front * 3.2, waist + front * 3.2, chest + front * 4.2, neck + front * 2.0]), ROBE)
	shape.convex(PackedVector2Array([neck + front * 0.8, chest + front * 4.2, waist + front * 3.2, waist + front * 0.6]), ROBE_LIT)
	shape.limb(neck + front * 0.6, waist + front * 0.4, 1.3, 1.0, LINING)
	shape.limb(waist - front * 3.6 - up * 0.4, waist + front * 3.6 - up * 0.4, 2.6, 2.6, SASH)
	shape.limb(neck - front * 3.6 - up * 0.2, neck + front * 3.4 - up * 0.6, 3.8, 3.2, SCARF)


func _add_head(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	shape.disc(head, 4.3, HAIR, 12)
	shape.convex(PackedVector2Array([head + front * 4.0 + up * 0.6, head + front * 3.4 - up * 3.0, head + front * 0.6 - up * 3.6, head - front * 0.4 + up * 0.2, head + front * 1.2 + up * 1.4]), SKIN)
	# 앞머리와 정수리에 달빛이 걸린 결
	shape.convex(PackedVector2Array([head - front * 3.6 + up * 2.6, head + up * 4.7, head + front * 3.6 + up * 2.9, head + front * 4.4 + up * 0.4, head + front * 1.0 + up * 1.9]), HAIR)
	shape.limb(head - front * 2.6 + up * 3.4, head + front * 2.6 + up * 3.3, 1.2, 0.8, HAIR_LIT)
	shape.rect(Rect2(head + front * 2.0 - up * 0.2 + Vector2(-0.5, -0.5), Vector2(1.2, 1.4)), EYE_AWAKE if _awakened else EYE)


func _add_arm(shape: ShapeBatch, shoulder: Vector2, reach: Vector2, tint: Color) -> void:
	var hand: Vector2 = shoulder + reach
	shape.disc(hand, 1.7, SKIN, 6)
	shape.limb(shoulder, shoulder + reach * 0.86, 3.6, 5.2, tint)
	shape.limb(shoulder + reach * 0.80, shoulder + reach * 0.90, 5.2, 4.8, LINING)


func _add_sword(shape: ShapeBatch, hand: Vector2, angle: float) -> void:
	var along := Vector2.from_angle(angle)
	var side: Vector2 = along.orthogonal()
	var guard: Vector2 = hand + along * 2.4
	var tip: Vector2 = guard + along * BLADE_LENGTH
	shape.limb(hand - along * 4.6, guard, 1.8, 1.8, HILT)
	shape.convex(PackedVector2Array([guard - side * 1.1, guard + along * (BLADE_LENGTH - 5.0) - side * 1.1, tip, guard + side * 1.0]), STEEL)
	shape.limb(guard + side * 0.5, tip, 0.9, 0.3, STEEL.darkened(0.35))
	shape.limb(guard - side * 2.8, guard + side * 2.8, 1.5, 1.5, SASH)
