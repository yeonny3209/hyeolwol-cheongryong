class_name Loadout
extends RefCounted
## 끼운 부적, 스킬 강화, 엽전과 영석. 값은 세이브에 있고 여기서는 읽고 바꾸는 규칙만 맡는다. (GDD 3.7, 3.8)
## 세이브 없이 연 시험 장면에서는 아무 효과도 없다.

const DATA: ProgressData = preload("res://data/progress.tres")
const CHARM_IDS: Array[StringName] = [&"blade", &"moon", &"wind", &"shield", &"reed", &"swallow", &"purse", &"herb", &"mirror", &"heart", &"tiger", &"pearl"]
## 강화할 수 있는 스킬. 이름은 입력 액션과 같다.
const SKILLS: Array[StringName] = [&"skill_q", &"skill_f", &"skill_g", &"skill_shift", &"skill_r"]


static func charm(id: StringName) -> CharmData:
	return load("res://data/charms/%s.tres" % id) as CharmData


static func save() -> SaveData:
	return SaveManager.data


static func bonus(stat: StringName) -> float:
	if SaveManager.data == null:
		return 0.0
	var total: float = 0.0
	for id in SaveManager.data.equipped:
		var found: CharmData = charm(StringName(id))
		if found != null and found.stat == stat:
			total += found.amount
	return total


static func skill_level(skill: StringName) -> int:
	if SaveManager.data == null:
		return 0
	return int(SaveManager.data.skill_levels.get(String(skill), 0))


static func max_level() -> int:
	return DATA.UPGRADE_COSTS.size()


## 강화한 스킬의 피해에 곱한다
static func skill_power(skill: StringName) -> float:
	return 1.0 + skill_level(skill) * DATA.UPGRADE_DAMAGE_STEP


## 스킬 쿨타임에 곱한다 (강화와 부적)
static func skill_cooldown(skill: StringName) -> float:
	return (1.0 - skill_level(skill) * DATA.UPGRADE_COOLDOWN_STEP) * (1.0 - bonus(&"cooldown"))


static func upgrade_cost(skill: StringName) -> int:
	var level: int = skill_level(skill)
	return -1 if level >= max_level() else DATA.UPGRADE_COSTS[level]


static func upgrade(skill: StringName) -> bool:
	var cost: int = upgrade_cost(skill)
	if SaveManager.data == null or cost < 0 or SaveManager.data.stones < cost:
		return false
	SaveManager.data.stones -= cost
	SaveManager.data.skill_levels[String(skill)] = skill_level(skill) + 1
	SaveManager.save()
	return true


static func slots() -> int:
	if SaveManager.data == null:
		return DATA.CHARM_SLOTS
	var extra: int = 1 if Quests.done_count() >= DATA.SLOT_QUESTS else 0
	return mini(DATA.CHARM_SLOTS + extra, DATA.CHARM_SLOTS_MAX)


static func owns(id: StringName) -> bool:
	return SaveManager.data != null and String(id) in SaveManager.data.charms


static func is_equipped(id: StringName) -> bool:
	return SaveManager.data != null and String(id) in SaveManager.data.equipped


static func give_charm(id: StringName) -> void:
	if SaveManager.data == null or id == &"" or owns(id):
		return
	SaveManager.data.charms.append(String(id))
	SaveManager.save()


## 끼우거나 뺀다. 자리가 없으면 false
static func toggle(id: StringName) -> bool:
	if not owns(id):
		return false
	if is_equipped(id):
		SaveManager.data.equipped.erase(String(id))
	elif SaveManager.data.equipped.size() >= slots():
		return false
	else:
		SaveManager.data.equipped.append(String(id))
	SaveManager.save()
	return true


static func coins_for(data: MonsterData) -> int:
	if data is BossData:
		return DATA.COIN_BOSS
	if data.elite:
		return DATA.COIN_ELITE
	return maxi(roundi(data.max_hp / DATA.COIN_HP_PER_COIN), DATA.COIN_MIN)


static func add_coins(amount: int) -> void:
	if SaveManager.data != null:
		SaveManager.data.coins += amount


static func add_stones(amount: int) -> void:
	if SaveManager.data != null:
		SaveManager.data.stones += amount


static func stone_price() -> int:
	var bought: int = SaveManager.data.stones_bought if SaveManager.data != null else 0
	return DATA.STONE_PRICE + bought * DATA.STONE_PRICE_STEP


static func buy_stone() -> bool:
	var price: int = stone_price()
	if SaveManager.data == null or SaveManager.data.coins < price:
		return false
	SaveManager.data.coins -= price
	SaveManager.data.stones += 1
	SaveManager.data.stones_bought += 1
	SaveManager.save()
	return true


## 단심환은 슬롯에 영구 적용한다. 저장에 실패하면 결제를 되돌린다.
static func buy_health_pill(player: Player = null) -> bool:
	var data := SaveManager.data
	if data == null or data.health_pills_bought >= DATA.HEALTH_PILL_LIMIT:
		return false
	if DATA.HEALTH_PILL_PRICE <= 0 or DATA.HEALTH_PILL_BONUS <= 0 or data.coins < DATA.HEALTH_PILL_PRICE:
		return false
	data.coins -= DATA.HEALTH_PILL_PRICE
	data.health_pills_bought += 1
	if not SaveManager.save():
		data.coins += DATA.HEALTH_PILL_PRICE
		data.health_pills_bought -= 1
		return false
	if is_instance_valid(player):
		player.set_health(player.health + DATA.HEALTH_PILL_BONUS, player.max_health + DATA.HEALTH_PILL_BONUS)
	return true


static func buy_charm(id: StringName) -> bool:
	var found: CharmData = charm(id)
	if SaveManager.data == null or found == null or found.price <= 0 or owns(id) or SaveManager.data.coins < found.price:
		return false
	SaveManager.data.coins -= found.price
	give_charm(id)
	return true
