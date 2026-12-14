@tool
class_name BossArena
extends RoomArea
## 보스 싸움터. 플레이어가 들어서면 문을 닫고 보스를 깨운다. 보스가 쓰러지면 기록하고, 보상을 주고, 문을 연다.
## 이미 쓰러뜨린 보스는 다시 나오지 않는다. (GDD 3.1: 다음 구역 문은 보스 처치로 열린다)
## 세이브가 있는 게임에서는 처음 마주칠 때 보스와 말을 주고받고, 쓰러뜨린 뒤에는 하늬가 바람을 타고 내려와
## 막간 이야기를 나눈다 (GDD 2장). 막간을 보기 전에 쓰러졌으면 싸움터를 다시 지날 때 보여 준다.

## 보스를 쓰러뜨리고 보상 알림까지 띄웠다. 최종 보스 뒤의 엔딩이 이 신호를 듣는다.
signal finished(zone: int, banner: UnlockBanner)

const OPEN_DELAY: float = 1.4
## 싸움이 시작되면 보스 곡이 바로 들어오고, 쓰러뜨리면 잦아든 뒤 막간을 지나 구역 곡이 천천히 돌아온다
const BOSS_MUSIC_FADE: float = 0.8
const GATE_SILENCE_FADE: float = 1.0
const VICTORY_SILENCE_FADE: float = 1.5
const ZONE_MUSIC_RETURN: float = 3.0
## 마지막 보스가 쓰러지는 모습을 잠깐 보여 준 뒤 엔딩으로 넘어간다
const ENDING_DELAY: float = 2.4

@export var boss_path: NodePath
@export var gate_paths: Array[NodePath] = []

var _boss: Boss
var _zone: int = 1
## 처음 마주칠 때의 대사가 흐르는 중이다
var _greeting: bool = false
## 막간 장면이 흐르는 중이다
var _telling: bool = false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_boss = get_node_or_null(boss_path) as Boss
	if _boss == null:
		return
	var data: BossData = _boss.boss_data()
	_zone = data.zone if data != null else 1
	if GameState.boss_defeated(_zone):
		_boss.queue_free()
		_boss = null
		return
	_boss.defeated.connect(_on_defeated)


func _player_entered(_player: Player) -> void:
	if _boss == null:
		if _owes_aftermath():
			_tell_aftermath()
		return
	if _boss.fighting or _boss.is_dead or _greeting:
		return
	for gate in _gates():
		gate.close()
	# 문이 닫히면 구역 곡이 잦아들고, 보스가 고요 속에서 말한다. 싸움이 시작되면 보스 곡이 들어온다.
	Music.stop(GATE_SILENCE_FADE)
	if _unseen(Story.SEEN_BOSS_INTRO) and not Story.boss_intro(_zone).is_empty():
		await _greet()
	if is_instance_valid(_boss) and not _boss.is_dead:
		_boss.start_fight()
		Music.play(MusicScore.BOSS, BOSS_MUSIC_FADE)


## 처음 마주칠 때 보스와 단풍이 말을 주고받는다. 그동안 게임은 멈춰 있다.
func _greet() -> void:
	_greeting = true
	var box: DialogueBox = DialogueBox.play(self, Story.boss_intro(_zone), true)
	await box.finished
	_remember(Story.SEEN_BOSS_INTRO)
	_greeting = false


## 바람을 타고 하늬가 내려와 막간 이야기를 나눈다. 끝까지 나눴을 때만 본 것으로 적는다.
func _tell_aftermath() -> void:
	var lines: Array = Story.after_boss(_zone, GameState.concept)
	var owner_room: Room = room()
	if lines.is_empty() or owner_room == null or owner_room.player == null or _telling:
		return
	_telling = true
	var visit: HanuiVisit = HanuiVisit.play(owner_room.player, lines, global_position.x + size.x * 0.5)
	var told: bool = await visit.done
	_telling = false
	if told:
		_remember(Story.SEEN_AFTER_BOSS)


## 세이브가 있는 게임에서 아직 보지 않은 장면인가. 시험으로 방만 열었을 때는 이야기를 건너뛴다.
func _unseen(scene_key: String) -> bool:
	return SaveManager.data != null and not SaveManager.data.has_seen(scene_key % _zone)


## 보스를 쓰러뜨렸지만 막간을 아직 보지 못했다. 이 기능 전에 쓰러뜨린 세이브는 볼 차례 표시가 없어 건너뛴다.
func _owes_aftermath() -> bool:
	return SaveManager.data != null and SaveManager.data.has_seen(Story.DUE_AFTER_BOSS % _zone) and _unseen(Story.SEEN_AFTER_BOSS)


func _remember(scene_key: String) -> void:
	if SaveManager.data == null:
		return
	SaveManager.data.see(scene_key % _zone)
	SaveManager.save()


func _gates() -> Array[Gate]:
	var found: Array[Gate] = []
	for path in gate_paths:
		var gate := get_node_or_null(path) as Gate
		if gate != null:
			found.append(gate)
	return found


func _on_defeated(_fallen: Boss) -> void:
	var rewards: Array = GameState.BOSS_REWARDS.get(_zone, [])
	if SaveManager.data != null:
		SaveManager.data.defeat_boss(GameState.BOSS_ID % _zone)
		if not Story.after_boss(_zone, GameState.concept).is_empty():
			SaveManager.data.see(Story.DUE_AFTER_BOSS % _zone)
	GameState.grant(rewards)
	Music.stop(VICTORY_SILENCE_FADE)
	if _zone == GameState.FINAL_ZONE:
		await get_tree().create_timer(ENDING_DELAY).timeout
		Ending.begin(get_tree())
		return
	await get_tree().create_timer(OPEN_DELAY).timeout
	for gate in _gates():
		gate.open()
	for node in get_tree().get_nodes_in_group(Gate.GROUP):
		var gate := node as Gate
		if gate.opens == Gate.Opens.BOSS and gate.boss_zone == _zone:
			gate.open()
	var banner: UnlockBanner = UnlockBanner.open_for(self, rewards)
	finished.emit(_zone, banner)
	if banner != null:
		await banner.closed
	# 하늬의 막간에도 구역 곡이 낮게 흐르도록 알림을 닫으면 바로 돌아오게 한다
	# 결투 번호는 구역이 아니므로 곡은 방의 구역을 따른다
	var owner_room: Room = room()
	Music.play(MusicScore.zone_track(owner_room.zone if owner_room != null else _zone), ZONE_MUSIC_RETURN)
	if _unseen(Story.SEEN_AFTER_BOSS):
		_tell_aftermath()
