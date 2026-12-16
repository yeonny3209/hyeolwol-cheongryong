class_name ZoneMood
extends RefCounted
## 구역마다 다른 시간대와 빛깔. 하늘(배경 셰이더), 세상 전체의 빛(CanvasModulate), 화면 색보정(ScreenFx),
## 등불 세기, 날씨가 모두 이 한 곳의 값을 읽는다. 구역의 분위기를 바꾸려면 여기만 고치면 된다.
## (2026-12-13 사용자 선택: 구역마다 다른 색, 빛과 안개와 날씨, 수묵화 느낌. GDD 3.2 분위기, 10장)
## 0 설송암(늦가을 새벽), 1 풍령촌(늦가을 주홍), 2 월죽림(밤, 푸른 안개), 3 경호 수몰 사원(새벽, 청록 물빛),
## 4 적월성(해질녘 핏빛 노을), 5 천수문 옛터(설산, 흑백), 6 천문(구름 위, 금빛). 수련장은 PRACTICE(달밤)다.

## 날씨: 대숲 잎, 사원 먼지, 눈, 바람과 안개, 동굴 물방울과 포자, 불티와 재
enum Weather { NONE, LEAVES, DUST, SNOW, WIND, DRIPS, EMBERS }

## 수련장의 분위기 번호 (구역 번호와 겹치지 않게)
const PRACTICE: int = -1

static var _cache: Dictionary = {}

var zone: int = 0
## 하늘 셰이더의 그림 갈래: 0 능선만, 1 소나무와 대숲, 2 사원과 탑, 3 성채, 4 바위 기둥, 5 동굴, 6 갈라진 하늘
var sky_style: int = 0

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
		0: mood._autumn_dawn()
		1: mood._autumn_village()
		2: mood._bamboo_night()
		3: mood._lake_dawn()
		4: mood._blood_sunset()
		5: mood._snow_ruins()
		6: mood._golden_sky()
		_: mood._practice_night()
	return mood


## 설송암: 늦가을 새벽 산. 복숭앗빛 지평선 위로 해가 막 떠오르고 단풍잎이 흩날린다 (GDD 2.6).
func _autumn_dawn() -> void:
	sky_style = 0
	_sky(Color(0.16, 0.16, 0.27), Color(0.52, 0.42, 0.46), Color(0.98, 0.72, 0.50))
	_sun(Color(1.0, 0.84, 0.60), Vector2(470, 232), 18.0, 0.9, 80.0, 0.5, 0.0)
	_air(Color(0.98, 0.74, 0.62), 0.55, 0.15, 0.5, 0.55, 0.0, 0.5, Color(0.10, 0.06, 0.08), Color(1.0, 0.8, 0.5))
	_ink(Color(0.48, 0.42, 0.48), Color(0.32, 0.25, 0.28), Color(0.14, 0.10, 0.12), Color(0.86, 0.74, 0.66))
	_world(Color(0.98, 0.92, 0.88), Color(1.0, 0.80, 0.52), Color(1.0, 0.72, 0.40), 0.75)
	_screen(Color(0.03, 0.01, 0.04), Color(0.06, 0.03, 0.0), 1.05, 1.04, Color(0.06, 0.03, 0.04), 0.30, 0.6)
	_weather(Weather.LEAVES, 0.8, 0.35)
	_back_mist(0.5, 0.3)
	bloom = 0.45
	_front_fog(0.18, 0.6, mist)


## 풍령촌과 낙엽 고개: 늦가을 오후, 주홍 단풍 (GDD 3.2). 낮은 해가 빛줄기를 내고 새 떼가 난다.
func _autumn_village() -> void:
	sky_style = 1
	_sky(Color(0.20, 0.24, 0.40), Color(0.70, 0.50, 0.42), Color(1.0, 0.66, 0.36))
	_sun(Color(1.0, 0.74, 0.42), Vector2(180, 200), 24.0, 0.95, 100.0, 0.5, 0.0)
	_air(Color(1.0, 0.70, 0.50), 0.6, 0.0, 0.35, 0.6, 0.0, 0.7, Color(0.12, 0.06, 0.04), Color(1.0, 0.6, 0.3))
	_ink(Color(0.55, 0.40, 0.36), Color(0.38, 0.22, 0.18), Color(0.16, 0.08, 0.07), Color(0.92, 0.74, 0.58))
	_world(Color(1.0, 0.92, 0.84), Color(1.0, 0.70, 0.40), Color(1.0, 0.66, 0.34), 0.7)
	_screen(Color(0.04, 0.01, 0.02), Color(0.07, 0.03, 0.0), 1.08, 1.04, Color(0.08, 0.03, 0.02), 0.28, 0.6)
	_weather(Weather.LEAVES, 1.2, 0.45)
	_back_mist(0.5, 0.25)
	bloom = 0.5
	_front_fog(0.10, 0.6, mist)


## 월죽림: 밤, 푸른 안개 (GDD 3.2). 달빛 아래 대숲이 안개에 잠기고 인물 앞으로도 안개가 지나간다.
func _bamboo_night() -> void:
	sky_style = 1
	_sky(Color(0.02, 0.04, 0.09), Color(0.06, 0.12, 0.20), Color(0.16, 0.26, 0.34))
	_sun(Color(0.86, 0.92, 1.0), Vector2(460, 92), 26.0, 1.0, 70.0, 0.35, 1.0)
	_air(Color(0.30, 0.40, 0.52), 0.5, 0.7, 0.7, 0.0, 0.0, 0.0, Color(0.0, 0.0, 0.0), Color(0.5, 0.8, 1.0))
	_ink(Color(0.14, 0.22, 0.30), Color(0.08, 0.14, 0.20), Color(0.03, 0.06, 0.09), Color(0.30, 0.44, 0.56))
	_world(Color(0.66, 0.76, 0.92), Color(0.62, 0.80, 1.0), Color(0.70, 0.85, 1.0), 1.0)
	_screen(Color(0.0, 0.02, 0.06), Color(0.0, 0.02, 0.04), 0.92, 1.06, Color(0.0, 0.02, 0.05), 0.38, 0.45)
	_weather(Weather.LEAVES, 0.6, 0.4)
	_back_mist(0.4, 0.45)
	bloom = 0.6
	_front_fog(0.34, 0.5, Color(0.36, 0.52, 0.66))


## 경호 수몰 사원: 새벽, 청록 물빛 (GDD 3.2). 물에 잠긴 지붕 너머로 옅은 해가 오르고 물방울이 떨어진다.
func _lake_dawn() -> void:
	sky_style = 2
	_sky(Color(0.06, 0.16, 0.22), Color(0.26, 0.50, 0.54), Color(0.74, 0.88, 0.80))
	_sun(Color(0.92, 1.0, 0.92), Vector2(520, 226), 18.0, 0.7, 90.0, 0.4, 0.0)
	_air(Color(0.70, 0.90, 0.88), 0.45, 0.1, 0.6, 0.7, 0.0, 0.3, Color(0.05, 0.10, 0.10), Color(0.40, 0.95, 0.90))
	_ink(Color(0.30, 0.48, 0.50), Color(0.16, 0.30, 0.32), Color(0.05, 0.12, 0.14), Color(0.64, 0.84, 0.80))
	_world(Color(0.84, 0.96, 0.96), Color(0.70, 1.0, 0.92), Color(0.55, 0.95, 0.90), 0.9)
	_screen(Color(0.0, 0.03, 0.04), Color(0.0, 0.03, 0.02), 1.0, 1.04, Color(0.0, 0.05, 0.06), 0.32, 0.5)
	_weather(Weather.DRIPS, 0.8, 0.05)
	_back_mist(0.45, 0.35)
	bloom = 0.6
	_front_fog(0.20, 0.65, Color(0.40, 0.64, 0.64))


## 적월성: 해질녘, 핏빛 노을 (GDD 3.2). 지지 않는 붉은 해가 성벽 너머에 걸려 있고 불티가 난다.
func _blood_sunset() -> void:
	sky_style = 3
	_sky(Color(0.12, 0.04, 0.10), Color(0.50, 0.10, 0.12), Color(1.0, 0.42, 0.18))
	_sun(Color(1.0, 0.36, 0.18), Vector2(150, 240), 34.0, 1.0, 110.0, 0.6, 0.0)
	_air(Color(0.80, 0.24, 0.20), 0.75, 0.0, 0.35, 0.5, 0.0, 0.6, Color(0.06, 0.01, 0.02), Color(1.0, 0.35, 0.2))
	_ink(Color(0.36, 0.10, 0.12), Color(0.20, 0.05, 0.07), Color(0.07, 0.02, 0.03), Color(0.72, 0.30, 0.24))
	_world(Color(1.0, 0.80, 0.76), Color(1.0, 0.48, 0.30), Color(1.0, 0.50, 0.26), 0.95)
	_screen(Color(0.05, 0.0, 0.02), Color(0.07, 0.02, 0.0), 1.04, 1.07, Color(0.10, 0.01, 0.02), 0.36, 0.55)
	_weather(Weather.EMBERS, 0.7, 0.25)
	_back_mist(0.5, 0.25)
	bloom = 0.45
	_front_fog(0.08, 0.6, mist)


## 천수문 옛터: 설산, 흑백 (GDD 3.2). 빛깔이 빠진 수묵화. 눈바람이 옆으로 몰아친다.
func _snow_ruins() -> void:
	sky_style = 4
	_sky(Color(0.42, 0.44, 0.47), Color(0.62, 0.63, 0.65), Color(0.84, 0.84, 0.85))
	_sun(Color(0.98, 0.98, 1.0), Vector2(430, 80), 22.0, 0.3, 80.0, 0.22, 0.0)
	_air(Color(0.60, 0.61, 0.63), 0.85, 0.0, 0.4, 0.0, 1.0, 0.0, Color(0.2, 0.2, 0.22), Color(0.9, 0.9, 0.95))
	_ink(Color(0.36, 0.37, 0.40), Color(0.22, 0.23, 0.25), Color(0.08, 0.08, 0.09), Color(0.78, 0.79, 0.81))
	_world(Color(0.95, 0.96, 0.98), Color(0.94, 0.95, 0.98), Color(1.0, 0.70, 0.45), 0.5)
	_screen(Color(0.0, 0.01, 0.02), Color(0.0, 0.0, 0.01), 0.35, 1.1, Color(0.88, 0.88, 0.90), 0.22, 0.75)
	_weather(Weather.SNOW, 1.2, 0.6)
	_back_mist(0.4, 0.3)
	bloom = 0.06
	ink_bleed = 2.4
	_front_fog(0.16, 0.0, mist)


## 천문: 구름 위, 금빛 (GDD 3.2). 계절이 사라진 하늘. 낡은 하늘에 금이 가 있고 금빛 먼지가 떠다닌다.
func _golden_sky() -> void:
	sky_style = 6
	_sky(Color(0.30, 0.34, 0.56), Color(0.82, 0.70, 0.52), Color(1.0, 0.90, 0.62))
	_sun(Color(1.0, 0.92, 0.62), Vector2(460, 110), 34.0, 1.0, 120.0, 0.55, 0.0)
	_air(Color(1.0, 0.92, 0.72), 0.9, 0.0, 0.55, 0.8, 0.0, 0.0, Color(0.0, 0.0, 0.0), Color(1.0, 0.85, 0.40))
	_ink(Color(0.70, 0.60, 0.48), Color(0.52, 0.42, 0.32), Color(0.26, 0.20, 0.16), Color(0.98, 0.92, 0.78))
	_world(Color(1.0, 0.96, 0.86), Color(1.0, 0.88, 0.52), Color(1.0, 0.85, 0.45), 0.6)
	_screen(Color(0.04, 0.03, 0.06), Color(0.08, 0.06, 0.0), 1.0, 1.03, Color(0.96, 0.90, 0.74), 0.22, 0.6)
	_weather(Weather.DUST, 0.8, 0.4)
	_back_mist(0.35, 0.5)
	bloom = 0.25
	ink_bleed = 1.2
	_front_fog(0.20, 0.55, Color(1.0, 0.94, 0.80))


## 수련장의 달밤. 하늘은 따로 그리므로 세상의 빛과 화면 값만 쓴다.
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
