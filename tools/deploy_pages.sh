#!/usr/bin/env bash
# (선택) 웹 빌드를 만들어 이 저장소의 gh-pages 브랜치로 배포한다.
# 사용 전에 GitHub에 저장소를 만들고 `git remote add origin <URL>`을 설정해야 한다.
# 배포 주소: https://wbmaker2.github.io/lab-detectives/ (2026-12-18 배포 완료 — docs/final-evidence.md 참고)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ROOT/tools/build_web.py"

REMOTE="$(git -C "$ROOT" remote get-url origin)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cp -R "$ROOT/build/web/." "$TMP/"
touch "$TMP/.nojekyll"

cd "$TMP"
git init -b gh-pages >/dev/null
git add .
git -c user.name="WBmaker2" -c user.email="wbmaker2@users.noreply.github.com" \
    commit -m "Deploy lab-detectives" >/dev/null
git remote add origin "$REMOTE"
git push --force origin gh-pages

echo "Deployed. GitHub Pages URL을 저장소 Settings → Pages에서 확인하세요."
