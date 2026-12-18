# 신규 에셋 해부 — 과학 수사대: 사라진 용액 (Phase 1)

> 2026-12-18 · Godot 4.8.stable · 실제 설치본을 `--headless --import`와 `tests/test_assets.gd`(51개 검사)로 확인한 결과.
> 원칙: 플러그인 API 직접 호출은 `feel.gd`(연출)·`dialogue_bridge.gd`(대화)·`case_controller.gd`(카메라/차트)·`save_game.gd`(저장)에만 둔다.

## 1. 한눈에 보기

| 에셋 | 설치 위치 | 버전 | 채택 | 이 게임에서 하는 일 |
| --- | --- | --- | --- | --- |
| **Dialogue Manager** | `addons/dialogue_manager/` | 4.2.0 (MIT, Nathan Hoad) | **채택** | `dialogues/<id>.dialogue` 28개 큐 — 브리핑·심문·모순·엔딩. `dialogue_bridge.gd`가 `get_next_dialogue_line`으로 진행 |
| **MarkdownLabel** | `addons/markdownlabel/` | 1.4.0 (MIT, Daenvil) | **채택** | 증거 카드 본문·노트북 상세·시험 결과·힌트 Markdown 렌더(`markdown_text`) |
| **Phantom Camera** | `addons/phantom_camera/` | 0.12.1.1 (MIT, Ramokz) | **채택** | 수사 화면 Camera2D + PhantomCameraHost + PhantomCamera2D 3~5대: 장소 전환·핫스팟 포커스(priority 전환) |
| **Fancy StyleBoxes** | `addons/StyleboxFancy/` | 1.3.5 (MIT, MellowDye) | **채택** | `StyleBoxFancy`+`StyleBorder` 크림 카드·노트북·대화·결과 패널 테두리 |
| **ForgeJSONGD** | `addons/ForgeJSONGD/` | 5.1.2 (MIT, EiTaNBaRiBoA · AI 고지) | **채택** | `SaveData`(version·cases·unlocked_cases·compendium) ↔ `user://lab_detectives_save.json` |
| **YARD** | `addons/yard/` | 1.4.0-dev (MIT, Elliot Fontaine · AI 고지) | **B안 채택** | 런타임 원본은 `cases.json`(`CaseDB`). YARD 레지스트리 `data/yard_registries/evidence_registry.tres`는 32개 `EvidenceDef` 미러(표 편집용) — 정합성 테스트, 웹 빌드 제외 |
| **Godot State Charts** | `addons/godot_state_charts/` | 0.22.5 (MIT, Jan Thomä 외) | **채택** | `CaseStateChart`가 `BRIEFING→INVESTIGATING⇄ACCUSING→ENDING→RESULT`(+restart)를 선언적 차트로 거울 반영, `state_entered` 신호로 HUD 갱신 |

재사용(선행 프로젝트 검증본): Saltmire Spark·Juice, GodotX Label Up, PulseLite UI Sounds 1.2, Settings Menu Lite, Universal Transition Shader, @icons 일부, `feel.gd`·`user_settings.gd`·`scene_transition.gd`·`orientation_guard.gd`·`high_contrast_overlay.gd` 패턴.

## 2. 실제 API 메모 (설치본에서 확인)

### Dialogue Manager 4.2.0
- 오토로드: `DialogueManager="*res://addons/dialogue_manager/dialogue_manager.gd"`.
- 파일: `res://dialogues/<cue>.dialogue`, 문법 `~ cue_id` / `화자: 대사` / `=> END`. 한 파일에 큐 하나씩 두어 `cases.json`의 `dialogue_id`와 1:1.
- `load("res://dialogues/c1_brief.dialogue")` → `DialogueResource`.
- `await DialogueManager.get_next_dialogue_line(resource, "c1_brief")` → `DialogueLine`(`id`, `next_id`, `character`, `text`, `responses`, `time`). 다음 줄은 `line.next_id`로 다시 호출, 끝이면 `null`.
- `DialogueLabel` 스크립트: `addons/dialogue_manager/nodes/dialogue_label/dialogue_label.gd`.
- 이 게임: `dialogue_bridge.gd`가 큐 파일을 읽어 Dialogue Manager로 줄 목록을 얻고, 실패(임포트 누락 등)하면 같은 `.dialogue` 파일을 직접 파싱하는 폴백을 쓴다. 타자기 속도는 `SettingsData.char_delay()`(느리게/보통/빠르게/즉시).

### MarkdownLabel 1.4.0
- `markdownlabel.gd`: `@tool class_name MarkdownLabel extends RichTextLabel`. `@export var markdown_text`, `automatic_links`(기본 true — 원격 이미지 요청을 막으려면 false), `assume_https_links`, `h1`~`h6` 포맷, `display_file(path)`.
- `bbcode_enabled`는 자동 true. `get_parsed_text()`, `get_content_height()` 사용 가능.
- 지원: `**굵게**`, `*기울임*`, `# 제목`, `- 목록`, `>` 인용, 표, 코드. 이 게임 본문은 제목·굵게·목록·인용만 사용.
- 주의: 긴 본문은 `ScrollContainer`+`fit_content=true`로 스크롤. `custom_minimum_size`를 줘야 줄바꿈이 자연스럽다.

### Phantom Camera 0.12.1.1
- 오토로드 **필수**: `PhantomCameraManager="*res://addons/phantom_camera/scripts/managers/phantom_camera_manager.gd"` (에디터 플러그인이 자동 추가하지만 `project.godot`에 명시).
- `Camera2D`의 자식으로 `PhantomCameraHost` 노드(`res://addons/phantom_camera/scripts/phantom_camera_host/phantom_camera_host.gd`, `process_priority = 300`)가 있어야 한다.
- `PhantomCamera2D`(`scripts/phantom_camera/phantom_camera_2d.gd`)는 `extends Node2D`. `priority`가 가장 높은 것이 활성. `position`, `zoom`, `follow_mode`(NONE/GLUED/…), `follow_target`, `tween_resource: PhantomCameraTween`(`duration`, `transition`, `ease`) 로 부드럽게 이동. 신호 `became_active`, `became_inactive`, `tween_completed`.
- 이 게임: `case_backdrop` 안에 Camera2D(PhantomCameraHost 자식) + 장소별·핫스팟별 `PhantomCamera2D`(우선순위 10·20·30) → 위치 전환은 priority만 올린다. 화면 흔들림은 `Camera2D`에 Juice로 별도.

### Fancy StyleBoxes 1.3.5
- 플러그인 폴더 이름은 `StyleboxFancy`(cfg의 name은 `StyleboxFancy`). 클래스: `StyleBoxFancy extends StyleBox`, `StyleBorder extends Resource`.
- `StyleBoxFancy`: `color`, `corner_radius_top_left/right/bottom_left/bottom_right`, `corner_detail`, `borders: Array[StyleBorder]`, `shadow_enabled` 등. `StyleBorder`: `color`, `width_left/top/right/bottom`, `inset_*`, `blend`.
- `borders`는 타입 배열(`Array[StyleBorder]`)이라 `var arr: Array[StyleBorder] = [b]; sb.borders = arr`로 대입.
- `PanelContainer.add_theme_stylebox_override("panel", sb)`로 적용.

### ForgeJSONGD 5.1.2
- 플러그인 활성화 불필요(전역 클래스 `ForgeJSONGD`).
- `ForgeJSONGD.class_to_json(obj) -> Dictionary`, `json_to_class(Script, dict) -> Object`, `class_to_json_string(obj)`, `json_string_to_class(Script, str)`, `store_json_file(path, dict, key="") -> bool`(원자적 쓰기), `json_file_to_class(Script, path)`, `json_file_to_dict(path)`.
- 이 게임: `SaveData`(`scripts/save_data.gd`)는 `version: int`, `cases: Dictionary`, `unlocked_cases: Array`, `compendium: Dictionary`. `SaveGame._data_to_dict()`가 `class_to_json` 결과를 쓰고 실패 시 순수 딕셔너리 폴백.

### YARD 1.4.0-dev (저장소 최신 / 스토어 1.3.2와 같은 런타임 API)
- `registry.gd`: `@tool class_name Registry extends Resource`. 런타임: `size()`, `is_empty()`, `get_all_string_ids()`, `get_all_uids()`, `has(id)`, `get_uid(id)`, `load_entry(id) -> Resource`, `load_all_blocking()`, `filter(property, criterion_or_predicate)`, `where({prop: value})`.
- `.tres` 형식: `_version = 2`, `_class_restriction`, `_uids_to_string_ids`, `_string_ids_to_uids`, `_property_index`. 각 항목 리소스는 헤더에 `uid="uid://…"`가 있고, **생성 후 `--import`를 한 번 돌려 UID 캐시에 등록해야** `load_entry`가 찾는다.
- 이 게임(B안): `tools/gen_yard_registry.py`가 `cases.json`에서 32개 `EvidenceDef`(`scripts/evidence_def.gd`) `.tres`와 `evidence_registry.tres`를 만든다. `tests/test_assets.gd`가 32개 제목·종류·본문·힌트 일치 확인. `YardBridge`로 조회. 웹 빌드에서는 `addons/yard`·`scripts/yard_bridge.gd`·`data/yard_registries`를 제외(런타임 미의존).

### Godot State Charts 0.22.5
- 플러그인 경로 `res://addons/godot_state_charts/plugin.cfg`. 클래스: `StateChart`, `CompoundState`, `AtomicState`, `Transition`, `ExpressionGuard`.
- `StateChart`는 **정확히 1개의 자식 상태**를 가져야 하고, 초기 상태는 `_ready` 다음 프레임(deferred)에 진입한다. `CompoundState.initial_state`는 자기 기준 상대 NodePath.
- 전환 `Transition`은 상태의 자식으로 두고 `to`는 **전환 노드 기준 상대 NodePath**(`transition.get_path_to(target_state)`), `event: StringName`. 이벤트는 `stateChart.send_event(&"event")`.
- 상태 신호: `state_entered`, `state_exited` (`StateChartState`). 전환·상태 진입은 같은 프레임에 동기 처리된다.
- 이 게임: `scripts/case_state_chart.gd`의 `CaseStateChart`가 차트를 코드로 구성하고 `CaseFlow.state_changed` → `notify(from, to)`로 이벤트 전달. `state_entered` 신호로 HUD·루페 상태 갱신. (규칙·상태 원본은 여전히 순수 `CaseFlow` — headless 테스트 가능.)

## 3. 충돌·패치 기록 (업스트림 수정 대신 최소 패치)

| 문제 | 원인 | 처리 |
| --- | --- | --- |
| 자동 로드 이름 `Transition` 충돌 | State Charts가 `class_name Transition` 정의 | 우리 오토로드를 `SceneTransition`으로 변경 |
| YARD가 vendored MarkdownLabel을 preload → 타입 충돌 | YARD `editor_only/classes/markdownlabel/*`가 MarkdownLabel 1.4.0의 `H1Format` 등 전역 클래스와 이름 충돌 | YARD의 vendored 폴더 삭제, `editor_only/namespace.gd`의 `MarkdownLabel`을 `res://addons/markdownlabel/markdownlabel.gd`로, `readme_window.tscn`·`update_install_window.tscn`의 ext_resource 경로·UID 교체 |
| YARD README/업데이트 창 스크립트 오류 | MarkdownLabel 1.4.0에 없는 `code_color`·`code_background_color`·`skip_lines` 속성 대입 | 해당 줄 제거(주석에 `[lab-detectives]` 표시) |
| Phantom Camera 싱글턴 없음 | `PhantomCameraManager` 오토로드 누락 | `project.godot` 오토로드에 추가 |
| YARD `load_entry`가 UID를 못 찾음 | 레지스트리 `.tres` 생성 후 UID 캐시 미등록 | 생성 후 `Godot --headless --import` 재실행 |
| JSON 숫자가 float로 파싱 | Godot `JSON.parse_string` 특성 | `int()` 캐스팅으로 비교·저장, 테스트로 고정 |
| GDScript `or`는 bool을 돌려줌 | `str(x or "")` → `"true"` | unlock id 추출은 `null` 체크 후 `str()` |

## 4. 폴백 정리

- Dialogue Manager 로드 실패 → `dialogue_bridge.gd` 내장 `.dialogue` 파서(같은 파일).
- Phantom Camera 이상 동작 → `case_controller.gd`의 Camera2D 위치 Tween 폴백(구현되어 있음: `camera_fallback_move`).
- MarkdownLabel 로드 실패 → `ui_kit.make_rich_text()`(BBCode 변환) 폴백.
- State Charts 비활성 → `CaseFlow`가 원본이므로 UI는 `CaseFlow.state`로도 동작.
- YARD → 런타임 미의존(B안).
- ForgeJSONGD 실패 → 순수 `FileAccess`+`JSON` 저장.
