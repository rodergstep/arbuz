// Grass blades, stems and petals built as geometry (no alpha, so no overdraw). Vertex colour:
// R wind and height (0 root, 1 tip), G random per blade, B shade. Sunlight passes through thin parts.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 root_color : source_color = vec3(0.17, 0.26, 0.07);
uniform vec3 tip_color : source_color = vec3(0.50, 0.62, 0.20);
uniform vec3 dry_color : source_color = vec3(0.70, 0.62, 0.32);
uniform float dryness = 0.16;
uniform float through = 0.5;
uniform float bend = 0.07;
uniform float rough = 0.62;
// Him or his car, at the height of his chest (PlayCamera).
global uniform vec3 view_focus;

varying float v_broad;
varying vec2 v_air; // Where the town says so (MultiMesh custom data): how dry, how lush.

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_air = INSTANCE_CUSTOM.xy;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_broad = noise(world.xz * 0.11 + 7.0);
	// Gusts travel over the meadow; each blade also trembles a little on its own.
	float gust = noise(world.xz * 0.22 - vec2(TIME * 0.55, TIME * 0.2)) - 0.35;
	float shake = sin(TIME * 3.1 + COLOR.g * 40.0 + world.x * 2.0) * 0.18;
	vec3 push = vec3(0.9, 0.0, 0.35) * (gust + shake) * bend * COLOR.r * COLOR.r;
	// Grass, flowers and wheat part round his feet: away from him, and a little down.
	vec2 away = world.xz - view_focus.xz;
	float near = 1.0 - smoothstep(0.15, 0.75, length(away));
	near *= 1.0 - smoothstep(1.0, 2.5, abs(world.y - view_focus.y));
	push += vec3(normalize(away + 0.001), 0.0).xzy * vec3(0.38, 0.0, 0.38) * near * COLOR.r;
	push.y -= 0.30 * near * COLOR.r * max(0.0, VERTEX.y);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	vec3 col = mix(root_color, tip_color, smoothstep(0.0, 1.0, COLOR.r));
	col = mix(col, dry_color, step(1.0 - dryness - v_air.x * 0.30, COLOR.g) * 0.75);
	col *= mix(vec3(0.76, 0.84, 0.74), vec3(1.18, 1.08, 0.88), v_broad) * (0.82 + 0.36 * fract(COLOR.g * 7.0)) * COLOR.b;
	col *= mix(vec3(1.0), vec3(1.30, 1.10, 0.78), v_air.x) * mix(vec3(1.0), vec3(0.76, 0.92, 0.70), v_air.y * 0.8);
	ALBEDO = col;
	// Both sides of a blade are lit like the meadow it stands in.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	AO = mix(0.45, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.6;
	BACKLIGHT = col * through;
}
