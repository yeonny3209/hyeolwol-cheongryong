class_name ConceptLook
extends RefCounted
## 컨셉마다 다른 색을 한곳에 모은다. 옷, 잔영, HUD, 피해 숫자, 화면 후처리, 배경이 함께 읽는다.
## 혈월은 검정 + 빨강, 청룡은 파랑 + 초록이다. (GDD 10장) 기본값은 혈월이고 청룡은 다른 것만 바꾼다.

# 옷과 장신구 (PlayerVisual)
var robe: Color = Color(0.105, 0.085, 0.140)
var robe_lit: Color = Color(0.205, 0.165, 0.255)
var robe_shade: Color = Color(0.060, 0.048, 0.085)
var lining: Color = Color(0.66, 0.05, 0.10)
var sash: Color = Color(0.92, 0.11, 0.15)
var scarf: Color = Color(1.0, 0.16, 0.17)
var scarf_end: Color = Color(0.46, 0.02, 0.07)
var hilt: Color = Color(0.40, 0.05, 0.08)
var rim_awake: Color = Color(1.0, 0.16, 0.16)
var eye: Color = Color(0.20, 0.05, 0.10)
var eye_awake: Color = Color(1.0, 0.25, 0.20)

# 잔영이 타들어 가는 가장자리와 가장 밝은 곳 (AfterImage)
var ghost_light: Vector3 = Vector3(1.0, 0.80, 0.72)
var ghost_ember: Vector3 = Vector3(1.0, 0.62, 0.42)

# 불꽃이 막 튀었을 때의 흰빛 (FxField)
var spark_hot: Color = Color(1.0, 0.94, 0.86)

# HUD
var accent: Color = Color(0.94, 0.16, 0.19)
var fill: Color = Color(0.46, 0.05, 0.10, 0.62)
var bonus: Color = Color(1.0, 0.33, 0.25)
var big: Color = Color(1.0, 0.68, 0.34)

# 화면 후처리 (screen.gdshader): 한 컷 반전의 세 색, 색 갈라짐, 각성 색감
var impact_ink: Vector3 = Vector3(0.035, 0.0, 0.015)
var impact_paper: Vector3 = Vector3(1.0, 0.95, 0.91)
var impact_accent: Vector3 = Vector3(0.86, 0.02, 0.07)
var split_tint: Vector3 = Vector3(1.0, 0.10, 0.16)
var awaken_tone: Vector3 = Vector3(1.15, 0.62, 0.66)
var awaken_gain: Vector3 = Vector3(1.06, 0.92, 0.94)
var awaken_edge: Vector3 = Vector3(0.20, 0.0, 0.015)
## 강조색을 붉은 쪽(0)에서 찾을지 푸른 쪽(1)에서 찾을지. 배경의 각성 색도 이 값을 따른다.
var azure: float = 0.0
## 비급을 고르면 팔에 새겨지는 문양 (GDD 2.6): 혈월은 칼을 쥔 오른팔(앞 팔)에 검은 문양, 청룡은 왼팔(뒤 팔)에 푸른 물결.
## 테두리 색이 투명하면 문양이 없다 (프롤로그의 기본 검).
var arm_mark: Color = Color(0.03, 0.01, 0.02)
var arm_mark_rim: Color = Color(0.70, 0.08, 0.12)
var arm_mark_front: bool = true

static var _looks: Dictionary = {}


static func current() -> ConceptLook:
	return of(GameState.concept)


static func of(concept: StringName) -> ConceptLook:
	if not _looks.has(concept):
		match concept:
			GameState.CONCEPT_CHEONGRYONG: _looks[concept] = _cheongryong()
			GameState.CONCEPT_PLAIN: _looks[concept] = _plain()
			_: _looks[concept] = ConceptLook.new()
	return _looks[concept]


## 비급을 고르기 전 (프롤로그): 먹빛 옷에 손목의 낡은 붉은 천 하나. 잔영과 불꽃은 흰 먹빛이다. (GDD 2.3)
static func _plain() -> ConceptLook:
	var look := ConceptLook.new()
	look.robe = Color(0.115, 0.105, 0.120)
	look.robe_lit = Color(0.215, 0.200, 0.225)
	look.robe_shade = Color(0.065, 0.060, 0.070)
	look.lining = Color(0.40, 0.36, 0.34)
	look.sash = Color(0.62, 0.20, 0.17)
	look.scarf = Color(0.70, 0.24, 0.20)
	look.scarf_end = Color(0.36, 0.12, 0.10)
	look.hilt = Color(0.30, 0.24, 0.20)
	look.ghost_light = Vector3(0.95, 0.93, 0.90)
	look.ghost_ember = Vector3(0.80, 0.78, 0.74)
	look.accent = Color(0.86, 0.80, 0.72)
	look.fill = Color(0.30, 0.28, 0.26, 0.62)
	look.bonus = Color(0.95, 0.90, 0.82)
	look.big = Color(1.0, 0.92, 0.70)
	look.impact_accent = Vector3(0.55, 0.50, 0.46)
	look.split_tint = Vector3(0.80, 0.78, 0.74)
	look.arm_mark_rim = Color(0, 0, 0, 0)
	return look


static func _cheongryong() -> ConceptLook:
	var look := ConceptLook.new()
	look.robe = Color(0.060, 0.090, 0.150)
	look.robe_lit = Color(0.115, 0.200, 0.290)
	look.robe_shade = Color(0.030, 0.050, 0.090)
	look.lining = Color(0.04, 0.46, 0.52)
	look.sash = Color(0.22, 0.86, 0.66)
	look.scarf = Color(0.16, 0.66, 1.0)
	look.scarf_end = Color(0.02, 0.30, 0.42)
	look.hilt = Color(0.05, 0.26, 0.34)
	look.rim_awake = Color(0.22, 0.84, 1.0)
	look.eye = Color(0.03, 0.12, 0.22)
	look.eye_awake = Color(0.55, 1.0, 0.96)
	look.ghost_light = Vector3(0.76, 0.98, 1.0)
	look.ghost_ember = Vector3(0.44, 0.96, 0.94)
	look.spark_hot = Color(0.90, 1.0, 1.0)
	look.accent = Color(0.22, 0.80, 0.98)
	look.fill = Color(0.02, 0.24, 0.42, 0.66)
	look.bonus = Color(0.36, 0.90, 1.0)
	look.big = Color(0.52, 1.0, 0.80)
	look.impact_ink = Vector3(0.0, 0.012, 0.032)
	look.impact_paper = Vector3(0.92, 0.98, 1.0)
	look.impact_accent = Vector3(0.02, 0.36, 0.78)
	look.split_tint = Vector3(0.10, 0.72, 1.0)
	look.awaken_tone = Vector3(0.58, 1.02, 1.18)
	look.awaken_gain = Vector3(0.90, 1.01, 1.07)
	look.awaken_edge = Vector3(0.0, 0.07, 0.17)
	look.azure = 1.0
	look.arm_mark = Color(0.62, 0.92, 1.0)
	look.arm_mark_rim = Color(0.10, 0.46, 0.70)
	look.arm_mark_front = false
	return look
