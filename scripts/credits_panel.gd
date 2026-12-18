class_name CreditsPanel
extends Control
## 크레딧 & 업데이트 내역 오버레이 (타이틀·사건 선택·크레딧 씬에서 공용)
## 업데이트 내역 탭은 data/updates.json을 읽어 날짜별로 보여 준다. (fraction-beat/credits_panel.gd 패턴 재사용)

signal closed

const UPDATES_PATH := "res://data/updates.json"
const CREDITS_TEXT := """과학 수사대: 사라진 용액 (Lab Detectives)
밤의 과학실에서 사라진 루비 지시약을 찾아내는 과학 추리 어드벤처 · Godot 4.8 · GDScript · 웹(Compatibility)

[꼭 읽어 주세요]
이 게임의 실험은 화면 속 가상 실험입니다. 실제 약품을 섞거나 먹지 마세요.

[사용 에셋]
· Dialogue Manager by Nathan Hoad — MIT License (브리핑·심문·모순·엔딩 대화)
· MarkdownLabel by Daenvil — MIT License (증거 카드·노트북·시험 결과 Markdown)
· Phantom Camera by Ramokz — MIT License (장소 이동·핫스팟 포커스 카메라)
· Fancy StyleBoxes by MellowDye — MIT License (증거 카드·패널 스타일)
· ForgeJSONGD by EiTaNBaRiBoA — MIT License (AI tools used in creation) — 세이브 직렬화
· YARD — Yet Another Resource Database by Elliot Fontaine — MIT License (AI tools used in creation) — 증거 정의 표(개발 도구)
· Godot State Charts by Jan Thomä & Contributors — MIT License — 수사 흐름 상태 차트
· Saltmire Spark / Juice by saltmire — MIT License (AI tools used in creation) — 파티클·흔들림·히트스톱·플래시
· GodotX Label Up by Paulo Coutinho — MIT License (AI tools used in creation) — 플로팅 문구
· PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free) — CC BY 4.0 (scripts MIT, AI tools used in creation) — 버튼·보상·해금 소리
· Universal Transition Shader by Cashew OldDew — CC0 1.0 — 화면 전환
· Settings Menu Lite by eXiForever — MIT License (AI tools used in creation) — 볼륨·화면 설정
· Noto Sans KR by Google — SIL Open Font License 1.1 (원문: assets/fonts/NotoSansKR-OFL.txt)
· @icons by Voxy — MIT License (UI 아이콘 SVG 일부)
· Godot Engine © Juan Linietsky, Ariel Manzur and contributors — MIT License

[직접 만든 요소]
· 실험대·시약장·복도 게시판 배경, 타이틀 밤 과학실 일러스트: 코드 벡터 드로잉
· 루페(실험실 도우미 로봇), 과학 도우미 민준·서연·도윤 흉상: 코드 벡터 드로잉
· 사건 3개(사라진 루비 용액 · 뜨는 달걀과 사라진 소금물 · 색이 변한 세 병) 데이터·대화·힌트
· 배경 음악 3곡과 효과음 7종: 직접 합성한 OGG (tools/gen_audio.py)

[AI 활용 고지]
· YARD, ForgeJSONGD, Saltmire Spark·Juice, GodotX Label Up, PulseLite UI SFX, Settings Menu Lite는 제작자가 AI 보조 도구 활용을 고지한 에셋입니다. (설치본 검토·테스트 완료)
· PulseLite UI SFX의 소리는 CC BY 4.0이므로 위 출처(제작자·URL·라이선스)를 표시합니다.

[라이선스 안내]
· MIT / CC0 에셋은 자유롭게 사용·수정·배포할 수 있으며 저작권·라이선스 표시를 유지합니다.
· Noto Sans KR은 SIL Open Font License 1.1에 따라 사용하며 원문은 assets/fonts/NotoSansKR-OFL.txt에 있습니다.
· 기록은 이 기기에만 저장됩니다. 로그인·서버·광고·분석 도구를 쓰지 않습니다."""

var _panel: PanelContainer
var _content_box: VBoxContainer
var _scroll: ScrollContainer
var _credits_tab: Button
var _updates_tab: Button
var _close_button: Button
var _built: bool = false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	UiKit.add_backdrop(self, "Dim", 0.86)
	_panel = UiKit.make_panel(0, UiKit.PANEL_BG, UiKit.GOLD, 3, 24, true)
	_panel.name = "CreditsPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -560.0
	_panel.offset_right = 560.0
	_panel.offset_top = -338.0
	_panel.offset_bottom = 338.0
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)

	var title := UiKit.make_label("크레딧 & 업데이트 내역", 30, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	outer.add_child(title)
	var note := UiKit.make_label(UiKit.VIRTUAL_LAB_NOTE, 15, UiKit.MINT, HORIZONTAL_ALIGNMENT_CENTER)
	outer.add_child(note)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	outer.add_child(tabs)
	_credits_tab = UiKit.make_button("사용 에셋·라이선스", "secondary", 18, Vector2(230, 44))
	_credits_tab.name = "CreditsTab"
	_credits_tab.pressed.connect(_show_tab.bind("credits"))
	tabs.add_child(_credits_tab)
	_updates_tab = UiKit.make_button("업데이트 내역", "secondary", 18, Vector2(190, 44))
	_updates_tab.name = "UpdatesTab"
	_updates_tab.pressed.connect(_show_tab.bind("updates"))
	tabs.add_child(_updates_tab)

	var content_panel := UiKit.make_panel(12, UiKit.PANEL_DARK, Color("3a4370"), 1, 16)
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(content_panel)
	var cbody := UiKit.panel_body(content_panel)
	_scroll = ScrollContainer.new()
	_scroll.name = "ContentScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cbody.add_child(_scroll)
	_content_box = VBoxContainer.new()
	_content_box.name = "ContentBox"
	_content_box.custom_minimum_size = Vector2(1020, 0)
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 4)
	_scroll.add_child(_content_box)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	outer.add_child(bottom)
	_close_button = UiKit.make_button("닫기", "primary", 20, Vector2(190, 46))
	_close_button.name = "CloseButton"
	_close_button.pressed.connect(_close)
	bottom.add_child(_close_button)
	UiKit.add_pulse(_close_button)

func open(initial_tab: String = "credits") -> void:
	visible = true
	_show_tab(initial_tab)
	_close_button.grab_focus.call_deferred()

func _show_tab(tab: String) -> void:
	# 탭 버튼 강조 (아이콘/글자색)
	_credits_tab.add_theme_color_override("font_color", UiKit.GOLD if tab == "credits" else UiKit.SOFT_TEXT)
	_updates_tab.add_theme_color_override("font_color", UiKit.GOLD if tab == "updates" else UiKit.SOFT_TEXT)
	for child in _content_box.get_children():
		_content_box.remove_child(child)
		child.queue_free()
	if tab == "updates":
		_build_updates_content()
	else:
		_build_credits_content()
	_scroll.scroll_vertical = 0

func _build_credits_content() -> void:
	var body := UiKit.make_label(CREDITS_TEXT, 18, UiKit.SOFT_TEXT)
	body.name = "CreditsText"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(1000, 0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("line_spacing", 5)
	_content_box.add_child(body)

func _build_updates_content() -> void:
	var entries: Array = []
	if FileAccess.file_exists(UPDATES_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(UPDATES_PATH))
		if typeof(parsed) == TYPE_DICTIONARY and typeof((parsed as Dictionary).get("entries", null)) == TYPE_ARRAY:
			entries = (parsed as Dictionary)["entries"]
		elif typeof(parsed) == TYPE_ARRAY:
			entries = parsed
	if entries.is_empty():
		_content_box.add_child(UiKit.make_label("업데이트 내역을 불러오지 못했어요.", 20, UiKit.CREAM))
		return
	var idx := 0
	for raw in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		var header := UiKit.make_label("%s — %s" % [str(entry.get("date", "")), str(entry.get("title", ""))], 21, UiKit.GOLD)
		header.name = "UpdateHeader%d" % idx
		idx += 1
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.custom_minimum_size = Vector2(1000, 0)
		_content_box.add_child(header)
		var items: Variant = entry.get("items", [])
		if typeof(items) == TYPE_ARRAY:
			for item in (items as Array):
				var line := UiKit.make_label("· %s" % str(item), 18, UiKit.SOFT_TEXT)
				line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				line.custom_minimum_size = Vector2(980, 0)
				_content_box.add_child(line)
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 12)
		_content_box.add_child(spacer)

func _close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
