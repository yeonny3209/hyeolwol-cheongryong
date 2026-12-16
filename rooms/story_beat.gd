@tool
class_name StoryBeat
extends RoomArea
## 한 번 흐르는 이야기 장면 (GDD 2.6). 프롤로그의 장면(Story.BEATS)과 필드의 대화(Story.TALKS)가 쓴다.
## ENTER는 단풍이 이 구역에 들어서면, CLEAR는 이 방의 적을 모두 쓰러뜨리면 흐른다. 본 장면은 세이브에 남아 다시 흐르지 않는다.
## 바람집에서 하늬를 만나면(wind_house) 하늬가 따라다니기 시작하고, 설송의 부탁(request)이 끝나면 비급 고르는 화면이 열린다.
## 고른 뒤 바람집으로 돌아오면(chosen) 비급이 몸에 새겨지는 장면이 흐른다.

enum Mode { ENTER, CLEAR }
enum Source { BEAT, TALK }

const CONCEPT_SCENE: String = "res://ui/concept_select/concept_select.tscn"
const SCREEN_CENTER: Vector2 = Vector2(320.0, 180.0)
## 적이 다 쓰러졌는지 살피는 간격(초)
const CLEAR_CHECK: float = 0.25
const MEET: StringName = &"wind_house"
const REQUEST: StringName = &"request"
const CHOSEN: StringName = &"chosen"

@export var key: StringName = &""
@export var mode: Mode = Mode.ENTER
@export var source: Source = Source.BEAT
## 이 장면보다 먼저 봐야 하는 장면 (Story.BEATS의 이름, 비어 있으면 없음)
@export var after: StringName = &""

var _inside: bool = false
var _playing: bool = false
var _check_left: float = 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _playing or not _ready_to_play():
		return
	if mode == Mode.ENTER:
		if _inside:
			_play()
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CLEAR_CHECK
		if _room_clear():
			_play()


func seen_key() -> String:
	return (Story.SEEN_TALK if source == Source.TALK else Story.SEEN_BEAT) % key


## 세이브가 있는 게임에서 아직 보지 않았고, 먼저 볼 장면을 봤으면 흐른다.
## 부탁은 비급을 고르기 전이면 몇 번이고 다시 흐른다 (고르는 화면에서 게임을 껐다 켠 경우).
func _ready_to_play() -> bool:
	if SaveManager.data == null:
		return false
	if after != &"" and not SaveManager.data.has_seen(Story.SEEN_BEAT % after):
		return false
	match key:
		REQUEST:
			return not SaveManager.data.concept_locked
		CHOSEN:
			return SaveManager.data.concept_locked and not SaveManager.data.has_seen(seen_key())
	return not SaveManager.data.has_seen(seen_key())


func _lines() -> Array:
	if key == CHOSEN:
		return Story.chosen(GameState.concept)
	return Story.talk(key) if source == Source.TALK else Story.beat(key)


## 이 방의 적이 모두 쓰러졌다
func _room_clear() -> bool:
	var owner_room: Room = room()
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if owner_room == null or owner_room.is_ancestor_of(node):
			return false
	return true


func _play() -> void:
	_playing = true
	var lines: Array = _lines()
	if not lines.is_empty():
		var box: DialogueBox = DialogueBox.play(self, lines)
		await box.finished
	_finish()


func _finish() -> void:
	SaveManager.data.see(seen_key())
	SaveManager.save()
	if key == MEET:
		# 산길의 마물을 베지 않고 지나쳐도 바람집에서 막히지 않게 한다. 안 본 첫 마물 장면은 이제 흐르지 않는다
		SaveManager.data.see(Story.SEEN_BEAT % "first_kill")
		_meet_hanui()
	if key == REQUEST:
		# 고르는 화면에서 돌아오면 바람집이 다시 열리므로 이 장면은 끝난 채로 둔다
		InkVeil.travel(get_tree(), CONCEPT_SCENE, GameState.concept, SCREEN_CENTER)
		return
	_playing = false


## 바람집 문 앞에 서 있던 하늬가 단풍 곁으로 날아온다.
func _meet_hanui() -> void:
	var owner_room: Room = room()
	if owner_room == null or owner_room.player == null:
		return
	var follower: HanuiFollower = HanuiFollower.attach(owner_room, owner_room.player)
	var spot := owner_room.get_node_or_null(^"Hanui") as Hanui
	if spot != null:
		follower.global_position = spot.feet()
		spot.queue_redraw()


func _player_entered(_player: Player) -> void:
	_inside = true


func _player_exited(_player: Player) -> void:
	_inside = false
