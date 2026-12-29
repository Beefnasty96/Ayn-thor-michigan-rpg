#!/usr/bin/env python3
"""Which line costs what: puts a clock after every statement of chosen functions, in a working copy that is thrown away afterwards.

    git commit -am wip                               # or the clocks get mixed up with real changes
    python3 tools/time_lines.py                      # _process and _physics_process of every script
    FUNCS="setup|_put" ONLY="zombie_show.gd,zombie_horde.gd" python3 tools/time_lines.py
    DEPTH=2 FUNCS="_collect_interiors" ONLY="world_streamer.gd" python3 tools/time_lines.py     # inside its loop
    godot --headless --path game --fixed-fps 30 -- --perf=crowd --count=200 --at=-85.61971,44.76368
    godot --headless --path game -- --perf=drive --at=-85.61971,44.76368 --way=90 --kmh=50
    git checkout -- game/scripts                     # the clocks out again

Both tests end with lines "COST  microseconds a frame  script:function  the statement". A statement's time includes what it calls,
and a block (if, for) counts as one statement. The clocks themselves cost about 0.2 microseconds each: lines that run thousands of
times a frame look more expensive than they are.
"""
import glob
import os
import re

FUNCS = os.environ.get("FUNCS", "_process|_physics_process")
ONLY = os.environ.get("ONLY", "")
DEPTH = int(os.environ.get("DEPTH", "1"))  # 2: the statements inside the function's loops and ifs instead
TABS = "\t" * DEPTH
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "scripts")
SKIP = ("performance_readout.gd", "performance_test.gd", "frame_pace.gd")
done = 0
for path in sorted(glob.glob(os.path.join(ROOT, "*.gd"))):
    name = os.path.basename(path)
    if name in SKIP or name.endswith("_test.gd") or (ONLY and name not in ONLY.split(",")):
        continue
    lines = open(path).read().split("\n")
    out = []
    i = 0
    changed = False
    while i < len(lines):
        m = re.match(r"^(?:static )?func (" + FUNCS + r")\(", lines[i])
        if not m:
            out.append(lines[i])
            i += 1
            continue
        fn = m.group(1)
        out.append(lines[i])
        i += 1
        out.append("\tvar __t := Time.get_ticks_usec()")
        current = None
        changed = True

        def clock():
            what = current.replace("\\", "").replace('"', "'")[:46]
            return TABS + '__t = PerformanceReadout.cost("%s:%s %s", __t)' % (name[:-3], fn, what)

        while i < len(lines) and not re.match(r"^(func|static func|class |## |const |var |signal |@|enum )", lines[i]):
            line = lines[i]
            if current is not None and line.strip() and not line.startswith(TABS):
                out.append(clock())                  # the block ends here
                current = None
            if re.match(r"^" + TABS + r"[^\t#\s]", line):
                s = line.strip()
                if re.match(r"^(elif |else:|else )", s):
                    out.append(line)
                    i += 1
                    continue
                if current is not None:
                    out.append(clock())
                current = None if s.startswith("return") else s
            out.append(line)
            i += 1
        k = len(out)
        while k > 0 and out[k - 1].strip() == "":
            k -= 1
        if current is not None:
            out.insert(k, clock())
    if changed:
        open(path, "w").write("\n".join(out))
        done += 1
print(done, "scripts have clocks now. Take them out again with: git checkout -- game/scripts")
