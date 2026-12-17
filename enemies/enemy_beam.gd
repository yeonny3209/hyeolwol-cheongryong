class_name EnemyBeam
extends Node2D
## 앞으로 길게 뻗는 줄기(물줄기, 바람 줄기). 먼저 가는 예고선을 긋고(warn), 그다음 굵은 줄기가 active초 동안 머문다.
## 줄기는 쏜 자리의 높이에 가로로 뻗으므로 뛰어오르거나 아래로 피한다.

const Edge = preload("res://enemies/danger_edge.gd")
const PLAYER_HALF: Vector2 = Vector2(12, 40)
const FADE: float = 0.15
const WARN_COLOR: Color = Color(1.0, 0.84, 0.36)

var direction: int = 1
var length: float = 400.0
var thickness: float = 20.0
var warn: float = 0.7
var active: float = 0.5
var damage: float = Enemy.DEFAULT_TUNING.ENEMY_ATTACK_DAMAGE
var source: Enemy
var tint: Color = Color(0.6, 0.9, 1.0)
var _left: float = 0.0
var _firing: bool = false
var _hit_done: bool = false


static func spawn(host: Node, from: Vector2, toward: int, reach: Vector2, warn_time: float, active_time: float, by: Enemy, hurt: float, color: Color) -> EnemyBeam:
	var beam := EnemyBeam.new()
	beam.direction = toward
	beam.length = reach.x
	beam.thickness = reach.y
	beam.warn = warn_time
	beam.active = active_time
	beam.source = by
	beam.damage = hurt
	beam.tint = color
	host.add_child(beam)
	beam.global_position = from
	return beam


func _ready() -> void:
	add_to_group(&"hostile_hazards")
	z_index = 10
	material = FxKit.unshaded()
	_left = warn


func _physics_process(delta: float) -> void:
	# 쏜 적이 쓰러지거나 묶이면 예고 중인 줄기도 사라진다
	if not _firing and (not is_instance_valid(source) or source.is_dead or source.is_bound()):
		queue_free()
		return
	_left -= delta
	if not _firing and _left <= 0.0:
		_firing = true
		_left = active + FADE
		ScreenFx.shake(self, 0.25)
	if _firing:
		_hurt_player()
		if _left <= 0.0:
			queue_free()
			return
	queue_redraw()


func _area() -> Rect2:
	var x: float = global_position.x if direction > 0 else global_position.x - length
	return Rect2(x, global_position.y - thickness * 0.5, length, thickness)


func _hurt_player() -> void:
	if _hit_done or _left < FADE:
		return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return
	var body := Rect2(player.global_position - PLAYER_HALF, Vector2(PLAYER_HALF.x * 2.0, PLAYER_HALF.y))
	if _area().intersects(body):
		_hit_done = true
		player.take_hit(source if is_instance_valid(source) else null, damage, false, Vector2(body.get_center().x - direction * PLAYER_HALF.x, global_position.y))


func _draw() -> void:
	var d: float = float(direction)
	if not _hit_done and (not _firing or _left >= FADE):
		Edge.draw(self, global_position, Vector2(d, 0), MonsterMove.Kind.BEAM)
	if not _firing:
		var progress: float = 1.0 - _left / maxf(warn, 0.01)
		var blink: float = 0.8 + 0.2 * GameState.flash_scale * sin((warn - _left) * 20.0)
		var edge := Color(0.08, 0.05, 0.02, 0.54)
		var rim := Color(WARN_COLOR, 0.3 + 0.57 * progress)
		var pressure := 4.0 + thickness * 0.46 * (1.0 - progress)
		draw_arc(Vector2.ZERO, pressure, 0, TAU, 18, edge, 4.0)
		draw_arc(Vector2.ZERO, pressure, 0, TAU, 18, rim, 1.7)
		for side: int in [-1, 1]:
			var line := Vector2(0.0, side * thickness * 0.5)
			var end := line + Vector2(length * d, 0.0)
			var inward := Vector2(length * 0.5 * d, 0)
			draw_line(line, end, edge, 2.6)
			draw_line(line, line + inward * progress, rim)
			draw_line(end, end - inward * progress, rim)
		draw_line(Vector2.ZERO, Vector2(length * d, 0), Color(0.08, 0.05, 0.02, 0.45), 3.0)
		draw_line(Vector2.ZERO, Vector2(length * d, 0), Color(WARN_COLOR, (0.25 + 0.5 * progress) * blink), 1.0)
		return
	var fade: float = clampf(_left / FADE, 0.0, 1.0)
	var wobble: float = sin(_left * 40) * 1.5 * GameState.flash_scale
	var half: float = thickness * 0.5
	for side: int in [-1, 1]:
		var lip := Vector2(0, side * half)
		draw_line(lip, lip + Vector2(d * length, 0), Color(0.09, 0.045, 0.045, fade), 3.5)
		draw_line(lip, lip + Vector2(d * length, 0), Color(WARN_COLOR, fade), 1.0)
	draw_rect(Rect2(Vector2(0, -half - 3.0), Vector2(length * d, half * 2.0 + 6.0)).abs(), Color(tint, 0.25 * fade))
	draw_rect(Rect2(Vector2(0, -half), Vector2(length * d, half * 2.0)).abs(), Color(tint, 0.75 * fade))
	draw_rect(Rect2(Vector2(0, -half * 0.35 + wobble), Vector2(length * d, half * 0.7)).abs(), Color(1, 1, 1, 0.85 * fade))
	for i in 8:
		var x := fposmod(i / 8.0 - _left * 1.2, 1.0) * length * d
		var point := Vector2(x, 0)
		var teeth := PackedVector2Array([point + Vector2(-d * 5, -half), point, point + Vector2(-d * 5, half)])
		draw_polyline(teeth, Color(WARN_COLOR, fade * 0.7), 1.2)
