shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back, depth_draw_opaque;

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.45;
uniform float lift : hint_range(0.0, 0.6) = 0.06;
uniform vec3 rim_color : source_color = vec3(0.85, 0.15, 0.15);

void fragment() {
	ALBEDO = albedo.rgb + vec3(lift);
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
	SPECULAR = 0.1;
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = smoothstep(0.55, 0.85, f);
	EMISSION = rim_color * rim * rim_amount;
}
