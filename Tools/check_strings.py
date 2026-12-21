#!/usr/bin/env python3
"""Every text the app shows has a French version (Shared/Localizable.xcstrings), and no translation is left over.

Run on every push, on GitHub's Linux computer: `python3 Tools/check_strings.py`. Exit 1 lists what's missing."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
UI = re.compile(r'(?:Text|Label|Button|Link|Picker|Toggle|TextField|Section|GroupBox|navigationTitle|'
                r'configurationDisplayName|description|String\(localized:|LocalizedStringKey|perk\([^,]*,)\s*\(?\s*"((?:[^"\\]|\\.)+)"')
PERK_DETAIL = re.compile(r'perk\("[^"]*",\s*"[^"]*",\s*"((?:[^"\\]|\\.)+)"', re.S)   # the Coop Pass perks' second line
SKIP = {"0123", " Weather"}                      # test strip; Apple's own mark


def keys_in_code():
    found = set()
    for path in [*(p for p in ROOT.glob("App/*.swift") if p.name != "DebugLaunch.swift"), *ROOT.glob("Widget/*.swift"), *ROOT.glob("Shared/*.swift")]:
        src = path.read_text()
        for m in [*UI.finditer(src), *PERK_DETAIL.finditer(src)]:
            k = re.sub(r"\\\([^)]*\)+", "%@", m.group(1))      # "\(x)" → %@, as Xcode keys them
            if k in SKIP or re.fullmatch(r"[\W\d%@]*", k) or k.startswith("🐔") or k.startswith("🥚"):
                continue
            found.add(k)
    # the preview switches' labels (shown through LocalizedStringKey(rawValue))
    found |= {"Now", "Day", "Dusk", "Night", "Live"}
    found.add("Feed the chicken")   # the widget's App Intent title
    return found


def main():
    catalog = json.loads((ROOT / "Shared/Localizable.xcstrings").read_text())["strings"]
    have = {k for k, v in catalog.items() if v.get("localizations", {}).get("fr", {}).get("stringUnit", {}).get("value")}
    code = keys_in_code()
    missing = sorted(code - have)
    unused = sorted(set(catalog) - code)
    for k in missing:
        print(f"::error::No French for: {k}")
    for k in unused:
        print(f"::warning::French no longer used: {k}")
    print(f"{len(code)} texts in the app, {len(have)} in French, {len(missing)} missing.")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
