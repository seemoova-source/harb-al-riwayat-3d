shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back, depth_draw_opaque;

uniform vec4 colour : source_color = vec4(0.09, 0.09, 0.11, 1.0);
uniform float thickness = 0.018;
uniform float rim_amount : hint_range(0.0, 1.5) = 0.5;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = colour.rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = smoothstep(0.55, 0.9, f);
	EMISSION = vec3(0.9, 0.10, 0.06) * rim * rim_amount;
}
