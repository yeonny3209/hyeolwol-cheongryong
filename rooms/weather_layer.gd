class_name WeatherLayer
extends CanvasLayer
## 구역의 날씨(ZoneMood.weather: 댓잎, 먼지, 눈, 바람결, 물방울, 불티)와 앞쪽 안개.
## 입자는 셰이더가 화면 한 장에 그린다. 월드(0) 위, 화면 후처리(ScreenFx 5) 아래라 구역 색보정을 함께 받는다.

const LAYER: int = 2
const SHADER: Shader = preload("res://rooms/weather.gdshader")

## 방이 붙이기 전에 정한다
var mood: ZoneMood
var _material: ShaderMaterial
var _clock: float = 0.0


func _ready() -> void:
	layer = LAYER
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	_material.set_shader_parameter(&"kind", int(mood.weather))
	_material.set_shader_parameter(&"density", mood.weather_density)
	_material.set_shader_parameter(&"wind", mood.wind)
	var fog: Color = mood.front_fog_col
	_material.set_shader_parameter(&"fog_col", Vector3(fog.r, fog.g, fog.b))
	_material.set_shader_parameter(&"fog_amount", mood.front_fog)
	_material.set_shader_parameter(&"fog_low", mood.front_fog_low)
	var rect := ColorRect.new()
	rect.material = _material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"camera", -get_viewport().canvas_transform.origin)
