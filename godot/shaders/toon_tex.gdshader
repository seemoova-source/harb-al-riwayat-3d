shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rim_amount : hint_range(0.0, 1.5) = 0.35;
uniform vec3 rim_color : source_color = vec3(0.95, 0.20, 0.12);
uniform float glow : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	SPECULAR = 0.05;
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = smoothstep(0.58, 0.88, f);
	EMISSION = rim_color * rim * rim_amount + rim_color * glow;
}
