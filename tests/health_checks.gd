extends Node
## 실전 플레이어에게 피격을 전달하고 모든 적의 공격 분류를 살펴본다.

var _failed := 0
var _deaths := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failed += 1
		push_error("체력 검사 실패 · %s" % label)


func run() -> int:
	var previous := SaveManager.data
	var assisted := Settings.assist
	SaveManager.data = SaveData.fresh(GameState.CONCEPT_HYEOLWOL)
	Settings.assist = false
	var arena := Node2D.new()
	add_child(arena)
	var p := (preload("res://characters/player.tscn") as PackedScene).instantiate() as Player
	arena.add_child(p)
	p.died.connect(func() -> void: _deaths += 1)
	_check(p.max_health == 100 and p.health == 100 and Room.saved_max_health() == 100, "시작 체력")
	_check(not p.take_hit(null, 0) and p.invulnerable_left == 0, "예고만 있는 공격")
	for hit in range(1, 14):
		p.invulnerable_left = 0.0
		_check(p.take_hit(null) and p.health == maxi(0, 100 - 8 * hit), "일반 공격 %d회" % hit)
		_check(not p.take_hit(null), "피격 무적 중 중복 타격")
		_check(_deaths == int(hit == 13), "13회째 사망 신호 한 번")
	_check_regen(p)
	p.set_health(100)
	var boss := (preload("res://enemies/boss.tscn") as PackedScene).instantiate() as Boss
	boss.data = preload("res://data/bosses/hanbaek.tres")
	arena.add_child(boss)
	boss._player = p
	boss._move = boss.data.moves[1]
	_check(boss._move.kind == MonsterMove.Kind.SLAM, "한백의 내려찍기 선택")
	p.invulnerable_left = 0.0
	boss._hurt_player()
	_check(p.health == 84, "한백의 내려찍기 직격")
	for expected in [92, 100, 100]:
		var orb := HealthOrb.new()
		arena.add_child(orb)
		orb._take(p)
		_check(p.health == expected, "구슬 회복과 최대 체력 제한")
	Settings.assist = true
	p.invulnerable_left = 0.0
	p.take_hit(null)
	_check(p.health == 96, "피해 감소 시 일반 피해 4")
	p.invulnerable_left = 0.0
	boss._hurt_player()
	_check(p.health == 88, "피해 감소 시 강공격 8")
	_check_moves(boss)
	SaveManager.data.health_pills_bought = 10
	for i in 5:
		SaveManager.data.take_health_item(str(i))
	SaveManager.data.equipped.append("heart")
	_check(Room.saved_max_health() == 260, "탐험·단심환·산삼 뿌리 중첩")
	SaveManager.data = previous
	Settings.assist = assisted
	arena.queue_free()
	return _failed


func _check_regen(p: Player) -> void:
	p._regenerate_health(5.0)
	_check(p.health == 0 and p.regen_elapsed == 0, "사망 뒤에는 자동 회복 없음")
	p.set_health(100)
	p._regenerate_health(10.7)
	p.invulnerable_left = 0.0
	p.take_hit(null)
	for i in 59:
		p._regenerate_health(1.0 / 60.0)
	_check(p.health == 92, "최대 체력에서 회복 시간을 쌓지 않음")
	p._regenerate_health(1.0 / 60.0)
	_check(p.health == 92.5, "60프레임 후 0.5 HP 회복")
	p._regenerate_health(0.75)
	p.invulnerable_left = 0.0
	p.take_hit(null)
	p._regenerate_health(0.25)
	_check(p.health == 85, "추가 피격에도 회복 주기 유지")
	p._regenerate_health(3.5)
	_check(p.health == 86.5 and is_equal_approx(p.regen_elapsed, 0.5), "여러 초 처리와 잔여 시간")
	p.set_health(99.5)
	p._regenerate_health(2.0)
	_check(p.health == 100 and p.regen_elapsed == 0.0, "최대 체력에서 정지")
	p.set_health(192, 200)
	for i in 960:
		p._regenerate_health(1.0 / 60.0)
	_check(p.health == 200, "강화 후에도 16초에 8 HP")
	p.set_health(100, 100)


func _check_moves(boss: Boss) -> void:
	var normal := Monster.new()
	var moves := 0
	var heavy := 0
	for folder in ["res://data/monsters", "res://data/bosses"]:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".tres"):
				continue
			var data := load(folder.path_join(file)) as MonsterData
			var list := data.moves.duplicate()
			if data is BossData:
				list.append_array(data.phase2_moves)
				list.append_array(data.phase3_moves)
				list.append_array(data.alt_moves)
			for move: MonsterMove in list:
				var strong: bool = data is BossData and move.kind == MonsterMove.Kind.SLAM
				var actor: Monster = boss if data is BossData else normal
				_check(actor.direct_damage(move) == (16 if strong else 8), file)
				moves += 1
				heavy += int(strong)
	normal.free()
	var shot := EnemyProjectile.new()
	_check(shot.damage == 8, "수련장 투사체")
	shot.free()
	_check(moves == 171 and heavy == 6, "공격 분류 수")
	print("HEALTH_CHECKS moves=%d heavy=%d deaths=%d" % [moves, heavy, _deaths])
