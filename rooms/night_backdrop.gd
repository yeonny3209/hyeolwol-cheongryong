class_name NightBackdrop
extends CanvasLayer
## 테스트 방의 달밤 배경. 기술의 빛이 살아 보이도록 어둡게 깔고, 각성 중에는 달이 커지며 컨셉의 색으로 물든다.
## 용 상태에서는 비구름이 끼고 비가 내린다.
## 셰이더로만 그린 임시 배경이다. 구역별 배경 그림이 생기면 이 노드를 갈아 끼우면 된다.

const LAYER: int = -10
const SHADER: Shader = preload("res://rooms/night_sky.gdshader")
## 구역 방의 먼 배경. 0(수련장, 선택 화면)은 위의 달밤 셰이더를 그대로 쓴다.
const ZONE_SHADER: Shader = preload("res://rooms/zone_sky.gdshader")
## 구역별 색: 하늘 위/가운데/아래, 먼/가운데/가까운 능선, 안개, 달, 빛, 달 세기, 별 세기, 안개 세기 (GDD 3.2 분위기)
const ZONE_COLORS: Dictionary = {
	1: [Color(0.02, 0.04, 0.06), Color(0.05, 0.11, 0.14), Color(0.14, 0.25, 0.26), Color(0.07, 0.13, 0.15), Color(0.05, 0.10, 0.11), Color(0.02, 0.05, 0.05), Color(0.16, 0.27, 0.28), Color(0.82, 0.88, 0.80), Color(0.9, 0.9, 0.6), 1.0, 1.0, 0.45],
	2: [Color(0.02, 0.02, 0.04), Color(0.05, 0.04, 0.09), Color(0.12, 0.10, 0.17), Color(0.06, 0.05, 0.10), Color(0.04, 0.035, 0.07), Color(0.02, 0.015, 0.03), Color(0.14, 0.12, 0.19), Color(0.70, 0.66, 0.74), Color(0.9, 0.6, 0.3), 0.7, 0.6, 0.5],
	3: [Color(0.02, 0.03, 0.07), Color(0.06, 0.09, 0.17), Color(0.17, 0.22, 0.33), Color(0.10, 0.13, 0.21), Color(0.06, 0.08, 0.13), Color(0.02, 0.03, 0.05), Color(0.20, 0.25, 0.34), Color(0.86, 0.90, 0.98), Color(0.95, 0.5, 0.3), 1.0, 1.2, 0.35],
	4: [Color(0.05, 0.05, 0.07), Color(0.14, 0.13, 0.15), Color(0.30, 0.27, 0.27), Color(0.18, 0.17, 0.19), Color(0.12, 0.11, 0.13), Color(0.06, 0.05, 0.06), Color(0.40, 0.38, 0.40), Color(0.90, 0.86, 0.80), Color(0.9, 0.9, 0.9), 0.5, 0.3, 0.75],
	5: [Color(0.01, 0.015, 0.03), Color(0.03, 0.05, 0.08), Color(0.05, 0.08, 0.12), Color(0.06, 0.09, 0.13), Color(0.015, 0.025, 0.04), Color(0.01, 0.015, 0.025), Color(0.08, 0.14, 0.18), Color(0.6, 0.8, 0.9), Color(0.30, 0.80, 0.95), 0.0, 0.0, 0.3],
	6: [Color(0.03, 0.0, 0.02), Color(0.10, 0.02, 0.05), Color(0.25, 0.05, 0.08), Color(0.08, 0.02, 0.04), Color(0.05, 0.01, 0.03), Color(0.02, 0.0, 0.01), Color(0.22, 0.06, 0.09), Color(0.9, 0.3, 0.25), Color(1.0, 0.25, 0.2), 0.0, 0.3, 0.4],
}
const COLOR_UNIFORMS: Array[StringName] = [&"sky_top", &"sky_mid", &"sky_low", &"far_col", &"mid_col", &"near_col", &"mist_col", &"moon_col", &"glow_col"]
## 구역마다 공기 중에 떠도는 것을 하나씩 흘리는 간격(초)
const AMBIENT_INTERVAL: Dictionary = {1: 0.5, 2: 0.35, 3: 0.12, 4: 0.3, 5: 0.25, 6: 0.15}

## 1~6이면 구역 배경을 그린다. 방이 붙이기 전에 정한다.
var zone: int = 0
const LEAF_INTERVAL: float = 0.55
const LEAF_COUNT: int = 1
const SCREEN: Vector2 = Vector2(640.0, 360.0)

var _material: ShaderMaterial
var _clock: float = 0.0
var _leaf_left: float = 0.0


func _ready() -> void:
	layer = LAYER
	_material = ShaderMaterial.new()
	_material.shader = ZONE_SHADER if ZONE_COLORS.has(zone) else SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	_apply_zone_colors()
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
	if ZONE_COLORS.has(zone):
		_drift_ambient(delta, origin)
	else:
		_drop_leaves(delta, origin)


func _apply_zone_colors() -> void:
	if not ZONE_COLORS.has(zone):
		return
	var colors: Array = ZONE_COLORS[zone]
	_material.set_shader_parameter(&"zone", zone)
	for i in COLOR_UNIFORMS.size():
		var c: Color = colors[i]
		_material.set_shader_parameter(COLOR_UNIFORMS[i], Vector3(c.r, c.g, c.b))
	_material.set_shader_parameter(&"moon_amount", colors[9])
	_material.set_shader_parameter(&"star_amount", colors[10])
	_material.set_shader_parameter(&"fog_amount", colors[11])


## 구역의 공기: 반딧불과 잎(대숲), 먼지(사원), 눈(요새), 바람 안개(협곡), 물방울(수맥), 불티(최종)
func _drift_ambient(delta: float, origin: Vector2) -> void:
	_leaf_left -= delta
	if _leaf_left > 0.0:
		return
	_leaf_left = AMBIENT_INTERVAL[zone] * randf_range(0.6, 1.5)
	var host: Node = get_parent()
	var anywhere: Vector2 = origin + Vector2(randf_range(0.0, 1.0) * SCREEN.x, randf_range(0.1, 0.9) * SCREEN.y)
	var top: Vector2 = origin + Vector2(randf_range(0.0, 1.2) * SCREEN.x, -8.0)
	match zone:
		1:
			if randf() < 0.5:
				FxField.embers(host, anywhere, 1, 4.0, 8.0, Color(0.85, 1.0, 0.45, 0.9), 2.4)
			else:
				FxField.leaves(host, origin + Vector2(randf_range(0.2, 1.1) * SCREEN.x, randf_range(0.05, 0.4) * SCREEN.y), 1, Vector2(-1.0, 0.35), 30.0, 60.0, 10.0, 3.2)
		2:
			FxField.embers(host, anywhere, 1, 6.0, 4.0, Color(0.70, 0.66, 0.60, 0.5), 3.0)
		3:
			FxField.drops(host, top, 1, Vector2(-0.3, 1.0), 10.0, 40.0, Color(0.92, 0.95, 1.0, 0.85), 8.0, 1.0)
		4:
			FxField.mist(host, origin + Vector2(SCREEN.x + 10.0, randf_range(0.2, 0.95) * SCREEN.y), 1, 4.0, 90.0, Color(0.85, 0.85, 0.88, 0.22), 6.0, 26.0)
		5:
			FxField.drops(host, top + Vector2(0.0, 20.0), 1, Vector2.DOWN, 2.0, 160.0, Color(0.55, 0.85, 1.0, 0.85), 2.2, 1.0)
		6:
			FxField.embers(host, origin + Vector2(randf_range(0.0, 1.0) * SCREEN.x, SCREEN.y + 4.0), 1, 6.0, 30.0, Color(1.0, 0.35, 0.22, 0.9), 4.0)


## 바람에 단풍잎이 한 장씩 흘러간다. 화면이 멈춰 있어도 공기가 살아 있게 한다.
func _drop_leaves(delta: float, origin: Vector2) -> void:
	_leaf_left -= delta
	if _leaf_left > 0.0:
		return
	_leaf_left = LEAF_INTERVAL * randf_range(0.6, 1.5)
	var at: Vector2 = origin + Vector2(randf_range(0.2, 1.1) * SCREEN.x, randf_range(0.05, 0.5) * SCREEN.y)
	FxField.leaves(get_parent(), at, LEAF_COUNT, Vector2(-1.0, 0.35), 30.0, 70.0, 10.0, 3.2)
