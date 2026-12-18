# 최종 증거 — 과학 수사대: 사라진 용액 (Phase 0~6)

> 작성일: 2026-12-18 · Godot 4.8.stable.official.6b1d9928d · GDScript · GL Compatibility · 웹 빌드(스레드 없음)
> 이 문서의 수치·캡처는 이번 세션에서 실제로 실행해 얻은 것이다. 하지 못한 것은 "미실시"로 적는다.
> 스크린샷은 `docs/screenshots/`(50장 이내 선별)에 있다.

---

## 1. 자동 테스트 — 5개 스위트 **547개 검사 통과**

실행: `bash tests/run_all.sh` (Godot 4.8 headless, 종료 코드 0)

| 스위트 | 검사 수 | 내용 |
| --- | ---: | --- |
| `test_case_db.gd` | 117 | 사건 3개 로드(3·2·2장소, 핫스팟 10·8·8, 증거 12·10·10=32장, 시험 4종, 조합 1, 모순 2·1·1, 필수 증거 3), 대화 파일 28개 1:1 존재, 깨진 참조 12종 거부(없는 증거·슬롯 불일치·종류 중복·생산 불가 플래그 등), 깨진 사건만 거부하고 나머지 로드 |
| `test_case_rules.gd` | 178 | 조합(정·역순·같은 카드·미보유), 모순(서연 2단계·민준/도윤 없음·사건 2·3), 지목 12경우(정답·범인·곳·증거 부족·중복·우선순위), 별 계산 9종, 해금 순서, 체크리스트·힌트 키/문장(정답 id 미노출) |
| `test_case_flow.gd` | 141 | 브리핑→수사→지목→엔딩→결과 상태 전이, 조사·재조사·관찰 메모, 시험 3회 제한·소진, 조합, 모순 2단계, 오답 후 상태 유지·오답 누적, 정답 경로 ★★★·시험 3회 ★★, 시험 소진 안내, 다시 하기 초기화, 사건 2·3 정답 경로 |
| `test_save_game.gd` | 60 | ForgeJSONGD 라운드트립, 파일 저장·복원, 해금(사건 1 ★1→2, 사건 2 ★1→3), 최고 별·최소 시험·첫 시도 성공, 도감 합집합, 손상 JSON·버전 불일치·타입 오류 복구, 값 클램프 |
| `test_assets.gd` | 51 | 신규 에셋 7종 스모크: Dialogue Manager(대화 리소스 로드·줄 진행), MarkdownLabel(제목·굵게·목록 파싱), Fancy StyleBoxes(패널 적용), Phantom Camera(우선순위 전환 이동), ForgeJSONGD(클래스↔JSON), YARD(레지스트리 32개·cases.json 일치), Godot State Charts(상태 전이·state_entered) |

- **에디터(Godot AI MCP 세션 `lab-detectives`)** 로도 게임을 실행해 타이틀→사건 선택→사건 1 브리핑 대화 표시를 실제 입력(`input_mouse`)으로 확인했다.
- 상세 우회 실측: [phase3-gate.md](phase3-gate.md). 에셋 해부·패치: [asset-anatomy.md](asset-anatomy.md).

## 2. 웹 빌드 크기 (`python3 tools/build_web.py`)

| 파일 | 원본 | gzip |
| --- | ---: | ---: |
| `index.pck` | **1560.2 KB (1.52 MB)** | 1.28 MB |
| `index.wasm` | 31262.1 KB | **9.08 MB** |
| `index.js` | 276.2 KB | 0.07 MB |
| `index.html`·worklet·아이콘·OFL | ~80 KB | — |
| **합계** | 32.43 MB | **10.42 MB (50KB 이상 파일)** / **10.47 MB (전체 파일 gzip)** |

- 목표: 원본 PCK 3MB 이하 → **1.52MB ✓**, gzip 전체 10.5MB 이하 → **10.47MB ✓**
- 절감: Noto Sans KR 서브셋(185KB), 오리지널 합성 OGG 11개(12000Hz 모노, 배경음 3곡 약 75KB·효과음 8종 약 32KB), PulseLite UI는 쓰는 이벤트 파일만 유지, `godot_ai`·`yard`·에디터 패널·미사용 SVG/폰트 제외, YARD 미러·테스트·문서·도구 제외.
- `lang="ko"`, `.nojekyll`, `NotoSansKR-OFL.txt` 포함. 대화 리소스 28개가 PCK에 포함됨을 프로브(`ProjectSettings.load_resource_pack` → `ResourceLoader.exists("res://dialogues/c1_brief.dialogue") == true`)로 확인.
- Dialogue Manager의 `.dialogue` 임포터가 export 단계에 필요하므로, 릴리스 `project.godot`에는 Dialogue Manager 플러그인만 남기고 나머지 에디터 설정·MCP 헬퍼 오토로드를 제거한다.

## 3. 브라우저 실제 실행 (ego-browser · Chromium · 1280×720 · `python3 -m http.server`)

> 8765 포트는 이전 프로젝트(fraction-beat)의 서비스 워커가 ego-browser 프로필에 남아 있어 8766/8767로 확인했다. `tools/qa_smoke.sh`는 8766을 기본으로 쓴다.

| # | 확인한 것 | 결과 | 스크린샷 |
| ---: | --- | --- | --- |
| 1 | 타이틀: 밤 과학실 배경·제목·루페·"시작" 펄스·가상 실험 안내 | 정상, 콘솔 오류 0 | `01_title.png` |
| 2 | "시작" → 사건 선택: 사건 1 카드 활성·2·3 잠금(사유 표시) | 정상 | `02_case_select.png` |
| 3 | 사건 1 시작 → 브리핑 대화(Dialogue Manager 4줄, 타자기·클릭 진행) | 정상 | `03_briefing.png` |
| 4 | 수사 데스크: 실험대 무대(Phantom Camera), 핫스팟 5개, 장소 탭, 루페·행동 독, 노트북 | 정상 | `04_desk_start.png` |
| 5 | 핫스팟 클릭(흰 가루) → 카메라 줌 + 증거 카드 팝업(MarkdownLabel 본문) → 노트북 1/12 | 정상 | `05_evidence_modal.png` |
| 6 | 장소 전환: 시약장(카메라 이동)·색표·시약 목록표·빈 자리 / 복도 게시판(명단·출입 기록) | 정상 | `06_cabinet.png`, `07_chart_modal.png`, `08_memo_modal.png`, `09_corridor.png` |
| 7 | 시험 패널(4종·1~4 키) → 식초 넣기 → 거품 연출 + 결과 문장 + 새 카드 `현장 가루 = 베이킹소다` | 정상 | `10_test_choose.png`, `11_test_result.png`, `12_after_test.png` |
| 8 | 노트북에서 비커 C + 색표 선택(1·2번 금색 테두리) → 조합 → `초록 액체의 정체` 획득·체크리스트 조합 ✓ | 정상 | `13_selected_cards.png`, `14_combined.png` |
| 9 | 용의자 심문: 민준 기본 진술 → 서연 선택 → `현장 가루` 제시 → "쿠키 만들 때 쓴 베이킹소다야…" (놀란 표정) | 정상 | `15a_minjun.png`, `15_interrogate.png`, `16_admit.png` |
| 10 | 플래그 후 `초록 액체의 정체` 제시 → **"이의 있습니다!"** 풀스크린 배너(사선 띠·별·금색 테두리) → 루페 반응 대사 → 모순 카드 획득 → 12/12·체크리스트 3/3 | 정상 | `17_objection_banner.png`, `18_objection_speech.png`, `19_after_objection.png`, `19b_desk_checklist3.png` |
| 11 | 지목 패널: 범인·숨긴 곳·증거 3장. 잘못 지목(민준·비커 B·엉뚱한 3장) → "범인이 달라요 — …" 메시지·오답 1회·선택 유지 → 수정 후 정답 | 정상 | `20_accuse_open.png`, `21_wrong_accuse.png`, `22_accuse_ready.png` |
| 12 | 해결 엔딩 대화(서연) → 결과: ★★★, 시험 1회(최적 2회 이하), 오답 0회, 12/12, 새 사건 해금(뜨는 달걀과 사라진 소금물) | 정상 | `23_ending.png`, `24_result.png` |
| 13 | "다음 사건" → 사건 2 브리핑 → 실험대(밀도 변형 아트: 노란 병 A·맑은 B/C·달걀 판·구슬 통·빈 소금물 병) | 정상 | `30_case2_desk.png` |
| 14 | 사건 2 완주: 구슬·달걀 시험(2/3) → 밀도 표+구슬 결과 조합 → 민준에게 달걀 결과 제시 → 이의 있습니다! → 민준·병 C·증거 3장 → ★★★·사건 3 해금 | 정상(움직임 줄이기·타자기 즉시 설정 상태) | `31_case2_egg_result.png`, `32_case2_combined.png`, `33_case2_objection_banner.png`, `34_case2_ending.png`, `35_result_case2.png` |
| 15 | 사건 3: 색이 변한 세 병(빨강·보라·초록 병 + 색표) → 리트머스(1회) → 색표+빨간 병 조합 → 도윤에게 제시 → 이의 있습니다! → 도윤·병 A·증거 3장 → ★★★ | 정상 | `36b_case3_desk.png`, `39_case3_litmus_result.png`, `40_case3_combined.png`, `42_result_case3.png` |
| 16 | 해금·사건 선택: 사건 1 ★★★ "✓ 해결", 사건 2 시작 가능·펄스, 사건 3 잠금(사건 2 ★1 이상) | 정상 | `26_case_select_after.png` |
| 17 | 타이틀 진행도: "해결한 사건 3 / 3 · 모은 별 7 / 9 · 증거 32 / 32장". 새로고침 후에도 유지 | 정상 | `25_title_progress.png`, `43b_title_after_reload.png` |
| 18 | 증거 도감: 사건별 탭·수집 수(12/12·10/10·10/10, 전체 32/32), 크림 카드(종류 배지·본문 미리보기·획득), 가상 실험 안내 | 정상 | `27_compendium.png`, `44_compendium_case2.png`, `45_compendium_case3.png` |
| 19 | 설정: 볼륨 3종·음소거·움직임 줄이기·고대비·글자 크기 3단계·타자기 속도 4단계·전체화면·VSync. 바꾼 값(움직임 줄이기 켜짐·타자기 즉시)이 새로고침 후에도 유지 | 정상 | `28_settings.png`, `28b_settings_changed.png`, `48_settings_persisted.png` |
| 20 | 일시정지: Esc로 열기/닫기, 계속하기·설정·사건 다시 하기(2단계 확인)·사건 선택·타이틀 | 정상 | `37_pause.png` |
| 21 | 크레딧(에셋·라이선스·PulseLite CC BY 4.0 문구·가상 실험 안내) / 업데이트 내역(data/updates.json 날짜별) | 정상 | `46_credits.png`, `47_updates.png` |
| 22 | `tools/qa_smoke.sh` (ego-browser 스모크: 타이틀→사건 선택→사건 1 브리핑 캡처) | 정상 종료 | `/tmp/ld_qa_*.png` |

- **알려진 한계(정직한 기록):** 브라우저 자동화에서는 소리를 직접 들을 수 없다. 배경음·효과음은 합성 스크립트와 파일 로딩·재생 경로만 확인했고 **음색·음량 균형은 사람이 들어 보며 최종 확인해야 한다.** 터치 입력은 Godot 기본 터치→마우스 에뮬레이션 경로를 쓰며 실제 태블릿 터치 테스트는 하지 않았다. 키보드만으로 사건 1을 처음부터 끝까지 완주하는 전체 자동화는 하지 않았고(포커스·Enter·H·Esc·1~4 경로 구현 및 Esc/포커스 확인), 마우스·단축키·Esc 경로로 검증했다.
- **작은 발견:** 사건 3은 리트머스 1회 + 색표·빨간 병 조합으로 필수 3장이 모여 ★★★가 가능하다(최적 2회 이하 조건을 만족하므로 허용). 첫 빌드에서 `InterrogatePanel`이 `FileAccess.file_exists("res://dialogues/*.dialogue")`로 대사 파일을 검사해 export 빌드(대화가 임포트 리소스로만 존재)에서 항상 기본 반응으로 떨어지는 버그가 있었다 → 검사 제거 후 재빌드·재검증했다.

## 4. 6가지 통합 테스트 증거 상태

| # | 테스트 | 상태 | 증거 / 남은 것 |
| ---: | --- | :---: | --- |
| 1 | 자발적 플레이 | ◐ (설계·간접) | 모순 2단계→"이의 있습니다!" 배너→★·해금·도감·"다음 사건" 펄스. **실제 학생 관찰 미실시** |
| 2 | 첫 30초 | ◐ | 타이틀→시작→사건 1→브리핑 4줄→실험대→첫 핫스팟→첫 시험 선택까지 화면 캡처로 확인. 사람 반응 시간 미측정 |
| 3 | 학습 제거 | ✓ (시뮬레이션) | 성질 이해 없이는 결정 시험·조합·모순·필수 3장이 성립하지 않음(`phase3-gate.md` §4, `test_case_flow`) |
| 4 | 우회 | ✓ (실측+시뮬레이션) | 시험 4종 불가(3회 제한)·식초 누락 시 필수 증거 불가·아무 증거 3장 거부·오답 축 메시지(`phase3-gate.md`, 브라우저 `21_wrong_accuse.png`) |
| 5 | 공정성 | ✓ | 시험 결과 문장이 이유 설명, 오답 축별 모순 한 줄·상태 유지, 게임오버 없음, 루페 힌트(10초 idle·H·버튼), 다시 하기 확인 |
| 6 | 교실 적합 | ✓ (자동 기준) | 로그인·서버·광고 없음, 로컬 저장, 일시정지·음소거·타자기 4단계·글자 크기·움직임 줄이기·고대비·세로 안내. 실제 교실 태블릿 테스트 미실시 |

## 5. 이번 세션 주요 수정·조정

1. **GDScript `or` 불린 함정:** `str(x or "")`가 `"true"`를 반환 → `null` 검사 후 `str()`로 수정(시험 unlock·모순 unlock id).
2. **YARD × MarkdownLabel 1.4.0 충돌:** YARD 내장 markdownlabel 클래스 충돌 → 내장 폴더 제거·경로 교체, 없는 속성(`code_color`·`skip_lines`) 제거.
3. **오토로드 `Transition` 이름 충돌:** Godot State Charts의 `class_name Transition`과 충돌 → `SceneTransition`으로 변경.
4. **Phantom Camera:** `priority`는 음수 불가(0으로 클램프) → 비활성 0/5, 활성 10/50으로 재배치. `PhantomCameraManager` 오토로드 명시.
5. **StyleBoxFancy:** `shadow_size` 대신 `shadow_blur`. shadow 속성명 차이 수정.
6. **핫스팟 클릭 좌표:** 카메라 줌 팩터 계산 실수(항상 포커스 배율 적용) 수정 → 정확한 클릭.
7. **지목 패널:** 데이터가 오기 전 `_build`에서 버튼을 만들던 문제 → `open()`에서 선택지 버튼 생성.
8. **웹 대화 버그:** export 빌드에서 `.dialogue` 파일 검사가 실패해 심문 반응이 기본 대사로 고정되던 문제 수정(대화는 PCK에 임포트 리소스로 포함).
9. **export 파이프라인:** Dialogue Manager 임포터를 유지해야 `.dialogue` 리소스가 PCK에 포함됨 → 릴리스 `project.godot`에 Dialogue Manager 플러그인만 남기고 `exclude_filter`로 에디터 전용 자산 제외.
10. **레이아웃:** 타이틀 설명·시작 버튼 겹침 수정, 결과 오버레이 높이 조정(720px 내 수용), 루페 독 버튼 44px·장소 탭 44px로 확대, 글꼴에 없는 글리프(`▸`·`✕`)를 있는 글리프(`→`·`×`)로 교체.
11. **오디오·크기:** 자체 합성 OGG(12000Hz 모노·루프 9.6s/11.0s)로 교체, PulseLite은 쓰는 이벤트 파일만 유지 → gzip 전체 10.47MB.
12. **사건 1 문서 정합:** 증거 카드 본문의 중복 H1 제목 제거, YARD 미러 재생성.

## 6. 남은 일 (정직한 목록)

- **실제 학생 3~5명 플레이테스트**([playtest-script.md](playtest-script.md) 절차, 조용한 관찰) — 미실시. 사건 1 난이도·시험 3회 제한의 체감·문구 길이 확인 필요.
- **사람의 손으로 3사건 완주·소리 청취·태블릿 터치 실기기 확인** — 미실시(브라우저 자동화·단위 테스트로 대체 검증).
- **GitHub Pages 배포** — 완료(2026-12-18): **https://wbmaker2.github.io/lab-detectives/** (GitHub: https://github.com/WBmaker2/lab-detectives, `main` 소스 / `gh-pages` 웹 빌드). `tools/deploy_pages.sh`로 빌드·게시 후 배포 URL에서 타이틀→사건 선택→사건 1 브리핑을 ego-browser로 확인했다.
- 추가 아이디어(범위 밖): 오늘의 실험실(변형 사건), 고대비 테마 시각 점검 심화.
