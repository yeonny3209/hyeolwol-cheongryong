class_name DashEffect
extends RefCounted
## 대시 연출 모음. 두 컨셉이 함께 쓰고 색만 컨셉이 정한다. 게임 규칙과 무관한 그림 효과만 둔다. (GDD 3.2)

const RING: Shader = preload("res://characters/fx/shaders/ring.gdshader")
const RIBBON: Shader = preload("res://characters/fx/shaders/ribbon.gdshader")

const NEUTRAL_TINT: Color = Color(0.85, 0.85, 0.95, 0.6)
## 공중 대시 중 몸이 앞으로 기우는 각도
const TILT_DEG: float = 20.0

const GROUND_RING: float = 34.0
const AIR_RING: float = 46.0
## 달려 나간 자리에 남는 바람 줄기의 높이(몸 중심 기준)와 길이
const WIND_LINES: Array[float] = [-13.0, -2.0, 9.0]
const GROUND_WIND: float = 62.0
const AIR_WIND: float = 96.0


## 땅에서는 발밑에 파동이 눕고, 공중에서는 진행 방향으로 선 파동을 뚫고 나간다.
static func launch(host: Node, foot: Vector2, body: Vector2, facing: int, tint: Color, is_air: bool) -> void:
	var colors: Dictionary = palette(tint)
	var back := Vector2(-facing, 0.0)
	if is_air:
		_ring(host, foot + body, AIR_RING, Vector2(0.34, 1.0), 0.34, colors)
		_ring(host, foot + body + back * 10.0, AIR_RING * 0.6, Vector2(0.34, 1.0), 0.26, colors)
		FxField.sparks(host, foot + body, 18, back, 70.0, 300.0, tint)
		FxField.embers(host, foot + body, 12, 12.0, 60.0, tint)
		FxLight.flash(host, foot + body, tint, 90.0, 1.1, 0.28)
		ScreenFx.kick(host, -back, 5.0)
	else:
		_ring(host, foot, GROUND_RING, Vector2(1.0, 0.26), 0.30, colors)
		FxField.sparks(host, foot + Vector2(0.0, -2.0), 9, back + Vector2(0.0, -0.35), 50.0, 190.0, tint)
		FxField.ink(host, foot + Vector2(0.0, -2.0), 6, back + Vector2(0.0, -0.5), 60.0, 120.0, Color(0.10, 0.07, 0.12, 0.8))
		ScreenFx.kick(host, -back, 2.5)
	_wind(host, foot + body, back, AIR_WIND if is_air else GROUND_WIND, colors)


static func _ring(host: Node, at: Vector2, radius: float, flatten: Vector2, life: float, colors: Dictionary) -> void:
	var params: Dictionary = {&"radius_from": radius * 0.35, &"radius_to": radius, &"band": 9.0, &"flatten": flatten, &"ink": 0.0}
	params.merge(colors)
	FxQuad.spawn(host, RING, at, Vector2.ONE * (radius + 10.0) * 2.0, life, params)


static func _wind(host: Node, center: Vector2, back: Vector2, length: float, colors: Dictionary) -> void:
	for i in WIND_LINES.size():
		var from: Vector2 = center + Vector2(0.0, WIND_LINES[i]) + back * FxKit.art_rng.randf_range(4.0, 16.0)
		var params: Dictionary = {&"ink": 0.0, &"core": 0.6, &"root": 0.1}
		params.merge(colors)
		FxRibbon.straight(host, RIBBON, from, from - back * length * FxKit.art_rng.randf_range(0.7, 1.0), 7.0, 0.26, params, i * 0.02)


## 한 가지 색에서 연출 셰이더가 쓰는 색 묶음을 만든다.
static func palette(tint: Color) -> Dictionary:
	var base := Vector3(tint.r, tint.g, tint.b)
	return {
		&"c_hot": base.lerp(Vector3.ONE, 0.75),
		&"c_bright": base.lerp(Vector3.ONE, 0.30),
		&"c_mid": base,
		&"c_deep": base * 0.40,
		&"c_ink": base * 0.06,
	}


## 진행도 k(1=가장 기울어짐, 0=똑바로)에 맞춘 회전각. 바라보는 쪽으로 숙인다.
static func tilt_angle(facing: int, k: float) -> float:
	return facing * deg_to_rad(TILT_DEG) * k
