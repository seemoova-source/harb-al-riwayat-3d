shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D tex : source_color, filter_linear;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.30;
uniform float gamma_fix : hint_range(1.0, 2.4) = 2.2;

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = pow(c.rgb, vec3(gamma_fix));
	ALPHA = step(alpha_cut, c.a);
}
