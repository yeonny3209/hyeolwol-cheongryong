class_name GuardRing
extends Node2D
## 막기의 겉모습. 몸을 두른 고리가 남은 막기 시간만큼 줄어들고, 앞쪽에 막는 날이 선다.
## 처음 맞았을 때는 막는 법을 머리 위에 알려 준다. 한 번이라도 튕겨 내면 더 알리지 않는다.

const RADIUS: float = 24.0
const CENTER: Vector2 = Vector2(0.0, -20.0)
const FRONT_ARC: float = 0.9
const TIP_TEXT: String = "%s 꾹 눌러 막기"
## 화면 단추는 이름이 "막기"라서 위 문장에 넣으면 말이 겹친다
const TOUCH_TIP_TEXT: String = "막기 단추를 꾹 누른다"
const TIP_TIME: float = 3.0
const TIP_AT: Vector2 = Vector2(0.0, -50.0)
const TIP_SIZE: int = 10
const INK: Color = Color(0.065, 0.043, 0.09, 0.90)
const GOLD: Color = Color(1.0, 0.85, 0.43)
const READY: Color = Color(0.97, 1.0, 0.87)
const SHIELD_OFFSET: Vector2 = Vector2(17.0, -10.0)
const SHIELD: Array[Vector2] = [
	Vector2(0, -6), Vector2(5, -4), Vector2(4, 2), Vector2(0, 6),
	Vector2(-4, 2), Vector2(-5, -4), Vector2(0, -6),
]

## 이번 실행에서 한 번이라도 막기에 성공했는지
static var learned: bool = false

var _player: Player
var _tip_left: float = 0.0
var _parry_left: float = 0.0
var _ready_left: float = 0.0
var _contact: Vector2
var _incoming: Vector2
var _return_to: Vector2
var _has_trace: bool = false
var _break_left := 0.0
var _attack_origin := Vector2.ZERO


func _init(player: Player) -> void:
	_player = player
	z_index = 1


## 맞았을 때 부른다
func remind() -> void:
	if not learned:
		_tip_left = TIP_TIME


## 발사자의 위치와 실제로 닿은 위치가 다를 수 있다. 불꽃은 접점, 되짚는 빛선은 발사자를 따른다.
func parry(source: Node, contact: Vector2 = Vector2.INF) -> void:
	_break_left = 0.0
	_tip_left = 0.0
	_parry_left = _player.tuning.PARRY_INVULN
	_ready_left = 0.0
	var center: Vector2 = global_position + CENTER
	var attacker := source as Node2D
	_return_to = attacker.global_position + CENTER if is_instance_valid(attacker) else center
	_has_trace = contact.is_finite() and is_instance_valid(attacker)
	_incoming = center.direction_to(contact if contact.is_finite() else _return_to)
	if _incoming.is_zero_approx():
		_incoming = Vector2(_player.facing, 0.0)
	_contact = center + _incoming * (RADIUS - 5.0)
	_player.contact_fx.defense(_contact, _incoming, false)
	_player._visual.brace(_incoming)
	var host: Node = _player.get_parent()
	Sfx.play(&"parry")
	InputRouter.contact(ScreenFx.Hit.COUNTER)
	FxField.sparks(host, _contact, 14, _incoming, 100.0, 240.0, GOLD)
	FxLight.flash(host, _contact, GOLD, 70.0, 1.3, 0.18)
	ScreenFx.shake(self, 0.3)
	ScreenFx.kick(self, -_incoming, 5.0, ScreenFx.Hit.COUNTER)
	queue_redraw()


func break_guard(source: Node, contact: Vector2) -> void:
	_break_left = Player.HURT_POSE_TIME
	_tip_left = 0.0
	_parry_left = 0.0
	var center := global_position + CENTER
	var point := contact
	if not point.is_finite() and source is Node2D:
		point = (source as Node2D).global_position + CENTER
	var axis := center.direction_to(point) if point.is_finite() else Vector2.ZERO
	if axis.is_zero_approx():
		axis = Vector2(_player.facing, 0.0)
	_attack_origin = center + axis * (RADIUS - 5.0)
	_player.contact_fx.defense(_attack_origin, axis, true)
	Sfx.play(&"guard_break")
	queue_redraw()


func ready_again() -> void:
	_ready_left = _player.tuning.INPUT_BUFFER_TIME
	Sfx.play(&"guard_ready")
	queue_redraw()


func _process(delta: float) -> void:
	_break_left = maxf(_break_left - delta, 0.0)
	_tip_left = maxf(_tip_left - delta, 0.0)
	_parry_left = minf(maxf(_parry_left - delta, 0.0), _player.invulnerable_left)
	_ready_left = maxf(_ready_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _break_left > 0.0:
		var amount := _break_left / Player.HURT_POSE_TIME
		var origin := to_local(_attack_origin)
		for i in 2:
			var offset := Vector2(1.0, 0.4) * (1.0 + (1.0 - amount) * 7.0) * (1 if i == 0 else -1)
			var half := PackedVector2Array()
			for j in 4:
				half.append(origin + offset + SHIELD[i * 3 + j] * 1.35)
			draw_polyline(half, Color(INK, amount), 3.0)
			draw_polyline(half, Color(1.0, 0.37, 0.18, amount), 1.6)
	if _tip_left > 0.0 and not learned:
		var tip: String = TOUCH_TIP_TEXT if InputRouter.using_touch else TIP_TEXT % InputLabel.of(&"guard")
		MenuType.write_over_art(self, MenuType.TEXT, tip, TIP_AT, TIP_SIZE, MenuType.PAPER, 3)
	if _parry_left > 0.0:
		_draw_parry(_parry_left / _player.tuning.PARRY_INVULN)
	var wait: float = _player.guard_cooldown_fraction()
	if wait > 0.0 or (_ready_left > 0.0 and not _player.is_guarding()):
		_draw_cooldown(1.0 - wait)
	if not _player.is_guarding():
		return
	var tint: Color = ConceptLook.current().accent
	var left: float = _player.guard_fraction()
	draw_arc(CENTER, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * left, 40, INK, 3.0)
	draw_arc(CENTER, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * left, 40, tint.lightened(0.34), 1.5)
	var facing_angle: float = 0.0 if _player.facing > 0 else PI
	draw_arc(CENTER, RADIUS - 5.0, facing_angle - FRONT_ARC, facing_angle + FRONT_ARC, 16, Color(1.0, 0.96, 0.9, 0.85), 3.0)


func _draw_parry(left: float) -> void:
	draw_arc(CENTER, RADIUS - 2.0, 0, TAU, 40, Color(READY, sqrt(left)), 1.5)
	var flash: float = smoothstep(0.45, 1.0, left)
	if flash <= 0.0:
		return
	var at: Vector2 = to_local(_contact)
	if _has_trace:
		var target: Vector2 = to_local(_return_to)
		var returned := at.lerp(target, 1.0 - flash)
		draw_line(returned, target, Color(GOLD, 0.62 * flash), 1.0)
		draw_line(returned, returned.lerp(target, 0.24), Color(READY, flash), 2.1)
	var side: Vector2 = _incoming.orthogonal() * RADIUS * flash
	draw_colored_polygon(PackedVector2Array([
		at - side, at + _incoming * 5.0, at + side, at - _incoming * 2.0,
	]), Color(READY, flash))


## 식는 동안 방패의 바깥선을 따라 채운 뒤 준비되는 순간 안쪽 칼금을 닫는다.
func _draw_cooldown(progress: float) -> void:
	var at := Vector2(_player.facing * SHIELD_OFFSET.x, SHIELD_OFFSET.y)
	var steps: int = SHIELD.size() - 1
	var fill: float = progress * steps
	var edge: Color = READY if progress >= 1.0 else GOLD
	var outline := PackedVector2Array()
	for point in SHIELD:
		outline.append(at + point)
	draw_colored_polygon(outline.slice(0, steps), INK)
	draw_polyline(outline, INK, 3.0)
	for i in steps:
		var part: float = clampf(fill - i, 0.0, 1.0)
		if part > 0.0:
			draw_line(outline[i], outline[i].lerp(outline[i + 1], part), edge, 1.6)
	if progress >= 1.0:
		var k := _ready_left / maxf(_player.tuning.INPUT_BUFFER_TIME, 0.001)
		draw_arc(at, 6.5 + 5.0 * (1.0 - k), -PI, PI, 20, Color(GOLD, k), 1.0)
		draw_line(at + Vector2(-2, 1), at + Vector2(2, -2), READY, 1.6)
