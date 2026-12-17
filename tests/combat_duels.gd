extends Node
## 양쪽 비급 각각 1~7번 보스. 본편 저장 없이 수련장과 같은 방에 들어가 Input 액션만 보낸다.
## --fixed-fps 60 res://tests/combat_duels.tscn -- 1 7   (혈월 1~7, 청룡 8~14)
## 난이도 시험이 아니다. 자동 조작의 실패·시간 초과도 따로 기록한다.
const ARENAS := ["1_09", "2_09", "3_09", "4_09", "5_09", "6_08", "6_10"]
const TIMEOUT := 9600
var _down: Array[StringName] = []
var _won := 0
var _lost := 0
var _blocks := 0
var _stage := 0
var _dps := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveManager.data = null
	Settings.assist = false
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if not args.is_empty() else 1
	var last := int(args[1]) if args.size() > 1 else 14
	for i in range(first, last + 1):
		await _fight(i)
	print("DUELS wins=%d failures=%d" % [_won, _lost])
	Music.stop(0.0)
	Ambience.stop(0.0)
	get_tree().quit(0 if _lost == 0 else 1)


func _fight(i: int) -> void:
	seed(121700 + i)
	var water := i > 7
	var key: String = ARENAS[(i - 1) % 7]
	var path := "res://rooms/zone_%s/z%s.tscn" % [key.left(1), key]
	GameState.concept = GameState.CONCEPT_CHEONGRYONG if water else GameState.CONCEPT_HYEOLWOL
	GameState.arrival = &"DoorL3" if key == "6_10" else &"DoorL2"
	GameState.carried_health = -1.0
	var room := (load(path) as PackedScene).instantiate() as Room
	add_child(room)
	var hero := room.player
	hero.died.disconnect(room._on_player_died)
	HanuiFollower.attach(room, hero)
	var boss := room.get_node("Boss") as Boss
	var arena := room.get_node("Arena") as BossArena
	boss.defeated.disconnect(arena._on_defeated)
	var who := boss.data.id
	_blocks = 0
	_stage = 0
	_dps = 0.0
	hero.combat_event.connect(_event)
	GameState.combat_damage.connect(_damage)
	var n := 0
	var outcome := "timeout"
	var ratio := 1.0
	var frame0 := Time.get_ticks_msec()
	while n < TIMEOUT:
		await get_tree().process_frame
		_release()
		if not is_instance_valid(boss) or boss.is_dead:
			outcome = "win"
			ratio = 0.0
			break
		if hero.health <= 0.0:
			outcome = "dead"
			break
		_stage = maxi(_stage, boss.stage)
		ratio = boss.health_ratio()
		InputRouter.using_pad = true
		_drive(hero, boss, n, water)
		n += 1
		if n % 2400 == 0:
			print("DUEL_PROGRESS ", i, " ", n, " ", hero.position, " ", boss.position, " ", ratio, " ", hero.health)
	if outcome == "win":
		_won += 1
	else:
		_lost += 1
	print("DUEL id=%d boss=%s type=%s result=%s stage=%d frame=%d hp=%.1f remain=%.4f parry=%d dps=%.2f wall=%d" % [
		i, who, GameState.concept, outcome, _stage, n, hero.health, ratio, _blocks, _dps * 60.0 / maxi(n, 1), Time.get_ticks_msec() - frame0])
	GameState.combat_damage.disconnect(_damage)
	for j in 110:
		await get_tree().process_frame
	room.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _event(label: String) -> void:
	if label.begins_with("튕김"):
		_blocks += 1


func _damage(_target: Node2D, _attempted: float, applied: float) -> void:
	_dps += applied


func _press(key: StringName) -> void:
	if not Input.is_action_pressed(key):
		Input.action_press(key)
		_down.append(key)


func _release() -> void:
	for action in _down:
		Input.action_release(action)
	_down.clear()


func _drive(hero: Player, boss: Boss, n: int, water: bool) -> void:
	var target: Enemy = boss._flag if boss._flag_guards() else boss
	if boss.mechanic() == BossData.SKY and boss.stage == 1:
		var near := INF
		for hand in boss._alive_summons():
			var d := hero.position.distance_to(hand.position)
			if d < near:
				near = d
				target = hand
	var offset := target.global_position - hero.global_position
	var dist := absf(offset.x)
	var high := offset.y < -26.0
	if water and boss.mechanic() == BossData.SKY and dist < 15.0 and not high:
		_press(&"move_left" if offset.x >= 0 else &"move_right")
	elif dist > 35.0 or offset.x * hero.facing < 0.0:
		_press(&"move_right" if offset.x > 0 else &"move_left")
	if not boss.fighting:
		return
	if offset.y > 65.0 and hero.is_on_floor() and n % 24 == 0:
		_press(&"move_down")
		_press(&"jump")
		return
	var danger := (boss.phase == Monster.Phase.WINDUP and boss._phase_left < 0.19) or (boss.phase == Monster.Phase.ACTIVE and not boss._hit_done)
	if boss._flag_guards():
		for mob in boss._alive_summons():
			if mob.phase == Monster.Phase.WINDUP and mob._phase_left < 0.15 and mob.position.distance_to(hero.position) < 115:
				danger = true
	if danger and hero.invulnerable_left < 0.08 and dist < 230:
		_press(&"guard")
		return
	if high and hero.is_on_floor() and dist < 110:
		_press(&"jump")
	if water:
		if high and dist < 44:
			_press(&"interact")
		if n % 31 == 0:
			_press(&"transform")
		if dist < 136.0:
			if n % 17 == 0:
				_press(&"skill_q")
			if n % 17 == 3:
				_press(&"skill_f")
			if n % 19 == 5:
				_press(&"skill_shift")
			if n % 23 == 9:
				_press(&"skill_g")
			if n % 29 == 13:
				_press(&"skill_r")
	else:
		if boss._flag_guards() and hero.invulnerable_left < 0.02 and n % 91 == 0:
			_press(&"skill_f")
		if dist < 120 and n % 29 == 0:
			_press(&"skill_g")
		if target.mark != null and target.mark.count >= 3 and n % 7 == 0:
			_press(&"skill_r")
		if dist > 100 and dist < 300 and n % 13 == 0:
			_press(&"skill_q")
		if high and n % 16 == 0:
			_press(&"skill_q")
	if dist <= 58 and absf(offset.y) < 82.0 and n % 4 == 0:
		_press(&"attack")
	elif dist > 183 and not high and n % 20 == 0:
		_press(&"dash")
