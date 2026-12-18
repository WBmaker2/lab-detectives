extends Node
## Feel — 게임 필 래퍼 (자동 로드)
## Spark·GodotxLabelUp·Juice·PulseLiteUI·Audio API는 이 파일 안에서만 직접 호출한다.
## 다른 스크립트는 Feel.*만 호출한다. 움직임 줄이기(SettingsData.reduced_motion)이면
## 파티클·흔들림·플래시·플로팅 텍스트·히트스톱을 끄고 소리와 HUD 문구만 남긴다.
## 선행 프로젝트 fraction-beat/scripts/feel.gd 패턴을 재사용했다.

const FONT_PATH := "res://assets/fonts/NotoSansKR-Regular.ttf"
const SFX_PICKUP := "res://sounds/card_pickup.ogg"
const SFX_FIZZ := "res://sounds/fizz.ogg"
const SFX_OBJECTION := "res://sounds/objection.ogg"
const SFX_BELL := "res://sounds/bell.ogg"
const SFX_WRONG := "res://sounds/wrong.ogg"
const SFX_BLIP := "res://sounds/dialogue_blip.ogg"
const SFX_UNLOCK := "res://sounds/unlock.ogg"
const SFX_CLICK := "res://sounds/click_soft.ogg"

const COL_MINT := Color("7ef0c0")
const COL_GOLD := Color("ffcf5c")
const COL_CREAM := Color("fff4d6")
const COL_CORAL := Color("ff8f7a")
const COL_PURPLE := Color("b7a4ff")
const COL_LEMON := Color("ffe08a")

var _style_gold: GodotxLabelUpStyle
var _style_mint: GodotxLabelUpStyle
var _style_error: GodotxLabelUpStyle
var _style_info: GodotxLabelUpStyle
var _style_fill: GodotxLabelUpStyle
var _style_big: GodotxLabelUpStyle

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if has_node("/root/PulseLiteUI"):
		var pulse := get_node("/root/PulseLiteUI")
		if "bus" in pulse:
			pulse.set("bus", &"SFX")
	_build_styles()

func _make_style(font_size: int, color: Color, outline: int, duration: float = 0.95, distance: float = 50.0) -> GodotxLabelUpStyle:
	var s := GodotxLabelUpStyle.new()
	var res: Resource = load(FONT_PATH)
	if res is Font:
		s.font = res as Font
	s.font_size = font_size
	s.font_color = color
	s.outline_size = outline
	s.outline_color = Color(0.06, 0.05, 0.14, 0.95)
	s.duration = duration
	s.distance = distance
	s.appear_animation = GodotxLabelUpEnums.AppearAnimation.SCALE_IN
	s.exit_animation = GodotxLabelUpEnums.ExitAnimation.FADE_OUT
	return s

func _build_styles() -> void:
	_style_gold = _make_style(28, COL_GOLD, 5, 1.0, 34.0)
	_style_mint = _make_style(26, COL_MINT, 4, 0.95, 30.0)
	_style_error = _make_style(23, COL_CORAL, 4, 0.85, 22.0)
	_style_info = _make_style(21, COL_CREAM, 3, 0.9, 24.0)
	_style_fill = _make_style(18, COL_LEMON, 3, 0.8, 20.0)
	_style_big = _make_style(40, COL_GOLD, 6, 1.35, 44.0)

func effects_on() -> bool:
	return not SettingsData.reduced_motion

# --- PulseLite UI / Audio ---

func wire_buttons(root: Node) -> void:
	if root != null and has_node("/root/PulseLiteUI"):
		PulseLiteUI.wire_buttons(root)

func sfx(event: StringName, volume_offset_db: float = 0.0) -> void:
	if has_node("/root/PulseLiteUI"):
		PulseLiteUI.play(event, volume_offset_db)

func play_sound(path: String, pitch: float = 1.0, volume: float = 0.6, overlap: bool = true) -> void:
	if has_node("/root/Audio"):
		Audio.play(path, overlap, pitch, volume)

func blip(pitch: float = 1.0, volume: float = 0.26) -> void:
	play_sound(SFX_BLIP, pitch, volume, true)

# --- 기본 효과 (모두 이 파일 안에서만 플러그인 호출) ---

func burst(pos: Vector2, preset_or_cfg: Variant = "spark", overrides: Dictionary = {}) -> void:
	if not effects_on() or not has_node("/root/Spark"):
		return
	if typeof(preset_or_cfg) == TYPE_DICTIONARY:
		Spark.burst(pos, (preset_or_cfg as Dictionary).duplicate())
		return
	var preset: String = str(preset_or_cfg)
	if overrides.is_empty():
		Spark.burst(pos, preset)
	else:
		var cfg: Dictionary = Spark.base.duplicate()
		var preset_value: Variant = Spark.presets.get(preset, {})
		if typeof(preset_value) == TYPE_DICTIONARY:
			cfg.merge(preset_value as Dictionary, true)
		cfg.merge(overrides, true)
		Spark.burst(pos, cfg)

func confetti_at(pos: Vector2, spread_x: float = 0.0) -> void:
	if not effects_on():
		return
	burst(pos + Vector2(-spread_x, 0.0), "confetti")
	if spread_x > 0.0:
		burst(pos + Vector2(spread_x, 0.0), "confetti")

func flash(node: CanvasItem, color: Color = Color(1.35, 1.25, 1.0, 1.0), duration: float = 0.14) -> void:
	if not effects_on() or node == null or not has_node("/root/Juice"):
		return
	Juice.flash(node, color, duration)

func pop(node: Node, scale_mult: float = 1.12) -> void:
	if not effects_on() or node == null or not has_node("/root/Juice"):
		return
	if not ("scale" in node):
		return
	Juice.pop(node, scale_mult, 0.2)

func shake_camera(camera: Node, amount: float = 0.5, decay: float = 1.6, max_offset: Vector2 = Vector2(18, 12), max_roll: float = 0.02) -> void:
	if not effects_on() or camera == null or not (camera is Camera2D):
		return
	if has_node("/root/Juice"):
		Juice.shake(camera as Camera2D, amount, decay, max_offset, max_roll)

## 짧은 히트스톱. 움직임 줄이기면 즉시 반환한다.
func hitstop(duration: float = 0.08, time_scale: float = 0.02) -> void:
	if not effects_on() or not has_node("/root/Juice") or not is_inside_tree():
		return
	await Juice.hitstop(duration, time_scale)

func _style_for(kind: String) -> GodotxLabelUpStyle:
	match kind:
		"gold", "big":
			return _style_gold
		"mint":
			return _style_mint
		"error":
			return _style_error
		"fill":
			return _style_fill
		"huge":
			return _style_big
		"info":
			return _style_info
	return _style_info

## 떠 있는 플로팅 텍스트를 모두 지운다 (결과 오버레이가 열릴 때 겹침 방지)
func clear_pops() -> void:
	if has_node("/root/GodotxLabelUp"):
		GodotxLabelUp.clear_all()

func pop_text(pos: Vector2, text: String, kind: String = "info") -> void:
	if not effects_on() or text.is_empty():
		return
	if not has_node("/root/GodotxLabelUp"):
		return
	GodotxLabelUp.show(pos, text, _style_for(kind))

# --- 게임 순간별 연출 ---

## 증거 카드 획득: 반짝 + 카드 팝 + "새 증거!" + 픽업 소리
func evidence_get(card_node: Node, world_pos: Vector2, label: String = "새 증거!") -> void:
	play_sound(SFX_PICKUP, 1.06, 0.55)
	sfx(&"coin_pickup", -5.0)
	if effects_on():
		if card_node != null:
			Spark.at(card_node, {"amount": 16, "color": COL_GOLD, "color2": Color(1.0, 0.9, 0.5, 0.0), "speed": 190.0})
			pop(card_node, 1.1)
		pop_text(world_pos + Vector2(0, -26), label, "gold")

## 이미 본 핫스팟 재조사: 가벼운 안내
func revisit(world_pos: Vector2) -> void:
	sfx(&"button_click", -12.0)
	if effects_on():
		pop_text(world_pos + Vector2(0, -20), "이미 조사했어요", "info")

## 시험 결과 연출 (거품·자석·색 변화 등)
func test_result(fx: String, world_pos: Vector2) -> void:
	match fx:
		"fizz":
			play_sound(SFX_FIZZ, 1.0, 0.62)
			burst(world_pos, {"amount": 26, "color": Color("d9ffe9"), "color2": Color(0.5, 0.95, 0.75, 0.0), "speed": 150.0, "lifetime": 0.7, "size": 5.0, "gravity": -140.0, "spread": PI * 1.1, "direction": -PI / 2.0})
		"magnet":
			sfx(&"toggle_on", -8.0)
			burst(world_pos, {"amount": 12, "color": Color("b7c4ff"), "color2": Color(0.5, 0.6, 1.0, 0.0), "speed": 130.0, "gravity": 0.0})
		"litmus", "color", "iodine", "water", "bead", "egg", "weight", "layer":
			sfx(&"notification", -8.0)
			burst(world_pos, {"amount": 14, "color": COL_MINT, "color2": Color(0.4, 0.9, 0.75, 0.0), "speed": 150.0, "gravity": 80.0})
		_:
			burst(world_pos, "spark")

## 조합 성공: 카드 반짝 + "새 사실!" + 컨페티 + 보상음
func combo_made(world_pos: Vector2) -> void:
	sfx(&"reward", -5.0)
	play_sound(SFX_PICKUP, 0.86, 0.55)
	if not effects_on():
		return
	confetti_at(world_pos, 60.0)
	pop_text(world_pos + Vector2(0, -34), "새 사실!", "gold")

## 모순 성공 — "이의 있습니다!" 순간의 화면 연출 (배너는 UI가, 충격은 Feel이)
func objection_boom(camera: Node, flash_node: CanvasItem, world_pos: Vector2) -> void:
	play_sound(SFX_OBJECTION, 1.0, 0.85)
	sfx(&"level_up", -5.0)
	if not effects_on():
		return
	hitstop(0.085, 0.02)
	shake_camera(camera, 0.78, 1.5, Vector2(20, 13), 0.028)
	flash(flash_node, Color(1.5, 1.3, 0.95, 1.0), 0.2)
	burst(world_pos, "explode", {"amount": 38, "color": COL_GOLD, "color2": Color(1.0, 0.45, 0.2, 0.0), "speed": 430.0, "lifetime": 0.7})
	confetti_at(world_pos, 180.0)

## 오답 지목·틀린 조합: 작은 흔들림 + 낮은 효과음
func wrong_small(node: Node, world_pos: Vector2, text: String = "") -> void:
	sfx(&"error", -7.0)
	play_sound(SFX_WRONG, 0.95, 0.5)
	if not effects_on():
		return
	if node != null:
		_wiggle(node)
	if not text.is_empty():
		pop_text(world_pos + Vector2(0, -24), text, "error")

func _wiggle(node: Node) -> void:
	if not (node is Control):
		return
	var c: Control = node as Control
	var base_x: float = c.position.x
	var t := c.create_tween()
	for i in range(3):
		var dx: float = 7.0 if i % 2 == 0 else -7.0
		t.tween_property(c, "position:x", base_x + dx, 0.04)
	t.tween_property(c, "position:x", base_x, 0.05)

## 사건 해결: 별 개수에 맞춘 축하
func solve(stars: int, world_pos: Vector2) -> void:
	sfx(&"reward", -2.0)
	sfx(&"level_up", -6.0)
	play_sound(SFX_BELL, 1.0 + 0.08 * float(clampi(stars, 1, 3) - 1), 0.6)
	if not effects_on():
		return
	confetti_at(world_pos, 220.0)
	if stars >= 3:
		confetti_at(world_pos + Vector2(0, -80), 120.0)
	pop_text(world_pos + Vector2(0, -46), "사건 해결!", "huge")

## 새 사건 해금
func unlock_case(world_pos: Vector2, text: String = "새 사건 해금!") -> void:
	play_sound(SFX_UNLOCK, 1.0, 0.6)
	sfx(&"level_up", -5.0)
	if effects_on():
		confetti_at(world_pos, 90.0)
		pop_text(world_pos + Vector2(0, -26), text, "gold")

## 루페 힌트
func hint() -> void:
	sfx(&"notification", -8.0)
	play_sound(SFX_CLICK, 1.1, 0.4)
