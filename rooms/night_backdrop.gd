class_name NightBackdrop
extends CanvasLayer
## 테스트 방의 달밤 배경. 기술의 빛이 살아 보이도록 어둡게 깔고, 각성 중에는 달이 커지며 컨셉의 색으로 물든다.
## 용 상태에서는 비구름이 끼고 비가 내린다.
## 셰이더로만 그린 임시 배경이다. 구역별 배경 그림이 생기면 이 노드를 갈아 끼우면 된다.

const LAYER: int = -10
const SHADER: Shader = preload("res://rooms/night_sky.gdshader")
## 구역 방의 먼 배경. 0(수련장, 선택 화면)은 위의 달밤 셰이더를 그대로 쓴다.
const ZONE_SHADER: Shader = preload("res://rooms/zone_sky.gdshader")
const FIRST_ZONE: int = 1
const LAST_ZONE: int = 6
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
	_material.shader = ZONE_SHADER if _is_zone() else SHADER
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
	if _is_zone():
		_drift_ambient(delta, origin)
	else:
		_drop_leaves(delta, origin)


func _is_zone() -> bool:
	return zone >= FIRST_ZONE and zone <= LAST_ZONE


## 구역의 시간대와 빛깔(ZoneMood)을 하늘 셰이더에 넘긴다.
func _apply_zone_colors() -> void:
	if not _is_zone():
		return
	var mood: ZoneMood = ZoneMood.of(zone)
	_material.set_shader_parameter(&"zone", zone)
	var colors: Dictionary = {
		&"sky_top": mood.sky_top, &"sky_mid": mood.sky_mid, &"sky_low": mood.sky_low,
		&"far_col": mood.far_ink, &"mid_col": mood.mid_ink, &"near_col": mood.near_ink, &"mist_col": mood.mist,
		&"sun_col": mood.sun_col, &"cloud_col": mood.cloud_col, &"bird_col": mood.bird_col, &"glow_col": mood.glow_col,
	}
	for key: StringName in colors:
		var c: Color = colors[key]
		_material.set_shader_parameter(key, Vector3(c.r, c.g, c.b))
	var amounts: Dictionary = {
		&"sun_radius": mood.sun_radius, &"sun_amount": mood.sun_amount, &"halo_size": mood.halo_size,
		&"halo_amount": mood.halo_amount, &"moon_face": mood.moon_face, &"cloud_amount": mood.cloud_amount,
		&"star_amount": mood.star_amount, &"fog_amount": mood.fog_amount, &"rays_amount": mood.rays_amount,
		&"snow_caps": mood.snow_caps, &"birds": mood.birds, &"bleed_scale": mood.ink_bleed,
	}
	for key: StringName in amounts:
		_material.set_shader_parameter(key, amounts[key])
	_material.set_shader_parameter(&"sun_pos", mood.sun_pos)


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
