@tool
class_name LoreStone
extends RoomArea
## 구역마다 하나씩 선 옛 비석. 상호작용(W)하면 그 구역의 옛글을 읽는다 (Story.LORE, 마지막 구역은 잊힌 제단의 Story.SHRINE).
## 붉은 글자가 숨 쉬듯 빛난다.

const ACTION: StringName = &"interact"
const HINT_TEXT: String = "%s  읽기"
const HINT_SIZE: int = 9
const STONE: Color = Color(0.24, 0.22, 0.27)
const STONE_LIT: Color = Color(0.36, 0.33, 0.40)
const GLYPH: Color = Color(1.0, 0.30, 0.24)
const PULSE_SPEED: float = 1.6
## 글을 닫은 키가 곧바로 다시 읽기를 열지 않게 잠깐 쉰다
const REOPEN_GUARD: float = 0.35

var _player: Player
var _hint: Label
var _clock: float = 0.0
var _reading: bool = false
var _rest: float = 0.0


func _ready() -> void:
	super()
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
	if Engine.is_editor_hint():
		return
	_rest = maxf(_rest - delta, 0.0)
	_hint.visible = _player != null and not _reading
	_hint.text = HINT_TEXT % InputLabel.of(ACTION)
	if _player != null and not _reading and _rest <= 0.0 and Input.is_action_just_pressed(ACTION):
		_read()


func _read() -> void:
	_reading = true
	_hint.visible = false
	var box: DialogueBox = DialogueBox.play(self, Story.lore(zone()), true)
	await box.finished
	_reading = false
	_rest = REOPEN_GUARD


func zone() -> int:
	var owner_room: Room = room()
	return owner_room.zone if owner_room != null else GameState.FINAL_ZONE


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	var glow: float = 0.55 + sin(_clock * PULSE_SPEED) * 0.35
	draw_circle(base + Vector2(0.0, -22.0), 22.0, Color(GLYPH, 0.06 * glow))
	draw_rect(Rect2(base + Vector2(-14.0, -6.0), Vector2(28.0, 6.0)), STONE.darkened(0.3))
	draw_rect(Rect2(base + Vector2(-9.0, -36.0), Vector2(18.0, 30.0)), STONE)
	draw_circle(base + Vector2(0.0, -36.0), 9.0, STONE)
	draw_rect(Rect2(base + Vector2(-9.0, -36.0), Vector2(2.0, 30.0)), STONE_LIT)
	for column in 3:
		var x: float = -5.0 + column * 4.0
		var y: float = -38.0
		while y < -10.0:
			var length: float = 2.0 + fmod(abs(sin(column * 3.1 + y)) * 7.0, 3.0)
			draw_rect(Rect2(base + Vector2(x, y), Vector2(1.5, length)), Color(GLYPH, glow))
			y += length + 2.0
