# -*- coding: utf-8 -*-
"""세계 배치: 구역 1~6의 방, 크기, 종류, 문 연결. (GDD 3.1, 3.2)

방 크기는 지도 칸(320×180 px) 단위다. 방 위치는 첫 방에서부터 문 연결을 따라 저절로 정해진다.
link(a, "R1", b, "L3")은 a의 오른쪽 벽 1번째 줄 문과 b의 왼쪽 벽 3번째 줄 문을 잇는다.
위아래 문은 "T0", "B2"처럼 몇 번째 칸(가로)인지 적는다.

req: 그 문까지 가려면 구역 기본 능력 말고 더 필요한 능력 (곁가지, GDD 3.1)
gate: "boss"는 그 구역 보스를 쓰러뜨려야 열리는 쇠살 문 (GDD 3.1: 다음 구역 문)
"""

DJ, WALL, AIR, SWIM = "double_jump", "wall_climb", "air_dash", "swim"

# 구역의 큰 줄기를 지나는 동안 이미 가진 이동 능력 (GDD 3.2 보스 보상 순서)
LEVEL = {
    1: frozenset(),
    2: frozenset({DJ}),
    3: frozenset({DJ, WALL}),
    4: frozenset({DJ, WALL, AIR}),
    5: frozenset({DJ, WALL, AIR, SWIM}),
    6: frozenset({DJ, WALL, AIR, SWIM}),
}

ZONE_NAMES = ["수련장", "변방 마을과 대나무 숲", "폐허 사원", "산중 요새", "안개 협곡", "지하 수맥", "균열"]

# 구역의 적 (data/monsters, data/bosses)
SPECIES = {
    1: dict(ground=["boar", "sprout", "boar", "toad"], air=["crow", "fox_fire"], elite="bamboo_ghost", boss="tiger"),
    2: dict(ground=["stone_guard", "ghost_monk", "bell_ghost"], air=["ghost_fire", "paper_charm"], elite="temple_guardian", boss="buddha"),
    3: dict(ground=["spearman", "crossbowman", "cannoneer", "shield_guard", "war_hound"], air=[], elite="mace_captain", boss="general"),
    4: dict(ground=["mist_wolf"], air=["wind_spirit", "hawk", "cliff_vulture", "fog_mask"], elite="wind_lord", boss="cheongu"),
    5: dict(ground=["rock_crab", "water_slime", "water_serpent", "leech"], air=["jellyfish"], elite="river_turtle", boss="imugi"),
    6: dict(ground=["shadow_blade", "corrupt_boar", "rift_knight", "void_slime"], air=["rift_eye"], elite="shadow_general", boss="rift_lord"),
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
    "z1_07": dict(merchant=True), "z1_01": dict(quest="z1_boar"), "z1_09": dict(midboss="boar_king"), "z1_05": dict(trial=1),
    "z2_05": dict(merchant=True, quest="z2_lamp"), "z2_10": dict(lost="beads"), "z2_07": dict(midboss="lantern_monk"), "z2_03": dict(trial=2),
    "z3_04": dict(merchant=True, quest="z3_crossbow"), "z3_07": dict(midboss="iron_archer"), "z3_05": dict(trial=3),
    "z4_04": dict(merchant=True, quest="z4_map"), "z4_06": dict(lost="ledger"), "z4_08": dict(midboss="gale_beast"), "z4_13": dict(trial=4),
    "z5_04": dict(merchant=True, quest="z5_crab"), "z5_06": dict(midboss="deep_crab"), "z5_02": dict(trial=5),
    "z6_04": dict(merchant=True, quest="z6_eye"), "z6_05": dict(midboss="rift_twin"), "z6_01": dict(trial=6),
}

# 시련의 방 끝 보물: (엽전, 영석, 부적)
# 금 간 벽 뒤 숨은 방의 보물함: 구역 → (엽전, 영석, 부적)
NOOK_REWARDS = {1: (30, 0, ""), 2: (40, 0, ""), 3: (60, 1, ""), 4: (70, 1, ""), 5: (80, 1, ""), 6: (100, 2, "")}
# 항아리 하나에서 나오는 엽전
JAR_COINS = 1
TRIAL_REWARDS = {1: (60, 2, ""), 2: (80, 1, "swallow"), 3: (150, 3, ""), 4: (120, 3, ""), 5: (100, 2, "moon"), 6: (300, 4, "")}


def build():
    # ---------------- 구역 1: 변방 마을과 대나무 숲 (튜토리얼, 기본 이동만) ----------------
    a01 = R(1, 1, "마을 어귀", 6, 2, start=0.10, shelter=0.30, mobs=0, theme="village", practice_door=True, flat=True)
    a02 = R(1, 2, "마을 뒷길", 4, 2, theme="village", mobs=1, gentle=True)
    a03 = R(1, 3, "대숲 들머리", 4, 2, mobs=2, gentle=True)
    a04 = R(1, 4, "대숲 비탈", 2, 4, "shaft")
    a05 = R(1, 5, "댓잎 길", 6, 2)
    a06 = R(1, 6, "개울가", 4, 2)
    a07 = R(1, 7, "대숲 쉼터", 2, 2, "shelter")
    a08 = R(1, 8, "덩굴 굴", 8, 2, lever_gate=0.80)
    a09 = R(1, 9, "깊은 대숲", 4, 2)
    a10 = R(1, 10, "대숲 낭떠러지", 2, 4, "shaft")
    a11 = R(1, 11, "검귀의 터", 4, 2, "elite")
    a12 = R(1, 12, "고갯마루 쉼터", 2, 2, "shelter")
    a13 = R(1, 13, "산군의 길", 4, 2, lore=0.30)
    a14 = R(1, 14, "산군의 굴", 4, 2, "boss")
    a15 = R(1, 15, "대숲 끝 고개", 2, 2, "transit")
    a16 = R(1, 16, "마른 우물", 2, 2, "secret", item=DJ, indoor=True)
    link(a01, "R1", a02, "L1")
    link(a02, "R1", a03, "L1")
    link(a02, "B1", a16, "T1")
    link(a03, "R1", a04, "L3")
    link(a04, "R1", a05, "L1")
    link(a04, "R3", a06, "L1")
    link(a05, "R1", a07, "L1")
    link(a06, "R1", a08, "L1")
    link(a07, "R1", a09, "L1")
    link(a08, "R1", a10, "L3")
    link(a09, "R1", a10, "L1")
    link(a10, "R3", a11, "L1")
    link(a11, "R1", a12, "L1")
    link(a12, "R1", a13, "L1")
    link(a13, "R1", a14, "L1")
    link(a14, "R1", a15, "L1", gate_a="boss")

    # ---------------- 구역 2: 폐허 사원 (더블 점프) ----------------
    b01 = R(2, 1, "무너진 산문", 4, 2)
    b02 = R(2, 2, "사원 앞마당", 4, 4, "hall")
    b03 = R(2, 3, "향불 회랑", 4, 2, indoor=True)
    b04 = R(2, 4, "기와 지붕길", 4, 2)
    b05 = R(2, 5, "사원 쉼터", 2, 2, "shelter", indoor=True)
    b06 = R(2, 6, "납골당 계단", 2, 4, "shaft", indoor=True)
    b07 = R(2, 7, "종루 가는 길", 4, 2)
    b08 = R(2, 8, "납골당", 4, 2, "elite", indoor=True)
    b09 = R(2, 9, "오층탑", 2, 6, "shaft", indoor=True)
    b10 = R(2, 10, "종루", 6, 2, lever_gate=0.82)
    b11 = R(2, 11, "탑 상층", 2, 4, "shaft", indoor=True)
    b12 = R(2, 12, "탑 쉼터", 2, 2, "shelter", indoor=True)
    b13 = R(2, 13, "석불 가는 길", 4, 2, indoor=True, lore=0.30)
    b14 = R(2, 14, "석불전", 4, 2, "boss", indoor=True)
    b15 = R(2, 15, "산문 너머", 2, 2, "transit")
    b16 = R(2, 16, "숨은 법당", 2, 2, "secret", item="door", indoor=True)
    b17 = R(2, 17, "납골당 쉼터", 2, 2, "shelter", indoor=True)
    link(a15, "R1", b01, "L1")
    link(b01, "R1", b02, "L3")
    link(b02, "R1", b04, "L1")
    link(b02, "R3", b03, "L1")
    link(b03, "R1", b05, "L1")
    link(b05, "R1", b06, "L1")
    link(b06, "R1", b16, "L1", req_a=[WALL])
    link(b06, "R3", b08, "L1")
    link(b08, "R1", b17, "L1")
    link(b17, "R1", b09, "L5")
    link(b04, "R1", b07, "L1")
    link(b07, "R1", b10, "L1")
    link(b10, "R1", b09, "L1")
    link(b09, "T0", b11, "B0")
    link(b11, "R1", b12, "L1")
    link(b12, "R1", b13, "L1")
    link(b13, "R1", b14, "L1")
    link(b14, "R1", b15, "L1", gate_a="boss")

    # ---------------- 구역 3: 산중 요새 (벽 타기, 수직 구조) ----------------
    c01 = R(3, 1, "성문 밑", 2, 4, "shaft")
    c02 = R(3, 2, "아랫성 길", 4, 2)
    c03 = R(3, 3, "서쪽 망루", 2, 6, "shaft", indoor=True)
    c04 = R(3, 4, "요새 쉼터", 2, 2, "shelter", indoor=True)
    c05 = R(3, 5, "무기고", 4, 2, indoor=True)
    c06 = R(3, 6, "성루 계단", 2, 4, "shaft")
    c07 = R(3, 7, "성벽 위", 6, 2)
    c08 = R(3, 8, "동쪽 망루", 2, 6, "shaft", indoor=True)
    c09 = R(3, 9, "정예 훈련장", 4, 2, "elite")
    c10 = R(3, 10, "높은 탑", 2, 4, "shaft", indoor=True)
    c11 = R(3, 11, "탑 꼭대기 쉼터", 2, 2, "shelter", indoor=True)
    c12 = R(3, 12, "깃발 길", 4, 2, lore=0.30)
    c13 = R(3, 13, "장군 대전 앞", 2, 2, "shelter")
    c14 = R(3, 14, "장군의 망루", 4, 2, "boss")
    c15 = R(3, 15, "비밀 화약고", 4, 2, "secret", item=AIR, indoor=True)
    c16 = R(3, 16, "망루 다리", 2, 2, "transit")
    c17 = R(3, 17, "비밀 승강로", 2, 2, "grate", indoor=True)
    link(b15, "T0", c01, "B0")
    link(c01, "R1", c02, "L1")
    link(c02, "R1", c03, "L5")
    link(c03, "R3", c04, "L1")
    link(c03, "L1", c05, "R1")
    link(c05, "L1", c15, "R1")
    link(c03, "T0", c06, "B0")
    link(c06, "R1", c07, "L1")
    link(c07, "R1", c08, "L5")
    link(c08, "L1", c09, "R1")
    link(c09, "L1", c10, "R3")
    link(c10, "T0", c11, "B0")
    link(c10, "B0", c17, "T0")
    link(c17, "B0", c07, "T0")
    link(c11, "R1", c12, "L1")
    link(c12, "R1", c13, "L1")
    link(c13, "R1", c14, "L1")
    link(c14, "R1", c16, "L1", gate_a="boss")

    # ---------------- 구역 4: 안개 협곡 (공중 대시, 바람과 낭떠러지) ----------------
    d01 = R(4, 1, "협곡 어귀", 4, 2, lore=0.30)
    d02 = R(4, 2, "첫 낭떠러지", 6, 2, "chasm")
    d03 = R(4, 3, "바위 기둥", 2, 4, "shaft")
    d04 = R(4, 4, "협곡 쉼터", 2, 2, "shelter")
    d05 = R(4, 5, "안개 다리", 6, 2, "chasm")
    d06 = R(4, 6, "바람 굴", 4, 4, "hall")
    d07 = R(4, 7, "풍백의 둥지", 4, 2, "elite")
    d08 = R(4, 8, "낮은 벼랑길", 4, 2, lever_gate=0.82)
    d09 = R(4, 9, "구름 기둥", 2, 4, "shaft")
    d10 = R(4, 10, "안개 폭포", 2, 4, "shaft")
    d11 = R(4, 11, "폭포 쉼터", 2, 2, "shelter")
    d12 = R(4, 12, "칼바람 능선", 6, 2, "chasm")
    d13 = R(4, 13, "천구 가는 길 쉼터", 4, 2, "shelter")
    d14 = R(4, 14, "천구의 하늘", 4, 3, "boss")
    d15 = R(4, 15, "협곡 아래 굴", 2, 2, "transit")
    d16 = R(4, 16, "안개 웅덩이", 2, 2, "secret", item=SWIM)
    link(c16, "R1", d01, "L1")
    link(d01, "R1", d02, "L1")
    link(d02, "R1", d03, "L1")
    link(d03, "R1", d04, "L1")
    link(d03, "R3", d05, "L1")
    link(d05, "R1", d06, "L3")
    link(d06, "R1", d07, "L1")
    link(d06, "R3", d08, "L1")
    link(d06, "B2", d16, "T0")
    link(d07, "R1", d09, "L1")
    link(d08, "R1", d09, "L3")
    link(d09, "B0", d10, "T0")
    link(d10, "R3", d11, "L1")
    link(d11, "R1", d12, "L1")
    link(d12, "R1", d13, "L1")
    link(d13, "R1", d14, "L2")
    link(d14, "R2", d15, "L1", gate_a="boss")

    # ---------------- 구역 5: 지하 수맥 (수중 이동, 물과 동굴) ----------------
    e01 = R(5, 1, "협곡 밑 물길", 2, 4, "shaft", indoor=True)
    e02 = R(5, 2, "물 흐르는 굴", 6, 2, indoor=True)
    e03 = R(5, 3, "넓은 수맥", 4, 4, "hall", indoor=True)
    e04 = R(5, 4, "수맥 쉼터", 2, 2, "shelter", indoor=True)
    e05 = R(5, 5, "깊은 물웅덩이", 2, 4, "pool", indoor=True)
    e06 = R(5, 6, "잠긴 회랑", 6, 2, indoor=True)
    e07 = R(5, 7, "거북의 못", 4, 2, "elite", indoor=True)
    e08 = R(5, 8, "물안개 쉼터", 2, 2, "shelter", indoor=True)
    e09 = R(5, 9, "수맥 폭포", 2, 6, "shaft", indoor=True)
    e10 = R(5, 10, "이무기 굴 앞", 4, 2, indoor=True, lore=0.30)
    e11 = R(5, 11, "마지막 물가 쉼터", 2, 2, "shelter", indoor=True)
    e12 = R(5, 12, "용오름 웅덩이", 4, 4, "hall", indoor=True)
    e13 = R(5, 13, "이무기의 못", 4, 2, "boss", indoor=True)
    e14 = R(5, 14, "균열로 가는 물길", 2, 2, "duel", indoor=True)   # 6구역 앞 사부와의 결투 (GDD 2장)
    e15 = R(5, 15, "숨은 진주 동굴", 2, 2, "secret", item="combo", indoor=True)
    e16 = R(5, 16, "수맥 굴뚝", 2, 8, "grate", indoor=True, lever_below=True, flooded=True)
    link(d15, "B0", e01, "T0")
    link(e01, "L3", e02, "R1")
    link(e02, "L1", e03, "R3")
    link(e03, "L1", e04, "R1")
    link(e03, "B1", e05, "T1")
    link(e05, "L3", e06, "R1")
    link(e06, "L1", e07, "R1")
    link(e07, "L1", e08, "R1")
    link(e08, "L1", e09, "R1")
    link(e09, "R5", e10, "L1")
    link(e09, "T0", e16, "B0")
    link(e16, "T0", d16, "B0", req_b=[SWIM])
    link(e10, "R1", e11, "L1")
    link(e11, "R1", e12, "L3")
    link(e12, "B1", e15, "T1")
    link(e12, "R3", e13, "L1")
    link(e13, "R1", e14, "L1", gate_a="boss")

    # ---------------- 구역 6: 균열 (최종 구역) ----------------
    f01 = R(6, 1, "균열 입구", 4, 2)
    f02 = R(6, 2, "부서진 땅", 2, 4, "shaft")
    f03 = R(6, 3, "떠도는 바위", 6, 2, "chasm")
    f04 = R(6, 4, "균열 쉼터", 2, 2, "shelter")
    f05 = R(6, 5, "그림자 회랑", 4, 4, "hall")
    f06 = R(6, 6, "하늘 기둥", 2, 6, "shaft")
    f07 = R(6, 7, "그림자 장수의 터", 6, 2, "elite")
    f08 = R(6, 8, "무너진 하늘길", 2, 6, "shaft")
    f09 = R(6, 9, "별빛 쉼터", 2, 2, "shelter")
    f10 = R(6, 10, "균열 가장자리", 6, 2, "chasm")
    f11 = R(6, 11, "마지막 오르막", 2, 6, "shaft")
    f12 = R(6, 12, "마지막 쉼터", 2, 2, "shelter")
    f13 = R(6, 13, "하늘 붕괴의 길", 4, 2)
    f14 = R(6, 14, "균열의 심장", 4, 3, "boss", final=True)
    f15 = R(6, 15, "잊힌 제단", 2, 2, "shrine")
    f16 = R(6, 16, "되돌아가는 길", 2, 4, "grate")
    link(e14, "R1", f01, "L1")
    link(f01, "R1", f02, "L3")
    link(f02, "R1", f03, "L1")
    link(f03, "R1", f04, "L1")
    link(f04, "R1", f05, "L3")
    link(f05, "B0", f15, "T0")
    link(f05, "T2", f06, "B0")
    link(f06, "L1", f07, "R1")
    link(f07, "L1", f08, "R5")
    link(f08, "T0", f09, "B0")
    link(f09, "R1", f10, "L1")
    link(f10, "R1", f11, "L5")
    link(f11, "B0", f16, "T0")
    link(f16, "B0", f06, "T0")
    link(f11, "R1", f12, "L1")
    link(f12, "R1", f13, "L1")
    link(f13, "R1", f14, "L2")
    return a01
