extends Node
## 45종과 7인 전원의 자원으로 예고와 자세를 실제 트리에 붙인다.
## 보스의 단계별 배율, 취소된 위험 표시, 표면 효과 재사용을 검사한다.
## 플레이어에게 공격을 실행하지 않으므로 피격·보상·클리어 기록을 만들지 않는다.

const ACTOR := preload("res://enemies/monster.tscn")
const BOSS := preload("res://enemies/boss.tscn")
const PLAYER := preload("res://characters/player.tscn")

var _failures := 0
var _rows := 0
var _bodies := 0
var _by_kind := {}
var _by_material := {}


func _expect(condition: bool, name_of_case: String) -> void:
	if not condition:
		_failures += 1
		push_error("적 연출 검사 실패 · " + name_of_case)


func run() -> int:
	var previous := SaveManager.data
	SaveManager.data = null
	var host := Node2D.new()
	add_child(host)
	var player := PLAYER.instantiate() as Player
	host.add_child(player)
	player.position = Vector2(295, 220)
	player.set_physics_process(false)
	var batch: Array[Monster] = []
	for folder: String in ["res://data/monsters", "res://data/bosses"]:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".tres"):
				continue
			var data := load(folder.path_join(file)) as MonsterData
			var actor := (BOSS if data is BossData else ACTOR).instantiate() as Monster
			actor.data = data
			host.add_child(actor)
			actor.set_physics_process(false)
			actor.position = Vector2(200 + batch.size() * 18, 220)
			actor._player = player
			batch.append(actor)
			_bodies += 1
			var surface := actor.impact_material()
			_expect(surface != &"", file + " 재질")
			_by_material[surface] = true
			actor._recoil(8.0, player, false)
			var trace: Node2D = actor._impact_trace
			actor._recoil(1.0, player, true)
			_expect(trace == actor._impact_trace and trace.visible, file + " 접점 재사용")
			if batch.size() == 9:
				await _exercise(batch)
				batch.clear()
	if not batch.is_empty():
		await _exercise(batch)
	_expect(_bodies == 52 and _rows == 171 and _by_kind.size() == 19, "전체 자원과 동작 수")
	_expect(_by_material.size() == 8, "표면 재질 수")
	print("OPPONENT_CHECKS roster=%d rows=%d kinds=%d materials=%d" % [_bodies, _rows, _by_kind.size(), _by_material.size()])
	host.queue_free()
	await get_tree().process_frame
	SaveManager.data = previous
	return _failures


func _exercise(batch: Array[Monster]) -> void:
	var done := false
	var index := 0
	while not done:
		done = true
		for actor in batch:
			var data: MonsterData = actor.data
			var cursor := index
			var lists := [data.moves]
			if data is BossData:
				lists.append_array([data.phase2_moves, data.phase3_moves, data.alt_moves])
			for list_index in lists.size():
				var moves: Array[MonsterMove] = lists[list_index]
				if cursor >= moves.size():
					cursor -= moves.size()
					continue
				done = false
				var move := moves[cursor]
				actor.use_moves(moves)
				if actor is Boss:
					actor.telegraph_scale = pow(data.phase2_telegraph, list_index) if list_index in [1, 2] else 1.0
					if cursor == 0:
						actor._unfold(list_index + 1 if list_index < 3 else 0)
				actor._start_windup(cursor)
				var seconds := move.telegraph * actor.telegraph_scale
				_expect(is_equal_approx(actor._phase_left, seconds), String(data.id) + " 예고 시간")
				actor._windup(seconds * 0.55)
				actor._update_visual()
				var visual := actor._visual as MonsterVisual
				_expect(visual.move_kind == move.kind and actor._telegraph.visible, String(data.id) + " 준비")
				_by_kind[move.kind] = true
				_rows += 1
				break
		await get_tree().process_frame
		for actor in batch:
			if actor.phase != Monster.Phase.WINDUP:
				continue
			var markers := actor._warnings.duplicate()
			actor._cancel_windup()
			for marker: Node in markers:
				_expect(marker.is_queued_for_deletion(), String(actor.data.id) + " 위험 표시 취소")
			_expect(not actor._telegraph.visible and actor._visual._warning == 0.0, String(actor.data.id) + " 예고 해제")
			actor._visual.strike()
			actor._update_visual()
		index += 1
		await get_tree().process_frame
	for actor in batch:
		actor.queue_free()
	await get_tree().process_frame
