class_name BodyPose
extends RefCounted
## 임시 실루엣의 자세 값. 각도는 라디안(앞이 +), 거리는 px. 몸통 중심이 원점이고 앞은 +x다.

var lean: float = 0.0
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
	front_leg = front_leg.lerp(to.front_leg, k)
	back_leg = back_leg.lerp(to.back_leg, k)
	front_hand = front_hand.lerp(to.front_hand, k)
	back_hand = back_hand.lerp(to.back_hand, k)
	blade = lerpf(blade, to.blade, k)
	hem = lerpf(hem, to.hem, k)


static func between(from: BodyPose, to: BodyPose, k: float) -> BodyPose:
	var pose: BodyPose = make(from.lean, from.front_leg, from.back_leg, from.front_hand, from.back_hand, from.blade, from.hem)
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

## 베기. step은 타 번호, k는 0(치켜듦)에서 1(휘두른 뒤)까지.
static func slash(step: int, k: float) -> BodyPose:
	match step:
		0:
			return between(
				make(-0.06, Vector2(0.35, 0.25), Vector2(-0.40, 0.20), Vector2(-3.0, -6.0), Vector2(4.0, -2.0), -2.5, 0.2),
				make(0.40, Vector2(0.78, 0.62), Vector2(-0.72, 0.15), Vector2(10.0, 4.5), Vector2(-8.0, 4.0), 0.95, 0.75), k)
		1:
			return between(
				make(0.46, Vector2(0.80, 0.70), Vector2(-0.70, 0.18), Vector2(1.0, 9.5), Vector2(-5.0, 6.0), 2.15, 0.5),
				make(0.02, Vector2(0.50, 0.30), Vector2(-0.55, 0.10), Vector2(9.0, -6.5), Vector2(-8.5, 2.0), -1.15, 0.6), k)
	return between(
		make(-0.24, Vector2(0.30, 0.30), Vector2(-0.45, 0.35), Vector2(-6.0, -8.0), Vector2(-2.0, -8.0), -2.95, 0.1),
		make(0.66, Vector2(1.15, 1.00), Vector2(-1.08, 0.18), Vector2(11.0, 3.5), Vector2(6.0, 5.0), 0.62, 1.0), k)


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
