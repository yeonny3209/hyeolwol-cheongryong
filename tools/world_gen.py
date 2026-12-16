# -*- coding: utf-8 -*-
"""세계 지도 생성기: tools/world_layout.py의 배치로 방 씬(rooms/zone_N/zN_MM.tscn)과 지도 데이터(data/world_map.gd)를 만든다.

쓰는 법: python -X utf8 tools/world_gen.py
- 방은 320×180 칸 격자 위에 놓이고, 문은 칸 경계에서 이웃 방의 짝 문과 맞물린다.
- 지형은 방 종류와 그 구역에서 이미 가진 이동 능력에 맞춰 만든다. 수치 근거는 data/tuning.tres와 GDD 5장이다.
- 만든 뒤 tools/world_check.py로 방 안의 문끼리 실제로 오갈 수 있는지 검사한다.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world_layout as WL  # noqa: E402
from world_layout import DJ, WALL, AIR, SWIM, WREAD, FOG, WSTEPS, LEVEL, SPECIES  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CW, CH = 320, 180
ROW_FLOOR = 140          # 칸 위에서 그 줄 바닥까지 (옆문 문턱 높이)
WALL_T = 32              # 옆벽 두께
GROUND_T = 40            # 바닥 두께
CEIL_T = 24              # 실내 천장 두께
OPEN_H = 96              # 옆문 구멍 높이
DOOR_W, DOOR_H = 16, 80
HOLE = 48                # 위아래 문 구멍 폭
SHELF_T = 24             # 선반 두께
PLAT_T = 8               # 얇은 발판 두께
DOOR_CLEAR = 160         # 옆문 앞에 비워 두는 바닥
SPIKE_H = 14
CHIMNEY_GAP = 80         # 벽 타기 굴뚝 안쪽 폭 (64~96에서 끝없이 오른다고 측정함)
CHIMNEY_DOOR = 64        # 굴뚝 아래 들어가는 틈
LEAP_GAP = 184           # 공중 대시가 있어야 건너는 틈 (더블 점프 최대 약 140)
NOOK_IN, NOOK_H, NOOK_ROOF = 96, 64, 24   # 숨은 방 안쪽 너비와 높이, 지붕 두께 (몸 24×40이 들어간다)
SECRET_T = 16            # 금 간 벽 두께
NOOK_CHANCE = 0.5        # 문 없는 옆벽이 있는 방에 숨은 방을 둘 확률
NOOK_KINDS = {"corridor", "hall", "transit", "elite", "chasm", "shaft"}
# 수직굴은 아래 줄 옆벽 한쪽이 늘 비어 있으므로 구역마다 숨은 방 하나를 반드시 둔다 (GDD 3.12: 구역마다 보물함)
NOOK_SURE_KINDS = {"shaft"}
JAR_GAP = 18             # 항아리 사이 간격
JARS_BY_KIND = {"corridor": 2, "hall": 3, "transit": 1, "elite": 1, "chasm": 1, "shaft": 1, "shelter": 1, "shrine": 1, "secret": 1}
# 하늘이 트인 구역 (3구역 수몰 사원만 지붕 아래다)
OUTDOOR = {0, 1, 2, 4, 5, 6}

MOB_SCENE = "res://enemies/monster.tscn"
BOSS_SCENE = "res://enemies/boss.tscn"
DUMMY_SCENE = "res://enemies/training_dummy.tscn"
# 바람 계단(바람 기둥)의 폭. 사다리와 같은 손잡이 폭이다
WIND_COLUMN_W = 20


def step_up(ab):
    """편하게 올라서는 높이: 점프 56, 더블 점프 96 (GDD 5장)"""
    return 72 if DJ in ab else 40


def pit_range(ab, zone):
    if AIR in ab and zone in (5, 6):
        return (104, 156)
    if DJ in ab:
        return (72, 104)
    return (44, 60)


class Builder:
    def __init__(self, room):
        self.r = room
        self.W, self.H = room.W, room.H
        self.G = self.H - GROUND_T
        self.zone = room.zone
        self.base = LEVEL[room.zone]
        self.rng = random.Random(room.id)
        self.indoor = room.opt.get("indoor", room.zone not in OUTDOOR)
        self.top = CEIL_T if self.indoor else 0
        self.ground = [[0, self.W, self.G]]
        self.solids, self.plats, self.thins, self.storys = [], [], [], []
        self.spikes, self.waters, self.ladders = [], [], []
        self.keep = []
        self.ledges = []
        self.nodes = []
        self.mobs = []
        self.mob_spots = []
        self.gates = {}
        self.no_mob = []
        self.hollows, self.secret_walls = [], []
        # 하늬의 바람: 바람 발판(바람 읽기), 바람 기둥(바람 계단), 안개 벽(안개 길) (GDD 3.3)
        self.winds, self.windcols, self.fogs = [], [], []
        # 숨은 방을 둘 자리 (다른 것이 먼저 차지하지 않게 비워 둔다)
        self.reserved = []

    # --- 기본 도형 ---
    def solid(self, x, y, w, h):
        if w > 0 and h > 0:
            self.solids.append([int(x), int(y), int(w), int(h)])

    def plat(self, x, y, w, h=PLAT_T):
        if w > 0:
            self.plats.append([int(x), int(y), int(w), int(h)])

    def wind(self, x, y, w, h=PLAT_T):
        """바람 읽기가 있어야 보이고 밟히는 바람 발판"""
        if w > 0:
            self.winds.append([int(x), int(y), int(w), int(h)])

    def wind_column(self, x, top, bottom):
        """바람 계단이 있어야 오르내리는 바람 기둥 (사다리처럼 쓴다)"""
        self.windcols.append([int(x - WIND_COLUMN_W // 2), int(top - 24), WIND_COLUMN_W, int(bottom - top + 24)])

    def keep_x(self, x0, x1):
        self.keep.append((min(x0, x1), max(x0, x1)))

    def kept(self, x0, x1):
        return any(a < x1 and x0 < b for a, b in self.keep)

    def fy(self, k):
        return ROW_FLOOR + CH * k

    def cx(self, k):
        return CW * k + CW // 2

    def set_ground(self, x0, x1, top):
        x0, x1 = max(0, int(x0)), min(self.W, int(x1))
        out = []
        for a, b, t in self.ground:
            if b <= x0 or a >= x1:
                out.append([a, b, t])
                continue
            if a < x0:
                out.append([a, x0, t])
            if b > x1:
                out.append([x1, b, t])
        out.append([x0, x1, top])
        out.sort(key=lambda s: s[0])
        self.ground = out

    def ground_at(self, x):
        for a, b, t in self.ground:
            if a <= x < b:
                return t
        return None

    def flat_ground(self, x0, x1):
        return all(t == self.G for a, b, t in self.ground if a < x1 and x0 < b)

    def surface_below(self, x, y):
        best = None
        for s in self.solids + self.plats:
            if s[0] <= x < s[0] + s[2] and s[1] >= y and (best is None or s[1] < best):
                best = s[1]
        g = self.ground_at(x)
        if g is not None and g >= y and (best is None or g < best):
            best = g
        return best

    def blocked(self, rect, pad=0):
        x, y, w, h = rect
        for s in self.solids + self.plats + self.ladders + self.winds + self.windcols + self.fogs + self.reserved:
            if x - pad < s[0] + s[2] and s[0] < x + w + pad and y - pad < s[1] + s[3] and s[1] < y + h + pad:
                return True
        return False

    def ladder(self, x, top, bottom):
        self.ladders.append([int(x - 10), int(top - 24), 20, int(bottom - top + 24)])

    def spike_pit(self, x0, x1, kind="spikes"):
        self.set_ground(x0, x1, None)
        w = x1 - x0
        if kind == "void":
            return
        self.solid(x0, self.H - PLAT_T, w, PLAT_T)
        if kind == "water":
            self.waters.append([x0, self.G + 6, w, self.H - PLAT_T - self.G - 6])
        else:
            self.spikes.append([x0, self.H - PLAT_T - SPIKE_H, w, SPIKE_H])

    # --- 껍데기: 옆벽, 천장, 문 ---
    def make_shell(self):
        if self.indoor:
            x = 0
            for c in sorted(self.cx(d.k) for d in self.r.doors if d.side == "T"):
                self.solid(x, 0, c - 32 - x, CEIL_T)
                x = c + 32
            self.solid(x, 0, self.W - x, CEIL_T)
        for side in "LR":
            wx = 0 if side == "L" else self.W - WALL_T
            cur = self.top
            floors = sorted(self.fy(d.k) for d in self.r.doors if d.side == side)
            if side == "L" and self.r.opt.get("practice_door"):
                floors = sorted(floors + [self.G])
            for f in floors:
                self.solid(wx, cur, WALL_T, f - OPEN_H - cur)
                cur = f
            self.solid(wx, cur, WALL_T, self.G - cur)

    def make_doors(self):
        doors = list(self.r.doors)
        for d in doors:
            if d.side in "LR":
                f = self.fy(d.k)
                x = 0 if d.side == "L" else self.W - DOOR_W
                self.nodes.append(("door", d.name, (x, f - DOOR_H, DOOR_W, DOOR_H), d))
                if f >= self.G:
                    self.keep_x(0, DOOR_CLEAR) if d.side == "L" else self.keep_x(self.W - DOOR_CLEAR, self.W)
                # 문으로 들어서자마자 맞지 않게 문 앞 둘레에는 위아래 어느 줄에도 적을 두지 않는다
                for k in range(self.r.h):
                    self.no_mob.append((0 if d.side == "L" else self.W - 260, self.fy(k), 260))
            elif d.side == "T":
                c = self.cx(d.k)
                self.nodes.append(("door", d.name, (c - HOLE // 2, 0, HOLE, 16), d))
            else:
                c = self.cx(d.k)
                self.nodes.append(("door", d.name, (c - HOLE // 2, self.H - 16, HOLE, 16), d))
                self.set_ground(c - HOLE // 2, c + HOLE // 2, None)
                self.plat(c - HOLE // 2, self.G, HOLE)
                self.ladder(c, self.G, self.H + 8)
                self.keep_x(c - 88, c + 88)
                self.no_mob.append((c - 160, self.G, 320))
            if d.gate == "chosen" and d.side in "LR":
                # 설송암을 떠나는 문: 비급을 고르기 전에는 닫혀 있다 (GDD 2.6)
                gx = WALL_T if d.side == "L" else self.W - WALL_T - 16
                self.gates["GateChosen"] = dict(rect=(gx, self.fy(d.k) - OPEN_H, 16, OPEN_H), opens=4)
        if self.r.opt.get("practice_door"):
            self.nodes.append(("practice", "DoorL1", (0, self.G - DOOR_H, DOOR_W, DOOR_H), None))
            self.keep_x(0, DOOR_CLEAR)

    # --- 선반: 위쪽 옆문 앞의 발판과 그 아래로 내려가는 길 ---
    def door_need(self, d):
        return self.base | d.req

    def plan_ledges(self, landings=False):
        """옆문마다 선반을 두고, 수직굴과 큰 방은 문 없는 줄에도 디딤 선반을 번갈아 둔다."""
        rows = {}
        for d in self.r.doors:
            if d.side in "LR" and self.fy(d.k) < self.G:
                rows.setdefault(d.k, {})[d.side] = d
        if landings:
            side = "R"
            for k in range(self.r.h - 2, -1, -1):
                if k in rows:
                    here = rows[k]
                    if "L" in here and "R" not in here:
                        side = "R"
                    elif "R" in here and "L" not in here:
                        side = "L"
                    continue
                if self.r.kind == "hall" and k % 2 == 0:
                    continue
                rows[k] = {side: None}
                side = "L" if side == "R" else "R"
        inner = self.W - 2 * WALL_T
        for k in sorted(rows):
            sides = rows[k]
            gated = any(d is not None and d.req for d in sides.values())
            if len(sides) == 2:
                length = min(256, int(inner * 0.3)) if not gated else min(160, int(inner * 0.22))
            else:
                length = int(min(inner * 0.56, 384)) if self.r.w <= 2 else int(min(inner * 0.3, 352))
            for side, d in sides.items():
                y = self.fy(k)
                x0, x1 = (WALL_T, WALL_T + length) if side == "L" else (self.W - WALL_T - length, self.W - WALL_T)
                need = self.door_need(d) if d is not None else self.base
                self.ledges.append(dict(side=side, k=k, y=y, x0=x0, x1=x1, door=d, need=need, terrace=False))

    def lay_ledges(self):
        for L in self.ledges:
            below_doors = [d for d in self.r.doors if d.side == L["side"] and self.fy(d.k) > L["y"]]
            others_below = [o for o in self.ledges if o is not L and o["side"] == L["side"] and o["y"] > L["y"]]
            # 바깥 길목의 문 선반은 땅째 솟은 언덕으로 만든다. 큰 방의 디딤 선반은 늘 떠 있는 선반이다
            terrace = (not self.indoor and L["door"] is not None and not below_doors and not others_below
                       and self.r.kind == "corridor" and not (WALL in L["need"] - self.base))
            if terrace:
                self.set_ground(L["x0"] - WALL_T if L["side"] == "L" else L["x0"], L["x1"] + (WALL_T if L["side"] == "R" else 0), L["y"])
                L["terrace"] = True
            else:
                self.solid(L["x0"], L["y"], L["x1"] - L["x0"], SHELF_T)
            self.keep_x(L["x0"], L["x1"])

    def connect_ledges(self):
        for L in sorted(self.ledges, key=lambda l: -l["y"]):
            self.connect(L)

    def palette(self):
        """구역에서 이미 가진 이동 능력으로 오르는 길. 바람 발판은 2구역부터, 바람 기둥은 5구역부터 섞는다."""
        return {0: ["stairs"], 1: ["ladder", "stairs"], 2: ["stairs", "wind", "ladder"], 3: ["chimney", "stairs", "wind"],
                4: ["stairs", "chimney", "wind"], 5: ["windcol", "stairs", "chimney"], 6: ["windcol", "wind", "chimney", "stairs"]}[self.zone]

    def connect(self, L):
        s = 1 if L["side"] == "L" else -1
        x_end = L["x1"] if s == 1 else L["x0"]
        gated = L["need"] - self.base
        if WALL in gated:
            kind = "chimney"
        elif AIR in gated:
            kind = "leap"
        elif WSTEPS in gated:
            kind = "windcol"
        elif WREAD in gated:
            kind = "wind"
        elif DJ in gated:
            kind = "stairs_dj"
        else:
            kind = self.rng.choice(self.palette())
        if L.get("force"):
            kind = L["force"]
        if kind == "chimney" and self.zone_room_too_narrow(x_end, s, 140):
            kind = "ladder"
        getattr(self, "con_" + kind)(L, s, x_end)

    def zone_room_too_narrow(self, x_end, s, need):
        far = x_end + s * need
        return far < WALL_T + 8 or far > self.W - WALL_T - 8

    def con_ladder(self, L, s, x_end):
        lx = x_end + s * 22
        bottom = self.surface_below(lx, L["y"] + 1)
        if bottom is None:
            bottom = self.G
        self.ladder(lx, L["y"], bottom)
        a, b = sorted((x_end, lx + s * 14))
        self.plat(a, L["y"], b - a)
        self.keep_x(lx - 40, lx + 40)

    def con_windcol(self, L, s, x_end):
        """바람 기둥: 선반 끝에서 바닥까지 솟는 바람. 바람 계단이 있어야 오른다."""
        lx = x_end + s * 22
        bottom = self.surface_below(lx, L["y"] + 1)
        if bottom is None:
            bottom = self.G
        self.wind_column(lx, L["y"], bottom)
        a, b = sorted((x_end, lx + s * 14))
        self.plat(a, L["y"], b - a)
        self.keep_x(lx - 40, lx + 40)

    def con_wind(self, L, s, x_end):
        """바람 발판 계단: 바람 읽기가 있어야 보이고 밟힌다."""
        self.con_stairs(L, s, x_end, maker=self.wind)

    def con_stairs(self, L, s, x_end, step=None, dx=None, first_min=0, maker=None):
        ab = L["need"]
        step = step or (64 if DJ in ab else 36)
        dx = dx if dx is not None else (96 if DJ in ab else 72)
        width = 64
        cols = [x_end + s * 24, x_end + s * (24 + dx)]
        if self.zone_room_too_narrow(x_end, s, 24 + dx + width + 8):
            cols = [x_end + s * 24, x_end + s * 24]
        tops = [self.surface_below(c + s * width / 2, L["y"] + 1) for c in cols]
        tops = [t for t in tops if t is not None]
        bottom = min(tops) if tops else self.G
        dy = bottom - L["y"]
        n = max(1, math.ceil(dy / step)) - 1
        if n <= 0:
            return
        gap = dy / (n + 1)
        maker = maker or self.plat
        for i in range(1, n + 1):
            c = cols[(i - 1) % 2]
            x = c if s == 1 else c - width
            maker(x, L["y"] + gap * i, width)
        lo, hi = sorted((x_end, cols[1] + s * width))
        self.keep_x(lo, hi)

    def con_stairs_dj(self, L, s, x_end):
        """더블 점프가 있어야만 오르는 계단: 한 칸이 점프(56)보다 높다."""
        self.con_stairs(L, s, x_end, step=74, dx=88)

    def con_chimney(self, L, s, x_end):
        """벽 타기 굴뚝: 선반 끝 아래로 내린 벽과 80px 떨어진 벽 사이를 차고 오른다. 아래 64px 틈으로 들어간다."""
        y = L["y"]
        bottom = self.surface_below(x_end + s * (CHIMNEY_GAP // 2), y + 1) or self.G
        low = bottom - CHIMNEY_DOOR
        if not L["terrace"]:
            ax = x_end - 24 if s == 1 else x_end
            self.solid(ax, y + SHELF_T, 24, low - y - SHELF_T)
        bx = x_end + s * CHIMNEY_GAP if s == 1 else x_end - CHIMNEY_GAP - 24
        self.solid(bx, y - 56, 24, low - y + 56)
        self.keep_x(x_end - s * 24, x_end + s * (CHIMNEY_GAP + 48))

    def con_leap(self, L, s, x_end):
        """공중 대시가 있어야 닿는 선반: 같은 높이의 디딤돌에서 184px 떨어져 있다."""
        px = x_end + s * LEAP_GAP
        width = 96
        x0 = px if s == 1 else px - width
        self.solid(x0, L["y"], width, SHELF_T)
        step = dict(side=L["side"], k=L["k"], y=L["y"], x0=x0, x1=x0 + width, door=None, need=self.base, terrace=False)
        self.ledges.append(step)
        self.keep_x(x_end, px + s * (width + 120))
        far = x0 + width if s == 1 else x0
        self.con_ladder(step, s, far)

    def make_top_ladders(self):
        for d in self.r.doors:
            if d.side != "T":
                continue
            c = self.cx(d.k)
            bottom = self.surface_below(c, 1)
            if bottom is None:
                bottom = self.G
            self.ladder(c, 0, bottom)
            self.keep_x(c - 40, c + 40)

    # --- 바닥 장식과 장애물 ---
    def free_spans(self, margin=48):
        lo, hi = WALL_T + margin, self.W - WALL_T - margin
        cuts = sorted(self.keep)
        spans, x = [], lo
        for a, b in cuts:
            if b <= x:
                continue
            if a > x:
                spans.append((x, min(a, hi)))
            x = max(x, b)
            if x >= hi:
                break
        if x < hi:
            spans.append((x, hi))
        return [(a, b) for a, b in spans if b - a >= 96 and self.flat_ground(a, b)]

    def feature_weights(self):
        z = self.zone
        # 0 설송암 산길, 1 마을과 고개, 2 대숲, 3 물에 잠긴 사원, 4 성벽, 5 눈 덮인 벼랑, 6 구름 위
        table = {
            0: dict(bump=2, plateau=2, overhang=1),
            1: dict(pit=3, bump=2, plateau=2, overhang=2),
            2: dict(pit=3, pillar=2, plateau=2, double_pit=1, overhang=1, thin=1, hang=1),
            3: dict(water=4, pillar=2, plateau=2, hang=2, bump=1),
            4: dict(pit=2, pillar=2, plateau=2, double_pit=2, overhang=2, hang=1),
            5: dict(void=3, pillar=1, plateau=2, overhang=1, double_pit=1),
            6: dict(void=3, pillar=2, double_pit=2, plateau=1, thin=1),
        }[z]
        if self.r.opt.get("gentle"):
            table = dict(pit=2, bump=2, overhang=1)
        if not self.indoor:
            table.pop("hang", None)
        return table

    def features(self, a, b):
        x = a + self.rng.randint(24, 72)
        weights = self.feature_weights()
        names = list(weights)
        while x < b - 72:
            name = self.rng.choices(names, [weights[n] for n in names])[0]
            used = getattr(self, "feat_" + name)(x, b - x)
            if used <= 0:
                x += 48
                continue
            x += used + self.rng.randint(112, 208)

    def feat_pit(self, x, space, kind="spikes"):
        lo, hi = pit_range(self.base, self.zone)
        w = self.rng.randint(lo, hi)
        if w + 24 > space:
            return 0
        self.spike_pit(x, x + w, kind)
        self.keep_x(x - 24, x + w + 24)
        return w

    def feat_void(self, x, space):
        return self.feat_pit(x, space, "void")

    def feat_water(self, x, space):
        lo, hi = (160, 288) if SWIM in self.base else pit_range(self.base, self.zone)
        w = self.rng.randint(lo, hi)
        if w + 24 > space:
            return self.feat_bump(x, space)
        self.spike_pit(x, x + w, "water")
        self.keep_x(x - 24, x + w + 24)
        return w

    def feat_bump(self, x, space):
        w = self.rng.randint(48, 96)
        if w > space:
            return 0
        h = self.rng.randint(24, 40) if DJ not in self.base else self.rng.randint(40, 64)
        self.solid(x, self.G - h, w, h)
        self.mob_spots.append((x, self.G - h, w))
        return w

    def feat_plateau(self, x, space):
        w = self.rng.randint(192, 320)
        if w > space:
            return self.feat_bump(x, space)
        h = self.rng.randint(24, 40) if DJ not in self.base else self.rng.randint(40, 64)
        self.set_ground(x, x + w, self.G - h)
        self.mob_spots.append((x, self.G - h, w))
        return w

    def feat_overhang(self, x, space):
        w = self.rng.randint(72, 120)
        if w > space:
            return 0
        lift = 52 if DJ not in self.base else 84
        self.plat(x, self.G - lift, w)
        self.mob_spots.append((x, self.G, w))
        return w

    def feat_pillar(self, x, space):
        w = self.rng.randint(32, 56)
        if w > space:
            return 0
        self.solid(x, self.G - self.rng.randint(64, 80), w, 80)
        return w

    def feat_double_pit(self, x, space):
        lo, hi = pit_range(self.base, self.zone)
        a = self.rng.randint(lo, hi)
        island = self.rng.randint(48, 72)
        b = self.rng.randint(lo, hi)
        total = a + island + b
        if total + 24 > space:
            return self.feat_pit(x, space)
        kind = "void" if self.zone in (5, 6) else "spikes"
        self.spike_pit(x, x + a, kind)
        self.spike_pit(x + a + island, x + total, kind)
        self.keep_x(x - 24, x + total + 24)
        return total

    def feat_thin(self, x, space):
        if space < 40:
            return 0
        h = 40 if DJ not in self.base else 72
        self.thins.append([x, self.G - h, 16, h])
        return 16

    def feat_hang(self, x, space):
        w = self.rng.randint(96, 192)
        if w > space:
            return 0
        self.solid(x, CEIL_T, w, self.G - 124 - CEIL_T)
        return w

    # --- 방 종류 ---
    def fill(self):
        kind = self.r.kind
        getattr(self, "fill_" + kind)()

    def common_start(self, landings=False):
        self.make_shell()
        self.make_doors()
        self.plan_ledges(landings)
        self.lay_ledges()
        self.connect_ledges()
        self.make_top_ladders()

    def specials(self):
        o = self.r.opt
        if "start" in o:
            x = int(self.W * o["start"])
            self.nodes.append(("start", "Start", (x, self.G), None))
            self.keep_x(x - 64, x + 64)
            self.no_mob.append((x - 300, self.G, 600))
        if "shelter" in o:
            self.shelter(int(self.W * o["shelter"]))
        if "lever_gate" in o:
            self.lever_gate(int(self.W * o["lever_gate"]))
        if "lore" in o:
            self.lore_stone(int(self.W * o["lore"]))
        self.story_marks()

    def story_marks(self):
        """이야기 장면, 길가의 대화, 조작 팻말, 설송, 수련 허수아비, 다시 찾는 자리 (GDD 2.6, 2.9, 2.10)"""
        o = self.r.opt
        band = lambda x: (x - 40, self.top, 80, self.G - self.top)
        modes = {"enter": 0, "clear": 1}
        for key, frac, mode, after in o.get("beats", []):
            x = int(self.W * frac)
            self.nodes.append(("beat", "Beat_" + key, band(x), dict(key=key, mode=modes[mode], source=0, after=after)))
        if "talk" in o:
            key, frac = o["talk"]
            self.nodes.append(("beat", "Talk_" + key, band(int(self.W * frac)), dict(key=key, mode=0, source=1, after="")))
        for key, frac in o.get("signs", []):
            x = int(self.W * frac)
            self.nodes.append(("sign", "Sign_" + key, (x - 20, self.G - 40, 40, 40), key))
        if "revisit" in o:
            key, frac = o["revisit"]
            x = int(self.W * frac)
            self.nodes.append(("revisit", "Revisit_" + key, (x - 36, self.G - 56, 72, 56), key))
            self.keep_x(x - 72, x + 72)
            self.no_mob.append((x - 200, self.G, 400))
        if "master" in o:
            x = int(self.W * o["master"])
            self.nodes.append(("master", "Master", (x, self.G), None))
            self.keep_x(x - 48, x + 48)
        if "dummy" in o:
            x = int(self.W * o["dummy"])
            self.nodes.append(("dummy", "Dummy", (x, self.G), None))
            self.keep_x(x - 48, x + 48)
        if "mark" in o:
            name, frac = o["mark"]
            self.nodes.append(("mark", name, (int(self.W * frac), self.G), None))

    def shelter(self, x):
        """쉼터와 그 곁의 하늬 (GDD 2장: 하늬는 각 구역의 쉼터에서 만난다)"""
        self.nodes.append(("shelter", "Shelter", (x - 24, self.G - 40, 48, 40), None))
        hx = x + 84 if x + 84 + 60 < self.W - WALL_T else x - 84
        # 말을 걸 수 있는 자리는 그림보다 넓게 잡는다 (곁에 서기만 해도 되도록)
        self.nodes.append(("hanui", "Hanui", (hx - 36, self.G - 44, 72, 44), None))
        self.keep_x(min(x, hx) - 112, max(x, hx) + 112)
        self.no_mob.append((x - 320, self.G, 640))

    def lore_stone(self, x):
        """구역마다 하나씩 선 옛 비석 (Story.LORE). 읽는 동안 적이 끼어들지 않게 둘레를 비운다."""
        self.nodes.append(("lore", "LoreStone", (x - 36, self.G - 44, 72, 44), None))
        self.keep_x(x - 96, x + 96)
        self.no_mob.append((x - 240, self.G, 480))

    def lever_gate(self, x):
        """지름길 쇠살 문: 위는 막힌 벽, 아래는 문. 지렛대는 동쪽(오른쪽)에만 있어 한쪽에서만 연다."""
        self.solid(x, -360, WALL_T, self.G - OPEN_H + 360)
        self.gates["GateShortcut"] = dict(rect=(x + 8, self.G - OPEN_H, 16, OPEN_H), opens=2, key=self.r.id)
        lever_x = x + WALL_T + 112
        self.nodes.append(("lever", "Lever", (lever_x - 12, self.G - 32, 24, 32), "GateShortcut"))
        self.keep_x(x - 128, lever_x + 64)

    def fill_corridor(self):
        self.common_start()
        self.specials()
        if not self.r.opt.get("flat"):
            for a, b in self.free_spans():
                self.features(a, b)
        self.place_mobs(self.r.opt.get("mobs", max(1, self.W // 480 + (1 if self.zone >= 3 else 0))))

    def fill_hall(self):
        self.common_start(landings=True)
        self.specials()
        for a, b in self.free_spans():
            self.features(a, b)
        self.islands()
        self.place_mobs(self.r.opt.get("mobs", self.r.w * self.r.h // 4 + 1))

    def fill_shaft(self):
        self.common_start(landings=True)
        self.specials()
        self.reserve_nook()
        for a, b in self.free_spans(64):
            if b - a > 200 and self.zone != 3:
                self.features(a, b)
        self.place_mobs(self.r.opt.get("mobs", max(1, self.r.h // 2)), prefer_air=True)

    def islands(self):
        """큰 방 가운데 떠 있는 발판: 날짐승이 쉬고 위아래로 오가는 길이 된다."""
        for k in range(1, self.r.h - 1):
            y = self.fy(k) + self.rng.randint(-16, 16)
            for _ in range(6):
                w = self.rng.randint(96, 160)
                x = self.rng.randint(WALL_T + 200, self.W - WALL_T - 200 - w)
                rect = (x, y, w, PLAT_T)
                if self.blocked((x - 40, y - 72, w + 80, 150)):
                    continue
                self.plat(x, y, w)
                self.mob_spots.append((x, y, w))
                break

    def fill_shelter(self):
        self.common_start()
        self.specials()
        self.shelter(self.W // 2)
        if self.zone != 5:
            self.plat(WALL_T + 72, self.G - 52, 88)
            self.plat(self.W - WALL_T - 160, self.G - 52, 88)

    def fill_transit(self):
        self.common_start()
        self.specials()
        self.solid(self.W // 2 - 48, self.G - 24, 96, 24)

    def fill_elite(self):
        self.common_start()
        self.specials()
        lift = 52 if DJ not in self.base else 84
        self.plat(int(self.W * 0.30) - 48, self.G - lift, 96)
        self.plat(int(self.W * 0.70) - 48, self.G - lift, 96)
        species = SPECIES[self.zone]["elite"]
        self.mobs.append(dict(name="Elite", species=species, x=self.W // 2 + 64, y=self.G, patrol=96, elite=True))

    def fill_boss(self):
        self.common_start()
        self.story_marks()
        lift = 52 if DJ not in self.base else 88
        for frac in (0.28, 0.72):
            self.plat(int(self.W * frac) - 56, self.G - lift, 112)
        if self.r.h >= 4:
            self.plat(self.W // 2 - 64, self.G - lift - 96, 128)
        paths = []
        for d in self.r.doors:
            if d.side not in "LR":
                continue
            f = self.fy(d.k)
            gx = WALL_T if d.side == "L" else self.W - WALL_T - 16
            name = "Gate" + d.side + str(d.k)
            opens = 1 if d.gate == "boss" else 0
            self.gates[name] = dict(rect=(gx, f - OPEN_H, 16, OPEN_H), opens=opens, zone=self.zone)
            if opens == 0:
                paths.append(name)
        boss = self.r.opt.get("boss") or SPECIES[self.zone]["boss"]
        # 하늘을 떠다니는 보스 (최종 보스 천공)
        flying = boss == "cheongong"
        by = self.G - (120 if flying else 0)
        self.mobs.append(dict(name="Boss", species=boss, x=int(self.W * 0.68), y=by, patrol=0, boss=True))
        entry = [d for d in self.r.doors if d.gate != "boss"]
        left_entry = any(d.side == "L" for d in entry)
        x0 = WALL_T + 200 if left_entry else WALL_T + 32
        x1 = self.W - WALL_T - (200 if not left_entry else 32)
        self.nodes.append(("arena", "Arena", (x0, self.top, x1 - x0, self.G - self.top), paths))

    def fill_chasm(self):
        """협곡: 바닥이 없고 떠 있는 바위를 건넌다. 떨어지면 직전 안전 지점으로 돌아간다. (GDD 3.4)"""
        self.common_start()
        left, right = WALL_T + 136, self.W - WALL_T - 136
        self.set_ground(left, right, None)
        x = left
        y = self.G
        lo, hi = (112, 168) if AIR in self.base else ((80, 108) if DJ in self.base else (44, 60))
        while True:
            gap = self.rng.randint(lo, hi)
            w = self.rng.randint(72, 136)
            if x + gap + w + hi > right:
                break
            y = max(self.G - 120, min(self.G + 0, y + self.rng.choice([-56, -32, 0, 24, 40])))
            th = self.rng.randint(28, 48)
            self.solid(x + gap, y, w, th)
            self.mob_spots.append((x + gap, y, w))
            x += gap + w
        if right - x > hi:
            mid = (x + right) // 2 - 40
            self.solid(mid, self.G - 24, 80, 36)
        self.place_mobs(self.r.opt.get("mobs", max(2, self.r.w // 2)), prefer_air=True)

    def fill_secret(self):
        self.common_start()
        item = self.r.opt.get("item")
        if item == WREAD:
            # 마른 우물: 오른쪽 벽 높은 감실. 바람 읽기로 보이는 바람 발판 둘을 밟고 오른다 (GDD 3.3)
            shelf_x = self.W - WALL_T - 128
            y = self.G - 168
            self.solid(shelf_x, y, 128, SHELF_T)
            self.wind(shelf_x - 280, self.G - 60, 72)
            self.wind(shelf_x - 150, self.G - 116, 72)
            self.item(shelf_x + 64, y)
        elif item == FOG:
            # 숨은 검총: 오른쪽 끝 굴을 짙은 안개 벽이 막고 있다. 안개 길을 얻으면 걷힌다
            x0 = self.W - WALL_T - 176
            self.solid(x0, self.G - NOOK_H - NOOK_ROOF - 24, 176, NOOK_ROOF + 24)
            self.fogs.append([x0, self.G - NOOK_H - 24, 16, NOOK_H + 24])
            self.item(x0 + 100, self.G)
            self.plat(WALL_T + 64, self.G - 84, 96)
        elif item == WSTEPS:
            # 바람 기둥 탑: 바닥에서 400px 위 선반. 바람 기둥을 타야만 오른다
            shelf_x = self.W - WALL_T - 160
            y = self.G - 400
            self.solid(shelf_x, y, 160, SHELF_T)
            self.wind_column(shelf_x - 26, y, self.G)
            self.plat(shelf_x - 40, y, 40)
            self.item(shelf_x + 90, y)
        elif item == DJ:
            # 마른 우물: 바닥에서 84px 위 오른쪽 벽 감실 (점프 56으로는 못 닿고 더블 점프 96으로 닿는다)
            y = self.G - 84
            self.solid(WALL_T, y, 152, SHELF_T)
            self.item(WALL_T + 76, y)
        elif item == AIR:
            # 비밀 화약고: 문 쪽 바닥에서 184px씩 떨어진 디딤돌 둘을 건너야 한다
            edge = self.W - WALL_T - 400
            self.set_ground(WALL_T, edge, None)
            mid = edge - LEAP_GAP - 64
            self.solid(mid, self.G - 8, 64, 48)
            far = mid - LEAP_GAP
            self.solid(WALL_T, self.G - 16, far - WALL_T, 56)
            self.item(WALL_T + (far - WALL_T) // 2, self.G - 16)
            self.place_mobs(1)
        elif item == SWIM:
            # 물밑 사리탑: 사다리 아래 돌 선반, 그 아래 깊은 물 바닥에 놓였다. 바람 방울이 있어야 잠긴다
            self.solid(WALL_T, 120, 560, SHELF_T)
            self.trim_ladders(120)
            self.waters.append([WALL_T, 150, self.W - 2 * WALL_T, self.H - 150])
            self.item(self.W - WALL_T - 120, self.G)
            self.drop_hatches()
        elif item == "combo":
            # 숨은 진주 동굴: 굴뚝으로 오르고, 대시로 건너고, 물속으로 들어간다
            # 물 위로 내려온 벽 아래로 잠수해야 왼쪽 방에 닿는다
            self.waters.append([WALL_T, self.G - 120, self.W - 2 * WALL_T, 120])
            self.solid(200, 0, 32, self.G - 72)
            self.item(WALL_T + 80, self.G)
            self.solid(self.W - WALL_T - 150, self.G - 150, 150, SHELF_T)
        else:
            self.item(self.W // 2, self.G)
            self.plat(WALL_T + 64, self.G - 84, 96)

    def trim_ladders(self, floor):
        """위 문에서 내려오는 사다리를 floor 높이의 선반에서 끝낸다 (물속까지 걸어 내려가지 못하게)"""
        for l in self.ladders:
            if l[1] + l[3] > floor:
                l[3] = max(24, floor - l[1])

    def drop_hatches(self):
        under = lambda r: r[1] >= self.G and r[2] == HOLE
        self.plats = [p for p in self.plats if not under(p)]
        self.ladders = [l for l in self.ladders if not (l[1] >= self.G - 24)]

    def item(self, x, surface):
        self.nodes.append(("item", "HealthItem", (x - 10, surface - 34, 20, 24), None))

    def fill_shrine(self):
        self.common_start()
        self.solid(self.W // 2 - 64, self.G - 16, 128, 16)
        self.nodes.append(("lore", "LoreStone", (self.W // 2 - 36, self.G - 16 - 44, 72, 44), None))

    def fill_pool(self):
        """깊은 물웅덩이: 위 구멍으로 들어와 물속으로 내려가 아래 옆문으로 나간다."""
        self.common_start()
        self.waters.append([WALL_T, 160, self.W - 2 * WALL_T, self.G - 160])
        self.solid(WALL_T + 96, 360, 160, SHELF_T)
        self.solid(self.W - WALL_T - 200, 520, 168, SHELF_T)
        self.place_mobs(1)

    def fill_grate(self):
        """쇠살 덮개가 있는 승강로: 사다리 가운데를 쇠살이 막고, 한쪽에만 지렛대가 있다. (지름길)"""
        o = self.r.opt
        c = self.cx(0)
        tube0, tube1 = c - 48, c + 48
        mid = self.H // 2
        below = o.get("lever_below", False)
        # 승강로 둘레를 바위로 채운다. 지렛대 쪽에는 작은 방이 있다
        room_top, room_bottom = (mid + 40, mid + 150) if below else (mid - 150, mid - 30)
        self.solid(0, 0, tube0, self.H)
        self.solid(tube1, 0, self.W - tube1, room_top)
        self.solid(tube1 + 192, room_top, self.W - tube1 - 192, room_bottom - room_top)
        self.solid(tube1, room_bottom, self.W - tube1, self.H - room_bottom)
        self.ground = [[0, self.W, None]]
        for d in self.r.doors:
            rect = (c - HOLE // 2, 0, HOLE, 16) if d.side == "T" else (c - HOLE // 2, self.H - 16, HOLE, 16)
            self.nodes.append(("door", d.name, rect, d))
        if o.get("flooded"):
            self.waters.append([tube0, 0, tube1 - tube0, self.H])
            self.waters.append([tube1, room_top, 192, room_bottom - room_top])
        else:
            self.ladders.append([c - 10, -24, 20, self.H + 32])
        self.gates["GateShortcut"] = dict(rect=(tube0, mid - 8, tube1 - tube0, 16), opens=2, key=self.r.id)
        self.nodes.append(("lever", "Lever", (tube1 + 120, room_bottom - 32, 24, 32), "GateShortcut"))

    # --- 적 ---
    def mob_ok(self, x, y):
        for x0, fy, w in self.no_mob:
            if x0 <= x <= x0 + w and abs(fy - y) < 100:
                return False
        return True

    def ground_spots(self):
        spots = []
        for a, b, t in self.ground:
            if t is None or b - a < 120:
                continue
            spots.append((a + 24, t, b - a - 48))
        for L in self.ledges:
            if L["x1"] - L["x0"] >= 150:
                spots.append((L["x0"] + 24, L["y"], L["x1"] - L["x0"] - 48))
        for x, y, w in self.mob_spots:
            if w >= 96:
                spots.append((x + 16, y, w - 32))
        return spots

    def place_mobs(self, count, prefer_air=False):
        sp = SPECIES[self.zone]
        spots = self.ground_spots()
        for i in range(count):
            air = sp["air"] and (prefer_air and self.rng.random() < 0.6 or self.rng.random() < 0.3)
            for _ in range(24):
                if air or not spots:
                    if not sp["air"]:
                        break
                    x = self.rng.randint(WALL_T + 120, self.W - WALL_T - 120)
                    y = self.rng.randint(self.top + 90, self.G - 110)
                    if self.blocked((x - 20, y - 40, 40, 60), 8) or not self.mob_ok(x, y + 60):
                        continue
                    self.mobs.append(dict(name="Mob%d" % (i + 1), species=self.rng.choice(sp["air"]), x=x, y=y, patrol=80))
                    break
                x0, y, w = self.rng.choice(spots)
                if w < 40:
                    continue
                x = x0 + self.rng.randint(0, int(w))
                if self.blocked((x - 14, y - 44, 28, 40)) or not self.mob_ok(x, y):
                    continue
                if any(abs(m["x"] - x) < 90 and abs(m["y"] - y) < 60 for m in self.mobs):
                    continue
                patrol = max(24, min(120, int(w / 2)))
                self.mobs.append(dict(name="Mob%d" % (i + 1), species=self.rng.choice(sp["ground"]), x=x, y=y, patrol=patrol))
                break

    # --- 결과 ---
    def finish(self):
        for a, b, t in self.ground:
            if t is not None:
                self.solid(a, t, b - a, self.H - t)
        self.solids = merge_rects(self.solids)
        self.try_nook()
        return self

    # --- 숨은 방: 문 없는 옆벽에 붙여 지붕 덮인 굴을 파고, 들어가는 자리를 금 간 벽으로 막는다 ---
    def nook_allowed(self):
        r = self.r
        # 프롤로그에는 숨은 방을 두지 않는다 (벽 베기를 아직 배우지 않았다)
        return not (r.zone == 0 or r.kind not in NOOK_KINDS or "start" in r.opt or "shelter" in r.opt or WL.EXTRAS.get(r.id))

    def nook_sides(self):
        """아래 줄에 문이 없는 옆벽. 그쪽 벽 아래 줄에 문이 있으면 문 앞을 막으므로 둘 수 없다. 위 줄 문은 괜찮다."""
        return [side for side in ("L", "R") if not any(d.side == side and self.fy(d.k) > self.G - 150 for d in self.r.doors)]

    def reserve_nook(self):
        """반드시 숨은 방을 두는 방은 땅을 고르게 두고 그 자리를 비워 둔다 (지형 장식과 발판이 먼저 차지하지 않게)."""
        if self.r.kind not in NOOK_SURE_KINDS or not self.nook_allowed():
            return
        for side in self.nook_sides():
            w = NOOK_IN + SECRET_T
            x0 = WALL_T if side == "L" else self.W - WALL_T - w
            front = (x0 + w, x0 + w + 64) if side == "L" else (x0 - 64, x0)
            lo, hi = min(x0, front[0]) - 8, max(x0 + w, front[1]) + 8
            top = self.G - NOOK_H - NOOK_ROOF
            if not self.flat_ground(lo, hi) or self.nook_blocked((x0 - 8, top - 16, w + 16, self.G - top + 16), side):
                continue
            self.keep_x(lo, hi)
            self.reserved.append([lo, top - 16, hi - lo, self.G - top + 16])
            return

    def try_nook(self):
        r = self.r
        if not self.nook_allowed():
            return False
        if not self.reserved and self.rng.random() > NOOK_CHANCE:
            return False
        sides = self.nook_sides()
        self.rng.shuffle(sides)
        # 비워 둔 자리를 비워 둔 것으로 막지 않는다
        self.reserved = []
        for side in sides:
            w = NOOK_IN + SECRET_T
            x0 = WALL_T if side == "L" else self.W - WALL_T - w
            top = self.G - NOOK_H - NOOK_ROOF
            # 앞에 64px 디딜 땅이 있어야 벽을 벨 수 있다
            front = (x0 + w, x0 + w + 64) if side == "L" else (x0 - 64, x0)
            if not self.flat_ground(min(x0, front[0]), max(x0 + w, front[1])):
                continue
            if self.nook_blocked((x0 - 8, top - 16, w + 16, self.G - top + 16), side):
                continue
            self.solid(x0, top, w, NOOK_ROOF)
            hollow = [x0, self.G - NOOK_H, w, NOOK_H]
            self.hollows.append(hollow)
            wall_x = x0 + w - SECRET_T if side == "L" else x0
            self.secret_walls.append(dict(rect=[wall_x, self.G - NOOK_H, SECRET_T, NOOK_H], hollow=hollow))
            inside = x0 + (w - SECRET_T) // 2 if side == "L" else x0 + SECRET_T + (w - SECRET_T) // 2
            self.nodes.append(("chest", "NookChest", (inside - 20, self.G - 32, 40, 32), WL.NOOK_REWARDS[self.zone]))
            self.mobs = [m for m in self.mobs if m.get("boss") or not (x0 - 40 <= m["x"] <= x0 + w + 40 and m["y"] > top - 60)]
            return True
        return False

    def nook_blocked(self, box, side):
        wall = (lambda s: s[0] + s[2] <= WALL_T) if side == "L" else (lambda s: s[0] >= self.W - WALL_T)
        things = [s for s in self.solids if not wall(s) and s[1] < self.G]
        things += self.plats + self.ladders + self.spikes + self.waters + self.thins + self.storys
        things += self.winds + self.windcols + self.fogs
        things += [data for kind, _n, data, _e in self.nodes if len(data) == 4]
        things += [g["rect"] for g in self.gates.values()]
        return any(hits(box, t) for t in things)


def merge_rects(rects):
    """가로로 맞붙은 같은 높이 사각형을 하나로 합친다 (그림 이음매를 줄인다)."""
    rects = sorted(rects, key=lambda r: (r[1], r[3], r[0]))
    out = []
    for r in rects:
        if out and out[-1][1] == r[1] and out[-1][3] == r[3] and out[-1][0] + out[-1][2] == r[0]:
            out[-1][2] += r[2]
        else:
            out.append(list(r))
    return out


# ---------------- 덧붙이는 것: 상인, 주민, 물건, 중간 보스, 시련의 틈 ----------------
def surfaces(b):
    """사람이나 물건을 놓을 수 있는 면: (x0, x1, y)"""
    out = [(a, c, t) for a, c, t in b.ground if t is not None]
    out += [(s[0], s[0] + s[2], s[1]) for s in b.solids + b.plats if s[2] >= 64 and 60 < s[1] < b.H - 20]
    return out


def hits(a, r):
    return a[0] < r[0] + r[2] and r[0] < a[0] + a[2] and a[1] < r[1] + r[3] and r[1] < a[1] + a[3]


def free(b, x, y, width, tall=46):
    box = (x - width / 2, y - tall, width, tall - 2)
    things = b.solids + b.plats + b.ladders + b.spikes + b.waters + b.thins + b.hollows
    things += b.winds + b.windcols + b.fogs
    things += [data for kind, _n, data, _e in b.nodes if len(data) == 4 and kind != "beat"]
    things += [g["rect"] for g in b.gates.values()]
    return not any(hits(box, r) for r in things)


def spot(b, width, frac, high=False, tall=46):
    """frac(방 가로 비율)에 가까운 빈 자리. high면 높은 면을 먼저 고른다. 물속 방은 물 밖만 쓴다."""
    best, score = None, None
    for x0, x1, y in surfaces(b):
        lo, hi = max(x0 + width / 2, WALL_T + 40), min(x1 - width / 2, b.W - WALL_T - 40)
        x = lo
        while x <= hi:
            if free(b, x, y, width, tall):
                s = (y if high else abs(y - b.G), abs(x - frac * b.W))
                if score is None or s < score:
                    best, score = (int(x), int(y)), s
            x += 8
    return best


def clear_mobs(b, x, y, reach):
    b.mobs = [m for m in b.mobs if m.get("boss") or abs(m["x"] - x) > reach or abs(m["y"] - y) > 110]


def decorate(b):
    extra = WL.EXTRAS.get(b.r.id, {})
    missing = []

    def place(key, width, frac, **kw):
        at = spot(b, width, frac, **kw)
        if at is None:
            missing.append("%s: %s 놓을 자리가 없다" % (b.r.id, key))
        return at

    if extra.get("merchant"):
        at = place("상인", 52, 0.28)
        if at:
            b.nodes.append(("merchant", "Merchant", (at[0] - 24, at[1] - 44, 48, 44), None))
            clear_mobs(b, at[0], at[1], 220)
    if "quest" in extra:
        at = place("주민", 52, 0.72)
        if at:
            b.nodes.append(("quest", "Villager", (at[0] - 24, at[1] - 44, 48, 44), extra["quest"]))
            clear_mobs(b, at[0], at[1], 220)
    if "lost" in extra:
        at = place("물건", 40, 0.6, high=True)
        if at:
            b.nodes.append(("lost", "LostItem", (at[0] - 10, at[1] - 26, 20, 24), extra["lost"]))
    if "trial" in extra:
        at = place("틈", 48, 0.55)
        if at:
            b.nodes.append(("trial", "Trial", (at[0] - 20, at[1] - 40, 40, 40), extra["trial"]))
    if "midboss" in extra:
        at = place("중간 보스", 96, 0.62, tall=70) or place("중간 보스", 72, 0.5, tall=64)
        if at:
            clear_mobs(b, at[0], at[1], 280)
            b.mobs.append(dict(name="MidBoss", species=extra["midboss"], x=at[0], y=at[1], patrol=64, elite=True))
    place_jars(b)
    return missing


def place_jars(b):
    """칼로 깨는 항아리를 한두 개씩 무리 지어 놓는다. 길을 막지 않으므로 땅 위 빈자리면 어디든 된다."""
    count = 0
    for _ in range(JARS_BY_KIND.get(b.r.kind, 0)):
        cluster = b.rng.randint(1, 3)
        at = spot(b, cluster * JAR_GAP + 8, b.rng.uniform(0.15, 0.85), tall=24)
        if at is None:
            continue
        for k in range(cluster):
            count += 1
            x = at[0] - (cluster - 1) * JAR_GAP // 2 + k * JAR_GAP
            # 적월성(4구역)은 항아리 대신 궤짝이라 넓적하다
            w, h = (18, 16) if b.zone == 4 else (14, 16 + b.rng.randint(0, 4))
            b.nodes.append(("jar", "Jar%d" % count, (x - w // 2, at[1] - h, w, h), b.rng.randint(0, 5)))


# ---------------- 시련의 방 ----------------
TRIAL_W, TRIAL_H = 1920, 360
TRIAL_NAMES = {1: "낙엽의 시련", 2: "대숲의 시련", 3: "물길의 시련", 4: "성벽의 시련", 5: "눈바람의 시련", 6: "구름의 시련"}


class TrialRoom:
    def __init__(self, zone):
        self.id, self.zone, self.name = "trial_%d" % zone, zone, TRIAL_NAMES[zone]
        self.opt, self.doors, self.kind = {}, [], "trial"


def build_trial(zone):
    """가시 구덩이 → 가시밭 위의 징검다리 → 오르내리는 발판 → 보물. 구역이 깊을수록 틈이 넓고 발판이 좁다."""
    b = Builder.__new__(Builder)
    b.r = TrialRoom(zone)
    b.W, b.H, b.G, b.zone = TRIAL_W, TRIAL_H, TRIAL_H - GROUND_T, zone
    b.base, b.indoor, b.top = frozenset({DJ}), False, 0
    b.rng = random.Random(b.r.id)
    b.ground = [[0, b.W, b.G]]
    for name in ("solids", "plats", "thins", "storys", "spikes", "waters", "ladders", "nodes", "mobs"):
        setattr(b, name, [])
    b.gates = {}
    b.hollows, b.secret_walls = [], []
    b.winds, b.windcols, b.fogs = [], [], []
    b.solid(0, 0, WALL_T, b.G)
    b.solid(b.W - WALL_T, 0, WALL_T, b.G)
    gap = 64 + zone * 5              # 발판 사이 (더블 점프로 130까지)
    width = 68 - zone * 4            # 징검다리 너비
    # 1) 가시 구덩이
    b.spike_pit(280, 280 + 76 + zone * 4)
    # 2) 가시밭 위의 징검다리
    start = 480
    x = start + gap
    heights = [48, 48, 80, 48, 72]
    i = 0
    while x + width < 1100:
        b.plat(x, b.G - heights[i % len(heights)], width)
        x += width + gap
        i += 1
    b.spike_pit(start, x)
    # 3) 오르내리는 발판
    start = max(x + 130, 1220)
    x = start + gap
    heights = [56, 104, 144, 104, 56]
    for h in heights:
        if x + width > b.W - 260:
            break
        b.plat(x, b.G - h, width)
        x += width + gap
    b.spike_pit(start, x)
    # 4) 처음과 끝
    b.nodes.append(("exit", "Exit", (64, b.G - 40, 40, 40), None))
    b.nodes.append(("chest", "Chest", (b.W - 180, b.G - 32, 40, 32), WL.TRIAL_REWARDS[zone]))
    # 건너온 길을 되짚지 않도록 끝에도 돌아가는 틈을 둔다
    b.nodes.append(("exit", "ExitFar", (b.W - 90, b.G - 40, 40, 40), None))
    return b.finish()


def origin_of(zone):
    for rid, extra in WL.EXTRAS.items():
        if extra.get("trial") == zone:
            return WL.ROOMS[rid]
    raise KeyError(zone)


# ---------------- 배치 ----------------
OPP = {"R": "L", "L": "R", "T": "B", "B": "T"}


def place(first):
    first.x, first.y = 0, 20
    changed = True
    while changed:
        changed = False
        for da, db in WL.LINKS:
            for p, q in ((da, db), (db, da)):
                a, b = p.room, q.room
                if a.x is None or b.x is not None:
                    continue
                if p.side == "R":
                    b.x, b.y = a.x + a.w, a.y + p.k - q.k
                elif p.side == "L":
                    b.x, b.y = a.x - b.w, a.y + p.k - q.k
                elif p.side == "B":
                    b.x, b.y = a.x + p.k - q.k, a.y + a.h
                else:
                    b.x, b.y = a.x + p.k - q.k, a.y - b.h
                changed = True
    errors = []
    for da, db in WL.LINKS:
        a, b = da.room, db.room
        if OPP[da.side] != db.side:
            errors.append("%s %s ↔ %s %s: 마주 보는 벽이 아니다" % (a.id, da.name, b.id, db.name))
            continue
        if da.side in "LR":
            ok = (b.x == a.x + a.w if da.side == "R" else a.x == b.x + b.w) and a.y + da.k == b.y + db.k
        else:
            ok = (b.y == a.y + a.h if da.side == "B" else a.y == b.y + b.h) and a.x + da.k == b.x + db.k
        if not ok:
            errors.append("%s %s ↔ %s %s: 위치가 맞지 않는다" % (a.id, da.name, b.id, db.name))
    rooms = list(WL.ROOMS.values())
    for i, a in enumerate(rooms):
        if a.x is None:
            errors.append("%s: 어디에도 이어지지 않았다" % a.id)
            continue
        for b in rooms[i + 1:]:
            if b.x is not None and a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h:
                errors.append("%s와 %s가 겹친다" % (a.id, b.id))
    for r in rooms:
        for d in r.doors:
            limit = r.h if d.side in "LR" else r.w
            if not 0 <= d.k < limit:
                errors.append("%s %s: 방 밖의 문" % (r.id, d.name))
    return errors


# ---------------- 씬 쓰기 ----------------
def v2(x, y):
    return "Vector2(%s, %s)" % (num(x), num(y))


def num(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.2f" % v).rstrip("0")


def rect_list(rects):
    return "Array[Rect2]([%s])" % ", ".join("Rect2(%s, %s, %s, %s)" % tuple(num(v) for v in r) for r in rects)


SIDE_ENUM = {"L": 0, "R": 1, "T": 2, "B": 3}


def write_room(b):
    r = b.r
    ext = [("Script", "res://rooms/room.gd", "room"), ("Script", "res://rooms/room_terrain.gd", "terrain")]
    used = set()

    def need(kind, path, rid):
        if rid not in used:
            used.add(rid)
            ext.append((kind, path, rid))
        return rid

    body = []
    body.append('[node name="%s" type="Node2D"]\nscript = ExtResource("room")\nsize = %s\nzone = %d\ndisplay_name = "%s"\n'
                % (r.id.upper(), v2(b.W, b.H), r.zone, r.name))
    body.append('[node name="Terrain" type="Node2D" parent="."]\nscript = ExtResource("terrain")\nzone = %d\nsolids = %s\nplatforms = %s\nthin_walls = %s\nstory_walls = %s\ndecor_seed = %d\n'
                % (r.zone, rect_list(b.solids), rect_list(b.plats), rect_list(b.thins), rect_list(b.storys), seed_of(r.id)))
    if "theme" in r.opt:
        body[-1] += 'theme = &"%s"\n' % r.opt["theme"]
    if b.hollows:
        body[-1] += "hollows = %s\n" % rect_list(b.hollows)

    def area(name, script, rect, extra=""):
        rid = need("Script", script, script.split("/")[-1].split(".")[0])
        body.append('[node name="%s" type="Area2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\n%s'
                    % (name, v2(rect[0], rect[1]), rid, v2(rect[2], rect[3]), extra))

    for i, l in enumerate(b.ladders):
        area("Ladder%d" % (i + 1), "res://rooms/ladder.gd", l)
    for i, w in enumerate(b.waters):
        area("Water%d" % (i + 1), "res://rooms/water_zone.gd", w)
    for i, s in enumerate(b.spikes):
        area("Spikes%d" % (i + 1), "res://rooms/hazard.gd", s)
    for i, c in enumerate(b.windcols):
        area("WindColumn%d" % (i + 1), "res://rooms/wind_column.gd", c)
    for i, w in enumerate(b.winds):
        rid = need("Script", "res://rooms/wind_platform.gd", "wind_platform")
        body.append('[node name="Wind%d" type="StaticBody2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\n'
                    % (i + 1, v2(w[0], w[1]), rid, v2(w[2], w[3])))
    for i, f in enumerate(b.fogs):
        rid = need("Script", "res://rooms/fog_wall.gd", "fog_wall")
        body.append('[node name="Fog%d" type="StaticBody2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\n'
                    % (i + 1, v2(f[0], f[1]), rid, v2(f[2], f[3])))
    for name, g in b.gates.items():
        rid = need("Script", "res://rooms/gate.gd", "gate")
        x, y, w, h = g["rect"]
        extra = "opens = %d\n" % g["opens"]
        if g["opens"] == 1:
            extra += "boss_zone = %d\n" % g["zone"]
        if "key" in g:
            extra += 'key = "%s"\n' % g["key"]
        body.append('[node name="%s" type="StaticBody2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\n%s'
                    % (name, v2(x, y), rid, v2(w, h), extra))
    for kind, name, data, extra in b.nodes:
        if kind == "door":
            d = extra
            area(name, "res://rooms/room_door.gd", data, 'side = %d\ntarget_room = "%s"\ntarget_door = &"%s"\n'
                 % (SIDE_ENUM[d.side], d.target.room.path, d.target.name))
        elif kind == "practice":
            area(name, "res://rooms/room_door.gd", data, 'side = 0\ntarget_room = "res://rooms/test_room.tscn"\ntarget_door = &"DoorVillage"\n')
        elif kind == "shelter":
            area(name, "res://rooms/shelter.gd", data)
        elif kind == "hanui":
            area(name, "res://rooms/hanui.gd", data)
        elif kind == "lore":
            area(name, "res://rooms/lore_stone.gd", data)
        elif kind == "item":
            area(name, "res://rooms/health_item.gd", data)
        elif kind == "lever":
            area(name, "res://rooms/lever.gd", data, 'gate_path = NodePath("../%s")\n' % extra)
        elif kind == "arena":
            area(name, "res://rooms/boss_arena.gd", data, 'boss_path = NodePath("../Boss")\ngate_paths = Array[NodePath]([%s])\n'
                 % ", ".join('NodePath("../%s")' % p for p in extra))
        elif kind == "start":
            body.append('[node name="Start" type="Marker2D" parent="."]\nposition = %s\n' % v2(*data))
        elif kind == "merchant":
            area(name, "res://rooms/merchant.gd", data)
        elif kind == "quest":
            area(name, "res://rooms/quest_giver.gd", data, 'quest = &"%s"\n' % extra)
        elif kind == "lost":
            area(name, "res://rooms/lost_item.gd", data, 'target = &"%s"\n' % extra)
        elif kind == "trial":
            area(name, "res://rooms/secret_gate.gd", data,
                 'target_scene = "res://rooms/trials/trial_%d.tscn"\ntarget_mark = &"Exit"\nlabel = "틈 너머의 시련"\n' % extra)
        elif kind == "exit":
            area(name, "res://rooms/secret_gate.gd", data,
                 'target_scene = "%s"\ntarget_mark = &"Trial"\nlabel = "돌아가기"\n' % origin_of(r.zone).path)
        elif kind == "chest":
            coins, stones, charm = extra
            area(name, "res://rooms/chest.gd", data,
                 'reward_coins = %d\nreward_stones = %d\nreward_charm = &"%s"\n' % (coins, stones, charm))
        elif kind == "beat":
            area(name, "res://rooms/story_beat.gd", data, 'key = &"%s"\nmode = %d\nsource = %d\nafter = &"%s"\n'
                 % (extra["key"], extra["mode"], extra["source"], extra["after"]))
        elif kind == "sign":
            area(name, "res://rooms/tutorial_sign.gd", data, 'key = &"%s"\n' % extra)
        elif kind == "revisit":
            area(name, "res://rooms/revisit_spot.gd", data, 'key = &"%s"\n' % extra)
        elif kind == "master":
            rid = need("Script", "res://rooms/master_npc.gd", "master_npc")
            body.append('[node name="%s" type="Node2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\n' % (name, v2(*data), rid))
        elif kind == "dummy":
            rid = need("PackedScene", DUMMY_SCENE, "dummy")
            body.append('[node name="%s" parent="." instance=ExtResource("%s")]\nposition = %s\n' % (name, rid, v2(*data)))
        elif kind == "mark":
            body.append('[node name="%s" type="Marker2D" parent="."]\nposition = %s\n' % (name, v2(*data)))
        elif kind == "altar":
            body.append('[node name="Altar" type="Marker2D" parent="."]\nposition = %s\n' % v2(*data))
        elif kind == "jar":
            rid = need("Script", "res://rooms/breakable.gd", "breakable")
            x, y, w, h = data
            body.append('[node name="%s" type="StaticBody2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\ncoins = %d\nvariant = %d\n'
                        % (name, v2(x + w / 2, y + h), rid, v2(w, h), WL.JAR_COINS, extra))
    for m in b.mobs:
        if m.get("boss"):
            scene = need("PackedScene", BOSS_SCENE, "boss")
            data = need("Resource", "res://data/bosses/%s.tres" % m["species"], "b_" + m["species"])
        else:
            scene = need("PackedScene", MOB_SCENE, "monster")
            data = need("Resource", "res://data/monsters/%s.tres" % m["species"], "m_" + m["species"])
        body.append('[node name="%s" parent="." instance=ExtResource("%s")]\nposition = %s\ndata = ExtResource("%s")\npatrol = %s\n'
                    % (m["name"], scene, v2(m["x"], m["y"]), data, num(m.get("patrol", 80))))
    for i, s in enumerate(b.secret_walls):
        rid = need("Script", "res://rooms/secret_wall.gd", "secret_wall")
        x, y, w, h = s["rect"]
        body.append('[node name="SecretWall%d" type="StaticBody2D" parent="."]\nposition = %s\nscript = ExtResource("%s")\nsize = %s\nhollow = Rect2(%s)\n'
                    % (i + 1, v2(x, y), rid, v2(w, h), ", ".join(num(v) for v in s["hollow"])))
    head = ["[gd_scene format=3]", ""]
    for kind, path, rid in ext:
        head.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid))
    text = "\n".join(head) + "\n\n" + "\n".join(body)
    folder = "trials" if r.kind == "trial" else "zone_%d" % r.zone
    out = os.path.join(ROOT, "rooms", folder, r.id + ".tscn")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def seed_of(text):
    h = 7
    for ch in text:
        h = (h * 131 + ord(ch)) % 1000003
    return h


def write_map(rooms):
    lines = ["class_name WorldMap", "extends RefCounted",
             "## 세계 지도 자료. tools/world_gen.py가 만든다. 손으로 고치지 말고 생성기를 고친다.", "",
             "## 지도 한 칸의 크기 (방 크기는 이 칸의 배수다)", "const CELL: Vector2 = Vector2(%d, %d)" % (CW, CH),
             "const ZONE_NAMES: Array[String] = [%s]" % ", ".join('"%s"' % n for n in WL.ZONE_NAMES), "",
             "## 방 이름 → 구역, 이름, 칸 위치 [x, y, 너비, 높이], 문 [방향, 몇 번째, 이어진 방], 쉼터/보스/체력 아이템 여부, 보스 번호",
             "const ROOMS: Dictionary = {"]
    for r in rooms:
        doors = ", ".join('["%s", %d, "%s"]' % (d.side, d.k, d.target.room.id) for d in r.doors)
        lines.append('\t"%s": {"zone": %d, "name": "%s", "cell": [%d, %d, %d, %d], "doors": [%s], "shelter": %s, "boss": %s, "item": %s, "boss_id": %d},'
                     % (r.id, r.zone, r.name, r.x, r.y, r.w, r.h, doors,
                        "true" if (r.kind == "shelter" or "shelter" in r.opt) else "false",
                        "true" if r.kind == "boss" else "false",
                        "true" if r.kind == "secret" else "false",
                        r.opt.get("boss_id", r.zone)))
    lines.append("}")
    lines.append("")
    lines.append("")
    lines.append("## 방 씬 경로로 방 이름을 찾는다.")
    lines.append("static func room_of(scene_path: String) -> String:")
    lines.append("\treturn scene_path.get_file().get_basename()")
    lines.append("")
    with open(os.path.join(ROOT, "data", "world_map.gd"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def main():
    first = WL.build()
    errors = place(first)
    if errors:
        print("\n".join(errors))
        sys.exit(1)
    rooms = sorted(WL.ROOMS.values(), key=lambda r: r.id)
    builders = []
    for r in rooms:
        b = Builder(r)
        b.fill()
        b.finish()
        missing = decorate(b)
        if missing:
            print("\n".join(missing))
        write_room(b)
        builders.append(b)
    for zone in sorted(WL.TRIAL_REWARDS):
        write_room(build_trial(zone))
    write_map(rooms)
    print("방 %d개" % len(rooms), {z: sum(1 for r in rooms if r.zone == z) for z in range(0, 7)})
    return builders


if __name__ == "__main__":
    main()
