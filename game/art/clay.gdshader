// Cloth, clay and paint: one colour, but never one even tone or one even shine. For the few things built
// from plain shapes (Blocks.mesh).
shader_type spatial;

uniform vec4 base_color : source_color = vec4(1.0);
uniform float gradient = 0.12;
uniform float gradient_scale = 0.35;

varying float v_height;
varying vec3 v_local;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_height = VERTEX.y;
	v_local = VERTEX;
}

void fragment() {
	float g = clamp(v_height * gradient_scale + 0.5, 0.0, 1.0);
	float mottle = noise3(v_local * 9.0) * 0.6 + noise3(v_local * 31.0) * 0.4;
	ALBEDO = base_color.rgb * COLOR.rgb * mix(1.0 - gradient, 1.0, g) * (0.92 + 0.16 * mottle);
	ROUGHNESS = 0.66 + 0.26 * mottle;
	SPECULAR = 0.35;
	RIM = 0.12;
	RIM_TINT = 0.6;
}
