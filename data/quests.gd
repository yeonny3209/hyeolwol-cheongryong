class_name Quests
extends RefCounted
## 부탁의 진행. 세이브의 quests에 "id": {"state": 1 받음 / 2 마침, "count": 진행} 으로 적는다. (GDD 3.9)

enum State { NONE, ACTIVE, DONE }

const IDS: Array[StringName] = [&"z1_boar", &"z2_lamp", &"z3_crab", &"z4_crossbow", &"z5_ledger", &"z6_eye"]


static func data(id: StringName) -> QuestData:
	return load("res://data/quests/%s.tres" % id) as QuestData


static func _entry(id: StringName) -> Dictionary:
	if SaveManager.data == null:
		return {}
	return SaveManager.data.quests.get(String(id), {})


static func state(id: StringName) -> State:
	return int(_entry(id).get("state", State.NONE)) as State


static func progress(id: StringName) -> int:
	return int(_entry(id).get("count", 0))


static func ready_to_report(id: StringName) -> bool:
	return state(id) == State.ACTIVE and progress(id) >= data(id).count


static func done_count() -> int:
	var total: int = 0
	for id in IDS:
		if state(id) == State.DONE:
			total += 1
	return total


static func _write(id: StringName, new_state: State, count: int) -> void:
	if SaveManager.data == null:
		return
	SaveManager.data.quests[String(id)] = {"state": new_state, "count": count}
	SaveManager.save()


static func accept(id: StringName) -> void:
	if state(id) == State.NONE:
		_write(id, State.ACTIVE, 0)


static func on_kill(species: StringName) -> void:
	for id in IDS:
		if state(id) == State.ACTIVE and data(id).kind == QuestData.Kind.KILL and data(id).target == species and progress(id) < data(id).count:
			_write(id, State.ACTIVE, progress(id) + 1)


static func on_found(target: StringName) -> void:
	for id in IDS:
		if state(id) == State.ACTIVE and data(id).kind == QuestData.Kind.FIND and data(id).target == target:
			_write(id, State.ACTIVE, data(id).count)


## 마친 부탁의 보상을 준다
static func complete(id: StringName) -> bool:
	if not ready_to_report(id):
		return false
	var quest: QuestData = data(id)
	Loadout.add_coins(quest.reward_coins)
	Loadout.add_stones(quest.reward_stones)
	Loadout.give_charm(quest.reward_charm)
	_write(id, State.DONE, quest.count)
	return true
