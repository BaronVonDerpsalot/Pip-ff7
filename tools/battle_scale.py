"""The battle roster's one scaling formula (docs/plans/battle-design.md section 8, docs/plans/battle-roster.md).

Every number comes from data/battle/scaling.json (constants) and data/battle/archetypes.json (what each foe is).
Used by tools/battle_roster_build.py (writes the foe files) and tools/battle_sim.py (plays the fights).
Nothing here is the game: the battle core (THE-148) ports `foe_stats` and `exp_for` to GDScript so the difficulty
setting can scale foes at fight time.
"""
import json, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "battle")


def rd(name):
    return json.load(open(os.path.join(ROOT, name), encoding="utf-8"))


def pip_hp(S, level):
    return S["pip"]["hp_base"] + S["pip"]["hp_per_level"] * (level - 1)


def pip_fp(S, level):
    return S["pip"]["fp_base"] + S["pip"]["fp_per_level"] * (level - 1)


def firefly_light(S, level):
    return S["firefly"]["light_base"] + S["firefly"]["light_per_level"] * (level - 1)


def dmg_mult(S, level):
    """What a level adds to Pip's and Firefly's damage and healing."""
    return 1.0 + S["pip"]["dmg_per_level_pct"] / 100.0 * (level - 1)


def ref_turn_dmg(S, par):
    """Damage the party does in one of Pip's turns at the par level, against a neutral foe."""
    base = S["ref_turn_dmg"]["with_firefly"] if par >= S["firefly"]["joins_par"] else S["ref_turn_dmg"]["pip_alone"]
    return base * dmg_mult(S, par)


def speed_factor(S, par):
    sp = S["speed"]
    return max(sp["min_factor"], 1.0 - sp["per_par_faster_pct"] / 100.0 * (par - 3))


def exp_per_turn(S, par):
    e = S["exp"]
    return e["base_per_turn"] * (1.0 + e["growth_per_par_pct"] / 100.0 * (par - 1))


def foe_stats(S, arch, par, hp_scale=1.0, dmg_scale=1.0):
    """The numbers a foe archetype gets at a par level: health, speed, move damage ranges, EXP and pebbles."""
    hp = int(round(ref_turn_dmg(S, par) * arch["hp_k"] * S["hp_fudge"] * hp_scale))
    hit = pip_hp(S, par) / float(S["hits_to_kill_pip"])
    sf = speed_factor(S, par)
    moves = []
    for m in arch["moves"]:
        k = m.get("k", 0)
        if k:
            mid = hit * arch["dmg_k"] * k * dmg_scale
            dmg = [max(1, int(round(mid * 0.87))), max(1, int(round(mid * 1.13)))]
        else:
            dmg = [0, 0]
        mm = {key: v for key, v in m.items() if key != "k"}
        mm["dmg"] = dmg
        moves.append(mm)
    exp = int(round(arch["hp_k"] * hp_scale * exp_per_turn(S, par) * arch.get("exp_mult", 1.0)))
    return {"hp": hp, "atb": round(arch["atb"] * sf, 2), "atb_angry": round(arch["atb"] * arch.get("angry_atb", 0.75) * sf, 2),
            "moves": moves, "exp": exp, "pebbles": int(round(exp * S["exp"]["pebbles_share"]))}


def level_thresholds(S):
    """exp_to_reach[level]: total EXP for each level, 0 and 1 are 0."""
    lv = S["levels"]
    out = [0, 0]
    for L in range(2, lv["cap"] + 1):
        out.append(int(round(lv["curve_c"] * (L - 1) ** lv["curve_p"])))
    return out


def level_at(S, total):
    th = level_thresholds(S)
    lvl = 1
    for L in range(2, len(th)):
        if total >= th[L]:
            lvl = L
    return lvl


def exp_share(S, level, par):
    """EXP fades when Pip is above the foe's level; it never fades below min_share."""
    e = S["exp"]
    if level <= par:
        return 1.0
    return max(e["min_share"], 1.0 - e["fade_per_level"] * (level - par))


def effective_par(S, is_boss, par, level):
    """The par level a foe is built at for a Pip of this level. Normal foes never scale (and flee when far below: see flees).
    Bosses and set pieces rise by boss_gap_share of the gap between Pip's level and their par; below par nothing changes."""
    if not is_boss or level <= par:
        return par
    return par + S["grinding"]["boss_gap_share"] * (level - par)


def flees(S, is_boss, par, level):
    return (not is_boss) and level - par >= S["grinding"]["flee_gap"]


def item_numbers(S, item, par):
    """The keys the battle core's loader reads for a treat (data/battle/items.json), from the roster's percent values, at the par level it arrives.
    Loader keys: heal, fp, relight, revive, everything, cure, buff {haste|protect|regen: seconds, power: true}, throw {slow|stop: seconds}, target."""
    out = {}
    if "heal_pct" in item:
        out["heal"] = int(round(item["heal_pct"] * pip_hp(S, par)))
    if "fp_pct" in item:
        out["fp"] = int(round(item["fp_pct"] * pip_fp(S, par)))
    if "heal" in item:
        out["heal"] = item["heal"]
    if "fp" in item:
        out["fp"] = item["fp"]
    if "light_pct" in item:
        out["relight"] = item["light_pct"]          # the core raises a dim or low Firefly to this fraction of her Light
    if "revive_pct" in item:
        out["revive"] = item["revive_pct"]
    if "all_pct" in item:
        out["everything"] = True
    if item.get("cure"):
        out["cure"] = list(CURES)
    b = item.get("buff")
    if b:
        o = {}
        if "haste" in b:
            o["haste"] = b["seconds"]
        if "damage_taken" in b:
            o["protect"] = b["seconds"]
        if "regen_pct" in b:
            o["regen"] = b["seconds"]
        if "next_fart" in b:
            o["power"] = True
        out["buff"] = o
    d = item.get("debuff")
    if d:
        out["target"] = "foe"
        if "foe_speed" in d:
            out["throw"] = {"slow": d["seconds"]}
        if "stop_turns" in d:
            out["throw"] = {"stop": STOP_SECONDS}   # the core holds a foe for seconds, not turns
    return out


CURES = ["stinky", "sleepy", "hypno", "murky"]
STOP_SECONDS = 8


def normal_fight_pebbles(S, par):
    """Pebbles from an average normal fight at a par level (about 2.5 Pip-turns of foe health)."""
    return 2.5 * exp_per_turn(S, par) * S["exp"]["pebbles_share"]
