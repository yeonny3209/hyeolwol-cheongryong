extends CanvasLayer
## 설정을 켠 동안에만 단풍에 붙는다. 방을 옮기거나 끄면 기록과 구독도 함께 사라진다.
## 피해량은 공격별 배율을 다시 계산하지 않고 실제로 깎인 체력을 합친다. (GDD 3.5·6)

const INPUTS: Array[StringName] = [
	&"jump", &"dash", &"guard", &"attack", &"skill_q", &"skill_f", &"skill_g",
	&"skill_shift", &"skill_r", &"transform"
]
const STATE_NAMES := ["지상", "공중", "대시", "공격", "기술", "사다리", "막기"]
const PHASE_NAMES := ["대기", "추격", "예고", "공격", "빈틈"]
const PANEL_WIDTH := 226.0
const ROW := 13.0
const MARGIN := 6.0
const INK := Color(0.025, 0.044, 0.072, 0.91)
const MINT := Color(0.43, 1.0, 0.84)
const GOLD := Color(1.0, 0.84, 0.42)
const DANGER := Color(1.0, 0.32, 0.30)
const HISTORY := 5

var _canvas := Control.new()
var _events: Array[String] = []
var _tick: int = 0
var _hit_frame: int = -1
var _hit_area: Rect2
var _contacts: Array[Vector2] = []
var _contact_tick: int = -1
var _total: float = 0.0
var _elapsed: float = 0.0
var _scaled: float = 0.0
var _measuring: bool = false
var _last_hit: String = "첫 적중 대기"
var _latest_reset: String = ""
var _last_state: int = -1
var _last_concept: ConceptBase
@onready var _p: Player = get_parent() as Player


func _ready() -> void:
	layer = 16
	# 한 물리 틱 안에서 입력 → 소비 → 판정 순서를 그대로 남긴다.
	process_physics_priority = -1
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_paint)
	_p.combat_event.connect(_record)
	_p.melee_checked.connect(_melee)
	_p.blade_contact.connect(_on_contact)
	GameState.skill_used.connect(_skill)
	GameState.cooldown_reset.connect(_reset)
	GameState.mark_consumed.connect(_marks)
	GameState.cheonggi_changed.connect(_qi)
	GameState.combat_damage.connect(_damage)
	GameState.hit_stop_changed.connect(_stop)
	_last_concept = _p.concept


func _physics_process(delta: float) -> void:
	if _last_concept != _p.concept:
		_last_concept = _p.concept
		_measuring = false
		_total = 0.0
		_elapsed = 0.0
		_scaled = 0.0
		_latest_reset = ""
		_last_hit = "첫 적중 대기"
		_events.clear()
	_tick += 1
	if _measuring:
		_scaled += delta
		_elapsed += delta / maxf(Engine.time_scale, GameState.HIT_STOP_SCALE)
	for action in INPUTS:
		if Input.is_action_just_pressed(action):
			var locked: bool = (action.begins_with("skill_") or action == &"transform") and not GameState.has_ability(action)
			_record(("미해금 " if locked else "입력 ") + String(action))
		elif Input.is_action_just_released(action) and action in [&"guard", &"jump"]:
			_record("놓음 " + String(action))


func _process(_delta: float) -> void:
	if _last_state != _p.state:
		if _last_state in [Player.State.ATTACK, Player.State.DASH] and _p.state in [Player.State.GROUND, Player.State.AIR]:
			_record("조작 복귀")
		_last_state = _p.state
	_canvas.queue_redraw()


func _record(label: String) -> void:
	_events.push_front("%df   %s" % [_tick, label])
	if _events.size() > HISTORY:
		_events.pop_back()


func _melee(area: Rect2, hits: int) -> void:
	_hit_area = area
	_hit_frame = _tick
	_record("근접 판정 · %d명" % hits)


func _on_contact(at: Vector2, primary: bool) -> void:
	if _contact_tick != _tick:
		_contacts.clear()
		_contact_tick = _tick
	if primary:
		_contacts.push_front(at)
	else:
		_contacts.append(at)


func _skill(action: StringName) -> void:
	_record("사용 " + String(action))


func _reset(action: StringName) -> void:
	# 청기 초기화가 스킬마다 신호를 보내더라도 같은 프레임의 기록은 묶는다.
	var stamp: String = "%df" % _tick
	if not _latest_reset.begins_with(stamp + " "):
		_latest_reset = stamp + " 초기화"
		_record("쿨타임 초기화")
	_latest_reset += " " + String(action).trim_prefix("skill_").to_upper()


func _marks(_target: Node, count: int) -> void:
	_record("표식 소모 %d" % count)


func _qi(value: int) -> void:
	_record("청기 %d" % value)


func _stop(active: bool) -> void:
	_record("히트 스톱 시작" if active else "히트 스톱 끝")


func _damage(target: Node2D, attempted: float, applied: float) -> void:
	_measuring = _measuring or applied > 0.0
	_total += applied
	var label: String = String(target.name)
	if target is Monster:
		label = (target as Monster).data.display_name
	_last_hit = "%s  %.1f → %.1f" % [label, attempted, applied]
	_record("실효 피해 %.1f" % applied)


func _seconds(seconds: float) -> String:
	return "%.3fs / %.1ff" % [seconds, seconds * Engine.physics_ticks_per_second]


func _buffers() -> String:
	var pending: Dictionary[StringName, float] = _p.concept.buffered_skills()
	pending[&"점프"] = _p._jump_buffer_left
	pending[&"대시"] = _p._dash_buffer_left
	pending[&"공격"] = _p._attack_buffer_left
	pending[&"막기"] = _p._guard_buffer_left
	var entries: PackedStringArray = []
	for key: StringName in pending:
		if pending[key] > 0.0:
			entries.append("%s %.1ff" % [String(key).trim_prefix("skill_"), pending[key] * Engine.physics_ticks_per_second])
	return "예약   " + ("없음" if entries.is_empty() else "  ".join(entries))


func _timing_rows(rows: Array[String]) -> void:
	var phase: String = STATE_NAMES[_p.state]
	match _p.state:
		Player.State.ATTACK:
			phase += " %d타  %s  %s" % [_p.attack_index() + 1, "뒤" if _p._attack_hit_done else "앞", _seconds(_p._attack_time)]
		Player.State.DASH:
			phase += "  남음 " + _seconds(_p._dash_time_left)
		Player.State.SKILL:
			phase += "  후딜 " + _seconds(_p._skill_recovery_left)
		Player.State.GUARD:
			phase += "  남음 " + _seconds(_p._guard_left)
	rows.append(phase)
	rows.append(_buffers())
	rows.append("무적  %s" % _seconds(_p.invulnerable_left))
	var lock: String = "기술 잠김" if _p.is_skill_locked() else "기술 허용"
	rows.append("%s   막기 대기 %.2fs" % [lock, _p._guard_cooldown_left])
	rows.append_array(_events)


func _damage_rows(rows: Array[String]) -> void:
	var dps: float = _total / _elapsed if _elapsed > 0.0 else 0.0
	rows.append("DPS  %.1f     실효 합계 %.1f" % [dps, _total])
	rows.append("경과 %.2fs   게임 %.2fs" % [_elapsed, _scaled])
	rows.append(_last_hit)
	var resources: PackedStringArray = []
	for gauge in _p.concept.gauges():
		var label: String = "청기" if gauge.shape == &"drop" else "용의 기운"
		resources.append("%s %d/%d" % [label, gauge.count, gauge.max])
	for slot in _p.concept.skill_cooldowns():
		if slot.get("active", false):
			resources.append("%s %.1fs" % [slot.label, slot.left])
	if not resources.is_empty():
		rows.append("   ".join(resources))
	if not _latest_reset.is_empty():
		rows.append(_latest_reset)


func _paint() -> void:
	if not is_instance_valid(_p) or not is_instance_valid(_p.concept):
		return
	var mode := Settings.combat_debug
	if mode in [Settings.CombatDebugMode.SHAPES, Settings.CombatDebugMode.ALL]:
		_shapes()
	if mode == Settings.CombatDebugMode.SHAPES:
		return
	var device: String = "터치" if InputRouter.using_touch else ("패드" if InputRouter.using_pad else "키보드")
	var rows: Array[String] = ["전투 기록   %df    %s" % [_tick, device]]
	if mode in [Settings.CombatDebugMode.DAMAGE, Settings.CombatDebugMode.ALL]:
		_damage_rows(rows)
	if mode in [Settings.CombatDebugMode.TIMING, Settings.CombatDebugMode.ALL]:
		_timing_rows(rows)
	if mode in [Settings.CombatDebugMode.DAMAGE, Settings.CombatDebugMode.ALL]:
		var field := _p.contact_fx
		var voices := Sfx.stats()
		if not field.latest.is_empty():
			rows.append(field.latest)
		rows.append("접점 %d   대표 %d   잔여 %d   진동 %d" % [field.contacts, field.groups, field.count(), InputRouter.pulses_played])
		var active := 0
		var discarded := 0
		for path in [FxField.NAME_GLOW, FxField.NAME_SOLID]:
			var layer_fx := _p.get_parent().get_node_or_null(NodePath(path)) as FxField
			if layer_fx != null:
				active += layer_fx._pos.size()
				discarded += layer_fx.dropped
		rows.append("입자 %d   생략 %d   광원 %d   파동 %d" % [active, discarded + field.reduced, get_tree().get_node_count_in_group(FxLight.GROUP), ScreenFx.of(_p)._shocks.size()])
		rows.append("소리 %d/%d   교체 %d   천장 근접 %d" % [voices.played, voices.calls, voices.stolen, voices.limiting])
		rows.append("재생 %d   긴 소리 %d   억제 %d   %.1f dB" % [voices.active, voices.long, voices.ducked, voices.peak_db])
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var right: bool = _p.get_global_transform_with_canvas().origin.x < viewport_size.x * 0.5
	var pos := Vector2(viewport_size.x - PANEL_WIDTH - MARGIN if right else MARGIN, 61.0)
	var pitch := minf(ROW, (viewport_size.y - pos.y - 28.0) / rows.size())
	_canvas.draw_rect(Rect2(pos, Vector2(PANEL_WIDTH, pitch * rows.size() + MARGIN * 2.0)), INK)
	_canvas.draw_rect(Rect2(pos, Vector2(PANEL_WIDTH, 1.0)), MINT)
	for i in rows.size():
		var tone: Color = MINT if i == 0 else (GOLD if rows[i].begins_with("DPS") else MenuType.PAPER)
		_canvas.draw_string(MenuType.TEXT, pos + Vector2(MARGIN, 15.0 + i * pitch), rows[i], HORIZONTAL_ALIGNMENT_LEFT, PANEL_WIDTH - MARGIN * 2.0, 10, tone)


func _box(rect: Rect2, color: Color, filled: bool = false) -> void:
	if not rect.has_area():
		return
	var screen: Rect2 = _p.get_canvas_transform() * rect
	if filled:
		_canvas.draw_rect(screen, Color(color, 0.19))
	_canvas.draw_rect(screen, color, false, 1.0)


func _body(body: CollisionObject2D, color: Color) -> void:
	var hit := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if hit != null and hit.shape != null and not hit.disabled:
		_box(hit.global_transform * hit.shape.get_rect(), color)


func _shapes() -> void:
	var camera := _p.get_canvas_transform()
	for effect in get_tree().get_nodes_in_group(CheongryongFx.LINGER_GROUP):
		if effect is WaterWave and effect._broken_for < 0.0:
			_box(effect.swept_area, MINT)
		elif effect is Waterfall and effect._ticks_done < effect._tick_count:
			var origin: Vector2 = camera * effect.global_position
			_canvas.draw_arc(origin, effect._radius * camera.x.length(), 0, TAU, 40, MINT, 1.0)
			_canvas.draw_string(MenuType.TEXT, origin + Vector2(4, -6), "%d / %d" % [effect._ticks_done, effect._tick_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MINT)
	for mark in _p.contact_fx._marks:
		if mark.style >= Player.ContactField.Style.GALE:
			continue
		var p: Vector2 = camera * mark.point
		_canvas.draw_line(p, p + mark.axis * 12.0, MINT, 1.2)
		_canvas.draw_circle(p, 4.0 if mark.detail else 2.5, GOLD if mark.detail else MINT, false, 1.3)
	_body(_p, Color.WHITE if _p.invulnerable_left > 0.0 else MINT)
	if _hit_frame == _tick or (_hit_frame >= 0 and GameState._hit_stop_active and _p.state == Player.State.ATTACK and _p._attack_hit_done):
		_box(_hit_area, MINT, true)
		if _contact_tick == _hit_frame:
			for i in _contacts.size():
				var at: Vector2 = _p.get_canvas_transform() * _contacts[i]
				var ink := GOLD if i == 0 else MINT
				_canvas.draw_circle(at, 4.0, INK)
				_canvas.draw_line(at + Vector2.LEFT * 3.0, at + Vector2.RIGHT * 3.0, ink)
				_canvas.draw_line(at + Vector2.UP * 3.0, at + Vector2.DOWN * 3.0, ink)
	elif _p.state == Player.State.ATTACK and not _p._attack_hit_done:
		_box(_p.melee_rect(_p._attack_steps[_p.attack_index()]), GOLD)
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_visible_in_tree():
			continue
		_body(enemy, Color.SKY_BLUE)
		var status: String = "%.1f HP" % enemy.hp
		if enemy.mark.count > 0:
			status += "  표식 %d" % enemy.mark.count
		if enemy.debuff.active:
			status += "  청기"
		if enemy is Monster:
			var mob := enemy as Monster
			var active: bool = mob.phase == Monster.Phase.ACTIVE
			_box(mob.attack_rect(), DANGER if active else GOLD, active)
			status += "  " + ("공격 대기" if mob.waiting_for_gap else PHASE_NAMES[mob.phase])
			if mob.phase in [Monster.Phase.WINDUP, Monster.Phase.ACTIVE, Monster.Phase.RECOVER]:
				status += " %.2fs" % maxf(0.0, mob._phase_left)
			if mob is Boss:
				status += " P%d" % (mob as Boss).stage
		var at: Vector2 = enemy.get_global_transform_with_canvas().origin + Vector2.DOWN * 12.0
		MenuType.write_over_art(_canvas, MenuType.TEXT, status, at, 10, Color.WHITE, 3)
	for hazard in get_tree().get_nodes_in_group(&"hostile_hazards"):
		if hazard.is_queued_for_deletion():
			continue
		if hazard is EnemyProjectile:
			var center: Vector2 = (hazard as EnemyProjectile).get_global_transform_with_canvas().origin
			_canvas.draw_circle(center, EnemyProjectile.SIZE * 0.5, DANGER, false, 1.0)
		elif hazard is GroundWave:
			var wave := hazard as GroundWave
			if wave._hit_done:
				continue
			var size := Vector2(GroundWave.HALF_WIDTH * 2.0, wave.height)
			_box(Rect2(wave.global_position - Vector2(GroundWave.HALF_WIDTH, wave.height), size), DANGER, true)
		elif hazard is GroundBurst:
			var burst := hazard as GroundBurst
			if not burst._hit_done:
				_box(burst.attack_rect(), DANGER if burst._rising else GOLD, burst._rising)
		elif hazard is EnemyBeam:
			var beam := hazard as EnemyBeam
			if not beam._hit_done and (not beam._firing or beam._left >= EnemyBeam.FADE):
				_box(beam._area(), DANGER if beam._firing else GOLD, beam._firing)
