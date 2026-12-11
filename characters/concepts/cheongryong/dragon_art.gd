class_name DragonArt
extends RefCounted
## 용의 머리와 다리 그림. 도형만 쌓아 주고 어디에 놓을지는 DragonSerpent가 정한다.
## 좌표는 굵기 1배 기준 px이고 머리는 목이 원점, 앞은 +x, 위는 -y다.
## 뿔, 갈기, 수염, 발톱이 있어야 작은 크기에서도 뱀이 아니라 용으로 읽힌다.

const INK: Color = Color(0.0, 0.016, 0.04)
const SHADE: Color = Color(0.015, 0.130, 0.270)
const BASE: Color = Color(0.030, 0.290, 0.540)
const LIT: Color = Color(0.130, 0.580, 0.840)
const BRIGHT: Color = Color(0.450, 0.930, 1.000)
const JADE: Color = Color(0.240, 0.860, 0.620)
const JADE_DEEP: Color = Color(0.020, 0.340, 0.380)
const HORN: Color = Color(0.780, 0.960, 0.860)
const HORN_SHADE: Color = Color(0.260, 0.560, 0.600)
const PALE: Color = Color(0.930, 1.000, 0.990)
const THROAT: Color = Color(0.480, 1.000, 0.960)

const JAW_HINGE: Vector2 = Vector2(3.0, 2.4)
const JAW_SWING: float = 0.62
const MANE_LOCKS: int = 7
const LOCK_STEPS: int = 6
const WHISKER_STEPS: int = 9


## jaw는 입을 벌린 정도(0~1), clock은 갈기와 수염이 흔들리는 시간, wind는 뒤로 날리는 세기(0~1).
static func head(shape: ShapeBatch, jaw: float, clock: float, wind: float) -> void:
	_horn(shape, Vector2(4.4, -6.6), HORN_SHADE, 0.92)
	_mane(shape, clock, wind)
	_whisker(shape, Vector2(21.5, -1.6), clock + 1.3, wind, BRIGHT.darkened(0.35), 0.8)
	_lower_jaw(shape, jaw)
	_skull(shape)
	_horn(shape, Vector2(2.2, -6.4), HORN, 1.0)
	_whisker(shape, Vector2(22.6, -0.8), clock, wind, BRIGHT, 1.0)


## 입 안의 빛과 이빨, 턱수염까지 함께 벌어진다.
static func _lower_jaw(shape: ShapeBatch, jaw: float) -> void:
	var turn := Transform2D(jaw * JAW_SWING, JAW_HINGE)
	if jaw > 0.04:
		# 벌어진 입 안쪽은 어둡고 목 깊은 곳에 빛이 고인다
		var tip: Vector2 = turn * Vector2(16.0, 1.4)
		shape.convex(PackedVector2Array([Vector2(1.5, 0.5), Vector2(19.0, 0.8), tip, turn * Vector2(0.0, 2.4)]), INK)
		shape.convex(PackedVector2Array([Vector2(2.0, 1.2), Vector2(12.5, 1.4), turn * Vector2(9.5, 0.6), turn * Vector2(0.5, 1.4)]), THROAT.lerp(INK, 0.55 - 0.5 * jaw))
	for i in 3:
		var root: Vector2 = turn * Vector2(4.0 + i * 4.0, 3.6)
		shape.limb(root, root + Vector2(-4.5 - i * 0.6, 4.6 - i * 0.6).rotated(jaw * 0.3), 1.8, 0.3, JADE.lerp(JADE_DEEP, 0.25 * i))
	shape.convex(turn * PackedVector2Array([Vector2(-2.6, -0.6), Vector2(6.0, 0.2), Vector2(14.0, 0.6), Vector2(18.2, 0.0), Vector2(17.2, 2.4), Vector2(10.0, 3.6), Vector2(1.0, 3.2)]), BASE)
	shape.convex(turn * PackedVector2Array([Vector2(1.0, 3.2), Vector2(10.0, 3.6), Vector2(17.2, 2.4), Vector2(13.0, 4.4), Vector2(5.0, 4.8)]), PALE.lerp(LIT, 0.55))
	for x: float in [16.2, 12.6, 9.2]:
		shape.convex(turn * PackedVector2Array([Vector2(x - 0.9, 0.4), Vector2(x + 0.3, -2.6 if x > 16.0 else -1.6), Vector2(x + 1.0, 0.3)]), PALE)


static func _skull(shape: ShapeBatch) -> void:
	shape.convex(PackedVector2Array([Vector2(-6.0, -4.2), Vector2(-1.0, -7.4), Vector2(6.0, -8.0), Vector2(11.0, -6.2), Vector2(12.4, 1.2), Vector2(3.0, 3.6), Vector2(-5.5, 4.4)]), BASE)
	shape.convex(PackedVector2Array([Vector2(8.0, -6.6), Vector2(16.0, -4.4), Vector2(21.4, -5.0), Vector2(24.8, -3.4), Vector2(25.0, -0.6), Vector2(21.4, 1.4), Vector2(10.0, 1.8)]), BASE)
	# 콧등과 정수리에 얹힌 빛
	shape.convex(PackedVector2Array([Vector2(-5.0, -4.6), Vector2(-1.0, -7.2), Vector2(6.0, -7.8), Vector2(10.6, -6.0), Vector2(4.0, -5.2)]), LIT)
	shape.convex(PackedVector2Array([Vector2(10.0, -5.8), Vector2(16.0, -4.2), Vector2(20.4, -4.6), Vector2(19.0, -2.8), Vector2(12.0, -3.2)]), LIT)
	# 코: 둥글게 솟고 콧구멍이 어둡다
	shape.disc(Vector2(22.2, -3.6), 2.5, BRIGHT.lerp(LIT, 0.4), 8)
	shape.disc(Vector2(23.0, -3.0), 0.9, INK, 6)
	# 윗입술과 송곳니
	shape.limb(Vector2(9.0, 1.2), Vector2(22.6, 0.8), 1.3, 1.0, SHADE)
	for tooth: Vector2 in [Vector2(20.4, 4.4), Vector2(15.4, 1.6), Vector2(11.6, 1.2)]:
		shape.convex(PackedVector2Array([Vector2(tooth.x - 1.1, 0.8), Vector2(tooth.x + 0.2, 1.4 + tooth.y * 0.75), Vector2(tooth.x + 1.1, 0.7)]), PALE)
	# 볼의 비늘과 지느러미 귀
	shape.disc(Vector2(3.6, -0.4), 3.2, SHADE, 10)
	shape.disc(Vector2(4.0, -0.9), 2.4, LIT.darkened(0.2), 10)
	for i in 3:
		var spread: float = -0.50 + i * 0.42
		var end: Vector2 = Vector2(-1.0, -0.6) + Vector2.from_angle(PI + spread) * (10.5 - i * 1.4)
		shape.convex(PackedVector2Array([Vector2(0.6, -2.4 + i * 1.5), end, Vector2(0.4, -0.4 + i * 1.5)]), JADE.lerp(JADE_DEEP, 0.28 * i))
	# 불꽃 눈썹 아래의 눈
	shape.convex(PackedVector2Array([Vector2(8.0, -5.0), Vector2(13.6, -4.4), Vector2(12.4, -2.0), Vector2(8.6, -2.2)]), INK)
	shape.convex(PackedVector2Array([Vector2(9.0, -4.2), Vector2(12.9, -3.8), Vector2(11.8, -2.4), Vector2(9.6, -2.6)]), PALE)
	shape.convex(PackedVector2Array([Vector2(14.4, -4.6), Vector2(8.0, -5.0), Vector2(1.5, -10.4), Vector2(7.6, -7.4)]), JADE)
	shape.convex(PackedVector2Array([Vector2(13.0, -5.0), Vector2(8.6, -5.6), Vector2(5.0, -8.4), Vector2(8.6, -7.0)]), PALE.lerp(JADE, 0.45))


## 뒤로 누운 사슴뿔. 가지가 둘 갈라진다.
static func _horn(shape: ShapeBatch, root: Vector2, tint: Color, size: float) -> void:
	var bend: Vector2 = root + Vector2(-6.0, -5.6) * size
	var tip: Vector2 = bend + Vector2(-8.6, -2.4) * size
	shape.limb(root, bend, 3.0 * size, 2.3 * size, tint.darkened(0.15))
	shape.limb(bend + Vector2(0.6, 0.4), tip, 2.2 * size, 0.6, tint)
	shape.limb(bend, bend + Vector2(-0.8, -6.2) * size, 1.8 * size, 0.5, tint)
	var fork: Vector2 = bend.lerp(tip, 0.48)
	shape.limb(fork, fork + Vector2(-2.6, -4.6) * size, 1.4 * size, 0.4, tint)


## 목덜미에서 뒤로 흩날리는 갈기. 가닥마다 흔들리는 때가 다르다.
static func _mane(shape: ShapeBatch, clock: float, wind: float) -> void:
	for i in MANE_LOCKS:
		var k: float = float(i) / (MANE_LOCKS - 1)
		var root := Vector2(lerpf(2.5, -3.5, sin(k * PI)), lerpf(-7.0, 5.0, k))
		var heading: float = PI + lerpf(0.62, -0.55, k) * (1.0 - wind * 0.5)
		var length: float = lerpf(15.0, 20.0, sin(k * PI)) * (1.0 + wind * 0.25)
		var line := PackedVector2Array()
		var widths := PackedFloat32Array()
		var tints := PackedColorArray()
		var at: Vector2 = root
		for j in LOCK_STEPS:
			var t: float = float(j) / (LOCK_STEPS - 1)
			line.append(at)
			widths.append(4.4 * (1.0 - t) + 0.4)
			tints.append((JADE if i % 2 == 0 else LIT).lerp(JADE_DEEP, t * 0.75).darkened(0.12 * (i % 3)))
			heading += sin(clock * 5.0 + i * 1.7 - t * 3.4) * 0.16
			at += Vector2.from_angle(heading) * length / LOCK_STEPS
		shape.strip(line, widths, tints)


## 콧등에서 뻗어 물결치는 긴 수염
static func _whisker(shape: ShapeBatch, root: Vector2, clock: float, wind: float, tint: Color, size: float) -> void:
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	var at: Vector2 = root
	var heading: float = lerpf(0.75, 0.2, wind)
	for j in WHISKER_STEPS:
		var t: float = float(j) / (WHISKER_STEPS - 1)
		line.append(at)
		widths.append(1.5 * (1.0 - t * 0.75))
		tints.append(tint.lerp(LIT, t * 0.7))
		heading += lerpf(0.42, 0.50, wind) * (1.0 - t * 0.5) + sin(clock * 4.2 - j * 0.9) * 0.16
		at += Vector2.from_angle(heading) * 4.0 * size
	shape.strip(line, widths, tints)


## 다리 하나. 엉덩이가 원점이고 앞은 +x, 배는 +y다. stride는 헤엄치듯 젓는 정도(-1~1).
static func leg(shape: ShapeBatch, stride: float, near: bool) -> void:
	var tint: Color = LIT if near else BASE
	var knee: Vector2 = Vector2(-3.4 + stride * 1.6, 5.4)
	var foot: Vector2 = knee + Vector2(5.6 + stride * 2.2, 3.0 - stride * 1.0)
	# 무릎 뒤의 불꽃 털
	shape.convex(PackedVector2Array([knee + Vector2(0.6, -1.6), knee + Vector2(-5.4, -1.0 + stride), knee + Vector2(0.4, 1.2)]), JADE)
	shape.limb(Vector2.ZERO, knee, 4.4, 3.0, tint.darkened(0.15))
	shape.limb(knee, foot, 2.9, 2.0, tint)
	for angle: float in [-0.55, 0.05, 0.65]:
		shape.limb(foot, foot + Vector2.from_angle(angle) * 4.0, 1.6, 0.3, PALE)
	shape.limb(foot, foot + Vector2(-2.6, 1.6), 1.3, 0.3, PALE)
