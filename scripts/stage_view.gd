class_name StageView
extends SubViewportContainer
## 무대 뷰 — SubViewport 안에 코드 벡터 배경(StageArt)·핫스팟 표식·Phantom Camera 리그를 둔다.
## 장소 전환: 장소별 PhantomCamera2D의 priority로 부드럽게 이동/줌.
## 핫스팟 포커스: focus_pcam을 핫스팟 위치로 보내고 확대했다가 복귀.
## 마우스/터치 입력은 컨테이너가 직접 월드 좌표로 환산해 처리한다(키보드는 핫스팟 목록 버튼).

signal hotspot_pressed(hotspot_id: String)
signal hover_changed(hotspot_id: String)

const BASE_SIZE := Vector2(960, 540)
const LOC_PRIORITY := 10
const LOC_INACTIVE := 5
const FOCUS_PRIORITY := 50
const FOCUS_INACTIVE := 0
const FOCUS_ZOOM := 1.32
const HOVER_IDLE := 46.0

var viewport: SubViewport
var world: Node2D
var art: StageArt
var markers_layer: Node2D
var camera: Camera2D
var focus_pcam: PhantomCamera2D
var loc_pcams: Dictionary = {}
var markers: Dictionary = {}
var current_location_id: String = ""
var _case_data: Dictionary = {}
var _built: bool = false
var _focus_id: String = ""
var _hover_id: String = ""
var _camera_center: Vector2 = Vector2(480, 270)
var _view_factor: float = 1.0

func _init() -> void:
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(320, 180)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _ready() -> void:
	_ensure_manager()
	_build()
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)
	if not SettingsData.changed.is_connected(_on_settings_changed):
		SettingsData.changed.connect(_on_settings_changed)
	_update_zoom()

func _ensure_manager() -> void:
	if not is_inside_tree():
		return
	if get_tree().root.get_node_or_null("PhantomCameraManager") == null and not Engine.has_singleton("PhantomCameraManager"):
		var mgr_script: Resource = load("res://addons/phantom_camera/scripts/managers/phantom_camera_manager.gd")
		if mgr_script != null:
			var mgr: Node = mgr_script.new()
			mgr.name = "PhantomCameraManager"
			get_tree().root.add_child(mgr)

func _build() -> void:
	if _built:
		return
	_built = true
	viewport = SubViewport.new()
	viewport.name = "StageViewport"
	viewport.size = Vector2i(int(BASE_SIZE.x), int(BASE_SIZE.y))
	viewport.handle_input_locally = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.snap_2d_transforms_to_pixel = false
	add_child(viewport)

	world = Node2D.new()
	world.name = "World"
	viewport.add_child(world)
	art = StageArt.new()
	art.name = "StageArt"
	world.add_child(art)
	markers_layer = Node2D.new()
	markers_layer.name = "Hotspots"
	world.add_child(markers_layer)

	camera = Camera2D.new()
	camera.name = "StageCamera"
	camera.position = BASE_SIZE * 0.5
	camera.enabled = true
	world.add_child(camera)
	var host_script: Resource = load("res://addons/phantom_camera/scripts/phantom_camera_host/phantom_camera_host.gd")
	if host_script != null:
		var host := Node.new()
		host.name = "PhantomCameraHost"
		host.set_script(host_script)
		host.process_priority = 300
		host.process_physics_priority = 300
		camera.add_child(host)
	focus_pcam = _make_pcam("FocusPCam", FOCUS_INACTIVE)

func _make_pcam(pcam_name: String, priority: int) -> PhantomCamera2D:
	var script_res: Resource = load("res://addons/phantom_camera/scripts/phantom_camera/phantom_camera_2d.gd")
	var p: PhantomCamera2D = script_res.new()
	p.name = pcam_name
	p.position = BASE_SIZE * 0.5
	p.tween_resource = _make_tween(0.42)
	_set_priority(p, priority)
	world.add_child(p)
	return p

func _make_tween(duration: float = 0.42) -> PhantomCameraTween:
	var tw := PhantomCameraTween.new()
	tw.duration = 0.01 if SettingsData.reduced_motion else duration
	tw.transition = PhantomCameraTween.TransitionType.SINE
	tw.ease = PhantomCameraTween.EaseType.EASE_IN_OUT
	return tw

func _on_settings_changed() -> void:
	for p in loc_pcams.values():
		if p != null and p.tween_resource != null:
			p.tween_resource.duration = 0.01 if SettingsData.reduced_motion else 0.42
	if focus_pcam != null and focus_pcam.tween_resource != null:
		focus_pcam.tween_resource.duration = 0.01 if SettingsData.reduced_motion else 0.3
	queue_redraw()

func _on_resized() -> void:
	_update_zoom.call_deferred()

func _base_zoom() -> Vector2:
	var vs: Vector2 = Vector2(viewport.size) if viewport != null else BASE_SIZE
	if vs.x < 8.0 or vs.y < 8.0:
		# 레이아웃 전에는 컨테이너 크기로 근사
		vs = size if (size.x >= 8.0 and size.y >= 8.0) else Vector2(780, 439)
	return Vector2(vs.x / BASE_SIZE.x, vs.y / BASE_SIZE.y)

func _update_zoom() -> void:
	if not _built:
		return
	var bz: Vector2 = _base_zoom()
	for lid in loc_pcams.keys():
		var p: PhantomCamera2D = loc_pcams[lid]
		if p != null:
			var loc: Dictionary = CaseDB.location_by_id(_case_data, str(lid))
			var factor: float = float(loc.get("cam_zoom", 1.0))
			p.zoom = bz * factor
	if focus_pcam != null:
		focus_pcam.zoom = bz * FOCUS_ZOOM
	# 마커 위치는 월드 좌표 그대로 두고, 화면→월드 환산에만 _view_factor를 쓴다

## 사건 데이터로 장소별 카메라와 첫 장소를 준비한다.
func configure(case_data: Dictionary) -> void:
	_case_data = case_data
	_build()
	for old in loc_pcams.values():
		if old != null:
			old.queue_free()
	loc_pcams.clear()
	for raw in case_data.get("locations", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var loc: Dictionary = raw
		var lid: String = str(loc.get("id", ""))
		var p: PhantomCamera2D = _make_pcam("LocPCam_%s" % lid, LOC_INACTIVE)
		loc_pcams[lid] = p
	_set_priority(focus_pcam, FOCUS_INACTIVE)
	_focus_id = ""
	_view_factor = 1.0
	_update_zoom()
	if not case_data.get("locations", []).is_empty():
		show_location(str(case_data["locations"][0]["id"]), false)

func _clear_markers() -> void:
	for m in markers.values():
		if m != null and is_instance_valid(m):
			m.queue_free()
	markers.clear()
	_hover_id = ""
	_focus_id = ""

func show_location(location_id: String, animate: bool = true) -> void:
	if loc_pcams.is_empty() or not loc_pcams.has(location_id):
		return
	current_location_id = location_id
	var loc: Dictionary = CaseDB.location_by_id(_case_data, location_id)
	art.set_variant(str(loc.get("bg", "bench")))
	_clear_markers()
	for raw in loc.get("hotspots", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var h: Dictionary = raw
		var marker := HotspotMarker.new()
		marker.setup(h)
		var hp: Array = h.get("pos", [480, 270])
		marker.position = Vector2(float(hp[0]), float(hp[1])) - HotspotMarker.RING_CENTER
		markers_layer.add_child(marker)
		markers[str(h.get("id", ""))] = marker
	_set_priority(focus_pcam, FOCUS_INACTIVE)
	_update_zoom()
	var bz: Vector2 = _base_zoom()
	for lid in loc_pcams.keys():
		var p: PhantomCamera2D = loc_pcams[lid]
		if p == null:
			continue
		p.position = BASE_SIZE * 0.5
		_set_priority(p, LOC_PRIORITY if str(lid) == location_id else LOC_INACTIVE)
		if p.tween_resource != null:
			p.tween_resource.duration = 0.01 if (SettingsData.reduced_motion or not animate) else 0.42
		var l2: Dictionary = CaseDB.location_by_id(_case_data, str(lid))
		p.zoom = bz * float(l2.get("cam_zoom", 1.0))
	_camera_center = BASE_SIZE * 0.5
	_view_factor = 1.0

func mark_visited(hotspot_id: String) -> void:
	if markers.has(hotspot_id) and markers[hotspot_id] != null:
		(markers[hotspot_id] as HotspotMarker).set_visited(true)

func set_emphasized(hotspot_id: String) -> void:
	for id in markers.keys():
		if markers[id] != null:
			(markers[id] as HotspotMarker).set_emphasized(str(id) == hotspot_id)

## 핫스팟으로 카메라 줌인
func focus_hotspot(hotspot_id: String) -> void:
	var h: Dictionary = CaseDB.hotspot_by_id(_case_data, hotspot_id)
	if h.is_empty() or focus_pcam == null:
		return
	var hp: Array = h.get("pos", [480, 270])
	var target := Vector2(float(hp[0]), float(hp[1])) + Vector2(0, 8)
	var half: Vector2 = BASE_SIZE * 0.5 / FOCUS_ZOOM
	var min_c := Vector2(half.x, half.y + 8.0)
	var max_c := BASE_SIZE - Vector2(half.x, half.y - 10.0)
	var center := Vector2(clampf(target.x, min_c.x, max_c.x), clampf(target.y, min_c.y, max_c.y))
	_focus_id = hotspot_id
	_view_factor = FOCUS_ZOOM
	focus_pcam.position = center
	focus_pcam.zoom = _base_zoom() * FOCUS_ZOOM
	if focus_pcam.tween_resource != null:
		focus_pcam.tween_resource.duration = 0.01 if SettingsData.reduced_motion else 0.3
	_set_priority(focus_pcam, FOCUS_PRIORITY)
	_camera_center = center

## 핫스팟 포커스 해제 → 현재 장소 프레이밍으로 복귀
func release_hotspot_focus() -> void:
	_focus_id = ""
	_camera_center = BASE_SIZE * 0.5
	_view_factor = 1.0
	_set_priority(focus_pcam, FOCUS_INACTIVE)

func _set_priority(p: PhantomCamera2D, value: int) -> void:
	if p != null and p.priority != value:
		p.priority = value

func _set_hover(id: String) -> void:
	if _hover_id == id:
		return
	if markers.has(_hover_id) and markers[_hover_id] != null:
		(markers[_hover_id] as HotspotMarker).set_hovered(false)
	_hover_id = id
	if markers.has(_hover_id) and markers[_hover_id] != null:
		(markers[_hover_id] as HotspotMarker).set_hovered(true)
	hover_changed.emit(_hover_id)

func _local_to_world(local_pos: Vector2) -> Vector2:
	var cs: Vector2 = size
	if cs.x < 8.0 or cs.y < 8.0:
		return Vector2(-9999, -9999)
	var uv: Vector2 = local_pos / cs
	var view_world: Vector2 = BASE_SIZE / maxf(0.1, _view_factor)
	return _camera_center + (uv - Vector2(0.5, 0.5)) * view_world

func _hit_test(local_pos: Vector2) -> String:
	var wp: Vector2 = _local_to_world(local_pos)
	var best := ""
	var best_d: float = 1e9
	for id in markers.keys():
		var h: Dictionary = CaseDB.hotspot_by_id(_case_data, str(id))
		if h.is_empty():
			continue
		var hp: Array = h.get("pos", [0, 0])
		var d: float = wp.distance_to(Vector2(float(hp[0]), float(hp[1])))
		if d < HOVER_IDLE and d < best_d:
			best_d = d
			best = str(id)
	return best

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(_hit_test((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var id: String = _hit_test(mb.position)
			if not id.is_empty():
				accept_event()
				hotspot_pressed.emit(id)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			var id2: String = _hit_test(st.position)
			if not id2.is_empty():
				accept_event()
				hotspot_pressed.emit(id2)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hover("")
