class_name PauseMenu
extends CanvasLayer
## 일시정지 화면 (GDD 4장: Esc / Start). 왼쪽 목록에서 고르면 오른쪽 칸에 그 내용이 나온다.
## 계속하기(지금 상태 요약), 지도, 설정, 키 설정, 슬롯 화면으로, 게임 끝내기(웹에는 없다).
## 방마다 하나씩 붙는다. 대화나 해금 알림이 게임을 멈춘 동안에는 열리지 않는다.
## 슬롯 화면에서는 title_mode로 설정과 키 설정만 연다.

signal closed

const LAYER: int = 80
const OPEN: StringName = &"pause"
const BACK: StringName = &"ui_cancel"
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const DIM: Color = Color(0.01, 0.01, 0.02, 0.86)
const PANEL_FILL: Color = Color(0.0, 0.0, 0.0, 0.35)
const TITLE_AT: Vector2 = Vector2(30.0, 54.0)
const TITLE_SIZE: int = 22
const LIST_LEFT: float = 24.0
const LIST_TOP: float = 72.0
const BUTTON_SIZE: Vector2 = Vector2(132.0, 25.0)
const BUTTON_STEP: float = 28.0
const PANEL: Rect2 = Rect2(176.0, 30.0, 440.0, 290.0)
const PAGE_PAD: float = 12.0
const HINT_Y: float = 340.0
const TEXT_SIZE: int = 11
const LINE_STEP: float = 20.0
## 닫은 키(점프와 같은 Space 등)가 게임으로 새지 않게 멈춘 채로 물리 프레임 몇 개를 넘긴다
const RESUME_FRAMES: int = 2
## 나가기와 끝내기는 이 시간(초) 안에 한 번 더 눌러야 한다
const CONFIRM_TIME: float = 3.0

enum Item { RESUME, MAP, CHARMS, TRAIN, QUESTS, SETTINGS, KEYS, TITLE, QUIT }
## 오른쪽 칸 안으로 초점이 들어가는 칸들
const PAGES: Array[Item] = [Item.MAP, Item.CHARMS, Item.TRAIN, Item.SETTINGS, Item.KEYS]
const CAPTIONS: Dictionary = {
	Item.RESUME: "계속하기", Item.MAP: "지도", Item.CHARMS: "부적", Item.TRAIN: "수련", Item.QUESTS: "부탁", Item.SETTINGS: "설정", Item.KEYS: "키 설정",
	Item.TITLE: "슬롯 화면으로", Item.QUIT: "게임 끝내기",
}
const ARMED_CAPTIONS: Dictionary = {Item.TITLE: "정말 나간다", Item.QUIT: "정말 끝낸다"}
const SLOT_SCENE: String = "res://ui/slot_select/slot_select.tscn"

var _open: bool = false
var _root: Control
var _art: Control
var _buttons: Dictionary = {}
var _page: Item = Item.RESUME
var _map: MapView
var _settings: SettingsPage
var _keys: KeysPage
var _charms: GrowthPage
var _train: GrowthPage
var _armed: int = -1
var _arm_left: float = 0.0
## 슬롯 화면의 설정 단추로 열 때: 지도와 나가기 없이 설정만, 키 목록은 두 컨셉 것을 모두 보여 준다
var title_mode: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	var opening: bool = event.is_action_pressed(OPEN)
	if _open:
		if (opening or event.is_action_pressed(BACK)) and _focus_in_list():
			get_viewport().set_input_as_handled()
			close()
		return
	if opening and not title_mode and _can_open():
		get_viewport().set_input_as_handled()
		open()


## 목록 단추에서는 W/S로도 위아래로 움직이고, 오른쪽 키로 그 칸에 들어간다.
func _input(event: InputEvent) -> void:
	if not _open or not _focus_in_list() or not event.is_pressed() or event.is_echo():
		return
	var focused: Control = _root.get_viewport().gui_get_focus_owner()
	if event.is_action(&"interact"):
		_step_focus(focused, SIDE_TOP)
	elif event.is_action(&"move_down"):
		_step_focus(focused, SIDE_BOTTOM)
	elif event.is_action(&"move_right") or event.is_action(&"ui_right"):
		if _page in PAGES:
			_choose(_page)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_focus(from: Control, side: Side) -> void:
	var next: Control = from.find_valid_focus_neighbor(side)
	if next != null:
		next.grab_focus()


## 다른 장면으로 넘어가는 중(먹이 덮는 중)에 멈추면 새 장면이 멈춘 채로 열리므로 막는다.
func _can_open() -> bool:
	if get_tree().paused:
		return false
	for node in get_tree().root.get_children():
		if node is InkVeil:
			return false
	var room := get_parent() as Room
	if room != null and room.is_leaving():
		return false
	return room == null or room.player == null or room.player.health > 0


func open() -> void:
	_open = true
	get_tree().paused = true
	MenuType.enter_sharp(get_window())
	_build()
	(_buttons[Item.RESUME] as InkButton).grab_focus()
	Sfx.play(&"ui_ok", 1.0, -4.0)


func close() -> void:
	if not _open:
		return
	_open = false
	MenuType.leave_sharp(get_window())
	_root.queue_free()
	_root = null
	Sfx.play(&"ui_back", 1.0, -4.0)
	for i in RESUME_FRAMES:
		await get_tree().physics_frame
	if not _open:
		get_tree().paused = false
		closed.emit()


func _process(delta: float) -> void:
	if not _open:
		return
	if _armed >= 0:
		_arm_left -= delta
		if _arm_left <= 0.0:
			_disarm()
	_art.queue_redraw()


# --- 만들기 ---

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_paint)
	_root.add_child(_art)
	_build_list()
	var area := Rect2(PANEL.position + Vector2.ONE * PAGE_PAD, PANEL.size - Vector2.ONE * PAGE_PAD * 2.0)
	_map = MapView.new()
	_place(_map, area)
	_map.back.connect(_return_to.bind(Item.MAP))
	_settings = SettingsPage.new()
	_place(_settings, area)
	_settings.back.connect(_return_to.bind(Item.SETTINGS))
	_keys = KeysPage.new()
	_keys.concept = &"" if title_mode else GameState.concept
	_place(_keys, area)
	_keys.back.connect(_return_to.bind(Item.KEYS))
	_charms = _growth(GrowthPage.Mode.CHARMS, area, Item.CHARMS)
	_train = _growth(GrowthPage.Mode.TRAIN, area, Item.TRAIN)
	_show(Item.RESUME)


func _growth(mode: GrowthPage.Mode, area: Rect2, item: Item) -> GrowthPage:
	var page := GrowthPage.new()
	page.mode = mode
	page.can_equip = _at_shelter()
	# 첫 줄은 가진 개수를 적는 자리
	_place(page, Rect2(area.position + Vector2(0.0, 22.0), area.size - Vector2(0.0, 22.0)))
	page.back.connect(_return_to.bind(item))
	return page


func _at_shelter() -> bool:
	if get_parent() == null:
		return false
	for node in get_parent().get_children():
		if node is Shelter and (node as Shelter).occupied():
			return true
	return false


func _build_list() -> void:
	_buttons.clear()
	var accent: Color = ConceptLook.current().accent
	var row: int = 0
	for item: Item in CAPTIONS:
		if item == Item.QUIT and OS.has_feature("web"):
			continue
		if title_mode and not item in [Item.RESUME, Item.SETTINGS, Item.KEYS]:
			continue
		var caption: String = "돌아가기" if title_mode and item == Item.RESUME else CAPTIONS[item]
		var button: InkButton = InkButton.make(caption, Rect2(Vector2(LIST_LEFT, LIST_TOP + row * BUTTON_STEP), BUTTON_SIZE))
		button.accent = accent
		button.pressed.connect(_choose.bind(item))
		button.focus_entered.connect(_show.bind(item))
		_root.add_child(button)
		_buttons[item] = button
		row += 1


func _place(page: Control, area: Rect2) -> void:
	page.position = area.position
	page.size = area.size
	page.visible = false
	_root.add_child(page)


# --- 고르기 ---

func _focus_in_list() -> bool:
	if _root == null:
		return false
	var focused: Control = _root.get_viewport().gui_get_focus_owner()
	return focused != null and focused in _buttons.values()


func _show(item: Item) -> void:
	if item != _page and _armed >= 0:
		_disarm()
	_page = item
	_map.visible = item == Item.MAP
	_settings.visible = item == Item.SETTINGS
	_keys.visible = item == Item.KEYS
	_charms.visible = item == Item.CHARMS
	_train.visible = item == Item.TRAIN
	Sfx.play(&"ui_move", 1.0, -8.0)


func _choose(item: Item) -> void:
	match item:
		Item.RESUME:
			close()
		Item.MAP:
			_map.grab_focus()
		Item.SETTINGS:
			_settings.focus_first()
		Item.KEYS:
			_keys.focus_first()
		Item.CHARMS:
			_charms.focus_first()
		Item.TRAIN:
			_train.focus_first()
		Item.TITLE, Item.QUIT:
			_confirm(item)


func _return_to(item: Item) -> void:
	(_buttons[item] as InkButton).grab_focus()
	Sfx.play(&"ui_back", 1.0, -6.0)


## 되돌릴 수 없는 일이라 두 번 눌러야 한다
func _confirm(item: Item) -> void:
	if _armed != item:
		_disarm()
		_armed = item
		_arm_left = CONFIRM_TIME
		var button: InkButton = _buttons[item]
		button.caption = ARMED_CAPTIONS[item]
		button.queue_redraw()
		Sfx.play(&"hit_0", 0.8, -6.0)
		return
	if SaveManager.data != null:
		SaveManager.save()
	if item == Item.QUIT:
		get_tree().quit()
		return
	SaveManager.stop_playing()
	_open = false
	MenuType.leave_sharp(get_window())
	get_tree().paused = false
	InkVeil.travel(get_tree(), SLOT_SCENE, GameState.concept, SCREEN * 0.5)


func _disarm() -> void:
	if _armed >= 0 and _buttons.has(_armed):
		var button: InkButton = _buttons[_armed]
		button.caption = CAPTIONS[_armed]
		button.queue_redraw()
	_armed = -1


# --- 그리기 ---

func _paint() -> void:
	var accent: Color = ConceptLook.current().accent
	_art.draw_rect(Rect2(Vector2.ZERO, SCREEN), DIM)
	# 제목 글꼴은 몇 글자만 담은 글꼴이라(웹에는 대신 그릴 글꼴이 없다) 본문 글꼴로 쓴다
	MenuType.write(_art, MenuType.TEXT, "설정" if title_mode else "일시정지", TITLE_AT, TITLE_SIZE, MenuType.PAPER)
	_art.draw_rect(Rect2(TITLE_AT + Vector2(0.0, 8.0), Vector2(36.0, 2.0)), accent)
	_art.draw_rect(PANEL, PANEL_FILL)
	_art.draw_rect(PANEL, Color(accent, 0.45), false, 1.0)
	_paint_current(accent)
	match _page:
		Item.RESUME:
			if not title_mode:
				_paint_summary()
		Item.CHARMS:
			MenuType.write(_art, MenuType.TEXT, _charms.header(), PANEL.position + Vector2(PAGE_PAD + 10.0, 24.0), TEXT_SIZE, MenuType.SOFT)
		Item.TRAIN:
			MenuType.write(_art, MenuType.TEXT, _train.header(), PANEL.position + Vector2(PAGE_PAD + 10.0, 24.0), TEXT_SIZE, MenuType.SOFT)
		Item.QUESTS:
			_paint_quests()
		Item.TITLE:
			_paint_note("진행은 저장되어 있다.", "다시 이어 하면 마지막으로 쉰 쉼터에서 시작한다.")
		Item.QUIT:
			_paint_note("진행을 저장하고 게임을 끝낸다.", "다시 켜면 마지막으로 쉰 쉼터에서 시작한다.")
	MenuType.write(_art, MenuType.TEXT, _hint(), Vector2(PANEL.position.x + 2.0, HINT_Y), 10, MenuType.SOFT)
	if _page == Item.MAP and not _map.has_focus():
		_paint_legend()


## 초점이 오른쪽 칸 안에 있을 때도 어느 쪽을 보고 있는지 목록 옆에 표시한다
func _paint_current(accent: Color) -> void:
	if _focus_in_list() or not _buttons.has(_page):
		return
	var button: InkButton = _buttons[_page]
	var tip := Vector2(button.position.x + button.size.x + 6.0, button.position.y + button.size.y * 0.5)
	_art.draw_colored_polygon(PackedVector2Array([tip + Vector2(0.0, -4.0), tip + Vector2(5.0, 0.0), tip + Vector2(0.0, 4.0)]), accent)


func _hint() -> String:
	match _page:
		Item.MAP:
			return "이동 키로 둘러보기 · %s 확대 · %s 돌아가기" % [InputLabel.of(&"jump"), InputLabel.of(BACK)] if _map.has_focus() else ""
		Item.SETTINGS:
			return _settings.current_hint()
		Item.KEYS:
			return _keys.current_hint()
		Item.CHARMS:
			return _charms.current_hint()
		Item.TRAIN:
			return _train.current_hint()
	return ""


## 지도 기호 풀이. 기호는 글꼴에 없으므로 지도와 같은 모양으로 그린다.
func _paint_legend() -> void:
	var x: float = PANEL.position.x + 6.0
	var y: float = HINT_Y - 4.0
	_art.draw_rect(Rect2(x - 2.0, y - 3.0, 4.0, 6.0), MapView.LANTERN)
	x = _legend_word("쉼터", x + 8.0, y)
	_art.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 4.0), Vector2(x + 4.0, y), Vector2(x, y + 4.0), Vector2(x - 4.0, y)]), MapView.BOSS)
	x = _legend_word("보스", x + 8.0, y)
	_art.draw_rect(Rect2(x - 3.0, y - 1.0, 6.0, 2.0), MapView.HEART)
	_art.draw_rect(Rect2(x - 1.0, y - 3.0, 2.0, 6.0), MapView.HEART)
	x = _legend_word("체력 조각", x + 8.0, y)
	_art.draw_line(Vector2(x - 2.0, y), Vector2(x + 6.0, y), Color(MapView.LINE, 0.75), 1.0)
	_legend_word("안 가 본 출구", x + 12.0, y)


func _legend_word(word: String, x: float, y: float) -> float:
	MenuType.write(_art, MenuType.TEXT, word, Vector2(x, y + 4.0), 10, MenuType.SOFT)
	return x + MenuType.width(MenuType.TEXT, word, 10) + 18.0


func _paint_quests() -> void:
	var at: Vector2 = PANEL.position + Vector2(PAGE_PAD + 10.0, 28.0)
	var any: bool = false
	for id in Quests.IDS:
		if Quests.state(id) == Quests.State.NONE:
			continue
		var quest: QuestData = Quests.data(id)
		var state: String = "마침" if Quests.state(id) == Quests.State.DONE else ("알리러 가기" if Quests.ready_to_report(id) else "%d / %d" % [Quests.progress(id), quest.count])
		MenuType.write(_art, MenuType.TEXT, "%s · %s" % [quest.title, quest.giver], at, TEXT_SIZE, MenuType.PAPER)
		MenuType.write(_art, MenuType.TEXT, "%s  %s   (%s)" % [quest.target_name, state, WorldMap.ZONE_NAMES[quest.zone]], at + Vector2(0.0, 15.0), 10, MenuType.SOFT)
		at.y += 40.0
		any = true
	if not any:
		MenuType.write(_art, MenuType.TEXT, "아직 받은 부탁이 없다. 마을 사람에게 말을 걸어 보자.", at, TEXT_SIZE, MenuType.SOFT)


func _paint_summary() -> void:
	var lines: PackedStringArray = []
	var room := get_parent() as Room
	if room != null and WorldMap.ROOMS.has(room.room_id()):
		var info: Dictionary = WorldMap.ROOMS[room.room_id()]
		lines.append("%s · %s" % [WorldMap.ZONE_NAMES[int(info["zone"])], info["name"]])
	if room != null and room.player != null:
		var health: float = room.player.health
		var shown: String = str(int(health)) if is_equal_approx(health, floorf(health)) else "%.1f" % health
		lines.append("체력 %s / %d" % [shown, room.player.max_health])
	var data: SaveData = SaveManager.data
	if data != null:
		lines.append("보스 %d / %d · 쉼터 %d곳 · 체력 조각 %d" % [GameState.zone_bosses_defeated(data.bosses_defeated), GameState.FINAL_ZONE, data.shelters.size(), data.health_items.size()])
		lines.append("플레이 %s" % SaveData.clock_text(data.play_time))
	var learned: PackedStringArray = []
	for id: StringName in AbilityText.ENTRIES:
		if AbilityText.shown(id) and GameState.has_ability(id):
			learned.append(AbilityText.name_of(id))
	lines.append("익힌 것: " + (", ".join(learned) if not learned.is_empty() else "아직 없음"))
	var at: Vector2 = PANEL.position + Vector2(PAGE_PAD + 4.0, PAGE_PAD + 16.0)
	for i in lines.size():
		MenuType.write(_art, MenuType.TEXT, lines[i], at + Vector2(0.0, LINE_STEP * i), TEXT_SIZE + (2 if i == 0 else 0), MenuType.PAPER if i == 0 else MenuType.SOFT)


func _paint_note(first: String, second: String) -> void:
	var at: Vector2 = PANEL.position + Vector2(PAGE_PAD + 4.0, PAGE_PAD + 16.0)
	MenuType.write(_art, MenuType.TEXT, first, at, TEXT_SIZE + 1, MenuType.PAPER)
	MenuType.write(_art, MenuType.TEXT, second, at + Vector2(0.0, LINE_STEP), TEXT_SIZE, MenuType.SOFT)
	if _armed == _page:
		MenuType.write(_art, MenuType.TEXT, "한 번 더 누르면 실행한다.", at + Vector2(0.0, LINE_STEP * 2.5), TEXT_SIZE, Color(ConceptLook.current().accent, 0.9))
