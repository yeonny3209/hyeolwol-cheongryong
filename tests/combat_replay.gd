extends Node
## 수련장 비교용 독립 장면. 슬롯/설정을 기록하지 않는다. --fixed-fps 60
## 미리 정한 틱에 입력을 보내고, 조작과 피해의 결과를 REPLAY 행으로 기록한다.
const KEYS := {
	16: &"attack", 27: &"attack", 42: &"attack",
	78: &"skill_q", 100: &"skill_q", 122: &"skill_q",
	148: &"skill_g", 165: &"skill_shift", 198: &"skill_r",
	261: &"skill_f", 304: &"guard",
	361: &"attack", 373: &"attack", 403: &"skill_q",
	436: &"skill_f", 464: &"skill_shift", 563: &"skill_g",
	606: &"transform", 660: &"skill_r", 708: &"skill_q", 748: &"dash",
}
var _room: Room
var _p: Player
var _target: Enemy
var _tick := 0
var _previous := 0
var _times: Array[int] = []
var _draws: Array[int] = []
var _peak_nodes := 0
var _held: StringName


func _ready() -> void:
	Settings.assist = false
	Settings.combat_debug = Settings.CombatDebugMode.OFF
	SaveManager.data = null
	GameState.concept = GameState.CONCEPT_HYEOLWOL
	seed(1217)
	_room = preload("res://rooms/test_room.tscn").instantiate()
	add_child(_room)
	_room.get_node("ConceptSwitcher").hide()
	_p = _room.player
	_target = _room.get_node("Dummy1") as Enemy
	_p.combat_event.connect(_log)
	GameState.skill_used.connect(func(action: StringName) -> void: _log(action))
	GameState.combat_damage.connect(_damage)
	GameState.cooldown_reset.connect(func(action: StringName) -> void: _log("reset " + String(action)))
	GameState.cheonggi_changed.connect(func(n: int) -> void: _log("qi %d" % n))
	# 카메라가 수련장 끝에서 잘리지 않도록 비교용 위치를 고정한다.
	_place(46.0)


func _log(label: String) -> void:
	print("REPLAY %d %s" % [_tick, label])


func _damage(target: Node2D, attempted: float, applied: float) -> void:
	_log("%s %.3f %.3f" % [target.name, attempted, applied])


func _place(gap: float) -> void:
	_target.position = Vector2(262, 320)
	_target.velocity = Vector2.ZERO
	_p.teleport_to(_target.position - Vector2(gap, 0), 1)
	_p.velocity = Vector2.ZERO


func _process(_delta: float) -> void:
	_tick += 1
	var now := Time.get_ticks_usec()
	if _tick > 12:
		_times.append(now - _previous)
		_draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		_peak_nodes = maxi(_peak_nodes, get_tree().get_node_count())
	_previous = now
	InputRouter.using_pad = true
	if _held != &"" and (_held != &"guard" or _tick >= 317):
		Input.action_release(_held)
		_held = &""
	match _tick:
		75, 145, 194, 258, 301:
			_place(68.0)
		267, 309:
			# 지정한 틱에 근접 공격이 들어온 것으로 F와 공통 막기를 비교한다.
			_p.take_hit(_target, _p.tuning.ENEMY_ATTACK_DAMAGE, false, _target.position + Vector2.UP * 20)
		348:
			_p.change_concept(GameState.CONCEPT_CHEONGRYONG)
			_place(43.0)
		399, 433, 460, 600:
			_place(80.0)
		605:
			(_p.concept as CheongryongConcept)._dragon_qi.qi = _p.tuning.CR_DRAGON_QI_NEEDED
		795:
			_times.sort()
			_draws.sort()
			_log("end %.3f %.3f" % [_p.health, _target.hp])
			print("PROFILE frames=%d wall_us_p50=%d p95=%d p99=%d draws_p50=%d p95=%d peak_nodes=%d" % [
				_times.size(), _times[_times.size()/2], _times[int(_times.size()*0.95)], _times[int(_times.size()*0.99)],
				_draws[_draws.size()/2], _draws[int(_draws.size()*0.95)], _peak_nodes])
			get_tree().quit()
	if KEYS.has(_tick):
		_held = KEYS[_tick]
		Input.action_press(_held)
