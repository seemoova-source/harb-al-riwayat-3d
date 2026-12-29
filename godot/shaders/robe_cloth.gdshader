shader_type spatial;
render_mode cull_disabled;

// The paper-world boss's robe: one tapered body of cloth that moves at the hem
// and keeps a cold rim of light, so the figure separates from a near-black
// ground without a second light source.

uniform vec3 robe_color : source_color = vec3(0.045, 0.045, 0.062);
uniform vec3 rim_color : source_color = vec3(0.66, 0.74, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.0;
uniform float rim_strength : hint_range(0.0, 2.0) = 1.25;
uniform float wave_amp = 0.075;
uniform float wave_speed = 1.5;
uniform float height = 2.05;

void vertex() {
	// the hem sways, the shoulders stay put: cloth, not a block
	float hem = clamp((height * 0.5 - VERTEX.y) / height, 0.0, 1.0);
	hem = hem * hem;
	VERTEX.x += sin(TIME * wave_speed + VERTEX.z * 2.4 + VERTEX.y * 1.1) * wave_amp * hem;
	VERTEX.z += cos(TIME * wave_speed * 0.82 + VERTEX.x * 2.1) * wave_amp * hem;
	VERTEX.y += sin(TIME * wave_speed * 1.3 + VERTEX.x * 1.7) * wave_amp * 0.35 * hem;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = mix(robe_color, rim_color, fres * 0.75);
	EMISSION = rim_color * fres * rim_strength * 0.30;
	ROUGHNESS = 0.92;
}
