class_name Boss
extends Monster
## 구역의 주인. 싸움이 시작되기 전에는 기다리고, 체력이 줄면 울부짖고 다음 단계 공격으로 바뀐다.
## 폭발성 피해 상한, 속박 무효, 밀려나지 않음은 Enemy.is_boss가 맡는다. (GDD 3.5)
## 보스마다 다른 규칙(BossData.mechanic)도 여기서 맡는다: 안개 분신, 군기, 두 자세, 사슬, 하늘의 세 단계.

## 쓰러졌다. 싸움터가 문을 열고 보상을 준다.
signal defeated(boss: Boss)
## 하늬가 알려 줄 것이 생겼다 (Story.MECHANIC_CUES의 이름)
signal hint(key: StringName)

const Crest = preload("res://enemies/boss_crest.gd")
const INTRO_TIME: float = 1.8
const STAGE_SHIFT_TIME: float = 1.6
## 쓰러지는 순간 잠깐 느려지는 시간 (실제 초)과 빠르기
const FINISH_SLOW: float = 0.3
const FINISH_SLOW_TIME: float = 0.9
const FINISH_BURSTS: int = 6
const FINISH_BURST_GAP: float = 0.18
## 안개 분신이 나타나는 자리 사이의 거리와, 벽에서 띄우는 거리
const MIRAGE_SPREAD: float = 120.0
const MIRAGE_WALL_GAP: float = 30.0
const MIRAGE_FOG: Color = Color(0.78, 0.86, 0.92, 0.6)
## 군기는 보스가 서 있던 자리에서 싸움터 안쪽 이만큼 뒤에 선다
const FLAG_BEHIND: float = 150.0
## 사슬 세 줄은 싸움터 너비를 이만큼씩 나눈 자리에 늘어진다
const CHAIN_SPOTS: Array[float] = [0.22, 0.5, 0.78]
## 싸움터 벽을 찾는 거리
const ARENA_PROBE: float = 900.0
const DEFLECT_COLOR: Color = Color(1.0, 0.86, 0.5)

var fighting: bool = false
var stage: int = 1
var _intro_left: float = 0.0
## 묵설: 1이면 혈월 자세, 2면 청룡 자세
var _stance: int = 0
var _stance_left: float = 0.0
var _clones: Array[BossClone] = []
var _mirage_left: float = 0.0
var _flag: BossFlag
var _chains: Array[BossChain] = []
var _exposed_left: float = 0.0
var _kneel_left: float = 0.0
## 같은 말을 거듭 외치지 않도록 이미 알려 준 것
var _hinted: Dictionary = {}
var _crest: Crest
var _last_deflect: int = -1
var _sky_floor := INF


func _ready() -> void:
	is_boss = true
	super()


func boss_data() -> BossData:
	return data as BossData


func mechanic() -> StringName:
	return boss_data().mechanic if boss_data() != null else &""


## 하늬의 신호는 공략 대상과 경고를 구분한다. 낙뢰는 단풍에게 가장 가까운 예고만 짚는다.
func lightning_cue() -> Vector2:
	if mechanic() != BossData.SKY or phase != Phase.WINDUP or _move.kind != MonsterMove.Kind.RAIN or _spots.is_empty():
		return Vector2.INF
	var nearest: Vector2 = _spots[0]
	for spot in _spots:
		if spot.distance_squared_to(_player.global_position) < nearest.distance_squared_to(_player.global_position):
			nearest = spot
	return nearest


func opening_cue() -> Vector2:
	if _flag_guards():
		return _flag.global_position - Vector2(0.0, BossFlag.BODY_SIZE.y * 0.75)
	if mechanic() == BossData.WHIRLPOOL:
		return eye()
	if mechanic() == BossData.CHAINS and exposed():
		return global_position - Vector2(0, (25.0 - (MonsterVisual.KNEEL_DROP if _kneel_left > 0 else 0.0)) * data.art_scale)
	return body_rect().get_center()


func has_mirage() -> bool:
	return _mirage_left > 0.0 and not _clones.is_empty()


func exposed() -> bool:
	return _exposed_left > 0.0


## 싸움터에 들어서면 싸움터가 부른다. 이름이 뜨고 울부짖은 뒤 공격을 시작한다.
func start_fight() -> void:
	if fighting or is_dead:
		return
	fighting = true
	_intro_left = INTRO_TIME
	Sfx.boss_theme(data.id, stage)
	ScreenFx.shake(self, 0.5)
	BossTitle.play(self, data.display_name, boss_data().title if boss_data() != null else "")
	_become_aware()
	# 싸움터에 들어서는 신호(물리 판정 도중)에서 불리므로 군기와 사슬은 한 박자 뒤에 세운다
	_begin_mechanic.call_deferred()


func _begin_mechanic() -> void:
	if is_dead or not is_inside_tree():
		return
	_set_up_mechanic()
	_unfold(stage)
	BossBar.track(_flag if _flag != null else self, data.display_name)


func _unfold(next: int) -> void:
	if is_instance_valid(_crest):
		_crest.queue_free()
	_crest = Crest.new()
	_crest.unfold(self, next)


func _set_up_mechanic() -> void:
	match mechanic():
		BossData.FLAG: _raise_flag()
		BossData.CHAINS: _hang_chains()
		BossData.STANCE: _switch_stance(1)


func _notices_player() -> bool:
	return fighting


func _think(delta: float) -> void:
	if not fighting:
		_drive = Vector2.ZERO
		_face_player_if_known()
		return
	# 드러남과 분신의 시간은 울부짖는 동안에도 흐른다 (첫 울음 사이에 사슬을 끊어도 시간이 멈추지 않게)
	_tick_mechanic(delta)
	if _intro_left > 0.0:
		_intro_left -= delta
		_drive = Vector2.ZERO
		_visual.set_warning(0.0)
		return
	if _kneel_left > 0.0:
		_kneel(delta)
		return
	if mechanic() == BossData.SKY and _player_alive() and _player.is_on_floor():
		_sky_floor = _player.global_position.y
	super(delta)


## 연속 예고 때마다 비행 준비 동작의 상승량이 누적되면 천공이 화면 위로 사라진다.
## 공격 도중 조준은 그대로 두고, 회수 구간에만 마지막 지면 기준의 단계별 고도로 복귀한다.
func _recover(delta: float) -> void:
	super(delta)
	if mechanic() != BossData.SKY or not is_finite(_sky_floor):
		return
	var remaining := _sky_floor - _hover_height() - global_position.y
	_drive.y = clampf(remaining / maxf(_phase_left, maxf(delta, 0.001)), -data.chase_speed, data.chase_speed)


func _face_player_if_known() -> void:
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_face_player()


func _tick_mechanic(delta: float) -> void:
	_exposed_left = maxf(_exposed_left - delta, 0.0)
	(_visual as MonsterVisual).exposed = _exposed_left > 0.0
	if _mirage_left > 0.0:
		_mirage_left -= delta
		if _mirage_left <= 0.0:
			_clear_clones(false)
	if mechanic() == BossData.STANCE:
		_stance_left -= delta
		if _stance_left <= 0.0 and phase == Phase.CHASE:
			_switch_stance(3 - _stance)


## 날아다니는 보스는 단계마다 다른 높이에 뜬다 (천공: 처음엔 높이, 설송이 붙든 뒤엔 낮게).
func _hover_height() -> float:
	var heights: PackedFloat32Array = boss_data().hover_heights if boss_data() != null else PackedFloat32Array()
	if heights.is_empty():
		return super()
	return heights[mini(stage, heights.size()) - 1]


func _on_windup_start() -> void:
	super()
	match _move.kind:
		MonsterMove.Kind.SWEEP:
			if mechanic() == BossData.BEAT:
				_hint_once(&"beat")
		MonsterMove.Kind.PULL:
			hint.emit(&"pull")
		MonsterMove.Kind.RAIN:
			if mechanic() == BossData.SKY:
				_hint_once(&"lightning")


func _can_use(move: MonsterMove) -> bool:
	if move.kind == MonsterMove.Kind.MIRAGE and not _clones.is_empty():
		return false
	return super(move)


func _hint_once(key: StringName) -> void:
	if _hinted.has(key):
		return
	_hinted[key] = true
	hint.emit(key)


# --- 피해와 단계 ---

func take_damage(amount: float, source: Node = null, is_bonus: bool = false) -> void:
	if is_dead:
		return
	if _flag_guards():
		_deflect(source)
		return
	# 진짜를 치면 분신이 모두 흩어진다 (GDD 3.5 소랑)
	if not _clones.is_empty():
		_clear_clones(true)
	if _exposed_left > 0.0:
		amount *= tuning.BOSS_EXPOSE_MULT
	super(amount, source, is_bonus)
	check_stages()


## 지금 체력 비율. 염무는 군기의 체력이 곧 싸움의 체력이다.
func health_ratio() -> float:
	if _flag != null:
		return _flag.hp / maxf(_flag.max_hp, 1.0)
	return hp / maxf(max_hp, 1.0)


func check_stages() -> void:
	if is_dead or boss_data() == null:
		return
	if stage == 1 and health_ratio() <= boss_data().phase2_ratio:
		_enter_stage_two()
	elif stage == 2 and boss_data().phase3_ratio > 0.0 and health_ratio() <= boss_data().phase3_ratio:
		_enter_stage_three()


## 2단계: 하던 공격을 멈추고 울부짖은 뒤 새 공격 목록과 짧아진 예고로 싸운다.
func _enter_stage_two() -> void:
	stage = 2
	_shift_stage(boss_data().phase2_moves)
	telegraph_scale = boss_data().phase2_telegraph
	(_visual as MonsterVisual).enraged = true
	if mechanic() == BossData.STANCE:
		_switch_stance(1)
	if mechanic() == BossData.SKY:
		_tell(Story.FINAL_PHASE2)
		_master_holds_hands()


## 3단계 (천공): 하늬를 향해 모든 힘을 끌어당긴다.
func _enter_stage_three() -> void:
	stage = 3
	_shift_stage(boss_data().phase3_moves)
	telegraph_scale = boss_data().phase2_telegraph * boss_data().phase2_telegraph
	if mechanic() == BossData.SKY:
		_tell(Story.FINAL_PHASE3)


func _shift_stage(next_moves: Array[MonsterMove]) -> void:
	_cancel_windup()
	_clear_clones(false)
	phase = Phase.RECOVER
	_phase_left = STAGE_SHIFT_TIME
	_drive = Vector2.ZERO
	if not next_moves.is_empty():
		use_moves(next_moves)
	Sfx.boss_theme(data.id, stage)
	_unfold(stage)
	ScreenFx.shake(self, 0.7)
	ScreenFx.flash(self, Color(accent(), 0.3), 0.4)
	FxField.ink(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), 24, Vector2.UP, 360.0, 160.0, Color(accent(), 0.8))


## 싸움 가운데 흐르는 짧은 장면. 세이브가 있는 게임에서만 흐른다 (시험 장면은 멈추지 않는다).
func _tell(lines: Array) -> void:
	if SaveManager.data == null or lines.is_empty():
		return
	DialogueBox.play(self, lines, true)


# --- 소랑: 안개 분신 ---

## 안개로 흩어져 같은 모습 여럿으로 나타난다. 진짜만 칼이 운다.
func _do_mirage() -> void:
	_clear_clones(false)
	var spots: Array[Vector2] = _mirage_spots(maxi(_move.count, 2))
	spots.shuffle()
	FxField.mist(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), 14, 24.0, 90.0, MIRAGE_FOG, 0.7, 16.0)
	(_visual as MonsterVisual).flicker(BLINK_FADE)
	global_position = spots[0]
	(_visual as MonsterVisual).trembling = true
	Sfx.play(&"mirage_left" if global_position.x < player_center().x else &"mirage_right")
	for i in range(1, spots.size()):
		_clones.append(BossClone.spawn(self, spots[i]))
	_mirage_left = tuning.BOSS_MIRAGE_TIME
	_face_player()
	hint.emit(&"mirage")


## 플레이어 양옆으로 벌어진 자리들. 벽 너머로 나가지 않게 벽 앞에서 멈춘다.
func _mirage_spots(count: int) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var center: Vector2 = player_center()
	for i in count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var reach: float = MIRAGE_SPREAD * (1 + i / 2)
		var hit: Dictionary = _ray(center, center + Vector2(side * reach, 0.0), SIGHT_MASK)
		var x: float = center.x + side * reach
		if not hit.is_empty():
			x = (hit["position"] as Vector2).x - side * MIRAGE_WALL_GAP
		spots.append(find_floor(self, Vector2(x, center.y - 20.0)))
	return spots


## 분신을 모두 흩뜨린다. 진짜가 맞아 흩어질 때는 안개가 크게 터진다.
func _clear_clones(struck: bool) -> void:
	for clone in _clones:
		if is_instance_valid(clone):
			clone.vanish()
	_clones.clear()
	_mirage_left = 0.0
	(_visual as MonsterVisual).trembling = false
	if struck:
		Sfx.play(&"shatter", 0.9)
		FxField.mist(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), 20, 30.0, 120.0, MIRAGE_FOG, 0.8, 18.0)


# --- 염무: 군기 ---

## 군기를 장군의 등 뒤(단풍을 바라보는 반대쪽)에 세운다. 군기를 치려면 대검을 지나가야 한다. 군기가 쓰러지면 이긴다.
func _raise_flag() -> void:
	var behind: float = -float(facing)
	var x: float = global_position.x + behind * FLAG_BEHIND
	var wall: Dictionary = _ray(global_position + Vector2(0, -20), Vector2(x, global_position.y - 20.0), SIGHT_MASK)
	if not wall.is_empty():
		x = (wall["position"] as Vector2).x - behind * MIRAGE_WALL_GAP * 2.0
	_flag = BossFlag.spawn(self, find_floor(self, Vector2(x, global_position.y - 40.0)))


## 군기가 서 있는 동안 몸은 칼을 튕겨 낸다
func _flag_guards() -> bool:
	return _flag != null and is_instance_valid(_flag) and not _flag.is_dead


func _deflect(source: Node) -> void:
	if Engine.get_physics_frames() != _last_deflect:
		_last_deflect = Engine.get_physics_frames()
		Crest.new().tether(get_parent(), body_rect().get_center(), opening_cue(), DEFLECT_COLOR)
	# 본체의 체력은 그대로다. 피격 번쩍임과 휘청임을 주지 않는다.
	var side := signf(source.global_position.x - global_position.x) if source is Node2D else float(facing)
	var plate := global_position + Vector2(side * data.body_size.x * 0.42, -data.body_size.y * 0.6)
	FxField.sparks(get_parent(), plate, 6, Vector2(side, -0.2), 34.0, 160.0, DEFLECT_COLOR)
	_hint_once(&"flag")


## 군기가 깎였다. 단계를 살피고, 쓰러졌으면 장군도 무너진다.
func flag_hurt(source: Node) -> void:
	check_stages()
	if _flag != null and _flag.is_dead and not is_dead:
		hp = 0.0
		_die(source)


# --- 묵설: 두 자세 ---

func _switch_stance(next: int) -> void:
	_stance = next
	_stance_left = boss_data().alt_period * (tuning.BOSS_STANCE_STAGE2_SCALE if stage >= 2 else 1.0)
	use_moves(_stance_moves())
	(_visual as MonsterVisual).stance = next
	Sfx.play(&"stance_red" if next == 1 else &"stance_blue")
	hint.emit(&"stance_red" if next == 1 else &"stance_blue")


func _stance_moves() -> Array[MonsterMove]:
	if _stance == 2 and not boss_data().alt_moves.is_empty():
		return boss_data().alt_moves
	if stage >= 2 and not boss_data().phase2_moves.is_empty():
		return boss_data().phase2_moves
	return data.moves


# --- 천관: 사슬 ---

## 하늘에서 늘어진 사슬 세 줄을 싸움터에 건다.
func _hang_chains() -> void:
	var left: Dictionary = _ray(global_position + Vector2(0, -20), global_position + Vector2(-ARENA_PROBE, -20), SIGHT_MASK)
	var right: Dictionary = _ray(global_position + Vector2(0, -20), global_position + Vector2(ARENA_PROBE, -20), SIGHT_MASK)
	var from: float = (left["position"] as Vector2).x if not left.is_empty() else global_position.x - 300.0
	var to: float = (right["position"] as Vector2).x if not right.is_empty() else global_position.x + 300.0
	for k in CHAIN_SPOTS:
		var floor_at: Vector2 = find_floor(self, Vector2(lerpf(from, to, k), global_position.y - 40.0))
		_chains.append(BossChain.spawn(self, floor_at))
	_hint_once(&"chains")


## 사슬이 끊겼다(혈월): 갑주가 무릎 꿇고 드러난다.
func chain_cut() -> void:
	_kneel_left = tuning.BOSS_KNEEL_TIME
	_cancel_windup()
	phase = Phase.RECOVER
	_drive = Vector2.ZERO
	(_visual as MonsterVisual).kneeling = true
	_expose()
	Sfx.play(&"boss_down", 1.3)
	ScreenFx.shake(self, 0.6)
	hint.emit(&"exposed")


## 사슬이 이어졌다(청룡): 가슴까지 닿는 발판이 놓이고 갑주가 드러난다.
func chain_joined(chain: BossChain) -> void:
	# 베는 판정 도중에 불리므로 발판은 한 박자 뒤에 놓는다
	ChainBridge.lay.call_deferred(get_parent(), chain.global_position, global_position + Vector2(0, -data.body_size.y * 0.7), tuning.BOSS_EXPOSE_TIME)
	_expose()
	hint.emit(&"exposed")


func _expose() -> void:
	_exposed_left = tuning.BOSS_EXPOSE_TIME
	FxField.sparks(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.6), 20, Vector2.UP, 360.0, 200.0, accent())


func _kneel(delta: float) -> void:
	_kneel_left -= delta
	_drive = Vector2.ZERO
	_visual.set_warning(0.0)
	if _kneel_left <= 0.0:
		(_visual as MonsterVisual).kneeling = false
		phase = Phase.CHASE


# --- 천공: 구름 손과 설송 ---

## 구름 손을 베면 눈동자도 다친다 (GDD 3.5: 1페이즈에 구름 손을 벤다)
func _on_summoned(minion: Monster) -> void:
	if boss_data() == null or boss_data().summon_link <= 0.0:
		return
	minion.died.connect(func(_enemy: Enemy) -> void:
		if not is_dead and fighting:
			var previous: float = hp
			var origin: Vector2 = _enemy.global_position - Vector2(0.0, minion.data.body_size.y * 0.5)
			take_damage(max_hp * boss_data().summon_link, _player, true)
			if hp < previous:
				Crest.new().tether(get_parent(), origin, body_rect().get_center(), accent().lightened(0.35)))


## 2페이즈가 시작될 때 설송이 몸을 던져 구름 손을 붙든다. 눈동자가 낮게 내려온다.
func _master_holds_hands() -> void:
	# 설송이 붙든 구름 손이 다음 잔영의 소환 자리를 차지하지 않게 한다.
	_dismiss_summons()
	var master := MasterNpc.new()
	master.name = &"MasterHolding"
	master.holding = true
	get_parent().add_child(master)
	master.global_position = global_position + Vector2(-facing * 60.0, -30.0)


# --- 쓰러짐 ---

func _dismiss_summons() -> void:
	for minion in _alive_summons():
		minion._cancel_windup()
		minion.remove_from_group(Enemy.GROUP)
		minion.queue_free()
	_summons.clear()


func _die(source: Node) -> void:
	var at: Vector2 = global_position + Vector2(0, -data.body_size.y * 0.5)
	_clear_clones(false)
	_clear_props()
	_dismiss_summons()
	super(source)
	Sfx.boss_theme(data.id, 0)
	_unfold(0)
	ScreenFx.flash(self, Color(1, 1, 1, 0.5), 0.5)
	ScreenFx.shake(self, 1.0)
	_slow_finish()
	_burst_chain(get_parent(), at)
	defeated.emit(self)


## 사슬과 군기는 보스와 함께 사라진다
func _clear_props() -> void:
	for chain in _chains:
		if is_instance_valid(chain):
			chain.queue_free()
	_chains.clear()
	if _flag != null and is_instance_valid(_flag) and not _flag.is_dead:
		_flag.queue_free()


## 마지막 일격에 잠깐 세상이 느려진다.
func _slow_finish() -> void:
	GameState.slow_motion(FINISH_SLOW, FINISH_SLOW_TIME)


func _burst_chain(host: Node, at: Vector2) -> void:
	var tint: Color = accent()
	var tree: SceneTree = get_tree()
	var room_ref: WeakRef = weakref(host)
	for i in FINISH_BURSTS:
		var spot: Vector2 = at + Vector2(FxKit.art_rng.randf_range(-30, 30), FxKit.art_rng.randf_range(-30, 20))
		# 마지막 일격 직후 방을 바꿔도 이미 사라진 호스트를 람다가 붙잡지 않는다.
		tree.create_timer(FINISH_BURST_GAP * i, false, false, true).timeout.connect(func() -> void:
			var room := room_ref.get_ref() as Node
			if room == null or room.is_queued_for_deletion() or not room.is_inside_tree():
				return
			FxField.sparks(room, spot, 18, Vector2.UP, 360.0, 200.0, tint)
			FxField.embers(room, spot, 10, 20.0, 60.0, tint)
			FxLight.flash(room, spot, tint, 120.0, 1.6, 0.3))
