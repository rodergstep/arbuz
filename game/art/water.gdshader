// River water: depth colour (deep blue in the middle, clear and light at the banks), slow flowing
// ripples with bright crests, foam along the banks, and a glossy surface so the sun glints and
// the sky is reflected (screen-space reflections on Forward+). World-space, so it needs no UVs.
shader_type spatial;

uniform vec3 shallow_color : source_color = vec3(0.50, 0.82, 0.88);
uniform vec3 deep_color : source_color = vec3(0.16, 0.44, 0.74);
uniform vec3 foam_color : source_color = vec3(0.96, 0.99, 1.0);
uniform float river_x = 12.0;
uniform float half_width = 2.0;
uniform float flow_speed = 0.5;

varying vec3 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ripples(vec2 p, float t) {
	vec2 flow = vec2(0.0, t * flow_speed);
	float a = noise(p * vec2(1.7, 0.8) - flow);
	float b = noise(p * vec2(3.6, 1.8) - flow * 1.7 + 11.0);
	return a * 0.6 + b * 0.4;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float r = ripples(p, TIME);
	float bank = clamp(abs(p.x - river_x) / half_width, 0.0, 1.0);
	vec3 col = mix(deep_color, shallow_color, smoothstep(0.05, 1.0, bank) * 0.85 + (r - 0.5) * 0.3);
	col += smoothstep(0.70, 0.86, r) * 0.16;
	float foam = smoothstep(0.80, 1.0, bank + (noise(p * 4.0 + TIME * 0.2) - 0.5) * 0.3);
	col = mix(col, foam_color, foam * 0.85);
	ALBEDO = col;
	ROUGHNESS = mix(0.1, 0.6, foam);
	SPECULAR = 0.8;
	// small ripples bend the surface normal so the glints break up
	float e = 0.06;
	float dx = ripples(p + vec2(e, 0.0), TIME) - r;
	float dz = ripples(p + vec2(0.0, e), TIME) - r;
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(dx, 0.0, dz, 0.0)).xyz * 1.6);
}
