class_name MusicScore
extends RefCounted
## 곡 악보 (GDD 10장: 구역마다 1곡, 보스 1곡, 동양 악기 중심). Music이 이 악보를 읽어 MusicSynth의 악기를 울린다.
## 가락은 정해 둔 음계 안에서 조금씩 걸어 다니며 그때그때 지어지므로, 한 구역에 오래 있어도 되풀이가 적다.
## 음계는 효과음과 같은 D 바탕이다. 밝은 곳은 평조 느낌의 5음(레 미 솔 라 시), 어두운 곳은 계면조 느낌의 5음(레 파 솔 라 도).
## 음 높이는 "도수"로 쓴다: 0이 D4, 1이 음계의 다음 음, 5가 한 옥타브 위, -5가 한 옥타브 아래다.
## 모든 수치는 임시값이다. 음악을 사거나 만들면 이 파일과 MusicSynth를 함께 바꾼다.
##
## 부분(part)의 종류
## - pluck: 8분음 칸마다 chance 확률로 가야금을 뜯는다. on_bars 마디 뜯고 off_bars 마디 쉰다. echo면 물길 메아리를 단다.
##   bend는 줄을 밀어 올리는 농현으로 뜯을 확률이다.
## - melody: notes 개의 음으로 된 가락을 짓고 rest_bars 마디 쉰다. lengths는 음 길이(8분음 칸) 후보다.
##   앞 가락의 모양을 가끔 높이만 옮겨 다시 부른다(메기고 받기).
## - drone: every_beats 박마다 degrees의 음을 차례로 길게 켠다.
## - pulse: 마디 안의 칸(hits: [8분음 칸, 더할 dB])에서 친다. degree가 있으면 그 높이로 뜯는다.
## - bell: every_bars 마디마다 첫 박에 징을 친다.
## - jangdan: 장구 장단. strokes의 [8분음 칸, 소리, 더할 dB]를 마디마다 친다. drop은 첫 박이 아닌 소리를 쉬어 갈 확률이다.
## eighths는 한 마디의 8분음 칸 수(기본 8), beat는 한 박의 칸 수(기본 2)다. 굿거리와 세마치처럼 한 박이 셋으로 나뉘면 3이다.
## layer는 곡 내내 깔리는 소리(제목의 바람, 보스 북 고리)다. 구역의 바람과 물소리는 환경음(Ambience)이 깐다.
## layer_fade는 처음 들이는 시간이다(없으면 곡을 바꾸는 시간).

const BRIGHT: Array[int] = [0, 2, 5, 7, 9]
const DARK: Array[int] = [0, 3, 5, 7, 10]
const DEGREES_PER_OCTAVE: int = 5
const EIGHTHS_PER_BAR: int = 8

## 높이를 바꿔 쓰는 악기와 그 소리를 녹음한 높이 (D4에서 반음 단위). 여기 없는 악기는 두드리는 악기다.
const PITCHED: Dictionary = {&"gayageum": 0, &"gayageum_bend": 0, &"haegeum": 0, &"daegeum": 12, &"geomungo": -12}
## 밀어 올리는 농현 소리는 악기 이름에 이것을 붙인 이름이다
const BEND_SUFFIX: String = "_bend"

## 장구 장단: [8분음 칸, 소리, 더할 dB]. 덩은 양손, 쿵은 왼손 궁편(낮게), 덕은 오른손 채편(높게),
## 기덕은 꾸밈음 붙은 덕, 더러러는 채를 굴린다.
## 굿거리: 한 박을 셋으로 나눈 네 박(12칸). 덩 - 기덕 | 쿵 - 더러러 | 쿵 - 기덕 | 쿵 - 더러러
const GUTGEORI: Array = [
	[0, &"jg_deong", 0.0], [2, &"jg_gideok", -4.0], [3, &"jg_kung", -2.0], [5, &"jg_roll", -7.0],
	[6, &"jg_kung", -2.0], [8, &"jg_gideok", -4.0], [9, &"jg_kung", -2.0], [11, &"jg_roll", -7.0]]
## 세마치: 한 박을 셋으로 나눈 세 박(9칸). 덩 - 덩 | 덕 쿵 덕 | 쿵 덕 -
const SEMACHI: Array = [
	[0, &"jg_deong", 0.0], [2, &"jg_deong", -3.0], [3, &"jg_deok", -4.0], [4, &"jg_kung", -2.0],
	[5, &"jg_deok", -5.0], [6, &"jg_kung", -2.0], [7, &"jg_deok", -4.0]]
## 대금은 음 길이에 맞춰 길이가 다른 세 소리 가운데 고른다 (짧은 것부터)
const DAEGEUM_TAKES: Array[StringName] = [&"daegeum_s", &"daegeum_m", &"daegeum_l"]

const TITLE: StringName = &"title"
const BOSS: StringName = &"boss"
const ZONE_FORMAT: String = "zone_%d"
const FIRST_ZONE: int = 1
const LAST_ZONE: int = 6

const TRACKS: Dictionary = {
	# 제목과 프롤로그: 가야금 홀로 고요하게, 이따금 대금
	&"title": {
		"bpm": 62.0, "scale": BRIGHT, "layer": &"wind_bed", "layer_db": -26.0,
		"parts": [
			{"kind": "pluck", "inst": &"gayageum", "db": -9.0, "every": 1, "chance": 0.5, "low": 0, "high": 8, "on_bars": 4, "off_bars": 2, "bend": 0.2},
			{"kind": "pulse", "inst": &"gayageum", "db": -11.0, "degree": -5, "hits": [[0, 0.0]], "chance": 0.9},
			{"kind": "melody", "inst": &"daegeum", "db": -12.0, "low": 3, "high": 8, "notes": [3, 5], "rest_bars": [3, 5], "lengths": [2, 4, 4, 6, 8]},
		],
	},
	# 1구역 변방 마을과 대나무 숲: 밝고 느긋하게, 굿거리 장단으로 흥겹게 걷는다. 가야금과 대금이 주고받는다.
	&"zone_1": {
		"bpm": 96.0, "eighths": 12, "beat": 3, "scale": BRIGHT,
		"parts": [
			{"kind": "pluck", "inst": &"gayageum", "db": -11.0, "every": 1, "chance": 0.45, "low": 0, "high": 8, "on_bars": 4, "off_bars": 1, "bend": 0.15},
			{"kind": "pulse", "inst": &"gayageum", "db": -11.0, "degree": -5, "hits": [[0, 0.0], [6, -4.0]], "chance": 0.85},
			{"kind": "melody", "inst": &"daegeum", "db": -11.0, "low": 3, "high": 9, "notes": [3, 6], "rest_bars": [1, 3], "lengths": [3, 3, 6, 6, 9]},
			{"kind": "jangdan", "db": -16.0, "strokes": GUTGEORI, "drop": 0.12},
		],
	},
	# 2구역 폐허 사원: 느리고 엄숙하게. 징과 목탁, 낮게 깔리는 해금.
	&"zone_2": {
		"bpm": 56.0, "scale": DARK,
		"parts": [
			{"kind": "bell", "inst": &"jing", "db": -12.0, "every_bars": 8, "chance": 1.0},
			{"kind": "pulse", "inst": &"moktak", "db": -19.0, "hits": [[0, 0.0], [2, -3.0], [4, 0.0], [6, -3.0]], "chance": 0.55},
			{"kind": "drone", "inst": &"haegeum", "db": -17.0, "degrees": [-5, -2], "every_beats": 8},
			{"kind": "pluck", "inst": &"gayageum", "db": -12.0, "every": 2, "chance": 0.35, "low": -2, "high": 5, "on_bars": 2, "off_bars": 2},
			{"kind": "melody", "inst": &"daegeum", "db": -13.0, "low": 2, "high": 7, "notes": [2, 4], "rest_bars": [4, 6], "lengths": [4, 6, 8]},
		],
	},
	# 3구역 산중 요새: 세마치 장단 위로 북과 거문고가 행군하듯 딛고, 해금이 찬바람처럼 운다.
	&"zone_3": {
		"bpm": 108.0, "eighths": 9, "beat": 3, "scale": DARK,
		"parts": [
			{"kind": "pulse", "inst": &"buk", "db": -10.0, "hits": [[0, 0.0], [6, -4.0]], "chance": 1.0},
			{"kind": "pulse", "inst": &"geomungo", "db": -12.0, "degree": -5, "hits": [[0, 0.0], [3, -5.0]], "chance": 0.8},
			{"kind": "jangdan", "db": -15.0, "strokes": SEMACHI, "drop": 0.1},
			{"kind": "melody", "inst": &"haegeum", "db": -11.0, "low": 0, "high": 6, "notes": [3, 5], "rest_bars": [1, 3], "lengths": [3, 3, 6, 6, 9]},
			{"kind": "pluck", "inst": &"gayageum", "db": -12.0, "every": 3, "chance": 0.5, "low": -5, "high": 2, "on_bars": 4, "off_bars": 2},
			{"kind": "bell", "inst": &"jing", "db": -15.0, "every_bars": 16, "chance": 1.0},
		],
	},
	# 4구역 안개 협곡: 바람이 세고 대금이 높이 난다. 가야금은 높은 데서 반짝인다.
	&"zone_4": {
		"bpm": 66.0, "scale": BRIGHT,
		"parts": [
			{"kind": "melody", "inst": &"daegeum", "db": -10.0, "low": 4, "high": 10, "notes": [3, 6], "rest_bars": [1, 2], "lengths": [2, 4, 4, 6, 8]},
			{"kind": "pluck", "inst": &"gayageum", "db": -13.0, "every": 1, "chance": 0.35, "low": 5, "high": 11, "on_bars": 2, "off_bars": 2, "bend": 0.2},
			{"kind": "pulse", "inst": &"gayageum", "db": -13.0, "degree": -5, "hits": [[0, 0.0]], "chance": 0.7},
		],
	},
	# 5구역 지하 수맥: 물소리 속에서 가야금이 메아리친다.
	&"zone_5": {
		"bpm": 60.0, "scale": DARK,
		"parts": [
			{"kind": "pluck", "inst": &"gayageum", "db": -10.0, "every": 2, "chance": 0.5, "low": 0, "high": 7, "on_bars": 4, "off_bars": 2, "echo": true},
			{"kind": "drone", "inst": &"haegeum", "db": -19.0, "degrees": [-5], "every_beats": 8},
			{"kind": "melody", "inst": &"daegeum", "db": -14.0, "low": 2, "high": 6, "notes": [2, 4], "rest_bars": [3, 5], "lengths": [4, 6, 8]},
		],
	},
	# 6구역 균열: 심장 같은 북, 어둠 속에서 내리치는 거문고, 반음 부딪치는 해금. 낮은 울림은 환경음이 깐다.
	&"zone_6": {
		"bpm": 52.0, "scale": DARK,
		"parts": [
			{"kind": "pulse", "inst": &"buk_soft", "db": -11.0, "hits": [[0, 0.0], [1, -5.0]], "chance": 1.0},
			{"kind": "pulse", "inst": &"geomungo", "db": -13.0, "degree": -5, "hits": [[4, 0.0]], "chance": 0.5},
			{"kind": "drone", "inst": &"haegeum", "db": -15.0, "degrees": [-5, -4], "every_beats": 4},
			{"kind": "melody", "inst": &"daegeum", "db": -14.0, "low": 5, "high": 10, "notes": [2, 4], "rest_bars": [3, 5], "lengths": [4, 6, 8]},
			{"kind": "bell", "inst": &"jing", "db": -14.0, "every_bars": 8, "chance": 0.7},
		],
	},
	# 보스: 미리 만든 북과 낮은 가야금 고리 위로 해금이 몰아친다.
	&"boss": {
		"bpm": MusicSynth.BOSS_BPM, "scale": DARK, "layer": &"boss_loop", "layer_db": -5.0, "layer_fade": 0.4,
		"parts": [
			{"kind": "melody", "inst": &"haegeum", "db": -8.0, "low": 3, "high": 9, "notes": [3, 6], "rest_bars": [1, 2], "lengths": [2, 2, 4, 4, 6]},
			{"kind": "melody", "inst": &"daegeum", "db": -11.0, "low": 5, "high": 10, "notes": [2, 3], "rest_bars": [3, 5], "lengths": [4, 6, 8]},
			{"kind": "pluck", "inst": &"gayageum", "db": -13.0, "every": 1, "chance": 0.35, "low": 3, "high": 9, "on_bars": 2, "off_bars": 2},
		],
	},
}


## 새 구역(0~6)이 쓰는 곡 (GDD 10장). 곡 이름은 처음 지은 구역 순서(zone_1~6)를 따르므로 어울리는 곡을 골라 잇는다.
## 0 설송암은 고요한 제목 곡, 1 풍령촌은 밝은 굿거리, 2 월죽림은 바람과 높은 대금, 3 수몰 사원은 물소리 속 가야금,
## 4 적월성은 행군하는 북, 5 천수문 옛터는 느리고 엄숙한 징, 6 천문은 심장 같은 북
const ZONE_TRACKS: Dictionary = {0: &"title", 1: &"zone_1", 2: &"zone_4", 3: &"zone_5", 4: &"zone_3", 5: &"zone_2", 6: &"zone_6"}


static func zone_track(zone: int) -> StringName:
	return ZONE_TRACKS.get(zone, TITLE)


## 도수를 D4에서의 반음 수로
static func semitones(scale: Array[int], degree: int) -> int:
	var octave: int = floori(float(degree) / DEGREES_PER_OCTAVE)
	return scale[posmod(degree, DEGREES_PER_OCTAVE)] + 12 * octave


## 으뜸음(0, 5, …)과 딸림음(3, 8, …)이면 가락이 쉬어 가기 좋은 음이다
static func is_rest_note(degree: int) -> bool:
	var place: int = posmod(degree, DEGREES_PER_OCTAVE)
	return place == 0 or place == 3
