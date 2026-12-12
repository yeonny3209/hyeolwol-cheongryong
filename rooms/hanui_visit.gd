class_name HanuiVisit
extends Node2D
## 보스 뒤 막간의 하늬 (GDD 2장: 하늬는 필드에서 따라다니지 않고 쉼터와 컷신에서 만난다).
## 바람이 몰려들며 하늬가 단풍 곁에 내려서고, 이야기를 나눈 뒤 다시 바람으로 흩어진다.
## 이야기하는 동안에는 게임이 멈추고, 흩어지기 시작하면 다시 움직일 수 있다.

## 끝났다. told는 대사를 끝까지 나눴는가 (단풍이 쓰러져 있었으면 거짓).
signal done(told: bool)

## 공중에 있던 단풍이 땅에 내려서기를 기다리는 가장 긴 시간
const LANDING_WAIT: float = 1.5
const ARRIVE_TIME: float = 0.8
const LEAVE_TIME: float = 0.9
## 단풍에게서 떨어져 서는 거리
const SIDE_GAP: float = 40.0
## 내려앉기 시작하는 높이와, 흩어질 때 떠오르는 높이
const DROP: float = 28.0
## 설 땅을 찾는 범위 (단풍의 발 높이에서 위아래로)
const PROBE_UP: float = 24.0
const PROBE_DOWN: float = 64.0
## 사이에 벽이 있는지 볼 때 쓰는 높이 (발에서 위로)
const PROBE_BODY: float = 12.0
## 땅(4)과 이야기 벽(16). 적의 땅울림이 땅을 찾을 때와 같다.
const GROUND_MASK: int = 4 + 16
## 몸을 감도는 바람 줄기
const STREAKS: int = 7
const STREAK_ARC: float = 1.3
const STREAK_NEAR: float = 9.0
const STREAK_FAR: float = 54.0
const STREAK_SPIN: float = 2.4
const BODY_MIDDLE: float = -16.0

var _lines: Array = []
var _player: Player
var _center_x: float = 0.0
var _clock: float = 0.0
var _facing: int = -1
var _lift: float = DROP
## 0이면 바람이 하늬 몸에 다 스며든 것, 1이면 바람이 가장 넓게 퍼진 것
var _gust: float = 1.0
var _figure: Node2D


## center_x는 싸움터 가운데. 하늬는 단풍에게서 싸움터 가운데 쪽에 내려선다.
static func play(player: Player, lines: Array, center_x: float) -> HanuiVisit:
	var visit := HanuiVisit.new()
	visit._lines = lines
	visit._player = player
	visit._center_x = center_x
	player.get_parent().add_child(visit)
	return visit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_figure = Node2D.new()
	_figure.modulate.a = 0.0
	_figure.draw.connect(func() -> void: HanuiArt.paint(_figure, Vector2(0.0, -_lift), _clock, _facing))
	add_child(_figure)
	visible = false
	_run()


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()
	_figure.queue_redraw()


func _run() -> void:
	await _wait_for_landing()
	if not _player_ready():
		_finish(false)
		return
	_stand_beside()
	visible = true
	get_tree().paused = true
	Sfx.play(&"dash")
	await _blend(_arrive, ARRIVE_TIME)
	var box: DialogueBox = DialogueBox.play(self, _lines, true)
	await box.finished
	get_tree().paused = false
	Sfx.play(&"dash")
	await _blend(_leave, LEAVE_TIME)
	_finish(true)


func _finish(told: bool) -> void:
	done.emit(told)
	queue_free()


func _player_ready() -> bool:
	return is_instance_valid(_player) and _player.health > 0


func _wait_for_landing() -> void:
	var waited: float = 0.0
	while waited < LANDING_WAIT and _player_ready() and not _player.is_on_floor():
		await get_tree().physics_frame
		waited += get_physics_process_delta_time()


## 싸움터 가운데 쪽에 설 땅이 있으면 거기, 없으면 반대쪽, 그래도 없으면 단풍과 같은 높이에 선다.
func _stand_beside() -> void:
	var feet: Vector2 = _player.global_position
	var side: int = 1 if feet.x < _center_x else -1
	var spot: Vector2 = _ground_near(feet, side)
	if spot == Vector2.INF:
		side = -side
		spot = _ground_near(feet, side)
	if spot == Vector2.INF:
		spot = feet + Vector2(side * SIDE_GAP, 0.0)
	global_position = spot
	_facing = -side
	_player.face(side)


func _ground_near(feet: Vector2, side: int) -> Vector2:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var x: float = feet.x + side * SIDE_GAP
	var body: Vector2 = Vector2(0.0, -PROBE_BODY)
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(feet + body, Vector2(x, feet.y) + body, GROUND_MASK)).is_empty():
		return Vector2.INF
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, feet.y - PROBE_UP), Vector2(x, feet.y + PROBE_DOWN), GROUND_MASK))
	return Vector2.INF if hit.is_empty() else hit["position"] as Vector2


## 멈춘 동안에도 흐르도록 이 노드에 묶인 트윈을 쓴다 (이 노드는 멈추지 않는다).
func _blend(step: Callable, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(step, 0.0, 1.0, duration)
	await tween.finished


## 바람이 모여들며 위에서 내려앉는다
func _arrive(t: float) -> void:
	_figure.modulate.a = t
	_lift = DROP * (1.0 - ease(t, 0.4))
	_gust = 1.0 - t


## 바람으로 풀려 떠오르며 흩어진다
func _leave(t: float) -> void:
	_figure.modulate.a = 1.0 - t
	_lift = -DROP * ease(t, 2.0)
	_gust = t


func _draw() -> void:
	if _gust <= 0.0:
		return
	var middle := Vector2(0.0, BODY_MIDDLE - _lift)
	var radius: float = lerpf(STREAK_NEAR, STREAK_FAR, _gust)
	for i in STREAKS:
		var start: float = i * TAU / STREAKS + _clock * STREAK_SPIN
		var points := PackedVector2Array()
		for k in 6:
			var a: float = start + STREAK_ARC * k / 5.0
			var r: float = radius * (1.0 - 0.12 * k)
			points.append(middle + Vector2(cos(a) * r, sin(a) * r * 0.6))
		draw_polyline(points, Color(HanuiArt.WIND, 0.75 * _gust), 1.2)
