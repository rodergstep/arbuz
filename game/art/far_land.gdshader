// The land beyond the shaped ground: first the same meadow, then green and gold fields with dark hedges
// between them, paler with the distance. The field pattern is repeated in VillagePlants, which plants
// trees along the hedges.
shader_type spatial;

uniform float downs = 0.0; // 1: the English coast, small hedged fields, woods, low cliffs
uniform float home = 60.0; // half the side of the shaped ground
uniform sampler2D dice : filter_nearest, repeat_enable;
uniform sampler2D meadow_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 meadow_tint : source_color = vec3(0.78, 0.80, 0.62);

varying vec3 v_world;
varying vec3 v_up;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(p) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = NORMAL;
}

void fragment() {
	vec2 at = v_world.xz;
	float slope = 1.0 - normalize(v_up).y;
	float broad = noise(at * 0.11 + 7.0);
	float patchy = noise(at * 0.45);
	// The very meadow of the shaped ground.
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * at * 0.17;
	float swap = smoothstep(0.35, 0.65, noise(at * 0.8 + 3.0));
	vec3 meadow = mix(texture(meadow_albedo, at * 0.42).rgb, texture(meadow_albedo, uv2).rgb, swap) * meadow_tint;
	meadow *= mix(vec3(0.72, 0.80, 0.70), vec3(1.22, 1.10, 0.86), broad);
	float dry = smoothstep(3.0, 11.0, v_world.y + (patchy - 0.5) * 2.0) * 0.8 + smoothstep(0.03, 0.16, slope) * 0.4;
	meadow *= mix(vec3(1.0), vec3(1.34, 1.12, 0.74), clamp(dry, 0.0, 1.0));
	// Fields.
	vec2 w = at + (vec2(noise(at * 0.02), noise(at * 0.02 + 40.0)) - 0.5) * 30.0;
	vec2 grid = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * w / vec2(44.0, 26.0);
	grid.x += floor(grid.y) * 0.37;
	vec2 cell = floor(grid);
	vec2 inside = min(fract(grid), 1.0 - fract(grid)) * vec2(44.0, 26.0);
	float pick = hash(cell + 100.0);
	vec3 col = meadow;
	if (pick < 0.20) {
		col = vec3(0.46, 0.33, 0.10);
	} else if (pick < 0.42) {
		col = vec3(0.135, 0.205, 0.040);
	} else if (pick < 0.58) {
		col = vec3(0.24, 0.27, 0.070);
	}
	col *= 0.80 + 0.40 * mix(broad, patchy, 0.5);
	float hedge = smoothstep(1.7, 0.6, min(inside.x, inside.y) + noise(at * 0.5) * 0.9);
	col = mix(col, vec3(0.045, 0.080, 0.022), hedge * 0.85);
	float out_of = max(abs(at.x), abs(at.y)) - home;
	float ragged = out_of + (noise(at * 0.06) - 0.5) * 30.0;
	float field = smoothstep(9.0, 13.0, ragged) * smoothstep(1.0, 6.0, out_of);
	if (downs > 0.5) {
		vec2 bent = at + (vec2(noise(at * 0.031), noise(at * 0.031 + 40.0)) - 0.5) * 26.0;
		vec2 plot = mat2(vec2(0.90, 0.43), vec2(-0.43, 0.90)) * bent / vec2(27.0, 17.0);
		plot.x += floor(plot.y) * 0.41;
		vec2 edge = min(fract(plot), 1.0 - fract(plot)) * vec2(27.0, 17.0);
		float kind = hash(floor(plot) + 30.0);
		vec3 crop = mix(vec3(0.105, 0.170, 0.040), vec3(0.200, 0.240, 0.070), hash(floor(plot) + 77.0));
		crop = kind > 0.86 ? vec3(0.36, 0.28, 0.10) : crop;
		crop = kind < 0.10 ? vec3(0.21, 0.145, 0.085) : crop;
		// The plough's lines, and cattle tracks.
		crop *= 0.88 + 0.12 * sin(plot.y * 60.0) * step(0.5, fract(kind * 7.0)) + 0.24 * (patchy - 0.5);
		float thick = 1.3 + noise(at * 0.35) * 1.9;
		float row = smoothstep(thick, thick - 0.9, min(edge.x, edge.y));
		float copse = smoothstep(0.60, 0.66, noise(at * 0.035 + 60.0) * 0.8 + noise(at * 0.12) * 0.2);
		vec3 trees = vec3(0.034, 0.070, 0.022) * (0.55 + 0.9 * noise(at * 0.8)) * (0.7 + 0.6 * noise(at * 0.27 + 5.0));
		crop = mix(crop, trees, max(row, copse) * 0.92);
		// Where it falls to the sea: earth and pale rock.
		float brink = smoothstep(2.6, 1.0, v_world.y + noise(at * 0.2) * 1.6) * step(at.y, -70.0);
		crop = mix(crop, vec3(0.42, 0.35, 0.25) * (0.7 + 0.5 * noise(vec2(at.x * 0.5, v_world.y * 3.0))), brink);
		col = crop;
	}
	ALBEDO = mix(meadow, col, field);
	NORMAL_MAP = mix(texture(meadow_normal, at * 0.42).rgb, texture(meadow_normal, uv2).rgb, swap);
	NORMAL_MAP_DEPTH = 0.8 * (1.0 - field);
	vec3 orm = texture(meadow_orm, at * 0.42).rgb;
	AO = mix(orm.r, 1.0, field);
	ROUGHNESS = mix(clamp(orm.g, 0.55, 1.0), 0.85, field);
	SPECULAR = 0.35;
}
