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


def run(*cmd, check=False):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if check and r.returncode:
        raise RuntimeError(f"{' '.join(cmd)}: {r.stderr.strip()}")
    return r


def simctl(*args, check=False):
    return run("xcrun", "simctl", *args, check=check)


def pick_device(wanted):
    devices = json.loads(simctl("list", "devices", "available", "-j", check=True).stdout)["devices"]
    phones = [d for rt, ds in devices.items() if "iOS" in rt for d in ds if d["name"].startswith("iPhone")]
    for name in wanted:
        hits = [d for d in phones if d["name"] == name]
        if hits:
            return hits[-1]
    return phones[-1]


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
        simctl("bootstatus", udid, "-b")
        simctl("status_bar", udid, "override", "--time", "9:41", "--batteryState", "charged", "--batteryLevel", "100",
               "--cellularBars", "4", "--wifiBars", "3")
        simctl("ui", udid, "appearance", p["appearance"])
        simctl("ui", udid, "content_size", p["textSize"])
        lat, lon = p["location"]
        simctl("location", udid, "set", f"{lat},{lon}")
        simctl("install", udid, app, check=True)
        simctl("privacy", udid, "grant", "location", BUNDLE_ID)
        folder = out / p["id"]
        folder.mkdir(exist_ok=True)
        report += [f"## {p['name']}", "",
                   f"{dev['name']} · {p['language']} ({p['locale']}) · {p['appearance']} · text {p['textSize']}", ""]
        for i, scene in enumerate(p["scenes"], 1):
            shot = folder / f"{i:02d}-{scene['name']}.png"
            args = ["-AppleLanguages", f"({p['language']})", "-AppleLocale", p["locale"], *p["settings"], *scene["args"]]
            # A slow Mac may photograph the app before it has drawn anything: an all but empty picture is a small file
            # (about 80 KB; real scenes are over 100 KB), so it's taken again with a longer wait.
            for wait in (9, 25, 45):
                simctl("launch", udid, BUNDLE_ID, *args, check=True)
                time.sleep(wait)
                simctl("io", udid, "screenshot", str(shot), check=True)
                simctl("terminate", udid, BUNDLE_ID)
                if shot.stat().st_size > 95_000:
                    break
                print(f"   {shot.name}: blank after {wait} s", flush=True)
            else:
                report.append(f"- **{scene['name']}: still blank after three tries**")
            report.append(f"- {scene['name']}: `{shot.relative_to(out)}`")
            print(f"   {shot.name}", flush=True)
        report.append("")
        simctl("shutdown", udid)
    (out / "README.md").write_text("\n".join(report) + "\n")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
