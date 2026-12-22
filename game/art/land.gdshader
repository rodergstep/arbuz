// Ground with hills: scanned meadow, dusty road, stones and bare soil. Where the roads, the water and the
// trodden yards are comes from one baked map (LandField.masks), the same grid the ground is made of.
shader_type spatial;

uniform sampler2D map : filter_linear, repeat_disable; // r: metres outside a road, g: from its middle, b: outside water, a: worn (below 0: under trees)
uniform float reach = 60.0; // half the side of the mapped square
uniform float cells = 241.0; // grid points on one side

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
uniform sampler2D dice : filter_nearest, repeat_enable;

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

float rut(float middle) {
	float k = (middle - 0.95) / 0.27;
	return exp(-k * k);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = NORMAL;
}

void fragment() {
	vec2 w = v_world.xz;
	vec4 here = texture(map, ((w + reach) / (2.0 * reach) * (cells - 1.0) + 0.5) / cells);
	float road = here.r;
	float middle = here.g;
	float bank = here.b;
	float cart = step(middle, 9.0);
	float slope = 1.0 - normalize(v_up).y;
	float broad = noise(w * 0.11 + 7.0);
	float patchy = noise(w * 0.45);
	float fine = noise(w * 2.6);
	// Bare: roads, trodden yards, the water's edge, and banks too steep for turf.
	float torn = noise(w * 6.5);
	float bare_slope = smoothstep(0.30, 0.36, slope - 0.02 + (patchy - 0.5) * 0.16 + (fine - 0.5) * 0.16 + (torn - 0.5) * 0.06);
	float edge = min(road, bank - 0.45) + (patchy - 0.5) * 1.1 * smoothstep(-0.6, 0.6, bank) + (fine - 0.5) * 0.45;
	edge = min(edge, 1.4 - 2.1 * max(here.a, 0.0) + (fine - 0.5) * 0.5);
	edge = mix(edge, -1.0, bare_slope);

	vec2 uv1 = w * 0.42;
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w * 0.17;
	float swap = smoothstep(0.35, 0.65, noise(w * 0.8 + 3.0));
	vec3 meadow = mix(texture(meadow_albedo, uv1).rgb, texture(meadow_albedo, uv2).rgb, swap) * meadow_tint;
	meadow *= mix(vec3(0.72, 0.80, 0.70), vec3(1.22, 1.10, 0.86), broad);
	// Lush and green low by the water, dry and pale on the tops and the steeper banks.
	float dry = smoothstep(3.0, 11.0, v_world.y + (patchy - 0.5) * 2.0) * 0.8 + smoothstep(0.03, 0.16, slope) * 0.4;
	// At the rim it is the plain meadow the far land goes on with.
	float inland = smoothstep(0.0, 9.0, reach - max(abs(w.x), abs(w.y)));
	float lush = smoothstep(9.0, 1.0, bank) * inland;
	meadow *= mix(vec3(1.0), vec3(1.34, 1.12, 0.74), clamp(dry * (1.0 - lush), 0.0, 1.0));
	meadow *= mix(vec3(1.0), vec3(0.74, 0.92, 0.66), lush * 0.8);
	// Fallen leaves and thin grass under the trees.
	float wood = inland * max(-here.a, 0.0) * smoothstep(0.25, 0.6, fine * 0.5 + patchy * 0.5 + max(-here.a, 0.0) * 0.45);
	vec3 litter = texture(dust_albedo, w * 0.55).rgb * mix(vec3(0.27, 0.23, 0.15), vec3(0.42, 0.30, 0.16), step(0.62, noise(w * 9.0)));
	meadow = mix(meadow * mix(1.0, 0.8, wood), litter, wood * 0.62);
	vec3 meadow_n = mix(texture(meadow_normal, uv1).rgb, texture(meadow_normal, uv2).rgb, swap);
	vec3 meadow_o = texture(meadow_orm, uv1).rgb;

	vec2 uv3 = w * 0.36;
	vec2 uv4 = mat2(vec2(0.70, 0.71), vec2(-0.71, 0.70)) * w * 0.23;
	vec3 dust = mix(texture(dust_albedo, uv3).rgb, texture(dust_albedo, uv4).rgb, swap) * dust_tint;
	float gravel = smoothstep(0.42, 0.72, noise(w * 0.7 + 11.0) * 0.7 + fine * 0.3 + (1.0 - rut(middle)) * 0.10);
	// Inner bends are gravel beaches.
	gravel = max(gravel, smoothstep(1.6, 0.4, bank) * (1.0 - bare_slope));
	vec3 stones = texture(stones_albedo, w * 0.5).rgb * vec3(1.05, 1.12, 1.22);
	vec3 soil = dust * vec3(0.66, 0.56, 0.48);
	vec3 dirt = mix(mix(dust, stones, gravel), soil, bare_slope * smoothstep(0.0, 0.6, road));
	vec3 dirt_n = mix(texture(dust_normal, uv3).rgb, texture(stones_normal, w * 0.5).rgb, gravel);
	vec3 dirt_o = mix(texture(dust_orm, uv3).rgb, texture(stones_orm, w * 0.5).rgb, gravel);
	// Roots and small stones show in a torn bank.
	float roots = smoothstep(0.80, 0.90, 1.0 - abs(noise(vec2(w.x + w.y, v_world.y * 1.6) * 2.4) - 0.5) * 2.0);
	dirt *= mix(1.0, mix(0.62, 1.25, torn), bare_slope) * (1.0 - 0.22 * roots * bare_slope);
	float worn = rut(middle) * cart;
	dirt *= mix(mix(0.92, 1.08, broad), 0.72, worn * 0.8);

	float blades = dot(meadow, vec3(0.8, 1.6, 0.4));
	float grass = smoothstep(-0.35, 0.25, edge + (blades - 0.35) * 0.8);
	float strip = step(0.6, bank) * cart * smoothstep(0.42, 0.12, middle + (patchy - 0.5) * 0.5) * smoothstep(0.34, 0.50, 0.5 + 0.25 * (sin(w.x * 0.9) + sin(w.y * 0.9)));
	grass = max(grass, strip * 0.85);
	// Rain stands in the ruts here and there, where the road is level.
	float puddle = smoothstep(0.80, 0.84, noise(w * 0.55 + 60.0) * 0.72 + worn * 0.14 + patchy * 0.10 + fine * 0.05) * smoothstep(0.012, 0.004, slope) * step(road, 0.0);
	grass *= 1.0 - puddle;
	float seam = grass * (1.0 - grass) * 4.0;
	float wet = smoothstep(0.35, -0.05, bank + (fine - 0.5) * 0.2);
	ALBEDO = mix(dirt * mix(1.0, 0.55, wet), meadow, grass) * (1.0 - 0.28 * seam);
	NORMAL_MAP = mix(dirt_n, meadow_n, grass);
	NORMAL_MAP_DEPTH = mix(1.1, 0.8, grass);
	vec3 orm = mix(dirt_o, meadow_o, grass);
	ALBEDO = mix(ALBEDO, ALBEDO * 0.42, puddle);
	NORMAL_MAP_DEPTH *= 1.0 - puddle * 0.96;
	AO = orm.r;
	ROUGHNESS = clamp(orm.g * mix(1.0, 0.94, worn), 0.55, 1.0) * mix(1.0, 0.6, wet);
	ROUGHNESS = mix(ROUGHNESS, 0.06, puddle);
	SPECULAR = mix(0.35, 0.6, puddle);
}
