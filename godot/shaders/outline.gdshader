shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform float width = 0.012;
uniform vec4 line_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = line_color.rgb;
}
