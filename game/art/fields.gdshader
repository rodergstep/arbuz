// Far fields and hills: a patchwork of ripe wheat, meadow, fallow soil and hay strips, with dark
// hedge lines between them. Only ever seen from afar, so it has colour and furrows but no scans.
shader_type spatial;

uniform float home = 0.0; // half the side of a meadow square these fields grow out of (0: none)

varying vec3 v_world;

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
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz + (vec2(noise(v_world.xz * 0.02), noise(v_world.xz * 0.02 + 40.0)) - 0.5) * 34.0;
	vec2 grid = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * w / vec2(46.0, 27.0);
	grid.x += floor(grid.y) * 0.37;
	vec2 cell = floor(grid);
	vec2 inside = min(fract(grid), 1.0 - fract(grid)) * vec2(46.0, 27.0);
	float pick = hash(cell + 3.0);
	vec3 wheat = vec3(0.56, 0.41, 0.15);
	vec3 meadow = vec3(0.15, 0.22, 0.055);
	vec3 young = vec3(0.21, 0.30, 0.07);
	vec3 soil = vec3(0.20, 0.14, 0.09);
	vec3 col = pick < 0.34 ? wheat : (pick < 0.68 ? meadow : (pick < 0.90 ? young : soil));
	float turn = hash(cell + 9.0) * 3.14;
	float furrow = sin(dot(w, vec2(cos(turn), sin(turn))) * 3.0) * 0.5 + 0.5;
	float near = smoothstep(150.0, 50.0, -VERTEX.z);
	col *= mix(1.0, 0.86 + 0.24 * furrow, near * 0.8);
	col *= 0.78 + 0.44 * noise(v_world.xz * 0.35) * noise(v_world.xz * 0.06 + 5.0) * 2.0;
	float hedge = smoothstep(1.6, 0.5, min(inside.x, inside.y) + noise(v_world.xz * 0.5) * 0.9);
	col = mix(col, vec3(0.06, 0.10, 0.03), hedge * 0.85);
	// Around the village its own meadow runs on for a while, with a ragged edge.
	float out_of = max(abs(v_world.x), abs(v_world.z)) - home;
	float still = home > 0.0 ? 1.0 - smoothstep(6.0, 16.0, out_of + (noise(v_world.xz * 0.06) - 0.5) * 34.0) : 0.0;
	vec3 turf = vec3(0.115, 0.165, 0.030) * (0.75 + 0.5 * noise(v_world.xz * 0.35));
	ALBEDO = mix(col, turf, max(still, home > 0.0 ? smoothstep(4.0, 0.0, out_of) : 0.0));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
