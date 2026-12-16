class_name ClearedSeals
extends Control
## 엔딩 뒤 제목 화면 하늘에 새겨지는 낙관 (GDD 2.9). 어느 슬롯에서든 결말을 본 컨셉의 한자 두 자를
## 비급을 고를 때의 낙관 모양으로 하늘에 옅게 새긴다. 혈월은 제목 왼쪽, 청룡은 오른쪽.

const SEAL_SIZE: Vector2 = Vector2(30.0, 52.0)
const SEAL_TILT: float = -0.12
const SPOTS: Dictionary = {&"hyeolwol": Vector2(150.0, 62.0), &"cheongryong": Vector2(490.0, 62.0)}
const GLYPH_SIZE: int = 21
const GLYPH_BASELINES: Array[float] = [-3.5, 18.5]
const GLOW_RADIUS: float = 38.0
const PULSE_SPEED: float = 0.7
const INK_ALPHA: float = 0.55

var _cleared: Array[StringName] = []
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cleared = cleared_concepts()


## 결말을 본 컨셉들 (슬롯을 읽기만 한다)
static func cleared_concepts() -> Array[StringName]:
	var found: Array[StringName] = []
	for slot in SaveManager.SLOT_COUNT:
		var data: SaveData = SaveManager.peek(slot)
		if data != null and data.cleared and SPOTS.has(data.concept) and not data.concept in found:
			found.append(data.concept)
	return found


func _process(delta: float) -> void:
	if _cleared.is_empty():
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	for concept in _cleared:
		_draw_seal(concept, SPOTS[concept])
	draw_set_transform(Vector2.ZERO)


func _draw_seal(concept: StringName, center: Vector2) -> void:
	var accent: Color = ConceptLook.of(concept).accent
	var pulse: float = 0.8 + 0.2 * sin(_clock * PULSE_SPEED + center.x)
	draw_set_transform(Vector2.ZERO)
	draw_circle(center, GLOW_RADIUS, Color(accent, 0.07 * pulse))
	draw_set_transform(center, SEAL_TILT)
	var area := Rect2(-SEAL_SIZE * 0.5, SEAL_SIZE)
	draw_rect(area, Color(accent.darkened(0.12), 0.32 * pulse))
	draw_rect(area.grow(-2.2), Color(MenuType.PAPER, INK_ALPHA * pulse), false, 1.0)
	var hanja: String = ConceptIntro.of(concept).hanja
	for i in 2:
		MenuType.write_centered(self, MenuType.TITLE, hanja[i], Vector2(0.0, GLYPH_BASELINES[i]), GLYPH_SIZE, Color(MenuType.PAPER, INK_ALPHA * pulse))
