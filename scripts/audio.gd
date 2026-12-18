extends Node
## Audio — 배경 음악(타이틀·수사·해결) + 효과음 풀 + 첫 입력 오디오 언락 (자동 로드)
## 웹 자동재생 정책을 위해 첫 사용자 입력에서 오디오를 언락하고,
## 대기 중인 BGM은 언락 직후 재생을 시작한다. (선행 프로젝트 audio.gd 패턴 재사용)

const TITLE_MUSIC := "res://sounds/title_theme.ogg"
const INVESTIGATION_MUSIC := "res://sounds/investigation.ogg"
const SOLVED_MUSIC := "res://sounds/solved_jingle.ogg"

var num_players: int = 12
var bus: StringName = &"SFX"

var available: Array = []
var queue: Array = []
var active_sounds: Dictionary = {}

var _music_player: AudioStreamPlayer = null
var _pending_music: String = ""
var _pending_loop: bool = true
var _unlocked: bool = false
var _music_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(&"SFX")
	_ensure_bus(&"Music")
	for i in num_players:
		var p := AudioStreamPlayer.new()
		add_child(p)
		available.append(p)
		p.volume_db = -10.0
		p.bus = bus
		p.finished.connect(_on_stream_finished.bind(p))
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Music"
	_music_player.volume_db = -10.0
	add_child(_music_player)

func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, &"Master")

func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	var pressed := false
	if event is InputEventMouseButton and event.pressed:
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
	elif event is InputEventKey and event.pressed and not event.echo:
		pressed = true
	if pressed:
		unlock()

## 첫 사용자 입력에서 호출된다. 대기 중인 배경 음악이 있으면 재생을 시작한다.
func unlock() -> void:
	if _unlocked:
		return
	_unlocked = true
	if not _pending_music.is_empty():
		_start_music(_pending_music, _pending_loop)

func is_unlocked() -> bool:
	return _unlocked

## 배경 음악 (부드럽게 루프). 같은 곡이 이미 재생 중이면 유지한다.
func play_music(path: String = TITLE_MUSIC, loop: bool = true, volume_db: float = -9.0) -> void:
	_pending_music = path
	_pending_loop = loop
	if not _unlocked:
		return
	if _music_player.playing and _music_player.has_meta("music_path") and str(_music_player.get_meta("music_path")) == path and bool(_music_player.get_meta("music_loop", true)) == loop:
		return
	_start_music(path, loop, volume_db)

func _start_music(path: String, loop: bool, volume_db: float = -9.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream: Resource = load(path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_player.stream = stream
	_music_player.set_meta("music_path", path)
	_music_player.set_meta("music_loop", loop)
	_music_player.volume_db = -24.0
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", volume_db, 0.6)

func stop_music(fade: float = 0.4) -> void:
	_pending_music = ""
	if _music_player == null or not _music_player.playing:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if fade <= 0.0:
		_music_player.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -50.0, fade)
	_music_tween.tween_callback(_music_player.stop)

func _on_stream_finished(player) -> void:
	for path in active_sounds.keys():
		if active_sounds[path].has(player):
			active_sounds[path].erase(player)
			if active_sounds[path].is_empty():
				active_sounds.erase(path)
			break
	available.append(player)

func play(sound_path: String, allow_overlap: bool = false, pitch: float = 1.0, volume: float = 0.7, bus_override: String = "") -> void:
	if not _unlocked:
		# 첫 입력 전에는 소리를 쌓지 않는다
		return
	if not ResourceLoader.exists(sound_path):
		return
	if allow_overlap:
		queue.append({"path": sound_path, "overlap": true, "pitch": pitch, "volume": volume, "bus": bus_override})
	else:
		if not active_sounds.has(sound_path) and not _is_in_queue(sound_path):
			queue.append({"path": sound_path, "overlap": false, "pitch": pitch, "volume": volume, "bus": bus_override})

func _is_in_queue(sound_path: String) -> bool:
	for item in queue:
		if item["path"] == sound_path:
			return true
	return false

func _process(_delta: float) -> void:
	if not queue.is_empty() and not available.is_empty():
		var data: Dictionary = queue.pop_front()
		var sound_path: String = data["path"]
		if not ResourceLoader.exists(sound_path):
			return
		var player: AudioStreamPlayer = available.pop_front()
		if not data["overlap"]:
			if not active_sounds.has(sound_path):
				active_sounds[sound_path] = []
			active_sounds[sound_path].append(player)
		player.stream = load(sound_path)
		player.pitch_scale = float(data["pitch"])
		player.bus = StringName(data["bus"]) if not str(data.get("bus", "")).is_empty() else bus
		player.volume_db = linear_to_db(float(data["volume"]))
		player.play()

func clear_queue() -> void:
	queue.clear()

func linear_to_db(linear: float) -> float:
	if linear > 0.0:
		return 20.0 * log(linear) / log(10.0)
	return -80.0
