shader_type canvas_item;
// Gradasi atas->bawah untuk isi huruf judul.
// Isi huruf ditandai lewat alpha warna: 0.99 = kelompok A, 0.97 = kelompok B.

uniform vec4 a_top : source_color = vec4(0.64, 0.66, 0.69, 1.0);
uniform vec4 a_bottom : source_color = vec4(0.17, 0.18, 0.20, 1.0);
uniform vec4 b_top : source_color = vec4(0.71, 1.0, 0.48, 1.0);
uniform vec4 b_bottom : source_color = vec4(0.12, 0.60, 0.25, 1.0);
uniform vec2 a_range = vec2(0.0, 28.0);   // y atas dan bawah huruf (koordinat lokal)
uniform vec2 b_range = vec2(0.0, 28.0);

varying vec2 local_pos;
varying vec4 vert_color;

void vertex() {
	local_pos = VERTEX;
	vert_color = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 col = vert_color;
	if (col.a < 0.995) {
		bool is_b = col.a < 0.98;
		vec2 r = is_b ? b_range : a_range;
		float t = clamp((local_pos.y - r.x) / max(r.y - r.x, 1.0), 0.0, 1.0);
		vec4 top = is_b ? b_top : a_top;
		vec4 bottom = is_b ? b_bottom : a_bottom;
		col = vec4(mix(top.rgb, bottom.rgb, t), 1.0);
	}
	COLOR = vec4(col.rgb, col.a * tex.a);
}