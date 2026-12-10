class_name HyeolwolFx
extends RefCounted
## 혈월 스킬 연출을 한곳에 모은다. 검기(날카로운 붉은 선)와 붉은 달(초승달, 파동)이 기조다. (GDD 10장)
## 게임 규칙과 무관한 그림 효과만 두고, 판정과 수치는 건드리지 않는다.

const RED: Color = Color(0.95, 0.12, 0.2, 0.9)
const BRIGHT: Color = Color(1.0, 0.4, 0.38, 0.95)
const HOT: Color = Color(1.0, 0.9, 0.85, 1.0)
const MOON: Color = Color(0.9, 0.1, 0.18, 0.55)
const FLASH_RED: Color = Color(1.0, 0.2, 0.25)
const FLASH_WHITE: Color = Color(1.0, 0.95, 0.95)

## 기본 공격 타마다의 흔들림 세기와 불꽃 수. (3타가 가장 묵직하다)
const HIT_SHAKE: Array[float] = [1.5, 2.0, 4.0]
const HIT_SPARKS: Array[int] = [5, 6, 12]
const HIT_SPARK_LENGTH: float = 22.0
const HIT_SHAKE_TIME: float = 0.1

const Q_WIDTH: float = 16.0
const Q_LIFE: float = 0.35
const Q_SHAKE: float = 3.0
const Q_SHAKE_TIME: float = 0.15
const Q_CROSS_HALF: float = 14.0
const Q_ARRIVE_RING: float = 36.0

const SHIFT_WIDTH: float = 9.0
const SHIFT_LIFE: float = 0.3
const SHIFT_BEND: float = 16.0
const SHIFT_SAMPLES: int = 12
const SHIFT_MOON: float = 11.0
const SHIFT_SHAKE: float = 2.0

const BRAND_BEAM_HEIGHT: float = 60.0
const BURST_RING: float = 60.0
const BURST_MOON: float = 26.0
const BURST_SHAKE: float = 5.0

const R_FLASH_TIME: float = 0.35
const R_SHAKE: float = 8.0
const R_SHAKE_TIME: float = 0.35
const R_RAYS: int = 12
const R_RAY_START: float = 20.0
const R_MOON_RADIUS: float = 80.0
const R_MOON_LIFT: float = 50.0
const R_SECOND_RING_RATIO: float = 0.7

const COUNTER_SHAKE: float = 4.0
const COUNTER_CROSS_HALF: float = 22.0


## 기본 공격이 적중한 자리에 불꽃을 튀기고 흔든다. 3타는 X자 베기가 더해진다.
static func basic_hit(host: Node, at: Vector2, facing: int, step_index: int) -> void:
	var i: int = clampi(step_index, 0, HIT_SHAKE.size() - 1)
	SparkBurst.spawn(host, at, HIT_SPARKS[i], HIT_SPARK_LENGTH, BRIGHT, 0.22, Vector2(facing, 0.0), 140.0)
	ScreenFx.shake(host, HIT_SHAKE[i], HIT_SHAKE_TIME)
	if i == HIT_SHAKE.size() - 1:
		SwordQi.cross(host, at, Q_CROSS_HALF, 5.0, RED, 0.25)


## Q: 지나간 길에 붉은 검기가 길게 남고, 맞은 적마다 X자 베기, 도착점에 충격파.
static func q_path(host: Node, start: Vector2, arrival: Vector2, hit_points: Array[Vector2]) -> void:
	SwordQi.streak(host, start, arrival, Q_WIDTH, RED, Q_LIFE)
	SwordQi.streak(host, start + Vector2(0.0, -4.0), arrival + Vector2(0.0, 4.0), Q_WIDTH * 0.5, BRIGHT, Q_LIFE * 0.8)
	for point in hit_points:
		SwordQi.cross(host, point, Q_CROSS_HALF, 5.0, RED, 0.28)
		SparkBurst.spawn(host, point, 8, HIT_SPARK_LENGTH, BRIGHT, 0.22)
	RingEffect.spawn(host, arrival, Q_ARRIVE_RING, RED)
	SparkBurst.spawn(host, arrival, 10, HIT_SPARK_LENGTH, HOT, 0.25, (start - arrival).normalized(), 90.0)
	ScreenFx.shake(host, Q_SHAKE, Q_SHAKE_TIME)
	ScreenFx.flash(host, Color(FLASH_RED, 0.12), 0.1)


## Shift: 달처럼 살짝 휜 궤적을 그리고 출발점과 도착점에 초승달을 남긴다.
static func shift(host: Node, start: Vector2, arrival: Vector2, facing: int) -> void:
	var mid: Vector2 = (start + arrival) * 0.5
	var normal: Vector2 = (arrival - start).orthogonal().normalized()
	if normal.y > 0.0:
		normal = -normal
	var control: Vector2 = mid + normal * SHIFT_BEND * 2.0
	var points := PackedVector2Array()
	for i in SHIFT_SAMPLES + 1:
		var t: float = float(i) / SHIFT_SAMPLES
		points.append(start.lerp(control, t).lerp(control.lerp(arrival, t), t))
	SwordQi.line(host, points, SHIFT_WIDTH, BRIGHT, SHIFT_LIFE)
	MoonGlyph.spawn(host, start, SHIFT_MOON, MOON, 0.35, 0.0, -facing)
	MoonGlyph.spawn(host, arrival, SHIFT_MOON, MOON, 0.35, 0.0, facing)
	SparkBurst.spawn(host, arrival, 8, HIT_SPARK_LENGTH, HOT, 0.22)
	ScreenFx.shake(host, SHIFT_SHAKE, Q_SHAKE_TIME)


## G를 찍는 순간: 위에서 아래로 내리꽂는 검기와 인장이 붙는다.
static func brand_cast(host: Node, target: Enemy, delay: float) -> void:
	var center: Vector2 = target.global_position + Vector2(0.0, -20.0)
	MoonSigil.attach(target, delay)
	SwordQi.streak(host, center + Vector2(0.0, -BRAND_BEAM_HEIGHT), center + Vector2(0.0, 12.0), 8.0, RED, 0.3)
	SparkBurst.spawn(host, center, 10, HIT_SPARK_LENGTH, BRIGHT, 0.25)
	ScreenFx.shake(host, 2.0, 0.12)


## 표식이 터지는 자리의 불꽃. 터진 개수가 많을수록 크다. (G, R 공통)
static func mark_burst(host: Node, at: Vector2, count: int) -> void:
	SparkBurst.spawn(host, at, 6 + count * 2, HIT_SPARK_LENGTH + count * 4.0, BRIGHT, 0.3)
	MoonGlyph.spawn(host, at, 8.0 + count * 2.0, MOON, 0.35, randf_range(-40.0, 40.0), 1 if randf() < 0.5 else -1, 1.8)


## G의 자동 폭발: 큰 파동과 달 파편, 강한 흔들림과 번쩍임.
static func brand_burst(host: Node, at: Vector2) -> void:
	RingEffect.spawn(host, at, BURST_RING, RED)
	MoonGlyph.spawn(host, at, BURST_MOON, MOON, 0.45, -15.0, 1, 1.6)
	SwordQi.cross(host, at, BURST_RING * 0.5, 6.0, RED, 0.3)
	SparkBurst.spawn(host, at, 18, BURST_RING * 0.7, HOT, 0.35)
	ScreenFx.shake(host, BURST_SHAKE, 0.25)
	ScreenFx.flash(host, Color(FLASH_RED, 0.22), 0.18)


## R: 화면이 번쩍이며 붉은 달이 떠오르고, 검기가 사방으로 뻗고 파동이 두 겹으로 퍼진다.
static func moon_burst(host: Node, center: Vector2, radius: float) -> void:
	ScreenFx.flash(host, Color(FLASH_RED, 0.45), R_FLASH_TIME)
	ScreenFx.shake(host, R_SHAKE, R_SHAKE_TIME)
	MoonGlyph.spawn(host, center + Vector2(0.0, -R_MOON_LIFT), R_MOON_RADIUS, MOON, 0.7, -20.0, 1, 1.3)
	RingEffect.spawn(host, center, radius, RED)
	RingEffect.spawn(host, center, radius * R_SECOND_RING_RATIO, BRIGHT)
	for i in R_RAYS:
		var dir: Vector2 = Vector2.from_angle(TAU * i / R_RAYS)
		SwordQi.streak(host, center + dir * R_RAY_START, center + dir * radius, 7.0, RED, 0.4)
	SparkBurst.spawn(host, center, 24, radius * 0.5, HOT, 0.4)


## 각성 중 1초 틱: 범위가 한 번 숨 쉬듯 번진다.
static func awake_tick(host: Node, center: Vector2, radius: float) -> void:
	RingEffect.spawn(host, center, radius, RED, RingEffect.TICK_ALPHA)


## 각성이 끝나는 순간의 작은 번쩍임
static func awake_end(host: Node, center: Vector2, radius: float) -> void:
	RingEffect.spawn(host, center, radius * 0.5, BRIGHT, 0.6)
	ScreenFx.flash(host, Color(FLASH_RED, 0.1), 0.15)


## F 자세에 들어가는 순간
static func stance(host: Node, center: Vector2) -> void:
	RingEffect.spawn(host, center, 26.0, BRIGHT, 0.8)
	SparkBurst.spawn(host, center, 8, 16.0, HOT, 0.2)


## F 반격: 번쩍이는 X자 베기와 충격, 뒤로 이어지는 검기.
static func counter(host: Node, target_center: Vector2, from: Vector2, arrival: Vector2) -> void:
	ScreenFx.flash(host, Color(FLASH_WHITE, 0.3), 0.12)
	ScreenFx.shake(host, COUNTER_SHAKE, 0.2)
	SwordQi.cross(host, target_center, COUNTER_CROSS_HALF, 7.0, RED, 0.35)
	SparkBurst.spawn(host, target_center, 14, HIT_SPARK_LENGTH * 1.4, HOT, 0.3)
	RingEffect.spawn(host, target_center, 40.0, RED)
	SwordQi.streak(host, from, arrival, Q_WIDTH * 0.8, RED, Q_LIFE)
