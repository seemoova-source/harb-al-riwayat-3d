shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// Dark body with a bright rim: a shadow reads against pale sand because its
// middle is near-black, and its edge carries the game's gold so it still feels
// like the same world.
uniform vec4 core_color : source_color = vec4(0.04, 0.02, 0.09, 1.0);
uniform vec4 rim_color : source_color = vec4(0.96, 0.78, 0.34, 1.0);
uniform float alpha : hint_range(0.0, 1.0) = 0.9;
uniform float rim_power : hint_range(0.5, 6.0) = 2.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float turbulence : hint_range(0.0, 1.0) = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	// a little noise so the body is smoke, not a solid cone
	float n = hash(floor(UV * 24.0) + floor(TIME * 6.0));
	float body = mix(1.0, n, turbulence * 0.6);
	vec3 col = mix(core_color.rgb, rim_color.rgb, smoothstep(0.32, 0.88, fres));
	ALBEDO = col * body;
	ALPHA = clamp((0.30 + 0.70 * fres) * alpha * body * (1.0 - fade), 0.0, 1.0);
}
