extends RefCounted

const JOBS := {
	"beginner": {"name": "初心者", "tier": 0, "parent": ""},
	"warrior": {"name": "劍士", "tier": 1, "parent": "beginner", "lv": 10, "req": {"str": 35}},
	"archer": {"name": "弓箭手", "tier": 1, "parent": "beginner", "lv": 10, "req": {"dex": 15}},
	"mage": {"name": "法師", "tier": 1, "parent": "beginner", "lv": 10, "req": {}},
	"fighter": {"name": "狂戰士", "tier": 2, "parent": "warrior", "lv": 30, "req": {}},
	"page": {"name": "騎士", "tier": 2, "parent": "warrior", "lv": 30, "req": {}},
}

# Values scale linearly with the skill level: [at level 0, per level]. Attack skills replace the basic swing when
# MP allows; buffs recast themselves when they run out; passives always apply.
const SKILLS := {
	"cleave": {"name": "劍氣縱橫", "job": "warrior", "kind": "attack", "max": 10, "targets": 3,
		"mult": [0.95, 0.055], "mp": [5, 0.2], "text": "橫掃最多三隻怪物，每隻 %d%% 傷害"},
	"twin_slash": {"name": "雙連斬", "job": "fighter", "kind": "attack", "max": 20, "hits": 2,
		"mult": [1.1, 0.04], "mp": [6, 0.1], "text": "連續兩擊，每擊 %d%% 傷害"},
	"holy_smite": {"name": "聖光重擊", "job": "page", "kind": "attack", "max": 20,
		"mult": [2.5, 0.09], "mp": [7, 0.15], "text": "凝聚聖光重擊，傷害 %d%%"},
	"piercing_arrow": {"name": "穿林箭", "job": "archer", "kind": "attack", "targets": 2, "max": 20,
		"mult": [1.25, 0.06], "mp": [4, 0.12], "text": "穿透最多兩隻怪物，每隻 %d%% 傷害"},
	"arc_bolt": {"name": "星火術", "job": "mage", "kind": "attack", "max": 20,
		"mult": [2.35, 0.10], "mp": [12, 0.28], "text": "遠距離施放星火，傷害 %d%%"},
	"power_strike": {"name": "強力攻擊", "job": "warrior", "kind": "attack", "max": 20, "mult": [1.6, 0.05], "mp": [3, 0.1],
		"text": "單體攻擊，傷害 %d%%"},
	"iron_body": {"name": "鐵壁", "job": "warrior", "kind": "buff", "max": 10, "guard": [0.0, 0.02], "mp": [10, 0], "time": 120,
		"text": "受到傷害 -%d%%，%d 秒"},
	"hp_boost": {"name": "生命強化", "job": "warrior", "kind": "passive", "max": 10, "hp_pct": [0.0, 0.03],
		"text": "最大 HP +%d%%"},
	"hp_recovery": {"name": "恢復強化", "job": "warrior", "kind": "passive", "max": 10, "regen": [0.0, 0.3],
		"text": "每秒回復 HP +%.1f"},
	"rage": {"name": "憤怒之火", "job": "fighter", "kind": "buff", "max": 20, "watk": [0.0, 1.0], "mp": [20, 0], "time": 160,
		"text": "攻擊力 +%d，%d 秒"},
	"blade_mastery": {"name": "劍術精通", "job": "fighter", "kind": "passive", "max": 20, "mastery": [0.0, 0.025],
		"text": "熟練度 +%d%%（提高最低傷害）"},
	"final_attack": {"name": "終極攻擊", "job": "fighter", "kind": "passive", "max": 20, "extra": [0.0, 0.02],
		"text": "%d%% 機率追加一擊"},
	"power_guard": {"name": "神聖守護", "job": "page", "kind": "buff", "max": 20, "guard": [0.0, 0.015], "mp": [18, 0], "time": 120,
		"text": "受到傷害 -%d%%，%d 秒"},
	"guard_mastery": {"name": "劍盾精通", "job": "page", "kind": "passive", "max": 20, "mastery": [0.0, 0.025],
		"text": "熟練度 +%d%%（提高最低傷害）"},
	"spirit_regen": {"name": "鬥志回復", "job": "page", "kind": "passive", "max": 20, "regen": [0.0, 0.5],
		"text": "每秒回復 HP +%.1f"},
}
## Auto-learn order: each skill to its max before the next (skills not in the job line are skipped).
const SKILL_ORDER := ["twin_slash", "holy_smite", "piercing_arrow", "arc_bolt", "power_strike", "cleave", "hp_boost", "iron_body", "hp_recovery", "rage", "blade_mastery", "final_attack",
	"power_guard", "guard_mastery", "spirit_regen"]

