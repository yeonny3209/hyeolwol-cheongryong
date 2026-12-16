extends Node
## 세이브 슬롯 3개를 JSON으로 읽고 쓴다. (GDD 11.2) 값의 모양과 규칙은 SaveData가 맡는다.
## 컨셉은 새 슬롯을 만들 때 한 번만 정해지고, 이 파일은 그 뒤 컨셉을 바꾸는 길을 열어 두지 않는다. (GDD 1장)

signal saved(slot: int)

const SLOT_COUNT: int = 3
const FILE: String = "save_slot_%d.json"
## 쓰는 도중 꺼져도 옛 파일이 남도록 임시 파일에 쓴 뒤 바꿔치기한다
const TEMP_SUFFIX: String = ".tmp"
## 망가진 파일은 지우지 않고 옆으로 치워 둔다. 사용자가 되살릴 수 있게.
const BROKEN_SUFFIX: String = ".broken"
## 옛 판 세이브는 그 슬롯에 새 게임을 시작할 때 이 이름으로 남겨 둔다 (덮어쓰지 않게)
const OLD_SUFFIX: String = ".old"
## 플레이 시간을 이 간격(초)마다 저장한다
const AUTOSAVE_INTERVAL: float = 30.0

## 지금 하는 슬롯. 선택 화면을 단독으로 열어 시험할 때를 위해 0번이 기본이다.
var current_slot: int = 0
## 저장 폴더. 시험에서는 사용자의 진짜 세이브를 건드리지 않도록 다른 폴더로 바꾼다.
var directory: String = "user://"
var data: SaveData

var _since_save: float = 0.0
var _playing: bool = false


func _process(delta: float) -> void:
	if not _playing or data == null:
		return
	data.play_time += delta
	_since_save += delta
	if _since_save >= AUTOSAVE_INTERVAL:
		save()


## 슬롯의 내용. 비었거나 망가졌으면 null이다.
func peek(slot: int) -> SaveData:
	var path: String = _path(slot)
	if slot < 0 or slot >= SLOT_COUNT or not FileAccess.file_exists(path):
		return null
	# parse_string은 망가진 파일에서 엔진 오류를 찍으므로 결과 코드를 직접 본다
	var json := JSON.new()
	var parsed: bool = json.parse(FileAccess.get_file_as_string(path)) == OK
	# 옛 판 세이브는 망가진 것이 아니다. 빈 슬롯으로 보이고 파일은 그대로 둔다
	if parsed and SaveData.is_old_version(json.data):
		return null
	var found: SaveData = SaveData.from_dict(json.data) if parsed else null
	if found == null:
		_set_aside(path)
	return found


## 새 슬롯을 만든다. 컨셉은 프롤로그에서 고르므로 보통은 주지 않는다 (시험은 바로 잠근 슬롯을 만든다).
## 이미 내용이 있으면 덮어쓴다 (호출하는 쪽이 지우기를 물어 둔다).
func new_game(slot: int, concept: StringName = GameState.CONCEPT_PLAIN) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	current_slot = slot
	_keep_old_version(_path(slot))
	data = SaveData.fresh(concept)
	GameState.concept = data.concept
	_playing = true
	return save()


## 있는 슬롯을 이어서 한다. 컨셉은 저장된 값을 따른다.
func continue_game(slot: int) -> bool:
	var found: SaveData = peek(slot)
	if found == null:
		return false
	current_slot = slot
	data = found
	GameState.concept = data.concept
	_playing = true
	_since_save = 0.0
	return true


## 슬롯 화면으로 나갈 때: 플레이 시간 세기와 자동 저장을 멈춘다. 저장은 부르는 쪽이 먼저 한다.
func stop_playing() -> void:
	_playing = false


func delete_slot(slot: int) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(slot)))
	if slot == current_slot:
		data = null
		_playing = false


func save() -> bool:
	if data == null:
		return false
	var path: String = _path(current_slot)
	var temp: String = path + TEMP_SUFFIX
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("세이브를 쓸 수 없다: %s" % temp)
		return false
	file.store_string(JSON.stringify(data.to_dict(), "\t"))
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path)) != OK:
		push_warning("세이브를 바꿔치지 못했다: %s" % path)
		return false
	_since_save = 0.0
	saved.emit(current_slot)
	return true


## 창을 닫을 때도 플레이 시간이 남도록 한다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _playing:
		save()


func _path(slot: int) -> String:
	return directory.path_join(FILE % slot)


## 옛 판 세이브가 있는 슬롯에 새 게임을 만들면 옛 파일을 지우지 않고 이름만 바꿔 둔다.
func _keep_old_version(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not SaveData.is_old_version(json.data):
		return
	var from: String = ProjectSettings.globalize_path(path)
	DirAccess.rename_absolute(from, from + OLD_SUFFIX)


func _set_aside(path: String) -> void:
	var from: String = ProjectSettings.globalize_path(path)
	DirAccess.rename_absolute(from, from + BROKEN_SUFFIX)
	push_warning("망가진 세이브를 옆으로 치웠다: %s" % path)
