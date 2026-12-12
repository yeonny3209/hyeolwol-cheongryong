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
species("bamboo_ghost", "대숲 검귀", "HUMANOID", "sword", [C(.22,.30,.26), C(.36,.48,.40), C(.11,.16,.14), C(.75,.18,.18), C(1,.5,.4)], (30,54), 260, 40, 85,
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
species("temple_guardian", "사천왕 석상", "STATUE", "", [C(.46,.36,.32), C(.64,.52,.44), C(.26,.18,.17), C(.85,.62,.25), C(1,.4,.2)], (40,64), 380, 20, 34,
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
species("mace_captain", "철퇴 부장", "HUMANOID", "mace", [C(.36,.16,.14), C(.54,.26,.20), C(.18,.08,.08), C(.92,.74,.30), C(1,.6,.3)], (32,56), 480, 36, 80,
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
species("wind_lord", "풍백", "HUMANOID", "fan", [C(.28,.40,.46), C(.44,.60,.66), C(.14,.22,.26), C(.70,.95,1.0), C(.8,1,1)], (30,54), 560, 36, 70,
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
species("river_turtle", "수맥 거북", "QUADRUPED", "turtle", [C(.24,.36,.34), C(.40,.56,.50), C(.12,.20,.19), C(.60,.85,.75), C(1,.85,.4)], (52,36), 650, 20, 36,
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

# --- 보스 (GDD 3.1, 3.5): 구역당 1명, 체력 절반에서 2단계, 피할 수 없는 붉은 경고 공격은 4구역과 6구역에 하나씩 ---
KIND.update(dict(RAIN=12, SUMMON=13, COLLAPSE=14, BEAM=15, SWEEP=16))
B = {}
def boss(id, name, title, zone, body, art, pal, size, hp, walk, chase, stage1, stage2, **kw):
    B[id] = dict(id=id, display_name=name, title=title, zone=zone, body=body, art=art, palette=pal, body_size=size, max_hp=hp,
                 walk_speed=walk, chase_speed=chase, moves=stage1, phase2=stage2, **kw)

claw = [M("SLASH", (0,100), .6, .15, .25, 2.2, reach=(96,60), follow=2), M("SLASH", (0,110), .3, .15, .9, 0, reach=(96,60), weight=0)]
boss("tiger", "대숲 산군", "대나무 숲의 주인", 1, "QUADRUPED", "tiger",
    [C(.80,.50,.20), C(.95,.70,.36), C(.45,.24,.10), C(.55,.85,.35), C(1,.85,.2)], (70,48), 900, 40, 110,
    [M("POUNCE", (70,360), .8, .7, .9, 3.2, speed=280, count=1, sound="mon_roar")] + claw +
    [M("ERUPT", (0,420), .9, .1, .8, 5.0, reach=(22,70), count=3, sound="mon_burst")],
    [M("POUNCE", (70,380), .65, .7, .8, 2.6, speed=300, count=2, sound="mon_roar")] + claw +
    [M("ERUPT", (0,440), .85, .1, .8, 4.4, reach=(22,70), count=5, sound="mon_burst"),
     M("CHARGE", (90,420), .7, 1.3, 1.0, 3.6, speed=320, sound="mon_charge"),
     M("RAIN", (0,500), 1.0, .1, .8, 6.0, count=6, reach=(260,0), speed=300, sound="mon_roar")],
    art_scale=2.0, keep_distance=70)

boss("buddha", "석불 수호신", "폐허 사원의 수호자", 2, "STATUE", "buddha",
    [C(.52,.48,.42), C(.70,.66,.58), C(.30,.27,.24), C(.95,.75,.30), C(1,.7,.3)], (44,110), 1300, 18, 30,
    [M("SLAM", (0,110), .9, .2, 1.0, 2.8, reach=(110,100), damage=2, count=2, speed=180, sound="mon_wave"),
     M("SHOOT", (90,520), .8, .1, .8, 3.2, count=7, spread=90, speed=140, sound="mon_magic"),
     M("BLINK", (150,600), .5, .05, .1, 5.0, follow=0)],
    [M("SLAM", (0,110), .8, .2, .9, 2.6, reach=(110,100), damage=2, count=3, speed=190, sound="mon_wave"),
     M("SHOOT", (90,520), .7, .1, .7, 3.0, count=9, spread=110, speed=150, sound="mon_magic"),
     M("BLINK", (150,600), .45, .05, .1, 4.5, follow=0),
     M("RING", (0,400), .9, .1, .8, 4.0, count=14, speed=120, sound="mon_magic"),
     M("RAIN", (0,500), 1.0, .1, .8, 6.0, count=7, reach=(300,0), speed=280, sound="mon_burst"),
     M("SUMMON", (0,600), .8, .1, .6, 14.0, count=2, summon="ghost_fire", sound="mon_magic")],
    art_scale=2.2, keep_distance=70)

general_combo = [M("SLASH", (0,110), .55, .15, .25, 2.0, reach=(110,76), follow=2),
                 M("SLAM", (0,120), .35, .2, .9, 0, reach=(110,76), damage=2, count=1, speed=200, weight=0, sound="mon_wave")]
boss("general", "철갑 장군", "산중 요새의 장수", 3, "HUMANOID", "glaive",
    [C(.30,.30,.36), C(.50,.50,.58), C(.16,.16,.20), C(.85,.15,.15), C(1,.5,.3)], (40,78), 1700, 40, 95,
    [M("THRUST", (0,280), .6, .35, .8, 2.8, speed=400, reach=(90,64))] + general_combo +
    [M("POUNCE", (100,380), .75, .7, .9, 4.2, speed=280, count=2, sound="mon_roar"),
     M("RAIN", (0,520), 1.0, .1, .8, 6.5, count=7, reach=(320,0), speed=330, sound="enemy_shoot")],
    [M("THRUST", (0,300), .5, .35, .7, 2.4, speed=420, reach=(90,64))] + general_combo +
    [M("POUNCE", (100,400), .65, .7, .8, 3.6, speed=300, count=3, sound="mon_roar"),
     M("RAIN", (0,540), .9, .1, .8, 5.5, count=9, reach=(360,0), speed=340, sound="enemy_shoot"),
     M("CHARGE", (80,400), .65, 1.1, .9, 4.0, speed=320, sound="mon_charge"),
     M("SUMMON", (0,600), .7, .1, .6, 16.0, count=1, summon="crossbowman", sound="mon_roar")],
    art_scale=1.9, keep_distance=60)

boss("cheongu", "천구", "안개 협곡의 하늘 개", 4, "BIRD", "cheongu",
    [C(.18,.16,.22), C(.40,.36,.46), C(.08,.07,.10), C(.92,.22,.18), C(1,.9,.4)], (60,46), 2100, 60, 150,
    [M("DIVE", (60,460), .65, 1.0, .5, 2.6, speed=380, sound="mon_cry"),
     M("SHOOT", (80,460), .6, .1, .6, 2.4, count=5, spread=50, speed=230, sound="mon_magic"),
     M("SWEEP", (0,500), .9, .1, .8, 5.0, reach=(0,46), speed=150, sound="mon_wave")],
    [M("DIVE", (60,480), .55, 1.0, .45, 2.2, speed=420, sound="mon_cry"),
     M("SHOOT", (80,480), .55, .1, .6, 2.2, count=7, spread=70, speed=240, sound="mon_magic"),
     M("SWEEP", (0,500), .85, .1, .8, 4.6, reach=(0,46), speed=160, sound="mon_wave"),
     M("BEAM", (0,500), .9, .6, .8, 5.5, reach=(560,26), sound="mon_magic"),
     M("RING", (0,420), .85, .1, .8, 4.4, count=12, speed=130, sound="mon_magic"),
     M("COLLAPSE", (0,900), 1.6, .1, 1.2, 20.0, damage=1, sound="boss_roar")],
    art_scale=2.4, flying=True, keep_distance=90, detect_range=700)

boss("imugi", "이무기", "지하 수맥에서 용이 되지 못한 것", 5, "SERPENT", "imugi",
    [C(.16,.36,.40), C(.32,.60,.62), C(.06,.18,.22), C(.40,.85,.90), C(1,.9,.4)], (56,84), 2600, 26, 50,
    [M("THRUST", (0,220), .6, .25, .8, 2.6, speed=320, reach=(120,60), sound="mon_spit"),
     M("BEAM", (60,600), .85, .7, .9, 5.0, reach=(560,22), sound="mon_spit"),
     M("SLAM", (0,130), .8, .2, 1.0, 3.4, reach=(120,60), damage=2, count=2, speed=190, sound="mon_wave"),
     M("ERUPT", (0,500), .9, .1, .8, 4.6, reach=(26,120), count=4, sound="mon_burst")],
    [M("THRUST", (0,240), .5, .25, .7, 2.2, speed=340, reach=(120,60), sound="mon_spit"),
     M("BEAM", (60,600), .75, .8, .8, 4.4, reach=(560,24), sound="mon_spit"),
     M("SLAM", (0,130), .7, .2, .9, 3.0, reach=(120,60), damage=2, count=3, speed=200, sound="mon_wave"),
     M("ERUPT", (0,520), .8, .1, .8, 4.0, reach=(26,120), count=5, sound="mon_burst"),
     M("SHOOT", (80,500), .6, .1, .6, 3.0, count=7, spread=80, speed=200, sound="mon_spit"),
     M("RAIN", (0,520), .9, .1, .8, 6.0, count=8, reach=(360,0), speed=300, sound="mon_spit")],
    art_scale=2.6, keep_distance=80)

rift_combo = [M("BLINK", (120,600), .5, .05, .1, 4.2, follow=1),
              M("SLASH", (0,100), .45, .12, .15, 1.8, reach=(100,70), follow=2),
              M("SLASH", (0,110), .25, .12, .8, 0, reach=(100,70), weight=0)]
boss("rift_lord", "균열의 주인", "하늘을 가르는 자", 6, "HUMANOID", "rift_lord",
    [C(.12,.06,.12), C(.30,.12,.24), C(.04,.02,.05), C(.95,.15,.25), C(1,.3,.35)], (38,76), 3500, 45, 110,
    rift_combo + [M("SHOOT", (80,560), .6, .1, .6, 2.6, count=5, spread=60, speed=240, sound="mon_magic"),
     M("RING", (0,450), .9, .1, .8, 4.2, count=14, speed=130, sound="mon_magic"),
     M("ERUPT", (0,520), .85, .1, .8, 5.0, reach=(26,130), count=5, sound="mon_burst")],
    rift_combo + [M("SHOOT", (80,560), .55, .1, .6, 2.4, count=7, spread=70, speed=260, sound="mon_magic"),
     M("RING", (0,450), .8, .1, .8, 3.8, count=16, speed=140, sound="mon_magic"),
     M("ERUPT", (0,540), .8, .1, .8, 4.4, reach=(26,130), count=6, sound="mon_burst"),
     M("SUMMON", (0,600), .8, .1, .6, 16.0, count=2, summon="shadow_blade", sound="mon_magic"),
     M("RAIN", (0,560), .9, .1, .8, 6.0, count=10, reach=(400,0), speed=320, sound="mon_burst"),
     M("COLLAPSE", (0,900), 1.8, .1, 1.2, 22.0, damage=1, sound="boss_roar")],
    art_scale=2.1, keep_distance=70)

def write_boss(bp):
    lines = ['[gd_resource type="Resource" script_class="BossData" format=3]', '',
             '[ext_resource type="Script" path="res://enemies/boss_data.gd" id="1_data"]',
             '[ext_resource type="Script" path="res://enemies/monster_move.gd" id="2_move"]']
    summons = sorted({m["summon"] for m in bp["moves"] + bp["phase2"] if "summon" in m})
    for s in summons:
        lines.append('[ext_resource type="Resource" path="res://data/monsters/%s.tres" id="s_%s"]' % (s, s))
    lines.append('')
    def subs(moves, prefix):
        ids = []
        for i, m in enumerate(moves):
            rid = "Resource_%s%d" % (prefix, i); ids.append(rid)
            full = dict(DEFAULTS); full.update(m)
            lines.extend(['[sub_resource type="Resource" id="%s"]' % rid, 'script = ExtResource("2_move")', "kind = %d" % KIND[full["kind"]]])
            for key in ["range_min", "range_max", "telegraph", "active", "recover", "cooldown", "speed", "spread", "weight"]:
                lines.append("%s = %s" % (key, num(float(full[key]))))
            for key in ["damage", "count", "follow"]:
                lines.append("%s = %d" % (key, int(full[key])))
            lines.append("reach = %s" % vec(full["reach"]))
            lines.append('sound = &"%s"' % full["sound"])
            if "summon" in full:
                lines.append('summon = ExtResource("s_%s")' % full["summon"])
            lines.append("")
        return ids
    first = subs(bp["moves"], "a"); second = subs(bp["phase2"], "b")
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
    lines.append("")
    with open("data/bosses/%s.tres" % bp["id"], "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

for bp in B.values(): write_boss(bp)
print(len(B), "bosses")
