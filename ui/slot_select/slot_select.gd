class_name SlotSelect
extends Control
## 게임을 켜면 처음 나오는 세이브 슬롯 화면. (GDD 11.2: 슬롯 3개)
## 빈 슬롯은 컨셉 선택으로, 차 있는 슬롯은 바로 이어서 한다. 컨셉은 슬롯에 잠겨 있으므로 슬롯을 지워야만 다시 고를 수 있다. (GDD 1장)

const CONCEPT_SCENE: String = "res://ui/concept_select/concept_select.tscn"
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const BACKDROP: Script = preload("res://rooms/night_backdrop.gd")
const CARD_LEFT: float = 96.0
const CARD_TOP: float = 108.0
const CARD_STEP: float = 68.0
const ERASE_AREA: Vector2 = Vector2(104.0, 58.0)
const ERASE_GAP: float = 12.0
## 지우기를 한 번 누른 뒤 이 시간(초) 안에 다시 눌러야 지워진다
const ERASE_WINDOW: float = 3.0
const TITLE_Y: float = 66.0
const SETTINGS_AREA: Rect2 = Rect2(270.0, 318.0, 100.0, 24.0)
const TITLE_SIZE: int = 40

var _cards: Array[SlotCard] = []
var _erasers: Array[InkButton] = []
var _armed: int = -1
var _arm_left: float = 0.0
var _leaving: bool = false
var _hint: Control
var _settings_button: InkButton
var _menu: PauseMenu


func _ready() -> void:
	MenuType.enter_sharp(get_window())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sky: Node = BACKDROP.new()
	Music.play(MusicScore.TITLE)
	Ambience.stop()
	add_child(sky)
	_hint = Control.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.draw.connect(_draw_texts)
	add_child(_hint)
	for slot in SaveManager.SLOT_COUNT:
		_add_row(slot)
	_add_settings()
	_refresh()
	_cards[0].grab_focus()


func _exit_tree() -> void:
	MenuType.leave_sharp(get_window())


func _add_row(slot: int) -> void:
	var top: float = CARD_TOP + slot * CARD_STEP
	var card := SlotCard.new()
	card.position = Vector2(CARD_LEFT, top)
	card.pressed.connect(_choose.bind(slot))
	add_child(card)
	_cards.append(card)
	var eraser: InkButton = InkButton.make("지우기", Rect2(Vector2(CARD_LEFT + SlotCard.SIZE.x + ERASE_GAP, top), ERASE_AREA))
	eraser.pressed.connect(_erase.bind(slot))
	add_child(eraser)
	_erasers.append(eraser)


## 설정과 키 설정은 게임을 시작하기 전에도 바꿀 수 있어야 한다
func _add_settings() -> void:
	_settings_button = InkButton.make("설정", SETTINGS_AREA)
	_settings_button.accent = MenuType.SOFT
	_settings_button.pressed.connect(_open_settings)
	add_child(_settings_button)
	_menu = PauseMenu.new()
	_menu.title_mode = true
	_menu.closed.connect(_settings_button.grab_focus)
	add_child(_menu)


func _open_settings() -> void:
	if not _leaving and not _menu.is_open():
		_menu.open()


## 슬롯의 내용을 다시 읽어 칸과 지우기 단추를 맞춘다.
func _refresh() -> void:
	for slot in SaveManager.SLOT_COUNT:
		var content: SaveData = SaveManager.peek(slot)
		_cards[slot].show_slot(slot, content)
		var eraser: InkButton = _erasers[slot]
		eraser.visible = content != null
		eraser.focus_mode = Control.FOCUS_ALL if content != null else Control.FOCUS_NONE
		eraser.accent = ConceptLook.of(content.concept).accent if content != null else MenuType.SOFT
		eraser.caption = "정말 지운다" if slot == _armed else "지우기"
		eraser.queue_redraw()
		_cards[slot].focus_neighbor_right = _cards[slot].get_path_to(eraser) if content != null else NodePath()
		eraser.focus_neighbor_left = eraser.get_path_to(_cards[slot])


func _process(delta: float) -> void:
	if _armed < 0:
		return
	_arm_left -= delta
	if _arm_left <= 0.0:
		_armed = -1
		_refresh()


func _choose(slot: int) -> void:
	if _leaving:
		return
	_leaving = true
	SaveManager.current_slot = slot
	var content: SaveData = SaveManager.peek(slot)
	Sfx.play(&"cr_apply", 1.0, -4.0)
	if content != null and SaveManager.continue_game(slot):
		Room.enter_saved_game(get_tree(), SCREEN * 0.5)
	else:
		# 새 게임은 프롤로그로 시작하고, 프롤로그가 끝나면 컨셉 선택으로 넘어간다 (GDD 2장)
		InkVeil.travel(get_tree(), Prologue.SCENE, GameState.CONCEPT_HYEOLWOL, SCREEN * 0.5)


## 되돌릴 수 없으므로 한 번 더 눌러야 지워진다.
func _erase(slot: int) -> void:
	if _armed != slot:
		_armed = slot
		_arm_left = ERASE_WINDOW
		Sfx.play(&"hit_0", 0.8, -4.0)
	else:
		_armed = -1
		SaveManager.delete_slot(slot)
		Sfx.play(&"hit_heavy", 0.7)
		_cards[slot].grab_focus()
	_refresh()


func _draw_texts() -> void:
	_hint.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.0, 0.0, 0.0, 0.45))
	MenuType.write_over_art(_hint, MenuType.TITLE, "월하단풍", Vector2(SCREEN.x * 0.5, TITLE_Y), TITLE_SIZE, MenuType.PAPER, 5)
	MenuType.write_over_art(_hint, MenuType.TEXT, "이야기를 이어 갈 곳을 고른다", Vector2(SCREEN.x * 0.5, TITLE_Y + 24.0), 12, MenuType.SOFT, 4)
