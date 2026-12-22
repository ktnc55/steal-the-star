"""Aufruf: python tools/simulate_balance.py [Läufe]

Spielt Awakened Hunters im Schnelldurchlauf durch und misst, wie viele Stunden (AUTO an,
Upgrades werden laufend gekauft) es bis zum Sieg über den Endboss (Stage 10-10) dauert.
Die Zahlen hier müssen zu src/shared/Config.luau passen!
"""
import random
import statistics
import sys

FINAL_STAGE = 100
BOSS_HP, BOSS_TIME = 15, 30
GOLD_GROWTH, EXP_GROWTH = 1.15, 1.13
UP_POWER = 1.06  # ATK/HP-Faktor je Upgrade-Stufe
# Wachstum je Stage, ein Wert pro Welt (10 Stages)
HP_GROWTH = [1.645, 1.578, 1.513, 1.451, 1.391, 1.334, 1.279, 1.227, 1.176, 1.128]
ATK_GROWTH = [1.306, 1.288, 1.269, 1.251, 1.233, 1.216, 1.199, 1.181, 1.165, 1.148]
CLASSES = [  # Level, Kosten, ATK, HP, Skill (Faktor, Abklingzeit)
    (1, 0, 1, 1, 3, 4), (12, 1e3, 2.5, 2.5, 6, 7), (27, 2e4, 6, 6, 15, 10), (44, 2e5, 15, 15, 40, 14),
    (60, 2e6, 40, 40, 100, 18), (76, 2e7, 100, 100, 300, 22), (92, 2e8, 250, 250, 1000, 30),
]
WEIGHTS = [50, 28, 14, 6, 1.8, 0.2]
BUFFS = [  # Krit %, Krit-Schaden %, Skill %, Boss %, HP %, Passiv-Schaden (Chance x Faktor)
    [(0, 0, 0, 0, 0, 0), (2, 0, 0, 0, 0, 0), (0, 0, 0, 0, 5, 0)],
    [(0, 0, 0, 0, 10, 0), (0, 15, 0, 0, 0, 0), (0, 0, 0, 8, 0, 0)],
    [(0, 0, 12, 0, 10, 0), (3, 25, 0, 0, 0, 0), (0, 0, 15, 8, 0, 0)],
    [(0, 25, 0, 0, 20, 0), (6, 0, 18, 0, 0, 0.4), (0, 35, 0, 12, 0, 0)],
    [(0, 0, 30, 15, 25, 0.75), (0, 40, 0, 35, 20, 0.75), (10, 60, 20, 0, 0, 0.9)],
    [(0, 50, 50, 35, 0, 1.4), (15, 80, 0, 40, 40, 1.6)],
]
MISSION_GEMS = 50  # Edelsteine je Stunde aus täglichen Missionen (150 am Tag, ca. 3 Stunden Spielzeit)
WEAPONS = [  # Equip %, Own %
    [(10, 1), (15, 1.5), (20, 2)], [(35, 3), (45, 4), (55, 5)], [(80, 7), (95, 8), (110, 9)],
    [(160, 14), (190, 16), (220, 18)], [(350, 30), (400, 34), (450, 38)], [(700, 60), (850, 75)],
]
UP = {"Atk": (10, 1.11, 10**6), "Hp": (10, 1.11, 10**6), "CC": (60, 1.3, 140), "CD": (60, 1.18, 10**6), "AS": (120, 1.35, 100)}

FREE = dict(gold=1, exp=1, gems=1, dmg=1, hp=1, cd=1, extra=0)
# Zahlender Spieler: alle Gamepässe + Edelsteinpakete (siehe Config.Shop)
PAID = dict(gold=2, exp=2, gems=2, dmg=1, hp=1, cd=1, extra=3000)

# dazu ein mythischer Held (Config.Heroes.Fire)
HERO = {**PAID, "dmg": 3, "hp": 2}


def curve(base, growth):
    out = [base]
    for s in range(1, 400):
        out.append(out[-1] * growth[min((s - 1) // 10, len(growth) - 1)])
    return out


def boss_gems(stage):
    return 10 + stage // 5 * 2


def play(boost, seed, limit=60, plan=None):
    """plan = gewünschte Minuten je Stage: dann werden passende Gegnerwerte ermittelt statt benutzt."""
    rng = random.Random(seed)
    up = dict.fromkeys(UP, 0)
    weapons = {(0, 0): 1}
    gold, gems, exp, level, stage, cls, t = 0.0, 300 + boost["extra"], 0.0, 1, 1, 0, 0.0
    marks, fit, stage_start = {}, [], 0.0
    HP, ATK = curve(25, HP_GROWTH), curve(4, ATK_GROWTH)
    skill_rate = eq = own = 0
    buff = BUFFS[0][0]
    mission_t = 0.0

    def refresh():
        nonlocal skill_rate, eq, own, buff
        own = sum(WEAPONS[r][i][1] * (1 + 0.5 * (c - 1)) for (r, i), c in weapons.items())
        eq, best = max((WEAPONS[r][i][0] * (1 + 0.5 * (c - 1)), (r, i)) for (r, i), c in weapons.items())
        buff = BUFFS[best[0]][best[1]]
        skill_rate = sum(c[4] / c[5] for c in CLASSES[: cls + 1]) / boost["cd"]

    def power(k=None):
        a, cc, cd, sp = (up[x] + (x == k) for x in ("Atk", "CC", "CD", "AS"))
        atk = (10 + 4 * a) * UP_POWER**a * (1 + 0.1 * (level - 1)) * CLASSES[cls][2] * (1 + eq / 100) * (1 + own / 100)
        crit = 1 + (min(0.05 + 0.005 * cc, 0.75) + buff[0] / 100) * (0.5 + 0.1 * cd + buff[1] / 100)
        return atk * crit * ((1 + buff[5]) / max(0.8 / (1 + 0.03 * sp), 0.2) + skill_rate * (1 + buff[2] / 100)) * boost["dmg"]

    def health():
        return (120 + 25 * up["Hp"]) * UP_POWER ** up["Hp"] * (1 + 0.08 * (level - 1)) * CLASSES[cls][3] * boost["hp"] * (1 + buff[4] / 100)

    refresh()
    while stage <= FINAL_STAGE and t < limit * 3600:
        gems += (t - mission_t) / 3600 * MISSION_GEMS
        mission_t = t
        while gems >= 450:
            gems -= 450
            for _ in range(10):
                r = rng.choices(range(6), WEIGHTS)[0]
                k = (r, rng.randrange(len(WEAPONS[r])))
                weapons[k] = weapons.get(k, 0) + 1
            refresh()
        while cls < 6 and level >= CLASSES[cls + 1][0] and gold >= CLASSES[cls + 1][1]:
            gold -= CLASSES[cls + 1][1]
            cls += 1
            marks[f"Klasse {cls + 1}"] = (t / 3600, stage)
            refresh()
        saving = cls < 6 and level >= CLASSES[cls + 1][0]  # spart Gold für die nächste Klasse
        while not saving:  # Upgrades: bestes Verhältnis aus Nutzen und Preis
            dps = power()
            if plan:
                need_hp = up["Hp"] < up["Atk"] - 8
            else:
                need_hp = ATK[stage - 1] * 5 * min(HP[stage - 1] * BOSS_HP / dps, BOSS_TIME) * 1.2 > health()
            best, choice = 0, None
            for k, (base, growth, cap) in UP.items():
                cost = base * growth ** up[k]
                if up[k] >= cap or cost > gold:
                    continue
                gain = (1 if need_hp else 0.002) if k == "Hp" else power(k) / dps - 1
                if gain / cost > best:
                    best, choice = gain / cost, k
            if not choice:
                break
            gold -= UP[choice][0] * UP[choice][1] ** up[choice]
            up[choice] += 1
        dps, hp = power(), health()
        if plan:
            ehp = dps * 26 / BOSS_HP
            eatk = hp / 26 / 5 / 1.3
        else:
            ehp, eatk = HP[stage - 1], ATK[stage - 1]
        # eine Runde: 10 Gegner (Laufweg/Nachspawnen ca. 1,3 s je Gegner), dann der Boss
        kill = max(1.3, 0.6 + ehp / dps)
        dead = 2 * eatk * kill > hp * 0.9
        kills = 2 if dead else 10
        t += kills * kill
        gold += kills * 6 * GOLD_GROWTH ** (stage - 1) * boost["gold"]
        exp += kills * 5 * EXP_GROWTH ** (stage - 1) * boost["exp"]
        if not dead:
            need = ehp * BOSS_HP / (dps * (1 + buff[3] / 100))
            alive = hp / max(5 * eatk - 0.02 * hp, 1e-9)
            t += 1.5 + min(need, BOSS_TIME, alive)
            won = need <= BOSS_TIME * 0.93 and alive > need
            if plan:
                won = t - stage_start >= plan[stage - 1] * 60
            if won:
                gold += 60 * GOLD_GROWTH ** (stage - 1) * boost["gold"]
                exp += 50 * EXP_GROWTH ** (stage - 1) * boost["exp"]
                gems += boss_gems(stage) * boost["gems"]
                fit.append((ehp, eatk, level, gold))
                stage, stage_start = stage + 1, t
                if stage % 10 == 1:
                    marks[f"Stage {stage - 1}"] = (t / 3600, level)
        while level < 300 and exp >= 20 * 1.15 ** (level - 1):
            exp -= 20 * 1.15 ** (level - 1)
            level += 1
    return t / 3600, stage, level, marks, fit


if __name__ == "__main__":
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 41
    for name, boost in (("gratis", FREE), ("mit Käufen", PAID), ("mit Käufen und mythischem Helden", HERO)):
        runs = [play(boost, s) for s in range(count)]
        hours = sorted(r[0] for r in runs)
        print(f"{name}: Median {statistics.median(hours):.1f} h (von {hours[0]:.1f} bis {hours[-1]:.1f} h)")
        mid = min(runs, key=lambda r: abs(r[0] - statistics.median(hours)))
        print("   Ende: Stage", mid[1] - 1, "Level", mid[2])
        print("   " + " | ".join(f"{k}: {v[0]:.1f}h ({v[1]})" for k, v in mid[3].items()))