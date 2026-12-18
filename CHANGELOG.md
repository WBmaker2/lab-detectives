# 변경 이력 (CHANGELOG)

## v1.0.0 — 2026-12-18 (구현 완료)

### 추가
- **게임 본편:** 사건 3개(사라진 루비 용액·뜨는 달걀과 사라진 소금물·색이 변한 세 병), 수사 데스크(무대·장소 탭·핫스팟·루페·행동 독·증거 노트북·체크리스트), 증거 카드/관찰 메모 팝업, 시험 패널(4종·3회 제한·연출·결과), 심문 패널(3인·말풍선 타자기·증거 제시·"이의 있습니다!" 배너), 지목 패널(오답 축별 메시지·즉시 재지목), 해결 엔딩 대화, 결과 오버레이(별·기록·해금·다음 사건·다시 하기).
- **화면:** 타이틀(밤 과학실 배경·루페·진행도), 사건 선택(해금·최고 별·잠금 사유), 설정(볼륨·음소거·움직임 줄이기·고대비·글자 크기 3단계·타자기 속도 4단계·전체화면·VSync), 크레딧·업데이트 내역, 증거 도감(32장·미발견 힌트), 일시정지, 세로 화면 안내.
- **데이터:** `data/cases.json`(사건 3개·증거 32장·시험 12종·조합 3·모순 4·힌트), `dialogues/*.dialogue` 28개, `data/updates.json`, `data/yard_registries/`(YARD 미러 32개).
- **코드:** `scripts/`(CaseDB·CaseRules·CaseFlow·CaseStateChart·SaveGame·Feel·StageView·StageArt·Lupe·SuspectView·EvidenceCard·TestPanel·InterrogatePanel·AccusePanel·DialogueBridge·ResultOverlay·PauseOverlay·SettingsPanel·CompendiumPanel·CreditsPanel·타이틀/사건 선택/수사 컨트롤러 등), `tests/` 5개 스위트(547개 검사), `tools/`(`build_web.py`, `gen_audio.py`, `gen_yard_registry.py`, `qa_smoke.sh`, `deploy_pages.sh`).
- **에셋 7종:** Dialogue Manager 4.2.0, MarkdownLabel 1.4.0, Phantom Camera 0.12.1.1, Fancy StyleBoxes 1.3.5, ForgeJSONGD 5.1.2, YARD 1.4.0-dev(미러·개발 도구), Godot State Charts 0.22.5 + 선행 프로젝트 재사용 에셋(Saltmire Spark·Juice, GodotX Label Up, PulseLite UI Sounds, Settings Menu Lite, Universal Transition Shader, @icons, Noto Sans KR 서브셋).
- **배포:** GitHub 저장소 [https://github.com/WBmaker2/lab-detectives](https://github.com/WBmaker2/lab-detectives) 생성·푸시(`main`), `tools/deploy_pages.sh`로 웹 빌드를 `gh-pages`에 게시, GitHub Pages 활성화 → https://wbmaker2.github.io/lab-detectives/.
- **오리지널 요소:** 코드 벡터 아트(무대 3종·타이틀·루페·용의자 3인·카드 배지·배너), 합성 OGG 11개(`tools/gen_audio.py`), `CREDITS.md`, `icon.svg`.

### 검증·조정
- 자동 테스트 547개 통과, 웹 빌드 `index.pck` 1.52MB·gzip 전체 10.47MB.
- ego-browser에서 사건 1~3 완주·오답 지목·새로고침 후 기록/설정 유지·도감 32/32·크레딧/업데이트 내역·일시정지 확인. 기록: `docs/final-evidence.md`, `docs/phase3-gate.md`, `docs/asset-anatomy.md`.
- 수정: 오토로드 `Transition`→`SceneTransition`, Phantom Camera 우선순위(0/5/10/50), 지목 선택지 생성 시점, export에서 심문 반응 대사가 기본값으로 고정되던 문제, 결과 오버레이·타이틀 레이아웃, 없는 글리프 교체, 독 버튼 44px.
- 사건 3은 리트머스 1회 + 색표·빨간 병 조합으로 ★★★ 가능(최적 2회 이하 조건 충족).

### 남은 일
- 실제 학생 플레이테스트(3~5명), 사람의 손으로 3사건 완주·소리 청취·태블릿 터치 실기기 확인.

## v0.1.0 — 2026-12-18 (설계 단계, 구현 전)

### 추가
- 프로젝트 폴더 `lab-detectives/`와 설계 문서 세트:
  - `docs/intake.md` — 사용자 결정·기본값·학습 목표·과목/플랫폼 제약·적합성 검사
  - `docs/design-brief.md` — 한 페이지 디자인 브리프(한 문장·동사·루프 계약·실패·보상·공간·범위·아트 방향·체크)
  - `docs/learning-loop-contract.md` — 학습 루프 계약, 조항별 증명 표, 사건 1 시험·조합·모순·지목·별 규칙, 우회/제거 검사, 전이 과제, 6가지 테스트
  - `docs/level-plan.md` — 사건 3개 캠페인 계획, 사건 1 전체 데이터(장소 3·핫스팟 10·증거 12·시험 4종·조합 1·모순 2단계·지목), 사건 2·3 데이터, 첫 30초, Teach-Test-Twist, 텔레그래프
  - `docs/technical-design.md` — 구조, 화면 흐름, `cases.json`·세이브 스키마, `CaseDB`·`CaseRules`·`case_flow`, 신규 에셋 7종 사용 전략·폴백, 접근성·입력·설정, 웹 빌드, headless 테스트, 위험
  - `docs/asset-guide.md` — 에셋 설치 절차, 신규·재사용 에셋의 역할·사용법·라이선스·AI 고지·CC BY 4.0 크레딧 문구
  - `docs/implementation-plan.md` — Phase 0~6 단계별 수업 교재(Step별 할 일·확인·게이트), 새 세션 시작 프롬프트, Phase별 프롬프트, 자주 막히는 지점, 진행 체크리스트
  - `docs/playtest-script.md` — 플레이테스트 준비·과제·관찰 기록표·6가지 통합 테스트 증거표·마무리 질문
- 프로젝트 안내 `README.md`, 업데이트 내역 `docs/UPDATELOG.md`, 이 `CHANGELOG.md`.

### 결정
- 게임: **과학 수사대: 사라진 용액 (Lab Detectives)** — 추리 어드벤처/비주얼 노벨 교육용 웹 게임 (Godot 4.8 / GDScript / GL Compatibility / 한국어).
- 위치: `/Volumes/ External Drive 256G/Dev2/godot/lab-detectives/` — **네 번째 구현 추천 앱**.
  - 앞의 세 추천 앱(분수 젬 마스터 → 분수 마법 카드 배틀: 균형의 탑 → 분수 비트: 박자 속 분수)은 모두 구현·배포 완료. 추천 순서 4번의 두 후보 중 아이디어 6(분수 비트)을 세 번째로 썼으므로 **아이디어 7(과학 수사대)**을 네 번째로 선택.
- 핵심 규칙: 시험 3회 제한(최적 2회) 안에서 물질의 성질을 근거로 시험을 고르고, 증거 카드 두 장 조합·용의자 모순 잡기로 **증거 3장**(시험 1 + 조합 1 + 모순 1)을 모아 범인·숨긴 곳·증거를 지목. 오답은 게임오버가 아니라 축별 모순 한 줄 + 즉시 다시 지목.
- 대상: 초5~중1(중심 초5~6) 과학 — 물질의 성질(용해도·요오드 반응·자성·지시약 색·밀도·산과 염기)과 증거 해석·논리적 추론.
- 캠페인: 사건 3개 — ① 사라진 루비 용액(용해도·요오드·자성·지시약 색, 6~8분) → ② 뜨는 달걀과 사라진 소금물(밀도) → ③ 색이 변한 세 병(산·염기, 전이). 앞 사건 ★1 이상으로 다음 사건 해금. 증거 도감 32장(12·10·10장).
- 별: ★1 해결 / ★2 해결 + 오답 0회 / ★3 해결 + 오답 0회 + 시험 최적 횟수(2회) 이하. 게임오버 없음.
- 신규 에셋 7종: **Dialogue Manager**(브리핑·심문·엔딩 대화) · **YARD**(증거 데이터베이스) · **Godot State Charts**(수사 흐름 상태 차트) · **MarkdownLabel**(증거 노트북) · **Phantom Camera**(장소·핫스팟 포커스) · **ForgeJSONGD**(세이브 직렬화) · **Fancy StyleBoxes**(패널·카드). 모두 MIT(Phase 1에서 설치·해부 후 채택/폴백 확정, 폴백 경로 문서화).
- 재사용: 선행 프로젝트 3개의 `feel.gd`·`user_settings.gd`·`scene_transition.gd`·`orientation_guard.gd`·`ui_kit.gd`·`credits_panel.gd`·`tools/build_web.py`·`tests/` 패턴 + Saltmire Spark/Juice, GodotX Label Up, PulseLite UI Sounds(소리 CC BY 4.0), Universal Transition Shader, Settings Menu Lite, @icons, Typewriter Dialogue Blips, ChiptunePlayer·gdfxr(선택).
- 접근성·플랫폼: 가로 전용(기준 1280×720), PC 웹(키보드·마우스) + 태블릿 가로(터치), 웹 스레드 없음, Noto Sans KR 서브셋, 글자 크기 3단계·타자기 속도 4단계(느리게/보통/빠르게/즉시)·움직임 줄이기·고대비 테마(선택)·일시정지·음소거. "화면 속 가상 실험" 안내.
- 규모 목표: 원본 PCK 3MB 이하, gzip 전체 10.5MB 이하(wasm 약 9MB 포함). 계정·서버·광고·분석 없음, `user://` 로컬 저장만.

### 다음 단계
- 새 세션에서 `docs/implementation-plan.md` §0.1의 시작 프롬프트로 Phase 0부터 구현 시작(게임 코드는 아직 없음).
- Phase 2~3에서 사건 1이 너무 쉬운지·시험 3회 제한이 빡빡한지·조합 무작위 시도 우회를 실측하고, Phase 6에서 실제 학생 플레이테스트(3~5명)를 진행한다.
