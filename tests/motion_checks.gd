extends Node
## 물리 틱의 시각이 같다면 화면을 그린 간격에 관계없이 칼끝은 같은 접점에 와야 한다.

const PLAYER := preload("res://characters/player.tscn")
var _failures := 0


func _check(ok: bool, reason: String) -> void:
	if not ok:
		_failures += 1
		push_error("기본 검 동작 · " + reason)


func run() -> int:
	var previous := GameState.concept
	var arena := Node2D.new()
	add_child(arena)
	var floor_block := TestBlock.new()
	floor_block.position = Vector2(0, 250)
	floor_block.size = Vector2(640, 40)
	floor_block.collision_layer = 4
	arena.add_child(floor_block)
	for concept in [GameState.CONCEPT_PLAIN, GameState.CONCEPT_HYEOLWOL, GameState.CONCEPT_CHEONGRYONG]:
		GameState.concept = concept
		var player := PLAYER.instantiate() as Player
		player.position = Vector2(200, 250)
		arena.add_child(player)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(player.is_on_floor(), "지상 자세")
		for i in player._attack_steps.size():
			_sample(player, i)
		player.queue_free()
		await get_tree().process_frame
	GameState.concept = previous
	arena.queue_free()
	await get_tree().process_frame
	return _failures


func _sample(p: Player, i: int) -> void:
	var v := p._visual
	var step := p._attack_steps[i]
	var hit := ceilf(step.hit_time * 60.0 - 0.0001) / 60.0
	var contact := Vector2.ZERO
	for facing: int in [-1, 1]:
		p.face(facing)
		p.state = Player.State.ATTACK
		p._attack_index = i
		p._attack_time = step.hit_time * 0.4
		v._update_pose(1.0 / 60.0)
		p._attack_time = hit
		p.melee_checked.emit(p.melee_rect(step), 1 if facing == 1 else 0)
		v._update_pose(1.0 / 30.0 if facing == 1 else 1.0 / 120.0)
		var pose := v._pose
		var a := v._leg(pose.front_leg)
		var b := v._leg(pose.back_leg)
		_check(is_equal_approx(a[1].y, b[1].y), "접촉 시 두 발 높이")
		var hip := PlayerVisual.HIP + Vector2(pose.hip_x, v._sink(a, b))
		var hand := hip + Vector2(1.5, 2.0 - PlayerVisual.TORSO).rotated(pose.lean) + pose.front_hand
		var tip := hand + Vector2.from_angle(pose.blade) * (PlayerVisual.BLADE_LENGTH + 2.4)
		_check(tip.x >= step.reach and absf(tip.y) < step.height * 0.5, "검끝이 판정 높이를 벗어남")
		_check((v.to_global(tip).x - p.global_position.x) * facing > 0.0, "좌우 반전")
		if facing == 1:
			_check(tip.is_equal_approx(contact), "적중·헛침 및 화면 주기에 따른 접점 불일치")
		contact = tip
		p._attack_time = lerpf(hit, step.duration, 0.4)
		v._update_pose(1.0 / 60.0)
		_check((v._pose.blade - pose.blade) * (-1.0 if i == 1 else 1.0) > 0.0, "베기 방향으로 마무리")
		p.state = Player.State.GROUND
		v._update_pose(1.0 / 60.0)
