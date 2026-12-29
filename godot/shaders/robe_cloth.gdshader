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

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// fine paper fibre so the cloth is not one flat navy field
	float fib = vnoise(vec2(UV.x * 140.0, UV.y * 210.0)) * 0.55
		+ vnoise(vec2(UV.x * 34.0, UV.y * 52.0)) * 0.45;
	// soft vertical folds: the sway moves the mesh but does not bend the normals
	float fold = sin(UV.x * 6.28318 * 15.0 + sin(UV.y * 9.0) * 0.8) * 0.5 + 0.5;
	// heavier at the hem, a touch of light on the shoulders
	float v = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
	float vgrad = mix(0.66, 1.14, smoothstep(0.0, 1.0, v));

	vec3 cloth = robe_color * vgrad;
	cloth *= mix(0.90, 1.09, fold);
	cloth *= mix(0.88, 1.10, fib);

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = mix(cloth, rim_color, fres * 0.75);
	EMISSION = rim_color * fres * rim_strength * 0.30;
	ROUGHNESS = 0.95;
}
