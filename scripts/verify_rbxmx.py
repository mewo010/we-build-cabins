#!/usr/bin/env python3
"""Validate the generated .rbxmx files: well-formed XML, scripts in the right services."""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
failures = 0


def check(cond, msg):
    global failures
    if not cond:
        failures += 1
        print(f"FAIL: {msg}")


def prop(item, tag, name):
    node = item.find(f"Properties/{tag}[@name='{name}']")
    return None if node is None else (node.text or "")


def find_script(parent, name):
    for item in parent.findall("Item"):
        if prop(item, "string", "Name") == name:
            return item
    return None


def validate_game():
    path = ROOT / "install/WeBuildCabins.rbxmx"
    try:
        root = ET.parse(path).getroot()
    except Exception as exc:  # noqa: BLE001
        check(False, f"{path.name} is not valid XML: {exc}")
        return
    check(root.tag == "roblox", "root tag is roblox")
    services = {item.get("class"): item for item in root.findall("Item")}
    for svc in ("ReplicatedStorage", "ServerScriptService", "StarterPlayer", "StarterGui"):
        check(svc in services, f"service present: {svc}")

    rs = services.get("ReplicatedStorage")
    if rs is not None:
        shared = find_script(rs, "Shared")
        check(shared is not None and shared.get("class") == "Folder", "Shared folder in ReplicatedStorage")
        if shared is not None:
            for name in ("Config", "UI"):
                item = find_script(shared, name)
                check(item is not None and item.get("class") == "ModuleScript", f"{name} ModuleScript in Shared")
                if item is not None:
                    check(len(prop(item, "ProtectedString", "Source") or "") > 100, f"{name} has source")

    sss = services.get("ServerScriptService")
    if sss is not None:
        for name, cls in (("Bootstrap", "Script"), ("MapBuilder", "ModuleScript"), ("CabinModel", "ModuleScript"), ("GameService", "ModuleScript")):
            item = find_script(sss, name)
            check(item is not None and item.get("class") == cls, f"{name} is a {cls} in ServerScriptService")
            if item is not None:
                check(len(prop(item, "ProtectedString", "Source") or "") > 100, f"{name} has source")

    sp = services.get("StarterPlayer")
    if sp is not None:
        sps = find_script(sp, "StarterPlayerScripts")
        check(sps is not None and sps.get("class") == "StarterPlayerScripts", "StarterPlayerScripts in StarterPlayer")
        if sps is not None:
            item = find_script(sps, "ClientMain")
            check(item is not None and item.get("class") == "LocalScript", "ClientMain is a LocalScript in StarterPlayerScripts")
            if item is not None:
                check(len(prop(item, "ProtectedString", "Source") or "") > 100, "ClientMain has source")

    sg = services.get("StarterGui")
    if sg is not None:
        item = find_script(sg, "MainMenu")
        check(item is not None and item.get("class") == "LocalScript", "MainMenu is a LocalScript in StarterGui")
        if item is not None:
            check(len(prop(item, "ProtectedString", "Source") or "") > 100, "MainMenu has source")

    scripts = [i for i in root.iter("Item") if i.get("class") in ("Script", "LocalScript", "ModuleScript")]
    check(len(scripts) == 8, f"game rbxmx has 8 scripts (got {len(scripts)})")
    print(f"OK   install/WeBuildCabins.rbxmx: {len(scripts)} scripts in 4 services")


def validate_plugin():
    path = ROOT / "plugin/WeBuildCabinsInstaller.rbxmx"
    try:
        root = ET.parse(path).getroot()
    except Exception as exc:  # noqa: BLE001
        check(False, f"{path.name} is not valid XML: {exc}")
        return
    items = root.findall("Item")
    check(len(items) == 1, "plugin rbxmx has one top-level item")
    if items:
        item = items[0]
        check(item.get("class") == "Script", "plugin item is a Script")
        check(prop(item, "string", "Name") == "WeBuildCabinsInstaller", "plugin script name")
        source = prop(item, "ProtectedString", "Source") or ""
        check(len(source) > 1000, "plugin script has source")
        check("plugin:CreateToolbar" in source, "plugin source creates a toolbar")
        check("Install / Update We Build Cabins" in source, "plugin source has the button label")
        check("EMBEDDED_FILES" in source and "EMBEDDED_SOURCES" in source, "plugin source has the embedded fallback")
    print("OK   plugin/WeBuildCabinsInstaller.rbxmx: 1 Script")


validate_game()
validate_plugin()
if failures:
    print(f"\n{failures} failure(s).")
    sys.exit(1)
print("\nAll rbxmx checks passed.")
