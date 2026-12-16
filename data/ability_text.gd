class_name AbilityText
extends RefCounted
## 해금 알림에 쓰는 능력과 스킬의 이름과 설명. 단풍의 걸음은 두 컨셉이 같은 열쇠를 쓰지만 이름이 다르고,
## 하늬의 바람 능력(바람 읽기, 안개 길, 바람 방울, 바람 계단)은 이름도 같다. (GDD 3.2)
## 입력 액션이 비어 있으면 늘 켜져 있는 능력이라 키를 보여 주지 않는다.
## 이름은 가안이며 시나리오 작성자가 바꿀 수 있다. [이름(혈월), 이름(청룡), 설명, 입력 액션]

const ENTRIES: Dictionary = {
	&"double_jump": ["달그림자 도약", "구름 딛기", "공중에서 한 번 더 뛰어오른다.", &"jump"],
	&"wall_climb": ["붉은 벽걸음", "용비늘 벽타기", "벽에 붙어 천천히 미끄러지고, 벽을 차고 뛰어오른다.", &"jump"],
	&"air_dash": ["핏빛 비상", "물보라 질주", "공중에서도 대시할 수 있다.", &"dash"],
	&"wind_read": ["바람 읽기", "바람 읽기", "숨은 바람 발판이 보이고 밟힌다. 금 간 벽 곁에서는 하늬가 바람으로 알려 준다.", &""],
	&"fog_path": ["안개 길", "안개 길", "길을 막던 짙은 안개 벽이 걷힌다.", &""],
	&"swim": ["바람 방울", "바람 방울", "하늬의 바람 방울을 머금고 깊은 물속을 헤엄친다. 점프로 물을 차고 나아간다.", &"jump"],
	&"wind_steps": ["바람 계단", "바람 계단", "바람 기둥 안에서 위아래로 높이 오르내린다.", &"interact"],
	&"skill_shift": ["달의 이동", "용의 폭포", "", &"skill_shift"],
	&"skill_f": ["붉은 잔영", "물결 베기", "", &"skill_f"],
	&"skill_g": ["붉은 낙인", "용의 포효", "", &"skill_g"],
	&"skill_r": ["붉은 달의 폭발", "푸른 용의 각성", "", &"skill_r"],
	&"transform": ["", "용 변신", "용의 기운 4개를 모아 용이 된다.", &"transform"],
}
## 스킬 설명은 컨셉마다 다르다 (GDD 7.3, 8.3을 줄여 쓴 것)
const SKILL_HINTS: Dictionary = {
	&"skill_shift": ["커서 쪽으로 순간이동하며 표식을 남긴다. 얇은 벽을 지나간다.", "커서 자리에 물을 쏟아붓는다."],
	&"skill_f": ["맞기 직전에 쓰면 공격을 흘리고 적 뒤로 돌아간다.", "물결을 날려 청기를 모은다."],
	&"skill_g": ["적 하나에 표식 3개를 새기고 2초 뒤 터뜨린다.", "주변 적을 묶고 디버프 청기를 터뜨린다."],
	&"skill_r": ["둘레의 표식을 모두 터뜨리고 붉은 달로 각성한다.", "모든 쿨타임을 되돌리고 푸른 용으로 각성한다."],
}


static func _index() -> int:
	return 1 if GameState.concept == GameState.CONCEPT_CHEONGRYONG else 0


## 이 컨셉에서 보여 줄 능력인가 (혈월에는 용 변신이 없다)
static func shown(id: StringName) -> bool:
	return ENTRIES.has(id) and String(ENTRIES[id][_index()]) != ""


static func name_of(id: StringName) -> String:
	return String(ENTRIES[id][_index()]) if ENTRIES.has(id) else String(id)


static func hint_of(id: StringName) -> String:
	if SKILL_HINTS.has(id):
		return String(SKILL_HINTS[id][_index()])
	return String(ENTRIES[id][2]) if ENTRIES.has(id) else ""


## 이 능력을 쓰는 키 이름 (재설정한 키를 따른다)
static func key_of(id: StringName) -> String:
	if not ENTRIES.has(id) or ENTRIES[id][3] == &"":
		return ""
	return InputLabel.of(ENTRIES[id][3])
