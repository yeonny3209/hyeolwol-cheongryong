# -*- coding: utf-8 -*-
"""새 일반 적(구역마다 2종)과 중간 보스(구역마다 1종)의 data/monsters/*.tres를 만든다. 수치는 GDD에 없는 임시값이다.

쓰는 법: python -X utf8 tools/gen_extra_monsters.py
"""
import os

KIND = dict(SLASH=0, THRUST=1, CHARGE=2, POUNCE=3, DIVE=4, SHOOT=5, RING=6, LOB=7, SLAM=8, BLINK=9, ERUPT=10, SPLASH=11, RAIN=12)
BODY = dict(HUMANOID=0, QUADRUPED=1, BIRD=2, WISP=3, SHOOT_SPROUT=4, SLIME=5, STATUE=6, SERPENT=7, CRAB=8)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "monsters")


def M(kind, rng, tele, active, rec, cd, **kw):
    d = dict(kind=KIND[kind], range_min=rng[0], range_max=rng[1], telegraph=tele, active=active, recover=rec, cooldown=cd,
             speed=0, spread=0, weight=1, damage=1, count=1, follow=-1, reach=(30, 30), sound="")
    d.update(kw)
    return d


def colors(*rows):
    return [v for row in rows for v in (*row, 1)]


def species(sid, name, body, art, pal, size, hp, walk, chase, moves, **kw):
    info = dict(art_scale=1.0, detect_range=220, keep_distance=30, knock_scale=1.0, flying=False, elite=False, reward_stones=0, reward_charm="")
    info.update(kw)
    subs = []
    for i, m in enumerate(moves):
        lines = ['[sub_resource type="Resource" id="Resource_m%d"]' % i, 'script = ExtResource("2_move")']
        for k, v in m.items():
            if k == "reach":
                lines.append("reach = Vector2(%s, %s)" % v)
            elif k == "sound":
                if v:
                    lines.append('sound = &"%s"' % v)
            else:
                lines.append("%s = %s" % (k, v))
        subs.append("\n".join(lines))
    res = ["[resource]", 'script = ExtResource("1_data")', 'id = &"%s"' % sid, 'display_name = "%s"' % name,
           "body = %d" % BODY[body], 'art = &"%s"' % art,
           "palette = PackedColorArray(%s)" % ", ".join(str(v) for v in colors(*pal)),
           "art_scale = %s" % info["art_scale"], "body_size = Vector2(%s, %s)" % size, "max_hp = %s" % float(hp),
           "walk_speed = %s" % float(walk), "chase_speed = %s" % float(chase), "detect_range = %s" % float(info["detect_range"]),
           "keep_distance = %s" % float(info["keep_distance"]), "knock_scale = %s" % info["knock_scale"],
           "flying = %s" % str(info["flying"]).lower(), "elite = %s" % str(info["elite"]).lower(),
           "reward_stones = %d" % info["reward_stones"], 'reward_charm = &"%s"' % info["reward_charm"],
           'moves = Array[ExtResource("2_move")]([%s])' % ", ".join('SubResource("Resource_m%d")' % i for i in range(len(moves)))]
    head = ('[gd_resource type="Resource" script_class="MonsterData" format=3]\n\n'
            '[ext_resource type="Script" path="res://enemies/monster_data.gd" id="1_data"]\n'
            '[ext_resource type="Script" path="res://enemies/monster_move.gd" id="2_move"]\n\n')
    with open(os.path.join(OUT, sid + ".tres"), "w", encoding="utf-8", newline="\n") as f:
        f.write(head + "\n\n".join(subs) + "\n\n" + "\n".join(res) + "\n")


# 1구역
species("toad", "독두꺼비", "SLIME", "", [(.34,.40,.20),(.56,.62,.30),(.18,.22,.10),(.80,.45,.25),(1,.8,.3)], (24,18), 35, 20, 34,
    [M("LOB", (60,220), .8, .1, .8, 2.8, reach=(26,0), sound="mon_spit"), M("SPLASH", (0,80), .6, .7, .7, 2.4, speed=130, count=3, reach=(40,40), sound="jump")], keep_distance=100)
species("fox_fire", "여우불", "WISP", "fire", [(.95,.50,.18),(1.0,.80,.45),(.55,.22,.08),(1.0,.65,.30),(1,1,1)], (18,18), 28, 26, 55,
    [M("DIVE", (30,200), .7, .8, .5, 2.6, speed=170, sound="mon_magic")], flying=True, detect_range=230, keep_distance=60)
# 2구역
species("bell_ghost", "범종 귀신", "STATUE", "", [(.34,.40,.36),(.50,.60,.52),(.18,.22,.20),(.82,.68,.30),(1,.8,.4)], (28,44), 90, 16, 28,
    [M("RING", (0,150), 1.0, .1, 1.0, 3.6, speed=100, count=8, damage=0.5, sound="mon_magic")], knock_scale=0.3, keep_distance=60)
species("paper_charm", "부적 요괴", "BIRD", "crow", [(.90,.84,.62),(1.0,.96,.80),(.58,.50,.32),(.85,.16,.14),(1,.2,.2)], (20,16), 35, 40, 70,
    [M("SHOOT", (60,240), .7, .1, .6, 2.6, speed=150, count=3, spread=34, damage=0.5, sound="mon_magic")], flying=True, detect_range=260, keep_distance=110)
# 3구역
species("shield_guard", "방패병", "HUMANOID", "mace", [(.28,.32,.42),(.44,.50,.62),(.15,.17,.24),(.78,.66,.32),(1,.8,.5)], (26,42), 110, 24, 46,
    [M("SLASH", (0,52), .7, .15, .9, 2.0, reach=(50,40)), M("CHARGE", (60,190), .8, .8, 1.0, 4.0, speed=170, sound="mon_charge")], knock_scale=0.25, keep_distance=30)
species("war_hound", "군견", "QUADRUPED", "wolf", [(.38,.22,.14),(.56,.36,.22),(.20,.11,.07),(.80,.20,.16),(1,.6,.3)], (30,26), 55, 55, 120,
    [M("CHARGE", (50,230), .55, .8, .7, 2.2, speed=250, sound="mon_roar"), M("SLASH", (0,40), .4, .12, .6, 1.2, reach=(38,24))], detect_range=280, keep_distance=50)
# 4구역
species("cliff_vulture", "벼랑 수리", "BIRD", "hawk", [(.20,.20,.24),(.38,.36,.42),(.10,.10,.13),(.86,.82,.70),(1,.3,.2)], (24,20), 65, 40, 90,
    [M("DIVE", (40,260), .75, .9, .6, 3.0, speed=260, sound="mon_cry"), M("SHOOT", (80,280), .8, .1, .7, 3.6, speed=140, count=2, spread=20, damage=0.5, sound="mon_magic")], flying=True, detect_range=290, keep_distance=80)
species("fog_mask", "안개 탈", "WISP", "wind", [(.66,.66,.74),(.92,.92,.98),(.40,.40,.50),(.80,.30,.30),(.8,.1,.1)], (20,20), 55, 30, 48,
    [M("BLINK", (80,240), .6, .05, .1, 4.2, follow=1), M("RING", (0,70), .7, .1, .9, 2.0, speed=90, count=10, damage=0.5, sound="mon_magic")], flying=True, detect_range=260, keep_distance=60)
# 5구역
species("leech", "거머리", "SERPENT", "", [(.36,.12,.18),(.58,.22,.28),(.18,.06,.09),(.90,.50,.40),(1,.7,.5)], (26,32), 75, 28, 62,
    [M("THRUST", (0,70), .45, .2, .5, 1.4, speed=200, reach=(50,28), sound="mon_spit")], detect_range=250, keep_distance=30)
species("jellyfish", "해파리 혼", "WISP", "wind", [(.45,.35,.80),(.75,.65,1.0),(.24,.18,.48),(.55,1.0,.90),(1,1,1)], (22,22), 60, 20, 34,
    [M("RING", (0,120), .9, .1, .9, 3.0, speed=70, count=10, damage=0.5, sound="mon_magic")], flying=True, detect_range=230, keep_distance=50)
# 6구역
species("rift_knight", "균열 기사", "HUMANOID", "spear", [(.16,.10,.22),(.30,.20,.42),(.08,.05,.12),(.95,.20,.30),(1,.2,.3)], (26,44), 150, 36, 75,
    [M("THRUST", (0,90), .6, .25, .7, 2.0, speed=270, reach=(60,30)), M("ERUPT", (60,260), .9, .1, .8, 4.0, reach=(22,80), count=2, damage=0.5, sound="mon_burst")], knock_scale=0.4, keep_distance=60)
species("void_slime", "먹물 덩이", "SLIME", "", [(.10,.06,.14),(.30,.16,.38),(.05,.03,.08),(.90,.25,.45),(1,.4,.5)], (26,20), 130, 24, 40,
    [M("SPLASH", (0,170), .55, .7, .6, 2.0, speed=170, count=5, reach=(40,40), sound="jump"), M("RING", (0,100), .9, .1, .9, 4.0, speed=100, count=12, damage=0.5, sound="mon_magic")], knock_scale=0.6, keep_distance=40)

# 중간 보스: 구역마다 하나, 한 번 쓰러뜨리면 다시 나오지 않는다
MID = dict(elite=True, knock_scale=0.2, detect_range=280)
species("boar_king", "멧돼지 대왕", "QUADRUPED", "boar", [(.24,.16,.14),(.42,.28,.22),(.12,.08,.07),(.90,.80,.60),(1,.25,.2)], (58,44), 450, 34, 60,
    [M("CHARGE", (50,280), .9, 1.2, 1.1, 3.0, speed=230, reach=(56,40), sound="mon_charge"), M("POUNCE", (60,220), .9, .6, 1.0, 4.5, speed=190, count=2, sound="mon_roar")],
    art_scale=2.0, reward_stones=2, reward_charm="wind", keep_distance=80, **MID)
species("lantern_monk", "등불 승정", "HUMANOID", "palm", [(.66,.40,.14),(.88,.58,.24),(.36,.20,.07),(1.0,.85,.45),(1,.9,.5)], (34,62), 1400, 28, 55,
    [M("BLINK", (110,300), .6, .05, .1, 5.0, follow=1), M("SHOOT", (0,320), .8, .1, .8, 2.8, speed=130, count=5, spread=64, damage=0.5, sound="mon_magic"),
     M("RING", (0,160), 1.0, .1, 1.0, 4.4, speed=100, count=12, damage=0.5, sound="mon_magic"), M("SLASH", (0,60), .6, .15, .7, 1.8, reach=(60,48))],
    art_scale=1.6, reward_stones=4, keep_distance=90, **MID)
species("iron_archer", "쇠활 교두", "HUMANOID", "crossbow", [(.22,.22,.28),(.40,.40,.50),(.11,.11,.15),(.95,.75,.30),(1,.5,.3)], (32,58), 950, 40, 70,
    [M("SHOOT", (60,340), .75, .1, .6, 2.2, speed=250, count=3, spread=18, damage=0.5, sound="enemy_shoot"), M("RAIN", (0,340), 1.2, .1, .9, 6.0, count=6, damage=0.5, sound="enemy_shoot"),
     M("POUNCE", (0,90), .7, .6, .8, 3.5, speed=260, count=1, sound="mon_roar")],
    art_scale=1.5, reward_stones=3, reward_charm="shield", keep_distance=170, **MID)
species("gale_beast", "돌개 범", "QUADRUPED", "wolf", [(.44,.62,.68),(.72,.90,.94),(.22,.34,.40),(.95,.95,1.0),(.3,1,1)], (56,46), 650, 55, 110,
    [M("POUNCE", (50,260), .7, .6, .8, 2.6, speed=250, count=1, sound="mon_roar"), M("SLASH", (0,70), .55, .15, .6, 1.8, reach=(66,44)),
     M("ERUPT", (50,300), 1.0, .1, .8, 4.6, reach=(24,90), count=3, damage=0.5, sound="mon_burst")],
    art_scale=1.9, reward_stones=2, reward_charm="swallow", keep_distance=50, **MID)
species("deep_crab", "천년 게", "CRAB", "", [(.20,.36,.52),(.34,.56,.74),(.10,.19,.30),(.90,.70,.40),(.4,1,1)], (66,46), 800, 30, 52,
    [M("SLASH", (0,84), .7, .15, .3, 2.0, reach=(78,44), follow=1), M("SLASH", (0,90), .3, .15, 1.0, 0, reach=(78,44), weight=0),
     M("CHARGE", (70,280), .85, 1.0, 1.0, 3.8, speed=210, sound="mon_charge"), M("LOB", (80,320), .9, .1, .9, 4.4, reach=(40,0), damage=0.5, sound="mon_spit")],
    art_scale=2.1, reward_stones=3, reward_charm="blade", keep_distance=60, **MID)
species("rift_twin", "쌍검 검마", "HUMANOID", "twin", [(.20,.05,.12),(.42,.10,.22),(.10,.02,.06),(1.0,.30,.35),(1,.3,.3)], (34,62), 1150, 45, 100,
    [M("BLINK", (100,320), .5, .05, .1, 3.6, follow=1), M("SLASH", (0,66), .5, .15, .25, 1.6, reach=(64,50), follow=2),
     M("SLASH", (0,70), .3, .15, .9, 0, reach=(64,50), weight=0), M("RING", (0,200), 1.0, .1, .9, 4.6, speed=130, count=12, damage=0.5, sound="mon_magic"),
     M("THRUST", (60,240), .65, .35, .8, 3.0, speed=330, reach=(50,44))],
    art_scale=1.6, reward_stones=4, reward_charm="tiger", keep_distance=40, **MID)
