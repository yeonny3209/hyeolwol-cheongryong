# -*- coding: utf-8 -*-
"""방과 세계 전체를 실제 이동 능력으로 오갈 수 있는지 검사한다.

쓰는 법: python -X utf8 tools/world_check.py [방 이름...]
1) 방마다: 큰 줄기 문(추가 능력이 필요 없는 문)끼리 서로 오갈 수 있는지, 곁가지 문은 그 능력으로 오가는지,
   쉼터/아이템/지렛대에 닿는지, 능력이 필요한 아이템이 능력 없이 닿지는 않는지.
2) 세계 전체(방 이름을 주지 않았을 때): 첫 방에서 시작해 지렛대를 당기고 보스를 잡아 능력을 얻으며
   모든 방과 문에 닿는지, 보스를 어떤 차례로 잡게 되는지.
- 밟을 수 있는 면, 사다리 칸, 물속 칸(헤엄), 굴뚝 꼭대기(벽 타기)를 마디로, 점프/낙하/오르내림을 간선으로 잇는다.
- 점프 거리는 data/tuning.tres 값(점프 56px/0.36초, 더블 점프 40px, 이동 130px/s, 공중 대시 120px)으로 계산하고 15% 여유를 둔다.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world_gen as WG  # noqa: E402
import world_layout as WL  # noqa: E402
from world_layout import DJ, WALL, AIR, SWIM, WREAD, FOG, WSTEPS, LEVEL  # noqa: E402

JUMP_H, APEX_T = 56.0, 0.36
G_UP = 2 * JUMP_H / APEX_T ** 2
G_DOWN = G_UP * 1.3
DJ_V = math.sqrt(2 * G_UP * 40.0)
SPEED, AIR_DASH, MAX_FALL = 130.0, 120.0, 400.0
HALF_W, BODY_H = 11, 38          # 몸 24×40에서 1px씩 여유
SAMPLE = 6
LADDER_STEP = 40
WATER_STEP = 44
SWIM_FEET = 24                   # 수면에서 헤엄칠 때 발끝 깊이
# 보스 처치로 얻는 이동 능력 (GDD 3.2). 2단 점프는 처음부터 있다
BOSS_REWARDS = {1: {WREAD}, 2: {WALL, FOG}, 3: {AIR, SWIM}, 4: {WSTEPS}}
START_ABILITIES = {DJ}
# 능력이 있어야만 닿아야 하는 아이템
GATED_ITEMS = (DJ, WALL, AIR, SWIM, WREAD, FOG, WSTEPS)
# 문이 늘 열린 것으로 보는 쇠살: 0 보스 싸움터(평소 열림), 4 비급을 고르면 열리는 프롤로그 문


def fall_time(d):
    t1 = MAX_FALL / G_DOWN
    d1 = 0.5 * G_DOWN * t1 * t1
    return math.sqrt(2 * max(d, 0) / G_DOWN) if d <= d1 else t1 + (d - d1) / MAX_FALL


def reach(dh, ab):
    """dh만큼 높은 곳(음수면 낮은 곳)에 내려앉을 때 갈 수 있는 가로 거리."""
    apex = JUMP_H + (40 if DJ in ab else 0)
    t = APEX_T + (DJ_V / G_UP if DJ in ab else 0) + fall_time(apex - dh)
    return (SPEED * t + (AIR_DASH * 0.8 if AIR in ab else 0)) * 0.85


def overlap(a, x0, y0, x1, y1):
    return x0 < a[0] + a[2] and a[0] < x1 and y0 < a[1] + a[3] and a[1] < y1


class Graph:
    def __init__(self, b, ab, open_gates):
        self.b, self.ab = b, frozenset(ab)
        self.apex = JUMP_H + (40 if DJ in ab else 0)
        self.solid = [tuple(r) for r in b.solids]
        if FOG not in ab:
            self.solid += [tuple(f) for f in b.fogs]
        for name, g in b.gates.items():
            if name not in open_gates:
                self.solid.append(tuple(g["rect"]))
        self.waters = [tuple(w) for w in b.waters]
        self.block = self.solid + [tuple(s) for s in b.spikes]
        if SWIM not in ab:
            self.block += self.waters
        self.nodes = []          # (x0, x1, y, 종류)
        self.edges = {}
        self._spans()
        self._ladders()
        if SWIM in ab:
            self._water()
        if WALL in ab:
            self._chimneys()
        self._jumps()

    def _node(self, x0, x1, y, kind):
        self.nodes.append((x0, x1, y, kind))
        return len(self.nodes) - 1

    def _link(self, a, c, both=False):
        self.edges.setdefault(a, set()).add(c)
        if both:
            self.edges.setdefault(c, set()).add(a)

    # 밟을 수 있는 면: 위로 몸 높이만큼 비어 있고, 가시나 (헤엄 못 할 때) 물에 잠기지 않은 곳
    def _spans(self):
        tops = list(self.solid) + [tuple(p) for p in self.b.plats]
        if WREAD in self.ab:
            tops += [tuple(w) for w in self.b.winds]
        for r in tops:
            x0, x1, y = r[0], r[0] + r[2], r[1]
            if y <= 0 or y >= self.b.H:
                continue
            parts = [(x0, x1)]
            for s in self.block:
                if s is r or not (s[1] < y and s[1] + s[3] > y - BODY_H and s[0] < x1 and x0 < s[0] + s[2]):
                    continue
                a, c = s[0], s[0] + s[2]
                nxt = []
                for p0, p1 in parts:
                    if c <= p0 or a >= p1:
                        nxt.append((p0, p1))
                        continue
                    if a > p0:
                        nxt.append((p0, a))
                    if c < p1:
                        nxt.append((c, p1))
                parts = nxt
            for p0, p1 in parts:
                if p1 - p0 >= 6:
                    self._node(p0, p1, y, "span")

    def _spans_near(self, x, y, tol):
        return [i for i, (x0, x1, sy, k) in enumerate(self.nodes) if k == "span" and x0 - 8 <= x <= x1 + 8 and abs(sy - y) <= tol]

    def _ladders(self):
        columns = self.b.windcols if WSTEPS in self.ab else []
        for lx, ly, lw, lh in list(self.b.ladders) + list(columns):
            cx = lx + lw / 2
            top, bottom = ly + 24, ly + lh
            ys = [top + k * LADDER_STEP for k in range(int((bottom - top) // LADDER_STEP) + 1)]
            if bottom - ys[-1] > 4:
                ys.append(bottom)
            prev = None
            for y in ys:
                i = self._node(cx, cx, y, "ladder")
                if prev is not None:
                    self._link(prev, i, True)
                prev = i
                for j in self._spans_near(cx, y, LADDER_STEP / 2):
                    self._link(i, j, True)

    def _water(self):
        bodies = []
        for wx, wy, ww, wh in self.waters:
            first = len(self.nodes)
            xs = [wx + 12 + k * WATER_STEP for k in range(max(1, int((ww - 24) // WATER_STEP) + 1))]
            ys = [wy + SWIM_FEET + k * WATER_STEP for k in range(max(1, int((wh - SWIM_FEET) // WATER_STEP) + 1))]
            grid = {}
            for iy, y in enumerate(ys):
                for ix, x in enumerate(xs):
                    if any(overlap(s, x - 8, y - 20, x + 8, y) for s in self.solid):
                        continue
                    grid[(ix, iy)] = self._node(x, x, y, "surface" if iy == 0 else "water")
            for (ix, iy), n in grid.items():
                for dx, dy in ((1, 0), (0, 1)):
                    m = grid.get((ix + dx, iy + dy))
                    if m is None:
                        continue
                    x0, x1 = sorted((xs[ix], xs[ix + dx]))
                    y0, y1 = sorted((ys[iy], ys[iy + dy]))
                    if not any(overlap(s, x0 - 8, y0 - 20, x1 + 8, y1) for s in self.solid):
                        self._link(n, m, True)
                x, y = self.nodes[n][0], self.nodes[n][2]
                # 물 바로 아래 마른 바닥에서는 뛰어올라 물에 들고, 물에서는 가라앉아 내려선다
                for j in self._spans_near(x, y + 20, WATER_STEP / 2 + 24):
                    self._link(n, j, True)
            bodies.append(range(first, len(self.nodes)))
        # 맞붙은 물끼리는 헤엄쳐 건너간다
        for a in range(len(bodies)):
            for c in range(a + 1, len(bodies)):
                for i in bodies[a]:
                    for j in bodies[c]:
                        p, q = self.nodes[i], self.nodes[j]
                        if abs(p[0] - q[0]) <= WATER_STEP * 1.5 and abs(p[2] - q[2]) <= WATER_STEP * 1.5:
                            x0, x1 = sorted((p[0], q[0]))
                            y0, y1 = sorted((p[2], q[2]))
                            if not any(overlap(s, x0 - 8, y0 - 20, x1 + 8, y1) for s in self.solid):
                                self._link(i, j, True)

    def _chimneys(self):
        rights, lefts = {}, {}
        for r in self.solid:
            rights.setdefault(r[0] + r[2], []).append((r[1], r[1] + r[3]))
            lefts.setdefault(r[0], []).append((r[1], r[1] + r[3]))

        def faces(d):
            out = []
            for x, segs in d.items():
                segs.sort()
                cur = None
                for a, c in segs:
                    if cur and a <= cur[1] + 1:
                        cur[1] = max(cur[1], c)
                    else:
                        if cur:
                            out.append((x, cur[0], cur[1]))
                        cur = [a, c]
                if cur:
                    out.append((x, cur[0], cur[1]))
            return out
        for ax, a0, a1 in faces(rights):
            for bx, b0, b1 in faces(lefts):
                if not 50 <= bx - ax <= 104:
                    continue
                top, bottom = max(a0, b0), min(a1, b1)
                if bottom - top < 60:
                    continue
                c = self._node(ax + 12, bx - 12, top + 8, "climb")
                for j, (x0, x1, sy, k) in enumerate(self.nodes[:c]):
                    if k != "climb" and x1 > ax and x0 < bx and top < sy <= bottom + 100:
                        self._link(j, c)

    def _jumps(self):
        n = len(self.nodes)
        for i in range(n):
            A = self.nodes[i]
            if A[3] == "water":
                continue
            for j in range(n):
                B = self.nodes[j]
                if i == j or B[3] in ("water", "climb") or (A[3] == B[3] == "ladder" and A[0] == B[0]):
                    continue
                dh = A[2] - B[2]
                if dh > self.apex - 6:
                    continue
                r = reach(dh, self.ab)
                if max(0, B[0] - A[1], A[0] - B[1]) > r + 24:
                    continue
                if self._path_ok(A, B, r):
                    self._link(i, j)

    def _path_ok(self, A, B, r):
        ax0, ax1, ay, ak = A
        bx0, bx1, by, bk = B
        mid_b = (bx0 + bx1) / 2
        if ak == "span":
            xa_list = [min(max(t, ax0 + 2), ax1 - 2) for t in (mid_b, bx0 - 12, bx1 + 12, ax0 + 12, ax1 - 12)] + [ax1 + 12, ax0 - 12]
            xa_list = sorted(set(xa_list), key=lambda x: abs(x - mid_b))
        else:
            xa_list = [(ax0 + ax1) / 2, ax0, ax1]
        top = min(ay, by)
        ym_list = [top - 6, top - 30, ay - self.apex + 8]
        tried = set()
        for xa in xa_list:
            if bk == "span":
                xb_list = sorted({min(max(v, bx0 + 2), bx1 - 2) for v in (xa, xa + 24, xa - 24, bx0 + 12, bx1 - 12, mid_b)}, key=lambda x: abs(x - xa))
            else:
                xb_list = [mid_b]
            for xb in xb_list:
                if abs(xb - xa) > r + 20:
                    continue
                for ym in ym_list:
                    if ym < ay - self.apex + 6 or ym > top - 4 or (xa, xb, ym) in tried:
                        continue
                    tried.add((xa, xb, ym))
                    if self._clear(xa, ay, xb, by, ym):
                        return True
        return False

    def _clear(self, xa, ya, xb, yb, ym):
        """세 토막 길(제자리 솟기 → 가로질러 가기 → 내려앉기)에 몸이 걸리지 않는지."""
        x_lo, x_hi = min(xa, xb) - HALF_W, max(xa, xb) + HALF_W
        y_lo, y_hi = min(ym, ya, yb) - BODY_H, max(ya, yb)
        blocks = [s for s in self.block if overlap(s, x_lo, y_lo, x_hi, y_hi)]
        if not blocks:
            return True
        for (p0, q0), (p1, q1) in (((xa, ya - 1), (xa, ym)), ((xa, ym), (xb, ym)), ((xb, ym), (xb, yb - 1))):
            steps = max(1, int(max(abs(p1 - p0), abs(q1 - q0)) / SAMPLE))
            for k in range(steps + 1):
                t = k / steps
                x, y = p0 + (p1 - p0) * t, q0 + (q1 - q0) * t
                for s in blocks:
                    if overlap(s, x - HALF_W, y - BODY_H, x + HALF_W, y - 1):
                        return False
        return True

    # --- 찾기 ---
    def find(self, x, y, kinds, dx=20, up=12, down=40):
        best, score = None, None
        for i, (x0, x1, ny, k) in enumerate(self.nodes):
            if k not in kinds or not (x0 - dx <= x <= x1 + dx) or not (-up <= ny - y <= down):
                continue
            sc = abs(ny - y) + max(0, x0 - x, x - x1)
            if best is None or sc < score:
                best, score = i, sc
        return best

    def door_node(self, d):
        b = self.b
        if d.side in "LR":
            x = WG.DOOR_W + 40 if d.side == "L" else b.W - WG.DOOR_W - 40
            return self.find(x, b.fy(d.k), ("span", "surface", "water"), up=16, down=28)
        cx = b.cx(d.k)
        if d.side == "T":
            return self.find(cx, 40, ("ladder", "surface", "water"), dx=24, up=48, down=60)
        return self.find(cx, b.H, ("ladder", "water", "surface"), dx=24, up=90, down=20)

    def point_node(self, x, y):
        return self.find(x, y, ("span", "surface", "water", "ladder"), dx=20, up=12, down=44)

    def reachable(self, start):
        seen, todo = {start}, [start]
        while todo:
            n = todo.pop()
            for m in self.edges.get(n, ()):
                if m not in seen:
                    seen.add(m)
                    todo.append(m)
        return seen


# ---------------- 방 하나 ----------------
def gate_names(b, opens=None):
    return {name for name, g in b.gates.items() if g["opens"] != 3 and (opens is None or g["opens"] in opens)}


def points(b):
    """쉼터, 아이템, 지렛대, 시작점, 보스 자리: (종류, 이름, x, y, 덧붙임)"""
    out = []
    for kind, name, data, extra in b.nodes:
        if kind in ("shelter", "item", "lever", "hanui", "lore"):
            out.append((kind, name, data[0] + data[2] / 2, data[1] + data[3], extra))
        elif kind == "start":
            out.append(("start", name, data[0], data[1], None))
    for m in b.mobs:
        if m.get("boss"):
            out.append(("boss", "Boss", m["x"], b.G, None))
    return out


def check_room(b):
    r = b.r
    base = set(LEVEL[r.zone])
    every = gate_names(b)
    g = Graph(b, base, every)
    problems = []
    node = {d.name: g.door_node(d) for d in r.doors if not d.req}
    for name, n in node.items():
        if n is None:
            problems.append("%s: 문 자리를 못 찾음" % name)
    main = [d for d in r.doors if not d.req and node[d.name] is not None]
    for a in main:
        seen = g.reachable(node[a.name])
        for c in main:
            if c is not a and node[c.name] not in seen:
                problems.append("%s → %s 못 감" % (a.name, c.name))
    if not main:
        return problems
    home = node[main[0].name]
    for d in r.doors:
        if not d.req:
            continue
        gg = Graph(b, base | set(d.req), every)
        n, h = gg.door_node(d), gg.door_node(main[0])
        if n is None or n not in gg.reachable(h) or h not in gg.reachable(n):
            problems.append("%s(곁가지 %s) 못 오감" % (d.name, "+".join(sorted(d.req))))
    for kind, name, x, y, extra in points(b):
        need = set(base)
        if kind == "item" and r.opt.get("item") in GATED_ITEMS:
            need.add(r.opt["item"])
        opened = every - {extra} if kind == "lever" else every
        gg = Graph(b, need, opened)
        p = gg.point_node(x, y)
        doors = [gg.door_node(d) for d in r.doors]
        if p is None or not any(e is not None and p in gg.reachable(e) for e in doors):
            problems.append("%s 못 닿음" % name)
        elif not any(e is not None and e in gg.reachable(p) for e in doors) and kind != "start":
            problems.append("%s에서 못 나옴" % name)
        if need != base:
            weak = Graph(b, base, every)
            p = weak.point_node(x, y)
            entry = [weak.door_node(d) for d in r.doors if not d.req]
            if p is not None and any(e is not None and p in weak.reachable(e) for e in entry):
                problems.append("%s: 능력 없이도 닿음" % name)
    return problems


# ---------------- 세계 전체 ----------------
def boss_id(r):
    """보스 번호: 구역 번호, 최종 보스는 WL.FINAL_ID"""
    return r.opt.get("boss_id", r.zone)


def world_check(builders):
    by_id = {b.r.id: b for b in builders}
    ab, bosses, levers, items = set(START_ABILITIES), [], set(), set()
    entries = {("z0_01", "Start")}
    reached, visited = set(), set()
    cache = {}

    def graph_for(b):
        opens = gate_names(b, {0, 4})
        opens |= {n for n, gt in b.gates.items() if gt["opens"] == 1 and gt["zone"] in bosses}
        opens |= {n for n, gt in b.gates.items() if gt["opens"] == 2 and gt["key"] in levers}
        key = (b.r.id, frozenset(ab), frozenset(opens))
        if key not in cache:
            cache[key] = Graph(b, ab, opens)
        return cache[key]

    changed = True
    while changed:
        changed = False
        for rid, entry in sorted(entries):
            b = by_id[rid]
            g = graph_for(b)
            visited.add(rid)
            if entry == "Start":
                start = [g.point_node(x, y) for k, n, x, y, e in points(b) if k == "start"][0]
            else:
                start = g.door_node(next(d for d in b.r.doors if d.name == entry))
            if start is None:
                continue
            seen = g.reachable(start)
            for d in b.r.doors:
                if (rid, d.name) not in reached and g.door_node(d) in seen:
                    reached.add((rid, d.name))
                    entries.add((d.target.room.id, d.target.name))
                    changed = True
            for kind, name, x, y, extra in points(b):
                if g.point_node(x, y) not in seen:
                    continue
                if kind == "lever" and b.gates[extra]["key"] not in levers:
                    levers.add(b.gates[extra]["key"])
                    changed = True
                elif kind == "item":
                    items.add(rid)
                elif kind == "boss" and boss_id(b.r) not in bosses:
                    bosses.append(boss_id(b.r))
                    ab |= BOSS_REWARDS.get(boss_id(b.r), set())
                    print("  보스 %d (%s) 처치 → 능력 %s" % (boss_id(b.r), rid, sorted(ab)))
                    changed = True
    problems = []
    for r in sorted(WL.ROOMS.values(), key=lambda r: r.id):
        if r.id not in visited:
            problems.append("%s: 들어가지 못한 방" % r.id)
            continue
        for d in r.doors:
            if (r.id, d.name) not in reached:
                problems.append("%s %s: 지나가지 못한 문" % (r.id, d.name))
        if r.kind == "secret" and r.id not in items:
            problems.append("%s: 아이템을 얻지 못함" % r.id)
    missing = [z for z in range(1, WL.FINAL_ID + 1) if z not in bosses]
    if missing:
        problems.append("잡지 못한 보스 구역: %s" % missing)
    return problems


def main():
    only = sys.argv[1:]
    first = WL.build()
    errors = WG.place(first)
    if errors:
        print("\n".join(errors))
        return 1
    builders, bad = [], 0
    for r in sorted(WL.ROOMS.values(), key=lambda r: r.id):
        if only and r.id not in only:
            continue
        b = WG.Builder(r)
        b.fill()
        b.finish()
        builders.append(b)
        problems = check_room(b)
        if problems:
            bad += 1
            print("%s (%s %s): %s" % (r.id, r.kind, r.name, "; ".join(problems)))
    print("[방 검사] 문제 있는 방 %d" % bad)
    if not only:
        problems = world_check(builders)
        for p in problems:
            print("  " + p)
        print("[세계 검사] 문제 %d" % len(problems))
    return 0


if __name__ == "__main__":
    sys.exit(main())
