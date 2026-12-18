extends Control
## 타이틀 화면 — 밤 과학실 배경(TitleBackdrop) + 제목 + 루페 + 메뉴
## 시작(펄스·기본 포커스) → 사건 선택 / 사건 선택 / 증거 도감 / 업데이트 내역 / 설정 / 크레딧

const SCENE_CASE_SELECT := "res://scenes/case_select.tscn"
const SCENE_SETTINGS := "res://scenes/settings.tscn"

var _start_btn: Button
var _select_btn: Button
var _compendium_btn: Button
var _updates_btn: Button
var _settings_btn: Button
var _credits_btn: Button
var _progress_lbl: Label
var _lupe: Lupe
var _bubble_md: RichTextLabel
var _compendium: CompendiumPanel
var _credits: CreditsPanel
var _leaving: bool = false
var _db: CaseDB

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Audio.unlock()
	Audio.play_music(Audio.TITLE_MUSIC, true, -10.0)
	_refresh_progress()
	_start_btn.grab_focus.call_deferred()
	SettingsData.apply_text_scale.call_deferred()

func _build() -> void:
	var bg := TitleBackdrop.new()
	bg.name = "TitleBackdrop"
	add_child(bg)
	# 왼쪽 그라데이션 패널 (가독성)
	var left_shade := ColorRect.new()
	left_shade.color = Color(0.04, 0.05, 0.12, 0.34)
	left_shade.position = Vector2(0, 0)
	left_shade.size = Vector2(660, 720)
	left_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_shade)

	# 장르 칩
	var chip := PanelContainer.new()
	var chip_sb := StyleBoxFlat.new()
	chip_sb.bg_color = Color(0.1, 0.11, 0.25, 0.85)
	chip_sb.border_color = UiKit.GOLD
	chip_sb.set_border_width_all(2)
	chip_sb.set_corner_radius_all(16)
	chip_sb.content_margin_left = 16
	chip_sb.content_margin_right = 16
	chip_sb.content_margin_top = 5
	chip_sb.content_margin_bottom = 5
	chip.add_theme_stylebox_override("panel", chip_sb)
	chip.position = Vector2(74, 66)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chip)
	chip.add_child(UiKit.make_label("과학 추리 어드벤처  ·  초5~중1 과학", 17, UiKit.GOLD_SOFT))

	# 제목
	var title1 := UiKit.make_label("과학 수사대", 58, UiKit.CREAM)
	title1.position = Vector2(70, 104)
	title1.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.14, 0.9))
	title1.add_theme_constant_override("outline_size", 10)
	add_child(title1)
	var title2 := UiKit.make_label("사라진 용액", 88, UiKit.GOLD)
	title2.position = Vector2(68, 164)
	title2.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.14, 0.95))
	title2.add_theme_constant_override("outline_size", 16)
	title2.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.08, 0.6))
	title2.add_theme_constant_override("shadow_offset_x", 0)
	title2.add_theme_constant_override("shadow_offset_y", 8)
	add_child(title2)
	var sub := UiKit.make_label("LAB DETECTIVES  ·  사라진 루비 지시약을 찾아라!", 19, UiKit.MINT)
	sub.position = Vector2(76, 278)
	add_child(sub)
	var desc := UiKit.make_wrapped_label("축제 전날 밤, 과학실의 루비 지시약 500mL가 사라졌다.\n현장의 흰 가루와 초록 액체를 시험하고 증거를 조합·제시해 범인을 밝혀라!", 18, UiKit.SOFT_TEXT)
	desc.position = Vector2(76, 310)
	desc.size = Vector2(520, 56)
	add_child(desc)

	# 메뉴 버튼
	_start_btn = UiKit.make_button("시 작", "primary", 26, Vector2(292, 60))
	_start_btn.name = "StartButton"
	_start_btn.position = Vector2(74, 388)
	_start_btn.pressed.connect(_on_start_pressed)
	add_child(_start_btn)
	UiKit.add_pulse(_start_btn)

	_select_btn = UiKit.make_button("사건 선택", "secondary", 21, Vector2(292, 50))
	_select_btn.name = "CaseSelectButton"
	_select_btn.position = Vector2(74, 458)
	_select_btn.pressed.connect(_on_select_pressed)
	add_child(_select_btn)

	var row1 := HBoxContainer.new()
	row1.position = Vector2(74, 518)
	row1.add_theme_constant_override("separation", 8)
	add_child(row1)
	_compendium_btn = UiKit.make_button("증거 도감", "ghost", 18, Vector2(142, 44))
	_compendium_btn.name = "CompendiumButton"
	_compendium_btn.pressed.connect(_on_compendium_pressed)
	row1.add_child(_compendium_btn)
	_updates_btn = UiKit.make_button("업데이트 내역", "ghost", 18, Vector2(142, 44))
	_updates_btn.name = "UpdatesButton"
	_updates_btn.pressed.connect(_on_updates_pressed)
	row1.add_child(_updates_btn)

	var row2 := HBoxContainer.new()
	row2.position = Vector2(74, 570)
	row2.add_theme_constant_override("separation", 8)
	add_child(row2)
	_settings_btn = UiKit.make_button("설정", "ghost", 18, Vector2(142, 44))
	_settings_btn.name = "SettingsButton"
	_settings_btn.pressed.connect(_on_settings_pressed)
	row2.add_child(_settings_btn)
	_credits_btn = UiKit.make_button("크레딧", "ghost", 18, Vector2(142, 44))
	_credits_btn.name = "CreditsButton"
	_credits_btn.pressed.connect(_on_credits_pressed)
	row2.add_child(_credits_btn)

	_progress_lbl = UiKit.make_label("", 17, UiKit.GOLD_SOFT)
	_progress_lbl.position = Vector2(76, 628)
	_progress_lbl.size = Vector2(520, 26)
	add_child(_progress_lbl)

	var note := UiKit.make_label(UiKit.LAB_NOTE_SHORT, 14, UiKit.MUTED)
	note.name = "VirtualLabNote"
	note.anchor_top = 1.0
	note.anchor_bottom = 1.0
	note.offset_left = 74
	note.offset_top = -36
	note.offset_right = 720
	note.offset_bottom = -12
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(note)

	# 루페와 말풍선 (오른쪽 아래)
	_bubble_panel = UiKit.make_panel(0, UiKit.CREAM, UiKit.GOLD, 3, 18, true)
	_bubble_panel.name = "LupeBubble"
	_bubble_panel.position = Vector2(690, 292)
	_bubble_panel.size = Vector2(348, 104)
	add_child(_bubble_panel)
	var bbody := UiKit.panel_body(_bubble_panel)
	for side in ["left", "right", "top", "bottom"]:
		bbody.add_theme_constant_override("margin_" + side, 12)
	_bubble_md = UiKit.make_markdown("안녕! 나는 실험실 도우미 로봇 **루페**야.\n같이 사라진 루비 지시약을 찾아보자!", 17, UiKit.INK)
	bbody.add_child(_bubble_md)
	_lupe = Lupe.new()
	_lupe.name = "Lupe"
	_lupe.position = Vector2(790, 402)
	_lupe.size = Vector2(210, 206)
	add_child(_lupe)
	_lupe.set_mood("cheer")

	# 오버레이
	_compendium = CompendiumPanel.new()
	add_child(_compendium)
	_credits = CreditsPanel.new()
	add_child(_credits)
	_credits.closed.connect(_on_modal_closed)
	_compendium.closed.connect(_on_modal_closed)
	_refresh_progress()

var _bubble_panel: PanelContainer

func _refresh_progress() -> void:
	_db = CaseDB.new()
	_db.load_all()
	var solved: int = 0
	var stars: int = 0
	for cid in _db.ids():
		var s: int = SaveGame.best_stars(str(cid))
		if s >= 1:
			solved += 1
			stars += s
	var collected: int = 0
	var total: int = 0
	for raw in _db.cases:
		var c: Dictionary = raw
		collected += SaveGame.compendium_for(str(c.get("id", ""))).size()
		total += c.get("evidence", []).size()
	if solved > 0:
		_progress_lbl.text = "해결한 사건 %d / %d  ·  모은 별 %d / %d  ·  증거 %d / %d장" % [solved, _db.cases.size(), stars, _db.cases.size() * 3, collected, total]
	else:
		_progress_lbl.text = "첫 수사를 기다리는 중  ·  사건 %d개 · 증거 %d장" % [_db.cases.size(), total]

func _on_start_pressed() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	Audio.unlock()
	Feel.sfx(&"button_click", -6.0)
	_leaving = true
	SceneTransition.change_scene(SCENE_CASE_SELECT)

func _on_select_pressed() -> void:
	_on_start_pressed()

func _on_settings_pressed() -> void:
	if _leaving or SceneTransition.is_busy():
		return
	_leaving = true
	SceneTransition.change_scene(SCENE_SETTINGS)

func _on_compendium_pressed() -> void:
	_compendium.open(_db, SaveGame)

func _on_updates_pressed() -> void:
	_credits.open("updates")

func _on_credits_pressed() -> void:
	_credits.open("credits")

func _on_modal_closed() -> void:
	_refresh_progress()
	_start_btn.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		if _credits.visible or _compendium.visible:
			return
		get_viewport().set_input_as_handled()
		_start_btn.grab_focus()
