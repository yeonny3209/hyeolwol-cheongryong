extends Node
## 적의 공격 결정·예고·하늬 신호만 검사한다. 방·세이브·실제 조작과 분리해 한 물리 틱 안에서 진행한다.

const MONSTER: PackedScene = preload("res://enemies/monster.tscn")
const BOSS: PackedScene = preload("res://enemies/boss.tscn")
const HANBAEK: BossData = preload("res://data/bosses/hanbaek.tres")
const CHEONGWAN: BossData = preload("res://data/bosses/cheongwan.tres")
const CHEONGONG: BossData = preload("res://data/bosses/cheongong.tres")
const Intent = preload("res://enemies/attack_intent.gd")

var _errors: int = 0
var _openings: int = 0


func run() -> int:
	var host := Node2D.new()
	add_child(host)
	var player := Player.new()
	player.health = Enemy.DEFAULT_TUNING.PLAYER_MAX_HEALTH
	_check_queue(host, player)
	_check_sweep(host, player)
	_check_rain(host, player)
	host.free()
	player.free()
	return _errors


func _check_queue(host: Node2D, player: Player) -> void:
	var attack := MonsterMove.new()
	var kind := MonsterData.new()
	kind.moves.append(attack)
	var pair: Array[Monster] = []
	for side: int in [-1, 1]:
		var actor := MONSTER.instantiate() as Monster
		actor.data = kind
		actor.position.x = side * attack.reach.x * 0.5
		host.add_child(actor)
		actor._player = player
		actor._cooldowns.fill(0.0)
		actor.phase = Monster.Phase.CHASE
		actor._chase(0.0)
		pair.append(actor)
	_expect(pair[0].phase == Monster.Phase.WINDUP and pair[1].waiting_for_gap, "동시에 닿는 두 검의 예고 순서")
	_expect(pair[0].attack_rect().intersects(pair[0].player_rect()), "예고 상자와 단풍의 위치")
	pair[0]._cancel_windup()
	pair[1]._chase(0.0)
	_expect(not pair[1].waiting_for_gap and pair[1].phase == Monster.Phase.WINDUP, "먼저 예고한 적이 멈추면 대기 해제")
	var box := Rect2(-10, -10, 20, 20)
	_expect(Intent.passes(box, Vector2(-100, 0), Vector2(100, 0), Vector2(0.9, 1.1)), "구간 중 날아오는 탄과 교차")
	_expect(not Intent.passes(box, Vector2(-100, 0), Vector2.LEFT, Vector2(0.9, 1.1)), "멀어지는 탄은 방해하지 않음")
	for actor in pair:
		actor.free()


func _check_sweep(host: Node2D, player: Player) -> void:
	var boss := BOSS.instantiate() as Boss
	boss.data = HANBAEK
	host.add_child(boss)
	boss._player = player
	boss.opening.connect(_opened)
	boss._move = HANBAEK.phase2_moves[0]
	boss._beats_left = boss._move.count - 1
	boss._end_active()
	_expect(_openings == 0, "겹파동 사이에 성급한 지금 신호가 없음")
	boss._beats_left = 0
	boss._try_opening()
	boss._try_opening()
	_expect(_openings == 1, "마지막 파동 뒤 하나의 틈에 신호 한 번")
	boss.data = CHEONGWAN
	boss._move = CHEONGWAN.moves[0]
	boss._send_waves()
	_expect(boss._last_wave.damage == 8 and boss.direct_damage(boss._move) == 16, "후반 보스의 광역 파동과 직접 타격 구분")
	boss.free()


func _check_rain(host: Node2D, player: Player) -> void:
	var boss := BOSS.instantiate() as Boss
	boss.data = CHEONGONG
	host.add_child(boss)
	boss._player = player
	boss._start_windup(0)
	_expect(boss.lightning_cue() in boss._spots, "하늬는 실제 낙뢰 자리만 안내")
	var marker: Node = boss._warnings[0]
	boss._cancel_windup()
	_expect(marker.is_queued_for_deletion() and boss.lightning_cue() == Vector2.INF, "공격 취소와 동시에 예고 제거")
	boss.free()


func _opened(_actor: Monster) -> void:
	_openings += 1


func _expect(ok: bool, label: String) -> void:
	if not ok:
		push_error("전투 예고 검사 실패 · " + label)
		_errors += 1
