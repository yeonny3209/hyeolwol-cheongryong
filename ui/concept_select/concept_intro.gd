class_name ConceptIntro
extends RefCounted
## 선택 화면에 쓰는 컨셉 소개 글. 규칙은 GDD 1, 2, 7, 8장을 그대로 풀어 쓴 것이고, 숫자는 tuning.tres에서 읽는다.
## 글은 줄을 나눈 채로 둔다. 화면 폭에 맞춰 자동으로 끊으면 한글 낱말이 가운데에서 갈라진다.

const TUNING: Tuning = preload("res://data/tuning.tres")

var concept: StringName
var name: String
## 이름의 한자
var hanja: String
## 사부가 말한 길 (GDD 2장)
var path: String
var style: String
var summary: PackedStringArray
## 자원: 이름, 최대 개수, 표시 모양, 설명
var resource_name: String
var resource_max: int
var resource_text: PackedStringArray
var skills: Array[Skill] = []


## 스킬 한 줄
class Skill:
	var action: StringName
	var name: String
	var text: String
	## 초. 0이면 쿨타임이 없는 스킬이다.
	var cooldown: float

	func _init(new_action: StringName, new_name: String, new_text: String, new_cooldown: float) -> void:
		action = new_action
		name = new_name
		text = new_text
		cooldown = new_cooldown


static func of(concept_id: StringName) -> ConceptIntro:
	return _cheongryong() if concept_id == GameState.CONCEPT_CHEONGRYONG else _hyeolwol()


static func _hyeolwol() -> ConceptIntro:
	var intro := ConceptIntro.new()
	intro.concept = GameState.CONCEPT_HYEOLWOL
	intro.name = "혈월"
	intro.hanja = "血月"
	intro.path = "벤 것은 돌아오지 않는다"
	intro.style = "히트 앤 런"
	intro.summary = ["빠르게 움직여 적의 공격을 피하고,", "빈틈으로 파고들어 벤다."]
	intro.resource_name = "표식"
	intro.resource_max = TUNING.HW_MARK_MAX
	intro.resource_text = ["공격이 닿을 때마다 적에게 붉은 표식이 붙는다.", "표식을 터뜨리면 피해가 커지고 붉은 이동을 바로 다시 쓴다."]
	intro.skills = [
		Skill.new(&"skill_q", "붉은 이동", "커서에 가장 가까운 적에게 순간이동하며 벤다", TUNING.HW_Q_COOLDOWN),
		Skill.new(&"skill_f", "붉은 잔영", "날아드는 공격을 흘리고 적의 등 뒤로 돌아간다", TUNING.HW_F_COOLDOWN),
		Skill.new(&"skill_g", "붉은 낙인", "표식을 한꺼번에 새기고 잠시 뒤 모두 터뜨린다", TUNING.HW_G_COOLDOWN),
		Skill.new(&"skill_shift", "달의 이동", "벽을 지나 순간이동하며 표식을 남긴다", TUNING.HW_SHIFT_COOLDOWN),
		Skill.new(&"skill_r", "붉은 달의 폭발", "주변의 표식을 전부 터뜨리고 붉은 달로 각성한다", TUNING.HW_R_COOLDOWN),
	]
	return intro


static func _cheongryong() -> ConceptIntro:
	var intro := ConceptIntro.new()
	intro.concept = GameState.CONCEPT_CHEONGRYONG
	intro.name = "청룡"
	intro.hanja = "靑龍"
	intro.path = "흐름은 이어야 가라앉는다"
	intro.style = "스킬 콤보"
	intro.summary = ["물과 용의 기운을 다루며,", "여러 스킬을 끊기지 않는 콤보로 이어 간다."]
	intro.resource_name = "청기"
	intro.resource_max = TUNING.CR_CHEONGGI_MAX
	intro.resource_text = ["스킬을 쓸 때마다 몸에 푸른 기운이 쌓인다.", "가득 찬 채로 스킬을 쓰면 궁극기를 뺀 쿨타임이 모두 돌아온다."]
	intro.skills = [
		Skill.new(&"skill_q", "청기 에너지", "앞이나 위로 물줄기를 쏜다. 청기가 많을수록 강하다", TUNING.CR_Q_COOLDOWN),
		Skill.new(&"skill_f", "물결 베기", "짧게 베어 물결을 날린다", TUNING.CR_F_COOLDOWN),
		Skill.new(&"skill_g", "용의 포효", "주변의 적을 묶고 남겨 둔 기운을 터뜨린다", TUNING.CR_G_COOLDOWN),
		Skill.new(&"skill_shift", "용의 폭포", "커서가 가리키는 곳에 물을 쏟아붓는다", TUNING.CR_SHIFT_COOLDOWN),
		Skill.new(&"skill_r", "푸른 용의 각성", "모든 쿨타임을 되돌리고 한동안 더 짧게 한다", TUNING.CR_R_COOLDOWN),
		Skill.new(&"transform", "용 변신", "용의 기운을 모아 푸른 용의 힘을 몸에 두른다", 0.0),
	]
	return intro
