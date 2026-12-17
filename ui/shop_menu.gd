class_name ShopMenu
extends CanvasLayer
## 봇짐장수의 가게 (GDD 3.7). 게임을 멈추고 영석과 단심환, 부적을 판다. Esc로도 닫는다.

signal closed

const LAYER: int = 82
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const PANEL: Rect2 = Rect2(140.0, 16.0, 360.0, 328.0)
const DIM: Color = Color(0.01, 0.01, 0.02, 0.86)
const SOLD: String = "가졌음"

var _root: Control
var _art: Control
var _rows: VBoxContainer
var _stone_row: OptionRow
var _pill_row: OptionRow
var _player: Player
var _charm_rows: Dictionary = {}
var _closing: bool = false


static func open_for(host: Node, player: Player = null) -> ShopMenu:
	var menu := ShopMenu.new()
	menu._player = player
	host.get_tree().root.add_child(menu)
	return menu


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	MenuType.enter_sharp(get_window())
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_paint)
	_root.add_child(_art)
	_rows = VBoxContainer.new()
	_rows.position = PANEL.position + Vector2(10.0, 40.0)
	_rows.size = Vector2(PANEL.size.x - 20.0, PANEL.size.y - 70.0)
	_rows.add_theme_constant_override(&"separation", 1)
	_root.add_child(_rows)
	_stone_row = _row("영석 (스킬 강화 재료)", "한 개씩 판다. 살 때마다 값이 오른다.", _buy_stone)
	_pill_row = _row("단심환  ·  최대 체력 +%d" % Loadout.DATA.HEALTH_PILL_BONUS, "", _buy_pill)
	for id in Loadout.CHARM_IDS:
		var charm: CharmData = Loadout.charm(id)
		if charm.price > 0:
			_charm_rows[id] = _row(charm.display_name, charm.description, _buy_charm.bind(id))
	_row("나간다", "", close)
	_refresh()
	_stone_row.grab_focus()


func _row(label: String, hint: String, action: Callable) -> OptionRow:
	var row := OptionRow.make_button(label, "", hint)
	row.accent = ConceptLook.current().accent
	row.activated.connect(action)
	row.back.connect(close)
	row.focus_entered.connect(_repaint)
	_rows.add_child(row)
	return row


func _buy_stone() -> void:
	if not Loadout.buy_stone():
		Sfx.play(&"ui_back")
	_refresh()


func _buy_pill() -> void:
	if _closing:
		return
	var bought := Loadout.buy_health_pill(_player)
	_refresh()
	if bought:
		Sfx.play(&"heart_up")
	else:
		Sfx.play(&"ui_back")
		var data := SaveManager.data
		if data != null and data.health_pills_bought < Loadout.DATA.HEALTH_PILL_LIMIT and data.coins >= Loadout.DATA.HEALTH_PILL_PRICE:
			_pill_row.hint = "저장할 수 없어 거래를 취소했다. 엽전은 그대로다."


func _buy_charm(id: StringName) -> void:
	if not Loadout.buy_charm(id):
		Sfx.play(&"ui_back")
	_refresh()


func _refresh() -> void:
	_stone_row.value_text = "엽전 %d" % Loadout.stone_price()
	_stone_row.queue_redraw()
	_refresh_pill()
	for id in _charm_rows:
		var row: OptionRow = _charm_rows[id]
		row.value_text = SOLD if Loadout.owns(id) else "엽전 %d" % Loadout.charm(id).price
		row.queue_redraw()
	_repaint()


func _refresh_pill() -> void:
	var data := SaveManager.data
	var price := Loadout.DATA.HEALTH_PILL_PRICE
	var limit := Loadout.DATA.HEALTH_PILL_LIMIT
	var bonus := Loadout.DATA.HEALTH_PILL_BONUS
	_pill_row.queue_redraw()
	if data == null:
		_pill_row.value_text = "구매 불가"
		_pill_row.hint = "저장 슬롯이 필요하다."
		return
	var count := data.health_pills_bought
	var quantity := "구입 %d/%d" % [count, limit]
	if count >= limit:
		_pill_row.value_text = "%s   품절" % quantity
		_pill_row.hint = "단심환을 모두 구입했다. 최대 체력 +%d 영구 적용" % (count * bonus)
		return
	_pill_row.value_text = "%s   엽전 %d" % [quantity, price]
	var preview := "최대 체력 +%d" % bonus
	if is_instance_valid(_player):
		preview = "최대 체력 %d → %d" % [_player.max_health, _player.max_health + bonus]
	_pill_row.hint = "%s  ·  영구 적용  ·  즉시 체력 %d 회복" % [preview, bonus]
	if data.coins < price:
		_pill_row.value_text += " (부족)"
		_pill_row.hint = "%s  ·  영구 적용  ·  엽전 %d 부족" % [preview, price - data.coins]


func _repaint() -> void:
	_art.queue_redraw()


func _paint() -> void:
	var accent: Color = ConceptLook.current().accent
	_art.draw_rect(Rect2(Vector2.ZERO, SCREEN), DIM)
	_art.draw_rect(PANEL, Color(0.0, 0.0, 0.0, 0.35))
	_art.draw_rect(PANEL, Color(accent, 0.45), false, 1.0)
	MenuType.write(_art, MenuType.TEXT, "봇짐장수", PANEL.position + Vector2(20.0, 26.0), 15, MenuType.PAPER)
	var coins: int = SaveManager.data.coins if SaveManager.data != null else 0
	var purse: String = "가진 엽전 %d" % coins
	MenuType.write(_art, MenuType.TEXT, purse, Vector2(PANEL.end.x - 20.0 - MenuType.width(MenuType.TEXT, purse, 11), PANEL.position.y + 26.0), 11, MenuType.SOFT)
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is OptionRow:
		MenuType.write(_art, MenuType.TEXT, (focused as OptionRow).hint, Vector2(PANEL.position.x + 20.0, PANEL.end.y - 10.0), 10, MenuType.SOFT)


func close() -> void:
	if _closing:
		return
	_closing = true
	Sfx.play(&"ui_back", 1.0, -4.0)
	MenuType.leave_sharp(get_window())
	_root.visible = false
	# 닫은 키가 게임으로 새지 않게 멈춘 채로 물리 프레임을 넘긴다. 그 사이에 노드를 지우면 기다림이 끊긴다.
	for i in 2:
		await get_tree().physics_frame
	get_tree().paused = false
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
