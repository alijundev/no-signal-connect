extends Node2D
## Cutscene penutup: Luna berada di dalam lubang jalan yang terbuka,
## Allen mengambil kabel tua untuk menarik Luna naik ke tepi kiri,
## lalu keduanya melompati lubang dan berjalan pulang bersama ke arah kanan.

const BOX_ALLEN := "res://assets/UI/chatbox boy.png"
const BOX_LUNA := "res://assets/UI/chatbox girl.png"

@export var walk_speed: float = 115.0
@export var climb_time: float = 0.9
@export var allen_step_sound: AudioStream
@export var luna_step_sound: AudioStream
@export var allen_jump_sound: AudioStream
@export var luna_jump_sound: AudioStream
@export var step_volume_db: float = -6.0
@export var jump_volume_db: float = -4.0

@onready var allen: AnimatedSprite2D = $Allen
@onready var luna: AnimatedSprite2D = $Luna
@onready var dialog: DialogBox = $DialogBox
@onready var cable_line: Line2D = $CableLine
@onready var cable_coil: ColorRect = $CableCoil

var _skipping: bool = false
var _allen_jump_player: AudioStreamPlayer
var _luna_jump_player: AudioStreamPlayer

func _ready() -> void:
	Game._apply_mode(Game.SCENE_OUTRO)
	_add_skip_hint()

	if ResourceLoader.exists(BOX_ALLEN):
		dialog.allen_box = load(BOX_ALLEN) as Texture2D
	if ResourceLoader.exists(BOX_LUNA):
		dialog.luna_box = load(BOX_LUNA) as Texture2D

	_play(allen, "idle", 1)
	_play(luna, "idle", -1)
	_add_steps(allen, allen_step_sound)
	_add_steps(luna, luna_step_sound)
	_allen_jump_player = _make_sfx_player(allen_jump_sound, jump_volume_db)
	_luna_jump_player = _make_sfx_player(luna_jump_sound, jump_volume_db)

	if cable_line != null:
		cable_line.visible = false

	await _run()

func _run() -> void:
	await get_tree().create_timer(0.6).timeout
	if _skipping or not is_inside_tree():
		return

	# 1. Luna memanggil dari bawah lubang
	await dialog.say("Luna", "Big bro, down here... I can see you.")
	if _skipping or not is_inside_tree():
		return

	# 2. Allen melihat celah & menenangkan Luna
	await dialog.say("Allen", "I see an opening. Hold on!")
	dialog.close()
	if _skipping or not is_inside_tree():
		return

	await _show_rescue_interlude()
	if _skipping or not is_inside_tree():
		return

	# 3. Dialog setelah Luna selamat naik di tepi kiri (berdiri di jalan solid)
	_play(allen, "idle", 1)
	_play(luna, "idle", -1)
	await get_tree().create_timer(0.3).timeout
	await dialog.say("Allen", "Thank goodness you're safe. Let's head home before those robots catch up.")
	if _skipping or not is_inside_tree():
		return
	await dialog.say("Luna", "Yeah, Let's go home.")
	dialog.close()
	if _skipping or not is_inside_tree():
		return

	# 4. Keduanya melompati lubang secara nyata lalu berjalan pulang ke kanan
	await _jump_and_walk_home()
	if not _skipping:
		_finish_outro()

func _show_rescue_interlude() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 1.0)
	bg.modulate.a = 0.0
	layer.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	margin.modulate.a = 0.0
	layer.add_child(margin)

	var label := Label.new()
	label.text = "Allen spotted a rope nearby and tossed it down into the crevice where Luna was, and Luna used it to climb back up to him."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1.0))
	label.add_theme_constant_override("line_spacing", 8)
	var font: Font = Game.RetroTheme.load_font()
	if font != null:
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 14)
	margin.add_child(label)

	# Fade ke layar hitam
	var t_in: Tween = create_tween()
	t_in.tween_property(bg, "modulate:a", 1.0, 0.4)
	await t_in.finished
	if _skipping or not is_inside_tree():
		layer.queue_free()
		return

	# Pindahkan Luna ke atas bersama Allen di balik layar hitam
	if cable_coil != null:
		cable_coil.visible = false
	if cable_line != null:
		cable_line.visible = false
	allen.global_position = Vector2(116.0, 341.0)
	luna.global_position = Vector2(174.0, 338.0)
	_play(allen, "idle", 1)
	_play(luna, "idle", -1)

	# Tampilkan teks narasi
	var t_text_in: Tween = create_tween()
	t_text_in.tween_property(margin, "modulate:a", 1.0, 0.35)
	await t_text_in.finished
	if _skipping or not is_inside_tree():
		layer.queue_free()
		return

	await get_tree().create_timer(4.0).timeout
	if _skipping or not is_inside_tree():
		layer.queue_free()
		return

	# Fade keluar kembali ke adegan dengan Luna sudah di atas bersama Allen
	var t_out: Tween = create_tween().set_parallel(true)
	t_out.tween_property(margin, "modulate:a", 0.0, 0.35)
	t_out.tween_property(bg, "modulate:a", 0.0, 0.5)
	await t_out.finished
	layer.queue_free()

func _jump_and_walk_home() -> void:
	# Luna melompati lubang lebih dulu, disusul Allen di belakangnya
	_traverse_hole_and_walk(luna, 338.0, _luna_jump_player, 860.0)
	await get_tree().create_timer(0.4).timeout
	if _skipping or not is_inside_tree():
		return
	await _traverse_hole_and_walk(allen, 341.0, _allen_jump_player, 780.0)
	await get_tree().create_timer(0.4).timeout

func _traverse_hole_and_walk(sprite: AnimatedSprite2D, ground_y: float, jump_player: AudioStreamPlayer, final_x: float) -> void:
	var takeoff_x: float = 186.0
	var land_x: float = 404.0

	# Jalan ke tepi lubang
	var pre_dist: float = maxf(takeoff_x - sprite.global_position.x, 0.0)
	if pre_dist > 1.0:
		_play(sprite, "walk", 1)
		var t_pre: Tween = create_tween()
		t_pre.tween_property(sprite, "global_position:x", takeoff_x, pre_dist / walk_speed)
		await t_pre.finished

	if _skipping or not is_inside_tree():
		return

	# Melompati lubang dengan kurva parabola
	_play(sprite, "jump", 1)
	if jump_player != null:
		jump_player.play()
	var jump_dur: float = 0.72
	var jump_height: float = 86.0
	var t_jump: Tween = create_tween()
	t_jump.tween_method(
		func(u: float) -> void:
			var x_pos: float = lerpf(takeoff_x, land_x, u)
			var y_arc: float = 4.0 * jump_height * u * (1.0 - u)
			sprite.global_position = Vector2(x_pos, ground_y - y_arc),
		0.0,
		1.0,
		jump_dur
	)
	await t_jump.finished

	if _skipping or not is_inside_tree():
		return

	# Jalan pulang ke arah kanan layar
	_play(sprite, "walk", 1)
	var post_dist: float = maxf(final_x - land_x, 0.0)
	var t_post: Tween = create_tween()
	t_post.tween_property(sprite, "global_position:x", final_x, post_dist / walk_speed)
	await t_post.finished

func _finish_outro() -> void:
	_skipping = true
	Game.go_to(Game.SCENE_WIN)

func _unhandled_input(event: InputEvent) -> void:
	if _skipping:
		return
	if event.is_action_pressed("ui_cancel"):
		Game.play_sfx("select")
		_finish_outro()
		get_viewport().set_input_as_handled()

func _add_skip_hint() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)

	var label := Label.new()
	label.text = "[ESC] SKIP"
	label.anchor_left = 1.0
	label.anchor_right = 1.0
	label.offset_left = -150.0
	label.offset_top = 14.0
	label.offset_right = -16.0
	label.offset_bottom = 38.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.modulate = Color(1.0, 1.0, 1.0, 0.7)
	var font: Font = Game.RetroTheme.load_font()
	if font != null:
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 10)
	layer.add_child(label)

func _add_steps(sprite: AnimatedSprite2D, stream: AudioStream) -> void:
	if sprite == null or stream == null:
		return
	var fs := Footsteps.new()
	add_child(fs)
	fs.setup(sprite, stream, step_volume_db)

func _make_sfx_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p

func _play(sprite: AnimatedSprite2D, prefix: String, face: int = 1) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var dir_name: String = prefix + ("_right" if face > 0 else "_left")
	if sprite.sprite_frames.has_animation(dir_name):
		sprite.flip_h = false
		if sprite.animation != dir_name or not sprite.is_playing():
			sprite.play(dir_name)
	elif sprite.sprite_frames.has_animation(prefix):
		sprite.flip_h = face < 0
		if sprite.animation != prefix or not sprite.is_playing():
			sprite.play(prefix)
