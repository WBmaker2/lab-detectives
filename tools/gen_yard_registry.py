#!/usr/bin/env python3
"""Generate YARD evidence-definition resources + registry from data/cases.json.

YARD 레지스트리(증거 표)를 cases.json과 항상 같게 유지하기 위한 미러 생성기.
- data/yard_registries/evidence_defs/<id>.tres  (EvidenceDef Resource)
- data/yard_registries/evidence_registry.tres    (YARD Registry: string id ↔ uid)

Run: python3 tools/gen_yard_registry.py   (프로젝트 --import 후: 스크립트 .uid 필요)
"""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = ROOT / "data" / "cases.json"
OUT_DIR = ROOT / "data" / "yard_registries"
DEFS_DIR = OUT_DIR / "evidence_defs"
ALPHABET = "0123456789abcdefghijklmnopqrstuv"


def make_uid(key: str) -> str:
    digest = hashlib.sha1(("lab-detectives:" + key).encode("utf-8")).digest()
    value = int.from_bytes(digest[:8], "big")
    chars = []
    for _ in range(13):
        chars.append(ALPHABET[value & 31])
        value >>= 5
    return "uid://" + "".join(chars)


def gd_str(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def read_uid(script_rel: str) -> str:
    uid_file = ROOT / (script_rel + ".uid")
    if not uid_file.exists():
        raise SystemExit(f"missing {uid_file} — run Godot --import first")
    return uid_file.read_text(encoding="utf-8").strip()


def main() -> None:
    data = json.loads(CASES.read_text(encoding="utf-8"))
    ev_script_uid = read_uid("scripts/evidence_def.gd")
    reg_script_uid = read_uid("addons/yard/registry.gd")
    DEFS_DIR.mkdir(parents=True, exist_ok=True)
    for old in DEFS_DIR.glob("*.tres"):
        old.unlink()

    ids: list[tuple[str, str]] = []
    seen: set[str] = set()
    for case in data["cases"]:
        for ev in case["evidence"]:
            eid = ev["id"]
            if eid in seen:
                continue
            seen.add(eid)
            uid = make_uid("evidence:" + eid)
            ids.append((eid, uid))
            tres = f"""[gd_resource type="Resource" script_class="EvidenceDef" load_steps=2 format=3 uid="{uid}"]

[ext_resource type="Script" uid="{ev_script_uid}" path="res://scripts/evidence_def.gd" id="1_def"]

[resource]
script = ExtResource("1_def")
id = {gd_str(eid)}
title = {gd_str(ev["title"])}
kind = {gd_str(ev["kind"])}
icon = {gd_str(ev.get("icon", ""))}
body_md = {gd_str(ev["body_md"])}
hint = {gd_str(ev.get("hint", ""))}
"""
            (DEFS_DIR / f"{eid}.tres").write_text(tres, encoding="utf-8")

    reg_uid = make_uid("registry:evidence")
    lines = []
    lines.append(f'[gd_resource type="Resource" script_class="Registry" load_steps=2 format=3 uid="{reg_uid}"]')
    lines.append("")
    lines.append(f'[ext_resource type="Script" uid="{reg_script_uid}" path="res://addons/yard/registry.gd" id="1_reg"]')
    lines.append("")
    lines.append("[resource]")
    lines.append('script = ExtResource("1_reg")')
    lines.append("_version = 2")
    lines.append("_class_restriction = &\"EvidenceDef\"")
    lines.append("_scan_auto = false")
    lines.append("_scan_rulesets = Array[Dictionary]([])")
    uid_to_id = ", ".join(f'&"{uid}": &"{eid}"' for eid, uid in ids)
    id_to_uid = ", ".join(f'&"{eid}": &"{uid}"' for eid, uid in ids)
    lines.append("_uids_to_string_ids = Dictionary[StringName, StringName]({" + uid_to_id + "})")
    lines.append("_string_ids_to_uids = Dictionary[StringName, StringName]({" + id_to_uid + "})")
    lines.append("_property_index = {}")
    lines.append("")
    (OUT_DIR / "evidence_registry.tres").write_text("\n".join(lines), encoding="utf-8")
    print(f"wrote {len(ids)} evidence defs + evidence_registry.tres (registry {reg_uid})")


if __name__ == "__main__":
    main()
