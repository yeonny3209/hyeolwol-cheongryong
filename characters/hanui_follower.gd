class_name HanuiFollower
extends Node2D
## 단풍을 따라 떠다니는 하늬 (GDD 2.10). 바람의 아이라 땅을 밟지 않고, 맞지도 싸우지도 않는다.
## - 단풍의 등 뒤 위에서 바람을 타고 따라온다. 쉼터의 하늬 자리에 다가가면 그 곁에 내려앉는다.
## - 바람 읽기를 얻은 뒤에는 가까운 금 간 벽 쪽으로 바람 줄기를 흘려 숨은 길을 알려 준다. (GDD 3.2)
## - 보스와 싸우는 동안에는 처음에 공략을 한 번 일러 주고, 보스가 큰 공격 뒤 틈을 보이면 "지금!"이라고 외친다. (GDD 3.5)
## 프롤로그 바람집에서 만난 뒤부터 함께 다닌다 (Story.SEEN_BEAT % "wind_house").

const GROUP: StringName = &"hanui_follower"
const MET_KEY: StringName = &"wind_house"
## 단풍의 발 기준으로 떠 있는 자리 (단풍이 보는 쪽의 반대편 위)
const BEHIND: Vector2 = Vector2(-20.0, -34.0)
const FOLLOW_RATE: float = 4.5
const LAND_RATE: float = 6.0
## 이보다 멀어지면(문을 지나 막 들어왔을 때 등) 바로 곁으로 옮긴다
const SNAP_DISTANCE: float = 360.0
const FLOAT_BOB: float = 3.0
const FLOAT_BOB_SPEED: float = 2.1
## 금 간 벽을 알려 주는 거리와, 알려 줄 때 흐르는 바람 줄기
const CUE_RANGE: float = 170.0
const CUE_RATE: float = 3.0
const CUE_STREAKS: int = 5
const CUE_COLOR: Color = Color(0.70, 0.95, 0.92)
## 말풍선
const SAY_TIME: float = 1.7
const SAY_SIZE: int = 10
const SAY_LIFT: float = 44.0
const Z: int = 3

var _player: Player
var _clock: float = 0.0
var _facing: int = 1
## 쉼터에 내려앉을 자리 (발 아래). INF면 단풍을 따라 떠다닌다.
var _land: Vector2 = Vector2.INF
var _say_text: String = ""
var _say_left: float = 0.0
var _cue: float = 0.0
var _cue_to: Vector2 = Vector2.ZERO
var _cued_walls: Dictionary = {}
var _watched: Array[Boss] = []


## 이 방의 하늬. 아직 만나지 않았거나 수련장이면 null이다.
static func find(tree: SceneTree) -> HanuiFollower:
	# 떠나는 방의 하늬(지워질 차례)는 건너뛴다
	for node in tree.get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion():
			return node as HanuiFollower
	return null


## 프롤로그 바람집에서 하늬를 만났는가. 세이브 없이 연 시험 방에서는 함께 다니지 않는다.
static func met() -> bool:
	return SaveManager.data != null and SaveManager.data.has_seen(Story.SEEN_BEAT % MET_KEY)


## 방에 하늬를 붙인다. 단풍 곁에서 시작한다.
static func attach(room: Node, player: Player) -> HanuiFollower:
	# 방을 옮기는 순간 앞 방의 하늬가 아직 남아 있을 수 있으므로 이 방에 붙은 하늬만 쓴다
	var existing: HanuiFollower = find(room.get_tree())
	if existing != null and room.is_ancestor_of(existing):
		return existing
	var follower := HanuiFollower.new()
	follower.name = &"HanuiFollower"
	follower._player = player
	room.add_child(follower)
	follower.global_position = follower._float_spot()
	return follower


func _ready() -> void:
	add_to_group(GROUP)
	z_index = Z
	# 대화창이 게임을 멈춰도 하늬는 숨 쉬듯 흔들린다
	process_mode = Node.PROCESS_MODE_ALWAYS


## 쉼터의 하늬 자리 곁에 내려앉는다.
func land_at(feet: Vector2) -> void:
	_land = feet


## 다시 단풍을 따라 떠다닌다.
func follow() -> void:
	_land = Vector2.INF


func is_landed() -> bool:
	return _land != Vector2.INF


## 머리 위 말풍선
func say(text: String, time: float = SAY_TIME) -> void:
	_say_text = text
	_say_left = time


## 보스 싸움이 시작되면 싸움터가 부른다. 처음에 공략을 한 번 일러 주고, 틈이 날 때마다 외친다.
func watch(boss: Boss, hint: String) -> void:
	if boss == null or boss in _watched:
		return
	_watched.append(boss)
	boss.opening.connect(_on_boss_opening)
	boss.hint.connect(_on_boss_hint)
	if hint != "":
		say(hint, SAY_TIME * 1.8)


func _on_boss_opening(_boss: Monster) -> void:
	if _say_left <= 0.0:
		say(Story.CUES[randi() % Story.CUES.size()], SAY_TIME * 0.7)


## 보스의 규칙이 드러나면 앞의 말을 끊고 먼저 알려 준다
func _on_boss_hint(key: StringName) -> void:
	var line: String = String(Story.MECHANIC_CUES.get(key, ""))
	if line != "":
		say(line)


func _process(delta: float) -> void:
	_clock += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
		if _player == null:
			return
	if get_tree().paused:
		queue_redraw()
		return
	_say_left = maxf(_say_left - delta, 0.0)
	_drift(delta)
	_look_for_walls(delta)
	queue_redraw()


func _drift(delta: float) -> void:
	var goal: Vector2 = _land if is_landed() else _float_spot()
	if global_position.distance_to(goal) > SNAP_DISTANCE:
		global_position = goal
	var rate: float = LAND_RATE if is_landed() else FOLLOW_RATE
	global_position = global_position.lerp(goal, 1.0 - exp(-rate * delta))
	var toward: float = _player.global_position.x - global_position.x
	if is_landed() and absf(toward) > 4.0:
		_facing = 1 if toward > 0.0 else -1
	elif not is_landed():
		_facing = _player.facing


func _float_spot() -> Vector2:
	var bob: float = sin(_clock * FLOAT_BOB_SPEED) * FLOAT_BOB
	return _player.global_position + Vector2(BEHIND.x * _player.facing, BEHIND.y + bob)


## 바람 읽기를 얻었으면 가까운 금 간 벽 쪽으로 바람 줄기를 흘린다. 처음 알아챘을 때 한마디 한다.
func _look_for_walls(delta: float) -> void:
	var target: SecretWall = null
	if GameState.has_ability(GameState.ABILITY_WIND_READ) and SaveManager.data != null:
		var best: float = CUE_RANGE
		for node in get_tree().get_nodes_in_group(SecretWall.GROUP):
			var wall := node as SecretWall
			var center: Vector2 = wall.global_position + wall.size * 0.5
			var distance: float = center.distance_to(_player.global_position)
			if distance < best:
				best = distance
				target = wall
	_cue = move_toward(_cue, 1.0 if target != null else 0.0, CUE_RATE * delta)
	if target == null:
		return
	_cue_to = target.global_position + target.size * 0.5
	var key: String = target.key()
	if not _cued_walls.has(key):
		_cued_walls[key] = true
		say("바람이 저 벽 너머로 새어 나가!")
		Sfx.play(&"cr_apply", 1.4, -12.0)


func _draw() -> void:
	if _cue > 0.01:
		_draw_cue()
	HanuiArt.paint(self, Vector2.ZERO, _clock, _facing, not is_landed())
	if _say_left > 0.0 and _say_text != "":
		var alpha: float = minf(_say_left * 4.0, 1.0)
		MenuType.write_over_art(self, MenuType.TEXT, _say_text, Vector2(0.0, -SAY_LIFT), SAY_SIZE, Color(MenuType.PAPER, alpha), 3)


## 하늬에게서 금 간 벽까지 바람 줄기가 흐른다
func _draw_cue() -> void:
	var to: Vector2 = _cue_to - global_position
	for i in CUE_STREAKS:
		var t: float = fmod(_clock * 0.8 + float(i) / CUE_STREAKS, 1.0)
		var at: Vector2 = Vector2(0.0, -16.0).lerp(to, t) + Vector2(0.0, sin(t * TAU + i) * 6.0)
		var tail: Vector2 = at - to.normalized() * 10.0
		draw_line(tail, at, Color(CUE_COLOR, 0.55 * _cue * sin(t * PI)), 1.2)
	draw_circle(to, 10.0 + sin(_clock * 4.0) * 2.0, Color(CUE_COLOR, 0.10 * _cue))
