class_name PixelTitle
extends Control
## Judul pixel: huruf 3D (extrude) + outline tegas, isi huruf bergradasi (atas -> bawah).
## Mendukung banyak baris ("\n") dan dua kelompok warna:
## kelompok A = awal teks, kelompok B = mulai dari kata `second_part`.

const Pal = preload("res://scripts/ui/retro_theme.gd")
const GRADIENT_SHADER := preload("res://shaders/title_gradient.gdshader")

@export var text := "NO SIGNAL,\nCONNECT!":
	set(value):
		text = value
		queue_redraw()
@export var font_size := 32
@export var extrude := 4
@export var outline := 2
@export var line_gap := 4
@export var align_left := false
@export var bob_height := 2
@export var second_part := "CONNECT"            ## huruf mulai dari kata ini memakai warna B
@export var use_gradient := true                ## matikan kalau gradasi bermasalah (jadi warna solid)

@export_group("Warna kelompok A (gelap)")
@export var a_top := Color("#a3a8b0")
@export var a_bottom := Color("#2b2e34")
@export var a_extrude := Color("#16171a")
@export var a_outline := Color("#0b0b0d")

@export_group("Warna kelompok B (hijau)")
@export var b_top := Color("#b6ff7a")
@export var b_bottom := Color("#1f9a3f")
@export var b_extrude := Color("#0d4d22")
@export var b_outline := Color("#04200d")

## Jumlah huruf yang tampil (-1 = semua). Dipakai efek mengetik di intro.
var visible_chars := -1:
	set(value):
		visible_chars = value
		queue_redraw()

var _bob := 0
var _mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if use_gradient:
		_mat = ShaderMaterial.new()
		_mat.shader = GRADIENT_SHADER
		material = _mat


func reveal(duration := 0.8) -> void:
	visible_chars = 0
	var tw := create_tween()
	tw.tween_property(self, "visible_chars", text.length(), duration)
	tw.tween_callback(func(): visible_chars = -1)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var b := roundi(sin(t * 2.2)) * bob_height
	if b != _bob:
		_bob = b
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var count := text.length() if visible_chars < 0 else mini(visible_chars, text.length())
	if count <= 0:
		return

	var lines := text.split("\n")
	var line_h := font.get_height(font_size) + line_gap
	var block_h := line_h * lines.size() - line_gap
	var top := floorf((size.y - extrude - block_h) * 0.5)
	var ascent := font.get_ascent(font_size)
	var cap_h := font_size * 0.875
	var split := text.find(second_part) if second_part != "" else -1

	# Posisi garis dasar tiap baris
	var bases: Array[float] = []
	for li in lines.size():
		bases.append(top + li * line_h + ascent + _bob)

	# Rentang gradasi tiap kelompok (di baris tempat kelompok itu berada)
	if _mat:
		var b_line := 0
		if split >= 0:
			b_line = mini(text.substr(0, split).count("\n"), lines.size() - 1)
		_mat.set_shader_parameter("a_top", a_top)
		_mat.set_shader_parameter("a_bottom", a_bottom)
		_mat.set_shader_parameter("b_top", b_top)
		_mat.set_shader_parameter("b_bottom", b_bottom)
		_mat.set_shader_parameter("a_range", Vector2(bases[0] - cap_h - 1.0, bases[0]))
		_mat.set_shader_parameter("b_range", Vector2(bases[b_line] - cap_h - 1.0, bases[b_line]))

	var idx := 0   # indeks huruf global (termasuk karakter "\n")
	for li in lines.size():
		var line := lines[li]
		var xs: Array[float] = []
		var total := 0.0
		for i in line.length():
			xs.append(total)
			total += font.get_string_size(line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x0 := float(outline) if align_left else floorf((size.x - total) * 0.5)

		for i in line.length():
			var gi := idx + i
			if gi >= count:
				break
			var ch := line[i]
			if ch == " ":
				continue
			var is_b := split >= 0 and gi >= split
			var ext := b_extrude if is_b else a_extrude
			var out := b_outline if is_b else a_outline
			var p := Vector2(x0 + xs[i], bases[li])

			# 1) pinggiran gelap di sekeliling ujung extrude
			_outline(font, p + Vector2(extrude, extrude), ch, out)
			# 2) lapisan extrude (kedalaman 3D)
			for e in range(extrude, 0, -1):
				draw_string(font, p + Vector2(e, e), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ext)
			# 3) outline huruf depan
			_outline(font, p, ch, out)
			# 4) isi huruf: alpha dipakai sebagai kode kelompok untuk shader gradasi
			var fill: Color
			if _mat:
				fill = Color(1, 1, 1, 0.97 if is_b else 0.99)
			else:
				fill = (b_top if is_b else a_top).lerp(b_bottom if is_b else a_bottom, 0.35)
			draw_string(font, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)
		idx += line.length() + 1


func _outline(font: Font, p: Vector2, ch: String, color: Color) -> void:
	for dx in [-outline, 0, outline]:
		for dy in [-outline, 0, outline]:
			if dx == 0 and dy == 0:
				continue
			draw_string(font, p + Vector2(dx, dy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
