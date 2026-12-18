#!/usr/bin/env python3
"""Writes data/world.json: the original world of 百層浮城 (a 100-floor sky citadel), all names made here.
Ten tiers ("acts") of ten floors, each with its own climate, palette, three field enemies and name pools for
floors and floor keepers. Deterministic: run it again and the file is the same.
    python3 tools/make_world.py
"""
import json, random, os

ACTS = [  # name, colours (ground, pillar, accent), field enemies, place words, keeper titles, keeper creatures
    ("晨霧平原", ["3a4a3a", "56664e", "6a7a5e"], ["草原野犬", "投石哥布林", "石甲哥布林"],
     ["晨霧", "翠野", "風車", "牧笛", "溪畔", "白樺", "麥浪", "初陽", "露珠", "野花"], ["牧野", "霧原"], ["巨狼", "哥布林王", "樹精"]),
    ("鏽蝕礦坑", ["3e3630", "5a4c40", "8a6a40"], ["礦坑蝙蝠", "鏽刃矮人", "熔鐵傀儡"],
     ["鏽鐵", "黑煤", "斷軌", "燈籠", "深井", "銅脈", "坑道", "炸藥", "礦車", "回音"], ["坑底", "鏽蝕"], ["傀儡", "礦魔", "地蠕"]),
    ("沉鐘水城", ["2c3a48", "466070", "6a90a0"], ["水路鱷", "持叉魚人", "貝殼騎士"],
     ["沉鐘", "水門", "石橋", "運河", "漁火", "霧港", "潮汐", "鐘樓", "藍瓦", "濕巷"], ["深潮", "沉鐘"], ["海蛇", "魚人王", "巨蟹"]),
    ("灰燼森林", ["3a302c", "5a4438", "a05a30"], ["灰燼狐", "焦木射手", "燃角鹿"],
     ["灰燼", "焦木", "紅葉", "餘火", "煙谷", "炭林", "火蕨", "灰鴉", "暮光", "殘枝"], ["焚林", "灰燼"], ["火狐", "燃鹿", "炭巨人"]),
    ("冰晶峽谷", ["2e3a46", "5a6e80", "a0c0d8"], ["雪原狼", "冰錐投手", "霜甲巨熊"],
     ["冰晶", "霜橋", "雪崩", "寒泉", "白峰", "冰瀑", "凍原", "極光", "銀杉", "風穴"], ["永凍", "冰晶"], ["霜龍", "冰熊", "雪巨人"]),
    ("沙海遺都", ["4a3e2c", "6e5a3c", "c09a50"], ["沙蠍", "遺都弓兵", "石像守衛"],
     ["沙海", "遺都", "日晷", "沙塔", "枯井", "黃銅", "駱鈴", "古碑", "熱風", "金頂"], ["沙暴", "遺都"], ["沙蟲", "石像王", "蠍后"]),
    ("雷鳴高塔", ["2e2c40", "4a4662", "8a80d0"], ["雷鳥", "電弧術偶", "鳴雷重騎"],
     ["雷鳴", "避雷", "高塔", "銅線", "雲階", "閃光", "共振", "天線", "風暴", "螺旋"], ["驚雷", "風暴"], ["雷鷹", "雷騎士", "電龍"]),
    ("虛影迷宮", ["2a2630", "463e50", "9a70b0"], ["幻影貓", "鏡面射手", "虛像甲士"],
     ["虛影", "迴廊", "鏡室", "迷途", "倒影", "幻燈", "暗門", "無盡", "低語", "碎鏡"], ["幻夢", "虛影"], ["鏡魔", "影武者", "迷宮主"]),
    ("血月要塞", ["3a2628", "5a383a", "b04848"], ["血蝙蝠", "要塞弩手", "斷頭騎士"],
     ["血月", "城垛", "鐵閘", "刑場", "烽火", "箭塔", "斷牆", "黑旗", "鐵鏈", "壕溝"], ["血月", "鐵壁"], ["吸血公", "斷頭騎士", "戰象"]),
    ("天頂王庭", ["2e2e34", "50505c", "e0c070"], ["天使斥候", "聖弓衛士", "王庭近衛"],
     ["天頂", "王庭", "金階", "聖堂", "雲海", "星門", "白塔", "冠冕", "神諭", "終焉"], ["天頂", "王座"], ["守門天使", "審判者", "浮城之主"]),
]
TREASURES = {  # last-hit reward nouns by slot
    "weapon": ["之劍", "之刃", "大劍", "雙刃"], "armor": ["之鎧", "斗篷", "戰袍"], "charm": ["之戒", "徽章", "護符"],
}


def main() -> None:
    rnd = random.Random(100)
    acts, floors = [], []
    for a, (name, colors, enemies, places, titles, creatures) in enumerate(ACTS):
        first, last = a * 10 + 1, a * 10 + 10
        level = lambda n: round(1 + 1.34 * (n - 1))
        price = lambda n: round(40 * 500 ** ((n - 1) / 99))
        acts.append({"name": name, "floors": [first, last], "levels": [level(first), level(last)],
                     "price": [price(first), price(last)], "colors": colors, "enemies": enemies})
        order = places[:]
        rnd.shuffle(order)
        for i, n in enumerate(range(first, last + 1)):
            keeper = f"{rnd.choice(titles)}{rnd.choice(creatures)}"
            reward, reward_slot = "", ""
            if n % 5 == 0 or n == 1:
                slot = rnd.choice(list(TREASURES))
                reward, reward_slot = order[i] + rnd.choice(TREASURES[slot]), slot
            floors.append({"floor": n, "act": a, "name": f"{order[i]}{rnd.choice(['之野', '之城', '迴廊', '之境', '高地', '深處'])}",
                           "boss": keeper, "bars": 3 + a // 2 + (2 if n % 10 == 0 else 0), "la": reward, "la_slot": reward_slot})
    out = {"source": "original world for 百層浮城 (tools/make_world.py)", "acts": acts, "floors": floors}
    path = os.path.join(os.path.dirname(__file__), "..", "data", "world.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    assert len(floors) == 100
    print("floors", len(floors), "rewards", sum(1 for f in floors if f["la"]), floors[0], floors[99]["boss"])


if __name__ == "__main__":
    main()
