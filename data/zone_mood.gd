class_name ZoneMood
extends RefCounted
## 구역마다 다른 시간대와 빛깔. 하늘(배경 셰이더), 세상 전체의 빛(CanvasModulate), 화면 색보정(ScreenFx),
## 등불 세기, 날씨가 모두 이 한 곳의 값을 읽는다. 구역의 분위기를 바꾸려면 여기만 고치면 된다.
## (2026-12-13 사용자 선택: 구역마다 다른 색, 빛과 안개와 날씨, 수묵화 느낌. GDD 3.2 분위기, 10장)
## 0 수련장(달밤), 1 새벽 대숲, 2 노을 진 폐허 사원, 3 눈 오는 낮의 산중 요새, 4 안개 낀 아침의 협곡, 5 물빛 동굴, 6 핏빛 달밤

## 날씨: 대숲 잎, 사원 먼지, 눈, 바람과 안개, 동굴 물방울과 포자, 불티와 재
enum Weather { NONE, LEAVES, DUST, SNOW, WIND, DRIPS, EMBERS }

static var _cache: Dictionary = {}

var zone: int = 0

# --- 하늘 ---
var sky_top: Color
var sky_mid: Color
var sky_low: Color
## 해나 달. sun_pos는 하늘 그림(640×360) 안의 자리다.
var sun_col: Color
var sun_pos: Vector2
var sun_radius: float = 30.0
var sun_amount: float = 1.0
var halo_size: float = 30.0
var halo_amount: float = 0.22
## 1이면 달 표면 무늬, 0이면 매끈한 해
var moon_face: float = 1.0
var cloud_col: Color
var cloud_amount: float = 0.7
var star_amount: float = 0.0
var fog_amount: float = 0.45
## 해에서 뻗는 빛줄기 (동굴은 천장 틈의 빛)
var rays_amount: float = 0.0
## 능선 꼭대기에 쌓인 눈
var snow_caps: float = 0.0
var birds: float = 0.0
var bird_col: Color = Color(0.05, 0.05, 0.05)
## 균열, 동굴 물빛처럼 스스로 빛나는 것
var glow_col: Color = Color(1.0, 0.3, 0.2)

# --- 먹으로 그린 능선 ---
var far_ink: Color
var mid_ink: Color
var near_ink: Color
## 능선 아래를 덮는 안개(종이)
var mist: Color
## 능선의 먹이 아래로 번지는 길이 배율
var ink_bleed: float = 1.0

# --- 세상의 빛 ---
## 방 전체에 드리우는 빛깔 (CanvasModulate)
var ambient: Color = Color.WHITE
## 해를 받은 지형 윗면의 빛
var rim: Color = Color.WHITE
## 지형 뒤 배경 소품(대숲, 성벽, 바위 기둥)이 아래로 갈수록 잠기는 안개. 방 높이의 비율로 시작점을 적는다.
var back_mist_from: float = 0.5
var back_mist_alpha: float = 0.3
## 등롱, 창, 횃불, 수정의 빛깔과 세기. 낮일수록 약하다.
var lantern: Color = Color(1.0, 0.72, 0.40)
var lantern_power: float = 1.0

# --- 화면 색보정 (ScreenFx) ---
var grade_shadow: Color = Color.BLACK
var grade_light: Color = Color.BLACK
var saturation: float = 1.0
var contrast: float = 1.0
## 화면 가장자리를 먹(어두운 구역) 또는 종이(밝은 구역)로 물들인다
var edge_color: Color = Color(0.0, 0.0, 0.0)
var edge_amount: float = 0.32
## 종이 결의 세기
var paper: float = 0.5
## 밝은 것 둘레의 빛 번짐. 밝은 하늘의 구역(눈, 안개)은 번짐이 하늘 전체를 하얗게 태우므로 약하게 둔다.
var bloom: float = 0.7

# --- 날씨 ---
var weather: Weather = Weather.NONE
var weather_density: float = 1.0
## 바람 세기. 날씨가 옆으로 흐르는 정도와 풀이 눕는 정도.
var wind: float = 0.0
## 인물 앞을 지나는 안개. front_fog_low는 화면 높이 비율로, 이 아래로 갈수록 짙다(0이면 고르게).
var front_fog: float = 0.0
var front_fog_low: float = 0.6
var front_fog_col: Color = Color.WHITE


static func of(zone_id: int) -> ZoneMood:
	if not _cache.has(zone_id):
		_cache[zone_id] = _make(zone_id)
	return _cache[zone_id]


static func _make(zone_id: int) -> ZoneMood:
	var mood := ZoneMood.new()
	mood.zone = zone_id
	match zone_id:
		1: mood._dawn_bamboo()
		2: mood._dusk_temple()
		3: mood._snow_fortress()
		4: mood._fog_canyon()
		5: mood._water_cave()
		6: mood._blood_night()
		_: mood._practice_night()
	return mood


## 새벽 대숲: 푸르고 조용하다(GDD 3.2). 지평선이 복숭앗빛으로 밝아 오고 낮게 뜬 해가 대숲 사이로 빛줄기를 낸다.
func _dawn_bamboo() -> void:
	_sky(Color(0.11, 0.17, 0.26), Color(0.33, 0.44, 0.50), Color(0.88, 0.76, 0.60))
	_sun(Color(1.0, 0.88, 0.66), Vector2(500, 222), 16.0, 0.9, 70.0, 0.45, 0.0)
	_air(Color(0.96, 0.78, 0.66), 0.55, 0.25, 0.55, 0.5, 0.0, 0.6, Color(0.10, 0.14, 0.16), Color(1.0, 0.85, 0.55))
	_ink(Color(0.42, 0.52, 0.56), Color(0.25, 0.35, 0.37), Color(0.10, 0.17, 0.17), Color(0.74, 0.78, 0.72))
	_world(Color(0.90, 0.95, 0.96), Color(0.98, 0.84, 0.58), Color(1.0, 0.72, 0.40), 0.75)
	_screen(Color(0.0, 0.035, 0.05), Color(0.05, 0.025, 0.0), 1.05, 1.04, Color(0.02, 0.05, 0.06), 0.30, 0.6)
	_weather(Weather.LEAVES, 1.0, 0.3)
	_back_mist(0.45, 0.35)
	bloom = 0.45
	_front_fog(0.24, 0.55, mist)


## 노을 진 폐허 사원: 어둡고 고요하다(GDD 3.2). 보랏빛 하늘 아래 붉은 해가 지붕선 너머로 가라앉는다.
func _dusk_temple() -> void:
	_sky(Color(0.09, 0.06, 0.15), Color(0.36, 0.17, 0.27), Color(0.95, 0.50, 0.24))
	_sun(Color(1.0, 0.56, 0.26), Vector2(170, 236), 30.0, 1.0, 90.0, 0.55, 0.0)
	_air(Color(0.98, 0.58, 0.36), 0.75, 0.35, 0.4, 0.65, 0.0, 0.5, Color(0.06, 0.03, 0.05), Color(1.0, 0.6, 0.3))
	_ink(Color(0.36, 0.18, 0.24), Color(0.17, 0.08, 0.13), Color(0.06, 0.03, 0.06), Color(0.60, 0.31, 0.29))
	_world(Color(0.96, 0.84, 0.84), Color(1.0, 0.64, 0.36), Color(1.0, 0.62, 0.30), 0.95)
	_screen(Color(0.04, 0.0, 0.05), Color(0.05, 0.02, 0.0), 1.0, 1.05, Color(0.05, 0.01, 0.04), 0.34, 0.6)
	_weather(Weather.DUST, 1.0, 0.15)
	_back_mist(0.5, 0.25)
	bloom = 0.5
	_front_fog(0.08, 0.6, mist)


## 눈 오는 낮의 산중 요새: 잿빛 하늘과 눈 덮인 먹빛 산. 해는 구름 뒤의 흐린 원이다.
func _snow_fortress() -> void:
	_sky(Color(0.46, 0.52, 0.60), Color(0.64, 0.69, 0.75), Color(0.83, 0.85, 0.88))
	_sun(Color(0.98, 0.98, 1.0), Vector2(430, 80), 22.0, 0.35, 80.0, 0.25, 0.0)
	_air(Color(0.58, 0.62, 0.68), 0.85, 0.0, 0.3, 0.0, 1.0, 0.0, Color(0.2, 0.2, 0.22), Color(0.95, 0.5, 0.3))
	_ink(Color(0.32, 0.36, 0.44), Color(0.20, 0.23, 0.30), Color(0.10, 0.12, 0.17), Color(0.70, 0.74, 0.80))
	_world(Color(0.94, 0.96, 1.0), Color(0.92, 0.95, 1.0), Color(1.0, 0.62, 0.34), 0.55)
	_screen(Color(0.0, 0.02, 0.05), Color(0.0, 0.01, 0.03), 0.86, 1.06, Color(0.86, 0.89, 0.93), 0.22, 0.7)
	_weather(Weather.SNOW, 1.0, 0.5)
	_back_mist(0.45, 0.2)
	bloom = 0.08
	ink_bleed = 2.6
	_front_fog(0.12, 0.0, mist)


## 안개 낀 아침의 협곡: 종이처럼 흰 안개 속에 먹으로 세운 바위 기둥. 바람이 거세다(GDD 3.2).
func _fog_canyon() -> void:
	_sky(Color(0.58, 0.62, 0.61), Color(0.77, 0.77, 0.73), Color(0.89, 0.87, 0.81))
	_sun(Color(1.0, 0.97, 0.88), Vector2(150, 70), 24.0, 0.7, 110.0, 0.3, 0.0)
	_air(Color(0.96, 0.95, 0.91), 0.6, 0.0, 0.6, 0.35, 0.0, 0.7, Color(0.16, 0.16, 0.15), Color(0.9, 0.9, 0.9))
	_ink(Color(0.50, 0.52, 0.50), Color(0.31, 0.32, 0.31), Color(0.15, 0.16, 0.15), Color(0.86, 0.85, 0.80))
	_world(Color(1.0, 0.98, 0.95), Color(1.0, 0.96, 0.86), Color(1.0, 0.70, 0.40), 0.4)
	_screen(Color(0.02, 0.02, 0.0), Color(0.04, 0.03, 0.0), 0.82, 1.04, Color(0.93, 0.91, 0.85), 0.2, 0.9)
	_weather(Weather.WIND, 1.0, 1.0)
	_back_mist(0.25, 0.6)
	bloom = 0.06
	ink_bleed = 1.6
	_front_fog(0.30, 0.0, mist)


## 물빛 동굴: 하늘 대신 어두운 바위. 천장 틈으로 가는 빛이 들고 바닥의 물과 이끼가 푸르게 빛난다.
func _water_cave() -> void:
	_sky(Color(0.02, 0.035, 0.05), Color(0.04, 0.08, 0.11), Color(0.06, 0.12, 0.15))
	_sun(Color(0.60, 0.90, 1.0), Vector2(320, -40), 1.0, 0.0, 1.0, 0.0, 0.0)
	_air(Color(0.1, 0.2, 0.25), 0.0, 0.0, 0.35, 1.0, 0.0, 0.0, Color(0.0, 0.0, 0.0), Color(0.30, 0.85, 0.95))
	_ink(Color(0.08, 0.13, 0.17), Color(0.04, 0.07, 0.10), Color(0.015, 0.03, 0.045), Color(0.10, 0.20, 0.25))
	_world(Color(0.70, 0.82, 0.92), Color(0.45, 0.95, 1.0), Color(0.45, 0.95, 1.0), 1.0)
	_screen(Color(0.0, 0.02, 0.05), Color(0.0, 0.03, 0.04), 1.05, 1.05, Color(0.0, 0.02, 0.04), 0.40, 0.4)
	_weather(Weather.DRIPS, 1.0, 0.0)
	_back_mist(0.5, 0.3)
	bloom = 0.75
	_front_fog(0.16, 0.7, Color(0.20, 0.38, 0.44))


## 핏빛 달밤: 갈라진 하늘 아래 커다란 붉은 달. 결전의 구역이다.
func _blood_night() -> void:
	_sky(Color(0.03, 0.0, 0.015), Color(0.15, 0.02, 0.04), Color(0.36, 0.05, 0.06))
	_sun(Color(0.96, 0.28, 0.22), Vector2(450, 104), 46.0, 1.0, 60.0, 0.4, 1.0)
	_air(Color(0.35, 0.06, 0.08), 0.6, 0.3, 0.25, 0.0, 0.0, 0.0, Color(0.0, 0.0, 0.0), Color(1.0, 0.25, 0.2))
	_ink(Color(0.13, 0.02, 0.04), Color(0.065, 0.01, 0.025), Color(0.022, 0.004, 0.01), Color(0.18, 0.03, 0.045))
	_world(Color(0.90, 0.70, 0.74), Color(1.0, 0.34, 0.28), Color(1.0, 0.32, 0.22), 1.0)
	_screen(Color(0.03, 0.0, 0.02), Color(0.03, 0.0, 0.0), 0.92, 1.08, Color(0.04, 0.0, 0.01), 0.38, 0.5)
	_weather(Weather.EMBERS, 1.0, 0.2)
	_back_mist(0.5, 0.25)
	bloom = 0.2
	ink_bleed = 1.3
	_front_fog(0.10, 0.6, Color(0.30, 0.06, 0.08))


## 수련장과 선택 화면의 달밤. 하늘은 따로 그리므로 세상의 빛과 화면 값만 쓴다.
func _practice_night() -> void:
	_sky(Color(0.02, 0.03, 0.06), Color(0.05, 0.08, 0.13), Color(0.14, 0.20, 0.24))
	_sun(Color(0.80, 0.84, 0.78), Vector2(470, 96), 30.0, 1.0, 30.0, 0.22, 1.0)
	_air(Color(0.2, 0.25, 0.3), 0.7, 1.0, 0.45, 0.0, 0.0, 0.0, Color(0.0, 0.0, 0.0), Color(1.0, 0.3, 0.2))
	_ink(Color(0.07, 0.10, 0.13), Color(0.05, 0.08, 0.10), Color(0.02, 0.04, 0.05), Color(0.16, 0.22, 0.26))
	_world(Color(0.74, 0.70, 0.86), Color(0.5, 0.5, 0.6), Color(1.0, 0.72, 0.40), 1.0)
	_screen(Color.BLACK, Color.BLACK, 1.0, 1.0, Color.BLACK, 0.32, 0.4)
	_weather(Weather.NONE, 0.0, 0.3)
	_back_mist(0.5, 0.0)


func _sky(top: Color, middle: Color, low: Color) -> void:
	sky_top = top
	sky_mid = middle
	sky_low = low


func _sun(color: Color, at: Vector2, radius: float, amount: float, halo: float, halo_power: float, moon: float) -> void:
	sun_col = color
	sun_pos = at
	sun_radius = radius
	sun_amount = amount
	halo_size = halo
	halo_amount = halo_power
	moon_face = moon


func _air(clouds: Color, cloud_power: float, stars: float, fog: float, rays: float, snow: float, flock: float, flock_col: Color, glow: Color) -> void:
	cloud_col = clouds
	cloud_amount = cloud_power
	star_amount = stars
	fog_amount = fog
	rays_amount = rays
	snow_caps = snow
	birds = flock
	bird_col = flock_col
	glow_col = glow


func _ink(far: Color, middle: Color, near: Color, haze: Color) -> void:
	far_ink = far
	mid_ink = middle
	near_ink = near
	mist = haze


func _world(tint: Color, sunlit: Color, lamp: Color, lamp_power: float) -> void:
	ambient = tint
	rim = sunlit
	lantern = lamp
	lantern_power = lamp_power


func _screen(shadow: Color, light: Color, sat: float, con: float, edge: Color, edge_power: float, grain: float) -> void:
	grade_shadow = shadow
	grade_light = light
	saturation = sat
	contrast = con
	edge_color = edge
	edge_amount = edge_power
	paper = grain


func _back_mist(from: float, alpha: float) -> void:
	back_mist_from = from
	back_mist_alpha = alpha


func _front_fog(amount: float, low: float, color: Color) -> void:
	front_fog = amount
	front_fog_low = low
	front_fog_col = color


func _weather(kind: Weather, density: float, breeze: float) -> void:
	weather = kind
	weather_density = density
	wind = breeze
