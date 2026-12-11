class_name NightBackdrop
extends CanvasLayer
## 테스트 방의 달밤 배경. 기술의 빛이 살아 보이도록 어둡게 깔고, 각성 중에는 달이 커지며 컨셉의 색으로 물든다.
## 용 상태에서는 비구름이 끼고 비가 내린다.
## 셰이더로만 그린 임시 배경이다. 구역별 배경 그림이 생기면 이 노드를 갈아 끼우면 된다.

const LAYER: int = -10
const SHADER: Shader = preload("res://rooms/night_sky.gdshader")
const LEAF_INTERVAL: float = 0.55
const LEAF_COUNT: int = 1
const SCREEN: Vector2 = Vector2(640.0, 360.0)

var _material: ShaderMaterial
var _clock: float = 0.0
var _leaf_left: float = 0.0


func _ready() -> void:
	layer = LAYER
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	var rect := ColorRect.new()
	rect.material = _material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _process(delta: float) -> void:
	_clock += delta
	var origin: Vector2 = -get_viewport().canvas_transform.origin
	_material.set_shader_parameter(&"camera", origin)
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"awaken", ScreenFx.awaken_amount())
	_material.set_shader_parameter(&"storm", ScreenFx.storm_amount())
	_material.set_shader_parameter(&"azure", ConceptLook.current().azure)
	_drop_leaves(delta, origin)


## 바람에 단풍잎이 한 장씩 흘러간다. 화면이 멈춰 있어도 공기가 살아 있게 한다.
func _drop_leaves(delta: float, origin: Vector2) -> void:
	_leaf_left -= delta
	if _leaf_left > 0.0:
		return
	_leaf_left = LEAF_INTERVAL * randf_range(0.6, 1.5)
	var at: Vector2 = origin + Vector2(randf_range(0.2, 1.1) * SCREEN.x, randf_range(0.05, 0.5) * SCREEN.y)
	FxField.leaves(get_parent(), at, LEAF_COUNT, Vector2(-1.0, 0.35), 30.0, 70.0, 10.0, 3.2)
