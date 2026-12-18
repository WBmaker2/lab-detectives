# 기술 설계 — 과학 수사대: 사라진 용액 (Lab Detectives)

> 대상: Godot 4.8 stable (GL Compatibility) / PC 웹 + 태블릿 가로 / GDScript
> 코어 신규 에셋: **Dialogue Manager** · **YARD** · **Godot State Charts** · **MarkdownLabel** · **Phantom Camera** · **ForgeJSONGD** · **Fancy StyleBoxes**
> 재사용: 세 선행 프로젝트(`godot/fraction-gems`, `opencode/fractional-spire`, `godot/fraction-beat`)의 `feel.gd`·`user_settings.gd`·`scene_transition.gd`·`orientation_guard.gd`·`ui_kit.gd`·`credits_panel.gd`·`tools/build_web.py`·`tests/*.gd` 패턴 + Saltmire Spark/Juice, GodotX Label Up, PulseLite UI Sounds, Universal Transition Shader, Settings Menu Lite, @icons, ChiptunePlayer, gdfxr, Typewriter blip
> 작성일: 2026-12-18 · 상태: 설계 완료, 구현 전

---

## 1. 기술 목표

| 항목 | 목표 |
| --- | --- |
| 엔진 | Godot 4.8 stable (`/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot`) |
| 렌더러 | GL Compatibility (WebGL2, 스레드 없음) |
| 해상도 | 기준 1280×720, stretch `canvas_items` + `expand`. 가로 전용(`OrientationGuard` 재사용) |
| 프레임 | 태블릿 웹 60fps 목표, 최소 30fps |
| 빌드 크기 | 원본 PCK 3MB 이하, gzip 전체 10.5MB 이하(wasm 약 9MB 포함) 목표 |
| 언어 | 한국어. Noto Sans KR 서브셋(`tools/build_web.py` 재사용) |
| 텍스트 | 증거 노트북은 **MarkdownLabel**, 대화는 **Dialogue Manager**, UI 문구는 Label |
| 저장 | `user://lab_detectives_save.json`(사건 기록·도감·해금; **ForgeJSONGD** 또는 순수 JSON) + `user://lab_detectives_prefs.cfg`(접근성) + `user://settings.cfg`(Settings Menu Lite) |
| 입력 | 마우스 클릭·드래그, 터치 탭·스크롤, 키보드 Tab/←→/Enter/Esc/H/1~4 |
| 네트워크 | 없음. 계정·광고·분석·외부 링크 없음 |
| 금지 기술 | C#/.NET, GDExtension, Forward+ 전용 효과(Lit·3D 컴포지터), 대용량 WAV/WAV 음악 번들 |

---

## 2. 프로젝트 구조 (목표)

```
lab-detectives/
├─ project.godot
├─ export_presets.cfg            # Web (threads off)
├─ README.md · CHANGELOG.md · CREDITS.md
├─ docs/                         # 설계·계획·기록 (이 폴더)
├─ addons/
│  ├─ dialogue_manager/            # Dialogue Manager (MIT, 4.6+) — 심문·브리핑·엔딩 대화
│  ├─ yard/                        # YARD (MIT, 4.4–4.8.x, AI 고지) — 증거/시험/단서 리소스 레지스트리
│  ├─ godot_state_charts/          # Godot State Charts (MIT, 4.0.4+) — 사건 흐름 상태 차트
│  ├─ markdown_label/              # MarkdownLabel (MIT, 4.2+) — 노트북 본문
│  ├─ phantom_camera/              # Phantom Camera (MIT, 4.4.1+) — 장소·핫스팟 포커스
│  ├─ forge_json_gd/               # ForgeJSONGD (MIT, 4.8+, AI 고지) — 세이브 직렬화
│  ├─ fancy_styleboxes/            # Fancy StyleBoxes (MIT, 4.4+) — 카드·패널
│  ├─ saltmire_spark/ · saltmire_juice/
│  ├─ godotx_label_up/ · pulselite_ui/ · settings_menu/
│  ├─ (선택) chiptune_player/ · gdfxr/ · (아이콘 SVG는 art/에 복사)
├─ art/
│  ├─ icons/                       # @icons에서 고른 SVG(증거·돋보기·설정·일시정지·힌트·잠금)
│  ├─ inputs/                      # Playful Inputs UI Kit 몇 장(선택)
│  └─ (배경·인물·실험 도구는 대부분 코드 벡터: backdrop.gd·lupe.gd·scene_art.gd)
├─ data/
│  ├─ cases.json                   # 사건 3개: 장소·핫스팟·증거·시험·조합·모순·지목·힌트·엔딩 대사 키
│  ├─ updates.json                 # 업데이트 내역
│  └─ yard_registries/ (선택)      # YARD 레지스트리 .tres(증거/시험/단서 편집용)
├─ dialogues/
│  ├─ case1_brief.dialogue · case1_*.dialogue …   # Dialogue Manager 대화 파일(용의자·브리핑·엔딩)
│  └─ common.dialogue
├─ sounds/                         # ChiptunePlayer BGM(수사·해결), gdfxr 효과음(클릭·반짝·거품·모순), dialogue_blip.ogg
├─ shaders/universal_transition.gdshader
├─ scenes/
│  ├─ main.tscn                    # 진입(타이틀) / 라우터
│  ├─ title.tscn                   # 타이틀(시작·사건 선택·증거 도감·설정·크레딧·업데이트 내역)
│  ├─ case_select.tscn             # 사건 3개 카드(제목·성질 영역·최고 별·잠금)
│  ├─ case.tscn                    # 수사 화면(장소·핫스팟·노트북·시험·용의자·지목·힌트·루페)
│  ├─ settings.tscn · credits.tscn
│  └─ overlays/                    # pause·result·accusation·evidence_modal·test_modal·contradiction_banner
├─ scripts/
│  ├─ case_rules.gd                # class_name CaseRules — 순수 함수: 조합/모순/지목 판정·별 계산·잠금/해금
│  ├─ case_db.gd                   # class_name CaseDB — cases.json 로더·검증(참조 무결성 포함)
│  ├─ case_flow.gd                 # 사건 상태(증거·시험·플래그·오답·현재 단계) — Godot State Charts 연동 또는 enum 폴백
│  ├─ case_controller.gd           # 수사 화면 컨트롤러(핫스팟·노트북·시험·심문·지목 입력)
│  ├─ notebook_view.gd             # MarkdownLabel 기반 증거 노트북·시험 기록·체크리스트
│  ├─ evidence_card.gd             # 증거 카드 그리기(코드 벡터·종류 배지·선택/조합 모션)
│  ├─ scene_view.gd · hotspot.gd · backdrop.gd · lupe.gd · suspect_view.gd
│  ├─ dialogue_bridge.gd           # Dialogue Manager 대화 파일 재생·타자기·블립 연결
│  ├─ test_runner.gd               # 시험 선택 UI·연출·결과 문장·증거 획득
│  ├─ accuse_panel.gd              # 지목 화면(범인·곳·증거 3장)
│  ├─ feel.gd                      # Spark·LabelUp·Juice·PulseLiteUI 유일 호출 지점
│  ├─ save_game.gd                 # class_name SaveGame — ForgeJSONGD 또는 JSON 저장·복원
│  ├─ user_settings.gd · scene_transition.gd · ui_kit.gd · pulse_ring.gd · orientation_guard.gd · credits_panel.gd · audio.gd
│  └─ (선택) high_contrast_overlay.gd · yard_bridge.gd
├─ tests/
│  ├─ test_case_rules.gd · test_case_db.gd · test_case_flow.gd · test_save_game.gd
│  └─ (선택) test_ui_regression.gd
├─ tools/build_web.py · deploy_pages.sh · qa_smoke.sh
└─ build/web/
```

---

## 3. 화면 흐름

```
title.tscn ──(시작)──▶ case_select.tscn ──(사건 카드)──▶ case.tscn
   │                        │                               │
   ├─ 증거 도감 모달          └─ 잠금 사건(앞 사건 ★1)         ├─ 브리핑 대화(Dialogue Manager) → 수사
   ├─ settings.tscn                                        ├─ 장소 탭/핫스팟 → 증거 카드(노트북)
   ├─ credits.tscn                                         ├─ 시험 패널 → 시험 연출·결과·증거
   └─ 업데이트 내역 모달                                    ├─ 노트북 → 카드 2장 조합 / 카드 1장 제시
                                                           ├─ 용의자 탭 → 심문 대화·증거 제시 → 모순 배너
                                                           ├─ 지목 패널 → 판정 → 오답 모순 / 정답 엔딩
                                                           ├─ 결과 오버레이 → 다시 하기 / 다음 사건 / 사건 선택
                                                           └─ 일시정지(Esc) → 계속·사건 다시 하기·설정·사건 선택
```

- `case.tscn` 하나를 `CaseDB.get_case(id)`로 재사용. 장소 전환은 Phantom Camera 이동 + `scene_transition.gd`(또는 배경 페이드) 조합.
- 브리핑·심문·엔딩은 `dialogue_bridge.gd`가 Dialogue Manager 대화 파일을 읽어 `DialogueLabel`류 타자기 표시.
- 결과·지목·모달은 CanvasLayer 오버레이로 두어 재시작·닫기가 2초 안에 끝나게 한다.

---

## 4. 데이터 모델

### 4.1 사건 데이터 (`data/cases.json`)

```json
{
  "version": 1,
  "cases": [
    {
      "id": "case-1",
      "title": "사라진 루비 용액",
      "subtitle": "용해도 · 요오드 · 자성 · 지시약 색",
      "summary": "과학실의 루비 지시약 500mL가 사라졌다.",
      "tests_limit": 3,
      "optimal_tests": 2,
      "locations": [
        {"id": "bench", "name": "실험대", "bg": "bench", "hotspots": [
          {"id": "h_powder", "name": "흰 가루", "pos": [420, 360], "gives": "e_powder_raw", "text": "정체 모를 흰 가루…"},
          {"id": "h_beaker_c", "name": "비커 C", "pos": [760, 380], "gives": "e_beaker_c", "text": "연한 초록빛 액체!"}
        ]},
        {"id": "cabinet", "name": "시약장", "bg": "cabinet", "hotspots": [
          {"id": "h_chart", "name": "지시약 색표", "pos": [300, 280], "gives": "e_color_chart", "text": "산성 빨강 · 중성 보라 · 염기성 초록"}
        ]}
      ],
      "evidence": [
        {"id": "e_powder_raw", "title": "정체 모를 흰 가루", "kind": "observation", "icon": "search",
         "body_md": "미세한 흰 가루.\n\n**시험으로 정체를 밝혀야 한다.**"},
        {"id": "e_color_chart", "title": "루비 지시약 색표", "kind": "rule", "icon": "flask",
         "body_md": "- 산성: 빨강\n- 중성: 보라\n- 염기성: 초록"},
        {"id": "e_powder_baking", "title": "현장 가루 = 베이킹소다", "kind": "test", "icon": "flask",
         "body_md": "식초를 넣자 **거품**이 부글부글.\n\n베이킹소다는 산과 만나 이산화탄소를 내요."}
      ],
      "tests": {
        "target_name": "현장 흰 가루",
        "options": [
          {"id": "iodine", "name": "요오드 반응", "icon": "drop",
           "result_md": "변화 없음 — 녹말이라면 **청람색**이어야 해요.", "unlocks": null,
           "fx": "iodine"},
          {"id": "vinegar", "name": "식초 넣기", "icon": "bubble",
           "result_md": "거품이 부글부글! **베이킹소다**만 식초와 만나 이산화탄소 거품을 내요.", "unlocks": "e_powder_baking",
           "fx": "fizz"}
        ]
      },
      "combinations": [
        {"a": "e_color_chart", "b": "e_beaker_c", "result": "e_green_indicator", "fx": "spark"}
      ],
      "contradictions": [
        {"suspect": "seoyeon", "evidence": "e_powder_baking", "requires_flags": [],
         "sets_flags": ["yeon_admitted_baking"], "unlock_evidence": null,
         "dialogue_id": "c1_seoyeon_admits"},
        {"suspect": "seoyeon", "evidence": "e_green_indicator", "requires_flags": ["yeon_admitted_baking"],
         "sets_flags": [], "unlock_evidence": "e_seoyeon_contradiction", "objection": true,
         "dialogue_id": "c1_seoyeon_objection"}
      ],
      "suspects": [
        {"id": "minjun", "name": "민준", "role": "요오드·녹말 담당", "dialogue_id": "c1_minjun", "default_dialogue_id": "c1_minjun_default"},
        {"id": "seoyeon", "name": "서연", "role": "쿠키 실험·베이킹소다 담당", "dialogue_id": "c1_seoyeon", "default_dialogue_id": "c1_seoyeon_default"},
        {"id": "doyoon", "name": "도윤", "role": "전자기·철 가루 담당", "dialogue_id": "c1_doyoon", "default_dialogue_id": "c1_doyoon_default"}
      ],
      "accusation": {
        "culprits": ["minjun", "seoyeon", "doyoon"],
        "places": [
          {"id": "beaker-a", "name": "비커 A"}, {"id": "beaker-b", "name": "비커 B"}, {"id": "beaker-c", "name": "비커 C"}
        ],
        "required_evidence": ["e_powder_baking", "e_green_indicator", "e_seoyeon_contradiction"],
        "evidence_slots": 3,
        "answer": {"culprit": "seoyeon", "place": "beaker-c"},
        "wrong_messages": {
          "culprit": "범인이 달라요 — 현장 가루와 초록 액체, 그 모순을 설명할 수 있는 사람은 따로 있어요.",
          "place": "숨긴 곳이 달라요 — 색표와 비커를 다시 대조해 보세요. 초록색이 힌트예요.",
          "evidence": "증거 3장이 사건을 빈틈없이 설명하지 못해요 — 시험으로 밝힌 사실 · 조합한 사실 · 잡아낸 모순을 하나씩 골라 보세요."
        },
        "ending_dialogue_id": "c1_ending"
      },
      "hints": [
        {"when": "no_test", "text": "후보는 녹말·베이킹소다·소금·철 가루. 식초와 만나 거품을 내는 건 어떤 가루일까?"},
        {"when": "has_baking_no_green", "text": "시약장 색표의 초록은 무슨 성질이었지? 현장의 초록 액체와 견줘 봐."}
      ]
    }
  ]
}
```

- **id와 참조 무결성:** `gives`·`unlocks`·`a`·`b`·`result`·`unlock_evidence`·`evidence`·`required_evidence`·`dialogue_id`·`default_dialogue_id`가 모두 존재하는 id인지 `CaseDB`가 로드 시 검사한다. 누락·중복 id·순환 참조·필수 증거 개수 불일치·`requires_flags`가 어떤 `sets_flags`에서도 생기지 않는 플래그를 요구하는 경우 `push_warning` 후 해당 사건 로드 거부(다른 사건은 정상). 대화 파일(`res://dialogues/<dialogue_id>.dialogue`) 존재는 `test_case_db.gd`가 `ResourceLoader.exists`로 확인하고, 런타임 로드 실패 시 경고 후 기본 대사로 폴백한다.
- **증거 `kind`**: `observation` | `rule` | `test` | `combination` | `contradiction`. 도감·배지·아이콘에 사용.
- **대화 연결:** 각 `dialogue_id`는 `dialogues/<id>.dialogue` 파일과 1:1. 대사 본문은 `cases.json`이 아니라 Dialogue Manager `.dialogue` 파일에 둔다(에디터에서 편집·문법 검사).
- 사건 1의 전체 값은 [level-plan.md](level-plan.md) §2, 사건 2·3은 §3.

### 4.2 세이브 (`user://lab_detectives_save.json`)

```json
{
  "version": 1,
  "cases": {
    "case-1": {"solved": true, "best_stars": 3, "best_tests_used": 2, "first_try": true, "ending_seen": true, "attempts": 1},
    "case-2": {"solved": false, "best_stars": 0, "best_tests_used": 0, "first_try": false, "ending_seen": false, "attempts": 1}
  },
  "unlocked_cases": ["case-1", "case-2"],
  "compendium": {"case-1": ["e_powder_raw", "e_color_chart"], "case-2": []}
}
```

- **ForgeJSONGD 사용(권장 경로):** `SaveData` 클래스(필드: version·cases·unlocked_cases·compendium)를 `class_to_json`/`json_to_class`·`store_json_file`/`json_file_to_class`로 한 줄 저장·복원. Phase 1에서 실제 API 이름·파일 저장 함수를 설치본에서 확인해 `docs/asset-anatomy.md`에 기록. **폴백:** API가 기대와 다르면 `FileAccess`+`JSON` 순수 저장(선행 프로젝트 패턴)으로 구현하고 ForgeJSONGD는 심화로만 안내.
- 손상 JSON·알 수 없는 버전·필드 타입 오류는 `push_warning` 후 기본값 복구(진행 중단 금지).
- 저장 시점: 증거 획득·사건 해결·도감 갱신·해금 직후(또는 결과 화면과 사건 종료 시). 너무 잦은 저장을 피하려면 "증거 획득 시 dirty 플래그 → 결과/종료/일시정지 시 저장"으로 단순화해도 된다.

---

## 5. 핵심 규칙과 알고리즘 (`scripts/case_rules.gd`, class_name `CaseRules` — 순수 함수, 테스트 대상)

### 5.1 증거·시험·조합·모순

```gdscript
# 조합 결과 찾기: 보유 증거 집합과 카드 두 장 → 결과 evidence id 또는 ""
static func find_combination(case_data: Dictionary, owned: Dictionary, a_id: String, b_id: String) -> String:
    if a_id == b_id: return ""
    for c in case_data.combinations:
        if (c.a == a_id and c.b == b_id) or (c.a == b_id and c.b == a_id):
            return c.result
    return ""

# 시험 실행 가능 여부: tests_left > 0
static func can_run_test(tests_left: int) -> bool:
    return tests_left > 0

# 모순 판정: 용의자·제시 증거·현재 플래그 → 매칭 규칙 또는 {}
static func find_contradiction(case_data: Dictionary, suspect_id: String, evidence_id: String, flags: Dictionary) -> Dictionary:
    for rule in case_data.contradictions:
        if rule.suspect != suspect_id or rule.evidence != evidence_id: continue
        var ok := true
        for f in rule.requires_flags:
            if not flags.get(f, false): ok = false
        if ok: return rule
    return {}
```

- 모순 규칙 적용: `sets_flags`를 true로, `unlock_evidence`가 있으면 증거 획득(`objection=true`면 "이의 있습니다!" 연출 + evidence kind `contradiction`). 매칭 규칙이 없으면 용의자의 `default_dialogue_id` 대화를 재생한다(예: 서연 "그건 그냥 세정액이야!", 민준 "그건 잘 모르겠어.", 도윤 "난 그건 안 만졌어." — 플래그 없이 초록 증거를 제시한 경우도 기본 반응 + 루페 힌트로 처리).
- 조합 성공 시 `result` 카드 획득 + Spark 연출. 이미 보유하면 "이미 알고 있는 사실이에요."

### 5.2 지목 판정·별

```gdscript
# 반환: {"ok": bool, "reason": "culprit"|"place"|"evidence"|"", "message": String}
static func judge_accusation(case_data: Dictionary, culprit: String, place: String, evidence_picked: Array) -> Dictionary:
    var acc: Dictionary = case_data.accusation
    var ans: Dictionary = acc.answer
    if culprit != ans.culprit:
        return {"ok": false, "reason": "culprit", "message": acc.wrong_messages.culprit}
    if place != ans.place:
        return {"ok": false, "reason": "place", "message": acc.wrong_messages.place}
    # 필수 증거 3장이 모두 선택되었는가 (중복·개수 검증 포함)
    var picked := {}
    for e in evidence_picked: picked[e] = true
    if evidence_picked.size() != acc.evidence_slots:
        return {"ok": false, "reason": "evidence", "message": acc.wrong_messages.evidence}
    for req in acc.required_evidence:
        if not picked.has(req):
            return {"ok": false, "reason": "evidence", "message": acc.wrong_messages.evidence}
    return {"ok": true, "reason": "", "message": ""}

static func stars_for(case_data: Dictionary, wrong: int, tests_used: int) -> int:
    # ★ 해결 / ★★ 오답 0 / ★★★ 오답 0 + 최적 시험 횟수 이하
    if wrong == 0 and tests_used <= int(case_data.optimal_tests): return 3
    if wrong == 0: return 2
    return 1

static func is_unlocked(case_id: String, progress: Dictionary) -> bool:
    # case-1은 항상, case-2는 case-1 stars>=1, case-3은 case-2 stars>=1 (또는 저장된 unlocked_cases 기준)
    ...
```

- required_evidence는 정확히 3장(시험·조합·모순 종류별 1장). 오답 메시지는 축별 하나만 표시(범인 → 숨긴 곳 → 증거).
- 오답 시 조사 상태(증거·시험·플래그) 유지, `wrong_accusations += 1`만 증가. `사건 다시 하기`는 전부 초기화.

### 5.3 사건 상태 (`case_flow.gd`)

- 상태: `BRIEFING` → `INVESTIGATING`(장소·노트북·시험·심문) → `ACCUSING`(지목 패널) → (`INVESTIGATING` 오답 복귀 | `ENDING` 대화 → `RESULT`).
- 상태 변수: `evidence_owned`(집합), `tests_left`, `tests_used`, `test_log[]`, `flags{}`, `wrong_accusations`, `visited_hotspots{}`, `selected_evidence[]` 등.
- **Godot State Charts 채택 전략:** Phase 1에서 설치·해부(`docs/asset-anatomy.md`) 후, StateChart 노드의 상태·전환·가드로 위 흐름과 일부 하위 흐름(예: 노트북 모드: browse/combine/present)을 선언적으로 표현할 수 있으면 채택한다. API·디버그 뷰 사용이 부담스러우면 **enum 기반 `case_flow.gd`로 폴백**하고 State Charts는 선택 심화로 남긴다. 어느 쪽이든 **규칙 판정은 `CaseRules` 순수 함수**로 분리해 headless 테스트한다.
- 상태 전환 시 UI(장소 탭·노트북·시험·지목 버튼 활성/비활성)와 루페 반응을 갱신한다.

---

## 6. 신규 에셋 사용 전략 (Phase 1에서 해부 후 확정)

| 에셋 | 이 게임에서 | 확인·폴백 |
| --- | --- | --- |
| **Dialogue Manager** (MIT, 4.6+) | 브리핑·용의자 심문·모순 성공·엔딩 대화. `res://dialogues/*.dialogue`, 런타임 로드·타자기 표시 | fractional-spire에서 검증한 사용 패턴 재사용(대화 파일 로드→라인 진행→타자기). 30분 이상 막히면 Label+Tween 대안(단, 이번엔 대화 분기가 많아 Dialogue Manager 권장) |
| **YARD** (MIT, 4.4–4.8.x, AI 고지) | 증거·시험·단서 정의를 리소스 레지스트리(표)로 편집·조회하는 심화. **런타임 원본은 `cases.json`** | Phase 1에서 설치·레지스트리 생성·런타임 조회 API 확인(`docs/asset-anatomy.md`). 런타임 조회가 매끄러우면 증거 카드 정의(`EvidenceDef` Resource)를 YARD 레지스트리로 옮기고, 부담스러우면 YARD는 **편집기 데이터 테이블 제작 도구**로만 사용(런타임은 JSON 로더) |
| **Godot State Charts** (MIT, 4.0.4+) | 사건 흐름 상태 차트(`BRIEFING/INVESTIGATING/ACCUSING/ENDING/RESULT`) | §5.3 전략. API 부담 시 enum 폴백 |
| **MarkdownLabel** (MIT, 4.2+) | 증거 노트북 본문·시험 기록·힌트(제목·굵게·목록·인용) | `markdown_text`에 본문 대입(또는 `display_file`). 폴백: RichTextLabel+bbcode 변환 |
| **Phantom Camera** (MIT, 4.4.1+) | 2D 장소·핫스팟 포커스(장소 이동 시 부드럽게 패닝/줌, 핫스팟 클릭 시 줌인) | 2D `PhantomCamera2D`/follow/priority 전환 API를 Phase 1에서 확인. 부담 시 Tween 기반 Camera2D 포커스로 폴백. **카메라 흔들림은 Juice로 별도**(JuiceCam 미사용) |
| **ForgeJSONGD** (MIT, 4.8+, AI 고지) | `SaveData` 클래스 ↔ JSON 저장·복원 | §4.2. API 확인 후 채택, 폴백 순수 JSON |
| **Fancy StyleBoxes** (MIT, 4.4+) | 증거 카드·노트북·대화 패널·결과 패널의 둥근 크림 테마 | 플러그인 On 후 StyleBox 리소스로 적용. 부담 시 `ui_kit.gd`의 StyleBoxFlat 폴백 |

> **재사용 검증 자산:** Saltmire Spark(카드 획득·조합 반짝·"이의 있습니다!" 폭발), Saltmire Juice(모순 성공 정지·흔들림·플래시, 오답은 작게), GodotX Label Up(획득 문구 "새 증거!"·"모순!"·"+1 카드"), PulseLite UI Sounds(버튼·보상·해금 `reward`/`level_up`), Universal Transition Shader(타이틀↔사건 선택↔수사), Settings Menu Lite(볼륨·화면), @icons(배지·버튼 아이콘), ChiptunePlayer(BGM 수사·모순·해결 2~3곡 또는 직접 합성 OGG), gdfxr(효과음), Typewriter Dialogue Blips(`sounds/dialogue_blip.ogg`).

---

## 7. 에셋 연결 지점

| 시점 | 호출(예) | 에셋 |
| --- | --- | --- |
| 증거 카드 획득 | `Spark.at(카드_노드, "pickup")`, `GodotxLabelUp.show(카드_위, "새 증거!", 스타일)`, `PulseLiteUI.play("coin_pickup")` | Spark·Label Up·PulseLite |
| 시험 성공(증거 생성) | 거품/자석 연출 코드 + `Spark.burst(비커_위치)`, 결과 카드 슬라이드 인 | Spark |
| 조합 성공 | 카드 두 장 겹침 Tween + `confetti` + Label Up `"새 사실!"` | Spark·Label Up |
| 모순 성공 | **"이의 있습니다!"** 배너(1.0~1.2초) + Juice 흔들림·히트스톱·플래시 + `Spark.burst` + `explode` + 강한 효과음 | Juice·Spark·gdfxr |
| 오답 지목 | 작은 흔들림·붉은 플래시, Label Up 없음(축별 모순 문구는 패널에 표시) | Juice |
| 사건 해결 | `confetti`, `PulseLiteUI.play("reward"/"level_up")`, 종소리, 별 팝 | Spark·PulseLite·ChiptunePlayer |
| 대화 타이핑 | `DialogueLabel` + `dialogue_blip.ogg` | Dialogue Manager·Typewriter blip |
| 버튼·탭 | `PulseLiteUI.wire_buttons(self)` | PulseLite |
| 화면 전환 | `scene_transition.gd` + `universal_transition.gdshader` | Universal Transition Shader |
| 설정 | `SettingsManager` + `user_settings.gd`(움직임 줄이기·글자 크기·**타자기 속도**·음소거) | Settings Menu Lite |

```gdscript
# scripts/feel.gd (선행 프로젝트 패턴 — 플러그인 API를 직접 부르는 유일한 파일)
extends Node

func new_evidence(card_node: Node2D, world_pos: Vector2) -> void:
    if not SettingsData.reduced_motion:
        Spark.at(card_node, "pickup")
    GodotxLabelUp.show(world_pos, "새 증거!", null)

func objection_boom(world_pos: Vector2) -> void:
    if SettingsData.reduced_motion:
        return
    Spark.burst(world_pos)
    Spark.at(self, "explode")
    # Juice의 실제 함수명(흔들림·히트스톱·플래시)은 설치 후 확인해 이 래퍼에서만 호출

func small_wrong() -> void: ...
```

---

## 8. 접근성·입력·설정

| 항목 | 구현 |
| --- | --- |
| 마우스 | 핫스팟 클릭, 카드 클릭 선택(조합: 2장 선택→조합 버튼, 제시: 1장 선택→증거 제시), 탭 전환 |
| 키보드 | `Tab`/`Shift+Tab` 포커스 이동, `Enter`/`Space` 활성화, `1~4` 시험 선택 단축(시험 패널), `Esc` 일시정지/모달 닫기, `H` 힌트, `M` 음소거 |
| 터치 | 모든 버튼·카드 44~48px↑, 노트북 세로 스크롤(드래그·휠), 핫스팟 최소 지름 64px |
| 타자기 속도 | 설정: 느리게 / 보통 / 빠르게 / 즉시(탭으로 즉시 완성도 가능) |
| 글자 크기 | UI 배율 3단계(0.9/1.0/1.15) + 노트북 본문은 별도 촘촘/보통/넓게(또는 배율에 포함) |
| 움직임 줄이기 | 화면 흔들림·파티클·플래시·카드 바운스·카메라 이동 최소화(즉시 전환) |
| 색각 | 증거 종류는 색+배지 아이콘+문구, 지시약 색은 항상 색 이름 텍스트 병기("연한 초록빛") |
| 소리 | Master/Music/SFX 볼륨, 음소거, 설정 저장 |
| 일시정지 | 언제든 Esc/버튼. 계속·사건 다시 하기·설정·사건 선택 |
| 가상 실험 안내 | 브리핑·크레딧에 "화면 속 가상 실험입니다. 실제 약품을 섞지 마세요." |
| 한글 텍스트 | 가장 긴 문구: "증거 3장이 사건을 빈틈없이 설명하지 못해요 — 시험으로 밝힌 사실 · 조합한 사실 · 잡아낸 모순을 하나씩 골라 보세요." |

---

## 9. 웹 빌드 설정

- Export Preset: **Web** · Variant `web_nothreads`(스레드 끔) · Export Path `build/web/index.html`.
- `tools/build_web.py`(선행 프로젝트 복사·개조): 런타임만 클린 복사, `addons/godot_ai`·테스트·문서·개발 도구 제외, Noto Sans KR 서브셋, `index.html lang="ko"`, 크기 리포트. 대화 파일(`dialogues/`)·`data/cases.json`·`sounds/`(OGG) 포함 확인.
- 확인: `cd build/web && python3 -m http.server 8765 --bind 127.0.0.1` → ego-browser로 브리핑·핫스팟·시험·조합·모순·지목·결과·도감 확인.
- (선택) Greenlight·Web Export Optimizer·Web Export Doctor.

---

## 10. 테스트 전략

**headless 테스트 (`tests/*.gd`, SceneTree 스크립트):**

- `test_case_db.gd`: 사건 3개 로드, 사건 1 참조 무결성(핫스팟 `gives`·`unlocks`·조합·모순·필수 증거 id가 모두 존재), 증거 12/10/10장, 사건 1 시험 4종·조합 1·모순 2·필수 증거 3, 사건별 `tests_limit`·`optimal_tests`, 잘못된 참조 id가 있으면 해당 사건 거부(일부러 깨진 사본으로 검증).
- `test_case_rules.gd`: `find_combination`(색표+비커 C→초록, 역순 동일, 같은 카드 "", 없는 쌍 ""), `find_contradiction`(서연+가루→플래그 규칙, 플래그 없이 초록→없음, 플래그 후 초록→모순 규칙, 민준+가루→없음), `judge_accusation`(정답, 범인 오답·메시지, 곳 오답·메시지, 증거 2장/중복/오답·메시지), `stars_for`(오답 0·시험 2→3, 오답 0·시험 3→2, 오답 1→1), `is_unlocked`.
- `test_case_flow.gd`: 사건 1 정답 경로 상태 전이(브리핑→조사→시험 식초 1회→조합→모순 2단계→지목→해결)·오답 후 상태 유지·`tests_left` 0에서 시험 불가·"사건 다시 하기" 초기화.
- `test_save_game.gd`: ForgeJSONGD(또는 JSON) 라운드트립, 해금·도감·최고 별·최소 시험 저장, 손상 JSON 복구.
- (선택) `test_ui_regression.gd`: 주요 버튼·라벨·상태 검증.
- 실행 예:
  ```bash
  "/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot" --headless --path . -s res://tests/test_case_rules.gd
  ```
- **수동 QA:** [playtest-script.md](playtest-script.md) — 시작→브리핑→핫스팟→시험(식초)→조합→모순 2단계→오답 1회→정답→결과 별→사건 2·3→일시정지·설정·음소거·reduced motion·새로고침 후 기록 유지.

---

## 11. 알려진 위험과 확인 필요 항목

| 위험/미확인 | 대응 |
| --- | --- |
| 신규 에셋 7종의 실제 API(YARD·State Charts·Phantom Camera·ForgeJSONGD·MarkdownLabel·Fancy StyleBoxes·Dialogue Manager) | Phase 1에서 하나씩 설치·해부해 `docs/asset-anatomy.md`에 실제 클래스·함수·폴백 결정 기록. 각 에셋은 표로 정리한 폴백 경로가 있다(§6) |
| YARD 런타임 조회가 복잡 | 런타임 원본은 `cases.json`, YARD는 레지스트리 편집 도구/심화로만. 데이터 이중화 시 `CaseDB` 검증으로 불일치 방지 |
| State Charts 도입 부담 | enum 기반 `case_flow.gd` 폴백. 규칙은 `CaseRules` 순수 함수로 고정 |
| Dialogue Manager 분기·변수 사용 | fractional-spire의 `.dialogue` 로드 패턴 재사용. 대화 id와 `cases.json` `dialogue_id` 1:1 검사 |
| 사건이 너무 쉬움(식초 1회에 정답이 보임) | 증거 3종(시험·조합·모순) 체크리스트와 조합·모순 절차로 다단계 유지. 사건 2·3은 시험 2회 필요. 플레이테스트로 조정 |
| 시험 3회가 빡빡함 | 최적 2회(사건 1은 1~2회). 결과 문장이 후보를 좁혀 주므로 3회면 충분. 부족하면 4회로 조정(문서 갱신) |
| 조합 무작위 시도(36쌍) | 조합은 무제한이되 카드 확보가 선행. 필요 시 조합 성공에 규칙 카드 열람 플래그 요구(§ 계약 §4) |
| 글자 과부하(추리 게임 특성) | 노트북 MarkdownLabel 가독성(줄 길이·줄 간격·글자 크기 3단계), 대사는 타자기+탭 완성, 핵심 수치는 색·아이콘 병기 |
| 증거 도감·진행 저장 데이터 증가 | 사건 3개·증거 32장 수준으로 작음(JSON 수 KB). ForgeJSONGD 폴백도 부담 없음 |
| AI 고지 에셋 | YARD·ForgeJSONGD·Saltmire Spark/Juice·Label Up·PulseLite·Settings Menu Lite·ChiptunePlayer·Dialogue Manager(아니오) 등 — `CREDITS.md`·크레딧 화면에 기록. PulseLite 소리 CC BY 4.0 문구 필수 |
| 웹 자동재생 정책 | "시작" 입력에서 오디오 언락(선행 `audio.gd` 패턴) |
| 가상 실험 오해 | "화면 속 가상 실험" 문구를 브리핑·크레딧·도감 상단에 표시 |
