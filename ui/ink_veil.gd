class_name InkVeil
extends CanvasLayer
## 장면을 넘길 때 화면을 덮었다가 걷히는 먹. 장면이 바뀌어도 남아 있도록 트리의 뿌리에 붙는다.

const SHADER: Shader = preload("res://ui/ink_veil.gdshader")
const LAYER: int = 100
const CLOSE_TIME: float = 0.75
const OPEN_TIME: float = 0.85
## 새 장면이 처음 그려질 때 걸리는 한 박자를 먹 뒤에 숨긴다
const HOLD_TIME: float = 0.18

var _material: ShaderMaterial
var _pace: float = 1.0


## 먹을 덮고, 다 덮이면 scene으로 넘어간 뒤 걷는다.
## pace가 1보다 작으면 그만큼 빨리 덮고 걷는다 (방 사이 이동처럼 자주 지나는 곳).
static func travel(tree: SceneTree, scene: String, concept: StringName, from: Vector2, pace: float = 1.0) -> void:
	var veil := InkVeil.new()
	veil._pace = pace
	tree.root.add_child(veil)
	veil._dress(ConceptLook.of(concept), from)
	veil._run(scene)


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	var rect := ColorRect.new()
	rect.material = _material
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 넘어가는 동안 들어온 클릭을 막는다
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(rect)


func _dress(look: ConceptLook, from: Vector2) -> void:
	_material.set_shader_parameter(&"ink", look.impact_ink)
	_material.set_shader_parameter(&"rim", Vector3(look.accent.r, look.accent.g, look.accent.b))
	_material.set_shader_parameter(&"center", from)


func _run(scene: String) -> void:
	await _sweep(0.0, 1.0, CLOSE_TIME * _pace)
	get_tree().change_scene_to_file(scene)
	await get_tree().create_timer(HOLD_TIME * _pace).timeout
	await _sweep(1.0, 0.0, OPEN_TIME * _pace)
	queue_free()


func _sweep(from: float, to: float, time: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void: _material.set_shader_parameter(&"cover", value), from, to, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
