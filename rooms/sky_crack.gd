class_name SkyCrack
extends Node2D
## 설송암 하늘의 금빛 실금 (GDD 2.6, 2.9). 프롤로그에서 '하늘의 금' 장면을 본 뒤로 하늘 한쪽에 보인다.
## 설송이 기침하면(MasterNpc가 sky_crack 무리를 부른다) 금이 잠시 줄었다가 천천히 다시 벌어진다.
## 설송이 열한 해 전 하늘을 벤 사람이라는 것을 두 번째 판에서야 알아챌 수 있게 숨겨 둔 연출이다.

const GROUP: StringName = &"sky_crack"
const SEEN_KEY: String = "crack"
## 금이 시작하는 자리(화면 좌표)와 마디마다 뻗는 방향
const ORIGIN: Vector2 = Vector2(456.0, 26.0)
const STEP: Vector2 = Vector2(-12.0, 8.0)
const SEGMENTS: int = 10
const JITTER: float = 5.0
const SHAPE_SEED: int = 11
## 곁가지: 몇 번째 마디에서, 어느 쪽으로
const TWIGS: Array[Vector3] = [Vector3(3.0, 9.0, -7.0), Vector3(6.0, -8.0, 8.0), Vector3(8.0, 7.0, 9.0)]
const CORE: Color = Color(1.0, 0.90, 0.56)
const GLOW: Color = Color(1.0, 0.74, 0.34, 0.20)
const CORE_WIDTH: float = 1.4
const GLOW_WIDTH: float = 5.0
## 장면을 본 뒤 드러나는 빠르기, 기침에 줄어드는 몫과 되돌아오는 빠르기(초당)
const APPEAR_RATE: float = 0.6
const CALM_SHRINK: float = 0.6
const CALM_RECOVER: float = 0.35
const FLICKER_SPEED: float = 3.1
## 먼 하늘이라 카메라를 아주 조금만 따라간다
const PARALLAX: float = 0.02

var _points: PackedVector2Array = PackedVector2Array()
var _shown: float = 0.0
var _calm: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_points = shape()
	_shown = 1.0 if _visible_now() else 0.0


## 늘 같은 모양의 금 (방을 옮겨도 하늘의 금은 그대로다)
static func shape() -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SHAPE_SEED
	var points := PackedVector2Array([ORIGIN])
	for i in SEGMENTS:
		var jitter := Vector2(rng.randf_range(-JITTER, JITTER), rng.randf_range(-JITTER, JITTER))
		points.append(points[-1] + STEP + jitter)
	return points


## 설송의 기침 (MasterNpc가 무리로 부른다)
func cough() -> void:
	_calm = 1.0


## 지금 보이는 금의 길이 몫 (0~1). 시험에서 읽는다.
func reach() -> float:
	return (1.0 - CALM_SHRINK * _calm) * _shown


func _visible_now() -> bool:
	return SaveManager.data == null or SaveManager.data.has_seen(Story.SEEN_BEAT % SEEN_KEY)


func _process(delta: float) -> void:
	_clock += delta
	_shown = move_toward(_shown, 1.0 if _visible_now() else 0.0, APPEAR_RATE * delta)
	_calm = move_toward(_calm, 0.0, CALM_RECOVER * delta)
	var camera: Vector2 = -get_viewport().canvas_transform.origin
	position = Vector2(-camera.x * PARALLAX, 0.0)
	queue_redraw()


func _draw() -> void:
	var amount: float = reach()
	if amount <= 0.01:
		return
	var line: PackedVector2Array = _cut(_points, amount)
	var flicker: float = 0.8 + 0.2 * sin(_clock * FLICKER_SPEED)
	draw_polyline(line, Color(GLOW, GLOW.a * _shown), GLOW_WIDTH)
	draw_polyline(line, Color(CORE, flicker * _shown), CORE_WIDTH)
	for twig in TWIGS:
		var at: int = int(twig.x)
		if at < line.size() - 1:
			draw_line(line[at], line[at] + Vector2(twig.y, twig.z), Color(CORE, 0.6 * flicker * _shown), 1.0)


## 앞에서부터 amount 몫만큼의 꺾은선. 마지막 마디는 중간에서 끊는다.
static func _cut(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	var length: float = amount * (points.size() - 1)
	var whole: int = int(length)
	var cut := PackedVector2Array()
	for i in mini(whole + 1, points.size()):
		cut.append(points[i])
	if whole < points.size() - 1:
		cut.append(points[whole].lerp(points[whole + 1], length - whole))
	return cut
