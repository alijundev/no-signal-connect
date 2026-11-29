extends Control

var surface_levels: Array[String] = [
	"res://levels/stage_01/surface_01.tscn",
	"res://levels/stage_02/surface_02.tscn"
]
var underground_levels: Array[String] = [
	"res://levels/stage_01/underground_01.tscn",
	"res://levels/stage_02/underground_02.tscn",
]

# Musik per stage (urutan sama dengan daftar level). Kalau stage lebih banyak
# daripada daftar ini, lagu terakhir dipakai. Kosongkan daftar kalau tidak ada musik.
const ALLEN_MUSIC: Array[String] = [
	"res://assets/audio/stage_allen1.mp3",
]
const LUNA_MUSIC: Array[String] = [
	"res://assets/audio/stage_luna1.mp3",
]
const WorldBackdropScript = preload("res://scripts/ui/world_backdrop.gd")

const ALLEN_VOLUME_DB := -2.0 # hindari di atas 0 dB agar tidak clipping
const LUNA_VOLUME_DB := -10.0

@onready var top_container: SubViewportContainer = $TopContainer
@onready var bottom_container: SubViewportContainer = $BottomContainer
@onready var top_viewport: SubViewport = $TopContainer/TopViewport
@onready var bottom_viewport: SubViewport = $BottomContainer/BottomViewport
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var game_over_screen: GameOverScreen = $GameOverScreen

var fade_rect: ColorRect
var is_switching: bool = false
var _switch_tween: Tween
var _top_backdrop: WorldBackdrop
var _bottom_backdrop: WorldBackdrop


func _ready() -> void:
	get_tree().paused = false
	GameBridge.is_game_over = false

	GameBridge.stage_changed.connect(_load_stage)
	GameBridge.signal_state_changed.connect(_on_signal_state_changed)
	GameBridge.game_over.connect(_on_game_over)
	GameBridge.game_won.connect(_on_game_won)

	pause_menu.resume_requested.connect(_on_pause_resume)
	pause_menu.restart_requested.connect(_on_full_restart)
	pause_menu.main_menu_requested.connect(_on_go_main_menu)
	game_over_screen.retry_requested.connect(_on_retry_current_stage)
	game_over_screen.main_menu_requested.connect(_on_go_main_menu)

	_setup_backdrops()
	_create_fade_rect()
	_load_stage(GameBridge.current_stage)


func _exit_tree() -> void:
	_cancel_switch_tween()
	if GameBridge.stage_changed.is_connected(_load_stage):
		GameBridge.stage_changed.disconnect(_load_stage)
	if GameBridge.signal_state_changed.is_connected(_on_signal_state_changed):
		GameBridge.signal_state_changed.disconnect(_on_signal_state_changed)
	if GameBridge.game_over.is_connected(_on_game_over):
		GameBridge.game_over.disconnect(_on_game_over)
	if GameBridge.game_won.is_connected(_on_game_won):
		GameBridge.game_won.disconnect(_on_game_won)


func _setup_backdrops() -> void:
	_top_backdrop = WorldBackdropScript.new()
	_top_backdrop.kind = WorldBackdropScript.Kind.SURFACE_DAY
	top_viewport.add_child(_top_backdrop)
	top_viewport.move_child(_top_backdrop, 0)

	_bottom_backdrop = WorldBackdropScript.new()
	_bottom_backdrop.kind = WorldBackdropScript.Kind.UNDERGROUND
	bottom_viewport.add_child(_bottom_backdrop)
	bottom_viewport.move_child(_bottom_backdrop, 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not is_switching and not game_over_screen.visible and not pause_menu.visible:
		get_tree().paused = true
		pause_menu.open_pause()
		Game.play_sfx("select")
		get_viewport().set_input_as_handled()


func _on_pause_resume() -> void:
	get_tree().paused = false


## Retry setelah game over: ulang stage saat ini saja, bukan dari awal.
func _on_retry_current_stage() -> void:
	_cancel_switch_tween()
	get_tree().paused = false
	GameBridge.reset_current_stage()
	Game.go_to(Game.SCENE_GAME)


## Restart penuh dari pause menu: kembali ke stage 1.
func _on_full_restart() -> void:
	_cancel_switch_tween()
	get_tree().paused = false
	GameBridge.reset_state()
	Game.go_to(Game.SCENE_GAME)


func _on_go_main_menu() -> void:
	_cancel_switch_tween()
	get_tree().paused = false
	GameBridge.reset_state()
	Game.go_to(Game.SCENE_MAIN_MENU)


func _on_game_over() -> void:
	_cancel_switch_tween()
	if pause_menu.visible:
		pause_menu.close_pause()
	Game.stop_music(0.5)
	Game.play_sfx("game_over")
	get_tree().paused = true
	game_over_screen.show_screen()


# ------------------------
# TRANSISI (kotak hitam dibuat lewat kode)
# ------------------------
func _create_fade_rect() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0
	layer.add_child(fade_rect)


func _cancel_switch_tween() -> void:
	if _switch_tween != null and _switch_tween.is_valid():
		_switch_tween.kill()
	_switch_tween = null
	is_switching = false
	if fade_rect != null:
		fade_rect.modulate.a = 0.0


# ------------------------
# MUSIK
# ------------------------
func _play_stage_music(list: Array[String], volume_db: float) -> void:
	if list.is_empty():
		return
	var path := list[mini(GameBridge.current_stage, list.size() - 1)]
	Game.play_music(path, volume_db)


func _on_game_won() -> void:
	_cancel_switch_tween()
	Game.stop_music(1.2)
	Game.go_to(Game.SCENE_OUTRO)


# ------------------------
# TAMPILAN LAYAR
# ------------------------
func _show_top_screen() -> void:
	top_container.visible = true
	bottom_container.visible = false
	_set_level_active(top_viewport, true)
	_set_level_active(bottom_viewport, false) # Luna dibekukan sampai giliran dia
	GameBridge.active_screen = GameBridge.Screen.TOP
	GameBridge.screen_switched.emit(GameBridge.active_screen)
	_play_stage_music(ALLEN_MUSIC, ALLEN_VOLUME_DB)


func _show_bottom_screen() -> void:
	top_container.visible = false
	bottom_container.visible = true
	_set_level_active(bottom_viewport, true)
	_set_level_active(top_viewport, false)
	GameBridge.active_screen = GameBridge.Screen.BOTTOM
	GameBridge.screen_switched.emit(GameBridge.active_screen)
	_play_stage_music(LUNA_MUSIC, LUNA_VOLUME_DB)


func _set_level_active(viewport: SubViewport, active: bool) -> void:
	for child: Node in viewport.get_children():
		if child == _top_backdrop or child == _bottom_backdrop:
			continue
		child.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


# ------------------------
# STAGE
# ------------------------
func _load_stage(index: int) -> void:
	if index < 0 or index >= surface_levels.size() or index >= underground_levels.size():
		push_warning("Indeks stage tidak valid: %d" % index)
		return

	var packed_top := load(surface_levels[index]) as PackedScene
	var packed_bottom := load(underground_levels[index]) as PackedScene
	if packed_top == null or packed_bottom == null:
		push_error("Gagal memuat scene stage %d" % index)
		return

	_cancel_switch_tween()
	_clear_viewport(top_viewport)
	_clear_viewport(bottom_viewport)

	if _top_backdrop != null:
		_top_backdrop.set_kind(
			WorldBackdropScript.Kind.SURFACE_DAY if index == 0 else WorldBackdropScript.Kind.SURFACE_DUSK
		)

	var new_top_scene := packed_top.instantiate()
	var new_bottom_scene := packed_bottom.instantiate()

	top_viewport.add_child(new_top_scene)
	bottom_viewport.add_child(new_bottom_scene)

	# Stage baru selalu dimulai dari layar Allen (musik Allen ikut dimulai)
	_show_top_screen()


func _clear_viewport(viewport: SubViewport) -> void:
	for child: Node in viewport.get_children():
		if child == _top_backdrop or child == _bottom_backdrop:
			continue
		viewport.remove_child(child)
		child.queue_free()


# ------------------------
# PINDAH KE LUNA
# ------------------------
func _on_signal_state_changed(is_active: bool) -> void:
	# completed_stage() juga memancarkan sinyal ini dengan nilai false
	if is_active and not GameBridge.is_game_over:
		switch_to_underground()


func switch_to_underground() -> void:
	if is_switching or GameBridge.is_game_over:
		return
	is_switching = true

	# Bekukan layar Allen segera agar pemain tidak mati saat layar sedang menghitam
	_set_level_active(top_viewport, false)
	Game.stop_music(0.8)

	_switch_tween = create_tween()
	_switch_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.8)
	_switch_tween.tween_callback(_show_bottom_screen)
	_switch_tween.tween_interval(0.6)
	_switch_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.8)
	_switch_tween.tween_callback(func(): is_switching = false)
	
