extends Node
## 방 전환·재도전 검사. 수련장과 본편을 같은 실행에서 별도 시험 폴더로 검증한다.
const TEST_DIR := "user://_test/combat_travel"
const ZONE := "res://rooms/zone_1/z1_01.tscn"
const PRACTICE := "res://rooms/test_room.tscn"
const BOSS := "res://rooms/zone_1/z1_09.tscn"
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("TRAVEL ", label, " ", ok)
	if not ok:
		_failed += 1
		push_error(label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _arrived(path: String, previous: int = 0) -> bool:
	for i in 480:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene is Room and scene.scene_file_path == path and scene.get_instance_id() != previous:
			await _frames(3)
			return true
	_check(false, "장면 전환 시간 초과 " + path)
	return false


func _run() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
	if err != OK:
		get_tree().quit(1)
		return
	SaveManager.directory = TEST_DIR
	Settings.directory = TEST_DIR
	Settings.assist = false
	SaveManager.data = null
	GameState.concept = GameState.CONCEPT_HYEOLWOL
	await _practice()
	if _failed == 0:
		await _journey()
	SaveManager.stop_playing()
	# 먹 전환과 사망 연출이 모두 끝난 뒤 방과 재생 중인 소리를 해제한다.
	await _frames(90)
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	await _frames(2)
	Music.stop(0.0)
	Ambience.stop(0.0)
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
		for voice in get_tree().root.find_children("*", kind, true, false):
			voice.stop()
	for i in 5:
		await get_tree().process_frame
		OS.delay_msec(12)
	print("TRAVEL_CHECKS failures=", _failed)
	get_tree().quit(1 if _failed else 0)


func _practice() -> void:
	get_tree().change_scene_to_file("res://tests/practice/launch.tscn")
	if not await _arrived(PRACTICE):
		return
	var selector := get_tree().root.get_node("ArenaSelect")
	Input.action_press(&"switch_concept")
	await _frames(3)
	Input.action_release(&"switch_concept")
	_check(GameState.concept == GameState.CONCEPT_CHEONGRYONG, "수련장 비급 전환")
	selector.call("_choose", 1)
	if not await _arrived(BOSS):
		return
	var arena := get_tree().current_scene as Room
	var id := arena.get_instance_id()
	arena.player.take_hit(arena.get_node("Boss"), 500.0, true)
	if not await _arrived(BOSS, id):
		return
	var retry := get_tree().current_scene as Room
	_check(retry.player.health == retry.player.max_health and GameState.concept == GameState.CONCEPT_CHEONGRYONG, "같은 보스 재도전·체력 복귀")
	selector.call("_choose", 0)
	if not await _arrived(PRACTICE):
		return
	_check(SaveManager.data == null and GameState.practice, "수련장 복귀·슬롯 분리")
	selector.queue_free()
	await _frames(2)


func _journey() -> void:
	if not SaveManager.new_game(0, GameState.CONCEPT_HYEOLWOL):
		_check(false, "시험용 슬롯")
		return
	SaveManager.data.rest_at(ZONE + "#DoorL1")
	_check(SaveManager.save() and SaveManager.continue_game(0), "시험 슬롯 저장·이어하기")
	GameState.arrival = &"DoorL1"
	GameState.carried_health = -1.0
	get_tree().change_scene_to_file(ZONE)
	if not await _arrived(ZONE):
		return
	var room := get_tree().current_scene as Room
	var door := room.get_node("DoorR1") as RoomDoor
	var next := door.target_room
	room.player.set_health(70.5)
	room.player.regen_elapsed = 0.4
	room.player.global_position = door.global_position + Vector2(6.0, door.size.y - 1.0)
	if not await _arrived(next):
		return
	var other := get_tree().current_scene as Room
	_check(other.player.health == 70.5 and other.player.regen_elapsed >= 0.4, "문 이동·남은 체력과 회복 시간")
	await _frames(90)
	other.player.take_hit(other, 500.0, true)
	if not await _arrived(ZONE):
		return
	var home := get_tree().current_scene as Room
	_check(home.player.health == home.player.max_health and GameState.concept == GameState.CONCEPT_HYEOLWOL, "본편 사망·저장된 위치와 비급 복귀")
	_check(SaveManager.peek(0).last_shelter == ZONE + "#DoorL1", "저장된 복귀점 유지")
