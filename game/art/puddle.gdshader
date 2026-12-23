// Rain water in a hollow of the road: a still dark mirror with a wet muddy edge. Steps and jumps send rings
// over it (Puddle).
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;

uniform vec3 water : source_color = vec3(0.16, 0.17, 0.15);
uniform vec3 mud : source_color = vec3(0.16, 0.11, 0.07);
uniform float seed = 0.0;
uniform float now = 0.0;
uniform vec4 rings[6]; // where (x, z from the middle, metres), when it began, how strong

varying vec2 at; // metres from the middle

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	at = UV2;
}

void fragment() {
	// UV runs from -1 to 1 over the oval; the noise makes a shore of it.
	float shore = 1.0 - length(UV) - 0.24 * noise(at * 2.1 + seed) - 0.07 * noise(at * 7.0 + seed);
	float wet = smoothstep(0.0, 0.10, shore);
	float pool = smoothstep(0.10, 0.15, shore);
	vec2 slope = vec2(noise(at * 5.0 + TIME * 0.35), noise(at * 5.0 - TIME * 0.31 + 9.0)) * 0.035 - 0.0175;
	for (int i = 0; i < 6; i++) {
		float age = now - rings[i].z;
		if (rings[i].w <= 0.0 || age < 0.0 || age > 2.2) {
			continue;
		}
		vec2 off = at - rings[i].xy;
		float far = length(off);
		float front = age * 1.25;
		float shape = exp(-pow((far - front * 0.75) * 4.5, 2.0)) * step(far, front + 0.1);
		slope += off / max(far, 0.02) * sin((far - front) * 26.0) * shape * rings[i].w * exp(-age * 1.7) * 0.42;
	}
	slope *= pool;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);
	ALBEDO = mix(mud, water, pool);
	ROUGHNESS = mix(0.55, 0.05, pool);
	SPECULAR = mix(0.3, 0.75, pool);
	ALPHA = wet * mix(0.62, 0.93, pool * smoothstep(0.13, 0.45, shore));
}
