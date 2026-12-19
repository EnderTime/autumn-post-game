shader_type sky;

uniform vec3 top_color : source_color = vec3(0.46, 0.68, 0.84);
uniform vec3 mid_color : source_color = vec3(0.88, 0.82, 0.72);
uniform vec3 horizon_color : source_color = vec3(0.99, 0.84, 0.62);
uniform vec3 ground_color : source_color = vec3(0.68, 0.54, 0.40);

void sky() {
	float y = EYEDIR.y;
	vec3 col;
	if (y >= 0.0) {
		float t1 = smoothstep(0.0, 0.28, y);
		float t2 = smoothstep(0.20, 0.82, y);
		col = mix(horizon_color, mid_color, t1);
		col = mix(col, top_color, t2);
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, -0.35, y));
	}
	// Subtle cozy sun disc glow
	float sun_dot = max(dot(normalize(EYEDIR), normalize(LIGHT0_DIRECTION)), 0.0);
	col += vec3(1.0, 0.90, 0.68) * pow(sun_dot, 36.0) * 0.45;
	col += vec3(1.0, 0.96, 0.84) * step(0.9985, sun_dot) * 0.75;
	COLOR = col;
}
