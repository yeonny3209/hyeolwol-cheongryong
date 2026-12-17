class_name PlayerVisual
extends Node2D
## 임시 주인공 그림. 캐릭터 스프라이트가 생기기 전까지 코드로 그린 실루엣이 자세를 잡는다.
## 플레이어의 상태를 읽기만 하므로 판정과 조작에는 영향이 없다. 스프라이트가 생기면 이 노드만 갈아 끼우면 된다.

const SKIN: Color = Color(0.98, 0.84, 0.76)
## 사다리를 1px 오를 때 손발이 도는 각도 (라디안)
const CLIMB_STRIDE: float = 0.22
const HAIR: Color = Color(0.085, 0.060, 0.105)
const HAIR_LIT: Color = Color(0.24, 0.19, 0.30)
const STEEL: Color = Color(0.86, 0.88, 1.0)
const RIM: Color = Color(0.50, 0.46, 0.68)
## 용 상태에서 머리에 돋는 뿔의 밑동과 끝
const HORN: Color = Color(0.16, 0.62, 0.80)
const HORN_TIP: Color = Color(0.86, 1.0, 0.95)

## 폭발과 번짐(6)보다 앞, 칼날(8)보다 뒤. 붉은 빛 속에서도 주인공의 검은 윤곽이 남아야 어디 있는지 놓치지 않는다.
const Z: int = 7
## 붉은 빛이 강할 때 몸에 곱하는 색. 옷은 검은 그림자로 가라앉고 테두리만 빛을 받아 붉게 선다.
const BACKLIT: Color = Color(0.32, 0.30, 0.38)

const HIP: Vector2 = Vector2(0.0, 4.0)
const THIGH: float = BodyPose.THIGH
const SHIN: float = BodyPose.SHIN
const TORSO: float = 12.5
const GROUND_Y: float = 20.0
const BLADE_LENGTH: float = 27.0

const SCARF_LINKS: int = 10
const SCARF_SEGMENT: float = 3.7
const HAIR_LINKS: int = 6
const HAIR_SEGMENT: float = 2.7

const BLEND_RATE: float = 20.0
const SNAP_RATE: float = 60.0
const RUN_THRESHOLD: float = 14.0
## 걸음 한 바퀴에 나아가는 거리(px). 발이 미끄러져 보이지 않게 속도와 맞춘다.
const STRIDE_LENGTH: float = 62.0
const WIND: Vector2 = Vector2(-120.0, 46.0)
## 달빛 테두리가 비치는 쪽 (위, 양옆)
const OUTLINE: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]
## 모으기는 판정 전 시간의 일부, 마무리는 판정 후 시간의 일부다.
const WIND_BLOOD := 0.32
const WIND_FINISH := 0.38
const WIND_WATER := 0.26
const SWING_POWER := 1.7
const FOLLOW_BLOOD := 0.34
const FOLLOW_WATER := 0.42

## 늘고 눌리는 몸 (점프할 때 늘고, 내려앉을 때 눌린다). 용수철처럼 조금 넘쳤다가 돌아온다.
const SQUASH_SPRING: float = 340.0
const SQUASH_DAMP: float = 18.0
const TAKEOFF_STRETCH: Vector2 = Vector2(-0.12, 0.16)
const TURN_SQUASH: Vector2 = Vector2(-0.22, 0.05)
## 이보다 빠르게 내려앉으면 몸이 눌리고 무릎을 굽힌다
const LAND_SPEED: float = 140.0
const HARD_LAND_SPEED: float = 400.0
const LAND_POSE_TIME: float = 0.12
## 달리다 반대로 틀 때 미끄러지는 자세를 보이는 최소 속도
const SKID_SPEED: float = 70.0
## 눈 깜박임 간격(초)과 감은 시간
const BLINK_GAP: Vector2 = Vector2(2.2, 4.6)
const BLINK_TIME: float = 0.11
## 허리띠 뒤로 늘어진 두 가닥
const SASH_LINKS: int = 5
const SASH_SEGMENT: float = 2.4
## 발밑 흙먼지
const DUST_LIFE: float = 0.38
## 빛을 등진 쪽 테두리는 달빛 테두리를 어둡게 눌러 쓴다 (어두운 배경에서도 윤곽이 남는다)
const SHADE_RIM: float = 0.5
## 발소리: 왼발과 오른발의 높이를 조금 달리해 같은 소리가 되풀이되지 않게 한다
const STEP_PITCH: Array[float] = [1.0, 0.93]
## 내려앉을 때 발소리는 낮게, 높이서 떨어질수록 크게. 이만큼 세게 떨어지면 쿵 소리가 더해진다.
const LAND_STEP_PITCH: float = 0.85
const LAND_STEP_DB: Vector2 = Vector2(-2.0, 6.0)
const HARD_LAND_FROM: float = 0.35
const HARD_LAND_DB: Vector2 = Vector2(-8.0, 0.0)

var _player: Player
var _pose: BodyPose = BodyPose.idle(0.0)
var _cut_from: BodyPose
var _cut_keys: Array[BodyPose] = []
var _cut_index := -1
var _cut_water := false
var _contact_time := -1.0
var _connected := false
var _edge_light := 0.0
var _held: BodyPose
var _held_left: float = 0.0
var _follow: BodyPose
var _follow_duration := 0.0
var _held_tick := -1
var _brace_axis := Vector2.ZERO
var _brace_left := 0.0
const BRACE_TIME := 0.14
const BLADE_MEMORY := 0.105
var _blade_edges: Array[Vector4] = []
var _blade_ages: Array[float] = []
var _stamp := -1
var _clock: float = 0.0
var _run_phase: float = 0.0
var _awakened: bool = false
var _is_dragon: bool = false
## 컨셉의 옷 색. 테스트용 전환으로 바뀔 수 있어 매 프레임 다시 읽는다.
## 팔의 문양 획: 팔 길이의 어느 몫에 놓을지, 획의 반 길이, 기울기, 굵기 (GDD 2.6)
const ARM_MARK_STEPS: Array[float] = [0.36, 0.52, 0.68]
const ARM_MARK_HALF: float = 1.9
const ARM_MARK_SLANT: float = 1.4
const ARM_MARK_WIDTH: float = 0.7
const ARM_MARK_RIM_WIDTH: float = 1.5
var _look: ConceptLook = ConceptLook.current()
var _silhouetted: bool = false
var _scarf: ClothChain = ClothChain.new(SCARF_LINKS, SCARF_SEGMENT)
var _hair: ClothChain = ClothChain.new(HAIR_LINKS, HAIR_SEGMENT)
var _batch: ShapeBatch = ShapeBatch.new()
## 마지막으로 세운 자세의 관절 위치 (끈을 매다는 자리)
var _neck: Vector2 = Vector2(0.0, -9.0)
var _hair_root: Vector2 = Vector2(-4.0, -15.0)
var _waist: Vector2 = Vector2(-3.0, 5.0)
var _sash_tail: ClothChain = ClothChain.new(SASH_LINKS, SASH_SEGMENT)

var _squash: Vector2 = Vector2.ONE
var _squash_speed: Vector2 = Vector2.ZERO
var _was_on_floor: bool = true
var _fall_speed: float = 0.0
var _land_left: float = 0.0
var _land_pose: BodyPose = BodyPose.land()
var _facing: float = 1.0
var _blink_left: float = 0.0
var _next_blink: float = 3.0
var _last_step: int = 0
## 구역 땅에 맞는 발소리 (ZoneSound.step)
var _step_sound: StringName = &"step_soft"
## 방의 시간대 빛: 밝은 테두리 색과 빛이 오는 쪽 (-1 왼쪽, 0 위, 1 오른쪽)
var _sun_rim: Color = RIM
var _sun_side: float = 0.0
## 구역의 바람 (협곡에서는 옷자락이 세차게 날린다)
var _zone_wind: Vector2 = Vector2.ZERO


func _ready() -> void:
	_player = get_parent() as Player
	_player.melee_checked.connect(_melee_checked)
	z_index = Z
	add_to_group(ScreenFx.SILHOUETTE_GROUP)
	GroundShadow.attach(_player, 9.0)
	_read_mood.call_deferred()


## 방의 해(달)가 있는 쪽에서 오는 빛으로 테두리를 칠한다. 노을 사원에서는 주황, 핏빛 달밤에는 붉게 선다.
func _read_mood() -> void:
	var room := _player.get_parent() as Room
	if room == null:
		return
	var mood: ZoneMood = ZoneMood.of(room.zone)
	_sun_rim = RIM.lerp(mood.rim, 0.55).lightened(0.1)
	_sun_side = clampf((mood.sun_pos.x - 320.0) / 160.0, -1.0, 1.0)
	_zone_wind = Vector2(mood.wind * 140.0, 0.0)
	_step_sound = ZoneSound.of(room.zone).step


# --- 바깥에서 부르는 함수 ---

## 기술을 쓰는 동안 잠깐 정해진 자세로 고정한다.
func hold(pose: BodyPose, time: float) -> void:
	_follow = null
	_held_tick = Engine.get_physics_frames()
	_held = pose
	_held_left = time
	_pose = BodyPose.between(_pose, pose, 1.0)


func release() -> void:
	_held_left = 0.0
	_follow = null
	_brace_left = 0.0


func cast_follow(action: StringName) -> void:
	# 낙인처럼 잠긴 동작 위에 얹을 수 있는 기술은 직접 지정한 자세가 있을 때만 잇는다.
	if _held_left <= 0.0 or _held_tick != Engine.get_physics_frames():
		return
	_follow = BodyPose.follow(action, GameState.concept == GameState.CONCEPT_CHEONGRYONG, _held)
	_follow_duration = _held_left
	_brace_left = 0.0


func brace(incoming: Vector2) -> void:
	_brace_left = BRACE_TIME
	_brace_axis = incoming


func reset_art() -> void:
	release()
	_cut_index = -1
	_edge_light = 0.0
	_blade_edges.clear()
	_blade_ages.clear()


func set_awakened(active: bool) -> void:
	_awakened = active


func set_dragon(active: bool) -> void:
	_is_dragon = active


## 반전 컷 동안 검은 그림자로 선다. (ScreenFx가 부른다)
func set_silhouette(active: bool) -> void:
	_silhouetted = active
	_apply_light()


## 지금 모습(또는 정해 준 자세)을 본뜬 그림 묶음. 잔영이 이것을 받아 그린다.
func snapshot(pose: BodyPose = null) -> ShapeBatch:
	var shape := ShapeBatch.new()
	if pose == null:
		_build(shape, _pose, _local_chain(_scarf), _local_chain(_hair))
	else:
		_build(shape, pose, _streaming(Vector2(-1.0, -9.0), SCARF_LINKS, SCARF_SEGMENT), _streaming(Vector2(1.0, -15.0), HAIR_LINKS, HAIR_SEGMENT))
	return shape


# --- 자세 고르기 ---

func _process(delta: float) -> void:
	_look = ConceptLook.current()
	_clock += delta
	_held_left = maxf(_held_left - delta, 0.0)
	_brace_left = maxf(0.0, _brace_left - delta)
	_run_phase += absf(_player.velocity.x) * delta / STRIDE_LENGTH * TAU
	_track_ground(delta)
	_update_pose(delta)
	_track_blade(delta)
	_swing_cloth(delta)
	_update_squash(delta)
	_update_blink(delta)
	_apply_light()
	queue_redraw()


# --- 몸의 무게: 뛰어오름, 내려앉음, 돌아섬, 발걸음 ---

func _track_ground(delta: float) -> void:
	var on_floor: bool = _player.is_on_floor()
	if on_floor and not _was_on_floor:
		_on_land(_fall_speed)
	elif not on_floor and _was_on_floor and _player.velocity.y < -40.0:
		_kick(TAKEOFF_STRETCH)
		_dust(_feet(), 2, 5.0)
	if not on_floor:
		_fall_speed = maxf(_player.velocity.y, 0.0)
	_was_on_floor = on_floor
	_land_left = maxf(_land_left - delta, 0.0)
	if signf(scale.x) != _facing:
		_facing = signf(scale.x)
		_kick(TURN_SQUASH)
	if on_floor and absf(_player.velocity.x) > RUN_THRESHOLD and _player.state == Player.State.GROUND:
		_step_dust()


func _on_land(speed: float) -> void:
	if _player.is_swimming():
		return
	var k: float = clampf((speed - LAND_SPEED) / (HARD_LAND_SPEED - LAND_SPEED), 0.0, 1.0)
	_land_sound(k)
	if speed < LAND_SPEED:
		return
	_kick(Vector2(0.10 + 0.16 * k, -(0.09 + 0.15 * k)))
	_land_left = LAND_POSE_TIME * (0.6 + k * 0.7)
	var feet: Vector2 = _feet()
	_dust(feet + Vector2(-6.0, 0.0), 2 + int(k * 3.0), 6.0)
	_dust(feet + Vector2(6.0, 0.0), 2 + int(k * 3.0), 6.0)


## 낮게 뛰었다 내려앉으면 발소리만, 높이서 떨어졌으면 쿵 소리가 더해진다. k는 떨어진 세기(0~1)다.
func _land_sound(k: float) -> void:
	Sfx.play(_step_sound, LAND_STEP_PITCH, lerpf(LAND_STEP_DB.x, LAND_STEP_DB.y, k))
	if k >= HARD_LAND_FROM:
		Sfx.play(&"land", 1.0, lerpf(HARD_LAND_DB.x, HARD_LAND_DB.y, k))


## 발이 땅을 디딜 때마다 (걸음 반 바퀴마다) 뒤꿈치에서 먼지가 일고 발소리가 난다
func _step_dust() -> void:
	var step: int = int(floor(_run_phase / PI))
	if step == _last_step:
		return
	_last_step = step
	_dust(_feet() - Vector2(4.0 * _facing, 0.0), 1, 4.0)
	Sfx.play(_step_sound, STEP_PITCH[posmod(step, STEP_PITCH.size())])


func _feet() -> Vector2:
	return _player.global_position


func _dust(at: Vector2, count: int, size: float) -> void:
	FxField.mist(_player.get_parent(), at + Vector2(0.0, -2.0), count, 3.0, 16.0, _dust_color(), DUST_LIFE, size)


## 구역의 땅 빛깔을 띤 먼지. 눈 덮인 옛터에서는 눈가루, 물에 잠긴 사원에서는 물안개가 인다 (TerrainLook.dust).
func _dust_color() -> Color:
	var room := _player.get_parent() as Room
	var zone: int = room.zone if room != null else 0
	return TerrainLook.of(zone).dust


func _kick(amount: Vector2) -> void:
	_squash = Vector2.ONE + amount
	_squash_speed = Vector2.ZERO


func _update_squash(delta: float) -> void:
	var force: Vector2 = (Vector2.ONE - _squash) * SQUASH_SPRING - _squash_speed * SQUASH_DAMP
	_squash_speed += force * delta
	_squash += _squash_speed * delta


func _update_blink(delta: float) -> void:
	_blink_left = maxf(_blink_left - delta, 0.0)
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink_left = BLINK_TIME
		_next_blink = FxKit.art_rng.randf_range(BLINK_GAP.x, BLINK_GAP.y)


## 후처리 조명이 옷까지 붉게 물들이면 주인공이 빛에 묻힌다. 빛이 셀수록 몸을 눌러 윤곽을 남긴다.
func _apply_light() -> void:
	if _silhouetted:
		self_modulate = ScreenFx.SILHOUETTE_BOOST
		return
	self_modulate = Color.WHITE.lerp(BACKLIT, minf(FxLight.level_at(get_tree(), global_position), 1.0))


func _begin_cut() -> void:
	_cut_water = GameState.concept == GameState.CONCEPT_CHEONGRYONG
	_cut_index = _player.attack_index()
	_cut_keys = BodyPose.chalk_keys(_cut_index) if GameState.concept == GameState.CONCEPT_PLAIN else BodyPose.cut_keys(_cut_index, _cut_water)
	_cut_from = _pose
	_contact_time = -1.0
	_connected = false
	# 직전에 쓰던 기술의 잔여 고정 자세가 새 공격의 검을 숨기지 않게 한다.
	release()


func _melee_checked(_area: Rect2, hits: int) -> void:
	if _cut_index != _player.attack_index():
		_begin_cut()
	# 60Hz로 나누어떨어지지 않는 판정도 실제로 조회한 틱에 검끝을 맞춘다.
	_contact_time = _player._attack_time
	_connected = hits > 0
	# 같은 틱에 이어지는 기술이 기본 공격을 취소해도 직전 접촉 자세에서 출발한다.
	_pose = _cut_pose()
	if _connected:
		# 준비 자세의 잔영은 적중한 곳에만 고정한다. 공중에서는 다리도 실제 도약 자세를 따른다.
		var echo := BodyPose.between(_cut_keys[0], _cut_keys[1], 0.40 if _cut_index != 1 else 0.22)
		if not _player.is_on_floor():
			_air_legs(echo)
		var tint := Color(_look.accent, 0.73)
		var image := AfterImage.spawn(_player.get_parent(), self, tint, 0.18, echo, 0.0, false)
		image.z_index = Z - 2
		image.add_to_group(&"melee_echo")
		var length := 7.0 if _cut_index == 2 else 4.0
		image.drift = Vector2(-_player.facing * length, 0.0)
	if _player.is_on_floor() and not _player.is_swimming() and (_cut_index == 2 or (_cut_water and _cut_index == 1)):
		var feet: Vector2 = _cut_keys[1].back_leg
		var x: float = _cut_keys[1].hip_x + sin(feet.x) * THIGH + sin(feet.x - feet.y) * SHIN
		_dust(_feet() + Vector2(x * _player.facing, 0.0), 2, 4.0)


func _update_pose(delta: float) -> void:
	if _player.state != Player.State.ATTACK:
		_cut_index = -1
		_edge_light = 0.0
		var rate: float = SNAP_RATE if _held_left > 0.0 or _player.state == Player.State.DASH else BLEND_RATE
		_pose.blend(_target_pose(), 1.0 - exp(-rate * delta))
		if _brace_left > 0.0 and _player.is_guarding():
			var r := _brace_left / BRACE_TIME
			var side := _brace_axis.x * _player.facing
			_pose.lean -= 0.19 * side * r
			_pose.front_hand += Vector2(-side * 3.2, -_brace_axis.y * 3.0) * r
			_pose.blade -= 0.26 * side * r
			_pose.cutting = 1.0
			_edge_light = r
		if _held_left > 0 and _follow != null:
			_edge_light = maxf(_edge_light, 0.72 * _held_left / _follow_duration)
		return
	if _cut_index != _player.attack_index() or _cut_water != (GameState.concept == GameState.CONCEPT_CHEONGRYONG):
		_begin_cut()
	# 공격은 이미 곡선으로 움직인다. 한 번 더 보간하면 정지가 시작될 때 아직 팔이 접혀 있다.
	_pose = _cut_pose()
	if not _player.is_on_floor():
		_air_legs(_pose)


func _air_legs(pose: BodyPose) -> void:
	var falling := smoothstep(-145.0, 140.0, _player.velocity.y)
	var air := BodyPose.between(BodyPose.rise(), BodyPose.fall(), falling)
	pose.front_leg = pose.front_leg.lerp(air.front_leg, 0.75)
	pose.back_leg = pose.back_leg.lerp(air.back_leg, 0.75)
	pose.hip_x *= 0.7
	pose.hem = maxf(pose.hem, 0.6 + 0.28 * falling)
	if _cut_index != 2:
		pose.back_hand.y -= (1.0 - absf(falling * 2.0 - 1.0)) * 2.8


func _cut_pose() -> BodyPose:
	if _contact_time < 0.0:
		var wind: float = WIND_WATER if _cut_water else (WIND_FINISH if _cut_index == 2 else WIND_BLOOD)
		var swing: float = _player.attack_swing()
		_edge_light = 0.0
		if swing < wind:
			return BodyPose.between(_cut_from, _cut_keys[0], smoothstep(0.0, wind, swing))
		var sweep := pow(inverse_lerp(wind, 1.0, swing), SWING_POWER)
		_edge_light = sweep
		var drive := BodyPose.between(_cut_keys[0], _cut_keys[1], sweep)
		# 마지막 접점은 키와 같고, 그 직전만 허리·반대손·검끝의 위상이 다르다.
		var lead := 4.0 * sweep * (1.0 - sweep)
		drive.lean += lead * (0.05 if _cut_water else 0.105)
		drive.blade += lead * (0.16 if _cut_index == 1 else -0.24)
		drive.back_hand.x += lead * (1.0 if _cut_index == 2 else 1.8)
		return drive
	var end: float = _player._attack_steps[_cut_index].duration
	var time := clampf((_player._attack_time - _contact_time) / maxf(0.001, end - _contact_time), 0.0, 1.0)
	var follow := FOLLOW_WATER if _cut_water else FOLLOW_BLOOD
	_edge_light = (1.0 if _connected else 0.32) * (1.0 - smoothstep(0.0, follow, time))
	if time < follow:
		# 허공에서는 관성이 이어지고, 적중하면 팔꿈치가 짧게 잠겼다가 풀린다.
		var k := time / follow
		var carry := smoothstep(0.0, 1.0, k) if _connected else 1.0 - (1.0 - k) ** 2
		var press := BodyPose.between(_cut_keys[1], _cut_keys[2], carry)
		if _connected:
			var resist := 4.0 * k * (1.0 - k)
			press.front_hand.x -= resist * (2.7 if _cut_index == 2 else 1.8)
			press.lean -= 0.058 * resist
			press.hem = minf(1.0, press.hem + 0.24 * resist)
		return press
	return BodyPose.between(_cut_keys[2], _cut_keys[3], smoothstep(follow, 1.0, time))


func _target_pose() -> BodyPose:
	if _held_left > 0.0:
		if _follow != null:
			var k := 1.0 - _held_left / _follow_duration
			var pose := BodyPose.between(_held, _follow, smoothstep(0.12, 0.86, k))
			pose.cutting = 1.0
			if not _player.is_on_floor() and not _is_dragon:
				_air_legs(pose)
			return pose
		return _held
	if _player.state == Player.State.CLIMB:
		return BodyPose.climb(_player.global_position.y * CLIMB_STRIDE)
	if _player.is_swimming() and _player.state != Player.State.DASH:
		return BodyPose.swim(_clock)
	if _player.is_wall_sliding():
		return BodyPose.wall_slide()
	match _player.state:
		Player.State.DASH:
			return BodyPose.dash()
		Player.State.AIR:
			return BodyPose.rise() if _player.velocity.y < 0.0 else BodyPose.fall()
	if _land_left > 0.0:
		return _land_pose
	# 달리던 쪽과 반대로 돌아섰는데 아직 밀려가고 있으면 버티며 미끄러진다
	if absf(_player.velocity.x) > SKID_SPEED and signf(_player.velocity.x) != _facing:
		return BodyPose.skid()
	if absf(_player.velocity.x) > RUN_THRESHOLD:
		return BodyPose.run(_run_phase)
	return BodyPose.idle(_clock)


func _swing_cloth(delta: float) -> void:
	var wind := Vector2(WIND.x * signf(scale.x), WIND.y + sin(_clock * 1.3) * 24.0) + _zone_wind * (0.8 + 0.4 * sin(_clock * 0.9))
	if _awakened or _is_dragon:
		# 각성 중에는 아래에서 치솟는 기운에 옷자락이 떠오른다
		wind.y -= 150.0
	_scarf.step(to_global(_neck), wind, delta)
	_hair.step(to_global(_hair_root), wind * 0.7 + Vector2(0.0, 120.0), delta)
	_sash_tail.step(to_global(_waist), wind * 0.5 + Vector2(0.0, 260.0), delta)


# --- 그리기 ---

## 검날이 지나간 좌표를 월드에 저장한다. 새 공격·순간이동 쪽으로 보간하지 않는다.
func _track_blade(delta: float) -> void:
	for i in range(_blade_ages.size() - 1, -1, -1):
		_blade_ages[i] += delta
		if _blade_ages[i] >= BLADE_MEMORY:
			_blade_ages.remove_at(i)
			_blade_edges.remove_at(i)
	if _edge_light < 0.12 or _stamp == Engine.get_physics_frames():
		return
	_stamp = Engine.get_physics_frames()
	var hip := HIP + Vector2(_pose.hip_x, _sink(_leg(_pose.front_leg), _leg(_pose.back_leg)))
	var hand := hip + Vector2(1.5, 2.0 - TORSO).rotated(_pose.lean) + _pose.front_hand
	var along := Vector2.from_angle(_pose.blade)
	var guard := hand + along * 2.4
	var length := _blade_length(guard, along)
	var root := to_global(guard + along * length * 0.23)
	var tip := to_global(guard + along * length)
	if not _blade_edges.is_empty():
		var previous := _blade_edges[-1]
		if Vector2(previous.z, previous.w).distance_squared_to(tip) < 2.25:
			return
	if _blade_edges.size() >= 6:
		_blade_edges.pop_front()
		_blade_ages.pop_front()
	_blade_edges.append(Vector4(root.x, root.y, tip.x, tip.y))
	_blade_ages.append(0.0)


func _blade_length(guard: Vector2, along: Vector2) -> float:
	if _player.is_on_floor() and along.y > 0.0:
		return clampf((GROUND_Y - guard.y) / along.y, 6.0, BLADE_LENGTH)
	return BLADE_LENGTH


func _draw() -> void:
	if not _silhouetted:
		for i in _blade_edges.size():
			var edge := _blade_edges[i]
			var fade := 1.0 - _blade_ages[i] / BLADE_MEMORY
			var root := to_local(Vector2(edge.x, edge.y))
			var tip := to_local(Vector2(edge.z, edge.w))
			draw_line(root, tip, Color(_look.accent, 0.58 * fade), 2.2 * fade)
			draw_line(root.lerp(tip, 0.56), tip, Color(_look.spark_hot, 0.85 * fade), 0.92)
	_batch.clear()
	_build(_batch, _pose, _local_chain(_scarf), _local_chain(_hair))
	# 발을 붙인 채 늘고 눌리도록 발끝을 축으로 크기를 바꾼다
	draw_set_transform(Vector2(0.0, GROUND_Y * (1.0 - _squash.y)), 0.0, _squash)
	# 어두운 배경에 묻히지 않도록 테두리를 두른다. 방의 해(달)가 있는 쪽은 그 빛으로 밝게, 반대쪽은 눌러서.
	_batch.draw_rimmed(self, OUTLINE, _rim_colors())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## OUTLINE 순서(위, 왼쪽, 오른쪽)에 맞춘 테두리 색
func _rim_colors() -> PackedColorArray:
	if _awakened or _is_dragon:
		return PackedColorArray([_look.rim_awake, _look.rim_awake, _look.rim_awake])
	var shade: Color = RIM.darkened(SHADE_RIM)
	var side: float = _sun_side * signf(scale.x)
	var left: Color = _sun_rim.lerp(shade, clampf(0.5 + side, 0.0, 1.0))
	var right: Color = _sun_rim.lerp(shade, clampf(0.5 - side, 0.0, 1.0))
	return PackedColorArray([_sun_rim, left, right])


func _local_chain(chain: ClothChain) -> PackedVector2Array:
	var inverse: Transform2D = global_transform.affine_inverse()
	return inverse * chain.points


## 잔영용으로 뒤로 곧게 나부끼는 끈 모양
func _streaming(from: Vector2, count: int, segment: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in count:
		line.append(from + Vector2(-segment * i, sin(i * 0.8) * 0.5 * i * 0.6))
	return line


func _build(shape: ShapeBatch, pose: BodyPose, scarf: PackedVector2Array, hair: PackedVector2Array) -> void:
	var up := Vector2(sin(pose.lean), -cos(pose.lean))
	var front := Vector2(cos(pose.lean), sin(pose.lean))
	var front_leg: PackedVector2Array = _leg(pose.front_leg)
	var back_leg: PackedVector2Array = _leg(pose.back_leg)
	var hip: Vector2 = HIP + Vector2(pose.hip_x, _sink(front_leg, back_leg))
	var neck: Vector2 = hip + up * TORSO
	var head: Vector2 = neck + up * 5.0 + front * 1.2
	if shape == _batch:
		_neck = neck - front * 1.0
		_hair_root = head - front * 3.6 + up * 2.0
		_waist = hip + up * 1.6 - front * 3.4
		_add_sash_tails(shape, _local_chain(_sash_tail))
	_add_scarf_tails(shape, scarf, neck - front)
	_add_arm(shape, neck - up * 2.0 - front * 1.5, pose.back_hand, _look.robe_shade, false, pose.cutting)
	_add_leg(shape, back_leg, hip, _look.robe_shade)
	_add_hair_tail(shape, hair)
	_add_leg(shape, front_leg, hip, _look.robe)
	_add_skirt(shape, hip, front_leg, back_leg, pose.hem, up, front)
	_add_torso(shape, hip, neck, up, front)
	_add_head(shape, head, up, front)
	_add_sword(shape, neck - up * 2.0 + front * 1.5 + pose.front_hand, pose.blade)
	_add_arm(shape, neck - up * 2.0 + front * 1.5, pose.front_hand, _look.robe_lit, true, pose.cutting)


## 엉덩이 기준 무릎과 발 위치
func _leg(angles: Vector2) -> PackedVector2Array:
	var knee := Vector2(sin(angles.x), cos(angles.x)) * THIGH
	var shin_angle: float = angles.x - angles.y
	return PackedVector2Array([knee, knee + Vector2(sin(shin_angle), cos(shin_angle)) * SHIN])


## 다리를 벌리면 그만큼 몸을 낮춰 발이 땅에 붙어 있게 한다. 공중에서는 그대로 둔다.
func _sink(front_leg: PackedVector2Array, back_leg: PackedVector2Array) -> float:
	if not _player.is_on_floor():
		return 0.0
	return GROUND_Y - HIP.y - maxf(front_leg[1].y, back_leg[1].y)


func _add_scarf_tails(shape: ShapeBatch, line: PackedVector2Array, root: Vector2) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	var second := PackedVector2Array()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		widths.append(lerpf(3.4, 5.4, sin(k * PI)) * (1.0 - k * k * 0.75))
		tints.append(_look.scarf.lerp(_look.scarf_end, k * 0.85))
		second.append(root + (line[i] - line[0]) * 0.72 + Vector2(0.0, 3.2 * sin(k * PI)))
	var shade := PackedColorArray()
	for tint in tints:
		shade.append(tint.darkened(0.38))
	shape.strip(second, widths, shade)
	shape.strip(line, widths, tints)


## 허리띠 매듭에서 늘어진 두 가닥. 달리면 뒤로 날리고 서 있으면 늘어진다.
func _add_sash_tails(shape: ShapeBatch, line: PackedVector2Array) -> void:
	for strand in 2:
		var widths := PackedFloat32Array()
		var tints := PackedColorArray()
		var points := PackedVector2Array()
		for i in line.size():
			var k: float = float(i) / (line.size() - 1)
			widths.append(lerpf(2.2, 1.2, k))
			tints.append(_look.sash.darkened(0.15 + strand * 0.25 + k * 0.2))
			points.append(line[0] + (line[i] - line[0]) * (1.0 - strand * 0.25) + Vector2(0.0, strand * 1.2 * k))
		shape.strip(points, widths, tints)


func _add_hair_tail(shape: ShapeBatch, line: PackedVector2Array) -> void:
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in line.size():
		var k: float = float(i) / (line.size() - 1)
		widths.append(lerpf(2.2, 4.2, sin(minf(k * 1.4, 1.0) * PI * 0.5)) * (1.0 - k * k))
		tints.append(HAIR_LIT.lerp(HAIR, minf(k * 1.6, 1.0)))
	shape.strip(line, widths, tints)
	shape.disc(line[0], 1.3, _look.sash, 6)


func _add_leg(shape: ShapeBatch, leg: PackedVector2Array, hip: Vector2, tint: Color) -> void:
	var knee: Vector2 = hip + leg[0]
	var foot: Vector2 = hip + leg[1]
	shape.limb(hip, knee, 5.6, 4.4, tint)
	shape.limb(knee, foot, 4.0, 2.8, tint.lightened(0.06))
	shape.limb(foot + Vector2(-1.4, -0.8), foot + Vector2(3.4, -0.2), 2.4, 1.6, _look.robe_shade)


## 하카마처럼 넓은 아랫단. 붉은 안감이 단 아래로 살짝 비친다.
func _add_skirt(shape: ShapeBatch, hip: Vector2, front_leg: PackedVector2Array, back_leg: PackedVector2Array, hem: float, up: Vector2, front: Vector2) -> void:
	var waist: Vector2 = hip + up * 2.0
	var front_low: Vector2 = hip + front_leg[0].lerp(front_leg[1], 0.42) + Vector2(2.6, 0.4)
	var back_low: Vector2 = hip + back_leg[0].lerp(back_leg[1], 0.42) + Vector2(-3.0 - hem * 5.0, 0.6 - hem * 2.4)
	var middle: Vector2 = front_low.lerp(back_low, 0.5) + Vector2(-0.6, 1.4)
	var drop := Vector2(-hem * 1.5, 1.7)
	shape.convex(PackedVector2Array([waist, waist + front * 3.4, front_low + drop, middle + drop, back_low + drop, waist - front * 3.4]), _look.lining)
	shape.convex(PackedVector2Array([waist, waist + front * 3.6, front_low, middle]), _look.robe_lit.lerp(_look.robe, 0.45))
	shape.convex(PackedVector2Array([waist, middle, back_low, waist - front * 3.6]), _look.robe)


func _add_torso(shape: ShapeBatch, hip: Vector2, neck: Vector2, up: Vector2, front: Vector2) -> void:
	var waist: Vector2 = hip + up * 2.0
	var chest: Vector2 = neck - up * 2.6
	shape.convex(PackedVector2Array([neck - front * 2.2, chest - front * 4.6, waist - front * 3.2, waist + front * 3.2, chest + front * 4.2, neck + front * 2.0]), _look.robe)
	shape.convex(PackedVector2Array([neck + front * 0.8, chest + front * 4.2, waist + front * 3.2, waist + front * 0.6]), _look.robe_lit)
	shape.limb(neck + front * 0.6, waist + front * 0.4, 1.3, 1.0, _look.lining)
	shape.limb(waist - front * 3.6 - up * 0.4, waist + front * 3.6 - up * 0.4, 2.6, 2.6, _look.sash)
	shape.limb(neck - front * 3.6 - up * 0.2, neck + front * 3.4 - up * 0.6, 3.8, 3.2, _look.scarf)


func _add_head(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	shape.disc(head, 4.3, HAIR, 12)
	shape.convex(PackedVector2Array([head + front * 4.0 + up * 0.6, head + front * 3.4 - up * 3.0, head + front * 0.6 - up * 3.6, head - front * 0.4 + up * 0.2, head + front * 1.2 + up * 1.4]), SKIN)
	# 앞머리와 정수리에 달빛이 걸린 결
	shape.convex(PackedVector2Array([head - front * 3.6 + up * 2.6, head + up * 4.7, head + front * 3.6 + up * 2.9, head + front * 4.4 + up * 0.4, head + front * 1.0 + up * 1.9]), HAIR)
	shape.limb(head - front * 2.6 + up * 3.4, head + front * 2.6 + up * 3.3, 1.2, 0.8, HAIR_LIT)
	if _blink_left > 0.0 and not _awakened and not _is_dragon:
		# 눈을 감으면 속눈썹 한 줄만 남는다
		shape.rect(Rect2(head + front * 1.8 - up * 0.2 + Vector2(-0.5, 0.3), Vector2(1.6, 0.7)), HAIR)
	else:
		shape.rect(Rect2(head + front * 2.0 - up * 0.2 + Vector2(-0.5, -0.5), Vector2(1.2, 1.4)), _look.eye_awake if _awakened or _is_dragon else _look.eye)
	if _is_dragon:
		_add_horns(shape, head, up, front)


## 뒤로 젖혀진 사슴뿔 한 쌍. 작은 몸에서도 용의 기운이 깃든 것이 윤곽으로 읽힌다. (GDD 10장: 기존 캐릭터에 용 이펙트를 덮는다)
func _add_horns(shape: ShapeBatch, head: Vector2, up: Vector2, front: Vector2) -> void:
	for side: float in [0.0, 1.0]:
		var root: Vector2 = head + up * 3.6 + front * (1.6 - side * 2.0)
		var bend: Vector2 = root + up * 4.2 - front * 2.4
		var tip: Vector2 = bend + up * 3.6 - front * 3.8
		var tint: Color = HORN_TIP.lerp(HORN, 0.35 * side)
		shape.limb(root, bend, 1.9, 1.5, HORN.lerp(tint, 0.5))
		shape.limb(bend, tip, 1.5, 0.6, tint)
		shape.limb(bend, bend + up * 3.4 + front * 0.6, 1.1, 0.5, tint)


func _add_arm(shape: ShapeBatch, shoulder: Vector2, reach: Vector2, tint: Color, is_front: bool, cutting: float) -> void:
	var hand: Vector2 = shoulder + reach
	shape.disc(hand, 1.7, SKIN, 6)
	if cutting > 0.01:
		# 손에서 어깨까지 거리가 짧아질수록 소매 안쪽이 접힌다. 손의 위치는 그대로 둔다.
		var bow := sqrt(maxf(0.0, 36.0 - reach.length_squared() * 0.25)) * cutting
		var side := Vector2(-absf(reach.y), reach.x).normalized()
		var elbow := shoulder + reach * 0.5 + side * bow
		var cuff := elbow.lerp(hand, 0.78)
		shape.limb(shoulder, elbow, 3.6, 4.1, tint)
		shape.disc(elbow, 2.0, tint, 6)
		shape.limb(elbow, cuff, 4.1, 5.2, tint)
		shape.limb(elbow.lerp(hand, 0.62), cuff, 5.2, 4.8, _look.lining)
		if _look.arm_mark_rim.a > 0.0 and is_front == _look.arm_mark_front:
			_add_arm_mark(shape, shoulder.lerp(elbow, 0.6), hand - shoulder.lerp(elbow, 0.6))
		return
	shape.limb(shoulder, shoulder + reach * 0.86, 3.6, 5.2, tint)
	shape.limb(shoulder + reach * 0.80, shoulder + reach * 0.90, 5.2, 4.8, _look.lining)
	if _look.arm_mark_rim.a > 0.0 and is_front == _look.arm_mark_front:
		_add_arm_mark(shape, shoulder, reach)


## 소매 위로 번진 비급의 문양: 팔을 따라 비스듬한 획 셋. 테두리 색을 먼저 깔아 어두운 옷 위에서도 보인다.
func _add_arm_mark(shape: ShapeBatch, shoulder: Vector2, reach: Vector2) -> void:
	var along: Vector2 = reach.normalized()
	var side: Vector2 = along.orthogonal()
	for k: float in ARM_MARK_STEPS:
		var at: Vector2 = shoulder + reach * k
		var a: Vector2 = at - side * ARM_MARK_HALF
		var b: Vector2 = at + side * ARM_MARK_HALF + along * ARM_MARK_SLANT
		shape.limb(a, b, ARM_MARK_RIM_WIDTH, ARM_MARK_RIM_WIDTH, _look.arm_mark_rim)
		shape.limb(a, b, ARM_MARK_WIDTH, ARM_MARK_WIDTH, _look.arm_mark)


func _add_sword(shape: ShapeBatch, hand: Vector2, angle: float) -> void:
	var along := Vector2.from_angle(angle)
	var side: Vector2 = along.orthogonal()
	var guard: Vector2 = hand + along * 2.4
	# 아래로 검을 거둘 때 화면 안쪽으로 기울어지는 원근을 반영해 바닥을 뚫지 않는다.
	var length := _blade_length(guard, along)
	var tip: Vector2 = guard + along * length
	shape.limb(hand - along * 4.6, guard, 1.8, 1.8, _look.hilt)
	shape.convex(PackedVector2Array([guard - side * 1.1, guard + along * (length - 5.0) - side * 1.1, tip, guard + side * 1.0]), STEEL)
	shape.limb(guard + side * 0.5, tip, 0.9, 0.3, STEEL.darkened(0.35))
	if shape == _batch and _edge_light > 0.0 and not _silhouetted:
		var edge: Color = STEEL.lerp(_look.spark_hot, _edge_light)
		shape.limb(guard.lerp(tip, 0.15), tip, 1.4 * _edge_light, 0.7, edge)
		shape.limb(guard.lerp(tip, 0.52) + side, tip, 0.88 * _edge_light, 0.5, _look.accent)
	shape.limb(guard - side * 2.8, guard + side * 2.8, 1.5, 1.5, _look.sash)
