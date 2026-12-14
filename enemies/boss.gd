class_name Boss
extends Monster
## 구역의 주인. 싸움이 시작되기 전에는 기다리고, 체력이 절반 아래로 내려가면 울부짖고 2단계 공격으로 바뀐다.
## 폭발성 피해 상한, 속박 무효, 밀려나지 않음은 Enemy.is_boss가 맡는다. (GDD 3.5)

## 쓰러졌다. 싸움터가 문을 열고 보상을 준다.
signal defeated(boss: Boss)

const INTRO_TIME: float = 1.8
const STAGE_SHIFT_TIME: float = 1.6
## 쓰러지는 순간 잠깐 느려지는 시간 (실제 초)과 빠르기
const FINISH_SLOW: float = 0.3
const FINISH_SLOW_TIME: float = 0.9
const FINISH_BURSTS: int = 6
const FINISH_BURST_GAP: float = 0.18

var fighting: bool = false
var stage: int = 1
var _intro_left: float = 0.0


func _ready() -> void:
	is_boss = true
	super()


func boss_data() -> BossData:
	return data as BossData


## 싸움터에 들어서면 싸움터가 부른다. 이름이 뜨고 울부짖은 뒤 공격을 시작한다.
func start_fight() -> void:
	if fighting or is_dead:
		return
	fighting = true
	_intro_left = INTRO_TIME
	Sfx.play(&"boss_roar")
	ScreenFx.shake(self, 0.5)
	BossTitle.play(self, data.display_name, boss_data().title if boss_data() != null else "")
	_become_aware()


func _notices_player() -> bool:
	return fighting


func _think(delta: float) -> void:
	if not fighting:
		_drive = Vector2.ZERO
		_face_player_if_known()
		return
	if _intro_left > 0.0:
		_intro_left -= delta
		_drive = Vector2.ZERO
		_visual.set_warning(0.0)
		return
	super(delta)


func _face_player_if_known() -> void:
	_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_face_player()


func take_damage(amount: float, source: Node = null, is_bonus: bool = false) -> void:
	super(amount, source, is_bonus)
	if stage == 1 and not is_dead and boss_data() != null and hp <= max_hp * boss_data().phase2_ratio:
		_enter_stage_two()


## 2단계: 하던 공격을 멈추고 울부짖은 뒤 새 공격 목록과 짧아진 예고로 싸운다.
func _enter_stage_two() -> void:
	stage = 2
	_cancel_windup()
	phase = Phase.RECOVER
	_phase_left = STAGE_SHIFT_TIME
	_drive = Vector2.ZERO
	if not boss_data().phase2_moves.is_empty():
		use_moves(boss_data().phase2_moves)
	telegraph_scale = boss_data().phase2_telegraph
	(_visual as MonsterVisual).enraged = true
	Sfx.play(&"boss_roar", 1.1)
	ScreenFx.shake(self, 0.7)
	ScreenFx.flash(self, Color(accent(), 0.3), 0.4)
	FxField.ink(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), 24, Vector2.UP, 360.0, 160.0, Color(accent(), 0.8))


## 6구역 앞의 결투 상대(사부)는 지면 죽지 않고 무릎을 꿇는다 (GDD 2장)
func is_duel() -> bool:
	return boss_data() != null and boss_data().zone == GameState.DUEL_ID


func _die(source: Node) -> void:
	if is_duel():
		_yield_fight()
		return
	var at: Vector2 = global_position + Vector2(0, -data.body_size.y * 0.5)
	super(source)
	Sfx.play(&"boss_down")
	ScreenFx.flash(self, Color(1, 1, 1, 0.5), 0.5)
	ScreenFx.shake(self, 1.0)
	_slow_finish()
	_burst_chain(get_parent(), at)
	defeated.emit(self)


## 판정과 적 목록에서 빠지되 모습은 남는다. 막간 대사 동안에도 그 자리에 있다.
func _yield_fight() -> void:
	is_dead = true
	fighting = false
	remove_from_group(GROUP)
	clear_effects()
	collision_layer = 0
	_cancel_windup()
	_drive = Vector2.ZERO
	knock = 0.0
	var visual := _visual as MonsterVisual
	visual.set_warning(0.0)
	visual.enraged = false
	visual.yielded = true
	visual.motion = Vector2.ZERO
	visual.phase = 0
	Sfx.play(&"boss_down")
	ScreenFx.shake(self, 0.6)
	_slow_finish()
	_drop_loot()
	died.emit(self)
	defeated.emit(self)


## 마지막 일격에 잠깐 세상이 느려진다.
func _slow_finish() -> void:
	GameState.slow_motion(FINISH_SLOW, FINISH_SLOW_TIME)


func _burst_chain(host: Node, at: Vector2) -> void:
	var tint: Color = accent()
	var tree: SceneTree = get_tree()
	for i in FINISH_BURSTS:
		var spot: Vector2 = at + Vector2(randf_range(-30, 30), randf_range(-30, 20))
		tree.create_timer(FINISH_BURST_GAP * i, true, false, true).timeout.connect(func() -> void:
			if not is_instance_valid(host):
				return
			FxField.sparks(host, spot, 18, Vector2.UP, 360.0, 200.0, tint)
			FxField.embers(host, spot, 10, 20.0, 60.0, tint)
			FxLight.flash(host, spot, tint, 120.0, 1.6, 0.3))
