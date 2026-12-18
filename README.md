# 과학 수사대: 사라진 용액 (Lab Detectives)

> 밤의 과학실에서 사라진 **루비 지시약**을 찾아내는 **과학 추리 어드벤처** — Godot 4.8 · GDScript · 웹(Compatibility) · 한국어
> **현재 상태 (2026-12-18, v1.0.0):** **구현·웹 빌드·브라우저 QA 완료.** 사건 3개와 수사 데스크·시험·심문(모순 2단계·"이의 있습니다!")·지목·결과·해금·증거 도감·설정·일시정지·크레딧·업데이트 내역이 들어갔습니다. headless 자동 테스트 **547개 통과**, 웹 빌드 `build/web/`(**index.pck 1.52MB**, gzip 전체 **10.47MB**)를 ego-browser에서 사건 1~3 완주·새로고침 후 기록 유지까지 확인했습니다. 상세: [docs/final-evidence.md](docs/final-evidence.md) · [docs/phase3-gate.md](docs/phase3-gate.md) · [docs/asset-anatomy.md](docs/asset-anatomy.md). **배포:** https://wbmaker2.github.io/lab-detectives/ · **남은 일:** 실제 학생 플레이테스트(3~5명)·사람의 손으로 소리 청취·태블릿 터치 확인.
> **배포됨:** https://wbmaker2.github.io/lab-detectives/ (GitHub: https://github.com/WBmaker2/lab-detectives · 소스 `main`, 웹 빌드 `gh-pages`)
> **네 번째 구현 추천 앱** — 첫 번째 [분수 젬 마스터](../fraction-gems/README.md), 두 번째 [분수 마법 카드 배틀: 균형의 탑](../../opencode/fractional-spire/README.md), 세 번째 [분수 비트: 박자 속 분수](../fraction-beat/README.md)는 모두 구현·배포 완료.
> 아이디어 출처: [교육용 웹 게임 에셋 조합 아이디어 7 — 과학 수사대: 사라진 용액](../godot-asset-store/education-web-game-ideas-2026-12-15.md) (추천 시작 순서 4번의 두 번째 후보 — 분수 비트를 세 번째로 만든 뒤 남은 후보)
> **실행·검증 방법**은 아래 [구현 환경](#구현-환경)과 [docs/final-evidence.md](docs/final-evidence.md)를 봅니다.

---

## 한 줄 소개

축제 전날 밤, 과학실의 **루비 지시약 500mL**가 사라졌다. 문은 안에서 잠겨 있었고, 방과 후 과학실에 남아 있던 과학 도우미는 **민준·서연·도윤** 세 명뿐. 플레이어는 실험실 도우미 로봇 **루페**와 함께 실험대·시약장·복도 게시판 3곳을 조사하고, 남은 흰 가루와 초록빛 액체를 **직접 시험하고 증거를 조합**해 정체를 밝힌 뒤, 용의자의 진술에서 모순을 잡아 **"이의 있습니다!"**를 외치고 범인·숨긴 곳·결정적 증거 3장을 지목합니다.

- **장르:** 추리 어드벤처 / 비주얼 노벨 — *Ace Attorney*(증거 제시·"이의 있습니다!") × *The Case of the Golden Idol / Return of the Obra Dinn*(단서 조합·추론)
- **핵심 규칙:** 시험은 **3회 제한**. 물질의 성질을 근거로 결정적인 시험을 고르고(사건 1은 식초 → 거품 → 베이킹소다), 증거 카드 두 장을 **조합**하며(색표 + 비커 C → 초록 액체는 루비 지시약), 용의자에게 **증거를 제시**해 모순을 잡고, 범인·숨긴 곳·**증거 3장**(시험·조합·모순 각 1장)을 골라 지목합니다.
- **교과:** 초5~중1(중심 초5~6) 과학 — 물질의 성질(용해도·요오드 반응·자성·지시약 색·밀도·산과 염기), 관찰과 증거 해석 / 논리적 추론
- **분량:** 사건 3개(사건당 6~8분, 전체 20분 안팎) · 장소 3·2·2곳 · 핫스팟 10·8·8개 · 증거 카드 12·10·10장(총 32장) · 시험 4종(3회 제한, ★★★ 기준 2회 이하)
- **기기:** PC 웹(키보드·마우스) + 태블릿 가로(터치)
- **기반 에셋:** **Dialogue Manager** · **YARD** · **Godot State Charts** · **MarkdownLabel** · **Phantom Camera** · **ForgeJSONGD** · **Fancy StyleBoxes** + 선행 프로젝트 재사용 에셋(Saltmire Spark·Juice, GodotX Label Up, PulseLite UI Sounds, Universal Transition Shader, Settings Menu Lite, @icons, Typewriter Dialogue Blips, ChiptunePlayer·gdfxr) + Noto Sans KR
- **안내:** 이 게임의 실험은 **화면 속 가상 실험**입니다. 실제 약품을 섞거나 먹지 마세요.

---

## 새 세션 시작 프롬프트

새 프로젝트 세션에서 아래를 복사해 붙여넣으면 [docs/implementation-plan.md](docs/implementation-plan.md)를 따라 **Phase 0 Step 0.1부터 한 단계씩** 설명을 들으며 진행합니다.

```text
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

- 특정 지점부터 이어서 할 때는 "Phase 2 Step 2.3부터 이어서…"처럼 시작 지점만 바꿉니다.
- Phase별 프롬프트 예시와 막히는 지점 해결 팁은 [docs/implementation-plan.md](docs/implementation-plan.md) §8·§9에 있습니다.

---

## 문서 지도 (`docs/`)

| 문서 | 내용 | 읽을 때 |
| --- | --- | --- |
| [intake.md](docs/intake.md) | 사용자 결정·기본값·학습 목표·과목/플랫폼 제약·적합성 검사 | 설계 배경 |
| [design-brief.md](docs/design-brief.md) | 한 문장 요약, 동사, 루프 계약, 실패·보상, 공간, 범위, 아트 방향, 체크 | 설계 전체 파악 |
| [learning-loop-contract.md](docs/learning-loop-contract.md) | 학습 루프 계약 한 문장, 조항별 증명 표, 사건 1 시험·조합·모순·지목·별 규칙, 우회·제거 검사, 전이 과제, 6가지 테스트 | 규칙을 구현·검증할 때 |
| [level-plan.md](docs/level-plan.md) | 사건 3개 한눈에 보기, 사건 1 전체 데이터(장소 3·핫스팟 10·증거 12·시험 4종·조합 1·모순 2단계·지목), 사건 2·3 데이터, 첫 30초, Teach-Test-Twist, 텔레그래프 | 콘텐츠를 만들 때 |
| [technical-design.md](docs/technical-design.md) | 구조, 화면 흐름, `cases.json`·세이브 스키마, `CaseDB`·`CaseRules`·`case_flow`, 신규 에셋 7종 전략·폴백, 에셋 연결, 접근성·설정, 웹 빌드, headless 테스트, 위험 | 코드를 쓰기 전·중 |
| [asset-guide.md](docs/asset-guide.md) | 에셋 설치 절차, 신규 7종·재사용 에셋의 역할·사용법·라이선스·AI 고지·CC BY 4.0 크레딧 문구 | 에셋을 붙일 때마다 |
| [implementation-plan.md](docs/implementation-plan.md) | 단계별 수업 교재(Phase 0~6), Step별 할 일·확인·게이트, 새 세션 시작 프롬프트, Phase별 프롬프트, 진행 체크리스트 | 매 세션 시작 |
| [playtest-script.md](docs/playtest-script.md) | Phase 6 플레이테스트 준비·과제·관찰 기록표·6가지 통합 테스트 증거표·마무리 질문 | 실제 테스트 |
| [UPDATELOG.md](docs/UPDATELOG.md) | 이 프로젝트의 업데이트 내역 | 변경할 때마다 |
| [CHANGELOG.md](CHANGELOG.md) | 버전별 변경 이력 (현재 v1.0.0) | 변경할 때마다 |
| [asset-anatomy.md](docs/asset-anatomy.md) | 신규 에셋 7종 실제 API·채택/폴백 결정·충돌 패치 기록 | 에셋을 손볼 때 |
| [phase3-gate.md](docs/phase3-gate.md) | 우회·규칙 실측(시험 3회 제한·오답 축 메시지·조합 시도) | 규칙을 검증할 때 |
| [final-evidence.md](docs/final-evidence.md) | 최종 증거: 자동 테스트 547개·웹 빌드 크기·브라우저 QA 표·6가지 테스트 상태 | 결과를 확인할 때 |

참고 문서(프로젝트 밖):
- [교육용 웹 게임 에셋 조합 아이디어 7 — 과학 수사대: 사라진 용액](../godot-asset-store/education-web-game-ideas-2026-12-15.md)
- [Godot 에셋 스토어 카탈로그](../godot-asset-store/README.md) · [입문 실습: Starter Kit Match-3에 기본 스택 얹어 보기](../godot-asset-store/match3-starter-warmup-guide-2026-12-15.md)
- [Godot 게임 개발 문서 모음](../docs/README.md)
- 선행 프로젝트: [분수 젬 마스터](../fraction-gems/README.md) · [분수 마법 카드 배틀: 균형의 탑](../../opencode/fractional-spire/README.md) · [분수 비트: 박자 속 분수](../fraction-beat/README.md)

---

## 게임 흐름 한눈에 보기

타이틀 → 사건 선택(3개 카드) → 브리핑 대화 → **수사 화면**(장소 3곳·핫스팟·노트북·시험·용의자·지목) → 해결 엔딩 대화 → 결과(별·기록) → 다음 사건.

**사건 1 — 사라진 루비 용액의 정답 경로(약 6~8분):**

1. **조사:** 실험대에서 흰 가루·비커 C를, 시약장에서 **루비 지시약 색표**(산성 빨강·중성 보라·염기성 초록)를, 복도에서 **과학 도우미 명단**(민준—요오드·녹말 / 서연—베이킹소다 / 도윤—철 가루)을 확인한다.
2. **시험(3회 제한):** 현장 흰 가루에 **식초 넣기** → "거품이 부글부글!" → **`e_powder_baking`**("현장 가루 = 베이킹소다"). 요오드·물·자석 시험은 결과 문장으로 후보를 좁혀 줄 뿐 결정 증거를 주지 않는다.
3. **조합:** 노트북에서 **색표 + 비커 C**를 골라 조합 → **`e_green_indicator`**("초록 액체 = 루비 지시약 + 베이킹소다 물").
4. **모순:** 서연에게 **가루 증거**를 제시 → "쿠키 만들 때 쓴 베이킹소다야…" → 그다음 **초록 증거**를 제시 → **"이의 있습니다!"** → **`e_seoyeon_contradiction`**.
5. **지목:** 범인 **서연** · 숨긴 곳 **비커 C** · 증거 3장 **`e_powder_baking` · `e_green_indicator` · `e_seoyeon_contradiction`** → 해결 → 별 1~3개.

| # | 사건 | 성질 영역 | 장소 | 증거 카드 | 시험(제한/★★★ 기준) | 정답(범인·숨긴 곳) | 해금 |
| ---: | --- | --- | ---: | ---: | --- | --- | --- |
| 1 | **사라진 루비 용액** | 용해도·요오드·자성·지시약 색 | 3 | 12 | 4종 / 3회 / 2회 이하 | 서연 · 비커 C(초록 액체) | 처음부터 |
| 2 | **뜨는 달걀과 사라진 소금물** | 밀도(뜨고 가라앉음·무게·층) | 2 | 10 | 4종 / 3회 / 2회 이하 | 민준 · 병 C(진한 소금물) | 사건 1 ★1 |
| 3 | **색이 변한 세 병** | 산·염기(지시약 색·리트머스·거품) | 2 | 10 | 4종 / 3회 / 2회 이하 | 도윤 · 병 A(레몬 원액) | 사건 2 ★1 |

---

## 핵심 규칙 요약 (설계 기준)

- **시험:** 대상(사건 1은 현장 흰 가루)에 시험 4종 중 하나를 골라 실행. 사건마다 **3회 제한**, `tests_left == 0`이면 시험 버튼 비활성. 각 시험은 결과 문장으로 이유를 함께 말하고, 결정적인 시험만 증거 카드를 준다. 사건 1은 식초 1회로 결정 증거를 얻지만, 탐색 1회를 포함해 **2회 이하**면 ★★★(오답 0 조건).
- **조합:** 노트북에서 증거 카드 2장 선택 → "조합". `cases.json`의 `combinations`에 있는 쌍(순서 무관)만 새 증거 카드를 만들고, 없으면 "이 두 증거로는 새로운 사실을 알 수 없어요"(카드 소모·횟수 제한 없음).
- **모순:** 용의자에게 증거 카드 1장을 "증거 제시". `contradictions` 규칙과 `requires_flags`가 맞으면 **"이의 있습니다!"** 연출 + 새 증거(모순 카드) 획득, 아니면 기본 반응 대사. 사건 1의 서연은 `e_powder_baking` 제시(플래그 `yeon_admitted_baking = true`) → `e_green_indicator` 제시 순서가 필요하다.
- **지목:** 범인 3명 중 1명 + 숨긴 곳 3곳 중 1곳 + 증거 카드 3장 선택 → "지목하기". 정답 조건은 `culprit` 일치 AND `place` 일치 AND **필수 증거 3장 모두 선택**(시험·조합·모순 각 1장).
- **오답 지목:** 게임오버 없음. `wrong_accusations += 1` 후 **범인 → 숨긴 곳 → 증거** 우선순위로 첫 번째 틀린 축의 모순 한 줄만 표시(예: "증거 3장이 사건을 빈틈없이 설명하지 못해요 — 시험으로 밝힌 사실 · 조합한 사실 · 잡아낸 모순을 하나씩 골라 보세요."). 조사 상태(증거·시험·플래그)는 유지되어 2초 안에 다시 지목할 수 있다.
- **별:** ★1 해결 / ★2 해결 + 오답 0회 / ★3 해결 + 오답 0회 + 시험 횟수 `optimal_tests`(2회) 이하.
- **해금·기록:** 사건 2는 사건 1 ★1 이상, 사건 3은 사건 2 ★1 이상으로 해금. 사건별 최고 별·최소 시험 횟수·첫 시도 성공·엔딩 확인·시도 횟수와 증거 도감(총 32장)을 `user://lab_detectives_save.json`에 로컬 저장. "사건 다시 하기"는 그 사건 상태만 초기화(기록·도감·해금은 유지).
- **실패와 힌트:** 오답 지목·시험 소진으로 사건이 잠기지 않는다. 루페 힌트는 10초 idle·`H`·힌트 버튼으로 현재 상태에 맞는 한 줄만 주고 정답을 직접 말하지 않는다. 시험을 다 썼는데 결정 증거가 없으면 "사건 다시 하기"를 안내한다.
- **가상 실험 안내:** 브리핑·크레딧·도감 상단에 "이 게임의 실험은 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요."를 표시한다.
- 자세한 규칙·데이터: [docs/learning-loop-contract.md](docs/learning-loop-contract.md) §3, [docs/level-plan.md](docs/level-plan.md) §2~§3, [docs/technical-design.md](docs/technical-design.md) §4~§5.

---

## 설계 검증 요약 (종이 시점)

- **우회 1 — 시험 4종을 모두 해 보기:** 시험 3회 제한으로 4종을 다 할 수 없고, 식초 시험을 고르지 않으면 `e_powder_baking`이 없어 필수 증거 3장을 채울 수 없다.
- **우회 2 — 범인·장소 찍기:** 증거 없이 지목하면 증거 3장을 고를 수 없고, 아무 카드 3장을 골라도 필수 증거가 아니면 축별 모순 안내로 돌아온다.
- **우회 3 — 조합 무작위 시도(최대 36쌍):** `e_color_chart + e_beaker_c` 조합을 찾을 수는 있으나, 카드 9장 이상을 먼저 모아야 하고 시험(가루 정체)과 모순(제시 순서)은 별개 절차라 성질 이해·논리 추론이 여전히 필요하다. Phase 3에서 실측하고, 필요하면 조합 성공에 규칙 카드 열람 플래그를 요구한다(퀴즈 추가 없음).
- **제거 검사:** 물질의 성질 이해를 빼면 어떤 시험이 결정적인지 고를 수 없고 조합·모순·지목도 성립하지 않는다.
- **전이:** 사건 2(밀도)와 사건 3(산·염기)에서 새 성질에 같은 절차(시험→조합→모순→지목)를 적용하는지로 숙달을 확인한다.
- **위험 확인 예정(Phase 2~3·플레이테스트):** ① 사건 1이 너무 쉬워 한눈에 답이 보이는지 ② 시험 3회가 빡빡한지 ③ 노트북 본문 가독성·타자기 속도 ④ 신규 에셋 7종 실제 API 차이.

---

## 폴더 구조 (v1.0.0 구현 기준)

```
lab-detectives/
├─ project.godot · export_presets.cfg      # Web (threads off)
├─ README.md · CHANGELOG.md · CREDITS.md
├─ docs/                                    # 설계 문서·구현 계획·기록(이 폴더)
├─ addons/                                  # dialogue_manager · yard · godot_state_charts · markdown_label
│                                           # phantom_camera · forge_json_gd · fancy_styleboxes
│                                           # + 재사용: spark · juice · godotx_label_up · pulselite_ui
│                                           #   settings_menu · chiptune_player(선택) · gdfxr(선택)
├─ art/                                     # icons(@icons 일부) · inputs(Playful Inputs UI Kit 일부, 선택)
├─ data/                                    # cases.json(사건 3개) · updates.json · yard_registries/(선택)
├─ dialogues/                               # Dialogue Manager .dialogue (브리핑·심문·모순·엔딩)
├─ sounds/                                  # BGM OGG · 효과음 OGG · dialogue_blip.ogg
├─ shaders/                                 # universal_transition.gdshader (+ high_contrast 선택)
├─ scenes/                                  # main · title · case_select · case · settings · credits · overlays/
├─ scripts/                                 # case_db · case_rules · case_flow · case_controller · notebook_view
│                                           # evidence_card · scene_view · hotspot · backdrop · lupe · suspect_view
│                                           # dialogue_bridge · test_runner · accuse_panel · feel · save_game
│                                           # user_settings · scene_transition · ui_kit · pulse_ring
│                                           # orientation_guard · credits_panel · audio
├─ tests/                                   # test_case_db · test_case_rules · test_case_flow · test_save_game
│                                           # (선택) test_ui_regression · run_all.sh
├─ tools/                                   # build_web.py · deploy_pages.sh · qa_smoke.sh
└─ build/web/                               # 웹 빌드 산출물(gitignore)
```

---

## 에셋 스택 (2026-12-15 스토어 스냅샷 기준)

| 구분 | 에셋 | 역할 | 라이선스 | Godot | 크기 | AI 고지 |
| --- | --- | --- | --- | --- | ---: | :---: |
| 신규 코어 | **Dialogue Manager** | 브리핑·용의자 심문·모순·엔딩 대화(분기·타자기) | MIT | 4.6+ | 260 KB | — |
| 신규 코어 | **YARD — Yet Another Resource Database** | 증거·시험·단서 데이터베이스(표 편집·레지스트리) | MIT | 4.4–4.8.x | 442 KB | 예 |
| 신규 코어 | **Godot State Charts** | 수사 흐름 상태 차트(`BRIEFING/INVESTIGATING/ACCUSING/ENDING/RESULT`) | MIT | 4.0.4+ | 1.03 MB | — |
| 신규 코어 | **MarkdownLabel** | 증거 노트북 본문·시험 기록·힌트 Markdown 렌더링 | MIT | 4.2+ | 198 KB | — |
| 신규 코어 | **Phantom Camera** | 2D 장소 이동·핫스팟 포커스(부드러운 패닝·줌) | MIT | 4.4.1+ | 871 KB | — |
| 신규 | **ForgeJSONGD** | `SaveData` 클래스 ↔ JSON 저장·복원 | MIT | 4.8+ | 138 KB | 예 |
| 신규 | **Fancy StyleBoxes** | 증거 카드·노트북·대화·결과 패널 스타일 | MIT | 4.4+ | 37 KB | — |
| 재사용(필) | Saltmire Spark · Juice | 카드 획득·조합·모순("이의 있습니다!") 파티클·흔들림·히트스톱·플래시 | MIT | 4.6+ | 소형 | 예 |
| 재사용(필) | GodotX Label Up | "새 증거!" "새 사실!" "모순!" 플로팅 텍스트 | MIT | 4.5+ | 18 KB | 예 |
| 재사용(필) | PulseLite UI Sounds | 버튼·보상·해금 UI 사운드 | 스크립트 MIT + 소리 **CC BY 4.0** | 4.7+ | 584 KB | 예 |
| 재사용(필) | Universal Transition Shader | 타이틀·사건 선택·수사 화면 전환 와이프 | CC0 | 4.4+ | 2 KB | — |
| 재사용(필) | Settings Menu Lite | 볼륨·전체화면·VSync 저장 | MIT | 4.2+ | 26 KB | 예 |
| 재사용 | Typewriter Dialogue Blips | 타자기 대화 블립 소리(OGG, CC0) | MIT | 4.3+ | 18 KB | 예 |
| 재사용 | @icons — Custom node icons | 증거 종류·설정·힌트·잠금 SVG(필요한 것만 복사) | MIT | 4.6+ | 4.9 MB 팩 | — |
| 재사용(선택) | ChiptunePlayer | 수사·해결 BGM(코드 합성 OGG 2~3곡) | MIT | 4.0–4.x | 41 KB | 예 |
| 재사용(선택) | gdfxr | 효과음 생성(거품·자석·클릭·모순·종) — 도구로만, 빌드 제외 | MIT | 4.2+ | 26 KB | — |
| 재사용(선택) | Playful Inputs UI Kit | 입력 안내 아이콘 몇 장만 | CC0 | 버전 표기 없음 | 25.7 MB 팩 | — |
| 웹(선택) | Greenlight · Web Export Optimizer · Web Export Doctor | 웹 프리셋·용량·제한 점검 | MIT | 4.5.1+ / 4.7+ | 소형 | 예(일부) |
| 글꼴 | **Noto Sans KR** | 한글 글꼴(웹 빌드 서브셋) | SIL OFL 1.1 | — | — | — |

- **쓰지 않는 것:** Lit(Forward+ 전용)·3D 컴포지터·C#/.NET·GDExtension·대용량 WAV 음악 번들·**JuiceCam**(카메라는 Phantom Camera로 일원화, 화면 흔들림은 Juice로 별도 처리).
- **신규 에셋 7종은 모두 Phase 1에서 설치·해부 후 "채택/폴백"을 확정**한다. 각 에셋의 폴백은 [docs/technical-design.md](docs/technical-design.md) §6, 설치·사용법·라이선스·AI 고지는 [docs/asset-guide.md](docs/asset-guide.md)에 정리돼 있다.
- **CC BY 4.0 크레딧 문구(필수):** `PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free), CC BY 4.0` — 크레딧 화면과 `CREDITS.md`에 넣는다.
- **AI 사용 고지 에셋:** YARD, ForgeJSONGD, Saltmire Spark/Juice, GodotX Label Up, PulseLite UI Sounds, Settings Menu Lite, Typewriter Dialogue Blips, ChiptunePlayer(선택), 웹 도구(일부).

---

## 구현 환경

- **Godot:** 4.8 stable — `/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot`
- **MCP:** godot-ai(4.6.2)를 `~/.config/opencode/opencode.json`에서 활성화했습니다(에디터에 `addons/godot_ai` 플러그인 활성, 웹 빌드 제외).
- **웹 템플릿:** `~/Library/Application Support/Godot/export_templates/4.8.stable/`
- **프로젝트 설정 목표:** 기준 1280×720, stretch `canvas_items` + `expand`, 렌더러 **GL Compatibility**, 웹 프리셋 스레드 없음, 가로 전용(`orientation_guard.gd` 재사용).
- **웹 크기:** 원본 PCK **1560.2KB (1.52MB)** ≤ 3MB, gzip 전체 **10.47MB** ≤ 10.5MB(wasm 약 9.08MB 포함).
- **저장:** `user://lab_detectives_save.json`(사건 기록·도감·해금) + `user://lab_detectives_prefs.cfg`(접근성: 움직임 줄이기·글자 크기 3단계·타자기 속도 4단계·음소거·고대비 테마) + `user://settings.cfg`(Settings Menu Lite).
- **실행·검증 명령:**

  ```bash
  # 1) 에디터에서 열기 (godot-ai MCP가 켜져 있으면 편집기 세션이 자동 연결됩니다)
  "/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot" --editor --path .

  # 2) headless 자동 테스트 5개 스위트 547개 검사
  bash tests/run_all.sh
  #    개별 실행 예
  "/Volumes/ External Drive 256G/Download-Ex/Godot.app/Contents/MacOS/Godot" --headless --path . -s res://tests/test_case_rules.gd

  # 3) 웹 빌드 → build/web/ → 로컬 실행 (8765는 이전 프로젝트 서비스 워커가 남을 수 있어 8766 권장)
  python3 tools/build_web.py
  cd build/web && python3 -m http.server 8766 --bind 127.0.0.1

  # 4) ego-browser 스모크(타이틀 → 사건 선택 → 사건 1 브리핑 캡처)
  bash tools/qa_smoke.sh http://127.0.0.1:8766/

  # 5) (선택) 오디오 다시 합성 / YARD 미러 재생성
  ~/.local/bin/uv run --with soundfile --with numpy python tools/gen_audio.py
  python3 tools/gen_yard_registry.py   # 이후 Godot --import 한 번

  # 6) (선택) GitHub Pages 배포 — 원격 저장소(origin) 설정 후
  bash tools/deploy_pages.sh
  ```

---

## 알려진 한계와 다음 단계

- **구현·웹 빌드·브라우저 QA 완료(v1.0.0).** 자동 테스트 547개 통과, 웹 빌드 크기 목표 달성, ego-browser에서 사건 1~3 완주·기록/설정 유지 확인.
- **배포 완료(2026-12-18):** https://wbmaker2.github.io/lab-detectives/ — GitHub [https://github.com/WBmaker2/lab-detectives](https://github.com/WBmaker2/lab-detectives) (`main` 소스 / `gh-pages` 웹 빌드).
- **아직 하지 않은 것:** 실제 학생 3~5명 플레이테스트, 사람의 손으로 3사건 완주·소리 청취·태블릿 터치 실기기 확인. 소리의 음색·음량 균형은 사람이 들어 보며 최종 확인이 필요합니다.
- **설계 확인 필요 항목:** 사건 1이 한눈에 너무 쉬운지, 시험 3회 제한의 체감 난이도, 노트북 본문 가독성(글자 크기 3단계), 조합 무작위 시도 우회는 실제 플레이테스트에서 확인합니다. 사건 3은 리트머스 1회 + 색표·빨간 병 조합으로 ★★★가 가능합니다(최적 2회 이하 조건 충족).
- **에셋 기록:** 신규 7종 모두 채택(상세 API·충돌 패치는 [docs/asset-anatomy.md](docs/asset-anatomy.md)). YARD는 편집용 미러(B안)로 사용하고 웹 빌드에서는 제외합니다.
- 변경이 생기면 이 파일·[CHANGELOG.md](CHANGELOG.md)·[docs/UPDATELOG.md](docs/UPDATELOG.md)를 함께 갱신합니다.
