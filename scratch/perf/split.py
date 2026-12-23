"""Temporary timing marks in district_3d.gd's _process, for scratch/perf/split.gd (THE-314). `on` puts them in, `off` takes them out."""
import re, sys
P = "scripts/district_3d.gd"
s = open(P).read()
CALLS = ["_tuft_stream", "_creep_day", "_autosave_tick", "district_music.tick", "_sync_story_light", "_update_stream", "_sync_far_tier", "_update_hud",
         "_story.check_triggers", "npc_wander.tick", "_routines.tick", "stall_keepers.tick", "_ambience.tick", "_note_pip", "_update_barks", "_update_spots",
         "_fit_speech", "_part_cover", "_find_near_cover", "_sun.look_at_from_position"]
if sys.argv[1] == "on":
    a = s.index("\nfunc _process(")
    b = s.index("\nfunc ", a + 5)
    out = []
    lines = s[a:b].split("\n")
    i = 0
    while i < len(lines):
        l = lines[i]
        m = re.match(r"(\t+)([\w.]+)\(", l)
        if m and m.group(2) in CALLS:
            t = m.group(1)
            out.append(f"{t}var _pt{i} := Time.get_ticks_usec() #PT")
            out.append(l)
            while l.count("(") > l.count(")"):
                i += 1
                l += lines[i]
                out.append(lines[i])
            k = m.group(2)
            out.append(f"{t}PT[\"{k}\"] = PT.get(\"{k}\", 0) + Time.get_ticks_usec() - _pt{i if False else out[-1] and i} #PT".replace("_pt%d" % i, "_pt%s" % re.findall(r"_pt(\d+) :=", "\n".join(out))[-1]))
        else:
            out.append(l)
        i += 1
    MARK = "\t\tif sl > slice_ms:\n"
    b2 = s.index(MARK)
    BUILD = '\t\tPT["build"] = PT.get("build", 0) + int(st_ms * 1000.0) #PT\n\t\tPT["build all"] = PT.get("build all", 0) + Time.get_ticks_usec() - st0 #PT\n'
    s = s[:a] + "\nstatic var PT := {} #PT" + "\n".join(out) + s[b:]
    s = s.replace("\t\t_steps_done += 1\n", "\t\t_steps_done += 1\n" + BUILD, 1)
else:
    s = "\n".join(l for l in s.split("\n") if not l.endswith("#PT"))
open(P, "w").write(s)
