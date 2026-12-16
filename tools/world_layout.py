# -*- coding: utf-8 -*-
"""세계 배치: 프롤로그 설송암(0구역) 3방과 구역 1~6의 방 10개씩, 크기, 종류, 문 연결. (GDD 3.1, 3.2)

방 크기는 지도 칸(320×180 px) 단위다. 방 위치는 첫 방에서부터 문 연결을 따라 저절로 정해진다.
link(a, "R1", b, "L3")은 a의 오른쪽 벽 1번째 줄 문과 b의 왼쪽 벽 3번째 줄 문을 잇는다 (줄은 위에서부터 0).
위아래 문은 "T0", "B2"처럼 몇 번째 칸(가로)인지 적는다.

req: 그 문까지 가려면 구역 기본 능력 말고 더 필요한 능력 (곁가지, GDD 3.1)
gate: "boss"는 그 구역 보스를 쓰러뜨려야 열리는 쇠살 문 (GDD 3.1: 다음 구역 문),
      "chosen"은 프롤로그에서 비급을 고르면 열리는 문 (설송암을 떠나는 문, GDD 2.6)
"""

# 단풍의 몸이 익히는 걸음 (2단 점프는 처음부터 쓴다, GDD 3.2)
DJ, WALL, AIR = "double_jump", "wall_climb", "air_dash"
# 하늬의 바람 능력 (GDD 3.2, 3.3). 바람 방울(SWIM)은 지금까지의 수중 이동과 같은 열쇠다.
SWIM, WREAD, FOG, WSTEPS = "swim", "wind_read", "fog_path", "wind_steps"

# 구역의 큰 줄기를 지나는 동안 이미 가진 이동 능력 (GDD 3.2 보스 보상 순서)
# 1 한백 → 바람 읽기, 2 소랑 → 벽 타기 + 안개 길, 3 청연 → 공중 대시 + 바람 방울, 4 염무 → 바람 계단
LEVEL = {
    0: frozenset({DJ}),
    1: frozenset({DJ}),
    2: frozenset({DJ, WREAD}),
    3: frozenset({DJ, WREAD, WALL, FOG}),
    4: frozenset({DJ, WREAD, WALL, FOG, AIR, SWIM}),
    5: frozenset({DJ, WREAD, WALL, FOG, AIR, SWIM, WSTEPS}),
    6: frozenset({DJ, WREAD, WALL, FOG, AIR, SWIM, WSTEPS}),
}

ZONE_NAMES = ["설송암", "풍령촌과 낙엽 고개", "월죽림", "경호 수몰 사원", "적월성", "천수문 옛터", "천문"]
# 최종 보스 천공의 번호 (GameState.FINAL_ID). 6구역 마지막 방에 있다.
FINAL_ID = 7

# 구역의 적 (data/monsters, data/bosses). 정예는 구역마다 하나, 보스는 GDD 3.5, 중간 보스는 EXTRAS(GDD 3.11)
SPECIES = {
    0: dict(ground=["sprout"], air=[], elite=None, boss=None),
    1: dict(ground=["boar", "sprout", "toad", "boar", "bell_ghost"], air=["crow", "fox_fire", "paper_charm"], elite="temple_guardian", boss="hanbaek"),
    2: dict(ground=["mist_wolf", "mist_wolf", "ghost_monk", "shadow_blade"], air=["fog_mask", "wind_spirit", "ghost_fire"], elite="bamboo_ghost", boss="sorang"),
    3: dict(ground=["stone_guard", "water_slime", "rock_crab", "water_serpent", "ghost_monk"], air=["jellyfish", "ghost_fire"], elite="river_turtle", boss="cheongyeon"),
    4: dict(ground=["spearman", "crossbowman", "cannoneer", "shield_guard", "war_hound"], air=["hawk"], elite="mace_captain", boss="yeommu"),
    5: dict(ground=["shadow_blade", "rift_knight", "corrupt_boar", "void_slime", "mist_wolf"], air=["hawk", "cliff_vulture"], elite="wind_lord", boss="mukseol"),
    6: dict(ground=["rift_knight", "void_slime", "shadow_blade", "corrupt_boar"], air=["wind_spirit", "rift_eye", "cliff_vulture"], elite="shadow_general", boss="cheongwan"),
}


class Room:
    def __init__(self, zone, num, name, w, h, kind="corridor", **opt):
        self.zone, self.num, self.name, self.w, self.h, self.kind = zone, num, name, w, h, kind
        self.id = "z%d_%02d" % (zone, num)
        self.opt = opt
        self.x = None
        self.y = None
        self.doors = []

    @property
    def path(self):
        return "res://rooms/zone_%d/%s.tscn" % (self.zone, self.id)

    @property
    def W(self):
        return self.w * 320

    @property
    def H(self):
        return self.h * 180


class Door:
    def __init__(self, room, code):
        self.room = room
        self.side = code[0]
        self.k = int(code[1:])
        self.target = None
        self.req = frozenset()
        self.gate = None

    @property
    def name(self):
        return "Door%s%d" % (self.side, self.k)


ROOMS = {}
LINKS = []


def R(zone, num, name, w, h, kind="corridor", **opt):
    room = Room(zone, num, name, w, h, kind, **opt)
    ROOMS[room.id] = room
    return room


def link(a, code_a, b, code_b, req_a=(), req_b=(), gate_a=None, gate_b=None):
    da, db = Door(a, code_a), Door(b, code_b)
    da.target, db.target = db, da
    da.req, db.req = frozenset(req_a), frozenset(req_b)
    da.gate, db.gate = gate_a, gate_b
    a.doors.append(da)
    b.doors.append(db)
    LINKS.append((da, db))


# 방마다 더하는 것 (GDD 3.7~3.11). 지형은 그대로 두고 빈 자리에 얹는다.
# merchant: 봇짐장수, quest: 부탁하는 주민, lost: 잃어버린 물건, midboss: 중간 보스, trial: 시련의 방으로 가는 틈
EXTRAS = {
    "z1_01": dict(merchant=True, quest="z1_boar"), "z1_03": dict(trial=1), "z1_06": dict(midboss="boar_king"),
    "z2_01": dict(merchant=True, quest="z2_lamp"), "z2_02": dict(lost="beads"), "z2_03": dict(trial=2), "z2_06": dict(midboss="gale_beast"),
    "z3_01": dict(merchant=True, quest="z3_crab"), "z3_03": dict(trial=3), "z3_06": dict(midboss="deep_crab"),
    "z4_01": dict(merchant=True, quest="z4_crossbow"), "z4_06": dict(trial=4, midboss="iron_archer"),
    "z5_01": dict(merchant=True, quest="z5_ledger"), "z5_02": dict(lost="ledger"), "z5_03": dict(trial=5), "z5_04": dict(midboss="rift_twin"),
    "z6_01": dict(merchant=True, quest="z6_eye"), "z6_06": dict(trial=6, midboss="lantern_monk"),
}

# 금 간 벽 뒤 숨은 방의 보물함: 구역 → (엽전, 영석, 부적)
NOOK_REWARDS = {1: (30, 0, ""), 2: (40, 0, ""), 3: (60, 1, ""), 4: (70, 1, ""), 5: (80, 1, ""), 6: (100, 2, "")}
# 항아리 하나에서 나오는 엽전
JAR_COINS = 1
# 시련의 방 끝 보물: (엽전, 영석, 부적)
TRIAL_REWARDS = {1: (60, 2, ""), 2: (80, 1, "swallow"), 3: (150, 3, ""), 4: (120, 3, ""), 5: (100, 2, "moon"), 6: (300, 4, "")}


def loop(r01, r02, r03, r04, r05, r06):
    """구역 앞부분의 고리: 큰 방(02)에서 위 길(03)과 아래 길(04)로 갈라져 수직굴(05)에서 다시 만난다.
    아래 길 04에는 지름길 쇠살 문이 있어 05 쪽에서 지렛대를 당겨야 열린다 (GDD 3.1: 구역마다 지름길 1곳 이상)."""
    link(r01, "R1", r02, "L3")
    link(r02, "R0", r03, "L1")
    link(r02, "R3", r04, "L1")
    link(r03, "R1", r05, "L0")
    link(r04, "R1", r05, "L3")
    link(r05, "R1", r06, "L1")


def build():
    # ---------------- 프롤로그: 설송암 (스킬 없는 기본 검으로 조작을 배운다, GDD 2.6) ----------------
    p01 = R(0, 1, "설송암 앞마당", 6, 2, start=0.08, mobs=0, practice_door=True, flat=True, gentle=True,
            master=0.2, dummy=0.5,
            signs=[("move", 0.13), ("jump", 0.3), ("attack", 0.42), ("dash", 0.62), ("guard", 0.74)],
            beats=[("dawn", 0.08, "enter", ""), ("crack", 0.9, "enter", "dawn")])
    p02 = R(0, 2, "산길", 8, 3, mobs=2, flat=True, gentle=True, lore=0.82,
            beats=[("first_kill", 0.5, "clear", "crack")])
    p03 = R(0, 3, "바람집", 4, 2, shelter=0.3, indoor=True, flat=True, mobs=0, master=0.74, mark=("Chosen", 0.5),
            signs=[("interact", 0.16)],
            beats=[("wind_house", 0.45, "enter", "first_kill"), ("request", 0.45, "enter", "wind_house"), ("chosen", 0.5, "enter", "")])
    link(p01, "R1", p02, "L2")
    link(p02, "R0", p03, "L1")

    # ---------------- 구역 1: 풍령촌과 낙엽 고개 (늦가을, 주홍) ----------------
    a01 = R(1, 1, "풍령촌 어귀", 8, 2, theme="village", shelter=0.2, mobs=1, gentle=True)
    a02 = R(1, 2, "종탑 마당", 6, 4, "hall", theme="village", talk=("z1_bell", 0.22), revisit=("son", 0.62), lore=0.82)
    a03 = R(1, 3, "마을 뒤 들길", 8, 2, gentle=True)
    a04 = R(1, 4, "덩굴 샛길", 8, 2, lever_gate=0.86)
    a05 = R(1, 5, "낙엽 비탈", 4, 4, "shaft")
    a06 = R(1, 6, "멧돼지 언덕", 8, 2)
    a07 = R(1, 7, "고갯길 사당", 6, 2, shelter=0.55, mobs=1, talk=("z1_mural", 0.25))
    a08 = R(1, 8, "낙엽 고개 마루", 6, 2, "elite")
    a09 = R(1, 9, "사당 앞 종귀의 터", 6, 3, "boss")
    a10 = R(1, 10, "마른 우물", 4, 2, "secret", item=WREAD, indoor=True)
    link(p03, "R1", a01, "L1", gate_a="chosen")
    loop(a01, a02, a03, a04, a05, a06)
    link(a02, "B2", a10, "T1")
    link(a06, "R1", a07, "L1")
    link(a07, "R1", a08, "L1")
    link(a08, "R1", a09, "L2")

    # ---------------- 구역 2: 월죽림 (밤, 푸른 안개) ----------------
    b01 = R(2, 1, "월죽림 어귀", 8, 2, shelter=0.22, mobs=1)
    b02 = R(2, 2, "달빛 대숲", 6, 4, "hall")
    b03 = R(2, 3, "검로", 8, 2, talk=("z2_graves", 0.18), lore=0.4)
    b04 = R(2, 4, "대숲 샛길", 8, 2, lever_gate=0.86)
    b05 = R(2, 5, "바람 우는 비탈", 4, 4, "shaft")
    b06 = R(2, 6, "검귀의 무덤", 8, 2)
    b07 = R(2, 7, "대숲 쉼터", 6, 2, shelter=0.5, mobs=1)
    b08 = R(2, 8, "안개 골짜기", 6, 2, "elite")
    b09 = R(2, 9, "소랑의 대숲", 6, 3, "boss", revisit=("stele", 0.16))
    b10 = R(2, 10, "숨은 검총", 4, 2, "secret", item=FOG)
    link(a09, "R2", b01, "L1", gate_a="boss")
    loop(b01, b02, b03, b04, b05, b06)
    link(b02, "B2", b10, "T1")
    link(b06, "R1", b07, "L1")
    link(b07, "R1", b08, "L1")
    link(b08, "R1", b09, "L2")

    # ---------------- 구역 3: 경호 수몰 사원 (새벽, 청록 물빛) ----------------
    c01 = R(3, 1, "호숫가 나루", 8, 2, shelter=0.22, mobs=1, indoor=False)
    c02 = R(3, 2, "연꽃 법당", 6, 4, "hall", indoor=True, lore=0.3)
    c03 = R(3, 3, "물에 잠긴 회랑", 8, 2, indoor=True, talk=("z3_dive", 0.2))
    c04 = R(3, 4, "잠긴 샛문", 8, 2, lever_gate=0.86, indoor=True)
    c05 = R(3, 5, "사원 탑", 4, 4, "shaft", indoor=True)
    c06 = R(3, 6, "깊은 물길", 8, 2, indoor=True)
    c07 = R(3, 7, "수몰 쉼터", 6, 2, shelter=0.5, mobs=1, indoor=True)
    c08 = R(3, 8, "거북 샘 회랑", 6, 2, "elite", indoor=True)
    c09 = R(3, 9, "청연의 호수", 8, 3, "boss", indoor=False, revisit=("scale", 0.12))
    c10 = R(3, 10, "물밑 사리탑", 4, 2, "secret", item=SWIM, indoor=True)
    link(b09, "R2", c01, "L1", gate_a="boss")
    loop(c01, c02, c03, c04, c05, c06)
    link(c02, "B2", c10, "T1")
    link(c06, "R1", c07, "L1")
    link(c07, "R1", c08, "L1")
    link(c08, "R1", c09, "L2")

    # ---------------- 구역 4: 적월성 (해질녘, 핏빛 노을) ----------------
    d01 = R(4, 1, "적월성 성문", 8, 2, shelter=0.18, mobs=1, talk=("z4_gate", 0.5))
    d02 = R(4, 2, "성벽 위", 6, 4, "hall", revisit=("flag", 0.62), lore=0.3)
    d03 = R(4, 3, "노을 성루", 8, 2, "chasm")
    d04 = R(4, 4, "무너진 성벽 샛길", 8, 2, lever_gate=0.86)
    d05 = R(4, 5, "서쪽 망루", 4, 4, "shaft", indoor=True)
    d06 = R(4, 6, "병영 마당", 8, 2)
    d07 = R(4, 7, "성 안 쉼터", 6, 2, shelter=0.55, mobs=1, indoor=True, talk=("z4_thanks", 0.2))
    d08 = R(4, 8, "철퇴 부장의 방", 6, 2, "elite", indoor=True)
    d09 = R(4, 9, "염무의 대전", 8, 3, "boss")
    d10 = R(4, 10, "바람 기둥 탑", 4, 4, "secret", item=WSTEPS, indoor=True)
    link(c09, "R2", d01, "L1", gate_a="boss")
    loop(d01, d02, d03, d04, d05, d06)
    link(d02, "B2", d10, "T1")
    link(d06, "R1", d07, "L1")
    link(d07, "R1", d08, "L1")
    link(d08, "R1", d09, "L2")

    # ---------------- 구역 5: 천수문 옛터 (설산, 흑백) ----------------
    e01 = R(5, 1, "눈 덮인 산문", 8, 2, shelter=0.22, mobs=1)
    e02 = R(5, 2, "옛 연무장", 6, 4, "hall")
    e03 = R(5, 3, "무너진 서고", 8, 2, indoor=True, talk=("z5_records", 0.2), lore=0.42)
    e04 = R(5, 4, "눈 덮인 샛길", 8, 2, lever_gate=0.86)
    e05 = R(5, 5, "눈바람 절벽", 4, 4, "shaft")
    e06 = R(5, 6, "얼어붙은 다리", 8, 2, "chasm")
    e07 = R(5, 7, "옛터 쉼터", 6, 2, shelter=0.5, mobs=1)
    e08 = R(5, 8, "풍백의 봉우리", 6, 2, "elite")
    e09 = R(5, 9, "묵설의 뜰", 6, 3, "boss")
    e10 = R(5, 10, "얼음 동굴", 4, 2, "secret", item="combo", indoor=True)
    link(d09, "R2", e01, "L1", gate_a="boss")
    loop(e01, e02, e03, e04, e05, e06)
    link(e02, "B2", e10, "T1")
    link(e06, "R1", e07, "L1")
    link(e07, "R1", e08, "L1")
    link(e08, "R1", e09, "L2")

    # ---------------- 구역 6: 천문 (구름 위, 금빛). 천관을 넘어 마지막 쉼터, 그리고 천공 ----------------
    f01 = R(6, 1, "구름 계단", 8, 2, shelter=0.2, mobs=1, talk=("z6_voice", 0.55))
    f02 = R(6, 2, "떠도는 섬", 6, 4, "hall", lore=0.3)
    f03 = R(6, 3, "금빛 구름다리", 8, 2, "chasm")
    f04 = R(6, 4, "등불 회랑", 8, 2, lever_gate=0.86)
    f05 = R(6, 5, "하늘 기둥", 4, 4, "shaft")
    f06 = R(6, 6, "금빛 구름길", 8, 2)
    f07 = R(6, 7, "그림자 장수의 터", 6, 2, "elite")
    f08 = R(6, 8, "천관의 문", 8, 3, "boss")
    f09 = R(6, 9, "마지막 쉼터", 4, 2, shelter=0.5, mobs=0, flat=True)
    f10 = R(6, 10, "천공", 8, 4, "boss", boss="cheongong", boss_id=FINAL_ID)
    link(e09, "R2", f01, "L1", gate_a="boss")
    loop(f01, f02, f03, f04, f05, f06)
    link(f06, "R1", f07, "L1")
    link(f07, "R1", f08, "L2")
    link(f08, "R2", f09, "L1", gate_a="boss")
    link(f09, "R1", f10, "L3")
    return p01
