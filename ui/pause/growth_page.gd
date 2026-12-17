class_name GrowthPage
extends GridContainer
## 일시정지의 "부적" 칸과 "수련" 칸. 부적은 쉼터에서만 바꿔 끼우고, 수련은 영석으로 스킬을 올린다. (GDD 3.7, 3.8)

signal back

enum Mode { CHARMS, TRAIN }

const SKILL_NAMES: Dictionary = {&"skill_q": "Q 스킬", &"skill_f": "F 스킬", &"skill_g": "G 스킬", &"skill_shift": "Shift 스킬", &"skill_r": "R 스킬"}
const TRAIN_HINT: String = "단계마다 피해 +%d%%, 쿨타임 -%d%%. 표식을 주는 스킬은 2단계에서 표식 +1."

var mode: Mode = Mode.CHARMS
## 쉼터에 서 있는가. 아니면 부적을 보기만 한다.
var can_equip: bool = false
var player: Player
var _rows: Dictionary = {}


func _ready() -> void:
	columns = 2 if mode == Mode.CHARMS else 1
	add_theme_constant_override(&"v_separation", 2)
	add_theme_constant_override(&"h_separation", 8)
	if mode == Mode.CHARMS:
		for id in Loadout.CHARM_IDS:
			if Loadout.owns(id):
				var charm: CharmData = Loadout.charm(id)
				_add(id, charm.display_name, charm.description, _toggle.bind(id))
		if _rows.is_empty():
			_add(&"", "아직 부적이 없다", "봇짐장수에게서 사거나 부탁, 시련, 중간 보스에게서 얻는다.", func() -> void: pass)
	else:
		var hint: String = TRAIN_HINT % [roundi(Loadout.DATA.UPGRADE_DAMAGE_STEP * 100.0), roundi(Loadout.DATA.UPGRADE_COOLDOWN_STEP * 100.0)]
		for id in Loadout.SKILLS:
			if GameState.has_ability(id):
				_add(id, SKILL_NAMES[id], hint, _upgrade.bind(id))
	_refresh()


func _add(id: StringName, label: String, hint: String, action: Callable) -> void:
	var row := OptionRow.make_button(label, "", hint)
	row.accent = ConceptLook.current().accent
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.activated.connect(action)
	row.back.connect(back.emit)
	add_child(row)
	_rows[id] = row


func _toggle(id: StringName) -> void:
	if not can_equip or not Loadout.toggle(id):
		Sfx.play(&"ui_back")
	elif is_instance_valid(player) and Loadout.charm(id).stat == &"health":
		# 장착만으로 회복하지 않는다. 해제 시 초과분은 set_health에서 잘라 낸다.
		player.set_health(player.health, Room.saved_max_health())
	_refresh()


func _upgrade(id: StringName) -> void:
	if not Loadout.upgrade(id):
		Sfx.play(&"ui_back")
	_refresh()


func _refresh() -> void:
	for id: StringName in _rows:
		var row: OptionRow = _rows[id]
		if id == &"":
			continue
		if mode == Mode.CHARMS:
			row.value_text = "착용" if Loadout.is_equipped(id) else ""
		else:
			var cost: int = Loadout.upgrade_cost(id)
			row.value_text = "%d단계 · 끝" % Loadout.skill_level(id) if cost < 0 else "%d단계 · 영석 %d" % [Loadout.skill_level(id), cost]
		row.queue_redraw()


## 칸 위에 적을 한 줄
func header() -> String:
	if mode == Mode.TRAIN:
		return "가진 영석 %d" % (SaveManager.data.stones if SaveManager.data != null else 0)
	var worn: int = SaveManager.data.equipped.size() if SaveManager.data != null else 0
	return "부적 %d / %d%s" % [worn, Loadout.slots(), "" if can_equip else " · 쉼터에서만 바꿔 낀다"]


func focus_first() -> void:
	if not _rows.is_empty():
		(_rows.values()[0] as OptionRow).grab_focus()


func current_hint() -> String:
	for row: OptionRow in _rows.values():
		if row.has_focus():
			return row.hint
	return ""
