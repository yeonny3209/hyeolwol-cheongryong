# 적 데이터(.tres) 생성기. 수치는 GDD에 없는 임시값이다.
import os
KIND = dict(SLASH=0, THRUST=1, CHARGE=2, POUNCE=3, DIVE=4, SHOOT=5, RING=6, LOB=7, SLAM=8, BLINK=9, ERUPT=10, SPLASH=11)
BODY = dict(HUMANOID=0, QUADRUPED=1, BIRD=2, WISP=3, SHOOT_SPROUT=4, SLIME=5, STATUE=6, SERPENT=7, CRAB=8)

def M(kind, rng, tele, active, rec, cd, **kw):
    d = dict(kind=kind, range_min=rng[0], range_max=rng[1], telegraph=tele, active=active, recover=rec, cooldown=cd)
    d.update(kw); return d

def C(*v): return v

S = {}
def species(id, name, body, art, pal, size, hp, walk, chase, moves, **kw):
    S[id] = dict(id=id, display_name=name, body=body, art=art, palette=pal, body_size=size, max_hp=hp, walk_speed=walk, chase_speed=chase, moves=moves, **kw)

# 1구역: 변방 마을과 대나무 숲 (튜토리얼, 느리고 예고가 길다)
species("boar", "멧돼지", "QUADRUPED", "boar", [C(.36,.25,.20), C(.54,.40,.30), C(.19,.13,.11), C(.72,.52,.32), C(1,.55,.3)], (30,22), 40, 32, 50,
    [M("CHARGE", (40,200), .7, 1.1, .8, 2.6, speed=200, reach=(30,22), sound="mon_charge")], keep_distance=60)
species("sprout", "죽순 도깨비", "SHOOT_SPROUT", "", [C(.42,.55,.26), C(.62,.74,.36), C(.24,.32,.16), C(.85,.75,.35), C(1,.9,.4)], (20,26), 30, 28, 46,
    [M("POUNCE", (20,150), .55, .6, .6, 2.0, speed=160, count=0, sound="jump")], keep_distance=50)
species("crow", "까마귀", "BIRD", "crow", [C(.13,.13,.19), C(.28,.28,.38), C(.06,.06,.10), C(.9,.25,.2), C(1,.3,.25)], (20,16), 20, 40, 90,
    [M("DIVE", (40,240), .6, .9, .4, 2.4, speed=230, sound="mon_cry")], flying=True, detect_range=240, keep_distance=30)
species("bamboo_ghost", "대숲 검귀", "HUMANOID", "sword", [C(.22,.30,.26), C(.36,.48,.40), C(.11,.16,.14), C(.75,.18,.18), C(1,.5,.4)], (30,54), 380, 40, 85,
    [M("SLASH", (0,60), .5, .15, .3, 1.6, reach=(58,46), follow=1),
     M("SLASH", (0,64), .3, .15, .8, 0, reach=(58,46), weight=0),
     M("THRUST", (60,200), .65, .35, .8, 3.2, speed=320, reach=(44,44)),
     M("POUNCE", (90,240), .75, .6, .9, 5.0, speed=220, count=1, sound="mon_roar")],
    art_scale=1.35, elite=True, knock_scale=0.3, detect_range=260, keep_distance=36)

# 2구역: 폐허 사원 (무겁고 느린 석상, 멀리서 쏘는 불, 사라지는 승려)
species("stone_guard", "석상 수호병", "STATUE", "", [C(.42,.41,.46), C(.58,.57,.62), C(.24,.23,.28), C(.30,.46,.30), C(1,.6,.25)], (28,44), 70, 22, 34,
    [M("SLAM", (0,64), .9, .2, 1.0, 2.8, reach=(56,44), damage=2, count=1, speed=150, sound="mon_wave")], knock_scale=0.4, keep_distance=30)
species("ghost_fire", "귀화", "WISP", "fire", [C(.30,.50,.95), C(.72,.86,1.0), C(.14,.22,.60), C(.55,.78,1.0), C(1,1,1)], (18,18), 25, 25, 45,
    [M("SHOOT", (50,260), .75, .1, .6, 2.4, speed=120, sound="mon_magic")], flying=True, detect_range=260, keep_distance=110)
species("ghost_monk", "망령 승려", "HUMANOID", "palm", [C(.50,.46,.58), C(.70,.66,.78), C(.30,.27,.38), C(.75,.65,1.0), C(.8,.9,1)], (22,40), 45, 30, 50,
    [M("BLINK", (90,240), .5, .05, .1, 4.0, follow=1),
     M("SLASH", (0,46), .5, .15, .6, 1.7, reach=(46,40), sound="mon_magic")], detect_range=230, keep_distance=30)
species("temple_guardian", "사천왕 석상", "STATUE", "", [C(.46,.36,.32), C(.64,.52,.44), C(.26,.18,.17), C(.85,.62,.25), C(1,.4,.2)], (40,64), 260, 20, 34,
    [M("SLAM", (0,84), .9, .2, 1.0, 2.6, reach=(80,60), damage=2, count=2, speed=170, sound="mon_wave"),
     M("SHOOT", (80,320), .8, .1, .8, 3.4, speed=130, count=5, spread=60, sound="mon_magic"),
     M("CHARGE", (70,260), .85, 1.2, 1.0, 4.0, speed=170, sound="mon_charge")],
    art_scale=1.5, elite=True, knock_scale=0.15, detect_range=280, keep_distance=50)

# 3구역: 산중 요새 (병사들, 창과 쇠뇌와 화포)
species("spearman", "요새 창병", "HUMANOID", "spear", [C(.46,.18,.16), C(.62,.28,.22), C(.25,.09,.09), C(.85,.70,.30), C(1,.8,.5)], (24,40), 55, 32, 60,
    [M("THRUST", (0,84), .55, .25, .6, 1.8, speed=240, reach=(56,30))], keep_distance=48)
species("crossbowman", "노궁수", "HUMANOID", "crossbow", [C(.30,.26,.22), C(.46,.40,.32), C(.16,.13,.11), C(.80,.20,.18), C(1,.8,.5)], (24,40), 40, 30, 50,
    [M("SHOOT", (70,330), .8, .1, .6, 2.4, speed=260, sound="enemy_shoot")], detect_range=320, keep_distance=170)
species("cannoneer", "화포병", "HUMANOID", "cannon", [C(.34,.30,.36), C(.50,.46,.54), C(.18,.16,.20), C(.95,.45,.20), C(1,.8,.5)], (24,40), 50, 28, 45,
    [M("LOB", (80,320), .85, .1, .9, 3.2, reach=(34,0), sound="enemy_shoot")], detect_range=330, keep_distance=180)
species("mace_captain", "철퇴 부장", "HUMANOID", "mace", [C(.36,.16,.14), C(.54,.26,.20), C(.18,.08,.08), C(.92,.74,.30), C(1,.6,.3)], (32,56), 560, 36, 80,
    [M("SLASH", (0,70), .55, .15, .2, 1.8, reach=(66,52), follow=1),
     M("SLAM", (0,74), .4, .2, 1.0, 0, reach=(66,52), damage=2, count=1, speed=170, weight=0, sound="mon_wave"),
     M("CHARGE", (70,260), .7, 1.0, .9, 3.6, speed=230, sound="mon_charge"),
     M("POUNCE", (90,260), .7, .6, .9, 5.0, speed=230, count=2, sound="mon_roar")],
    art_scale=1.4, elite=True, knock_scale=0.25, detect_range=280, keep_distance=40)

# 4구역: 안개 협곡 (바람, 낭떠러지 위의 날짐승, 빠른 짐승)
species("wind_spirit", "바람 정령", "WISP", "wind", [C(.62,.78,.80), C(.88,.96,.96), C(.34,.48,.52), C(.75,.95,1.0), C(.2,.3,.35)], (20,20), 40, 30, 55,
    [M("SHOOT", (50,290), .7, .1, .6, 2.4, speed=150, count=3, spread=40, sound="mon_magic")], flying=True, detect_range=290, keep_distance=110)
species("hawk", "매 요괴", "BIRD", "hawk", [C(.46,.32,.22), C(.70,.56,.40), C(.24,.16,.11), C(.95,.80,.35), C(1,.85,.3)], (22,18), 40, 50, 120,
    [M("DIVE", (40,270), .5, .8, .35, 1.9, speed=300, sound="mon_cry")], flying=True, detect_range=280, keep_distance=40)
species("mist_wolf", "안개 늑대", "QUADRUPED", "wolf", [C(.52,.56,.62), C(.76,.80,.86), C(.28,.30,.36), C(.60,.85,1.0), C(.6,.95,1)], (30,26), 60, 50, 110,
    [M("POUNCE", (50,210), .5, .6, .6, 1.9, speed=220, count=0, sound="mon_roar"),
     M("SLASH", (0,44), .4, .12, .5, 1.1, reach=(42,26))], detect_range=260, keep_distance=40)
species("wind_lord", "풍백", "HUMANOID", "fan", [C(.28,.40,.46), C(.44,.60,.66), C(.14,.22,.26), C(.70,.95,1.0), C(.8,1,1)], (30,54), 650, 36, 70,
    [M("BLINK", (110,320), .5, .05, .1, 4.5, follow=1),
     M("SHOOT", (0,320), .6, .1, .7, 2.6, speed=170, count=5, spread=70, sound="mon_magic"),
     M("RING", (0,220), .9, .1, .9, 4.2, speed=120, count=10, sound="mon_magic"),
     M("ERUPT", (40,300), .8, .1, .8, 3.8, reach=(26,90), count=3, sound="mon_burst")],
    art_scale=1.4, elite=True, knock_scale=0.2, detect_range=300, keep_distance=110)

# 5구역: 지하 수맥 (물과 바위)
species("water_serpent", "물뱀", "SERPENT", "", [C(.18,.44,.42), C(.36,.70,.62), C(.08,.24,.24), C(.90,.80,.30), C(1,.95,.4)], (26,32), 60, 22, 40,
    [M("THRUST", (0,74), .5, .2, .6, 1.6, speed=160, reach=(56,30), sound="mon_spit"),
     M("SHOOT", (74,250), .65, .1, .6, 2.6, speed=160, sound="mon_spit")], detect_range=260, keep_distance=44)
species("rock_crab", "바위게", "CRAB", "", [C(.52,.32,.24), C(.74,.48,.34), C(.28,.16,.13), C(.40,.70,.70), C(.3,1,.9)], (32,22), 80, 40, 62,
    [M("SLASH", (0,48), .5, .12, .2, 1.8, reach=(48,26), follow=1),
     M("SLASH", (0,52), .22, .12, .7, 0, reach=(48,26), weight=0),
     M("CHARGE", (60,190), .6, .8, .8, 3.0, speed=180, sound="mon_charge")], knock_scale=0.5, keep_distance=36)
species("water_slime", "물방울 요괴", "SLIME", "", [C(.26,.60,.80), C(.60,.88,.98), C(.12,.34,.52), C(.45,.80,1.0), C(.05,.15,.25)], (24,18), 50, 24, 44,
    [M("SPLASH", (0,170), .6, .6, .6, 2.6, speed=170, count=5, sound="mon_spit"),
     M("POUNCE", (40,150), .5, .6, .6, 2.0, speed=150, count=0, sound="jump")], keep_distance=60)
species("river_turtle", "수맥 거북", "QUADRUPED", "turtle", [C(.24,.36,.34), C(.40,.56,.50), C(.12,.20,.19), C(.60,.85,.75), C(1,.85,.4)], (52,36), 480, 20, 36,
    [M("CHARGE", (60,320), .85, 1.4, 1.0, 3.6, speed=240, sound="mon_charge"),
     M("SPLASH", (0,220), .7, .6, .8, 3.2, speed=220, count=7, sound="mon_spit"),
     M("SLAM", (0,80), .8, .2, 1.0, 3.0, reach=(70,40), damage=2, count=2, speed=180, sound="mon_wave"),
     M("ERUPT", (90,320), .9, .1, .8, 4.0, reach=(24,100), count=2, sound="mon_burst")],
    art_scale=1.6, elite=True, knock_scale=0.1, detect_range=300, keep_distance=60)

# 6구역: 최종 구역 (그림자와 균열, 앞 구역 짐승의 타락한 모습)
species("shadow_blade", "그림자 검객", "HUMANOID", "twin", [C(.14,.10,.16), C(.28,.20,.30), C(.06,.04,.08), C(.85,.15,.25), C(1,.2,.3)], (24,40), 90, 45, 100,
    [M("BLINK", (80,240), .45, .05, .1, 4.0, follow=1),
     M("SLASH", (0,52), .35, .12, .2, 1.4, reach=(50,40), follow=2),
     M("SLASH", (0,56), .2, .12, .7, 0, reach=(50,40), weight=0),
     M("THRUST", (60,190), .45, .3, .7, 2.6, speed=360, reach=(40,40))], detect_range=280, keep_distance=36)
species("rift_eye", "균열의 눈", "WISP", "eye", [C(.20,.08,.14), C(.40,.18,.26), C(.08,.02,.06), C(.95,.20,.25), C(1,.3,.3)], (22,22), 70, 25, 50,
    [M("RING", (0,270), .8, .1, .8, 3.0, speed=110, count=8, sound="mon_magic"),
     M("SHOOT", (60,300), .6, .1, .6, 2.2, speed=200, count=3, spread=20, sound="mon_magic")], flying=True, detect_range=290, keep_distance=120)
species("corrupt_boar", "타락한 멧돼지", "QUADRUPED", "boar", [C(.24,.10,.12), C(.42,.18,.20), C(.10,.04,.06), C(.95,.25,.20), C(1,.25,.2)], (32,24), 110, 40, 70,
    [M("CHARGE", (40,230), .5, 1.1, .7, 2.2, speed=270, sound="mon_charge"),
     M("POUNCE", (60,200), .55, .6, .8, 3.4, speed=200, count=1, sound="mon_roar")], keep_distance=60)
species("shadow_general", "그림자 장수", "HUMANOID", "sword", [C(.12,.08,.14), C(.26,.18,.30), C(.05,.03,.07), C(.95,.20,.30), C(1,.25,.3)], (32,60), 900, 45, 95,
    [M("SLASH", (0,70), .45, .12, .15, 1.8, reach=(70,56), follow=1),
     M("SLASH", (0,74), .25, .12, .15, 0, reach=(70,56), follow=2, weight=0),
     M("SLAM", (0,80), .35, .2, .9, 0, reach=(70,56), damage=2, count=2, speed=200, weight=0, sound="mon_wave"),
     M("BLINK", (100,320), .5, .05, .1, 4.0, follow=4),
     M("THRUST", (0,200), .4, .3, .7, 0, speed=380, reach=(50,50), weight=0),
     M("SHOOT", (60,320), .6, .1, .7, 3.0, speed=220, count=5, spread=50, sound="mon_magic"),
     M("ERUPT", (40,300), .8, .1, .8, 4.2, reach=(26,100), count=3, sound="mon_burst")],
    art_scale=1.5, elite=True, knock_scale=0.1, detect_range=300, keep_distance=40)

# 보스가 불러내는 것들 (4구역 염무의 병사 영혼, 최종 천공의 구름 손과 소랑의 잔영)
species("soldier_spirit", "병사 영혼", "HUMANOID", "spear", [C(.60,.30,.30), C(.80,.50,.46), C(.34,.14,.16), C(.95,.40,.30), C(1,.8,.7)], (24,40), 30, 40, 80,
    [M("THRUST", (0,80), .6, .25, .7, 2.0, speed=230, reach=(52,30))], keep_distance=40, detect_range=400)
species("cloud_hand", "구름 손", "WISP", "cloud", [C(.86,.84,.74), C(.98,.96,.88), C(.60,.56,.44), C(1,.84,.36), C(1,1,.9)], (26,26), 60, 40, 70,
    [M("DIVE", (30,260), .8, .9, .7, 3.0, speed=220, sound="mon_cry"),
     M("SLASH", (0,46), .6, .15, .7, 2.0, reach=(44,40))], flying=True, detect_range=500, keep_distance=40)
species("sorang_echo", "소랑의 잔영", "HUMANOID", "", [C(.50,.62,.66), C(.70,.82,.86), C(.30,.40,.44), C(.60,.85,1.0), C(.9,1,1)], (26,46), 80, 45, 110,
    [M("BLINK", (90,300), .5, .05, .1, 3.6, follow=1), M("SLASH", (0,60), .45, .12, .8, 1.6, reach=(56,44))], art_scale=1.2, detect_range=500, keep_distance=36)

DEFAULTS = dict(range_min=0.0, range_max=48.0, telegraph=0.5, active=0.2, recover=0.6, cooldown=2.0, damage=1, speed=160.0, reach=(40,40), count=1, spread=0.0, weight=1.0, follow=-1, sound="enemy_slash")

def num(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, int): return str(v)
    return repr(float(v))

def vec(v): return "Vector2(%s, %s)" % (num(float(v[0])), num(float(v[1])))

def write(sp):
    lines = ['[gd_resource type="Resource" script_class="MonsterData" format=3]', '',
             '[ext_resource type="Script" path="res://enemies/monster_data.gd" id="1_data"]',
             '[ext_resource type="Script" path="res://enemies/monster_move.gd" id="2_move"]', '']
    ids = []
    for i, m in enumerate(sp["moves"]):
        rid = "Resource_m%d" % i; ids.append(rid)
        lines += ['[sub_resource type="Resource" id="%s"]' % rid, 'script = ExtResource("2_move")']
        full = dict(DEFAULTS); full.update(m)
        lines.append("kind = %d" % KIND[full["kind"]])
        for key in ["range_min", "range_max", "telegraph", "active", "recover", "cooldown", "speed", "spread", "weight"]:
            lines.append("%s = %s" % (key, num(float(full[key]))))
        for key in ["damage", "count", "follow"]:
            lines.append("%s = %d" % (key, int(full[key])))
        lines.append("reach = %s" % vec(full["reach"]))
        lines.append('sound = &"%s"' % full["sound"])
        lines.append("")
    lines += ['[resource]', 'script = ExtResource("1_data")', 'id = &"%s"' % sp["id"], 'display_name = "%s"' % sp["display_name"],
              "body = %d" % BODY[sp["body"]], 'art = &"%s"' % sp["art"]]
    pal = ", ".join("%s, %s, %s, 1" % tuple(num(float(c)) for c in col) for col in sp["palette"])
    lines.append("palette = PackedColorArray(%s)" % pal)
    lines.append("art_scale = %s" % num(float(sp.get("art_scale", 1.0))))
    lines.append("body_size = %s" % vec(sp["body_size"]))
    for key, default in [("max_hp", None), ("walk_speed", None), ("chase_speed", None), ("detect_range", 220.0), ("keep_distance", 30.0), ("knock_scale", 1.0)]:
        lines.append("%s = %s" % (key, num(float(sp.get(key, default)))))
    lines.append("flying = %s" % num(bool(sp.get("flying", False))))
    lines.append("elite = %s" % num(bool(sp.get("elite", False))))
    lines.append('moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("%s")' % r for r in ids))
    lines.append("")
    with open("data/monsters/%s.tres" % sp["id"], "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

for sp in S.values(): write(sp)
print(len(S), "species")

# --- 보스 (GDD 3.5): 구역마다 한 명, 6구역은 천관과 최종 보스 천공. 기믹은 BossData.mechanic이 정한다 ---
# 피할 수 없는 붉은 경고(COLLAPSE)는 4구역 염무와 최종 천공에 하나씩만 둔다.
KIND.update(dict(RAIN=12, SUMMON=13, COLLAPSE=14, BEAM=15, SWEEP=16, MIRAGE=17, PULL=18))
B = {}
def boss(id, name, title, zone, body, art, pal, size, hp, walk, chase, stage1, stage2, **kw):
    B[id] = dict(id=id, display_name=name, title=title, zone=zone, body=body, art=art, palette=pal, body_size=size, max_hp=hp,
                 walk_speed=walk, chase_speed=chase, moves=stage1, phase2=stage2, **kw)

# 1구역 한백(종귀): 느리다. 종소리 파동이 바닥을 따라 번지고 박자 사이에 틈이 생긴다. 2페이즈 파동 두 겹과 종소리 고리.
boss("hanbaek", "한백", "풍령촌 종탑의 종지기", 1, "STATUE", "bell",
    [C(.46,.36,.22), C(.66,.52,.30), C(.22,.17,.12), C(.85,.70,.35), C(.9,.95,1)], (40,84), 900, 22, 40,
    [M("SWEEP", (0,520), .9, .1, 1.0, 3.4, reach=(0,30), speed=150, count=1, sound="mon_wave"),
     M("SLAM", (0,110), .85, .2, 1.0, 2.8, reach=(100,70), damage=2, count=1, speed=170, sound="mon_wave"),
     M("SLASH", (0,90), .6, .15, .8, 2.2, reach=(86,60))],
    [M("SWEEP", (0,520), .8, .1, 1.0, 3.6, reach=(0,30), speed=160, count=2, sound="mon_wave"),
     M("SLAM", (0,110), .75, .2, .9, 2.6, reach=(100,70), damage=2, count=2, speed=180, sound="mon_wave"),
     M("RING", (0,420), .9, .1, .9, 4.2, count=12, speed=110, sound="mon_magic"),
     M("SLASH", (0,90), .5, .15, .8, 2.0, reach=(86,60))],
    art_scale=2.0, keep_distance=60, mechanic="beat")

# 2구역 소랑(죽림의 검귀): 빠른 1:1. 단풍과 닮은 베기와 찌르기, 순간이동, 안개 분신.
sorang_combo = [M("SLASH", (0,70), .45, .12, .2, 1.6, reach=(66,50), follow=1),
                M("SLASH", (0,74), .25, .12, .9, 0, reach=(66,50), weight=0)]
boss("sorang", "소랑", "월죽림의 검귀", 2, "HUMANOID", "",
    [C(.12,.20,.18), C(.22,.36,.32), C(.06,.10,.10), C(.55,.80,.95), C(.8,.95,1)], (30,62), 1300, 50, 120,
    sorang_combo + [M("THRUST", (60,260), .55, .3, .9, 2.8, speed=380, reach=(50,44)),
     M("BLINK", (120,400), .5, .05, .1, 4.0, follow=0),
     M("MIRAGE", (0,600), .7, .1, .6, 12.0, count=3, sound="mon_blink")],
    sorang_combo + [M("THRUST", (60,280), .45, .3, .8, 2.4, speed=420, reach=(50,44)),
     M("BLINK", (120,400), .45, .05, .1, 3.4, follow=0),
     M("MIRAGE", (0,600), .6, .1, .6, 9.0, count=3, sound="mon_blink"),
     M("POUNCE", (90,320), .6, .6, .9, 4.0, speed=280, count=0, sound="mon_roar")],
    art_scale=1.55, keep_distance=40, mechanic="clones")

# 3구역 청연(이무기): 물기둥, 끌어당기는 소용돌이, 찢긴 몸에서 쏟아지는 금빛 물줄기.
boss("cheongyeon", "청연", "경호 수몰 사원의 이무기", 3, "SERPENT", "imugi",
    [C(.14,.34,.44), C(.30,.58,.68), C(.06,.16,.22), C(.98,.80,.30), C(1,.9,.5)], (56,90), 1700, 24, 46,
    [M("ERUPT", (0,520), .9, .1, .8, 4.0, reach=(26,110), count=3, sound="mon_burst"),
     M("PULL", (0,420), .8, 2.2, 1.0, 7.0, speed=80, reach=(420,0), sound="mon_wave"),
     M("THRUST", (0,220), .6, .25, .9, 2.6, speed=300, reach=(110,60), sound="mon_spit"),
     M("BEAM", (60,600), .85, .7, .9, 5.0, reach=(560,22), sound="mon_spit")],
    [M("ERUPT", (0,540), .8, .1, .8, 3.6, reach=(26,120), count=5, sound="mon_burst"),
     M("PULL", (0,460), .7, 2.6, 1.0, 6.0, speed=100, reach=(460,0), sound="mon_wave"),
     M("THRUST", (0,240), .5, .25, .8, 2.2, speed=320, reach=(110,60), sound="mon_spit"),
     M("BEAM", (60,600), .75, .8, .8, 4.4, reach=(560,24), sound="mon_spit"),
     M("RAIN", (0,520), .9, .1, .8, 5.5, count=8, reach=(360,0), speed=300, sound="mon_spit")],
    art_scale=2.6, keep_distance=80, mechanic="whirlpool")

# 4구역 염무(적월성의 장군): 병사 영혼의 물결과 대검. 몸은 칼을 튕겨 내고 군기를 쓰러뜨려야 이긴다.
boss("yeommu", "염무", "적월성의 장군", 4, "HUMANOID", "glaive",
    [C(.30,.10,.10), C(.50,.18,.16), C(.14,.05,.06), C(.95,.25,.18), C(1,.6,.3)], (40,80), 2100, 30, 80,
    [M("SUMMON", (0,700), .8, .1, .6, 10.0, count=3, summon="soldier_spirit", sound="mon_roar"),
     M("SLAM", (0,120), .85, .2, 1.0, 3.0, reach=(110,76), damage=2, count=1, speed=190, sound="mon_wave"),
     M("SLASH", (0,110), .6, .15, .8, 2.2, reach=(104,70)),
     M("CHARGE", (90,420), .75, 1.2, 1.0, 4.2, speed=300, sound="mon_charge")],
    [M("SUMMON", (0,700), .7, .1, .6, 9.0, count=4, summon="soldier_spirit", sound="mon_roar"),
     M("SLAM", (0,120), .75, .2, .9, 2.6, reach=(110,76), damage=2, count=2, speed=200, sound="mon_wave"),
     M("SLASH", (0,110), .5, .15, .8, 2.0, reach=(104,70)),
     M("CHARGE", (90,420), .65, 1.2, 1.0, 3.8, speed=320, sound="mon_charge"),
     M("COLLAPSE", (0,900), 1.6, .1, 1.2, 22.0, damage=1, sound="boss_roar")],
    art_scale=2.0, keep_distance=60, mechanic="flag")

# 5구역 묵설(갈라진 사형): 혈월 자세(moves, 2단계 phase2)와 청룡 자세(alt)가 번갈아 나온다.
boss("mukseol", "묵설", "갈라진 사형", 5, "HUMANOID", "twin",
    [C(.18,.06,.08), C(.12,.36,.40), C(.06,.04,.06), C(.85,.30,.40), C(.7,1,.9)], (32,64), 2600, 50, 120,
    [M("BLINK", (100,420), .45, .05, .1, 3.0, follow=1),
     M("THRUST", (0,260), .4, .3, .8, 2.2, speed=420, reach=(50,44)),
     M("SHOOT", (60,420), .55, .1, .7, 2.4, count=3, spread=24, speed=250, sound="mon_magic")],
    [M("BLINK", (100,420), .4, .05, .1, 2.6, follow=1),
     M("THRUST", (0,260), .35, .3, .7, 2.0, speed=450, reach=(50,44)),
     M("SHOOT", (60,420), .5, .1, .7, 2.2, count=5, spread=40, speed=260, sound="mon_magic"),
     M("ERUPT", (0,460), .75, .1, .8, 4.0, reach=(24,90), count=3, sound="mon_burst")],
    art_scale=1.6, keep_distance=40, mechanic="stance", alt_period=5.0,
    alt=[M("SLASH", (0,80), .5, .12, .2, 1.8, reach=(74,54), follow=1),
         M("SLASH", (0,84), .25, .12, .2, 0, reach=(74,54), follow=2, weight=0),
         M("SLASH", (0,90), .3, .15, .9, 0, reach=(80,56), weight=0),
         M("SWEEP", (0,480), .7, .1, .9, 3.6, reach=(0,26), speed=170, sound="mon_wave"),
         M("BEAM", (60,560), .75, .6, .9, 4.0, reach=(520,20), sound="mon_spit")])

# 6구역 천관(문지기의 갑주): 거대한 갑주와 금빛 사슬, 낙뢰. 사슬 세 줄을 끊거나 이어 갑주를 드러낸다.
boss("cheongwan", "천관", "천문을 지키는 갑주", 6, "HUMANOID", "mace",
    [C(.34,.32,.30), C(.56,.52,.46), C(.16,.15,.14), C(.98,.80,.32), C(1,.9,.5)], (48,104), 3000, 26, 60,
    [M("SLAM", (0,140), .9, .2, 1.0, 3.0, reach=(130,90), damage=2, count=2, speed=190, sound="mon_wave"),
     M("RAIN", (0,560), 1.0, .1, .9, 5.5, count=6, reach=(320,0), speed=330, sound="mon_burst"),
     M("SWEEP", (0,560), .85, .1, .9, 4.6, reach=(0,34), speed=170, sound="mon_wave"),
     M("SLASH", (0,130), .65, .15, .8, 2.4, reach=(120,84))],
    [M("SLAM", (0,140), .8, .2, .9, 2.6, reach=(130,90), damage=2, count=3, speed=200, sound="mon_wave"),
     M("RAIN", (0,560), .9, .1, .8, 5.0, count=8, reach=(380,0), speed=340, sound="mon_burst"),
     M("SWEEP", (0,560), .75, .1, .9, 4.2, reach=(0,34), speed=180, count=2, sound="mon_wave"),
     M("BEAM", (60,600), .8, .6, .9, 5.0, reach=(560,24), sound="mon_magic"),
     M("SLASH", (0,130), .55, .15, .8, 2.2, reach=(120,84))],
    art_scale=2.6, keep_distance=70, mechanic="chains")

# 최종 천공(낡은 하늘의 의지): 하늘 높이 열린 금빛 눈동자와 구름 손. 3페이즈.
boss("cheongong", "천공", "낡은 하늘의 의지", 7, "WISP", "eye",
    [C(.80,.66,.30), C(.98,.88,.52), C(.42,.32,.12), C(1.0,.86,.36), C(1,1,.9)], (70,70), 3600, 40, 90,
    [M("RAIN", (0,700), .9, .1, .8, 4.0, count=7, reach=(360,0), speed=360, sound="mon_burst"),
     M("BEAM", (0,700), .85, .7, .9, 5.0, reach=(600,22), sound="mon_magic"),
     M("SUMMON", (0,800), .8, .1, .6, 8.0, count=2, summon="cloud_hand", sound="mon_magic"),
     M("RING", (0,600), .9, .1, .9, 4.6, count=12, speed=120, sound="mon_magic")],
    [M("SWEEP", (0,700), .8, .1, .9, 4.4, reach=(0,30), speed=160, count=2, sound="mon_wave"),
     M("SUMMON", (0,800), .7, .1, .6, 9.0, count=1, summon="sorang_echo", sound="mon_blink"),
     M("BEAM", (0,700), .75, .7, .9, 4.4, reach=(600,24), sound="mon_spit"),
     M("SUMMON", (0,800), .7, .1, .6, 11.0, count=3, summon="soldier_spirit", sound="mon_roar"),
     M("SUMMON", (0,800), .7, .1, .6, 12.0, count=1, summon="shadow_blade", sound="mon_magic"),
     M("RAIN", (0,700), .85, .1, .8, 5.0, count=7, reach=(380,0), speed=360, sound="mon_burst")],
    art_scale=4.0, flying=True, keep_distance=60, detect_range=900, mechanic="sky",
    phase2_ratio=0.66, phase3_ratio=0.33, hover=[150, 40, 80], summon_link=0.06,
    phase3=[M("PULL", (0,900), .9, 3.0, 1.2, 7.0, speed=70, reach=(700,0), sound="mon_wave"),
            M("RAIN", (0,700), .8, .1, .8, 4.0, count=9, reach=(420,0), speed=380, sound="mon_burst"),
            M("RING", (0,600), .8, .1, .8, 3.8, count=16, speed=130, sound="mon_magic"),
            M("COLLAPSE", (0,900), 1.8, .1, 1.2, 24.0, damage=1, sound="boss_roar")])

# GDD 3.4 [확정-사용자]: 2구역부터의 보스(최종 보스 포함)는 예고가 30% 길고, 몸으로 치는 공격은 1칸,
# 날아오거나 넓게 퍼지는 공격(탄, 고리, 던지기, 빛기둥, 물보라, 낙하물, 붕괴, 빛줄기, 휩쓸기)은 반 칸이다.
SOFT_FROM_ZONE = 2
SOFT_TELEGRAPH = 1.3
LIGHT_KINDS = {"SHOOT", "RING", "LOB", "ERUPT", "SPLASH", "RAIN", "COLLAPSE", "BEAM", "SWEEP"}

def soften(move, zone):
    if zone < SOFT_FROM_ZONE:
        return move
    soft = dict(move)
    soft["telegraph"] = round(move["telegraph"] * SOFT_TELEGRAPH, 3)
    soft["damage"] = 0.5 if move["kind"] in LIGHT_KINDS else min(move["damage"], 1)
    return soft

def write_boss(bp):
    lines = ['[gd_resource type="Resource" script_class="BossData" format=3]', '',
             '[ext_resource type="Script" path="res://enemies/boss_data.gd" id="1_data"]',
             '[ext_resource type="Script" path="res://enemies/monster_move.gd" id="2_move"]']
    every = bp["moves"] + bp["phase2"] + bp.get("alt", []) + bp.get("phase3", [])
    summons = sorted({m["summon"] for m in every if "summon" in m})
    for s in summons:
        lines.append('[ext_resource type="Resource" path="res://data/monsters/%s.tres" id="s_%s"]' % (s, s))
    lines.append('')
    def subs(moves, prefix):
        ids = []
        for i, m in enumerate(moves):
            rid = "Resource_%s%d" % (prefix, i); ids.append(rid)
            full = dict(DEFAULTS); full.update(m)
            full = soften(full, bp["zone"])
            lines.extend(['[sub_resource type="Resource" id="%s"]' % rid, 'script = ExtResource("2_move")', "kind = %d" % KIND[full["kind"]]])
            for key in ["range_min", "range_max", "telegraph", "active", "recover", "cooldown", "speed", "spread", "weight", "damage"]:
                lines.append("%s = %s" % (key, num(float(full[key]))))
            for key in ["count", "follow"]:
                lines.append("%s = %d" % (key, int(full[key])))
            lines.append("reach = %s" % vec(full["reach"]))
            lines.append('sound = &"%s"' % full["sound"])
            if "summon" in full:
                lines.append('summon = ExtResource("s_%s")' % full["summon"])
            lines.append("")
        return ids
    first = subs(bp["moves"], "a"); second = subs(bp["phase2"], "b")
    alt = subs(bp.get("alt", []), "c"); third = subs(bp.get("phase3", []), "d")
    lines += ['[resource]', 'script = ExtResource("1_data")', 'id = &"%s"' % bp["id"], 'display_name = "%s"' % bp["display_name"],
              'title = "%s"' % bp["title"], "zone = %d" % bp["zone"], "body = %d" % BODY[bp["body"]], 'art = &"%s"' % bp["art"]]
    lines.append("palette = PackedColorArray(%s)" % ", ".join("%s, %s, %s, 1" % tuple(num(float(c)) for c in col) for col in bp["palette"]))
    lines.append("art_scale = %s" % num(float(bp.get("art_scale", 1.0))))
    lines.append("body_size = %s" % vec(bp["body_size"]))
    for key, default in [("max_hp", None), ("walk_speed", None), ("chase_speed", None), ("detect_range", 600.0), ("keep_distance", 30.0), ("knock_scale", 0.0)]:
        lines.append("%s = %s" % (key, num(float(bp.get(key, default)))))
    lines.append("flying = %s" % num(bool(bp.get("flying", False))))
    lines.append('moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("%s")' % r for r in first))
    lines.append('phase2_moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("%s")' % r for r in second))
    lines.append("phase2_ratio = %s" % num(float(bp.get("phase2_ratio", 0.5))))
    lines.append("phase3_ratio = %s" % num(float(bp.get("phase3_ratio", 0.0))))
    lines.append('phase3_moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("%s")' % r for r in third))
    lines.append('mechanic = &"%s"' % bp.get("mechanic", ""))
    lines.append('alt_moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("%s")' % r for r in alt))
    lines.append("alt_period = %s" % num(float(bp.get("alt_period", 5.0))))
    lines.append("hover_heights = PackedFloat32Array(%s)" % ", ".join(num(float(h)) for h in bp.get("hover", [])))
    lines.append("summon_link = %s" % num(float(bp.get("summon_link", 0.0))))
    lines.append("")
    with open("data/bosses/%s.tres" % bp["id"], "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

for bp in B.values(): write_boss(bp)
print(len(B), "bosses")
