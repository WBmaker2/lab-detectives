#!/usr/bin/env python3
"""Build the Web version of Lab Detectives (Godot 4.8, WebGL2 / no threads).

Steps:
  1. Copy runtime files to build/release-src (no editor tools, tests, tools, docs, caches, YARD mirror).
  2. Strip editor-only settings (editor_plugins, MCP game helper autoload) from project.godot.
  3. Subset Noto Sans KR to the glyphs actually used by scripts/scenes/data/dialogues.
  4. Prune editor-only addon assets (icons, fonts, panel scenes) and unused PulseLite sounds.
  5. Run headless Web export (thread support off) into build/web.
  6. Add .nojekyll, font license, Korean HTML lang and print a size report.

Run: python3 tools/build_web.py
(Adapted from the prior fraction-gems / fractional-spire / fraction-beat build_web.py.)
"""

from __future__ import annotations

import gzip
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
RELEASE = BUILD / "release-src"
WEB_OUT = BUILD / "web"
GODOT = Path(os.environ.get("GODOT_BIN", "/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot"))
UVX = Path(os.environ.get("UVX_BIN", "/Users/kimhongnyeon/.local/bin/uvx"))
FONT_SOURCE = ROOT / "assets" / "fonts" / "NotoSansKR-Regular.ttf"
GLYPHS = BUILD / "glyphs.txt"

ROOT_IGNORE = {
    ".godot", "build", "docs", "_ref", "tools", "tests", ".git", ".github", ".DS_Store",
    "_editor.log", "_editor_pid", "README.md", "CHANGELOG.md", "CREDITS.md",
}
# 에디터 전용·개발 도구 애드온은 웹 빌드에서 제외 (godot_ai: MCP 브리지, yard: 증거 정의 표 미러)
ADDON_IGNORE = {"godot_ai", "yard"}
# 런타임에 쓰지 않는 파일·폴더 (YARD 미러, 개발 보조 스크립트)
EXCLUDE_REL = {
    "data/yard_registries",
    "scripts/yard_bridge.gd", "scripts/yard_bridge.gd.uid",
    "scripts/evidence_def.gd", "scripts/evidence_def.gd.uid",
}
# 삭제해도 런타임에 영향 없는 애드온 내부 폴더 (에디터 패널·예제·C# 변형)
ADDON_DIR_PRUNES = [
    "addons/phantom_camera/panel",
    "addons/phantom_camera/assets",
    "addons/phantom_camera/fonts",
    "addons/phantom_camera/icons",
    "addons/phantom_camera/themes",
    "addons/phantom_camera/inspector",
    "addons/godot_state_charts/csharp",
    "addons/markdownlabel/assets",
]
ADDON_ASSET_SUFFIXES = {".svg", ".png", ".jpg", ".jpeg", ".webp", ".ttf", ".otf"}
# PulseLite UI SFX 중 실제로 쓰는 이벤트의 추천 파일만 남긴다 (CC BY 4.0 출처는 크레딧에 표시).
PULSE_KEEP = {
    "click/click_03.wav", "hover/hover_01.wav", "toggle/toggle_01.wav",
    "error/error_01.wav", "notify/notify_02.wav", "whoosh/whoosh_06.wav", "coin/coin_01.wav",
    "reward/reward_05.wav", "level_up/level_up_01.wav",
    "confirm/confirm_05.wav", "confirm/confirm_06.wav",
}


def run(cmd: list[str], timeout: int = 300) -> None:
    print("$", " ".join(str(c) for c in cmd))
    result = subprocess.run(cmd, timeout=timeout, text=True, capture_output=True)
    if result.stdout.strip():
        print(result.stdout.strip()[-2000:])
    if result.stderr.strip():
        print(result.stderr.strip()[-2000:])
    if result.returncode != 0:
        raise SystemExit(f"command failed ({result.returncode}): {cmd[0]}")


def exclude_from_copy(src: str, names: list[str]) -> set[str]:
    src_path = Path(src)
    rel = src_path.resolve().relative_to(ROOT).as_posix()
    ignored: set[str] = set()
    for n in names:
        if n in {".DS_Store"}:
            ignored.add(n)
            continue
        rel_child = n if rel == "." else f"{rel}/{n}"
        if rel == "." and n in ROOT_IGNORE:
            ignored.add(n)
        elif rel == "addons" and n in ADDON_IGNORE:
            ignored.add(n)
        elif rel_child in EXCLUDE_REL:
            ignored.add(n)
    return ignored


def collect_glyphs() -> str:
    chars: set[str] = {chr(c) for c in range(0x20, 0x7F)}
    chars.update("★☆●○✓✔✕✖×·—…“”‘’（）[]{}<>→←↑↓▸※©°±•◆◇♥♡▶◀「」『』")
    exts = {".gd", ".tscn", ".tres", ".godot", ".cfg", ".json", ".dialogue"}
    for base in (ROOT / "scripts", ROOT / "scenes", ROOT / "data", ROOT / "dialogues"):
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if path.is_file() and path.suffix in exts:
                chars.update(path.read_text(encoding="utf-8", errors="ignore"))
    chars.update((ROOT / "project.godot").read_text(encoding="utf-8", errors="ignore"))
    chars.update("".join(str(i) for i in range(10)))
    return "".join(sorted(c for c in chars if ord(c) >= 0x20 and c not in "\r\n"))


def subset_font(release: Path) -> None:
    if not FONT_SOURCE.exists():
        raise SystemExit(f"font not found: {FONT_SOURCE}")
    GLYPHS.write_text(collect_glyphs(), encoding="utf-8")
    print(f"font subset glyphs: {len(GLYPHS.read_text(encoding='utf-8'))}")
    target = release / "assets" / "fonts" / "NotoSansKR-Regular.ttf"
    target.parent.mkdir(parents=True, exist_ok=True)
    subset_args = [
        str(FONT_SOURCE),
        f"--text-file={GLYPHS}",
        f"--output-file={target}",
        "--layout-features=*",
        "--no-hinting",
    ]
    uvx = str(UVX) if UVX.exists() else shutil.which("uvx")
    pyftsubset = shutil.which("pyftsubset")
    if uvx:
        cmd = [uvx, "--from", "fonttools==4.55.0", "pyftsubset", *subset_args]
    elif pyftsubset:
        cmd = [pyftsubset, *subset_args]
    else:
        raise SystemExit("uvx 또는 pyftsubset(fonttools)이 필요합니다")
    run(cmd, timeout=240)


def prune_pulse_lite(release: Path) -> None:
    sounds_dir = release / "addons" / "pulselite_ui" / "sounds"
    if not sounds_dir.exists():
        return
    removed = 0
    for wav in list(sounds_dir.rglob("*.wav")):
        rel = wav.relative_to(sounds_dir).as_posix()
        if rel not in PULSE_KEEP:
            wav.unlink()
            removed += 1
    for d in sorted([d for d in sounds_dir.rglob("*") if d.is_dir()], key=lambda p: len(p.parts), reverse=True):
        try:
            d.rmdir()
        except OSError:
            pass
    print(f"pruned PulseLite UI sounds: removed {removed} unused wav files")


def prune_addons(release: Path) -> None:
    removed_files = 0
    for rel in ADDON_DIR_PRUNES:
        d = release / rel
        if d.exists():
            shutil.rmtree(d)
    addons_dir = release / "addons"
    for addon in sorted(p for p in addons_dir.iterdir() if p.is_dir()):
        if addon.name in ("StyleboxFancy", "godot_state_charts", "dialogue_manager"):
            continue  # @icon·inspector·에디터 UI 자산을 스크립트가 직접 참조함 (임포트 플러그인도 사용)
        for f in list(addon.rglob("*")):
            if f.is_file() and f.suffix.lower() in ADDON_ASSET_SUFFIXES:
                f.unlink()
                removed_files += 1
        # 삭제된 자산을 가리키던 .import 파일 정리
        for f in list(addon.rglob("*.import")):
            src = f.with_suffix("")
            if not src.exists():
                f.unlink()
    print(f"pruned addon assets: {removed_files} files + {len(ADDON_DIR_PRUNES)} folders")


def strip_editor_only_settings(path: Path) -> None:
    """내보내기용 project.godot: MCP 헬퍼 오토로드 제거, 에디터 플러그인은 Dialogue Manager만 남긴다.
    (Dialogue Manager의 .dialogue 임포터가 --import·export 단계에서 필요하다. 나머지 플러그인은 런타임과 무관.)"""
    out: list[str] = []
    in_plugins = False
    for line in path.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped == "[editor_plugins]":
            in_plugins = True
            out.append(line)
            continue
        if stripped.startswith("[") and stripped.endswith("]"):
            in_plugins = False
        if in_plugins:
            if stripped.startswith("enabled="):
                out.append('enabled=PackedStringArray("res://addons/dialogue_manager/plugin.cfg")')
            continue
        if stripped.startswith("_mcp_game_helper="):
            continue
        out.append(line)
    path.write_text("\n".join(out).rstrip() + "\n", encoding="utf-8")


def main() -> None:
    if not GODOT.exists():
        raise SystemExit(f"Godot not found: {GODOT}")
    BUILD.mkdir(parents=True, exist_ok=True)
    (BUILD / ".gdignore").touch()
    for path in (RELEASE, WEB_OUT):
        if path.exists():
            shutil.rmtree(path)

    shutil.copytree(ROOT, RELEASE, ignore=exclude_from_copy)
    shutil.copy2(ROOT / "export_presets.cfg", RELEASE / "export_presets.cfg")
    strip_editor_only_settings(RELEASE / "project.godot")
    prune_pulse_lite(RELEASE)
    prune_addons(RELEASE)
    subset_font(RELEASE)

    run([str(GODOT), "--headless", "--path", str(RELEASE), "--import"], timeout=300)
    run([str(GODOT), "--headless", "--path", str(RELEASE), "--import"], timeout=300)
    # Dialogue Manager 임포터가 .dialogue 리소스를 PCK에 넣도록 플러그인 설정을 유지한 채 export한다.
    # 에디터 전용 UI/예제는 export_presets.cfg의 exclude_filter로 PCK에서 뺀다.
    (RELEASE / "build" / "web").mkdir(parents=True, exist_ok=True)
    run([str(GODOT), "--headless", "--path", str(RELEASE), "--export-release", "Web", "build/web/index.html"], timeout=300)

    exported = RELEASE / "build" / "web"
    if not (exported / "index.html").exists():
        raise SystemExit("export finished without build/web/index.html")
    shutil.copytree(exported, WEB_OUT)
    (WEB_OUT / ".nojekyll").touch()
    shutil.copy2(ROOT / "assets" / "fonts" / "NotoSansKR-OFL.txt", WEB_OUT / "NotoSansKR-OFL.txt")
    index = WEB_OUT / "index.html"
    html = index.read_text(encoding="utf-8")
    html = html.replace('<html lang="en">', '<html lang="ko">')
    html = html.replace("<title>Godot</title>", "<title>과학 수사대: 사라진 용액</title>")
    index.write_text(html, encoding="utf-8")

    print("\nWeb build:")
    total = 0
    gzip_total = 0
    for path in sorted(WEB_OUT.iterdir()):
        if not path.is_file() or path.name.startswith("."):
            continue
        size = path.stat().st_size
        total += size
        gz = len(gzip.compress(path.read_bytes(), compresslevel=9)) if size > 50000 else 0
        gzip_total += gz
        extra = f"  gzip {gz / 1024 / 1024:5.2f} MB" if gz else ""
        print(f"  {path.name:32s} {size / 1024:9.1f} KB{extra}")
    print(f"  {'TOTAL':32s} {total / 1024 / 1024:9.2f} MB  gzip(50KB+) {gzip_total / 1024 / 1024:.2f} MB")


if __name__ == "__main__":
    try:
        main()
    except subprocess.TimeoutExpired as exc:
        print(f"timeout: {exc}", file=sys.stderr)
        raise SystemExit(1)
