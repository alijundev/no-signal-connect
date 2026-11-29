extends Control
## Menu utama: video latar, judul dan tombol di sisi kiri.
## Urutan intro: judul "diketik" -> subtitle -> tombol muncul satu-satu.

const VIDEO_PATH := "res://assets/video/menu_bg.ogv"
const BUTTON_SIZE := Vector2(256, 32)   # lebar x tinggi tombol (font tetap 16)
const BUTTON_SPACING := 8               # jarak antar tombol
const LEFT_MARGIN := 40.0               # jarak konten dari tepi kiri
const CONTENT_WIDTH := 340.0            # lebar kolom kiri
const TITLE_HEIGHT := 92.0              # tinggi area judul (dua baris)
const DIM_STRENGTH := 0.2               # peredam gelap seluruh video (0 - 1)
const SHADE_STRENGTH := 0.7             # bayangan gelap di sisi kiri (0 - 1)

@onready var content: VBoxContainer = $Content
@onready var menu: VBoxContainer = $Content/Menu
@onready var title: PixelTitle = $Content/Title
@onready var subtitle: Label = $Content/Subtitle
@onready var version_label: Label = $Footer/Version
@onready var play_button: RetroButton = $Content/Menu/PlayButton
@onready var settings_button: RetroButton = $Content/Menu/SettingsButton
@onready var feedback_button: RetroButton = $Content/Menu/FeedbackButton
@onready var credits_button: RetroButton = $Content/Menu/CreditsButton
@onready var exit_button: RetroButton = $Content/Menu/ExitButton

var _buttons: Array[RetroButton] = []


func _ready() -> void:
	_buttons = [play_button, settings_button, feedback_button, credits_button, exit_button]
	version_label.text = "V%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")

	_build_video_background()
	_layout_left()

	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(Game.go_to.bind(Game.SCENE_SETTINGS))
	feedback_button.pressed.connect(Game.go_to.bind(Game.SCENE_FEEDBACK))
	credits_button.pressed.connect(Game.go_to.bind(Game.SCENE_CREDITS))
	exit_button.pressed.connect(Game.quit_game)

	Game.play_music(Game.MUSIC_MENU)
	_play_intro()


func _on_play_pressed() -> void:
	GameBridge.current_stage = 0
	GameBridge.is_signal_active = false
	Game.go_to(Game.SCENE_INTRO)


# ------------------------
# VIDEO LATAR
# ------------------------
func _build_video_background() -> void:
	var layers: Array[Control] = []

	var video: VideoStreamPlayer = null
	if ResourceLoader.exists(VIDEO_PATH):
		video = VideoStreamPlayer.new()
		video.stream = load(VIDEO_PATH)
		video.expand = true
		video.loop = true
		video.volume_db = -80.0   # video dibisukan, musik diputar oleh Game
		video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layers.append(video)
	else:
		push_warning("Video menu tidak ditemukan: " + VIDEO_PATH)

	# Peredam gelap seluruh layar
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, DIM_STRENGTH)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.append(dim)

	# Bayangan gradasi di sisi kiri supaya judul dan tombol terbaca
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, SHADE_STRENGTH))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0, 0)
	grad_tex.fill_to = Vector2(1, 0)
	grad_tex.width = 256
	grad_tex.height = 8
	var shade := TextureRect.new()
	shade.texture = grad_tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.append(shade)

	# Taruh di paling belakang (di bawah Content dan Footer)
	for i in layers.size():
		add_child(layers[i])
		move_child(layers[i], i)
		layers[i].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if video:
		video.play()


# ------------------------
# TATA LETAK KIRI
# ------------------------
func _layout_left() -> void:
	content.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	content.offset_left = LEFT_MARGIN
	content.offset_right = LEFT_MARGIN + CONTENT_WIDTH
	content.offset_top = 0.0
	content.offset_bottom = 0.0

	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.add_theme_constant_override("separation", BUTTON_SPACING)
	for b in _buttons:
		b.custom_minimum_size = BUTTON_SIZE

	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	title.text = "NO SIGNAL,\nCONNECT!"
	title.second_part = "CONNECT"
	title.align_left = true
	title.font_size = 32
	title.custom_minimum_size = Vector2(0, TITLE_HEIGHT)


# ------------------------
# ANIMASI INTRO MENU
# ------------------------
func _play_intro() -> void:
	title.visible_chars = 0
	subtitle.modulate.a = 0.0
	for b in _buttons:
		b.modulate.a = 0.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE # belum bisa di-hover saat intro

	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(title.reveal.bind(0.8))
	tw.tween_interval(1.0)
	tw.tween_callback(func(): subtitle.modulate.a = 1.0)
	tw.tween_interval(0.25)
	for i in _buttons.size():
		tw.tween_callback(_show_button.bind(i))
		tw.tween_interval(0.09)
	tw.tween_callback(_finish_intro)


func _show_button(i: int) -> void:
	_buttons[i].modulate.a = 1.0
	Game.play_sfx("move", 0.8 + i * 0.12)


func _finish_intro() -> void:
	for b in _buttons:
		b.mouse_filter = Control.MOUSE_FILTER_STOP
	# Subtitle berkedip seperti "PRESS START"
	var blink := create_tween().set_loops()
	blink.tween_property(subtitle, "modulate:a", 1.0, 0.0)
	blink.tween_interval(0.9)
	blink.tween_property(subtitle, "modulate:a", 0.25, 0.0)
	blink.tween_interval(0.5)
