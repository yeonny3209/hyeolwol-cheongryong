class_name DragonPresence
extends Node2D
## 청룡의 몸에 깃든 기운을 한데 모아 보여 준다: 도는 청기 구슬, 용 상태의 감도는 용, 각성의 여의주.
## 규칙은 건드리지 않는다. 용의 기운(DragonQi)의 신호를 듣고 그림만 켜고 끈다.

const BODY_CENTER: Vector2 = Vector2(0.0, -20.0)
const WAKE_INTERVAL: float = 0.05

var _player: Player
var _orbs: CheonggiOrbs
var _coil: CoilDragon
var _aura: AzureAura
var _wake_left: float = 0.0
var _qi: DragonQi
var _mantle := ShapeBatch.new()
var _shine: float = 0.0
var _last_count: int = -1
var _last_facing: int = 0
var _unlocking := false


static func attach(player: Player, gauge: CheonggiGauge, qi: DragonQi) -> DragonPresence:
	var presence := DragonPresence.new()
	presence._player = player
	presence._qi = qi
	presence.material = FxKit.unshaded()
	presence.position = BODY_CENTER
	presence._orbs = CheonggiOrbs.make(gauge, player.tuning.CR_CHEONGGI_MAX)
	presence.add_child(presence._orbs)
	player.add_child(presence)
	qi.reset_fired.connect(presence._on_reset_fired)
	qi.form_started.connect(presence._on_form_started)
	qi.form_ended.connect(presence._on_form_ended)
	return presence


func _host() -> Node:
	return _player.get_parent()


## 용 상태면 몸을 감은 용이 그쪽으로 튀어 나간다. 물을 뿜을 입의 자리(월드 좌표)를 돌려준다.
func lunge(direction: Vector2, reach: float) -> Vector2:
	if is_instance_valid(_coil):
		return _coil.strike(direction, reach)
	return global_position


func awaken() -> void:
	if not is_instance_valid(_aura):
		_aura = AzureAura.attach(self)
	_player.set_awakened_look(true)
	ScreenFx.set_awakened(self, true)


func set_awake_ratio(ratio: float) -> void:
	if is_instance_valid(_aura):
		_aura.set_remaining(ratio)


func calm() -> void:
	if is_instance_valid(_aura):
		_aura.detach()
	_aura = null
	_player.set_awakened_look(false)
	ScreenFx.set_awakened(self, false)


## 컨셉을 바꿀 때 한꺼번에 거둔다.
func vanish() -> void:
	calm()
	_drop_form()
	if is_instance_valid(_coil):
		_coil.queue_free()
	queue_free()


## 이동 속도가 늘어난 동안 달리는 발밑에 물살이 인다.
func _process(delta: float) -> void:
	_update_scales(delta)
	if _player.concept.move_speed_mult() <= 1.0 or absf(_player.velocity.x) < 1.0 or not _player.is_on_floor():
		return
	_wake_left -= delta
	if _wake_left > 0.0:
		return
	_wake_left = WAKE_INTERVAL
	CheongryongFx.wake(_host(), _player.global_position, signf(_player.velocity.x))


func _update_scales(delta: float) -> void:
	if _unlocking and _player.state != Player.State.SKILL:
		_unlocking = false
		if _qi.is_dragon() and _player.health > 0.0:
			# 조작을 되찾은 순간에만 발밑 매듭이 풀린다.
			SkillStroke.paint(_host(), SkillStroke.Motif.DRAIN, _player.global_position, Vector2.RIGHT, 0.25, 40.0)
	var count := _qi.qi if not _qi.is_dragon() and GameState.has_ability(&"transform") else 0
	if _shine <= 0.0 and count == _last_count and _last_facing == _player.facing:
		return
	_shine = maxf(0.0, _shine - delta / 0.45)
	_last_count = count
	_last_facing = _player.facing
	queue_redraw()


func _draw() -> void:
	if _last_count < 1:
		return
	_mantle.clear()
	var ready := _qi.can_transform()
	for i in _last_count:
		var fresh := _shine if i == _last_count - 1 else 0.0
		var x := 14.0 + sin(i * 0.92) * 5.0 + fresh * fresh * 14.0
		var at := Vector2(-x * _last_facing, 9.0 - i * 6.3)
		var tint := CheongryongFx.GREEN.lerp(Color.WHITE, maxf(fresh, 0.48 if ready else 0.0))
		for s: float in [-1.0, 1.0]:
			var tip := at + Vector2(4.0 * s, -4.8)
			_mantle.limb(at, tip, 5.0, 2.0, SkillStroke.OCEAN)
			_mantle.limb(at, tip, 3.1, 0.9, tint)
		if ready:
			_mantle.disc(at - Vector2.DOWN * 2.0, 1.0, Color.WHITE, 5)
	_mantle.draw(self)


func _on_reset_fired(gained: bool) -> void:
	if gained:
		_shine = 1.0
	CheongryongFx.reset(_host(), global_position, _orbs.take_all(), gained)


func _on_form_started() -> void:
	_unlocking = true
	_orbs.wide = true
	_coil = CoilDragon.coil(_host(), self, CheongryongFx.TRANSFORM_WAIT)
	_player.set_dragon_look(true)
	ScreenFx.set_storm(self, true)
	CheongryongFx.transform(_host(), global_position, _player.tuning.CR_DRAGON_FORM_INVULN, _player.tuning.CR_DRAGON_QI_NEEDED)


func _on_form_ended() -> void:
	_drop_form()
	if is_instance_valid(_coil):
		_coil.leave()
	_coil = null
	CheongryongFx.form_end(_host(), global_position)


func _drop_form() -> void:
	_unlocking = false
	_orbs.wide = false
	_player.set_dragon_look(false)
	ScreenFx.set_storm(self, false)
