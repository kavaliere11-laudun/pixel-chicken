#!/usr/bin/env python3
"""Runs every persona in QA/personas.json on the iPhone simulator and photographs each scene.

Used by .github/workflows/qa.yml on GitHub's Mac:  python3 QA/run_personas.py <PixelChicken.app> <output folder>
Each persona gets a freshly erased simulator set up like their phone (device, language, light or dark, text size,
location), so nothing one persona did leaks into the next."""
import json
import pathlib
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUNDLE_ID = "com.audreybellegarde.pixelchicken"


def run(*cmd, check=False, timeout=None):
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if check and r.returncode:
        raise RuntimeError(f"{' '.join(cmd)}: {r.stderr.strip()}")
    return r


def simctl(*args, check=False, timeout=600):
    return run("xcrun", "simctl", *args, check=check, timeout=timeout)


def pick_device(wanted):
    devices = json.loads(simctl("list", "devices", "available", "-j", check=True).stdout)["devices"]
    phones = [d for rt, ds in devices.items() if "iOS" in rt for d in ds if d["name"].startswith("iPhone")]
    for name in wanted:
        hits = [d for d in phones if d["name"] == name]
        if hits:
            return hits[-1]
    return phones[-1]


def prepare(p, udid):
    """The simulator set up like this persona's phone (again after each start: the status bar and location don't last)."""
    simctl("bootstatus", udid, "-b", timeout=1200)
    simctl("status_bar", udid, "override", "--time", "9:41", "--batteryState", "charged", "--batteryLevel", "100",
           "--cellularBars", "4", "--wifiBars", "3")
    simctl("ui", udid, "appearance", p["appearance"])
    simctl("ui", udid, "content_size", p["textSize"])
    lat, lon = p["location"]
    simctl("location", udid, "set", f"{lat},{lon}")


def photograph(p, udid, scene, args, shot, report):
    """One scene. An all but empty picture is a small file (about 80 KB; real scenes are over 100 KB): then what the app
    is doing is written down (so a real hang can't pass for a slow Mac) and it's taken again with a longer wait. If the
    simulator itself stops answering, it's restarted."""
    for wait in (20, 35, 50, 60):
        try:
            launched = simctl("launch", udid, BUNDLE_ID, *args, check=True, timeout=180).stdout
            time.sleep(wait)
            simctl("io", udid, "screenshot", str(shot), check=True, timeout=90)
            blank = shot.stat().st_size <= 95_000
            if blank:
                pid = launched.strip().split()[-1]
                print(f"   {shot.name}: blank after {wait} s; app: "
                      + run("ps", "-o", "stat=,%cpu=,time=", "-p", pid).stdout.strip(), flush=True)
                run("sample", pid, "3", "-file", str(shot.with_suffix(f".{wait}s.sample.txt")), timeout=120)
                report.append(f"- {scene['name']}: blank after {wait} s, taken again")
            simctl("terminate", udid, BUNDLE_ID, timeout=90)
            if not blank:
                return
        except subprocess.TimeoutExpired as e:
            print(f"   {shot.name}: the simulator stopped answering ({' '.join(map(str, e.cmd[2:4]))}); restarting it", flush=True)
            report.append(f"- {scene['name']}: the simulator stopped answering and was restarted")
            run("killall", "-9", "com.apple.CoreSimulator.CoreSimulatorService")
            time.sleep(5)
            simctl("shutdown", udid)
            simctl("boot", udid)
            prepare(p, udid)
    report.append(f"- **{scene['name']}: NOT PHOTOGRAPHED**")


def main(app, out):
    out = pathlib.Path(out)
    out.mkdir(parents=True, exist_ok=True)
    personas = json.loads((ROOT / "QA/personas.json").read_text())["personas"]
    only = set(filter(None, (sys.argv[3] if len(sys.argv) > 3 else "").split(",")))
    report = ["# Pixel Chicken: persona QA pictures", ""]
    for p in personas:
        if only and p["id"] not in only:
            continue
        dev = pick_device(p["device"])
        udid = dev["udid"]
        print(f"== {p['name']} on {dev['name']}", flush=True)
        simctl("shutdown", udid)
        simctl("erase", udid)
        simctl("boot", udid, check=True)
        prepare(p, udid)
        simctl("install", udid, app, check=True)
        simctl("privacy", udid, "grant", "location", BUNDLE_ID)
        folder = out / p["id"]
        folder.mkdir(exist_ok=True)
        report += [f"## {p['name']}", "",
                   f"{dev['name']} · {p['language']} ({p['locale']}) · {p['appearance']} · text {p['textSize']}", ""]
        for i, scene in enumerate(p["scenes"], 1):
            shot = folder / f"{i:02d}-{scene['name']}.png"
            args = ["-AppleLanguages", f"({p['language']})", "-AppleLocale", p["locale"], *p["settings"], *scene["args"]]
            photograph(p, udid, scene, args, shot, report)
            report.append(f"- {scene['name']}: `{shot.relative_to(out)}`")
            print(f"   {shot.name}", flush=True)
        report.append("")
        simctl("shutdown", udid)
    (out / "README.md").write_text("\n".join(report) + "\n")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
