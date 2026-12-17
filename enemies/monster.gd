class_name Monster
extends Enemy
## 구역의 일반 적과 정예. MonsterData가 몸과 공격을 정하고, 여기서는 순찰 → 알아챔 → 예고 → 공격 → 빈틈을 돈다.
## 모든 공격은 예고 뒤에 나가고, 몸에 닿아 다치는 것도 공격하는 동안뿐이다. (GDD 3.5: 혈월의 회피 재미가 예고에 달려 있다)

## 처음으로 플레이어를 알아챘다. 정예는 이때 체력 막대를 띄운다.
signal engaged(monster: Monster)
## 큰 공격을 마치고 한동안 틈을 보인다 (하늬의 "지금!" 신호가 듣는다, GDD 3.5)
signal opening(monster: Monster)

enum Phase { IDLE, CHASE, WINDUP, ACTIVE, RECOVER }

## 충돌: GROUND, WALL_PASSABLE, BLOCK_STORY에 막힌다
const BODY_MASK: int = 4 + 8 + 16
const SIGHT_MASK: int = 4 + 16
const FLOOR_PROBE: float = 24.0
const LEDGE_AHEAD: float = 4.0
const SIGHT_INTERVAL: float = 0.2
## 알아챈 뒤 이만큼 멀어지면 잊는다 (알아채는 거리의 배수)
const FORGET_SCALE: float = 1.8
## 알아채는 높이 차이 (알아채는 거리의 배수)
const NOTICE_HEIGHT: float = 0.7
## 나는 적이 플레이어 위에 머무는 높이와 흔들림
const HOVER_HEIGHT: float = 72.0
const HOVER_BOB: float = 7.0
const HOVER_STEER: float = 3.0
const PATROL_PAUSE: float = 0.9
## 첫 공격까지의 숨 고르기. 방에 들어서자마자 맞지 않게 한다.
const FIRST_ATTACK_DELAY: float = 0.6
const PLAYER_HALF: Vector2 = Vector2(12, 40)
const BODY_CENTER: float = 0.5
const POUNCE_TIME_MIN: float = 0.35
const POUNCE_TIME_MAX: float = 0.75
const SPLASH_HOP: float = 230.0
const BLINK_GAP: float = 46.0
const BLINK_FADE: float = 0.18
const CHARGE_STUN: float = 0.5
const DIVE_RETURN: float = 0.6
const ELITE_ORBS: int = 2
const SHOT_LIFT: float = 0.6
const LOB_TIME: float = 0.9
const SLASH_LIFE: float = 0.26
const SLASH_SHADER: Shader = preload("res://characters/fx/shaders/slash.gdshader")
const ATTACK_COLOR: Color = Color(1.0, 0.72, 0.30)
const MARK_LIFT: float = 13.0
const SCENE_PATH: String = "res://enemies/monster.tscn"
const RAIN_HEIGHT: float = 240.0
const RAIN_JITTER: float = 10.0
const RAIN_MARK_WIDTH: float = 18.0
const SUMMON_GAP: float = 40.0
const SUMMON_LIFT: float = 50.0
## 이보다 긴 후딜이면 틈으로 보고 알린다
const OPENING_MIN: float = 0.75
## 겹쳐 오는 파동(SWEEP count) 사이의 박자(초)
const SWEEP_BEAT: float = 0.55
## 끌어당기는 소용돌이가 흩날리는 물보라 간격(초)
const PULL_SPRAY_EVERY: float = 0.12
const Intent = preload("res://enemies/attack_intent.gd")
const Telegraph = preload("res://enemies/attack_telegraph.gd")

@export var data: MonsterData
## 순찰 폭 (처음 자리에서 좌우로 px). 0이면 제자리에 서서 기다린다
@export var patrol: float = 80.0

var facing: int = -1
var phase: Phase = Phase.IDLE
## 지금 쓰는 공격 목록. 보스는 2단계에서 다른 목록으로 바꾼다.
var moves: Array[MonsterMove] = []
## 예고 시간 배율 (보스 2단계는 짧아진다)
var telegraph_scale: float = 1.0
var _move: MonsterMove
var _move_index: int = -1
var _phase_left: float = 0.0
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _home: Vector2
var _drive: Vector2 = Vector2.ZERO
var _target: Vector2
var _sight_left: float = 0.0
var _sees_player: bool = false
var _aware: bool = false
var _hit_done: bool = false
var _patrol_dir: int = -1
var _pause_left: float = 0.0
var _airborne_left: float = 0.0
var _clock: float = randf() * 10.0
var _player: Player
## 쏟아질 자리 (RAIN)
var _spots: PackedVector2Array = PackedVector2Array()
var _summons: Array[Monster] = []
var _spray_left: float = 0.0
var waiting_for_gap: bool = false
var _pending_move: int = -1
var _warnings: Array[Node] = []
var _attack_serial: int = 0
var _beats_left: int = 0
var _opening_pending: bool = false
var _last_wave: GroundWave
var _telegraph: Node2D
var _lob_landing: Vector2


func _ready() -> void:
	if data == null:
		push_warning("MonsterData가 없는 적: %s" % name)
		data = MonsterData.new()
	max_hp = data.max_hp
	super()
	if _already_defeated():
		queue_free()
		return
	collision_mask = BODY_MASK
	_fit_body()
	(_visual as MonsterVisual).setup(data)
	_telegraph = Telegraph.new()
	add_child(_telegraph)
	use_moves(data.moves)
	_home = global_position
	_patrol_dir = facing
	_face(facing)


## 정예는 한 번 쓰러뜨리면 세이브에 남아 다시 나오지 않는다.
## 공격 목록을 바꾼다. 쿨타임은 모두 처음부터 다시 잰다.
func use_moves(list: Array[MonsterMove]) -> void:
	_pending_move = -1
	waiting_for_gap = false
	moves = list
	_cooldowns.resize(moves.size())
	_cooldowns.fill(FIRST_ATTACK_DELAY)


func _already_defeated() -> bool:
	return data.elite and SaveManager.data != null and elite_key() in SaveManager.data.bosses_defeated


func elite_key() -> String:
	var room: Room = _room()
	return "elite:%s/%s" % [room.room_id() if room != null else "", name]


func _room() -> Room:
	var node: Node = get_parent()
	while node != null and not node is Room:
		node = node.get_parent()
	return node as Room


func _fit_body() -> void:
	var shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		return
	var rect := RectangleShape2D.new()
	rect.size = data.body_size
	shape.shape = rect
	shape.position = Vector2(0.0, -data.body_size.y * 0.5)
	# 표식과 디버프 문양은 머리 위에 뜬다
	mark.position = Vector2(0.0, -data.body_size.y - MARK_LIFT)
	debuff.position = Vector2(0.0, -data.body_size.y - MARK_LIFT - 1.0)


## 몸이 닮아도 먼저 닿는 옷감과 갑주, 바위와 청동 종의 반응을 나눈다.
func impact_material() -> StringName:
	if data == null:
		return super()
	match data.id:
		&"paper_charm": return &"paper"
		&"sprout", &"crossbowman": return &"wood"
		&"stone_guard", &"temple_guardian", &"deep_crab", &"rock_crab", &"river_turtle":
			return &"stone"
		&"water_serpent", &"water_slime", &"cheongyeon", &"jellyfish", &"leech":
			return &"water"
		&"boar", &"boar_king", &"corrupt_boar", &"mist_wolf", &"war_hound", &"gale_beast", &"toad", &"crow", &"hawk", &"cliff_vulture":
			return &"flesh"
		&"bell_ghost", &"hanbaek", &"cheongwan", &"yeommu", &"shield_guard", &"spearman", &"iron_archer", &"cannoneer", &"mace_captain", &"rift_knight", &"rift_twin", &"shadow_general":
			return &"metal"
		&"bamboo_ghost", &"wind_lord", &"ghost_monk", &"shadow_blade", &"lantern_monk", &"mukseol", &"sorang":
			return &"cloth"
		_:
			return &"spirit"


func _knockback_scale() -> float:
	return super() * data.knock_scale


# --- 한 프레임 ---

func _move_body(delta: float) -> void:
	_clock += delta
	if is_dead:
		velocity.y += GRAVITY * delta
		velocity.x = knock
		move_and_slide()
		return
	if is_bound():
		_cancel_windup()
		_drive = Vector2.ZERO
	else:
		_think(delta)
	_apply_motion(delta)
	move_and_slide()
	_check_contact()
	if _telegraph.visible:
		_telegraph.queue_redraw()
	_update_visual()


func _apply_motion(delta: float) -> void:
	if data.flying:
		velocity = _drive + Vector2(knock, 0.0)
		return
	velocity.x = _drive.x + knock
	velocity.y += GRAVITY * delta


func _think(delta: float) -> void:
	for i in _cooldowns.size():
		_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_update_sight(delta)
	match phase:
		Phase.IDLE: _idle(delta)
		Phase.CHASE: _chase(delta)
		Phase.WINDUP: _windup(delta)
		Phase.ACTIVE: _act(delta)
		Phase.RECOVER: _recover(delta)


func _update_sight(delta: float) -> void:
	_sight_left -= delta
	if _sight_left > 0.0:
		return
	_sight_left = SIGHT_INTERVAL
	_sees_player = _player_alive() and _clear_line(eye(), player_center())


func _player_alive() -> bool:
	return is_instance_valid(_player) and _player.health > 0


# --- 순찰과 쫓기 ---

func _idle(delta: float) -> void:
	if _notices_player():
		_become_aware()
		return
	if data.flying:
		_hover_toward(_home + Vector2(sin(_clock * 0.6) * patrol, 0.0), data.walk_speed)
		return
	if patrol <= 0.0:
		_drive.x = 0.0
		return
	_patrol(delta)


func _patrol(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		_drive.x = 0.0
		return
	var off: float = global_position.x - _home.x
	if (off > patrol and _patrol_dir > 0) or (off < -patrol and _patrol_dir < 0) or _blocked(_patrol_dir):
		_patrol_dir = -_patrol_dir
		_pause_left = PATROL_PAUSE
		_drive.x = 0.0
		return
	_face(_patrol_dir)
	_drive.x = _patrol_dir * data.walk_speed


func _notices_player() -> bool:
	if not _player_alive() or not _sees_player:
		return false
	var offset: Vector2 = _player.global_position - global_position
	return absf(offset.x) <= data.detect_range and absf(offset.y) <= data.detect_range * NOTICE_HEIGHT


func _become_aware() -> void:
	phase = Phase.CHASE
	if _aware:
		return
	_aware = true
	engaged.emit(self)
	if data.elite:
		BossBar.track(self, data.display_name)


func _chase(delta: float) -> void:
	if not _player_alive() or global_position.distance_to(_player.global_position) > data.detect_range * FORGET_SCALE:
		_pending_move = -1
		waiting_for_gap = false
		phase = Phase.IDLE
		_home = global_position
		return
	_face_player()
	var pick: int = _pending_move if waiting_for_gap and _in_range(_pending_move, global_position.distance_to(_player.global_position)) else _pick_move()
	waiting_for_gap = false
	if pick >= 0:
		if Intent.conflicts(self, moves[pick]):
			_pending_move = pick
			waiting_for_gap = true
			_drive = Vector2.ZERO
			return
		_start_windup(pick)
		return
	_approach(delta)


func _approach(_delta: float) -> void:
	var offset: Vector2 = _player.global_position - global_position
	if data.flying:
		var side: float = -signf(offset.x) if absf(offset.x) > 1.0 else 1.0
		var spot: Vector2 = _player.global_position + Vector2(side * data.keep_distance, -_hover_height() + sin(_clock * 2.0) * HOVER_BOB)
		_hover_toward(spot, data.chase_speed)
		return
	var gap: float = absf(offset.x)
	var want: int = 0
	if gap > data.keep_distance + 6.0:
		want = int(signf(offset.x))
	elif gap < data.keep_distance * 0.5 and data.keep_distance > 60.0:
		want = -int(signf(offset.x))
	if want != 0 and _blocked(want):
		want = 0
	_drive.x = want * data.chase_speed


## 날짐승이 플레이어 위에 떠 있는 높이. 보스는 단계마다 바꾼다.
func _hover_height() -> float:
	return HOVER_HEIGHT


func _hover_toward(spot: Vector2, speed: float) -> void:
	var desired: Vector2 = (spot - global_position).limit_length(speed)
	_drive = _drive.lerp(desired, minf(HOVER_STEER * get_physics_process_delta_time(), 1.0))


## 쓸 수 있는 공격 가운데 거리가 맞는 것을 무게대로 하나 고른다. 없으면 -1.
func _pick_move() -> int:
	var distance: float = global_position.distance_to(_player.global_position)
	var total: float = 0.0
	var ready: Array[int] = []
	for i in moves.size():
		var move: MonsterMove = moves[i]
		if _in_range(i, distance):
			ready.append(i)
			total += move.weight
	var roll: float = randf() * total
	for i in ready:
		roll -= moves[i].weight
		if roll <= 0.0:
			return i
	return -1


func _in_range(index: int, distance: float) -> bool:
	var move: MonsterMove = moves[index]
	return move.weight > 0.0 and _cooldowns[index] <= 0.0 and distance >= move.range_min and distance <= move.range_max and _can_use(move)


## 땅에 붙은 근접 공격은 높이가 크게 다르면 쓰지 않는다. 멀리서 쏘는 공격은 보여야 쓴다.
func _can_use(move: MonsterMove) -> bool:
	var dy: float = absf(_player.global_position.y - global_position.y)
	match move.kind:
		MonsterMove.Kind.SLASH, MonsterMove.Kind.THRUST, MonsterMove.Kind.CHARGE, MonsterMove.Kind.SLAM:
			return data.flying or dy <= move.reach.y + 8.0
		MonsterMove.Kind.SHOOT, MonsterMove.Kind.RING, MonsterMove.Kind.LOB, MonsterMove.Kind.DIVE:
			return _sees_player
	return true


# --- 예고 ---

func _start_windup(index: int) -> void:
	_attack_serial += 1
	_pending_move = -1
	waiting_for_gap = false
	_opening_pending = false
	_last_wave = null
	_beats_left = 0
	_move_index = index
	_move = moves[index]
	phase = Phase.WINDUP
	_phase_left = _move.telegraph * telegraph_scale
	_drive = Vector2.ZERO
	_hit_done = false
	_target = _player.global_position
	_telegraph.show()
	_telegraph.queue_redraw()
	if _move.kind != MonsterMove.Kind.COLLAPSE:
		Telegraph.sound(_move.kind, data.art)
	_on_windup_start()


## 떨어질 자리, 솟을 자리처럼 미리 보여 줄 것이 있으면 예고와 함께 보여 준다.
func _on_windup_start() -> void:
	match _move.kind:
		MonsterMove.Kind.LOB:
			_lob_landing = find_floor(self, _target + Vector2(0, -8))
		MonsterMove.Kind.BLINK:
			_target = blink_destination()
		MonsterMove.Kind.SWEEP:
			if data.flying:
				_target = find_floor(self, global_position)
		MonsterMove.Kind.ERUPT:
			_target = find_floor(self, _player.global_position + Vector2(0, -8))
			_mark_erupt()
		MonsterMove.Kind.CHARGE:
			FxField.mist(get_parent(), global_position + Vector2(-facing * 8.0, -3.0), 4, 6.0, 30.0, Color(0.7, 0.65, 0.6, 0.5), 0.5, 9.0)
		MonsterMove.Kind.RAIN:
			_mark_rain()
		MonsterMove.Kind.COLLAPSE:
			_warnings.append(RedWarning.play(self, _phase_left))
		MonsterMove.Kind.BEAM:
			_warnings.append(EnemyBeam.spawn(get_parent(), muzzle(), facing, _move.reach, _phase_left, _move.active, self, tuning.ENEMY_ATTACK_DAMAGE, accent()))


func _windup(delta: float) -> void:
	_phase_left -= delta
	_visual.set_warning(1.0 - _phase_left / maxf(_move.telegraph * telegraph_scale, 0.01))
	if not _move.kind in [MonsterMove.Kind.DIVE, MonsterMove.Kind.CHARGE, MonsterMove.Kind.BEAM]:
		_face_player()
		if _move.kind == MonsterMove.Kind.BLINK:
			_target = blink_destination()
		elif _move.kind == MonsterMove.Kind.SWEEP and data.flying:
			_target = find_floor(self, global_position)
		elif _move.kind != MonsterMove.Kind.ERUPT:
			_target = _player.global_position
			if _move.kind == MonsterMove.Kind.LOB:
				_lob_landing = find_floor(self, _target + Vector2(0, -8))
	if data.flying:
		_drive = _drive.lerp(Vector2(0.0, -20.0), minf(delta * 4.0, 1.0))
	if _phase_left <= 0.0:
		_begin_active()


func _cancel_windup() -> void:
	# 2단계 전환과 속박이 예고를 지우면, 따로 생성한 기둥·줄기와 다음 종 박자도 함께 취소한다.
	_attack_serial += 1
	_beats_left = 0
	_opening_pending = false
	_telegraph.hide()
	for warning in _warnings:
		if is_instance_valid(warning):
			warning.set_physics_process(false)
			warning.queue_free()
	_warnings.clear()
	if phase != Phase.WINDUP:
		return
	phase = Phase.CHASE
	_visual.set_warning(0.0)


# --- 공격 ---

func _begin_active() -> void:
	_telegraph.visible = _move.kind in [MonsterMove.Kind.PULL, MonsterMove.Kind.DIVE, MonsterMove.Kind.CHARGE, MonsterMove.Kind.THRUST, MonsterMove.Kind.POUNCE, MonsterMove.Kind.SPLASH]
	phase = Phase.ACTIVE
	_phase_left = _move.active
	_cooldowns[_move_index] = _move.cooldown
	_visual.strike()
	Sfx.play(_move.sound)
	match _move.kind:
		MonsterMove.Kind.SLASH: _do_slash()
		MonsterMove.Kind.THRUST: _drive.x = facing * _move.speed
		MonsterMove.Kind.CHARGE: _drive.x = facing * _move.speed
		MonsterMove.Kind.POUNCE: _do_pounce()
		MonsterMove.Kind.DIVE: _drive = (_target + Vector2(0, -16) - global_position).normalized() * _move.speed
		MonsterMove.Kind.SHOOT: _do_shoot()
		MonsterMove.Kind.RING: _do_ring()
		MonsterMove.Kind.LOB: _do_lob()
		MonsterMove.Kind.SLAM: _do_slam()
		MonsterMove.Kind.BLINK: _do_blink()
		MonsterMove.Kind.SPLASH:
			velocity.y = -SPLASH_HOP
			_airborne_left = 0.1
		MonsterMove.Kind.RAIN: _do_rain()
		MonsterMove.Kind.SUMMON: _do_summon()
		MonsterMove.Kind.COLLAPSE: _do_collapse()
		MonsterMove.Kind.SWEEP: _do_sweep()
		MonsterMove.Kind.MIRAGE: _do_mirage()
		MonsterMove.Kind.PULL: _spray_left = 0.0
	_warnings.clear()


func _act(delta: float) -> void:
	_phase_left -= delta
	_airborne_left = maxf(_airborne_left - delta, 0.0)
	match _move.kind:
		MonsterMove.Kind.THRUST:
			_drive.x = move_toward(_drive.x, 0.0, _move.speed * 3.0 * delta)
			_strike_box()
		MonsterMove.Kind.CHARGE:
			if _blocked(facing):
				_crash()
				return
		MonsterMove.Kind.POUNCE, MonsterMove.Kind.SPLASH:
			if _airborne_left <= 0.0 and is_on_floor():
				_land()
				return
			_phase_left = maxf(_phase_left, 0.05)
		MonsterMove.Kind.DIVE:
			if is_on_floor() or is_on_wall() or is_on_ceiling():
				_phase_left = 0.0
		MonsterMove.Kind.PULL:
			_pull(delta)
	if _phase_left <= 0.0:
		_end_active()


func _end_active() -> void:
	_telegraph.hide()
	phase = Phase.RECOVER
	_phase_left = _move.recover
	_opening_pending = _move.recover >= OPENING_MIN and _move.follow < 0
	_try_opening()
	if _move.kind == MonsterMove.Kind.DIVE:
		_drive = Vector2(0.0, -data.chase_speed)
		_phase_left = maxf(_phase_left, DIVE_RETURN)
	elif not data.flying:
		_drive.x = 0.0
	if _move.follow >= 0 and _move.follow < moves.size() and _player_alive():
		_start_windup(_move.follow)


func _recover(delta: float) -> void:
	_phase_left -= delta
	_try_opening()
	if data.flying:
		_drive = _drive.lerp(Vector2.ZERO, minf(delta * 2.0, 1.0))
	else:
		_drive.x = 0.0
	if _phase_left <= 0.0:
		phase = Phase.CHASE


## 두 번째 파동이 아직 나오지 않았거나 단풍 앞으로 다가오면 "지금!"은 이르다.
func _try_opening() -> void:
	if not _opening_pending or _phase_left <= 0.0 or _beats_left > 0 or not _player_alive():
		return
	if is_instance_valid(_last_wave) and not _last_wave._hit_done:
		var clearance: float = PLAYER_HALF.x + GroundWave.HALF_WIDTH
		if (_last_wave.global_position.x - _player.global_position.x) * _last_wave.direction < clearance:
			return
	if is_boss and Intent.incoming(self, player_rect(), Vector2(0.0, _phase_left), true):
		return
	_opening_pending = false
	opening.emit(self)


## 돌진하다 벽이나 낭떠러지 끝에서 멈춰 휘청인다. 반격할 틈이 조금 더 생긴다.
func _crash() -> void:
	_drive.x = 0.0
	ScreenFx.shake(self, 0.2)
	FxField.mist(get_parent(), global_position + Vector2(facing * data.body_size.x * 0.5, -10.0), 6, 8.0, 50.0, Color(0.75, 0.7, 0.65, 0.5), 0.6, 10.0)
	_end_active()
	_phase_left += CHARGE_STUN


## 내려앉는 순간 땅울림과 흙먼지. SPLASH는 물방울을 흩뿌린다.
func _land() -> void:
	_drive.x = 0.0
	Sfx.play(&"mon_land")
	FxField.mist(get_parent(), global_position + Vector2(0, -3), 6, 10.0, 60.0, Color(0.75, 0.72, 0.68, 0.45), 0.5, 10.0)
	if _move.kind == MonsterMove.Kind.SPLASH:
		_spray(_move.count)
	elif _move.count > 0:
		_send_waves()
	_end_active()


# --- 공격별 동작 ---

func _do_slash() -> void:
	_play_slash()
	_strike_box()


func _strike_box() -> void:
	if _hit_done or not _player_alive():
		return
	if attack_rect().intersects(player_rect()):
		_hurt_player()


## 근접 예고와 실제 판정, 전투 디버그에서 같은 월드 좌표를 쓴다.
func attack_rect() -> Rect2:
	if is_dead or _move == null or phase not in [Phase.WINDUP, Phase.ACTIVE]:
		return Rect2()
	match _move.kind:
		MonsterMove.Kind.SLASH, MonsterMove.Kind.SLAM, MonsterMove.Kind.THRUST:
			return Rect2(global_position + Vector2(0.0 if facing > 0 else -_move.reach.x, -_move.reach.y), _move.reach)
		MonsterMove.Kind.CHARGE, MonsterMove.Kind.DIVE, MonsterMove.Kind.POUNCE, MonsterMove.Kind.SPLASH, MonsterMove.Kind.PULL:
			return body_rect().grow(2.0)
	return Rect2()


## 도약 그림과 실제 발 구름이 같은 수평 제한·시간·고도 함수를 쓴다.
func pounce_plan() -> Vector3:
	var dx: float = clampf(_target.x - global_position.x, -_move.speed, _move.speed)
	var airtime: float = clampf(absf(dx) / maxf(_move.speed, 1.0) * 1.2, POUNCE_TIME_MIN, POUNCE_TIME_MAX)
	var rise: float = minf(_target.y - global_position.y, 0.0)
	return Vector3(dx / airtime, (rise - 0.5 * GRAVITY * airtime * airtime) / airtime, airtime)


func _do_pounce() -> void:
	var plan: Vector3 = pounce_plan()
	velocity.y = plan.y
	_drive.x = plan.x
	_airborne_left = 0.1


func _do_shoot() -> void:
	var from: Vector2 = muzzle()
	var aim: Vector2 = (player_center() - from).normalized()
	for i in _move.count:
		var k: float = 0.0 if _move.count == 1 else (float(i) / (_move.count - 1) - 0.5)
		_fire(from, aim.rotated(deg_to_rad(_move.spread) * k) * _move.speed, 0.0)


func _do_ring() -> void:
	var from: Vector2 = global_position + Vector2(0, -data.body_size.y * BODY_CENTER)
	var turn: float = randf() * TAU
	for i in _move.count:
		_fire(from, Vector2.from_angle(turn + TAU * i / _move.count) * _move.speed, 0.0)


## 떨어질 자리를 땅에 표시하고, 그 자리에 닿도록 포물선으로 던진다.
func _do_lob() -> void:
	var land: Vector2 = find_floor(self, _target + Vector2(0, -8))
	var from: Vector2 = muzzle()
	var gravity: float = GRAVITY * 0.8
	var velocity_needed := Vector2((land.x - from.x) / LOB_TIME, (land.y - from.y - 0.5 * gravity * LOB_TIME * LOB_TIME) / LOB_TIME)
	var shot: EnemyProjectile = _fire(from, velocity_needed, gravity)
	shot.burst_radius = _move.reach.x
	GroundBurst.spawn(get_parent(), land, LOB_TIME, _move.reach.x * 2.0, 0.0, self, 0, accent()).follow_shot(shot)


func _do_slam() -> void:
	_play_impact()
	_strike_box()
	_send_waves()


func _send_waves() -> void:
	for side: int in [-1, 1]:
		for i in maxi(_move.count, 1):
			var wave := GroundWave.spawn(get_parent(), global_position + Vector2(side * (data.body_size.x * 0.5 + i * 18.0), 0.0), side, _move.speed, self, tuning.ENEMY_ATTACK_DAMAGE, accent())
			if i == 0 and side == facing:
				_last_wave = wave


## 플레이어 뒤로 사라졌다 나타난다. 나타난 자리에서 바로 이어지는 공격의 예고가 시작된다.
func _do_blink() -> void:
	var spot: Vector2 = _target if _move.kind == MonsterMove.Kind.BLINK else blink_destination()
	FxField.ink(get_parent(), eye(), 10, Vector2.UP, 160.0, 90.0, Color(accent(), 0.8))
	(_visual as MonsterVisual).flicker(BLINK_FADE)
	global_position = spot
	FxField.ink(get_parent(), eye(), 10, Vector2.DOWN, 160.0, 90.0, Color(accent(), 0.8))
	_face_player()


func blink_destination() -> Vector2:
	var behind: float = -float(_player.facing) * BLINK_GAP
	var spot: Vector2 = _player.global_position + Vector2(behind, 0.0)
	if data.flying:
		spot.y -= HOVER_HEIGHT * 0.6
	elif not _clear_line(spot + Vector2(0, -20), _player.global_position + Vector2(0, -20)):
		spot = _player.global_position + Vector2(-behind, 0.0)
	return spot if data.flying else find_floor(self, spot + Vector2(0, -24))


## 예고한 자리에서 솟구친다. count가 여럿이면 옆으로 이어 솟는다.
## 솟을 자리를 예고 동안 땅에 보여 주고, 예고가 끝나면 그 자리에서 솟는다. (GDD 3.5: 모든 공격에 예고가 있다)
func _mark_erupt() -> void:
	for i in maxi(_move.count, 1):
		var offset: float = (i - (maxi(_move.count, 1) - 1) * 0.5) * _move.reach.x * 1.4
		_warnings.append(GroundBurst.spawn(get_parent(), _target + Vector2(offset, 0.0), _phase_left, _move.reach.x, _move.reach.y, self, tuning.ENEMY_ATTACK_DAMAGE, accent()))


func _spray(count: int) -> void:
	for i in count:
		var angle: float = lerpf(-PI * 0.85, -PI * 0.15, float(i) / maxf(count - 1, 1))
		_fire(global_position + Vector2(0, -10), Vector2.from_angle(angle) * _move.speed, GRAVITY * 0.7)


## 떨어질 자리들을 땅에 표시한다. 표시는 쏟아진 것이 땅에 닿을 무렵 사라진다.
func _mark_rain() -> void:
	_spots.clear()
	var count: int = maxi(_move.count, 1)
	var fall_time: float = RAIN_HEIGHT / maxf(_move.speed, 1.0)
	for i in count:
		var k: float = 0.0 if count == 1 else float(i) / (count - 1) - 0.5
		var x: float = _player.global_position.x + k * _move.reach.x + randf_range(-RAIN_JITTER, RAIN_JITTER)
		var spot: Vector2 = find_floor(self, Vector2(x, _player.global_position.y - 40.0))
		_spots.append(spot)
		var marker := GroundBurst.spawn(get_parent(), spot, _phase_left + fall_time, RAIN_MARK_WIDTH, 0.0, self, 0, accent())
		marker.rain_height = spot.y - _rain_origin(spot).y
		_warnings.append(marker)


func _rain_origin(spot: Vector2) -> Vector2:
	var top: Vector2 = spot + Vector2(0, -RAIN_HEIGHT)
	var ceiling: Dictionary = _ray(spot + Vector2(0, -8), top, SIGHT_MASK)
	return top if ceiling.is_empty() else (ceiling["position"] as Vector2) + Vector2(0, 8)


func _do_rain() -> void:
	for i in _spots.size():
		var spot := _spots[i]
		var top: Vector2 = _rain_origin(spot)
		var shot: EnemyProjectile = _fire(top, Vector2(0, _move.speed), 0.0)
		shot.velocity = Vector2(0, _move.speed)
		if i < _warnings.size() and is_instance_valid(_warnings[i]) and _warnings[i] is GroundBurst:
			(_warnings[i] as GroundBurst).follow_shot(shot)


## 아직 살아 있는 부하. 사라진 부하는 타입 있는 람다에 넘기면 오류가 나므로 하나씩 살핀다.
func _alive_summons() -> Array[Monster]:
	var alive: Array[Monster] = []
	for i in _summons.size():
		var minion: Variant = _summons[i]
		if is_instance_valid(minion) and not (minion as Monster).is_dead:
			alive.append(minion)
	return alive


## 부하를 불러낸다. 이미 불러낸 부하가 살아 있으면 그만큼 덜 부른다.
func _do_summon() -> void:
	if _move.summon == null:
		return
	_summons = _alive_summons()
	var scene: PackedScene = load(SCENE_PATH)
	for i in maxi(_move.count - _summons.size(), 0):
		var minion := scene.instantiate() as Monster
		minion.data = _move.summon
		minion.patrol = 30.0
		var side: float = -1.0 if i % 2 == 0 else 1.0
		minion.position = global_position + Vector2(side * (SUMMON_GAP + i * 12.0), -(SUMMON_LIFT if _move.summon.flying else 0.0))
		get_parent().add_child(minion)
		FxField.ink(get_parent(), minion.global_position + Vector2(0, -16), 14, Vector2.UP, 180.0, 110.0, Color(accent(), 0.85))
		_summons.append(minion)
		_on_summoned(minion)


## 부하를 불러낸 뒤. 보스가 부하와 이어지는 규칙을 건다.
func _on_summoned(_minion: Monster) -> void:
	pass


## 붉은 경고가 끝나면 어디에 있든 맞는다. 혈월 F로도 막을 수 없다. (GDD 3.5)
func _do_collapse() -> void:
	ScreenFx.flash(self, Color(1.0, 0.1, 0.12, 0.45), 0.5)
	ScreenFx.shake(self, 0.9)
	Sfx.play(&"boss_down", 0.7)
	if _player_alive():
		FxField.sparks(get_parent(), _player.global_position + Vector2(0, -60), 24, Vector2.DOWN, 50.0, 260.0, accent())
		_player.take_hit(self, tuning.ENEMY_ATTACK_DAMAGE, true)
		_hit_done = true


## 양옆으로 큰 파동을 보낸다. count가 여럿이면 박자(SWEEP_BEAT)를 두고 겹쳐 보내 그 사이에 틈이 생긴다.
func _do_sweep() -> void:
	var feet: Vector2 = find_floor(self, global_position) if data.flying else global_position
	var move: MonsterMove = _move
	var serial: int = _attack_serial
	_beats_left = maxi(move.count - 1, 0)
	for beat in maxi(move.count, 1):
		if beat == 0:
			_send_sweep(feet, move)
			continue
		get_tree().create_timer(SWEEP_BEAT * beat, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and not is_dead and serial == _attack_serial:
				_beats_left -= 1
				Sfx.play(move.sound)
				_send_sweep(feet, move))


## 파동은 이 공격을 쓰는 거리 끝까지 번진다 (멀리서 울린 종소리가 단풍에게 닿지 않으면 공략할 박자가 없다)
func _send_sweep(feet: Vector2, move: MonsterMove) -> void:
	if data.art in [&"bell", &"eye"]:
		Sfx.play(&"bell")
	for side: int in [-1, 1]:
		var wave: GroundWave = GroundWave.spawn(get_parent(), feet + Vector2(side * data.body_size.x * 0.5, 0.0), side, move.speed, self, tuning.ENEMY_ATTACK_DAMAGE, accent())
		wave.height = move.reach.y
		wave.reach_out(move.range_max)
		if side == facing:
			_last_wave = wave


## 안개로 흩어져 다른 자리에 나타난다. 분신은 보스가 맡고, 보통 적은 순간이동만 한다.
func _do_mirage() -> void:
	_do_blink()


## 몸 쪽으로 끌어당긴다. 닿는 거리 안에 있으면 몸 쪽으로 밀려 들어간다.
func _pull(delta: float) -> void:
	_spray_left -= delta
	if _spray_left <= 0.0:
		_spray_left = PULL_SPRAY_EVERY
		var feet: Vector2 = find_floor(self, global_position) if data.flying else global_position
		FxField.mist(get_parent(), feet + Vector2(FxKit.art_rng.randf_range(-_move.reach.x, _move.reach.x) * 0.5, -6.0), 3, 20.0, 40.0, Color(accent(), 0.5), 0.5, 8.0)
	if not _player_alive():
		return
	var offset: float = global_position.x - _player.global_position.x
	if absf(offset) > _move.reach.x or absf(offset) < data.body_size.x * 0.4:
		return
	_player.drag(Vector2(signf(offset) * _move.speed * delta, 0.0))


func _fire(from: Vector2, speed_vector: Vector2, gravity: float) -> EnemyProjectile:
	var shot: EnemyProjectile = EnemyProjectile.spawn(get_parent(), from, speed_vector, self)
	shot.fall_gravity = gravity
	shot.damage = tuning.ENEMY_ATTACK_DAMAGE
	shot.tint = accent()
	if _move != null:
		shot.pattern = _move.kind
	return shot


# --- 맞히기 ---

## 돌진, 뛰어듦, 내리꽂기, 찌르기를 하는 동안에는 몸에 닿아도 맞는다.
func _check_contact() -> void:
	if phase != Phase.ACTIVE or _hit_done or not _player_alive():
		return
	match _move.kind:
		MonsterMove.Kind.CHARGE, MonsterMove.Kind.POUNCE, MonsterMove.Kind.DIVE, MonsterMove.Kind.THRUST, MonsterMove.Kind.SPLASH, MonsterMove.Kind.PULL:
			if body_rect().grow(2.0).intersects(player_rect()):
				_hurt_player()


## 보스의 내려찍기 직격만 강공격이다. 파동과 일반 적의 내려찍기는 일반 피해다.
func direct_damage(move: MonsterMove) -> int:
	return tuning.BOSS_HEAVY_DAMAGE if is_boss and move.kind == MonsterMove.Kind.SLAM else tuning.ENEMY_ATTACK_DAMAGE


func _hurt_player() -> void:
	_hit_done = true
	_player.take_hit(self, direct_damage(_move))


func body_rect() -> Rect2:
	return Rect2(global_position + Vector2(-data.body_size.x * 0.5, -data.body_size.y), data.body_size)


func player_rect() -> Rect2:
	return Rect2(_player.global_position + Vector2(-PLAYER_HALF.x, -PLAYER_HALF.y), Vector2(PLAYER_HALF.x * 2.0, PLAYER_HALF.y))


func player_center() -> Vector2:
	return _player.global_position + Vector2(0, -PLAYER_HALF.y * 0.5)


func eye() -> Vector2:
	return global_position + Vector2(facing * data.body_size.x * 0.3, -data.body_size.y * 0.75)


func muzzle() -> Vector2:
	return global_position + Vector2(facing * data.body_size.x * 0.6, -data.body_size.y * SHOT_LIFT)


func accent() -> Color:
	return data.palette[3] if data.palette.size() > 3 else ATTACK_COLOR


# --- 땅과 시야 ---

## 앞이 벽이거나 발밑이 끊겼으면 true. 순찰과 돌진이 낭떠러지로 떨어지지 않게 한다.
func _blocked(direction: int) -> bool:
	if data.flying:
		return false
	if is_on_wall() and signf(get_wall_normal().x) == -signf(direction):
		return true
	var ahead: float = global_position.x + direction * (data.body_size.x * 0.5 + LEDGE_AHEAD)
	var from := Vector2(ahead, global_position.y - 4.0)
	return not is_on_floor() or _ray(from, from + Vector2(0, FLOOR_PROBE), BODY_MASK).is_empty()


func _clear_line(from: Vector2, to: Vector2) -> bool:
	return _ray(from, to, SIGHT_MASK).is_empty()


func _ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	return get_world_2d().direct_space_state.intersect_ray(query)


## from 바로 아래의 땅 위 한 점. 땅이 없으면 from 그대로다.
static func find_floor(from_node: Node2D, from: Vector2, depth: float = 480.0) -> Vector2:
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), BODY_MASK)
	var hit: Dictionary = from_node.get_world_2d().direct_space_state.intersect_ray(query)
	return hit["position"] if not hit.is_empty() else from


# --- 보이는 것 ---

func _face_player() -> void:
	if _player != null:
		_face(1 if _player.global_position.x >= global_position.x else -1)


func _face(direction: int) -> void:
	facing = direction if direction != 0 else facing
	_visual.scale = Vector2(facing * data.art_scale, data.art_scale)


func _update_visual() -> void:
	var visual := _visual as MonsterVisual
	visual.motion = velocity
	visual.grounded = data.flying or is_on_floor()
	visual.phase = phase
	visual.move_kind = _move.kind if _move != null else -1
	visual.attack_index = _move_index
	visual.pending_beat = _beats_left > 0


func _play_slash() -> void:
	var radii: Vector2 = Vector2(_move.reach.x, _move.reach.y * 0.6)
	var params: Dictionary = DashEffect.palette(ATTACK_COLOR.lerp(accent(), 0.35))
	params.merge({&"radii": radii, &"thickness": 12.0, &"sweep_end": 0.15, &"angle_from": -2.3, &"angle_to": 0.7})
	var center: Vector2 = global_position + Vector2(facing * 4.0, -data.body_size.y * BODY_CENTER)
	var quad: FxQuad = FxQuad.spawn(get_parent(), SLASH_SHADER, center, (radii + Vector2.ONE * 20.0) * 2.0, SLASH_LIFE, params)
	quad.scale.x = facing


func _play_impact() -> void:
	ScreenFx.shake(self, 0.35)
	FxField.mist(get_parent(), global_position + Vector2(facing * 12.0, -4.0), 8, 14.0, 70.0, Color(0.78, 0.74, 0.70, 0.5), 0.6, 12.0)
	FxField.shards(get_parent(), global_position + Vector2(facing * 12.0, -2.0), 8, 150.0, data.palette[2] if data.palette.size() > 2 else Color.GRAY, 0.55, Vector2.UP, 70.0)


# --- 쓰러짐 ---

## 몸집에 맞춘 먹 자국. 날짐승은 떨어진 자리에 작게 남는다.
func _stain_size() -> float:
	return clampf(data.body_size.x * 0.55, 8.0, 40.0)


func _die(source: Node) -> void:
	_cancel_windup()
	_visual.set_warning(0.0)
	super(source)
	_drop_loot()
	Quests.on_kill(data.id)
	if data.elite:
		_record_elite()
		for i in ELITE_ORBS:
			HealthOrb.spawn(get_parent(), global_position + Vector2((i - 0.5) * 16.0, -data.body_size.y * 0.5))
	elif randf() < tuning.HEALTH_ORB_CHANCE * (1.0 + Loadout.bonus(&"orb_chance")):
		HealthOrb.spawn(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5))


## 엽전은 늘 떨어지고, 중간 보스는 영석과 부적도 준다. 세이브 없는 시험 장면에서는 아무것도 떨어지지 않는다.
func _drop_loot() -> void:
	if SaveManager.data == null:
		return
	var coins: int = roundi(Loadout.coins_for(data) * (1.0 + Loadout.bonus(&"coin")))
	CoinDrop.scatter(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), coins)
	Loadout.add_stones(data.reward_stones)
	Loadout.give_charm(data.reward_charm)


func _record_elite() -> void:
	if SaveManager.data == null:
		return
	SaveManager.data.defeat_boss(elite_key())
	SaveManager.save()
