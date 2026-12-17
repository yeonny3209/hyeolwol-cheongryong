class_name SaveData
extends RefCounted
## 슬롯 하나에 저장되는 내용. 파일을 읽고 쓰는 일은 SaveManager가 하고, 여기는 값의 모양과 검사만 맡는다. (GDD 1장, 11.2)
## 화면이나 파일에 기대지 않아 규칙을 그대로 시험할 수 있다.

## 형식이 바뀌면 올린다. 옛 파일을 읽을 때 이 번호를 보고 고친다.
## 2: 스토리 기획서로 세계를 다시 짰다 (GDD v2.0). 방과 보스가 달라 1의 세이브는 이어 할 수 없다.
const VERSION: int = 2
const PROGRESS: ProgressData = preload("res://data/progress.tres")
const TUNING: Tuning = preload("res://data/tuning.tres")
const CONCEPTS: Array[StringName] = [GameState.CONCEPT_HYEOLWOL, GameState.CONCEPT_CHEONGRYONG]

## 컨셉은 프롤로그의 바람집에서 한 번 정하고 이후 어떤 경로로도 바꾸지 않는다. (GDD 1장)
## 고르기 전에는 잠기지 않았고 기본 검(CONCEPT_PLAIN)이다.
var concept_locked: bool = false
var concept: StringName = GameState.CONCEPT_PLAIN
## 해금한 스킬과 이동 능력, 가 본 방, 쉼터, 체력 증가 아이템, 처치한 보스의 이름
var unlocks: Array[String] = []
var visited_rooms: Array[String] = []
var shelters: Array[String] = []
var health_items: Array[String] = []
var bosses_defeated: Array[String] = []
## 죽거나 불러오면 되살아나는 쉼터. 비어 있으면 시작 지점이다.
var last_shelter: String = ""
var play_time: float = 0.0
## 이미 본 이야기 장면(프롤로그, 구역 만남, 엔딩)과 엔딩을 본 슬롯인지. 옛 파일에는 없으므로 비어 있는 채로 읽는다.
var story_seen: Array[String] = []
var cleared: bool = false
## 엽전, 영석, 영석을 산 횟수, 가진 부적, 끼운 부적, 스킬 단계, 부탁 진행, 연 보물 (GDD 3.7~3.10). 옛 파일에는 없다.
var coins: int = 0
var stones: int = 0
var stones_bought: int = 0
var health_pills_bought: int = 0:
	set(value):
		health_pills_bought = clampi(value, 0, PROGRESS.HEALTH_PILL_LIMIT)
var charms: Array[String] = []
var equipped: Array[String] = []
var skill_levels: Dictionary = {}
var quests: Dictionary = {}
var chests: Array[String] = []
## 무너뜨린 금 간 벽 ("방 이름/노드 이름"). 옛 파일에는 없다.
var broken_walls: Array[String] = []


## 새 슬롯. 컨셉을 주면 정하면서 잠그고, 주지 않으면 프롤로그에서 고를 때까지 기본 검이다.
static func fresh(chosen: StringName = GameState.CONCEPT_PLAIN) -> SaveData:
	var data := SaveData.new()
	data.choose(chosen)
	return data


## 비급을 고른다. 한 번 잠긴 컨셉은 바뀌지 않는다. 고르면 true.
func choose(chosen: StringName) -> bool:
	if concept_locked or not chosen in CONCEPTS:
		return false
	concept = chosen
	concept_locked = true
	return true


func to_dict() -> Dictionary:
	return {
		"version": VERSION, "concept_locked": concept_locked, "concept": String(concept),
		"unlocks": unlocks, "visited_rooms": visited_rooms, "shelters": shelters,
		"health_items": health_items, "bosses_defeated": bosses_defeated,
		"health_pills_bought": health_pills_bought,
		"last_shelter": last_shelter, "play_time": play_time,
		"story_seen": story_seen, "cleared": cleared,
		"coins": coins, "stones": stones, "stones_bought": stones_bought, "charms": charms, "equipped": equipped,
		"skill_levels": skill_levels, "quests": quests, "chests": chests, "broken_walls": broken_walls,
	}


## 이야기와 맵을 다시 짜기 전(옛 판)의 세이브인가. 망가진 것이 아니므로 치우지 않고 빈 슬롯으로 보인다.
static func is_old_version(raw: Variant) -> bool:
	return raw is Dictionary and int((raw as Dictionary).get("version", 0)) != VERSION


## 읽은 내용을 검사해 SaveData로 만든다. 망가졌거나 규칙에 어긋나면 null이다.
static func from_dict(raw: Variant) -> SaveData:
	if not raw is Dictionary:
		return null
	var source: Dictionary = raw
	if int(source.get("version", 0)) != VERSION:
		return null
	var data := SaveData.new()
	data.concept_locked = source.get("concept_locked", false) == true
	data.concept = StringName(str(source.get("concept", "")))
	# 컨셉이 잠긴 슬롯인데 컨셉이 올바르지 않으면 고를 수도 없으니 망가진 파일로 본다
	if data.concept_locked and not data.concept in CONCEPTS:
		return null
	if not data.concept_locked:
		data.concept = GameState.CONCEPT_PLAIN
	data.unlocks = _names(source.get("unlocks"))
	data.visited_rooms = _names(source.get("visited_rooms"))
	data.shelters = _names(source.get("shelters"))
	data.health_items = _names(source.get("health_items"))
	data.bosses_defeated = _names(source.get("bosses_defeated"))
	data.last_shelter = str(source.get("last_shelter", ""))
	data.play_time = maxf(float(source.get("play_time", 0.0)), 0.0)
	data.story_seen = _names(source.get("story_seen"))
	data.cleared = source.get("cleared", false) == true
	data.coins = maxi(int(source.get("coins", 0)), 0)
	data.stones = maxi(int(source.get("stones", 0)), 0)
	data.stones_bought = maxi(int(source.get("stones_bought", 0)), 0)
	# 기존 슬롯은 0개로 시작한다. JSON의 실수형 정수는 허용하되 잘못된 값은 버린다.
	var pills: Variant = source.get("health_pills_bought", 0)
	if pills is int or pills is float:
		var count := float(pills)
		if is_finite(count) and floorf(count) == count:
			data.health_pills_bought = int(clampf(count, 0.0, float(PROGRESS.HEALTH_PILL_LIMIT)))
	data.charms = _names(source.get("charms"))
	data.equipped = _names(source.get("equipped"))
	data.skill_levels = _table(source.get("skill_levels"))
	data.quests = _table(source.get("quests"))
	data.chests = _names(source.get("chests"))
	data.broken_walls = _names(source.get("broken_walls"))
	return data


static func _table(raw: Variant) -> Dictionary:
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


## 같은 이름은 한 번만 남기고 문자열이 아닌 것은 버린다.
static func _names(raw: Variant) -> Array[String]:
	var names: Array[String] = []
	if raw is Array:
		for item: Variant in raw:
			if item is String and not item in names:
				names.append(item)
	return names


# --- 기록하기 ---

func unlock(id: String) -> void:
	_add(unlocks, id)


func visit(room: String) -> void:
	_add(visited_rooms, room)


## 쉼터에서 쉬면 그곳이 되살아나는 자리가 된다.
func rest_at(shelter: String) -> void:
	_add(shelters, shelter)
	last_shelter = shelter


func take_health_item(id: String) -> void:
	_add(health_items, id)


func defeat_boss(id: String) -> void:
	_add(bosses_defeated, id)


func has_unlocked(id: String) -> bool:
	return id in unlocks


func see(scene_id: String) -> void:
	_add(story_seen, scene_id)


func has_seen(scene_id: String) -> bool:
	return scene_id in story_seen


## 탐험으로 얻는 체력에만 cap을 적용한다. 단심환은 별도 한도까지 누적된다.
func max_health(base: int, cap: int) -> int:
	var exploration := mini(base + health_items.size() * TUNING.PLAYER_HEALTH_FRAGMENT, cap)
	return exploration + health_pills_bought * PROGRESS.HEALTH_PILL_BONUS


func _add(list: Array[String], id: String) -> void:
	if not id in list:
		list.append(id)


## 슬롯 목록에 보여 줄 한 줄 요약용 시간 표기 (예: 1:05:09)
static func clock_text(seconds: float) -> String:
	var whole: int = int(seconds)
	return "%d:%02d:%02d" % [whole / 3600, (whole / 60) % 60, whole % 60]
