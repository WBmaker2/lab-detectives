# 에셋 가이드 — 과학 수사대: 사라진 용액

> 이 게임에서 쓰는 에셋 스토어 에셋의 **역할·설치·사용법·라이선스**를 한곳에 정리한 문서입니다.
> 스토어 정보는 2026-12-15 카탈로그 스냅샷 기준([카탈로그 README](../../godot-asset-store/README.md)). 정확한 함수 인자는 **설치 후 각 애드온의 README/스크립트에서 한 번 더 확인**합니다.
> 작성일: 2026-12-18

---

## 0. 공통 설치 절차 (모든 플러그인 공통)

1. 스토어 페이지에서 **Download** → zip 저장 → 풀기.
2. zip 안의 `addons/<플러그인>/` 폴더를 내 프로젝트 `res://addons/`에 복사한다.
   - 결과가 `res://addons/conductor/...`가 아니라 `res://addons/<이름>/plugin.cfg` 구조여야 한다. `addons/addons/...`가 되면 한 겹 빼기.
3. Godot: `Project → Project Settings → Plugins` 탭에서 해당 플러그인 **On**.
4. `Project → Project Settings → Globals(Autoload)`에서 오토로드(`Spark`, `Juice`, `GodotxLabelUp`, `PulseLiteUI`, `DialogueManager` 등)를 확인한다.
5. 코드에서 호출 → **F5 실행**으로 눈으로 확인한다. **한 번에 하나씩.**
6. 크레딧 기록: `CREDITS.md`와 크레딧 화면에 에셋 이름·제작자·라이선스·URL을 적는다.

> **환경 주의:** GL Compatibility(웹). C# 전용·GDExtension·Forward+ 전용(Lit, 3D 컴포지터)은 쓰지 않는다.
> **선행 프로젝트 재사용:** `godot/fraction-gems`·`opencode/fractional-spire`·`godot/fraction-beat`에서 검증한 `feel.gd`·`user_settings.gd`·`scene_transition.gd`+셰이더·`orientation_guard.gd`·`ui_kit.gd`·`pulse_ring.gd`·`credits_panel.gd`+`updates.json`·`audio.gd`·`tools/build_web.py`·`tools/qa_smoke.sh`·`tests/*.gd`를 복사·개조해 시작한다.

---

## 1. 에셋 한눈에 보기

| 구분 | 에셋 | 역할 | 라이선스 | Godot | 크기 | AI 고지 |
| --- | --- | --- | --- | --- | ---: | :---: |
| **신규 코어** | [Dialogue Manager](https://store.godotengine.org/asset/nathanhoad/dialogue-manager/) | 브리핑·심문·모순·엔딩 대화(에디터 편집·분기·타자기) | MIT | 4.6+ | 260 KB | — |
| **신규 코어** | [YARD — Yet Another Resource Database](https://store.godotengine.org/asset/elliotfontaine/yard-yet-another-resource-database/) | 증거·시험·단서 데이터베이스(표 편집·레지스트리·런타임 조회) | MIT | 4.4–4.8.x | 442 KB | 예 |
| **신규 코어** | [Godot State Charts](https://store.godotengine.org/asset/godotneers/godot-state-charts/) | 사건 흐름 상태 차트(조사→시험→모순→지목→결과) | MIT | 4.0.4+ | 1.03 MB | — |
| **신규 코어** | [MarkdownLabel](https://store.godotengine.org/asset/daenvil/markdownlabel/) | 증거 노트북 본문·시험 기록 Markdown 렌더링 | MIT | 4.2+ | 198 KB | — |
| **신규 코어** | [Phantom Camera](https://store.godotengine.org/asset/ramokz/phantom-camera/) | 2D 장소·핫스팟 포커스 카메라(부드러운 이동·줌) | MIT | 4.4.1+ | 871 KB | — |
| **신규** | [ForgeJSONGD](https://store.godotengine.org/asset/eitanbariboa/jsonclassconverter/) | `SaveData` 클래스 ↔ JSON 저장·복원 | MIT | 4.8+ | 138 KB | 예 |
| **신규** | [Fancy StyleBoxes](https://store.godotengine.org/asset/mellowdye/fancy-styleboxes/) | 증거 카드·노트북·대화·결과 패널 스타일 | MIT | 4.4+ | 37 KB | — |
| 재사용(필) | [Saltmire Spark](https://store.godotengine.org/asset/saltmire/saltmire-spark/) | 카드 획득·조합·모순 폭발 파티클 | MIT | 4.6+ | 소형 | 예 |
| 재사용(필) | [Saltmire Juice](https://store.godotengine.org/asset/saltmire/saltmire-juice/) | "이의 있습니다!" 흔들림·히트스톱·플래시 | MIT | 4.6+ | 소형 | 예 |
| 재사용(필) | [GodotX Label Up](https://store.godotengine.org/asset/paulo/godotx-label-up/) | "새 증거!" "모순!" "새 사실!" 플로팅 텍스트 | MIT | 4.5+ | 18 KB | 예 |
| 재사용(필) | [PulseLite UI Sounds](https://store.godotengine.org/asset/bigshadex/pulselite-ui-sounds-free-button-menu-sfx-autoload/) | 버튼·보상·해금 UI 사운드 | 스크립트 MIT + 소리 **CC BY 4.0** | 4.7+ | 584 KB | 예 |
| 재사용(필) | [Universal Transition Shader](https://store.godotengine.org/asset/cashew-olddew/universal-transition-shader/) | 타이틀·사건 선택·수사 전환 2D 와이프 | CC0 | 4.4+ | 2 KB | — |
| 재사용(필) | [Settings Menu Lite](https://store.godotengine.org/asset/exiforever/settings-menu-lite/) | 볼륨·전체화면·VSync 저장 | MIT | 4.2+ | 26 KB | 예 |
| 재사용 | [Typewriter Dialogue Blips](https://store.godotengine.org/asset/yetiancai/typewriter-dialogue-blips/) | 타자기 대화 블립 소리(OGG, CC0) | MIT | 4.3+ | 18 KB | 예 |
| 재사용 | [@icons — Custom node icons](https://store.godotengine.org/asset/voxy/at-icons/) | 증거 종류·설정·힌트·잠금 SVG 아이콘 | MIT | 4.6+ | 4.9 MB 팩 | — |
| 재사용(선택) | [ChiptunePlayer](https://store.godotengine.org/asset/kx-studios/chiptune-player/) | 수사·해결 BGM(코드 합성) | MIT | 4.0–4.x | 41 KB | 예 |
| 재사용(선택) | [gdfxr](https://store.godotengine.org/asset/timothyqiu/gdfxr/) | 효과음 생성(거품·클릭·모순·종) | MIT | 4.2+ | 26 KB | — |
| 재사용(선택) | [Playful Inputs UI Kit](https://store.godotengine.org/asset/head-quarters/playful-inputs-ui-kit/) | 입력 안내 아이콘 몇 장만 | CC0 | 버전 표기 없음 | 25.7 MB 팩 | — |
| 웹(선택) | [Greenlight](https://store.godotengine.org/asset/impact-cores/greenlight-web-export-toolkit/) · [Web Export Optimizer](https://store.godotengine.org/asset/imori-studio/web-export-optimizer/) · [Web Export Doctor](https://store.godotengine.org/asset/milos-njezic/web-export-doctor/) | 웹 프리셋·용량·제한 점검 | MIT | 4.5.1+ / 4.7+ | 소형 | 예(일부) |

> **v1 필수 최소 세트:** Dialogue Manager · MarkdownLabel · Phantom Camera · Saltmire Spark·Juice · GodotX Label Up · PulseLite UI Sounds · Universal Transition Shader · Settings Menu Lite + 대화/배경은 코드 벡터. YARD·State Charts·ForgeJSONGD·Fancy StyleBoxes·ChiptunePlayer·gdfxr는 Phase 1/3~4에서 하나씩 확인·채택(폴백 있음).
> **쓰지 않는 것:** Lit(Forward+ 전용), 3D 컴포지터, C#·GDExtension 에셋, 대용량 WAV 음악 번들, JuiceCam(카메라는 Phantom Camera로 일원화).

---

## 2. 신규 에셋 상세

### 2.1 Dialogue Manager (MIT, 4.6+, 260KB) — 대화·심문
- **무엇:** 에디터에서 편집하는 분기 대화 애드온. 스크립트처럼 대화 작성, 번역, 문법 검사·상세 오류, GDScript/C# 지원, 상태 비저장 런타임, `DialogueLabel`(타자기·일시정지·속도), `DialogueResponsesMenu`, 대화 디버거.
- **이 게임에서:** 사건 브리핑(루페+사건 설명), 용의자 3인 심문(기본 진술·증거 제시 반응·모순 성공), 해결 엔딩. `res://dialogues/<dialogue_id>.dialogue` — `cases.json`의 `dialogue_id`와 1:1.
- **사용 패턴:** fractional-spire에서 검증한 방식 그대로 — 대화 파일 로드 → `DialogueLabel`류 노드에 라인 진행 → 타자기 완성/다음(클릭·Enter) → 종료 신호로 `case_flow`에 복귀. 타자기 블립 소리는 Typewriter Dialogue Blips의 OGG 1~3개를 복사해 사용.
- **라이선스:** MIT.

### 2.2 YARD — Yet Another Resource Database (MIT, 4.4–4.8.x, 442KB, AI 고지) — 증거 데이터베이스
- **무엇:** 리소스 컬렉션을 **스프레드시트 같은 표**로 편집하고 런타임에 조회하는 플러그인. 레지스트리 = 작은 `.tres`에 ID만 저장(리소스 본체는 로드 시점 제어), 문자열 안정 ID 참조, 특정 Resource 하위 클래스 제한, 디렉터리 동기화, 속성 필터(로드 없이), `@export_custom` 드롭다운.
- **이 게임에서(채택 전략 — Phase 1 해부 후 확정):**
  - **A(권장 심화):** `EvidenceDef`·`TestDef`·`HotspotDef` 같은 Resource 클래스를 만들고 YARD 레지스트리 표로 편집·런타임 조회. → 에디터에서 증거 카드 목록을 표로 관리하는 학습.
  - **B(현실 폴백):** 런타임 원본은 `data/cases.json`(`CaseDB` 로더). YARD는 **증거·단서 표를 편집하는 도구**로만 사용(게임 런타임 의존 최소화).
  - 어느 쪽이든 **참조 무결성 검증 테스트(`test_case_db.gd`)** 를 둔다.
- **설치:** `addons/yard` 복사 → Plugins On → 에디터 탭에서 레지스트리 생성(Phase 1에서 실제 UI·API 이름을 `docs/asset-anatomy.md`에 기록).
- **라이선스:** MIT · **AI 고지**.

### 2.3 Godot State Charts (MIT, 4.0.4+, 1.03MB) — 수사 흐름 상태 차트
- **무엇:** Godot 노드·시그널 방식의 상태 차트 확장. 선언적 전환·가드 표현식·시간 지연 전환, 에디터 오류 검사, 실행 중 상태 디버그 뷰, 비활성 상태는 갱신 안 함, 일시정지 준수. GDScript/C#.
- **이 게임에서:** `BRIEFING → INVESTIGATING → ACCUSING → (INVESTIGATING | ENDING → RESULT)` 흐름과 하위 모드(노트북 browse/combine/present, 시험 선택)를 상태 차트로 표현.
- **채택 전략:** Phase 1에서 설치·해부 후 API(전환 트리거·가드 속성 설정)가 단순하면 채택, 부담스러우면 `case_flow.gd`의 enum 상태 머신으로 폴백(결정을 `docs/asset-anatomy.md`에 기록).
- **라이선스:** MIT.

### 2.4 MarkdownLabel (MIT, 4.2+, 198KB) — 증거 노트북
- **무엇:** `RichTextLabel`을 확장해 **Markdown**으로 텍스트를 표시하는 Control 노드. `markdown_text`에 Markdown을 쓰거나 `display_file`로 `.md` 파일을 불러온다. Markdown에 없는 BBCode 태그(`[color]` 등)도 그대로 사용 가능.
- **이 게임에서:** 증거 카드 본문(굵게·목록·인용·표), 시험 기록, 루페 힌트. 사건 데이터의 `body_md`가 그대로 들어간다. 코드로 생성한 카드 모달/노트북 뷰에서 인스턴스화.
- **주의:** 긴 본문은 ScrollContainer 안에 넣고, 글자 크기 3단계·줄 간격을 테스트. 링크 클릭·표 렌더링은 Phase 1에서 확인.
- **라이선스:** MIT.

### 2.5 Phantom Camera (MIT, 4.4.1+, 871KB) — 장소·증거 포커스 카메라
- **무엇:** Unity Cinemachine에서 영감을 받은 카메라 애드온. Camera2D/Camera3D의 추적·주시, 감쇠 이동, 여러 대상 프레이밍, 다른 PhantomCamera 노드로의 전환·보간을 노드로 단순화. 2D·3D 모두 지원. 스토어 추천 82개로 전체 1위.
- **이 게임에서:** 실험대·시약장·복도 장소 간 부드러운 이동, 핫스팟 클릭 시 그 위치로 줌인(증거 카드 확인 후 원위치). 카메라 흔들림은 Phantom이 아니라 Juice로 별도 처리하고, **JuiceCam은 사용하지 않는다**(카메라 제어 일원화).
- **Phase 1 확인:** 2D용 PhantomCamera 노드 종류·전환(priority/tween) API·한계. 부담스러우면 Tween 기반 Camera2D 포커스로 폴백.
- **라이선스:** MIT.

### 2.6 ForgeJSONGD (MIT, 4.8+, 138KB, AI 고지) — 세이브 직렬화
- **무엇:** GDScript/C# 클래스를 JSON 한 줄로 저장·복원. 중첩 객체·배열·딕셔너리·enum·상속·Vector2·Color·Transform3D 처리, JSON 스키마 검증·비교·패치, 선택적 암호화(`store_json_file`/`json_file_to_class`에 키). 플러그인 활성화 불필요(전역 클래스 등록).
- **이 게임에서:** `SaveData`(version·cases·unlocked_cases·compendium)를 `class_to_json`/`json_to_class`(또는 파일 함수)로 저장·복원. Phase 1에서 정확한 함수 시그니처를 설치본에서 확인, 기대와 다르면 순수 JSON(`FileAccess`+`JSON`)으로 폴백.
- **라이선스:** MIT · **AI 고지**.

### 2.7 Fancy StyleBoxes (MIT, 4.4+, 37KB) — 패널·카드 스타일
- **무엇:** `StyleBoxFlat`과 `StyleBoxTexture`의 장점을 합친 확장 StyleBox. 배경 텍스처가 있는 둥근 패널, 테두리 텍스처, 다중 테두리, 스쿼클·베벨·스쿱·노치 코너, 머티리얼(실험적).
- **이 게임에서:** 크림색 증거 카드·노트북 패널·대화 상자·결과 패널. Phase 1에서 플러그인 On 후 StyleBox 리소스 생성법 확인, 부담스러우면 `ui_kit.gd`의 StyleBoxFlat 폴백.
- **라이선스:** MIT.

---

## 3. 재사용 에셋 — 선행 프로젝트에서 검증한 사용법

### 3.1 Saltmire Spark (MIT, 4.6+, AI 고지)
- 오토로드 `Spark`. `Spark.at(노드, "explode")` / `Spark.burst(좌표)` (프리셋 spark, hit, explode, pickup, dust, confetti; dict로 색·개수·속도 덮어쓰기).
- 이 게임: 증거 카드 획득 `pickup`, 조합 성공 `confetti`/`spark`, **"이의 있습니다!"** `explode`, 해결 `confetti`.

### 3.2 Saltmire Juice (MIT, 4.6+, AI 고지)
- 오토로드 `Juice`. 트라우마 기반 흔들림·히트스톱·스프라이트 플래시·스케일 팝. **실제 함수명은 설치 후 `addons/saltmire_juice/`에서 확인해 `feel.gd`에 래핑.**
- 이 게임: "이의 있습니다!" 순간(짧게 강한 흔들림+히트스톱+플래시), 사건 해결(약하게), 오답 지목(작게). `움직임 줄이기`면 전부 끔.

### 3.3 GodotX Label Up (MIT, 4.5+, AI 고지)
- 오토로드 `GodotxLabelUp`. `show(월드좌표, 문구, 스타일)` / `show_xy(x, y, 문구, 스타일)`. 내장 스타일 XP·Gold·Damage·Critical·Heal·Fire·Ice·Poison 등.
- 이 게임: `새 증거!`, `새 사실!`, `모순!`, `+1 카드`, `별 3개!` (풍선/패널 문구와 중복되지 않게 절제).

### 3.4 PulseLite UI Sounds (스크립트 MIT / 소리 CC BY 4.0, 4.7+, 584KB, AI 고지)
- 오토로드 `PulseLiteUI`. `PulseLiteUI.wire_buttons(self)`, `PulseLiteUI.play("coin_pickup" / "reward" / "level_up" / "error" / "transition")`.
- **CC BY 4.0 크레딧 문구(필수):** `PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free), CC BY 4.0`

### 3.5 Universal Transition Shader (CC0, 4.4+) · Settings Menu Lite (MIT, 4.2+, AI 고지) · @icons (MIT, 4.6+) · Typewriter Dialogue Blips (MIT, 4.3+, AI 고지)
- `scene_transition.gd`+`universal_transition.gdshader` / `SettingsManager`+`user_settings.gd`(움직임 줄이기·글자 크기·**타자기 속도**·음소거) / `art/icons/`에 필요한 SVG만 / 대화 블립 OGG를 `sounds/dialogue_blip.ogg`로 복사.

### 3.6 ChiptunePlayer (MIT, 4.0–4.x, 41KB, AI 고지) · gdfxr (MIT, 4.2+) · Playful Inputs UI Kit (CC0, 선택)
- ChiptunePlayer: 수사(잔잔한 미스터리)·모순/해결(빠른 전환) BGM 2~3곡 코드 합성(또는 직접 합성 OGG). gdfxr: 거품·자석·클릭·모순 종·정답 징글 효과음 → WAV 저장 후 OGG 변환, gdfxr 플러그인은 빌드 제외. Playful Inputs UI Kit: 입력 안내가 필요할 때 SVG 몇 장만 복사.

---

## 4. 웹 내보내기 (Phase 6)

| 도구 | 역할 | 사용 메모 |
| --- | --- | --- |
| **`tools/build_web.py`** (선행 프로젝트 복사·개조) | 런타임만 클린 복사, Noto Sans KR 서브셋, `lang="ko"`, 테스트·문서·gdfxr·godot_ai 제외, 크기 리포트 | 기본 경로 |
| **Greenlight** (MIT, 4.5.1+, AI) | 웹 프리셋 점검 | 선택 |
| **Web Export Optimizer** (MIT, 4.7+, AI) | 용량 범주별 분석·미사용 자산 표시 | 선택 |
| **Web Export Doctor** (MIT, 4.7+, AI) | itch.io 200/500MB 제한 검사 | 선택 |

---

## 5. 라이선스·크레딧 정리 (크레딧 화면·`CREDITS.md`에 넣을 문구)

```
과학 수사대: 사라진 용액 (Lab Detectives)
- Dialogue Manager by Nathan Hoad — MIT License
- YARD — Yet Another Resource Database by Elliot Fontaine — MIT License (AI tools used)
- Godot State Charts by Godotneers — MIT License
- MarkdownLabel by Daenvil — MIT License
- Phantom Camera by Ramokz — MIT License
- ForgeJSONGD by EiTaNBaRiBoA — MIT License (AI tools used)
- Fancy StyleBoxes by MellowDye — MIT License
- Saltmire Spark / Juice by saltmire — MIT License (AI tools used)
- GodotX Label Up by Paulo Coutinho — MIT License (AI tools used)
- PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free) — CC BY 4.0 (scripts MIT)
- Universal Transition Shader by Cashew OldDew — CC0 1.0
- Settings Menu Lite by eXiForever — MIT License (AI tools used)
- Typewriter Dialogue Blips by yetiancai — MIT License (blip sounds CC0)
- @icons by Voxy — MIT License
- ChiptunePlayer by Kx Studios — MIT License (AI tools used)
- gdfxr by Haoyu Qiu — MIT License (sfxr by DrPetter)
- Playful Inputs UI Kit by Head Quarters — CC0 1.0
- Greenlight / Web Export Optimizer / Web Export Doctor — MIT License (optional tools)
- Noto Sans KR by Google — SIL Open Font License 1.1 (웹 빌드 서브셋)
- 배경·인물·실험 도구·증거 카드·사운드(합성): 이 프로젝트 오리지널
- Godot Engine © Juan Linietsky, Ariel Manzur and contributors — MIT License
```

- **화면 속 가상 실험 안내(필수):** "이 게임의 실험은 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요."
- **AI 사용 고지 에셋:** YARD, ForgeJSONGD, Saltmire Spark/Juice, GodotX Label Up, PulseLite, Settings Menu Lite, Typewriter, ChiptunePlayer(선택), 웹 도구. `CREDITS.md`에 기록.
- **CC BY 4.0:** PulseLite 소리 — 위 문구 필수.
- **CC0 / MIT:** 자유 사용·수정·상업 이용 가능, 라이선스·저작권 표시 유지.
