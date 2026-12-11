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


static func attach(player: Player, gauge: CheonggiGauge, qi: DragonQi) -> DragonPresence:
	var presence := DragonPresence.new()
	presence._player = player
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
	if _player.concept.move_speed_mult() <= 1.0 or absf(_player.velocity.x) < 1.0 or not _player.is_on_floor():
		return
	_wake_left -= delta
	if _wake_left > 0.0:
		return
	_wake_left = WAKE_INTERVAL
	CheongryongFx.wake(_host(), _player.global_position, signf(_player.velocity.x))


func _on_reset_fired(gained: bool) -> void:
	CheongryongFx.reset(_host(), global_position, _orbs.take_all(), gained)


func _on_form_started() -> void:
	_orbs.wide = true
	_coil = CoilDragon.coil(_host(), self, CheongryongFx.TRANSFORM_WAIT)
	_player.set_dragon_look(true)
	ScreenFx.set_storm(self, true)
	CheongryongFx.transform(_host(), global_position)


func _on_form_ended() -> void:
	_drop_form()
	if is_instance_valid(_coil):
		_coil.leave()
	_coil = null
	CheongryongFx.form_end(_host(), global_position)


func _drop_form() -> void:
	_orbs.wide = false
	_player.set_dragon_look(false)
	ScreenFx.set_storm(self, false)
