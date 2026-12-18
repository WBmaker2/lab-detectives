class_name DialogueBridge
extends Control
## 대화 오버레이 — Dialogue Manager(.dialogue)로 줄을 읽어 타자기로 보여 준다.
## 브리핑·해결 엔딩 대화에 사용. 실패하면 같은 .dialogue 파일을 직접 파싱하는 폴백.
## 클릭/Enter/Space: 타이핑 완성 → 다음 줄. 움직임 줄이기·타자기 '즉시' 설정을 따른다.

signal line_shown(index: int, speaker: String, text: String)
signal finished

const NAME_TO_ID := {"민준": "minjun", "서연": "seoyeon", "도윤": "doyoon", "루페": "lupe"}
const ID_TO_NAME := {"minjun": "민준", "seoyeon": "서연", "doyoon": "도윤", "lupe": "루페"}

var _panel: PanelContainer
var _box: HBoxContainer
var _portrait_holder: Control
var _portrait_lupe: Lupe
var _portrait_suspect: SuspectView
var _pill: PanelContainer
var _speaker_lbl: Label
var _text_lbl: Label
var _hint_lbl: Label
var _dim: ColorRect
var _active: bool = false
var _lines: Array = []
var _index: int = 0
var _typing: bool = false
var _type_tween: Tween
var _opts: Dictionary = {}
var _blip_acc: float = 0.0
var _hint_t: float = 0.0
var _built: bool = false

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_build()

func _build() -> void:
	if _built:
		return
	_built = true
	_dim = ColorRect.new()
	_dim.color = Color(0.03, 0.04, 0.10, 0.55)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_panel = UiKit.make_panel(0, UiKit.CREAM, UiKit.GOLD, 3, 24, true)
	_panel.name = "DialoguePanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -580.0
	_panel.offset_right = 580.0
	_panel.offset_top = -236.0
	_panel.offset_bottom = -22.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var margin := UiKit.panel_body(_panel)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	_box = HBoxContainer.new()
	_box.add_theme_constant_override("separation", 16)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_box)

	_portrait_holder = Control.new()
	_portrait_holder.custom_minimum_size = Vector2(156, 168)
	_portrait_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_portrait_holder)
	_portrait_lupe = Lupe.new()
	_portrait_lupe.position = Vector2(4, 10)
	_portrait_lupe.size = Vector2(148, 148)
	_portrait_lupe.visible = false
	_portrait_holder.add_child(_portrait_lupe)
	_portrait_suspect = SuspectView.new()
	_portrait_suspect.position = Vector2(0, 0)
	_portrait_suspect.size = Vector2(156, 168)
	_portrait_suspect.visible = false
	_portrait_holder.add_child(_portrait_suspect)
	# 초상화 뒤 은은한 원
	var halo := Control.new()
	halo.name = "Halo"
	halo.set_script(load("res://scripts/portrait_halo.gd"))
	halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_holder.add_child(halo)
	_portrait_holder.move_child(halo, 0)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 6)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(text_col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(head)
	_pill = PanelContainer.new()
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = UiKit.GOLD
	pill_sb.set_corner_radius_all(12)
	pill_sb.content_margin_left = 16
	pill_sb.content_margin_right = 16
	pill_sb.content_margin_top = 4
	pill_sb.content_margin_bottom = 4
	_pill.add_theme_stylebox_override("panel", pill_sb)
	head.add_child(_pill)
	_speaker_lbl = UiKit.make_label("루페", 18, UiKit.INK)
	_pill.add_child(_speaker_lbl)

	_text_lbl = UiKit.make_label("", 22, UiKit.INK)
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_lbl.add_theme_constant_override("line_spacing", 6)
	_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_text_lbl)
	_hint_lbl = UiKit.make_label("클릭 / Enter ▸ 계속", 14, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_hint_lbl)

# ---------- 대화 로드 (Dialogue Manager 우선 + 직접 파서 폴백) ----------

static func _parse_dialogue_text(text: String, cue_id: String) -> Array:
	var out: Array = []
	var lines: PackedStringArray = text.split("\n")
	var inside := false
	for raw in lines:
		var line: String = raw.strip_edges()
		if line.begins_with("~ "):
			var title: String = line.substr(2).strip_edges()
			if inside:
				break
			inside = (title == cue_id)
			continue
		if not inside:
			continue
		if line.begins_with("=>"):
			break
		if line.is_empty() or line.begins_with("#"):
			continue
		var sep: int = line.find(":")
		if sep <= 0:
			out.append({"speaker": "", "text": line})
			continue
		var speaker: String = line.substr(0, sep).strip_edges()
		var spoken: String = line.substr(sep + 1).strip_edges()
		out.append({"speaker": speaker, "text": spoken})
	return out

static func _parse_file(cue_id: String) -> Array:
	var path: String = "res://dialogues/%s.dialogue" % cue_id
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var text: String = f.get_as_text()
	f.close()
	return _parse_dialogue_text(text, cue_id)

static func _lines_from_manager(dm: Node, res: Resource, cue_id: String) -> Array:
	var out: Array = []
	var line: Variant = null
	if dm.has_method("get_next_dialogue_line"):
		line = await dm.call("get_next_dialogue_line", res, cue_id)
	var guard := 0
	var last_id: String = ""
	while line != null and guard < 80:
		guard += 1
		var text_v: Variant = (line as Object).get("text")
		var char_v: Variant = (line as Object).get("character")
		var id_v: Variant = (line as Object).get("id")
		var next_v: Variant = (line as Object).get("next_id")
		var txt: String = str(text_v).strip_edges() if text_v != null else ""
		if not txt.is_empty():
			out.append({"speaker": str(char_v).strip_edges() if char_v != null else "", "text": txt})
		var current_id: String = str(id_v) if id_v != null else ""
		if current_id == last_id:
			break
		last_id = current_id
		var next_key: String = str(next_v) if next_v != null else ""
		if next_key.is_empty() or next_key.begins_with("~return"):
			break
		line = await dm.call("get_next_dialogue_line", res, next_key)
	return out

## .dialogue 파일에서 cue_id 대화 줄 목록을 읽는다. Dialogue Manager 우선, 실패 시 직접 파싱.
static func load_lines(cue_id: String) -> Array:
	var dm: Node = null
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		dm = tree.root.get_node_or_null("DialogueManager")
	var path: String = "res://dialogues/%s.dialogue" % cue_id
	if dm != null and ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is DialogueResource:
			var from_dm: Array = await _lines_from_manager(dm, res, cue_id)
			if not from_dm.is_empty():
				return from_dm
	return _parse_file(cue_id)

## 다른 패널(심문 말풍선 등)이 줄 목록만 필요할 때 쓰는 동기 폴백 파서
static func parse_lines_now(cue_id: String) -> Array:
	var quick: Array = _parse_file(cue_id)
	if not quick.is_empty():
		return quick
	# 파일이 없으면 빈 배열
	return []

# ---------- 재생 ----------

func is_active() -> bool:
	return _active

func play_cue(cue_id: String, opts: Dictionary = {}) -> void:
	var lines: Array = await load_lines(cue_id)
	if lines.is_empty():
		return
	await play_lines(lines, opts)

func play_lines(lines: Array, opts: Dictionary = {}) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	_opts = opts
	_active = true
	_typing = false
	_blip_acc = 0.0
	visible = true
	_dim.color = Color(0.03, 0.04, 0.10, float(opts.get("dim", 0.58)))
	grab_focus.call_deferred()
	_show_line(0)
	await finished

func _show_line(i: int) -> void:
	var line: Dictionary = _lines[i]
	var speaker: String = str(line.get("speaker", ""))
	var text: String = str(line.get("text", ""))
	_speaker_lbl.text = speaker
	_pill.visible = not speaker.is_empty()
	_text_lbl.text = text
	_apply_portrait(speaker)
	_hint_lbl.modulate.a = 0.0
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	if SettingsData.is_instant_typewriter():
		_text_lbl.visible_ratio = 1.0
		_typing = false
		_hint_lbl.modulate.a = 1.0
	else:
		_text_lbl.visible_ratio = 0.0
		_typing = true
		_type_tween = create_tween()
		_type_tween.tween_property(_text_lbl, "visible_ratio", 1.0, SettingsData.typewriter_total(text))
		_type_tween.finished.connect(_on_typing_done)
	line_shown.emit(i, speaker, text)

func _on_typing_done() -> void:
	_typing = false
	_hint_lbl.modulate.a = 1.0

func _apply_portrait(speaker: String) -> void:
	var portrait_on: bool = bool(_opts.get("portrait", true))
	var sid: String = str(NAME_TO_ID.get(speaker, ""))
	_portrait_lupe.visible = false
	_portrait_suspect.visible = false
	_portrait_holder.visible = false
	if not portrait_on:
		return
	if sid == "lupe":
		_portrait_holder.visible = true
		_portrait_lupe.visible = true
		_portrait_lupe.set_mood(str(_opts.get("lupe_mood", "idle")))
	elif not sid.is_empty():
		var moods: Dictionary = _opts.get("moods", {})
		_portrait_holder.visible = true
		_portrait_suspect.visible = true
		_portrait_suspect.set_suspect(sid, str(moods.get(sid, "calm")))
		_portrait_suspect.set_speaking(true)

func _process(delta: float) -> void:
	if not _active:
		return
	if _typing:
		_blip_acc += delta
		var interval: float = clampf(SettingsData.char_delay() * 2.1, 0.04, 0.12)
		if _blip_acc >= interval:
			_blip_acc = 0.0
			Feel.blip(1.0 + randf_range(-0.06, 0.06), 0.22)
	_hint_t += delta
	if _hint_lbl.modulate.a > 0.0:
		_hint_lbl.modulate.a = 0.65 + 0.35 * (0.5 + 0.5 * sin(_hint_t * 4.0))

func _on_advance() -> void:
	if not _active:
		return
	if _typing:
		if _type_tween != null and _type_tween.is_valid():
			_type_tween.kill()
		_text_lbl.visible_ratio = 1.0
		_typing = false
		_hint_lbl.modulate.a = 1.0
		return
	_index += 1
	if _index >= _lines.size():
		_finish()
	else:
		_show_line(_index)

func _finish() -> void:
	if _type_tween != null and _type_tween.is_valid():
		_type_tween.kill()
	_typing = false
	_active = false
	visible = false
	_portrait_suspect.set_speaking(false)
	finished.emit()

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_on_advance()

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).keycode
		if k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_on_advance()
