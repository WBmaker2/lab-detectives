# 크레딧 & 라이선스 — 과학 수사대: 사라진 용액 (Lab Detectives)

게임 내 **크레딧** 화면(`scripts/credits_panel.gd`)과 같은 내용입니다. 웹 빌드·재배포 시 아래 표기를 유지해 주세요.

## 꼭 읽어 주세요

> **이 게임의 실험은 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요.**

## 사용 에셋

| 에셋 | 제작자 | 라이선스 | 이 프로젝트에서의 역할 |
| --- | --- | --- | --- |
| Dialogue Manager (v4.2.0) | Nathan Hoad | MIT | 브리핑·심문·모순·엔딩 대화(`dialogues/*.dialogue`, `DialogueManager.get_next_dialogue_line`) |
| MarkdownLabel (v1.4.0) | Daenvil | MIT | 증거 카드 본문·노트북 상세·시험 결과·힌트 Markdown 렌더 |
| Phantom Camera (v0.12.1.1) | Ramokz | MIT | 수사 무대 `PhantomCamera2D` — 장소 이동·핫스팟 포커스(priority 전환) |
| Fancy StyleBoxes (v1.3.5) | MellowDye | MIT | `StyleBoxFancy`·`StyleBorder` — 증거 카드·노트북·대화·결과 패널 스타일 |
| ForgeJSONGD (v5.1.2) | EiTaNBaRiBoA | MIT (**AI 도구 활용 고지**) | `SaveData` ↔ `user://lab_detectives_save.json` 직렬화 |
| YARD — Yet Another Resource Database (v1.4.0-dev) | Elliot Fontaine | MIT (**AI 도구 활용 고지**) | 증거 정의 표 미러(`data/yard_registries/`, 개발 도구 — 웹 빌드 미포함, 런타임 원본은 `cases.json`) |
| Godot State Charts (v0.22.5) | Jan Thomä & Contributors | MIT | 수사 흐름 상태 차트(`CaseStateChart`: BRIEFING→INVESTIGATING⇄ACCUSING→ENDING→RESULT) |
| Saltmire Spark | saltmire | MIT (**AI 도구 활용 고지**) | 카드 획득·조합·모순 파티클(`feel.gd` 래퍼) |
| Saltmire Juice | saltmire | MIT (**AI 도구 활용 고지**) | 흔들림·히트스톱·플래시·스케일 팝(`feel.gd` 래퍼) |
| GodotX Label Up | Paulo Coutinho | MIT (**AI 도구 활용 고지**) | "새 증거!" "새 사실!" "사건 해결!" 플로팅 텍스트 |
| PulseLite UI SFX (v1.2) | Bigshadex | 스크립트 MIT + **소리 CC BY 4.0** (**AI 도구 활용 고지**) | 버튼·보상·해금 UI 사운드(사용하는 소리만 웹 빌드에 포함) |
| Universal Transition Shader | Cashew OldDew | CC0 1.0 | 타이틀·사건 선택·수사 화면 전환 와이프 |
| Settings Menu Lite (v1.0.1) | eXiForever | MIT (**AI 도구 활용 고지**) | 볼륨·전체화면·VSync 설정(`SettingsManager`) |
| @icons | Voxy | MIT | UI 아이콘 SVG 일부(`art/icons/`) |
| Noto Sans KR | Google | SIL Open Font License 1.1 | 한글 글꼴(원문: `assets/fonts/NotoSansKR-OFL.txt`, 웹 빌드에서는 사용 글자만 서브셋) |
| Godot Engine (4.8.stable) | Juan Linietsky, Ariel Manzur and contributors | MIT | 게임 엔진 |

**PulseLite UI SFX CC BY 4.0 표기 (필수):**

`PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free), CC BY 4.0`

**AI 활용 고지:** YARD, ForgeJSONGD, Saltmire Spark·Juice, GodotX Label Up, PulseLite UI SFX, Settings Menu Lite는 제작자가 AI 보조 도구 활용을 고지한 에셋입니다(설치본 검토·테스트 완료).

## 직접 만든 요소 (이 프로젝트 오리지널)

- **코드 벡터 아트:** 실험대(사건 1·2·3 변형)·시약장·복도 게시판 배경(`scripts/stage_art.gd`), 타이틀 밤 과학실 일러스트(`scripts/title_bg.gd`), 루페(`scripts/lupe.gd`), 과학 도우미 민준·서연·도윤 흉상(`scripts/suspect_view.gd`), 사건 카드 썸네일·증거 카드 배지·"이의 있습니다!" 배너
- **합성 오디오:** 배경 음악 3곡(`title_theme.ogg`, `investigation.ogg`, `solved_jingle.ogg`)과 효과음 8종(`card_pickup`, `fizz`, `objection`, `bell`, `wrong`, `dialogue_blip`, `unlock`, `click_soft`) — `tools/gen_audio.py`로 직접 합성 (16000Hz 모노 OGG)
- **데이터·대화:** 사건 3개(`data/cases.json`, `dialogues/*.dialogue` 28개) — 시나리오·힌트·문구
- **코드:** `scripts/`·`tests/`·`tools/` (선행 프로젝트 패턴 재사용분 포함)

## 개발 도구 (게임·웹 빌드에 미포함)

- **godot-ai (Godot AI MCP, v4.6.2)** — MIT — 에디터 연결·게임 실행 QA 보조 (`addons/godot_ai/`, 웹 빌드 제외)
- **YARD 레지스트리** — `data/yard_registries/` (증거 정의 미러, 웹 빌드 제외)
- **Godot AI**·`fonttools`(Noto Sans KR 서브셋) — 빌드 도구

## 라이선스 안내

- MIT / CC0 에셋은 자유롭게 사용·수정·배포할 수 있으며 저작권·라이선스 표시를 유지합니다.
- Noto Sans KR은 SIL Open Font License 1.1에 따라 사용하며 원문은 `assets/fonts/NotoSansKR-OFL.txt`에 있습니다.
- 기록은 이 기기에만 저장됩니다. 로그인·서버·광고·분석 도구를 쓰지 않습니다.
