class_name Room
extends Node2D
## 방 하나. 방 씬에는 지형, 문, 쉼터, 적만 두고 플레이어와 카메라, HUD는 여기서 붙인다. (CLAUDE.md: 씬은 얇게)
## 문을 지나면 방 씬을 통째로 바꾸므로, 남은 체력과 설 자리는 GameState에 맡겨 다음 방에 넘긴다.

const PLAYER_SCENE: PackedScene = preload("res://characters/player.tscn")
const TUNING: Tuning = preload("res://data/tuning.tres")
## 새로 시작하거나 쉼터를 한 번도 쓰지 않았을 때 서는 방과 자리
## 새 게임은 프롤로그 설송암 앞마당에서 시작한다 (GDD 2.6)
const START_SCENE: String = "res://rooms/zone_0/z0_01.tscn"
const START_MARK: StringName = &"Start"
## 쉼터 자리는 "방 씬 경로#쉼터 노드 이름"으로 세이브에 적는다
const PLACE_SEPARATOR: String = "#"
const VEIL_PACE: float = 0.45
const DEATH_FADE_TIME: float = 0.6
const DEATH_MUSIC_FADE: float = 1.2
## 쓰러지는 순간: 붉은 번쩍임, 흔들림, 먹물
const DEATH_FLASH: Color = Color(0.55, 0.0, 0.04, 0.55)
const DEATH_FLASH_LIFE: float = 0.6
const DEATH_SHAKE: float = 0.55
const DEATH_INK: int = 18
const DEATH_INK_COLOR: Color = Color(0.03, 0.01, 0.03, 0.95)
const DEATH_BODY: Vector2 = Vector2(0.0, -20.0)
## 한 프레임에 이보다 멀리 옮겨졌으면 걸은 것이 아니라 순간이동이다 (달리기는 한 프레임에 3px 남짓)
const SAFE_CONFIRM_DISTANCE: float = 8.0
## 방 양옆 바깥에 세우는 보이지 않는 벽. 통과 불가 벽(BLOCK_STORY)이라 Shift 같은 순간이동도 방 밖으로 나가지 못한다. (GDD 3.3)
const EDGE_LAYER: int = 16
const EDGE_THICKNESS: float = 32.0

## 방의 크기(px). 카메라가 이 밖을 비추지 않는다.
@export var size: Vector2 = Vector2(640, 360)
## 수련장: 이 방에서는 해금과 상관없이 모든 기술을 쓸 수 있다. (임시: 출시 전에 지운다)
@export var practice_room: bool = false
## 구역 번호 (0 프롤로그 설송암, 1~6, GDD 3.2). 배경과 빛깔, 지도에 쓴다. 수련장도 0이다.
@export_range(0, 6) var zone: int = 0
## 지도와 이름표에 쓰는 방 이름
@export var display_name: String = ""

var player: Player
var _safe_point: Vector2
var _safe_facing: int = 1
## 한 프레임 더 땅 위에 있는지 보고 나서 안전 지점으로 삼는다.
## 순간이동 직후에는 땅에 닿았다는 표시가 이전 자리 기준이라 가시 위를 안전하다고 잘못 적을 수 있기 때문이다.
var _pending_safe: Vector2 = Vector2.INF
var _leaving: bool = false


func _ready() -> void:
	GameState.practice = practice_room
	_restore_concept()
	_add_backdrop()
	_add_edge_walls()
	_attach_player()
	_attach_camera()
	_attach_overlays()
	if get_node_or_null("RoomNavigation") == null:
		var navigation := RoomNavigation.new()
		navigation.name = &"RoomNavigation"
		add_child(navigation)
	_place_player()
	preload("res://characters/fx/hazard_cues.gd").attach(self)
	_attach_hanui()
	_record_visit()
	_announce_zone()
	Music.play(MusicScore.zone_track(zone))
	Ambience.play_zone(zone)


## 하늘과 빛깔에 쓰는 구역 번호. 수련장은 프롤로그(0)와 겹치지 않게 따로 달밤을 쓴다.
func mood_zone() -> int:
	return ZoneMood.PRACTICE if practice_room else zone


## 수련장에서 바꿔 본 비급은 세계로 돌아오면 세이브의 비급으로 되돌린다.
func _restore_concept() -> void:
	if practice_room or SaveManager.data == null:
		return
	GameState.concept = SaveManager.data.concept


## 바람집에서 만난 뒤로 하늬는 어느 방에서나 단풍 곁을 떠다닌다 (GDD 2.10).
func _attach_hanui() -> void:
	if practice_room or not HanuiFollower.met():
		return
	HanuiFollower.attach(self, player)


## 방 이름. 세이브의 "가 본 방" 목록에 쓴다.
## 다른 방이나 쉼터로 넘어가는 중인가. 이때는 일시정지를 열지 않는다.
func is_leaving() -> bool:
	return _leaving


func room_id() -> String:
	return scene_file_path.get_file().get_basename()


## 쉼터나 문이 부른다. 다음 방 씬으로 넘어가며 arrival 자리에 선다.
func travel(scene: String, arrival: StringName) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.arrival = arrival
	GameState.carried_health = player.health
	GameState.carried_regen_elapsed = player.regen_elapsed
	player.set_physics_process(false)
	InkVeil.travel(get_tree(), scene, GameState.concept, _screen_point(player.global_position), VEIL_PACE)


## 저장된 게임을 연다. 마지막으로 쉰 쉼터가 있으면 거기서, 없으면 첫 방에서 시작한다.
static func enter_saved_game(tree: SceneTree, from: Vector2) -> void:
	var place: PackedStringArray = respawn_place()
	GameState.arrival = StringName(place[1])
	GameState.carried_health = -1
	InkVeil.travel(tree, place[0], GameState.concept, from)


## [방 씬 경로, 설 자리 이름]. 쓰러지면 이곳에서 다시 선다. (GDD 3.4: 마지막 쉼터에서 부활)
static func respawn_place() -> PackedStringArray:
	var shelter: String = SaveManager.data.last_shelter if SaveManager.data != null else ""
	var parts: PackedStringArray = shelter.split(PLACE_SEPARATOR)
	if parts.size() == 2 and ResourceLoader.exists(parts[0]):
		return parts
	return PackedStringArray([START_SCENE, String(START_MARK)])


## 탐험·단심환·부적을 합친 최대 HP. 세이브가 없으면 기본값이다.
static func saved_max_health() -> int:
	if SaveManager.data == null:
		return TUNING.PLAYER_MAX_HEALTH
	return SaveManager.data.max_health(TUNING.PLAYER_MAX_HEALTH, TUNING.PLAYER_HEALTH_CAP) + int(Loadout.bonus(&"health"))


func _physics_process(_delta: float) -> void:
	if player == null or _leaving or player.health <= 0:
		return
	if player.global_position.y > size.y + TUNING.FALL_OUT_MARGIN:
		hurt_by_hazard(null)
	elif player.is_on_floor() and not _touching_hazard():
		if _pending_safe.distance_to(player.global_position) <= SAFE_CONFIRM_DISTANCE:
			_safe_point = player.global_position
			_safe_facing = player.facing
		_pending_safe = player.global_position
	else:
		_pending_safe = Vector2.INF


## 가시와 낭떠러지: 1칸 피해 후 직전 안전 지점으로 돌아간다. (GDD 3.4)
## 피격 무적 중이어도 돌려보낸다. 가시 위에 서 있게 둘 수는 없으니까.
func hurt_by_hazard(source: Node) -> void:
	if player.health <= 0 or _leaving:
		return
	player.take_hit(source, TUNING.HAZARD_DAMAGE, true)
	if player.health > 0:
		player.velocity = Vector2.ZERO
		player.teleport_to(_safe_point, _safe_facing)


func _touching_hazard() -> bool:
	for hazard in get_tree().get_nodes_in_group(Hazard.GROUP):
		if (hazard as Hazard).overlaps_body(player):
			return true
	return false


func _add_edge_walls() -> void:
	var edges := StaticBody2D.new()
	edges.name = &"RoomEdges"
	edges.collision_layer = EDGE_LAYER
	edges.collision_mask = 0
	# 위로 뛰어올라도 넘지 못하게 방 높이의 세 배로 세운다
	var height: float = size.y * 3.0
	for x in [-EDGE_THICKNESS * 0.5, size.x + EDGE_THICKNESS * 0.5]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(EDGE_THICKNESS, height)
		shape.shape = rect
		shape.position = Vector2(x, size.y * 0.5 - size.y)
		edges.add_child(shape)
	add_child(edges)


func _add_backdrop() -> void:
	if get_node_or_null("NightBackdrop") != null:
		return
	var backdrop := NightBackdrop.new()
	backdrop.name = &"NightBackdrop"
	backdrop.zone = mood_zone()
	add_child(backdrop)
	move_child(backdrop, 0)
	# 구역의 시간대(새벽, 노을, 눈 오는 낮...)가 방 전체의 빛깔과 화면 색보정을 정한다
	var mood: ZoneMood = ZoneMood.of(mood_zone())
	var tint := CanvasModulate.new()
	tint.color = mood.ambient
	add_child(tint)
	ScreenFx.set_mood(self, mood)
	var veil := ContrastVeil.new()
	veil.name = &"ContrastVeil"
	veil.area = Rect2(Vector2.ZERO, size)
	add_child(veil)
	if mood.weather != ZoneMood.Weather.NONE or mood.front_fog > 0.0:
		var weather := WeatherLayer.new()
		weather.name = &"Weather"
		weather.mood = mood
		add_child(weather)


## 시험 방처럼 플레이어를 이미 둔 방은 그대로 쓴다.
func _attach_player() -> void:
	player = get_node_or_null("Player") as Player
	if player == null:
		player = PLAYER_SCENE.instantiate() as Player
		player.name = &"Player"
		player.max_health = saved_max_health()
		add_child(player)
	elif player.max_health != saved_max_health():
		player.set_health(saved_max_health(), saved_max_health())
	if GameState.carried_health > 0:
		player.set_health(GameState.carried_health)
		if player.health < player.max_health:
			player.regen_elapsed = GameState.carried_regen_elapsed
	GameState.carried_health = -1
	GameState.carried_regen_elapsed = 0.0
	player.died.connect(_on_player_died)


func _attach_camera() -> void:
	var camera: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		camera = CameraRig.new()
		camera.name = &"Camera2D"
		player.add_child(camera)
	if camera is CameraRig:
		(camera as CameraRig).settle()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	camera.reset_smoothing()


func _attach_overlays() -> void:
	if get_node_or_null("SkillCooldownHud") == null:
		var hud := SkillCooldownHud.new()
		hud.name = &"SkillCooldownHud"
		hud.player_path = NodePath("../Player")
		add_child(hud)
	if get_node_or_null("LowHealthVeil") == null:
		var low := LowHealthVeil.new()
		low.name = &"LowHealthVeil"
		low.player = player
		add_child(low)
	if get_node_or_null("TouchControls") == null:
		var touch := TouchControls.new()
		touch.name = &"TouchControls"
		add_child(touch)
	if get_node_or_null("PurseHud") == null:
		var purse := PurseHud.new()
		purse.name = &"PurseHud"
		add_child(purse)
	if get_node_or_null("PauseMenu") == null:
		var menu := PauseMenu.new()
		menu.name = &"PauseMenu"
		add_child(menu)
	if get_node_or_null("ConceptSwitcher") == null:
		var switcher := ConceptSwitcher.new()
		switcher.name = &"ConceptSwitcher"
		switcher.player = player
		add_child(switcher)


## 넘겨받은 자리(문, 쉼터, 시작점)에 세운다. 자리를 모르면 씬에 둔 위치 그대로다.
func _place_player() -> void:
	var mark: Node = get_node_or_null(NodePath(String(GameState.arrival))) if GameState.arrival != &"" else null
	GameState.arrival = &""
	if mark == null:
		mark = get_node_or_null(NodePath(String(START_MARK)))
	if mark != null and mark.has_method(&"arrival_point"):
		var point: Vector2 = mark.arrival_point()
		player.teleport_to(point, mark.arrival_facing())
		_hold_on_ladder(point, mark)
	elif mark is Node2D:
		player.teleport_to((mark as Node2D).global_position, 1)
	_safe_point = player.global_position
	_safe_facing = player.facing


## 위아래 문으로 들어왔으면 사다리에 매달린 채 시작한다. 사다리가 없으면 문이 정한 속도로 밀어 준다.
func _hold_on_ladder(point: Vector2, mark: Node) -> void:
	var ladder: Ladder = Ladder.find_at(get_tree(), point + Vector2(0.0, -4.0))
	if ladder != null:
		player.start_climb(ladder)
	elif mark.has_method(&"arrival_velocity"):
		player.velocity = mark.arrival_velocity()


## 수중 이동 전에 깊은 물에 빠지면 직전 안전 지점으로 돌아간다. (가시와 같은 처리, 피해는 따로 정한다)
func sink_in_water() -> void:
	if player.health <= 0 or _leaving:
		return
	if TUNING.WATER_SINK_DAMAGE > 0:
		player.take_hit(null, TUNING.WATER_SINK_DAMAGE, true)
	if player.health > 0:
		_return_to_safe_point.call_deferred()


func _return_to_safe_point() -> void:
	player.velocity = Vector2.ZERO
	player.teleport_to(_safe_point, _safe_facing)


func _exit_tree() -> void:
	# 방을 떠나 제목 화면이나 선택 화면으로 가면 화면 색보정을 기본으로 되돌린다
	ScreenFx.set_mood(self, null)


func _record_visit() -> void:
	if SaveManager.data != null:
		SaveManager.data.visit(room_id())


## 세이브가 있는 게임에서 이 구역에 처음 들어섰으면 구역 이름을 띄운다.
func _announce_zone() -> void:
	if SaveManager.data == null or practice_room or not Story.ZONE_TITLES.has(zone):
		return
	var key: String = Story.SEEN_ZONE % zone
	if SaveManager.data.has_seen(key):
		return
	SaveManager.data.see(key)
	SaveManager.save()
	ZoneTitle.play(self, Story.ZONE_TITLES[zone])


## 쓰러지면 잠깐 사라졌다가 마지막 쉼터에서 체력을 가득 채워 다시 선다. 잃는 것은 없다. (GDD 3.4)
func _on_player_died() -> void:
	if _leaving:
		return
	_leaving = true
	player.set_physics_process(false)
	# 쓰러지면 음악이 잦아들고, 쉼터에서 다시 서면 그 구역 곡이 돌아온다
	Music.stop(DEATH_MUSIC_FADE)
	Ambience.stop(DEATH_MUSIC_FADE)
	_play_death_moment()
	create_tween().tween_property(player, ^"modulate:a", 0.0, DEATH_FADE_TIME)
	await get_tree().create_timer(TUNING.DEATH_RESPAWN_DELAY).timeout
	var place: PackedStringArray = respawn_place()
	GameState.arrival = StringName(place[1])
	GameState.carried_health = -1
	InkVeil.travel(get_tree(), place[0], GameState.concept, _screen_point(player.global_position), VEIL_PACE)


func _play_death_moment() -> void:
	GameState.slow_motion(TUNING.PLAYER_DEATH_SLOW_SCALE, TUNING.PLAYER_DEATH_SLOW_TIME)
	ScreenFx.flash(self, DEATH_FLASH, DEATH_FLASH_LIFE)
	ScreenFx.shake(self, DEATH_SHAKE)
	FxField.ink(self, player.global_position + DEATH_BODY, DEATH_INK, Vector2.UP, 160.0, 120.0, DEATH_INK_COLOR)
	Sfx.play(&"hit_heavy", 0.55)


func _screen_point(world: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world
