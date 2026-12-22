// The village ground: one surface blending scanned meadow, dusty road and stones. Roads and paths are
// line segments with a width, so their edges wander, carry wheel ruts and let the grass creep in.
shader_type spatial;

const int MAX_PATHS = 16;
uniform vec4 paths[MAX_PATHS]; // x/z of both ends
uniform float half_width[MAX_PATHS]; // below 1 m: a footpath without ruts
uniform int path_count = 0;
// A river bed cut along z: its middle (x), half the water's width, how deep (0: no river).
uniform vec3 river = vec3(0.0);

uniform sampler2D meadow_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stones_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stones_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stones_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 meadow_tint : source_color = vec3(0.78, 0.80, 0.62);
uniform vec3 dust_tint : source_color = vec3(0.80, 0.84, 0.86);

varying vec3 v_world;

// Random numbers from a table that RealVillage reads too: worked out here, they would come out different
// from the script's, and the blades would not stand where the ground is green.
uniform sampler2D dice : filter_nearest, repeat_enable;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(p) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// x: signed distance to the nearest road edge (negative inside), y: distance to its middle line,
// z: 1 on a cart road, 0 on a footpath
vec3 road_at(vec2 p) {
	vec3 best = vec3(1000.0, 1000.0, 0.0);
	for (int i = 0; i < path_count; i++) {
		vec2 a = paths[i].xy;
		vec2 ab = paths[i].zw - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float middle = length(p - a - ab * t);
		if (middle - half_width[i] < best.x) {
			best = vec3(middle - half_width[i], middle, step(1.0, half_width[i]));
		}
	}
	return best;
}

float rut(float middle) {
	float k = (middle - 0.95) / 0.27;
	return exp(-k * k);
}

// Metres outside the water's edge (negative in the river); the same sum as RealRiver.edge().
float river_edge(vec2 p) {
	float wander = 0.16 * sin(p.y * 0.55) + 0.09 * sin(p.y * 1.3 + 2.0);
	return abs(p.x - river.x + wander) - river.y;
}

float river_bed(vec2 p) {
	return river.z <= 0.0 ? 0.0 : -river.z * (1.0 - smoothstep(-0.65, 0.60, river_edge(p)));
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 road = road_at(world.xz);
	float on_road = smoothstep(0.5, -0.5, road.x);
	float swell = (noise(world.xz * 0.55) - 0.35) * 0.07 * (1.0 - on_road);
	VERTEX.y += swell - on_road * 0.02 - on_road * road.z * rut(road.y) * 0.045;
	if (river.z > 0.0) {
		float bed = river_bed(world.xz);
		VERTEX.y += bed;
		NORMAL = normalize(vec3(bed - river_bed(world.xz + vec2(0.1, 0.0)), 0.1, bed - river_bed(world.xz + vec2(0.0, 0.1))));
	}
	v_world = world;
}

void fragment() {
	vec2 w = v_world.xz;
	float broad = noise(w * 0.11 + 7.0);
	float patchy = noise(w * 0.45);
	float fine = noise(w * 2.6);
	vec3 road = road_at(w);
	float bank = river.z > 0.0 ? river_edge(w) : 1000.0;
	// The banks are bare soil, broken by the turf that hangs over them.
	float edge = min(road.x, bank - 0.30) + (patchy - 0.5) * 1.1 * smoothstep(-0.6, 0.6, bank) + (fine - 0.5) * 0.45;

	// Two scales, turned against each other, hide the repeat of the scan.
	vec2 uv1 = w * 0.42;
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w * 0.17;
	float swap = smoothstep(0.35, 0.65, noise(w * 0.8 + 3.0));
	vec3 meadow = mix(texture(meadow_albedo, uv1).rgb, texture(meadow_albedo, uv2).rgb, swap) * meadow_tint;
	meadow *= mix(vec3(0.72, 0.80, 0.70), vec3(1.22, 1.10, 0.86), broad);
	vec3 meadow_n = mix(texture(meadow_normal, uv1).rgb, texture(meadow_normal, uv2).rgb, swap);
	vec3 meadow_o = texture(meadow_orm, uv1).rgb;

	vec2 uv3 = w * 0.36;
	vec2 uv4 = mat2(vec2(0.70, 0.71), vec2(-0.71, 0.70)) * w * 0.23;
	vec3 dust = mix(texture(dust_albedo, uv3).rgb, texture(dust_albedo, uv4).rgb, swap) * dust_tint;
	float gravel = smoothstep(0.42, 0.72, noise(w * 0.7 + 11.0) * 0.7 + fine * 0.3 + (1.0 - rut(road.y)) * 0.10);
	vec3 stones = texture(stones_albedo, w * 0.5).rgb * vec3(1.05, 1.12, 1.22);
	vec3 dirt = mix(dust, stones, gravel);
	vec3 dirt_n = mix(texture(dust_normal, uv3).rgb, texture(stones_normal, w * 0.5).rgb, gravel);
	vec3 dirt_o = mix(texture(dust_orm, uv3).rgb, texture(stones_orm, w * 0.5).rgb, gravel);
	float worn = rut(road.y) * road.z;
	dirt *= mix(mix(0.92, 1.08, broad), 0.80, worn * 0.7);

	// Grass wins where the scan is light (blades) and in the strip between the wheels.
	float blades = dot(meadow, vec3(0.8, 1.6, 0.4));
	float grass = smoothstep(-0.35, 0.25, edge + (blades - 0.35) * 0.8);
	float strip = step(0.6, bank) * road.z * smoothstep(0.42, 0.12, road.y + (patchy - 0.5) * 0.5) * smoothstep(0.34, 0.50, 0.5 + 0.25 * (sin(w.x * 0.9) + sin(w.y * 0.9)));
	grass = max(grass, strip * 0.85);
	// A damp dark seam where soil meets turf.
	float seam = grass * (1.0 - grass) * 4.0;

	// Wet and dark near the water.
	float wet = smoothstep(0.22, -0.05, bank + (fine - 0.5) * 0.2);
	ALBEDO = mix(dirt * mix(1.0, 0.55, wet), meadow, grass) * (1.0 - 0.28 * seam);
	NORMAL_MAP = mix(dirt_n, meadow_n, grass);
	NORMAL_MAP_DEPTH = mix(1.1, 0.8, grass);
	vec3 orm = mix(dirt_o, meadow_o, grass);
	AO = orm.r;
	ROUGHNESS = clamp(orm.g * mix(1.0, 0.94, worn), 0.55, 1.0) * mix(1.0, 0.6, wet);
	SPECULAR = 0.35;
}
