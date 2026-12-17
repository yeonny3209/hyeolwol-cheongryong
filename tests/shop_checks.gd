extends Node
## 실제 슬롯과 격리된 경로에서 단심환 구매, 재접속, 이전 세이브 호환을 검증한다.

const TEST_DIR := "user://_test/combat/shop"

var _failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error("단심환 검사 실패 · %s" % label)


func run() -> int:
	_check_compatibility()
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR)) != OK:
		_check(false, "시험 폴더 생성")
		return _failures
	var original := SaveManager.data
	var directory := SaveManager.directory
	var slot := SaveManager.current_slot
	var elapsed := SaveManager._since_save
	SaveManager.directory = TEST_DIR
	SaveManager.current_slot = 0
	SaveManager.data = null
	_check(not Loadout.buy_health_pill(), "슬롯 없이 구매 거부")
	_check_purchases()
	SaveManager.data = original
	SaveManager.directory = directory
	SaveManager.current_slot = slot
	SaveManager._since_save = elapsed
	return _failures


func _check_compatibility() -> void:
	var raw := SaveData.fresh().to_dict()
	raw.erase("health_pills_bought")
	raw["health_items"] = ["one", "two", "two"]
	raw["coins"] = 314
	var legacy := SaveData.from_dict(raw)
	_check(legacy != null and legacy.coins == 314 and legacy.max_health(100, 150) == 120, "기존 슬롯과 중복 조각")
	for bad: Variant in [-1, null, "7", true, 1.5, [], {}, INF, NAN]:
		raw["health_pills_bought"] = bad
		_check(SaveData.from_dict(raw).health_pills_bought == 0, "잘못된 수량 무시")
	raw["health_pills_bought"] = 99
	_check(SaveData.from_dict(raw).health_pills_bought == 10, "저장 수량 상한")


func _check_purchases() -> void:
	var player := Player.new()
	player.set_health(76.0, 100)
	SaveManager.data = SaveData.fresh()
	var data := SaveManager.data
	data.coins = 99
	_check(not Loadout.buy_health_pill(player), "엽전 부족")
	_check(data.coins == 99 and data.health_pills_bought == 0 and player.max_health == 100, "잔액과 체력 보존")
	data.coins = 1100
	for count in range(1, 11):
		_check(Loadout.buy_health_pill(player), "구매 %d" % count)
		_check(data.coins == 1100 - 100 * count and data.health_pills_bought == count, "정가 결제 %d" % count)
		_check(player.max_health == 100 + 10 * count and player.health == 76.0 + 10 * count, "즉시 체력 증가 %d" % count)
		var loaded := SaveManager.peek(0)
		_check(loaded != null and loaded.coins == data.coins and loaded.max_health(100, 150) == player.max_health, "슬롯 재조회 %d" % count)
	_check(not Loadout.buy_health_pill(player), "열한 번째 구매 거부")
	_check(data.coins == 100 and player.health == 176.0 and player.max_health == 200, "품절 시 차감 없음")
	for index in 6:
		data.take_health_item(str(index))
	_check(data.max_health(100, 150) == 250, "조각과 단심환 별도 한도")
	SaveManager.current_slot = 1
	SaveManager.data = SaveData.fresh()
	SaveManager.data.coins = 100
	_check(Loadout.buy_health_pill() and SaveManager.data.coins == 0, "정확히 100닢으로 구매")
	var other := SaveManager.peek(1)
	var first := SaveManager.peek(0)
	_check(other != null and other.health_pills_bought == 1 and first != null and first.health_pills_bought == 10, "슬롯별 독립 수량")
	player.set_health(102, Room.saved_max_health())
	SaveManager.data.charms.append("heart")
	var charms := GrowthPage.new()
	charms.can_equip = true
	charms.player = player
	charms._toggle(&"heart")
	_check(player.max_health == 120 and player.health == 102, "부적 장착 즉시 반영, 무료 회복 없음")
	player.set_health(120)
	charms._toggle(&"heart")
	_check(player.max_health == 110 and player.health == 110, "부적 해제 시 초과 체력 제거")
	charms.free()
	player.free()
