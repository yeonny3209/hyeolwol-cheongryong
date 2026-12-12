@tool
class_name BossArena
extends RoomArea
## 보스 싸움터. 플레이어가 들어서면 문을 닫고 보스를 깨운다. 보스가 쓰러지면 기록하고, 보상을 주고, 문을 연다.
## 이미 쓰러뜨린 보스는 다시 나오지 않는다. (GDD 3.1: 다음 구역 문은 보스 처치로 열린다)

## 보스를 쓰러뜨리고 보상 알림까지 띄웠다. 최종 보스 뒤의 엔딩이 이 신호를 듣는다.
signal finished(zone: int, banner: UnlockBanner)

const OPEN_DELAY: float = 1.4
## 마지막 보스가 쓰러지는 모습을 잠깐 보여 준 뒤 엔딩으로 넘어간다
const ENDING_DELAY: float = 2.4

@export var boss_path: NodePath
@export var gate_paths: Array[NodePath] = []

var _boss: Boss
var _zone: int = 1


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
	if _boss == null or _boss.fighting or _boss.is_dead:
		return
	for gate in _gates():
		gate.close()
	_boss.start_fight()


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
	GameState.grant(rewards)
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
