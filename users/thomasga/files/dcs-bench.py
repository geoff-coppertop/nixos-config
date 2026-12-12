"""Benchmark DCS settings in VR on WiVRn.

Profiles are named copies of DCS's options.lua. A run launches DCS with
OpenXR frame-timing logging, logs the GPU, and when DCS quits scores the
mission stretch: how often DCS missed a headset refresh.
"""

import argparse
import datetime
import glob
import json
import os
import re
import shutil
import signal
import statistics
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
PREFIX = "/games/dcs/prefix"
EXE = PREFIX + "/drive_c/Program Files/Eagle Dynamics/DCS World/bin/DCS.exe"
OPTIONS = PREFIX + "/drive_c/users/steamuser/Saved Games/DCS/Config/options.lua"
STATE = os.path.join(HOME, ".local/share/dcs-bench")
PROFILES = os.path.join(STATE, "profiles")
RUNS = os.path.join(STATE, "runs")
WIVRN_LOGS = os.path.join(HOME, ".local/state/wivrn/wivrn-dashboard")

GPU_FIELDS = [
    "timestamp",
    "utilization.gpu",
    "memory.used",
    "clocks.gr",
    "power.draw",
    "temperature.gpu",
    "clocks_event_reasons.active",
]

# A gap this long between frames is a load screen, not a stutter.
LOAD_GAP_MS = 1000
# Frames ignored after a load, while the scene settles.
SETTLE_S = 10

END_RE = re.compile(r"xrEndFrame: End frame at ([\d.]+)ms with display time ([\d.]+)ms")
PERIOD_RE = re.compile(r"period\s+([\d.]+)ms")
LATE_RE = re.compile(r"^\[(\S+)\]\s+WARN \[log_frame_time_diff\] Frame late by ([\d.]+)ms")
DROP_RE = re.compile(r"WARN \[wait_for_scheduled_free\] ([\d.]+)ms: Dropping old missed frame")


# ---------------------------------------------------------------- profiles

def profile_path(name):
    return os.path.join(PROFILES, name + ".lua")


def cmd_profile(args):
    os.makedirs(PROFILES, exist_ok=True)
    if args.action == "list":
        for path in sorted(glob.glob(os.path.join(PROFILES, "*.lua"))):
            print(os.path.basename(path)[:-4])
    elif args.action == "save":
        shutil.copy2(OPTIONS, profile_path(args.name))
        print(f"saved current options.lua as '{args.name}'")
    elif args.action == "use":
        src = profile_path(args.name)
        if not os.path.exists(src):
            sys.exit(f"no profile '{args.name}'")
        if dcs_running():
            sys.exit("DCS is running; it rewrites options.lua on exit. Quit it first.")
        shutil.copy2(OPTIONS, profile_path("_previous"))
        shutil.copy2(src, OPTIONS)
        print(f"options.lua is now '{args.name}' (the old one is saved as '_previous')")
    elif args.action == "diff":
        a = option_lines(profile_path(args.name))
        b = option_lines(profile_path(args.other) if args.other else OPTIONS)
        print_option_diff(a, b)


def option_lines(path):
    """Map each setting's path, like graphics.water, to its value."""
    out = {}
    stack = []
    with open(path, errors="replace") as handle:
        for line in handle:
            line = line.strip()
            m = re.match(r'\["?([^"\]]+)"?\]\s*=\s*(.*?),?$', line)
            if m and m.group(2) == "{":
                stack.append(m.group(1))
            elif m:
                out[".".join(stack + [m.group(1)])] = m.group(2)
            elif line.startswith("}") and stack:
                stack.pop()
    return out


def print_option_diff(a, b):
    keys = sorted(set(a) | set(b))
    changed = [k for k in keys if a.get(k) != b.get(k)]
    if not changed:
        print("no differences")
    for k in changed:
        print(f"{k}: {a.get(k, '-')} -> {b.get(k, '-')}")


# ---------------------------------------------------------------- runs

def dcs_running():
    return subprocess.run(["pgrep", "-f", "DCS.exe"], capture_output=True).returncode == 0


def wivrn_server_env():
    """Environment of the running wivrn-server, or None if none is running."""
    res = subprocess.run(["pgrep", "-f", "wivrn-server"], capture_output=True, text=True)
    for pid in res.stdout.split():
        try:
            with open(f"/proc/{pid}/environ", "rb") as handle:
                raw = handle.read().decode(errors="replace")
        except OSError:
            continue
        return dict(kv.split("=", 1) for kv in raw.split("\0") if "=" in kv)
    return None


def newest_wivrn_log():
    logs = glob.glob(os.path.join(WIVRN_LOGS, "server_logs_*.txt"))
    return max(logs, key=os.path.getmtime) if logs else None


def cmd_run(args):
    if dcs_running():
        sys.exit("DCS is already running. Quit it first.")
    env = wivrn_server_env()
    if env is None:
        sys.exit("wivrn-server is not running. Start the WiVRn dashboard and connect the headset.")
    if env.get("XRT_APP_FRAME_LAG_LOG_AS_LEVEL") != "warn":
        print("warning: WiVRn was not started with XRT_APP_FRAME_LAG_LOG_AS_LEVEL=warn;")
        print("         the server-side 'late frame' count will be missing. To get it, quit the")
        print("         dashboard and start it with: env XRT_APP_FRAME_LAG_LOG_AS_LEVEL=warn wivrn-dashboard")

    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    run_dir = os.path.join(RUNS, f"{stamp}-{args.label}")
    os.makedirs(run_dir)
    shutil.copy2(OPTIONS, os.path.join(run_dir, "options.lua"))

    wivrn_log = newest_wivrn_log()
    meta = {
        "label": args.label,
        "started": stamp,
        "proton": args.proton,
        # Monado and the OpenXR client log CLOCK_MONOTONIC milliseconds.
        "wall_minus_mono": time.time() - time.monotonic(),
        "wivrn_log": wivrn_log,
        "wivrn_log_offset": os.path.getsize(wivrn_log) if wivrn_log else 0,
    }

    gpu = subprocess.Popen(
        ["nvidia-smi", "--query-gpu=" + ",".join(GPU_FIELDS), "--format=csv,noheader,nounits", "-lms", "500"],
        stdout=open(os.path.join(run_dir, "gpu.csv"), "w"),
    )
    game_env = dict(
        os.environ,
        OXR_FRAME_TIMING_SPEW="1",
        WINEPREFIX=PREFIX,
        GAMEID="umu-dcs",
        PROTONPATH=args.proton,
        WINEDLLOVERRIDES="wbemprox=n",
    )
    print(f"launching DCS; run '{args.label}' is recording to {run_dir}")
    print("sit in the test scene for at least 60 s, then quit DCS.")
    with open(os.path.join(run_dir, "spew.log"), "w") as spew:
        # umu's container has no /etc, so it must not start in the repo checkout.
        game = subprocess.Popen(["umu-run", EXE], env=game_env, cwd=HOME, stdout=spew, stderr=subprocess.STDOUT)
        try:
            game.wait()
        except KeyboardInterrupt:
            print("interrupted; scoring what was recorded")
    # umu-run can return while DCS's relaunched child still runs.
    while dcs_running():
        time.sleep(2)
    gpu.send_signal(signal.SIGTERM)
    gpu.wait()

    if wivrn_log:
        with open(wivrn_log, errors="replace") as handle:
            handle.seek(meta["wivrn_log_offset"])
            with open(os.path.join(run_dir, "wivrn.log"), "w") as out:
                out.write(handle.read())
    with open(os.path.join(run_dir, "meta.json"), "w") as handle:
        json.dump(meta, handle, indent=2)

    result = analyze(run_dir)
    print_result(result)


# ---------------------------------------------------------------- analysis

def find_window(ends):
    """Longest stretch of frames without a load gap, minus the settle time."""
    best = (0, 0)
    start = 0
    for i in range(1, len(ends) + 1):
        if i == len(ends) or ends[i] - ends[i - 1] > LOAD_GAP_MS:
            if ends[i - 1] - ends[start] > ends[best[1]] - ends[best[0]]:
                best = (start, i - 1)
            start = i
    lo, hi = best
    while lo < hi and ends[lo] - ends[best[0]] < SETTLE_S * 1000:
        lo += 1
    return lo, hi


def quantile(values, q):
    values = sorted(values)
    return values[min(len(values) - 1, int(q * len(values)))]


def analyze(run_dir, window=None):
    with open(os.path.join(run_dir, "meta.json")) as handle:
        meta = json.load(handle)
    ends, disp, periods = [], [], []
    with open(os.path.join(run_dir, "spew.log"), errors="replace") as handle:
        for line in handle:
            m = END_RE.search(line)
            if m:
                ends.append(float(m.group(1)))
                disp.append(float(m.group(2)))
                continue
            m = PERIOD_RE.search(line)
            if m:
                periods.append(float(m.group(1)))
    if len(ends) < 2:
        sys.exit(f"{run_dir}: no OpenXR frames logged; did DCS reach VR?")
    period = statistics.median(periods)

    if window:
        a, b = (float(x) * 1000 + ends[0] for x in window.split(":"))
        idx = [i for i, t in enumerate(ends) if a <= t <= b]
        lo, hi = idx[0], idx[-1]
    else:
        lo, hi = find_window(ends)
    w_ends, w_disp = ends[lo:hi + 1], disp[lo:hi + 1]
    t0, t1 = w_ends[0], w_ends[-1]
    secs = (t1 - t0) / 1000
    intervals = [b - a for a, b in zip(w_ends, w_ends[1:])]
    steps = [round((b - a) / period) for a, b in zip(w_disp, w_disp[1:])]
    refreshes = sum(max(s, 1) for s in steps)
    missed = sum(max(s, 1) - 1 for s in steps)

    result = {
        "label": meta["label"],
        "run": os.path.basename(run_dir),
        "window_s": [round((t0 - ends[0]) / 1000, 1), round((t1 - ends[0]) / 1000, 1)],
        "seconds": round(secs, 1),
        "refresh_hz": round(1000 / period, 1),
        "fps": round(len(intervals) / secs, 1),
        "missed_pct": round(100 * missed / refreshes, 2),
        "interval_ms": {
            "median": round(statistics.median(intervals), 2),
            "p95": round(quantile(intervals, 0.95), 2),
            "p99": round(quantile(intervals, 0.99), 2),
            "max": round(max(intervals), 1),
        },
    }

    offset = meta["wall_minus_mono"]
    wall0, wall1 = t0 / 1000 + offset, t1 / 1000 + offset
    wivrn = os.path.join(run_dir, "wivrn.log")
    if os.path.exists(wivrn):
        late, drops = 0, 0
        with open(wivrn, errors="replace") as handle:
            for line in handle:
                m = LATE_RE.match(line)
                if m:
                    when = datetime.datetime.fromisoformat(m.group(1)).timestamp()
                    late += wall0 <= when <= wall1
                    continue
                m = DROP_RE.search(line)
                if m:
                    drops += t0 <= float(m.group(1)) <= t1
        result["wivrn_late"] = late
        result["wivrn_dropped"] = drops

    gpu = os.path.join(run_dir, "gpu.csv")
    if os.path.exists(gpu):
        rows = []
        with open(gpu) as handle:
            for line in handle:
                cols = [c.strip() for c in line.split(",")]
                if len(cols) != len(GPU_FIELDS):
                    continue
                when = datetime.datetime.strptime(cols[0], "%Y/%m/%d %H:%M:%S.%f").timestamp()
                if wall0 <= when <= wall1:
                    rows.append(cols)
        if rows:
            result["gpu"] = {
                "util_median": statistics.median(float(r[1]) for r in rows),
                "vram_max_mib": max(float(r[2]) for r in rows),
                "clock_median_mhz": statistics.median(float(r[3]) for r in rows),
                "power_median_w": round(statistics.median(float(r[4]) for r in rows), 1),
                "temp_max_c": max(float(r[5]) for r in rows),
                # Bit 0 is plain idle; anything else is a power, thermal or sync slowdown.
                "throttled_samples": sum(1 for r in rows if int(r[6], 16) & ~1),
                "samples": len(rows),
            }

    with open(os.path.join(run_dir, "result.json"), "w") as handle:
        json.dump(result, handle, indent=2)
    return result


def print_result(r):
    i = r["interval_ms"]
    print(f"\n{r['run']}")
    print(f"  scored {r['seconds']} s (t={r['window_s'][0]}-{r['window_s'][1]} s) at {r['refresh_hz']} Hz")
    print(f"  missed refreshes: {r['missed_pct']}%   fps: {r['fps']}")
    print(f"  frame interval ms: median {i['median']}  p95 {i['p95']}  p99 {i['p99']}  max {i['max']}")
    if "wivrn_late" in r:
        print(f"  WiVRn late frames: {r['wivrn_late']}   dropped: {r['wivrn_dropped']}")
    if "gpu" in r:
        g = r["gpu"]
        print(f"  GPU: util {g['util_median']}%  VRAM max {g['vram_max_mib']:.0f} MiB  "
              f"clock {g['clock_median_mhz']:.0f} MHz  throttled {g['throttled_samples']}/{g['samples']} samples")


def run_dirs(names):
    if names:
        return [os.path.join(RUNS, n) for n in names]
    return sorted(glob.glob(os.path.join(RUNS, "*")))


def cmd_analyze(args):
    for run_dir in run_dirs([args.run]):
        print_result(analyze(run_dir, args.window))


def cmd_compare(args):
    dirs = [d for d in run_dirs(args.runs) if os.path.exists(os.path.join(d, "result.json"))]
    if not dirs:
        sys.exit("no scored runs yet")
    head = f"{'run':<34} {'missed%':>8} {'fps':>6} {'p95ms':>6} {'p99ms':>6} {'late':>6} {'gpu%':>5} {'vramMiB':>8}"
    print(head)
    print("-" * len(head))
    base = None
    for d in dirs:
        with open(os.path.join(d, "result.json")) as handle:
            r = json.load(handle)
        g = r.get("gpu", {})
        print(f"{r['run'][:34]:<34} {r['missed_pct']:>8} {r['fps']:>6} {r['interval_ms']['p95']:>6} "
              f"{r['interval_ms']['p99']:>6} {r.get('wivrn_late', '-'):>6} {g.get('util_median', '-'):>5} "
              f"{g.get('vram_max_mib', 0):>8.0f}")
        opts = option_lines(os.path.join(d, "options.lua"))
        if base is not None:
            for k in sorted(set(base) | set(opts)):
                if base.get(k) != opts.get(k):
                    print(f"{'':<4}{k}: {base.get(k, '-')} -> {opts.get(k, '-')}")
        base = opts


def main():
    parser = argparse.ArgumentParser(prog="dcs-bench", description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("profile", help="save, switch and compare options.lua profiles")
    p.add_argument("action", choices=["list", "save", "use", "diff"])
    p.add_argument("name", nargs="?")
    p.add_argument("other", nargs="?", help="for diff: second profile (default: current options.lua)")
    p.set_defaults(func=cmd_profile)

    p = sub.add_parser("run", help="launch DCS and record a scored run")
    p.add_argument("label", help="short name for this run, e.g. water-medium")
    p.add_argument("--proton", default=os.environ.get("DCS_BENCH_PROTON", "GE-Proton"),
                   help="PROTONPATH for umu: GE-Proton (latest) or a full path (default: $DCS_BENCH_PROTON or GE-Proton)")
    p.set_defaults(func=cmd_run)

    p = sub.add_parser("analyze", help="re-score a run, optionally over a chosen window")
    p.add_argument("run", help="run directory name under " + RUNS)
    p.add_argument("--window", help="START:END seconds from the first frame")
    p.set_defaults(func=cmd_analyze)

    p = sub.add_parser("compare", help="table of scored runs, with each run's settings changes")
    p.add_argument("runs", nargs="*", help="run directory names (default: all, oldest first)")
    p.set_defaults(func=cmd_compare)

    args = parser.parse_args()
    if args.cmd == "profile" and args.action != "list" and not args.name:
        parser.error("profile save/use/diff need a name")
    args.func(args)


if __name__ == "__main__":
    main()
