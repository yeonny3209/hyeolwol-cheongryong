@tool
class_name Hanui
extends RoomArea
## 바람의 아이 하늬 (GDD 2장). 쉼터 곁에 서 있고 전투에는 끼지 않으며 필드에서 따라다니지 않는다.
## 그 구역에서 처음 다가가면 만남 대사가 저절로 흐르고, 그 뒤로는 상호작용(W)으로 쉼터 대사를 한 줄씩 한다.
## 그림은 HanuiArt가 그린다 (보스 뒤 막간의 하늬와 같은 그림).

const ACTION: StringName = &"interact"
const HINT_TEXT: String = "%s  이야기"
const HINT_SIZE: int = 9
## 대화를 닫은 키가 곧바로 다음 대화를 열지 않게 잠깐 쉰다
const REOPEN_GUARD: float = 0.35

static var _turn: int = 0

var _player: Player
var _hint: Label
var _clock: float = 0.0
var _talking: bool = false
var _facing: int = -1
var _rest: float = 0.0


func _ready() -> void:
	super()
	set_process(true)
	if Engine.is_editor_hint():
		return
	_hint = Label.new()
	_hint.add_theme_font_override(&"font", MenuType.TEXT)
	_hint.add_theme_font_size_override(&"font_size", HINT_SIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(100.0, 14.0)
	_hint.position = Vector2(size.x * 0.5 - 50.0, -16.0)
	_hint.visible = false
	add_child(_hint)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_rest = maxf(_rest - delta, 0.0)
	if _player != null:
		_facing = 1 if _player.global_position.x > global_position.x + size.x * 0.5 else -1
	_hint.visible = _player != null and not _talking
	_hint.text = HINT_TEXT % InputLabel.of(ACTION)
	if _player == null or _talking or _rest > 0.0 or _player.health <= 0:
		return
	if _should_meet():
		_talk(Story.meeting(zone(), GameState.concept), true)
	elif Input.is_action_just_pressed(ACTION):
		_turn += 1
		_talk(Story.shelter_line(zone(), GameState.concept, _turn), false)


func zone() -> int:
	var owner_room: Room = room()
	return owner_room.zone if owner_room != null else 1


## 세이브가 있는 게임에서 이 구역의 만남을 아직 보지 않았으면 다가가는 것만으로 시작한다.
func _should_meet() -> bool:
	return SaveManager.data != null and not SaveManager.data.has_seen(Story.SEEN_MEET % zone())


func _talk(lines: Array, meeting: bool) -> void:
	if lines.is_empty():
		return
	_talking = true
	# 대화 동안에는 게임이 멈춰 이 노드의 물리 처리가 돌지 않으므로 안내 글은 여기서 바로 숨긴다
	_hint.visible = false
	var box: DialogueBox = DialogueBox.play(self, lines, true)
	await box.finished
	if meeting and SaveManager.data != null:
		SaveManager.data.see(Story.SEEN_MEET % zone())
		SaveManager.save()
	_talking = false
	_rest = REOPEN_GUARD


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


func _draw() -> void:
	HanuiArt.paint(self, Vector2(size.x * 0.5, size.y), _clock, _facing)
