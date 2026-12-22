// The harbour: small wind waves over dark green water that mirrors the sky; pale where it meets the quay.
shader_type spatial;

uniform vec3 deep : source_color = vec3(0.035, 0.115, 0.150);
uniform vec3 shallow : source_color = vec3(0.10, 0.23, 0.23);
uniform float shore = -31.0;
uniform vec4 pond = vec4(0.0); // middle x/z and radius: a still pond instead of the harbour
uniform sampler2D dice : filter_nearest, repeat_enable;

varying vec3 v_world;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Each layer of ripples is turned and drifts its own way, smaller and quicker than the last.
float waves(vec2 p, float detail) {
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float h = 0.0;
	float size = 0.5;
	p *= 0.45;
	for (int i = 0; i < 4; i++) {
		h += (noise(p + vec2(TIME * 0.22, TIME * 0.35)) - 0.5) * size * (i < 2 ? 1.0 : detail);
		p = turn * p * 2.05 + 17.0;
		size *= 0.55;
	}
	return h;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool still = pond.z > 0.0;
	vec2 w = v_world.xz * (still ? vec2(2.6) : vec2(0.8, 1.25));
	float calm = still ? 0.22 : 1.0;
	float near = smoothstep(70.0, 12.0, -VERTEX.z);
	float e = mix(0.35, 0.09, near);
	float h = waves(w, near);
	vec2 slope = vec2(waves(w + vec2(e, 0.0), near) - h, waves(w + vec2(0.0, e), near) - h) / e;
	vec3 up = normalize(vec3(-slope.x * 0.30 * calm, 1.0, -slope.y * 0.30 * calm));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float bank = still ? pond.z - length(v_world.xz - pond.xy) : shore - v_world.z;
	float wall = smoothstep(still ? 1.1 : 2.2, 0.0, bank);
	float foam = smoothstep(0.62, 0.80, wall * 0.62 + h * 0.8 + noise(w * 6.0) * 0.22);
	foam *= still ? 0.0 : 1.0;
	ALBEDO = mix(mix(deep, shallow, clamp(wall * 0.7 + h * 0.9, 0.0, 1.0)), vec3(0.75, 0.80, 0.80), foam * 0.6);
	ROUGHNESS = mix(mix(0.22, 0.07, near), 0.6, foam);
	SPECULAR = 0.55;
}
