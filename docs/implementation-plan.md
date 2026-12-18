# 구현 계획 & 단계별 수업 — 과학 수사대: 사라진 용액

> **이 문서는 "새 프로젝트 세션"에서 선생님처럼 한 단계씩 진행하기 위한 교재이자 계획표입니다.**
> 작성일: 2026-12-18 · 상태: **설계 완료, 구현 전** · 기준: Godot 4.8 / GDScript / GL Compatibility 웹
> 선행 프로젝트(모두 구현·배포 완료): `godot/fraction-gems` · `opencode/fractional-spire` · `godot/fraction-beat` — 검증된 패턴을 복사·개조해 재사용합니다.

---

## 0. 새 세션에서 이 문서를 쓰는 방법

### 0.1 새 세션 시작 프롬프트 (복사해서 붙여넣기)

```
/Volumes/ External Drive 256G/Dev2/godot/lab-detectives 프로젝트를 시작하자.
README.md와 docs/의 문서들(intake, design-brief, learning-loop-contract, level-plan,
technical-design, asset-guide, implementation-plan, playtest-script)을 먼저 읽어 줘.
참고로 선행 프로젝트들(/Volumes/ External Drive 256G/Dev2/godot/fraction-gems/,
/Volumes/ External Drive 256G/Dev2/opencode/fractional-spire/,
/Volumes/ External Drive 256G/Dev2/godot/fraction-beat/)의
feel.gd, user_settings.gd, scene_transition.gd, orientation_guard.gd,
tools/build_web.py, tests/, dialogues/ 패턴을 재사용할 수 있어.

이번 세션에서는 Phase 0부터 시작해서 한 번에 한 Step씩만 진행해 줘.
각 Step마다 ① 무엇을 왜 하는지 쉬운 설명 ② 내가 직접 할 일(클릭·명령·코드)과 복사용 코드
③ 실행해서 확인하는 방법 ④ 자주 막히는 곳을 알려 줘.
내가 "됐어"라고 확인하면 다음 Step으로 넘어가 줘. 건너뛰거나 여러 Step을 한꺼번에 하지 마.
```

- 특정 Phase부터 이어서 할 때는 "Phase 2 Step 2.3부터 이어서…"처럼 시작 지점만 바꿉니다.
- 한 Step이 끝날 때마다 **실행 결과(확인 방법 통과)**를 먼저 확인하고 다음으로 넘어갑니다.
- 진행 상황은 이 문서 §10의 체크리스트와 프로젝트 `docs/UPDATELOG.md`·`CHANGELOG.md`에 기록합니다.

### 0.2 이번 프로젝트에서 새로 배우는 것 / 이어받는 것

| 구분 | 내용 |
| --- | --- |
| **새로 배우는 에셋** | **Dialogue Manager**(심문·브리핑·엔딩 대화) · **YARD**(증거 데이터베이스) · **Godot State Charts**(수사 흐름 상태 차트) · **MarkdownLabel**(증거 노트북) · **Phantom Camera**(장소·핫스팟 카메라) · **ForgeJSONGD**(세이브 직렬화) · **Fancy StyleBoxes**(패널·카드) |
| **새로 배우는 게임 제작 기술** | 증거 카드 데이터 모델·참조 무결성(`CaseDB`), 순수 규칙 함수(`CaseRules`: 조합·모순·지목·별), 대화 분기와 플래그 연동, Markdown 노트북 UI, 핫스팟 조사·시험·조합·제시·지목의 다단계 수사 흐름, "이의 있습니다!" 연출 |
| **이어받는 패턴** | `feel.gd` 래퍼(Spark·LabelUp·Juice·PulseLite 유일 호출 지점), `user_settings.gd`(움직임 줄이기·글자 크기·음소거 + **타자기 속도**), `scene_transition.gd`+`universal_transition.gdshader`, `orientation_guard.gd`, `ui_kit.gd`, `pulse_ring.gd`, `credits_panel.gd`+`data/updates.json`, `audio.gd`, `tools/build_web.py`(Noto Sans KR 서브셋), `tools/qa_smoke.sh`, `tests/*.gd`, 코드 벡터 마스코트·배경, 대화 파일 로드 패턴(fractional-spire) |

### 0.3 전체 로드맵

| Phase | 이름 | 핵심 산출물 | 예상 시간 | 완료 게이트 |
| ---: | --- | --- | ---: | --- |
| 0 | 프로젝트 초기화 + 사건 데이터·규칙 순수 함수 | `data/cases.json`(사건 1), `case_db.gd`, `case_rules.gd`, `tests/test_case_db.gd`·`test_case_rules.gd` | 1~2h | 규칙·데이터 테스트 전부 통과, 프로젝트 4.8 실행 |
| 1 | 신규 에셋 7종 해부·채택 결정 | `docs/asset-anatomy.md`, 각 에셋 스모크 확인, 채택/폴백 결정 | 3~4h | 7종 사용법·API 기록 + 최소 1회 동작 확인 |
| 2 | 그레이박스 수사 루프 | `case.tscn` 임시 UI, `case_flow.gd`, 시험·조합·심문·지목·결과·세이브, 사건 1 클리어 가능 | 4~6h | 사건 1을 실제 입력으로 처음→해결까지, 오답·시험 제한·다시 하기 동작 |
| 3 | 콘텐츠 완성(사건 2·3)·도감·해금·힌트 | 사건 2·3 데이터·대화, 사건 선택, 증거 도감, 루페 힌트, 결과·해금 | 4~6h | 사건 3개 클리어 가능, 우회 실측, 해금·도감·세이브 |
| 4 | 손맛·프레젠테이션(에셋 조합) | `feel.gd` 연결, 배경·루페·용의자 코드 벡터, Phantom Camera, MarkdownLabel 노트북, 모순 연출, 전환·오디오, 타이틀·사건 선택 | 4~6h | 상업적 느낌 7가지 통과, `feel.gd` 밖 플러그인 API 0 |
| 5 | 프레임·접근성·설정 | 설정(볼륨·움직임 줄이기·글자 크기·타자기 속도·음소거), 일시정지, 세로 안내, 크레딧·업데이트 내역·가상 실험 안내 | 3~4h | 키보드만·터치만으로 사건 1 해결, 긴 문구·가독성 확인 |
| 6 | 웹 빌드·QA·플레이테스트 | `build/web`, 브라우저 QA, 플레이테스트, `final-evidence.md`, (선택) 배포 | 3~4h | 웹에서 사건 1~3 진행·기록 유지, 6가지 테스트 증거 |

**총 예상: 4~5일(하루 4~6시간 집중 기준).** 각 Phase는 이전 Phase 게이트를 통과해야 시작합니다.

---

## 1. Phase 0 — 프로젝트 초기화 + 사건 데이터·규칙 순수 함수 (1~2h)

**배우는 것:** 프로젝트 세팅, 데이터 주도 사건 설계(`cases.json`), 참조 무결성 검증(`CaseDB`), UI와 분리된 순수 규칙(`CaseRules`), headless 테스트.

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 0.1 | `/Volumes/ External Drive 256G/Dev2/godot/lab-detectives/`에 Godot 4.8 프로젝트 생성: 렌더러 **Compatibility**, 이름 "과학 수사대: 사라진 용액", 1280×720, stretch `canvas_items`+`expand`. `git init`, 첫 커밋(`docs: 설계 문서`) | Godot 4.8에서 열고 F5 빈 씬 실행 |
| 0.2 | `data/cases.json`에 **사건 1** 전체 데이터 작성([technical-design.md](technical-design.md) §4.1 스키마, 값은 [level-plan.md](level-plan.md) §2) — 장소 3·핫스팟 10·증거 12·시험 4·조합 1·모순 2·지목·힌트. 사건 2·3은 뼈대만(Phase 3에서 채움) | JSON 파싱 오류 없음 |
| 0.3 | `scripts/case_db.gd`(`class_name CaseDB`): `load_all()`, `get_case(id)`, 참조 무결성 검사(모든 id 존재·중복 없음·필수 증거 개수=슬롯·시험 `unlocks`/조합 `result`/모순 `unlock_evidence`가 evidence에 존재·`tests_limit ≥ optimal_tests`), 오류 시 `push_warning` + 해당 사건 거부 | — |
| 0.4 | `scripts/case_rules.gd`(`class_name CaseRules`): `find_combination`, `can_run_test`, `find_contradiction`, `judge_accusation`(반환 `{ok, reason, message}`), `stars_for`, `is_unlocked` | — |
| 0.5 | `tests/test_case_db.gd` + `tests/test_case_rules.gd`: 사건 1 증거 12·시험 4·조합 1·모순 2·필수 증거 3, 색표+비커C 조합(역순 포함), 서연 모순 2단계(플래그 전후), 민준/도윤 모순 없음, 지목 정답 4경우(정답·범인·곳·증거 부족), 별 계산(오답 0·시험 2→3, 시험 3→2, 오답 1→1), 해금 순서, 일부러 깨진 참조로 로드 거부 | `--headless -s` 실행 전부 통과, 종료 코드 0 |

실행 명령:
```bash
"/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot" --headless --path . -s res://tests/test_case_rules.gd
```

**Phase 0 게이트:** 데이터·규칙 테스트 전부 통과 + 프로젝트 4.8 실행.

---

## 2. Phase 1 — 신규 에셋 7종 해부·채택 결정 (3~4h)

**배우는 것:** 에셋을 하나씩 설치해 **실제 API를 확인**하고 "채택 / 폴백"을 결정하는 법, `docs/asset-anatomy.md` 기록.

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 1.1 | **Dialogue Manager** 설치·On: 폴더·오토로드·`DialogueLabel`·런타임 로드 함수(`get_next_dialogue_line` 등)를 확인. fractional-spire의 `dialogues/*.dialogue` 로드 패턴을 참고해 최소 대화 1개(브리핑)를 재생 | 대화 1개가 타자기로 재생·종료 |
| 1.2 | **MarkdownLabel** 설치: `markdown_text`에 증거 카드 `body_md`(굵게·목록·인용) 넣어 렌더 확인. 긴 본문 스크롤·글자 크기 | 증거 본문이 Markdown으로 보임 |
| 1.3 | **Phantom Camera** 설치·On: 2D 카메라 노드 종류·전환 API(priority/전환 Tween)를 확인해 두 지점 사이 포커스 이동 1회 시연. 부담스러우면 Camera2D Tween 폴백 결정 | 카메라 이동 1회 확인 또는 폴백 결정 |
| 1.4 | **Fancy StyleBoxes** 설치·On: 둥근 크림 패널 StyleBox 1개를 Button/Panel에 적용 | 패널 1개 스타일 확인 |
| 1.5 | **ForgeJSONGD** 설치: `SaveData` 같은 테스트 클래스로 `class_to_json`/`json_to_class`·파일 저장 함수 시그니처 확인, 라운드트립 1회 | 저장·복원 1회 성공(또는 JSON 폴백 결정) |
| 1.6 | **YARD** 설치·On: 레지스트리 생성·표 편집·런타임 조회 API를 확인, 증거 2개를 레지스트리로 만들어 표에서 보기. **채택 A(런타임도 YARD) / B(편집 도구만, 런타임 JSON)** 결정 | 레지스트리 표 1개 확인 + A/B 결정 |
| 1.7 | **Godot State Charts** 설치·On: `StateChart` 노드·상태·전환·가드 API를 확인해 2상태(예: idle→done)를 전환해 보고, **채택/폴백(enum)** 결정 | 상태 전환 1회 확인 + 결정 |
| 1.8 | `docs/asset-anatomy.md` 작성: 7종 각각 설치 구조·핵심 함수/시그니처·줄 번호·채택 여부·폴백·주의점. `CREDITS.md` 초안 | 노트만 보고 구현 가능 |

**Phase 1 게이트:** 7종 모두 "동작 확인 또는 명확한 폴백 결정"이 `asset-anatomy.md`에 기록됨.

---

## 3. Phase 2 — 그레이박스 수사 루프 (4~6h)

**배우는 것:** 상태 흐름(`case_flow.gd`), 다단계 조사 UI(임시 Label/Button), 증거·시험·조합·심문·지목 연결, 세이브.

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 2.1 | `scenes/case.tscn` + `case_controller.gd` 임시 레이아웃: 장소 탭 3·핫스팟 버튼(좌표는 임시 사각형)·노트북 목록(Label)·시험 패널·용의자 3 버튼·지목 버튼·힌트 버튼·루페 상태 Label. 연출·아트 없음 | 사건 1 로드·장소 전환·핫스팟 클릭으로 증거 획득 |
| 2.2 | `case_flow.gd`: 상태(`BRIEFING/INVESTIGATING/ACCUSING/ENDING/RESULT`)·증거 집합·`tests_left`·`test_log`·플래그·오답 수·방문 핫스팟. State Charts 채택 시 1.7 결정에 따름 | 콘솔 로그로 상태 전이 확인 |
| 2.3 | 시험 패널: 4종 버튼 → `tests_left` 차감·결과 문장·`unlocks`면 카드 획득·0이면 비활성. 조합: 노트북에서 카드 2장 선택 → `find_combination` 성공 시 카드 획득 | 식초 시험 → `e_powder_baking`, 색표+비커C → `e_green_indicator` |
| 2.4 | 심문: 용의자 선택 → 1차는 임시 Label 대화(대화 파일은 Phase 4에서 연결해도 되지만 Dialogue Manager 채택 시 여기서 연결 권장) → 증거 제시 → `find_contradiction` → 플래그/모순 카드/기본 반응 | 서연에게 가루→초록 순서 제시 → `e_seoyeon_contradiction`, 다른 제시는 반응만 |
| 2.5 | 지목 패널: 범인 3·곳 3·증거 3장 선택(보유 카드에서) → `judge_accusation` → 오답이면 축별 메시지·상태 유지·오답+1 / 정답이면 결과(별 `stars_for`)·세이브 | 오답 메시지 3축 확인, 정답 시 별 계산·저장 |
| 2.6 | 저장: ForgeJSONGD 채택 시 `SaveGame` 클래스(§technical §4.2), 폴백 시 JSON. 손상 JSON 복구 | 재실행 후 해결 기록·도감 유지(사건 1만) |
| 2.7 | `사건 다시 하기`(2초 내 초기화), `힌트`(임시: 상태별 문장 출력), 일시정지 스텁 | 동작 확인 |

**Phase 2 게이트:** 사건 1을 실제 입력으로 브리핑→조사→시험→조합→모순→지목→해결까지 완주. 오답 1회 시 모순 메시지·상태 유지, 시험 0회에서 시험 불가, 다시 하기 초기화, 세이브 유지.

---

## 4. Phase 3 — 콘텐츠 완성·도감·해금·힌트 (4~6h)

**배우는 것:** 데이터 확장(사건 2·3), 대화 분기 데이터, 도감·해금, 상태 기반 힌트, 우회 실측.

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 3.1 | 사건 2·3 `cases.json` 작성([level-plan.md](level-plan.md) §3): 장소·핫스팟·증거 10장·시험 4종·조합·모순·지목·힌트. `test_case_db` 확장(총 증거 32장·사건별 필수 id) | 테스트 통과 |
| 3.2 | 대화 파일 작성: 사건 2·3 브리핑·용의자·모순·엔딩 + 사건 1 나머지. `cases.json`의 모든 `dialogue_id`에 파일 존재 검사(`CaseDB`) | 누락 0, Dialogue Manager 문법 오류 0 |
| 3.3 | 사건 선택 `case_select.tscn`: 카드 3개(제목·성질 영역·최고 별·잠금 사유), 해금 규칙(`is_unlocked`) | 사건 1 ★1 후 사건 2 열림, 2 ★1 후 3 열림 |
| 3.4 | 결과 오버레이: 별 1~3, 시험 N/3, 오답 횟수, 모은 증거 N/총, "다시 하기"(기본 포커스)·"다음 사건"·"사건 선택". 해결 엔딩 대화 후 표시 | 정답 후 별·해금·다음 사건 동작 |
| 3.5 | 증거 도감(타이틀·사건 선택): 사건별 증거 카드 목록(획득/미획득 실루엣+획득 조건 힌트 한 줄), 수집 수 | 재실행 후 수집 유지 |
| 3.6 | 루페 힌트: 10초 idle(`HINT_IDLE_SECONDS=10`, 마우스 hover는 idle 초기화 금지 — 선행 패턴)·`H`·힌트 버튼 → 상태별 문장(§level §2.5) | 10초 대기 후 상태에 맞는 힌트, `H` 동작 |
| 3.7 | **우회 실측(`docs/phase3-gate.md`)**: ① 시험 4종을 다 쓰려는 스크립트(3회 제한으로 식초 미포함 → 증거 부족→오답) ② 증거 없이/무작위 증거 3장 지목 → 모순 메시지·오답 ③ 연습? 없음(가이드 없음). 정상 경로 3사건 클리어 기록 | 우회 실패, 정상 클리어 |

**Phase 3 게이트:** 사건 1~3 모두 처음→해결 가능, 해금·도감·힌트·세이브 동작, 우회 3종 실측 차단.

---

## 5. Phase 4 — 손맛·프레젠테이션: 에셋 조합 본편 (4~6h)

**배우는 것:** 신규 에셋을 실제 화면에 입히기(YARD/MarkdownLabel/Phantom Camera/Fancy StyleBoxes/State Charts/Dialogue Manager), `feel.gd` 패턴, 코드 벡터 아트, "이의 있습니다!" 연출.

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 4.1 | addons에 Saltmire Spark·Juice·GodotX Label Up·PulseLite 설치·On, 선행 `feel.gd` 복사·개조(게임 코드에서 플러그인 API 직접 호출 0, reduced motion 시 이펙트 끔) | Autoload 확인 |
| 4.2 | 배경(`backdrop.gd`) 코드 벡터: 실험대(비커·가루·빈 병·램프·창밖 별)·시약장(선반·병·색표)·복도(게시판·문) 3장면, 핫스팟 링(hover/완료/새 발견). Phantom Camera로 장소 이동·핫스팟 포커스 | 3장소가 구분되고 카메라가 부드럽게 이동 |
| 4.3 | 루페(`lupe.gd`): 돋보기 렌즈 얼굴 로봇 — idle(둥둥)·think(렌즈 회전)·idea(번쩍)·cheer(점프)·worry(깜빡). 용의자 3인(`suspect_view.gd`): 코드 벡터 흉상·이름표·표정 3종(침착·놀람·웃음) | 상태별 반응, 심문 시 용의자 강조 |
| 4.4 | 노트북·증거 카드(`notebook_view.gd`·`evidence_card.gd`): Fancy StyleBoxes 크림 카드, MarkdownLabel 본문(제목·종류 배지·아이콘 @icons), 선택 금색 테두리·조합 시 카드 겹침·제시 시 날아감. 스크롤·글자 크기 확인 | 카드가 읽기 쉽고 선택/조합/제시가 명확 |
| 4.5 | 연출 연결: 카드 획득 `Spark pickup`+Label Up "새 증거!", 시험 결과 연출(거품·자석·색 변화 코드 애니메이션), 조합 성공 `confetti`+"새 사실!", **모순 성공** 풀스크린 "이의 있습니다!" 배너(1.0~1.2초)+Juice 흔들림·히트스톱·플래시+`explode`+효과음, 오답 작은 흔들림, 해결 confetti·종·`reward` | 모순 순간이 가장 짜릿함, reduced motion에서 과함 없음 |
| 4.6 | 오디오: ChiptunePlayer(또는 합성 OGG) 수사·해결 BGM 2~3곡, gdfxr 효과음(클릭·거품·자석·모순·종·오답), PulseLite 버튼·보상·해금, 대화 블립. `audio.gd` 첫 입력 언락 | 소리 겹침·음량 균형 |
| 4.7 | 전환: `scene_transition.gd`+`universal_transition.gdshader`로 타이틀↔사건 선택↔수사↔결과. 타이틀(`title.tscn`)·사건 선택(`case_select.tscn`) 최종 비주얼(Phantom/Camera 불필요), 결과 오버레이 마무리 | 흐름이 끊김 없음 |
| 4.8 | **상업적 느낌 7가지 점검**(아래) + 대표 encounter(사건 1) 스크린샷 | 통과 |

**상업적 느낌 7가지 체크(스크린샷 + 60초 플레이):**
1. 장르를 5초 안에 알아보는가(현장·핫스팟·증거 카드·노트북·용의자). 2. 아바타(루페)와 세계(밤 과학실 3장소)가 화면에 있는가. 3. 타이틀·사건 선택·결과·"다시 하기"가 있는가. 4. 루페·카드·핫스팟에 idle/hover/선택/획득/제시/성공·실패 모션이 있는가. 5. 손맛(파티클·숫자·흔들림·소리)이 같은 순간에 터지는가. 6. 대표 encounter에 임시 사각형·회색 상자가 남아 있지 않은가. 7. 읽기 쉬운가(본문·버튼 글자, 태블릿 크기에서도).

**Phase 4 게이트:** 7가지 통과 + `feel.gd` 밖 플러그인 API 직접 호출 0 + 카드·본문 가독성 OK.

---

## 6. Phase 5 — 프레임·접근성·설정 (3~4h)

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 5.1 | 설정(`settings.tscn`): Settings Menu Lite(볼륨·전체화면·VSync) + `user_settings.gd`(움직임 줄이기·글자 크기 3단계·**타자기 속도 4단계(느리게/보통/빠르게/즉시)**·음소거). 저장·복원 | 재실행 유지, 타자기 속도·reduced motion 반영 |
| 5.2 | 일시정지(Esc/버튼): 계속하기·사건 다시 하기(확인 1회)·설정·사건 선택. 대화·시험 연출 중에도 안전 | 어디서든 멈추고 이어서 |
| 5.3 | 세로 화면 안내(선행 `orientation_guard.gd`), 터치 타깃 44~48px↑·핫스팟 64px↑, 키보드 Tab/Enter/1~4/H/M 동작 | 태블릿 세로·키보드 확인 |
| 5.4 | (선택) 고대비 테마(선행 `high_contrast_overlay.gd`), 대화 본문/노트북 대비 점검 | 켜고 끄기·저장 |
| 5.5 | 크레딧(`credits.tscn`): [asset-guide.md](asset-guide.md) §5 문구 전체(PulseLite CC BY 4.0 포함) + **가상 실험 안내** + 업데이트 내역 탭(`data/updates.json`·`credits_panel.gd` 복사). `README.md`·`CREDITS.md`·`UPDATELOG.md`·`CHANGELOG.md` 갱신 | 크레딧·안내 확인 |
| 5.6 | 가독성 최종: 가장 긴 문구("증거 3장이 사건을 빈틈없이 설명하지 못해요 — …") 줄바꿈, 노트북 본문 3단계 크기, 대화 Enter/클릭 완성 | 캡처 확인 |

**Phase 5 게이트:** 설정·일시정지·세로 안내·크레딧·접근성 동작, 키보드만·터치만으로 각각 사건 1 해결.

---

## 7. Phase 6 — 웹 빌드·QA·플레이테스트 (3~4h)

| Step | 할 일 | 확인 |
| --- | --- | --- |
| 6.1 | `export_presets.cfg` Web(스레드 없음) + `tools/build_web.py` 복사·개조(런타임만 클린 복사, Noto Sans KR 서브셋, `lang="ko"`, 테스트·문서·gdfxr·godot_ai 제외, `dialogues/`·`data/`·`sounds/` 포함, 크기 리포트) → `build/web/` | PCK 3MB 이하·gzip 10.5MB 이하 목표 |
| 6.2 | (선택) Greenlight·Web Export Optimizer·Web Export Doctor. `cd build/web && python3 -m http.server 8765 --bind 127.0.0.1` 후 ego-browser로 실행 | 브라우저에서 타이틀→사건 1 해결 |
| 6.3 | 실제 입력 QA: 시작→사건 선택→브리핑→핫스팟→식초 시험→조합→모순 2단계→오답 1회→정답→결과 별→사건 2·3→도감→일시정지→음소거→reduced motion→타자기 속도→새로고침 후 기록 유지. 1280×720·1024×768 태블릿 터치 | [playtest-script.md](playtest-script.md) 체크·캡처 |
| 6.4 | 플레이테스트(최소 3명, 가능하면 5명): 조용히 관찰 — 첫 혼동·첫 시험 선택 이유·첫 모순 성공·오답 반응·다시 하고 싶은지 기록 | `docs/PLAYTEST_RESULTS.md` |
| 6.5 | 증거 정리: `docs/final-evidence.md`, `docs/screenshots/`(타이틀·사건 선택·실험대 조사·시험 결과·노트북 조합·"이의 있습니다!"·결과·도감·태블릿) | 6가지 통합 테스트 증거 |
| 6.6 | (선택) GitHub Pages 배포(선행 `tools/deploy_pages.sh` 방식). 배포 후 실제 URL 재확인 | 공개 URL 동작 |

**6가지 통합 테스트(최종 확인):** ① 자발적 플레이 ② 첫 30초 ③ 학습 제거 ④ 우회 불가 ⑤ 공정성 ⑥ 교실 적합 — [learning-loop-contract.md](learning-loop-contract.md) §7의 실측 버전.

**Phase 6 게이트:** 웹에서 사건 1~3 진행·기록 유지 + QA·플레이테스트·증거 문서 + `UPDATELOG.md`·`CHANGELOG.md` 갱신.

---

## 8. Phase별 새 세션 프롬프트 예시

| 상황 | 프롬프트 |
| --- | --- |
| Phase 0 시작 | `lab-detectives 프로젝트 시작. README와 docs를 읽고 Phase 0 Step 0.1부터 한 단계씩 설명하며 같이 진행해 줘.` |
| Phase 1 시작 | `Phase 0 끝났어. Phase 1에서 신규 에셋 7종을 하나씩 설치하고 해부하는 것부터 한 단계씩 진행해 줘.` |
| Phase 2 중간 | `Phase 2 Step 2.4까지 했어. 모순 2단계(서연 플래그)에서 막혔어. 같이 확인하고 2.5로 넘어가자.` |
| Phase 4 시작 | `Phase 3 게이트 통과했어. Phase 4에서 feel.gd 연결·코드 벡터 배경/루페·노트북 UI·모순 연출을 한 단계씩 진행해 줘.` |
| Phase 5 시작 | `Phase 4 끝. Phase 5 설정(타자기 속도·reduced motion)·일시정지·크레딧을 한 단계씩 진행해 줘.` |
| Phase 6 시작 | `Phase 5 끝. Phase 6 웹 빌드·브라우저 QA·플레이테스트를 한 단계씩 진행해 줘.` |

---

## 9. 자주 막히는 지점과 해결 팁

| 증상 | 원인 | 해결 |
| --- | --- | --- |
| 신규 에셋 API가 문서와 다름 | 스토어 설명은 요약만 제공 | 설치본 `addons/<이름>/` README·스크립트에서 실제 함수·시그니처 확인 → `asset-anatomy.md`에 기록 → 폴백 표(§technical §6) |
| YARD 런타임 조회가 복잡/불안 | YARD는 리소스 레지스트리 중심 | 런타임 원본은 `cases.json`(`CaseDB`), YARD는 레지스트리 표 편집 도구(A/B 결정). 이중화 시 `test_case_db`로 불일치 방지 |
| State Charts 전환이 안 됨 | 가드·트리거 설정 오해 | Phase 1의 2상태 예제부터 다시 확인. 시간이 30분 이상 걸리면 enum `case_flow.gd` 폴백 |
| MarkdownLabel에 목록·굵게가 깨짐 | 문법·버전 차이 | `body_md`를 최소 문법(제목·굵게·목록·인용)으로 제한, 필요 시 RichTextLabel+bbcode 폴백 |
| Phantom Camera가 2D에서 안 움직임 | 2D용 노드/전환 API 혼동 | Phase 1 예제 재확인, 폴백: Camera2D position Tween(0.4초) |
| ForgeJSONGD 저장 파일 경로·키 | 함수 시그니처 차이 | Phase 1에서 확인, 폴백: `FileAccess`+`JSON` 순수 저장 |
| 모순이 안 나옴(서연) | 플래그 순서 누락 | 먼저 `e_powder_baking` 제시 → `yeon_admitted_baking=true` → 그다음 `e_green_indicator`. `test_case_rules`로 고정 |
| 조합이 성립 안 함 | 카드 id 오타/같은 카드 두 번 | `find_combination`은 a==b면 "" 반환, 양방향 허용. `CaseDB` 참조 검증 |
| 오답인데 증거 부족 메시지가 안 뜸 | 판정 순서 | `culprit` → `place` → `evidence` 순으로 첫 실패 반환(계약 §3.4) |
| 시험을 다 써서 결정 증거를 못 얻음 | 시험 선택 실패 | "사건 다시 하기" 안내(2초), 결과 문장이 후보를 좁혀 주도록. 테스트 제한 3 유지(또는 4로 조정 기록) |
| 대화가 안 뜸·다음으로 안 넘어감 | 대화 id/파일명 불일치, Dialogue Manager 오토로드 Off | `CaseDB`가 `dialogue_id`↔파일 존재 검사, Plugins On, fractional-spire 대화 로드 패턴 재사용 |
| 텍스트 과부하 | 추리 게임 특성 | 노트북 Markdown 가독성·글자 크기 3단계·타자기 속도, 핵심 수치·색은 문구로도 표기 |
| 카메라 흔들림이 심함 | Juice를 화면 전체에 크게 | 모순 성공에만 짧게(0.2~0.3초), reduced motion에서 끔. JuiceCam 미사용 |
| 웹 빌드가 큼 | 불필요 파일·WAV·대화/데이터 누락 | `build_web.py` 제외 목록(테스트·문서·gdfxr·godot_ai), OGG만, 코드 벡터 |
| 한글 글자 깨짐/넘침 | 폰트·크기 | Noto Sans KR 서브셋 확인, 가장 긴 문구 줄바꿈 테스트 |
| 웹에서 소리 안 남 | 자동재생 정책 | "시작" 입력에서 오디오 언락(선행 `audio.gd` 패턴) |

---

## 10. 진행 현황 체크리스트

| 항목 | 상태 |
| --- | --- |
| Phase 0/1 설계 문서 (intake·design-brief·learning-loop-contract·level-plan·technical-design·asset-guide) | ☑ 완료 (2026-12-18) |
| 구현 계획·플레이테스트 스크립트 문서 | ☑ 완료 (2026-12-18) |
| Phase 0 프로젝트 초기화 + 사건 데이터·규칙 테스트 | ☑ 완료 (2026-12-18, 테스트 117+178+141+60) |
| Phase 1 신규 에셋 7종 해부·채택 결정 | ☑ 완료 (`docs/asset-anatomy.md`, `tests/test_assets.gd` 51개) |
| Phase 2 그레이박스 수사 루프 | ☑ 완료 (`case_flow.gd`·`case_controller.gd`·세이브·테스트) |
| Phase 3 콘텐츠 완성·도감·해금·힌트 | ☑ 완료 (사건 2·3, `docs/phase3-gate.md`) |
| Phase 4 손맛·프레젠테이션 | ☑ 완료 (`feel.gd`·코드 벡터 아트·오디오·Phantom Camera·MarkdownLabel·모순 연출) |
| Phase 5 프레임·접근성·설정 | ☑ 완료 (설정·일시정지·세로 안내·크레딧·업데이트 내역, 실제 학생/태블릿 확인은 남음) |
| Phase 6 웹 빌드·QA·플레이테스트 | ◐ 웹 빌드·브라우저 QA·배포 완료(https://wbmaker2.github.io/lab-detectives/, `docs/final-evidence.md`), 실제 학생 플레이테스트는 미실시 |

> 각 Phase를 마칠 때마다 이 표를 갱신하고 `docs/UPDATELOG.md`·`CHANGELOG.md`에 기록합니다.
