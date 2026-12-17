class_name BodyPose
extends RefCounted
## 임시 실루엣의 자세 값. 각도는 라디안(앞이 +), 거리는 px. 몸통 중심이 원점이고 앞은 +x다.

const THIGH: float = 8.2
const SHIN: float = 8.0

var lean: float = 0.0
## 몸판 안에서만 무게 중심을 옮긴다. 충돌체와 공격 범위는 움직이지 않는다.
var hip_x: float = 0.0
var cutting: float = 0.0
## x는 허벅지 각도, y는 무릎을 뒤로 굽힌 정도
var front_leg: Vector2 = Vector2.ZERO
var back_leg: Vector2 = Vector2.ZERO
## 어깨에서 손까지
var front_hand: Vector2 = Vector2.ZERO
var back_hand: Vector2 = Vector2.ZERO
## 칼 방향. 0이면 앞, -PI/2면 위
var blade: float = 0.0
## 옷자락이 뒤로 날리는 정도 (0~1)
var hem: float = 0.0


static func make(new_lean: float, new_front_leg: Vector2, new_back_leg: Vector2, new_front_hand: Vector2, new_back_hand: Vector2, new_blade: float, new_hem: float) -> BodyPose:
	var pose := BodyPose.new()
	pose.lean = new_lean
	pose.front_leg = new_front_leg
	pose.back_leg = new_back_leg
	pose.front_hand = new_front_hand
	pose.back_hand = new_back_hand
	pose.blade = new_blade
	pose.hem = new_hem
	return pose


## k가 1이면 완전히 to가 된다.
func blend(to: BodyPose, k: float) -> void:
	lean = lerpf(lean, to.lean, k)
	hip_x = lerpf(hip_x, to.hip_x, k)
	cutting = lerpf(cutting, to.cutting, k)
	front_leg = front_leg.lerp(to.front_leg, k)
	back_leg = back_leg.lerp(to.back_leg, k)
	front_hand = front_hand.lerp(to.front_hand, k)
	back_hand = back_hand.lerp(to.back_hand, k)
	# 올려베기 뒤 칼을 거둘 때 +PI와 -PI의 경계를 넘어 한 바퀴 역회전하지 않게 한다.
	blade = lerp_angle(blade, to.blade, k)
	hem = lerpf(hem, to.hem, k)


static func between(from: BodyPose, to: BodyPose, k: float) -> BodyPose:
	var pose: BodyPose = make(from.lean, from.front_leg, from.back_leg, from.front_hand, from.back_hand, from.blade, from.hem)
	pose.hip_x = from.hip_x
	pose.cutting = from.cutting
	pose.blend(to, k)
	return pose


# --- 평소 자세 ---

static func idle(clock: float) -> BodyPose:
	var breath: float = sin(clock * 2.6)
	return make(0.05 + breath * 0.012, Vector2(0.20, 0.16), Vector2(-0.22, 0.10), Vector2(4.5, 8.6 + breath * 0.4), Vector2(-4.0, 9.0 + breath * 0.5), 2.55, 0.10 + 0.05 * sin(clock * 1.7))


## phase는 걸음 위상. 두 다리가 반 바퀴 어긋나 움직인다.
static func run(phase: float) -> BodyPose:
	return make(0.30, _stride(phase), _stride(phase + PI), Vector2(5.0 + cos(phase) * 1.5, 7.2), Vector2(-5.5 - cos(phase) * 4.0, 6.2 + sin(phase) * 1.5), 2.75, 0.75 + 0.12 * sin(phase * 2.0))


static func _stride(phase: float) -> Vector2:
	return Vector2(sin(phase) * 0.92, 0.22 + 1.15 * maxf(cos(phase), 0.0))


static func rise() -> BodyPose:
	return make(0.10, Vector2(1.05, 1.45), Vector2(-0.18, 0.55), Vector2(6.0, 5.0), Vector2(-7.0, 2.0), 2.4, 0.25)


static func fall() -> BodyPose:
	return make(0.14, Vector2(0.55, 0.85), Vector2(-0.55, 0.55), Vector2(7.5, 0.5), Vector2(-8.5, -3.5), 2.2, 0.55)


static func dash() -> BodyPose:
	return make(0.82, Vector2(0.95, 0.55), Vector2(-1.15, 0.25), Vector2(2.0, 8.0), Vector2(-9.5, 1.5), 2.95, 1.0)


# --- 기술 자세 ---

## 발끝에서 무릎과 허벅지 각도를 역산한다. 두 발을 고정하고 허리만 밀어도 들뜨지 않는다.
static func _plant(x: float, drop: float) -> Vector2:
	var bend := acos(clampf((x * x + drop * drop - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	return Vector2(atan2(x, drop) + atan2(SHIN * sin(bend), THIGH + SHIN * cos(bend)), bend)


static func _cut(tilt: float, shift: float, feet: Vector2, hand: Vector2, offhand: Vector2, angle: float, cloth: float) -> BodyPose:
	var front := feet.x - shift
	var back := feet.y - shift
	var span := maxf(absf(front), absf(back))
	var drop := sqrt(maxf(0.0, (THIGH + SHIN) ** 2 - span * span)) - 0.35
	var pose := make(tilt, _plant(front, drop), _plant(back, drop), hand, offhand, angle, cloth)
	pose.hip_x = shift
	pose.cutting = 1.0
	return pose


## 모으기 → 접촉 → 관성으로 지나치기 → 다음 칼을 받을 자리. 시간은 AttackStep이 결정한다.
static func cut_keys(step: int, water: bool) -> Array[BodyPose]:
	if water:
		if step == 0:
			# 청룡은 어깨 위에서 비껴 내리며, 낮게 닫은 검을 다음 타가 이어 받는다.
			return [
				_cut(0.04, -1.6, Vector2(5,-6), Vector2(2,-8), Vector2(5,1), -2.21, 0.28),
				_cut(0.38, 2.4, Vector2(9,-7), Vector2(12,-1), Vector2(-9,-3), 0.08, 0.58),
				_cut(0.50, 2.8, Vector2(9,-7), Vector2(9,4), Vector2(-10,-1), 0.46, 0.94),
				_cut(0.31, 0.6, Vector2(7,-6), Vector2(4,7), Vector2(-6,5), 0.29, 0.61),
			]
		# 두 번째는 무릎을 펴며 크게 걷어 올리고 머리 너머로 검을 거둔다.
		return [
			_cut(0.58, 2.3, Vector2(9,-9), Vector2(3,7), Vector2(-8,-2), 0.31, 0.50),
			_cut(0.32, 3.2, Vector2(10,-7), Vector2(12,1), Vector2(-10,3), -0.17, 0.81),
			_cut(-0.11, 0.6, Vector2(9,-6), Vector2(9,-8), Vector2(-6,8), -1.52, 1.0),
			_cut(-0.04, -0.6, Vector2(6,-5), Vector2(3,-6), Vector2(-4,6), -2.48, 0.54),
		]
	match step:
		0:
			return [
				_cut(-0.13, -1.7, Vector2(4,-6), Vector2(-3,-7), Vector2(5,2), -2.52, 0.14),
				_cut(0.45, 2.0, Vector2(9,-7), Vector2(12,0), Vector2(-8,2), 0.03, 0.64),
				_cut(0.54, 2.8, Vector2(9,-7), Vector2(10,3), Vector2(-10,2), 0.43, 0.92),
				_cut(0.35, 0.7, Vector2(7,-6), Vector2(5,6), Vector2(-6,5), 0.34, 0.55),
			]
		1:
			return [
				_cut(0.42, 1.0, Vector2(7,-6), Vector2(3,6), Vector2(-7,4), 0.47, 0.42),
				_cut(0.26, 2.4, Vector2(9,-6), Vector2(12,1), Vector2(-9,5), -0.12, 0.57),
				_cut(0.00, 0.2, Vector2(9,-6), Vector2(9,-6), Vector2(-7,6), -1.13, 0.78),
				_cut(-0.08, -1.0, Vector2(6,-6), Vector2(4,-7), Vector2(1,0), -2.14, 0.47),
			]
	# 혈월 3타. 뒷발에 실었다가 두 손과 앞발이 함께 뻗는다.
	return [
		_cut(-0.25, -2.8, Vector2(7,-7), Vector2(-4,-8), Vector2(2,-7), -2.86, 0.22),
		_cut(0.64, 3.4, Vector2(12,-8), Vector2(12,-2), Vector2(10,0), 0.06, 0.90),
		_cut(0.76, 3.7, Vector2(12,-8), Vector2(10,2), Vector2(8,2), 0.35, 1.0),
		_cut(0.34, 0.8, Vector2(7,-6), Vector2(6,4), Vector2(-3,6), 0.30, 0.48),
	]


## 비급을 얻기 전에는 팔꿈치가 먼저 열리고, 짧은 보폭과 낮은 반대손으로 검을 회수한다.
static func chalk_keys(step: int) -> Array[BodyPose]:
	var feet := Vector2(7, -6)
	if step == 0:
		return [
			_cut(-0.04, -0.8, feet, Vector2(1,-6), Vector2(-2,6), -1.98, 0.16),
			_cut(0.34, 1.6, feet, Vector2(11.8,1), Vector2(-5,7), 0.05, 0.40),
			_cut(0.41, 2.1, feet, Vector2(9,4), Vector2(-7,6), 0.36, 0.64),
			_cut(0.16, 0.2, feet, Vector2(5,7), Vector2(-4,6), 0.32, 0.32)]
	if step == 1:
		return [
			_cut(0.34, 0.9, feet, Vector2(4,7), Vector2(-3,5), 0.48, 0.24),
			_cut(0.22, 1.9, feet, Vector2(11.8,1), Vector2(-7,6), -0.10, 0.43),
			_cut(-0.01, 0.4, feet, Vector2(9,-5), Vector2(-5,7), -0.97, 0.50),
			_cut(-0.05, -0.5, feet, Vector2(4,-6), Vector2(2,1), -1.85, 0.22)]
	return [
		_cut(-0.19, -1.4, feet, Vector2(-2,-7), Vector2(4,-5), -2.32, 0.25),
		_cut(0.49, 2.7, Vector2(10,-6), Vector2(12,-1), Vector2(10,1), 0.07, 0.6),
		_cut(0.58, 3.0, Vector2(10,-6), Vector2(9,3), Vector2(7,3), 0.41, 0.84),
		_cut(0.19, 0.2, feet, Vector2(5,6), Vector2(-1,7), 0.36, 0.36)]


## 시전 시 손과 칼끝의 위치를 보존한 채 힘을 풀면서 다음 자세로 이어 간다.
static func follow(action: StringName, water: bool, start: BodyPose) -> BodyPose:
	if water:
		match action:
			&"skill_q":
				if start.blade < -1.0:
					return _cut(-0.26,-1.4,Vector2(6,-7),Vector2(0,-11),Vector2(-6,8),-1.93,0.80)
				return _cut(0.29,-1.4,Vector2(9,-7),Vector2(9,2),Vector2(-8,2),0.14,0.95)
			&"skill_f":
				return _cut(0.56,3.6,Vector2(10,-8),Vector2(8,5),Vector2(-10,-3),0.27,1.0)
			&"skill_g":
				return _cut(-0.34,-0.5,Vector2(9,-9),Vector2(6,-9),Vector2(-11,-3),-1.23,1.0)
			&"skill_shift":
				return _cut(0.39,2.3,Vector2(9,-7),Vector2(11,2),Vector2(6,6),0.41,0.68)
			&"skill_r":
				return _cut(-0.09,-1.3,Vector2(8,-8),Vector2(10,-5),Vector2(-10,-6),-0.62,1.0)
			&"transform":
				return make(-0.24,Vector2(0.72,1.25),Vector2(-0.39,0.22),Vector2(3,-10),Vector2(-10,0),-1.91,1.0)
	else:
		match action:
			&"skill_q":
				return _cut(0.48,3.8,Vector2(11,-8),Vector2(9,4),Vector2(-9,3),0.23,0.95)
			&"counter":
				return _cut(0.12,1.4,Vector2(9,-7),Vector2(10,-4),Vector2(-8,7),-0.68,0.66)
			&"skill_f":
				return _cut(0.22,-1.3,Vector2(6,-6),Vector2(4,2),Vector2(-5,6),-1.85,0.42)
			&"skill_g":
				return _cut(0.21,1.5,Vector2(6,-7),Vector2(9,-3),Vector2(5,3),-0.51,0.38)
			&"skill_shift":
				return _cut(0.56,2.4,Vector2(7,-7),Vector2(5,5),Vector2(-9,4),2.85,1.0)
			&"skill_r":
				return _cut(-0.20,-0.8,Vector2(8,-8),Vector2(1,-10),Vector2(2,-8),-1.83,1.0)
	return start


## 청룡 F가 사용하는 고정 자세.
static func slash(step: int, k: float) -> BodyPose:
	var keys := cut_keys(step, true)
	return between(keys[0], keys[2], k)


## 지나치며 벤 뒤 칼을 뻗은 채 멈춘 자세 (Q, F 반격 도착)
static func lunge() -> BodyPose:
	return make(0.62, Vector2(1.18, 1.10), Vector2(-1.12, 0.16), Vector2(12.0, 1.5), Vector2(-10.0, -1.0), 0.06, 1.0)


## 칼을 세워 받아 낼 준비 (F)
static func guard() -> BodyPose:
	return make(-0.02, Vector2(0.55, 0.50), Vector2(-0.55, 0.22), Vector2(8.0, 1.5), Vector2(8.5, 4.5), -1.42, 0.25)


## 칼을 하늘로 치켜든 자세 (R, G)
static func cast() -> BodyPose:
	return make(-0.10, Vector2(0.45, 0.25), Vector2(-0.48, 0.18), Vector2(3.5, -12.0), Vector2(-8.0, 3.5), -1.50, 0.45)


## 칼끝을 곧게 내질러 물줄기를 쏘는 자세 (청룡 Q)
static func thrust() -> BodyPose:
	return make(0.42, Vector2(0.95, 0.80), Vector2(-0.95, 0.10), Vector2(13.0, -1.0), Vector2(-9.0, -3.0), -0.04, 0.85)


## 가슴을 젖히고 두 팔을 벌려 포효를 부르는 자세 (청룡 G)
static func roar() -> BodyPose:
	return make(-0.16, Vector2(0.62, 0.30), Vector2(-0.62, 0.22), Vector2(9.0, -7.0), Vector2(-10.0, -5.0), -0.75, 0.9)


## 용이 몸을 감아 오르는 동안 발끝이 뜨는 자세 (청룡 T)
static func ascend() -> BodyPose:
	return make(-0.05, Vector2(0.10, 0.35), Vector2(-0.25, 0.45), Vector2(7.5, -4.0), Vector2(-8.0, -3.0), -1.2, 0.5)


## 벽에 등을 기대고 한 손으로 벽을 짚은 채 미끄러진다 (벽 타기)
static func wall_slide() -> BodyPose:
	return make(-0.20, Vector2(0.55, 0.95), Vector2(-0.35, 0.50), Vector2(7.5, 2.0), Vector2(-11.0, -6.0), 2.35, 0.15)


## 몸을 눕혀 발을 차며 헤엄친다 (수중 이동)
static func swim(clock: float) -> BodyPose:
	var kick: float = sin(clock * 7.0)
	return make(1.05, Vector2(kick * 0.45, 0.35), Vector2(-kick * 0.45, 0.35), Vector2(10.0, -2.0 + sin(clock * 3.5) * 2.0), Vector2(-8.0, 2.5), 2.9, 0.9)


## 사다리를 오른다. phase는 오른 높이에 따라 도는 손발의 위상이다.
static func climb(phase: float) -> BodyPose:
	var s: float = sin(phase)
	return make(0.0, Vector2(0.30 + s * 0.40, 0.95), Vector2(-0.30 - s * 0.40, 0.95), Vector2(4.0, -11.0 + s * 3.0), Vector2(-2.5, -7.0 - s * 3.0), 2.6, 0.1)


## 세게 내려앉아 무릎을 굽히고 몸을 낮춘 자세. 착지의 무게가 보인다.
static func land() -> BodyPose:
	return make(0.32, Vector2(1.05, 1.55), Vector2(-0.55, 1.20), Vector2(7.0, 7.5), Vector2(-6.5, 8.0), 2.7, 0.55)


## 달리다 반대로 틀며 미끄러지는 자세. 몸을 뒤로 젖혀 버틴다.
static func skid() -> BodyPose:
	return make(-0.28, Vector2(0.85, 0.35), Vector2(-0.20, 0.70), Vector2(-2.0, 7.0), Vector2(-7.5, 3.0), 2.9, 0.85)


static func hurt() -> BodyPose:
	return make(-0.46, Vector2(0.62, 0.30), Vector2(-0.10, 0.70), Vector2(7.0, -2.0), Vector2(5.0, -5.0), 2.2, 0.0)
