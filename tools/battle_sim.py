#!/usr/bin/env python3
"""A headless battle simulator: plays each roster fight many times at its par level with a plain strategy.

Usage: python3 tools/battle_sim.py [--gear none|all] [--runs N] [--difficulty story|normal|hard] [--only <group id part>] [--tap good|perfect|miss] [--seed N]
Reads data/battle/ (the generated groups and foes, farts, Firefly's moves, scaling.json). Docs: docs/plans/battle-roster.md.

What it plays (a model of the fight the plan describes, not the game): Pip and Firefly with their time gauges, Pip's farts and
Bonk with the fart's tap quality fixed (Good by default), Feed and Light, Soothe, berries, the foe moves and their effects (sleepy,
hypno, stinky, FP (fart points), murky, swell then burst), villagers freed by farts and Flash, weaknesses and resists, the level bonus, the
difficulty multiplier. Pip starts each fight at full health and FP (the targets are 'from full'). Set pieces play as chained plain
fights with a mend between phases: their special rules (instruments, tides, bulk, lamps) are not modelled, so a set piece's win
rate here is the skeleton's, to be tuned by the lab. Exit code 1 if a normal fight misses its target win rate or length by much.
"""
import argparse, glob, json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import battle_scale as B

S = B.rd("scaling.json")
PAR = B.rd("par.json")
FARTS = B.rd("farts.json")["farts"]
FIREFLY = B.rd("firefly_moves.json")["moves"]
ARCH = B.rd("archetypes.json")["archetypes"]
FOES = {os.path.basename(p)[:-5]: json.load(open(p, encoding="utf-8")) for p in glob.glob(os.path.join(B.ROOT, "foes", "*.json"))}
GROUPS = {os.path.basename(p)[:-5]: json.load(open(p, encoding="utf-8")) for p in glob.glob(os.path.join(B.ROOT, "groups", "*.json"))}
KIND = {"toot": "fresh", "squeak": "fresh", "stink": "stink", "rhythm": "sound", "tide_turner": "wash", "compost": "stink",
        "glow": "light", "flash": "light", "lantern_buoy": "light", "sunbeam": "light", "bonk": "physical"}
WEAK, RESIST = 1.3, 0.6
WPI = {w: i for i, w in enumerate(S["waypoints"])}


def known(table, waypoint, group_wp):
    out = []
    for item in table:
        w = table_wp(item["id"])
        if w is None or WPI[w] <= WPI[group_wp]:
            out.append(item)
    return out


def table_wp(id):
    return S["fart_waypoints"].get(id) or S["firefly_waypoints"].get(id)


def group_waypoint(g):
    if g.get("waypoint"):
        return g["waypoint"]
    # overworld: the latest waypoint at or before the biome's par level
    p = g["par"]
    best = S["waypoints"][0]
    for w in S["waypoints"]:
        if PAR["waypoints"][w] <= p:
            best = w
    return best


class Foe:
    def __init__(self, fid, diff, eff_par):
        gen = FOES[fid]["generated"]
        a = ARCH[gen["archetype"]]
        st = B.foe_stats(S, a, eff_par, gen["hp_scale"], gen["dmg_scale"])
        f = dict(FOES[fid])
        f.update(hp=st["hp"], atb=st["atb"], atb_angry=st["atb_angry"], moves=st["moves"])
        self.f, self.a = f, a
        self.name = f["name"]
        self.hp = self.maxhp = int(round(f["hp"] * diff["foe_hp"]))
        self.diff = diff
        self.gauge = random.random() * f["atb"] * 0.6
        self.hypno = bool(f.get("hypnotised"))
        self.swell = None
        self.stinky = 0.0
        self.asleep = 0.0
        self.alive = True
        self.weak = set(a["facts"].get("weak", []))
        self.resist = set(a["facts"].get("resist", []))
        self.sleep_resist = f["sleep_resist"]
        self.murk = "murk" in f["tags"]

    def angry(self):
        return self.f["angry_at"] > 0 and self.hp < self.f["angry_at"] * self.maxhp

    def period(self):
        return self.f["atb_angry"] if self.angry() else self.f["atb"]

    def pick(self):
        ms = self.f["moves"]
        ws = [(m.get("angry_weight", m["weight"]) if self.angry() else m["weight"]) for m in ms]
        if self.swell:
            return next(m for m in ms if m["name"] == self.swell)
        return random.choices(ms, ws)[0]


GEAR = S["gear"]
SWING_HIT, SWING_REST = 0.85, 0.45   # Combat.SWING
WORN = {}   # what Pip has on for this run: slot -> id (--gear)


def gear(slot, key, fallback=0):
    return GEAR.get(WORN.get(slot), {}).get(key, fallback)


def cut(dmg):
    return max(dmg * 20.0 / (20.0 + gear("clothes", "tough")), 1.0) if dmg > 0 else dmg


def bonk(level, dm):
    """One Bonk: the dice, what the level adds, what he holds, and the extra headbutts a level's treat brings (scripts/levels.gd)."""
    more = sum(1 for lv, t in S["level_up"]["treats"].items() if t["kind"] == "combo" and int(lv) <= level)
    one = random.randint(14, 19) * dm + S["pip"]["bonk_per_level"] * (level - 1) + gear("bonk", "bonk")
    return one * (1.0 + S["level_up"]["extra_bonk"] * more)


def best_gear():
    """Everything bought, and the best of each in use. The odd thing is the nose peg."""
    return {"bonk": max((i for i in GEAR if GEAR[i]["slot"] == "bonk"), key=lambda i: GEAR[i]["bonk"]),
            "clothes": max((i for i in GEAR if GEAR[i]["slot"] == "clothes"), key=lambda i: GEAR[i]["tough"]), "odd": "nose_peg"}


def run_fight(group_ids, par, diff, tap, level):
    """group_ids: list of chained group ids; level is Pip's. Returns (won, pip_turns, hits_taken, seconds)."""
    first = GROUPS[group_ids[0]]
    wp = group_waypoint(first)
    boss = first["kind"] == "set_piece"
    epar = B.effective_par(S, boss, par, level)
    dm = B.dmg_mult(S, level) * tap
    pip_hp = pip_max = B.pip_hp(S, level)
    fp = B.pip_fp(S, level)
    farts = known(FARTS, None, wp)
    ff_on = level >= S["firefly"]["joins_par"] and WPI[wp] >= WPI["wickwater_tail"]
    ff_moves = known(FIREFLY, None, wp) if ff_on else []
    light_max = B.firefly_light(S, level)
    light = light_max
    bag = {}
    for w in S["waypoints"]:
        if WPI[w] <= WPI[wp] and w in S["bag"]:
            bag = dict(S["bag"][w])
    heal_abs = {"berry": 30}
    heal_pct = {i["id"]: i["heal_pct"] for i in S["items"] if "heal_pct" in i}
    fp_abs = {"fizz": 15}
    fp_pct = {i["id"]: i["fp_pct"] for i in S["items"] if "fp_pct" in i}
    light_pct = {i["id"]: i["light_pct"] for i in S["items"] if "light_pct" in i}
    revive = S["firefly"]["revive_pct"]

    def rev():
        """Pip is down: Firefly wafts Pong salts if she still has Light and there are any; else the party is out (game over)."""
        nonlocal pip_hp, light
        if bag.get("pong_salts", 0) and ff_moves and light > 0:
            bag["pong_salts"] -= 1
            pip_hp = revive * pip_max
            return True
        return False
    t = 0.0
    pip_g = 0.0
    ff_g = 0.0
    sleepy = hypno = murky = stinky = 0.0
    turns = hits = 0
    won = True
    for gi, gid in enumerate(group_ids):
        g = GROUPS[gid]
        foes = [Foe(f, diff, epar) for f in g["foes"]]
        guard = 0
        while True:
            alive = [f for f in foes if f.alive]
            if not alive:
                break
            if pip_hp <= 0 and not rev():
                return False, turns, hits, t
            if not [f for f in alive if not f.hypno] and not [f for f in alive if f.hypno]:
                break
            guard += 1
            if guard > 4000:
                return False, turns, hits, t
            dt = 0.25
            t += dt
            for st in ("sleepy", "hypno", "murky"):
                pass
            sleepy = max(0, sleepy - dt); hypno = max(0, hypno - dt); murky = max(0, murky - dt)
            if stinky > 0:
                stinky -= dt
                if int(stinky * 10) % 25 == 0:
                    pip_hp -= 3
            # foe gauges and actions
            for f in alive:
                if f.stinky > 0:
                    f.stinky -= dt
                    if int(f.stinky * 10) % 25 == 0:
                        f.hp -= 5 * B.dmg_mult(S, level)
                        if f.hp <= 0:
                            f.alive = False
                if f.asleep > 0:
                    f.asleep -= dt
                    continue
                f.gauge += dt
                if f.gauge >= f.period() and f.alive:
                    f.gauge = 0
                    m = f.pick()
                    f.swell = m["next"] if m["kind"] == "swell" else None
                    target_ff = ff_moves and light > 0 and random.random() < S["firefly"]["foe_targets_her"] and m["dmg"][1] > 0
                    if random.random() > m["hit"]:
                        continue
                    dmg = random.randint(m["dmg"][0], m["dmg"][1]) * diff["foe_dmg"]
                    if target_ff:
                        light = max(0, light - dmg * S["firefly"]["foe_hit_on_light_share"])
                    else:
                        dmg = cut(dmg)
                        if dmg > 0:
                            pip_hp -= dmg
                            hits += 1
                            sleepy = 0 if sleepy else sleepy   # a hit wakes him
                        eff = m.get("effect")
                        if eff and eff not in gear("odd", "wards", []) and random.random() < m.get("chance", 1.0):
                            if eff == "sleepy" and random.random() > 0.0: sleepy = 12.0
                            elif eff == "hypno": hypno = 12.0
                            elif eff == "stinky": stinky = 15.0
                            elif eff == "fp": fp = max(0, fp - 5)
                            elif eff == "murky": murky = 12.0
            if pip_hp <= 0 and not rev():
                return False, turns, hits, t
            # Pip's turn
            if sleepy <= 0:
                pip_g += dt
            if pip_g >= S["pip"]["atb"]:
                pip_g = 0
                turns += 1
                alive = [f for f in foes if f.alive]
                real = [f for f in alive if not f.hypno]
                vill = [f for f in alive if f.hypno]
                if hypno > 0:
                    r = random.random()
                    if r < 0.45 and alive:
                        tgt = random.choice(alive); tgt.hp -= bonk(level, dm)
                        if tgt.hp <= 0: tgt.alive = False
                    elif r < 0.75:
                        pip_hp -= random.randint(14, 19) * 0.5
                elif pip_hp < 0.4 * pip_max and any(bag.get(i, 0) for i in list(heal_pct) + list(heal_abs)) and not (ff_moves and light >= 6 and random.random() < 0.5):
                    for it in ("twin_lolly", "ice_lolly", "berry"):
                        if bag.get(it, 0):
                            bag[it] -= 1
                            pip_hp = min(pip_max, pip_hp + (heal_pct[it] * pip_max if it in heal_pct else heal_abs[it])); break
                elif fp < 8 and any(bag.get(i, 0) for i in list(fp_pct) + list(fp_abs)):
                    it = next(i for i in ("triple_scoop", "ice_cream", "fizz") if bag.get(i, 0))
                    bag[it] -= 1; fp = min(B.pip_fp(S, level), fp + (fp_pct[it] * B.pip_fp(S, level) if it in fp_pct else fp_abs[it]))
                elif ff_moves and light < S["firefly"]["back_up_at"] + 2 and bag.get("sherbet_spark", 0) + bag.get("sherbet_fountain", 0) and light < light_max * 0.4:
                    it = "sherbet_fountain" if bag.get("sherbet_fountain", 0) else "sherbet_spark"
                    bag[it] -= 1; light = min(light_max, light + light_pct[it] * light_max)
                elif ff_moves and light < S["firefly"]["back_up_at"] + 2 and fp >= S["firefly"]["feed_fp"] + 3 and (real or vill):
                    fp -= S["firefly"]["feed_fp"]; light = min(light_max, light + S["firefly"]["feed_light"])
                else:
                    if vill:
                        tgt = vill[0]
                        fart = next((x for x in farts if x["id"] == "stink" and fp >= x["cost"]), None) or next((x for x in farts if x["id"] == "toot" and fp >= x["cost"]), None)
                        if fart:
                            fp -= fart["cost"]
                        free = fart is not None and (fart["id"] == "stink" or random.random() < 0.35)
                        if not fart:
                            free = random.random() < 0.15
                        if free:
                            tgt.alive = False
                        elif not real:
                            tgt.hp -= bonk(level, dm) * 0.5
                            if tgt.hp <= 0: tgt.alive = False
                    elif real:
                        tgt = min(real, key=lambda f: f.hp)
                        best, bd = None, bonk(level, dm) * 0.94 * (0.5 if murky > 0 else 1.0) * (WEAK if "physical" in tgt.weak else 1.0)
                        for x in farts:
                            if x["effect"] in ("bubble", "snooze") or x["cost"] > fp or x["id"] in ("squeak",) or "dmg" not in x:
                                continue
                            mid = (x["dmg"][0] + x["dmg"][1]) / 2.0 * dm
                            if x["target"] == "all":
                                mid *= len(real) * 0.8
                            k = KIND.get(x["id"], "fresh")
                            mid *= WEAK if (k in tgt.weak or ("murk" in tgt.f["tags"] and k == "fresh")) else (RESIST if k in tgt.resist else 1.0)
                            if x["id"] == "stink":
                                mid += 5.0 * dm * 4   # the Stinky ticks over its time
                            if mid > bd * 1.1:
                                best, bd = x, mid
                        if best:
                            fp -= best["cost"]
                            k = KIND.get(best["id"], "fresh")
                            mult = WEAK if (k in tgt.weak or ("murk" in tgt.f["tags"] and k == "fresh")) else (RESIST if k in tgt.resist else 1.0)
                            targets = real if best["target"] == "all" else [tgt]
                            for x in targets:
                                x.hp -= random.randint(*best["dmg"]) * dm * mult
                                if best["effect"] == "stink": x.stinky = 15.0
                                if x.hp <= 0: x.alive = False
                            tgt.swell = None if best["id"] == "squeak" else tgt.swell
                        else:
                            # Something in his hand gives the group blow too (Combat.SWING): used when it adds up to more.
                            if gear("bonk", "bonk") and 1.0 + SWING_REST * (len(real) - 1) > 0.94 / SWING_HIT:
                                if random.random() < SWING_HIT:
                                    for x in real:
                                        x.hp -= bonk(level, dm) * (1.0 if x is tgt else SWING_REST) * (0.5 if murky > 0 else 1.0) * (WEAK if "physical" in x.weak else 1.0)
                                        if x.hp <= 0: x.alive = False
                            elif random.random() < 0.94:
                                tgt.hp -= bd
                                if tgt.hp <= 0: tgt.alive = False
            # Firefly's turn
            if ff_moves and light > 0:
                ff_g += dt
                if ff_g >= S["firefly"]["atb"]:
                    ff_g = 0
                    alive = [f for f in foes if f.alive]
                    real = [f for f in alive if not f.hypno]
                    soothe = next((m for m in ff_moves if m["id"] == "soothe"), None)
                    sun = next((m for m in ff_moves if m["id"] == "sunbeam"), None)
                    glow = next((m for m in ff_moves if m["id"] == "glow"), None)
                    if pip_hp < 0.55 * pip_max and (sun or soothe) and light >= (sun or soothe)["cost"]:
                        m = sun if (sun and pip_hp > 0.35 * pip_max and light >= sun["cost"]) else soothe
                        if m and light >= m["cost"]:
                            light -= m["cost"]; pip_hp = min(pip_max, pip_hp + random.randint(*m["heal"]) * dm)
                    elif glow and real and light >= glow["cost"]:
                        light -= glow["cost"]
                        for x in real:
                            hit = random.randint(*(glow["dmg_murk"] if (x.murk or "fungus" in x.f["tags"]) else glow["dmg"])) * dm
                            hit *= 2.0 if "fungus" in x.f["tags"] else 1.0
                            x.hp -= hit
                            if x.hp <= 0: x.alive = False
                        for x in [f for f in alive if f.hypno]:
                            if random.random() < 0.3: x.alive = False
            if ff_moves and light <= 0:
                pass
        # mend between chained groups
        if gi < len(group_ids) - 1:
            pip_hp = min(pip_max, pip_hp + 0.28 * pip_max)
            light = min(light_max, light + 10)
    return pip_hp > 0, turns, hits, t


def chain(gid):
    out = [gid]
    while GROUPS[out[-1]].get("next_group"):
        out.append(GROUPS[out[-1]]["next_group"])
    return out


def play(ids, g, diff, tap, level, runs):
    """Win rate, Pip turns, hits taken, real minutes, or None if the foe flees."""
    boss = g["kind"] == "set_piece"
    if B.flees(S, boss, g["par"], level):
        return None
    wins = trn = hit = 0
    for _ in range(runs):
        w, tu, h, _s = run_fight(ids, g["par"], diff, tap, level)
        wins += w; trn += tu; hit += h
    return wins / runs, trn / runs, hit / runs, trn / runs * S["turn_seconds_real"] / 60


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=400)
    ap.add_argument("--difficulty", default="normal")
    ap.add_argument("--only", default="")
    ap.add_argument("--tap", default="good")
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--gear", default="none", choices=["none", "all"], help="a Pip who never shops, or one who buys everything")
    ap.add_argument("--overworld", action="store_true", help="include the random overworld groups")
    a = ap.parse_args()
    random.seed(a.seed)
    if a.gear == "all":
        WORN.update(best_gear())
    diff = S["difficulty"][a.difficulty]
    tap = {"good": 1.0, "perfect": 1.3, "miss": 0.5}[a.tap]
    tg = S["targets"]
    print(f"{a.runs} runs per fight, difficulty {a.difficulty}, taps {a.tap}, gear {a.gear}. Targets: normal win {tg['normal_win_rate']:.0%}, {tg['normal_pip_turns'][0]} to {tg['normal_pip_turns'][1]} Pip turns; set piece win {tg['set_piece_win_rate'][0]:.0%} to {tg['set_piece_win_rate'][1]:.0%}, {tg['set_piece_minutes'][0]} to {tg['set_piece_minutes'][1]} minutes.")
    print(f"Grinder columns: Pip 10 and 20 levels above par (normal foes flee from {S['grinding']['flee_gap']} levels up; set pieces are built at par + {S['grinding']['boss_gap_share']} x the gap).")
    print(f"{'fight':24}{'par':>4} | {'win':>5}{'turns':>6}{'hits':>6}{'min':>5} | {'+10 win':>8}{'turns':>6}{'hits':>6} | {'+20 win':>8}{'turns':>6}{'hits':>6}")
    bad = 0
    done = set()
    for gid, g in sorted(GROUPS.items(), key=lambda kv: (kv[1].get("waypoint") and WPI[kv[1]["waypoint"]] or 99, kv[0])):
        if "generated" in g or "par" not in g or a.only not in gid:
            continue
        if g["kind"] == "overworld" and not a.overworld and a.only == "":
            continue
        if g["kind"] == "set_piece":
            sp = g["set_piece"]
            if sp in done or (g.get("wave", 1) != 1 or g.get("phase", "stage") != "stage"):
                continue
            ids, label = chain(gid), sp
            done.add(sp)
        else:
            ids, label = [gid], gid
        cols = [play(ids, g, diff, tap, g["par"] + gap, a.runs) for gap in (0, 10, 20)]
        row = f"{label:24}{g['par']:4} | "
        r0 = cols[0]
        row += f"{r0[0]:5.0%}{r0[1]:6.1f}{r0[2]:6.1f}{r0[3]:5.1f} | "
        for c in cols[1:]:
            row += (f"{'flees':>8}{'':6}{'':6}" if c is None else f"{c[0]:8.0%}{c[1]:6.1f}{c[2]:6.1f}") + (" | " if c is cols[1] else "")
        sp = g["kind"] == "set_piece"
        flag = ""
        if sp:
            if not (tg["set_piece_win_rate"][0] - 0.1 <= r0[0] <= tg["set_piece_win_rate"][1] + 0.1):
                flag += "  <- win rate"
            if not (tg["set_piece_minutes"][0] - 0.5 <= r0[3] <= tg["set_piece_minutes"][1] + 0.5):
                flag += "  <- length"
        elif g["kind"] not in ("lair", "optional_wisp"):
            if r0[0] < tg["normal_win_rate"] - 0.04:
                flag += "  <- win rate"
            if not (tg["normal_pip_turns"][0] - 0.6 <= r0[1] <= tg["normal_pip_turns"][1] + 1.0):
                flag += "  <- length"
        bad += bool(flag)
        print(row + flag)
    sys.exit(1 if bad else 0)


main()
