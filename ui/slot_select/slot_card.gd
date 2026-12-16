class_name SlotCard
extends Button
## 세이브 슬롯 한 칸. 비었으면 새로 시작, 차 있으면 컨셉과 플레이 정보를 보여 주고 이어서 한다.

const SIZE: Vector2 = Vector2(360.0, 58.0)
const GLOW_RATE: float = 14.0
const PAD: float = 14.0
const NEUTRAL: Color = Color(0.70, 0.66, 0.78)
const PANEL: Color = Color(0.030, 0.020, 0.040, 0.90)

var slot: int = 0
## 차 있는 슬롯의 내용. 비었으면 null.
var content: SaveData

var _glow: float = 0.0


func _init() -> void:
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)


func show_slot(new_slot: int, new_content: SaveData) -> void:
	slot = new_slot
	content = new_content
	queue_redraw()


func _accent() -> Color:
	return ConceptLook.of(content.concept).accent if content != null else NEUTRAL


func _process(delta: float) -> void:
	var goal: float = 1.0 if has_focus() else 0.0
	if is_equal_approx(_glow, goal):
		return
	_glow = move_toward(lerpf(_glow, goal, 1.0 - exp(-GLOW_RATE * delta)), goal, delta)
	queue_redraw()


func _draw() -> void:
	var accent: Color = _accent()
	draw_rect(Rect2(Vector2.ZERO, size), PANEL.lerp(accent.darkened(0.7), _glow * 0.9))
	draw_rect(Rect2(Vector2.ZERO, Vector2(3.0 + 3.0 * _glow, size.y)), accent)
	draw_rect(Rect2(Vector2.ZERO, size), Color(accent, lerpf(0.3, 0.95, _glow)), false, 1.0)
	MenuType.write(self, MenuType.TEXT, "슬롯 %d" % (slot + 1), Vector2(PAD + 4.0, 19.0), 10, MenuType.SOFT)
	if content == null:
		MenuType.write(self, MenuType.TEXT, "비어 있음", Vector2(PAD + 4.0, 42.0), 15, MenuType.PAPER)
		MenuType.write(self, MenuType.TEXT, "새로 시작한다", Vector2(size.x - PAD - MenuType.width(MenuType.TEXT, "새로 시작한다", 11), 42.0), 11, accent)
		return
	# 프롤로그에서 비급을 고르기 전에는 컨셉 이름 대신 프롤로그라고 쓴다
	var concept_name: String = ConceptIntro.of(content.concept).name if content.concept_locked else "프롤로그"
	var hanja: String = ConceptIntro.of(content.concept).hanja if content.concept_locked else "낙엽이 지는 날"
	MenuType.write(self, MenuType.TITLE, concept_name, Vector2(PAD + 4.0, 47.0), 24, MenuType.PAPER)
	MenuType.write(self, MenuType.TEXT, hanja, Vector2(PAD + 14.0 + MenuType.width(MenuType.TITLE, concept_name, 24), 47.0), 12, accent)
	var info: String = "플레이 %s" % SaveData.clock_text(content.play_time)
	MenuType.write(self, MenuType.TEXT, info, Vector2(size.x - PAD - MenuType.width(MenuType.TEXT, info, 11), 22.0), 11, MenuType.PAPER)
	var detail: String = "방 %d곳 · 보스 %d" % [content.visited_rooms.size(), GameState.zone_bosses_defeated(content.bosses_defeated)]
	if content.cleared:
		detail = "엔딩 · " + detail
	MenuType.write(self, MenuType.TEXT, detail, Vector2(size.x - PAD - MenuType.width(MenuType.TEXT, detail, 10), 42.0), 10, accent if content.cleared else MenuType.SOFT)
