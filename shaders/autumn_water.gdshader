shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_toon, specular_toon;

uniform vec4 shallow_color : source_color = vec4(0.38, 0.72, 0.74, 0.80);
uniform vec4 deep_color : source_color = vec4(0.22, 0.48, 0.58, 0.88);
uniform vec4 sparkle_color : source_color = vec4(0.98, 0.96, 0.84, 1.0);
uniform float pixel_scale = 2.4;

void fragment() {
	vec2 uv = floor(UV * vec2(120.0, 24.0) * pixel_scale) / (vec2(120.0, 24.0) * pixel_scale);
	float t = TIME * 0.85;
	float w1 = sin(uv.x * 48.0 - t * 2.2 + uv.y * 8.0);
	float w2 = cos(uv.x * 32.0 - t * 1.6 - uv.y * 16.0);
	float band = (w1 + w2) * 0.5;
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(-0.3, 0.45, band));
	float sparkle = step(0.86, sin(uv.x * 110.0 - t * 3.1) * cos(uv.y * 36.0 + t * 2.4));
	col = mix(col, sparkle_color.rgb, sparkle * 0.65);
	ALBEDO = col;
	ALPHA = 0.84;
	ROUGHNESS = 0.25;
}
