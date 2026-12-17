class_name AzureQi
extends Node
## 패시브 '파란 기운'(E, 상시 효과). (GDD 8.2) 적이 맞았다는 신호를 듣고 디버프 청기를 터뜨리거나 새로 건다.
## 같은 공격에서는 터뜨림이 먼저이고, 새로 거는 것은 다음 공격부터다.

## 터졌다 / 새로 걸렸다. at은 문양이 떠 있던 자리 (연출용)
signal burst(target: Enemy, at: Vector2)
signal applied(target: Enemy, at: Vector2)

var _player: Player
var _tuning: Tuning
var burst_enhanced: bool = false
var burst_landed: bool = false


func setup(player: Player, struck: Signal) -> void:
	_player = player
	_tuning = player.tuning
	struck.connect(_on_struck)


func _on_struck(target: Enemy, strike: QiStrike) -> void:
	if target.debuff.burst():
		var damage: float = _burst_damage(target, strike)
		var before := target.hp
		if strike.capped:
			target.take_burst(damage, _player, true)
		else:
			target.take_damage(damage, _player, true)
		burst_enhanced = strike.enhanced
		burst_landed = target.hp < before
		burst.emit(target, target.debuff.global_position)
	elif strike.applies and target.debuff.apply():
		applied.emit(target, target.debuff.global_position)


func _burst_damage(target: Enemy, strike: QiStrike) -> float:
	var limited: bool = strike.capped and target.is_boss
	return MarkMath.burst_damage(1, strike.burst_mult, _tuning.BASE_DAMAGE, limited, target.max_hp, _tuning.BOSS_BURST_CAP)
