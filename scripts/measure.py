#!/usr/bin/env python3
"""Measure the memory and CPU of one app, and separately of the processes it started.

    scripts/measure.py PID [--seconds N]
    scripts/measure.py --app fast-term [--seconds N]

Prints a table on stderr and JSON on stdout.

CPU: the difference in used CPU time (user + system) between the start and the end of the sample,
divided by the wall time. 100 means one full core. `ps` alone reports a decaying average instead.
Memory: read once, at the end. `footprint_mb` is Apple's physical footprint, the number that
Activity Monitor shows. `rss_mb` also counts shared pages, so a sum of RSS counts them many times.
A descendant that starts and ends between two polls is missed. One that ends after a poll keeps
the CPU time of its last poll. `cpu_missed_exits` counts those, so the CPU sum is then a minimum.
"""
import argparse
import json
import re
import subprocess
import sys
import time

MB = 1024 * 1024
UNITS = {"B": 1, "KB": 1024, "MB": MB, "GB": 1024 * MB}
POLL_SECONDS = 1.0


def parse_cpu_time(text):
    """Turns the `ps` time [[dd-]hh:]mm:ss.cc into seconds."""
    days, _, clock = text.rpartition("-")
    seconds = 0.0
    for part in clock.split(":"):
        seconds = seconds * 60 + float(part)
    return seconds + int(days or 0) * 86400


def processes():
    """Returns {pid: (ppid, start, rss_bytes, cpu_seconds, command)} and the time of the reading."""
    before = time.monotonic()
    out = subprocess.run(
        ["ps", "-axww", "-o", "pid=,ppid=,lstart=,rss=,time=,comm="],
        capture_output=True, text=True, check=True, env={"LC_ALL": "C", "PATH": "/usr/bin:/bin"},
    ).stdout
    now = (before + time.monotonic()) / 2
    table = {}
    for line in out.splitlines():
        f = line.split(None, 9)
        if len(f) == 10:
            table[int(f[0])] = (int(f[1]), " ".join(f[2:7]), int(f[7]) * 1024, parse_cpu_time(f[8]), f[9])
    return table, now


def descendants(table, root):
    children = {}
    for pid, row in table.items():
        children.setdefault(row[0], []).append(pid)
    found, queue = [], list(children.get(root, []))
    while queue:
        pid = queue.pop()
        found.append(pid)
        queue.extend(children.get(pid, []))
    return found


def footprint(pid):
    """Returns the physical footprint in bytes, or None if the process ended or access is denied."""
    r = subprocess.run(["/usr/bin/footprint", "-p", str(pid)], capture_output=True, text=True)
    m = re.search(r"Footprint:\s*([\d.]+)\s*([KMG]?B)\b", r.stdout)
    return int(float(m.group(1)) * UNITS[m.group(2)]) if m else None


def find_app(name):
    table, _ = processes()
    pids = [pid for pid, row in table.items() if row[4].rsplit("/", 1)[-1] == name]
    # A process with the same name inside the app's own tree is a child, not a second app.
    pids = [pid for pid in pids if table[pid][0] not in pids]
    if len(pids) != 1:
        sys.exit(f"measure.py: found {len(pids)} running '{name}' processes {pids}; give one PID")
    return pids[0]


def measure(pid, seconds):
    table, start = processes()
    if pid not in table:
        sys.exit(f"measure.py: no process {pid}")
    identity = table[pid][1]
    own_start = table[pid][3]
    # Keyed by (pid, start time), because macOS can reuse a PID during the sample.
    first = {(p, table[p][1]): table[p][3] for p in descendants(table, pid)}
    last = dict(first)

    while True:
        left = start + seconds - time.monotonic()
        if left <= 0:
            break
        time.sleep(min(POLL_SECONDS, left))
        table, now = processes()
        if pid not in table or table[pid][1] != identity:
            sys.exit(f"measure.py: process {pid} ended during the sample")
        kids = descendants(table, pid)
        for p in kids:
            key = (p, table[p][1])
            # A process born during the sample did all of its work inside it.
            first.setdefault(key, 0.0)
            last[key] = table[p][3]

    wall = now - start
    row = table[pid]
    alive = {(p, table[p][1]) for p in kids}
    prints = [footprint(p) for p in kids]
    own_print = footprint(pid)
    mb = lambda n: None if n is None else round(n / MB, 1)
    return {
        "pid": pid,
        "command": row[4],
        "sample_seconds": round(wall, 2),
        "process_count": 1 + len(kids),
        "app": {
            "footprint_mb": mb(own_print),
            "rss_mb": mb(row[2]),
            "cpu_percent_of_one_core": round(100 * (row[3] - own_start) / wall, 2),
        },
        "descendants": {
            "count": len(kids),
            "footprint_mb": mb(sum(n for n in prints if n is not None)),
            "footprint_unreadable": prints.count(None),
            "rss_mb": mb(sum(table[p][2] for p in kids)),
            "cpu_percent_of_one_core": round(100 * sum(last[k] - first[k] for k in last) / wall, 2),
            "cpu_missed_exits": len(set(last) - alive),
        },
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    target = ap.add_mutually_exclusive_group(required=True)
    target.add_argument("pid", nargs="?", type=int)
    target.add_argument("--app", help="name of the executable, for example fast-term")
    ap.add_argument("--seconds", type=float, default=20)
    args = ap.parse_args()
    if args.seconds <= 0:
        ap.error("--seconds must be more than 0")

    r = measure(args.pid if args.pid is not None else find_app(args.app), args.seconds)
    show = lambda n: "unknown" if n is None else f"{n:.1f}"
    print(f"{r['command']} (pid {r['pid']}), {r['sample_seconds']} s, {r['process_count']} processes", file=sys.stderr)
    print(f"{'':24}{'footprint MB':>14}{'RSS MB':>10}{'CPU % of a core':>18}", file=sys.stderr)
    for label, part in (("app only", r["app"]), (f"{r['descendants']['count']} descendants", r["descendants"])):
        print(f"{label:24}{show(part['footprint_mb']):>14}{show(part['rss_mb']):>10}"
              f"{part['cpu_percent_of_one_core']:>18.2f}", file=sys.stderr)
    print(json.dumps(r, indent=2))


if __name__ == "__main__":
    main()
