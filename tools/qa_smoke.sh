#!/bin/bash
# ego-browser 웹 스모크 테스트: 타이틀 → 사건 선택 → 사건 1 브리핑 대화 화면을 캡처한다.
# 사용법: bash tools/qa_smoke.sh [URL]
#   URL 기본값: http://127.0.0.1:8766/  (build/web 에서 python3 -m http.server 8766 --bind 127.0.0.1 실행 후)
#   ※ 8765 포트는 이전 프로젝트(fraction-beat)의 서비스 워커가 남아 있을 수 있어 8766을 기본으로 쓴다.
# 사전 조건: ego-browser(ego lite) 설치. Playwright/Chromium headless 대신 ego-browser를 사용한다.
set -euo pipefail

URL="${1:-http://127.0.0.1:8766/}"
STAMP="$(date +%s)"
OUT_DIR="${QA_OUT_DIR:-/tmp}"
SPACE="lab-detectives smoke ${STAMP}"
TITLE_SHOT="${OUT_DIR}/ld_qa_title_${STAMP}.png"
SELECT_SHOT="${OUT_DIR}/ld_qa_select_${STAMP}.png"
BRIEF_SHOT="${OUT_DIR}/ld_qa_brief_${STAMP}.png"

if ! command -v ego-browser >/dev/null 2>&1; then
  echo "ego-browser가 없습니다. ego-browser 스킬의 references/install.md를 참고해 설치하세요." >&2
  exit 1
fi
if [ -z "${QA_SKIP_SKILL:-}" ]; then
  ego-browser skill >/dev/null 2>&1 || true
fi

SCRIPT=$(cat <<'EOF'
const sleep = (ms) => new Promise(r => setTimeout(r, ms));
const task = await createTaskSpace("__SPACE__");
const page = task.page("p1");
await page.cdp("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
await page.goto("__URL__?qa=__STAMP__");
await page.waitForSelector("canvas", { timeout: 30000 });
await sleep(4500);
await page.screenshot({ path: "__TITLE_SHOT__" });
await page.mouse.click(220, 420, { label: "start button" });
await sleep(1800);
await page.screenshot({ path: "__SELECT_SHOT__" });
await page.mouse.click(222, 629, { label: "case 1 start (first unlocked card)" });
await sleep(3800);
await page.screenshot({ path: "__BRIEF_SHOT__" });
await task.finish({ keep: [] });
console.log("QA screenshots:", "__TITLE_SHOT__", "__SELECT_SHOT__", "__BRIEF_SHOT__");
EOF
)
SCRIPT="${SCRIPT//__SPACE__/$SPACE}"
SCRIPT="${SCRIPT//__URL__/$URL}"
SCRIPT="${SCRIPT//__STAMP__/$STAMP}"
SCRIPT="${SCRIPT//__TITLE_SHOT__/$TITLE_SHOT}"
SCRIPT="${SCRIPT//__SELECT_SHOT__/$SELECT_SHOT}"
SCRIPT="${SCRIPT//__BRIEF_SHOT__/$BRIEF_SHOT}"

printf '%s\n' "$SCRIPT" | ego-browser nodejs
