// A shaped English town: asphalt streets that bend and climb, slab pavements, a mown lawn, gravel paths,
// a sandy beach and rock on the cliffs. Where everything is comes from two baked maps on the grid of the
// ground itself: LandField.masks and HarbourLand.street_map.
shader_type spatial;

uniform sampler2D map : filter_linear, repeat_disable; // r: metres outside any way, b: outside water, a: worn
uniform sampler2D street_map : filter_nearest, repeat_disable; // metres across and along a street, outside paving, from a crossing
uniform float reach = 60.0;
uniform float cells = 241.0;
uniform float half_street = 2.5;
uniform vec3 crossings[3]; // where he crosses a street on white stripes: x, z, metres along the street
uniform vec3 meadow_tint : source_color = vec3(0.78, 0.80, 0.62); // the far land's

uniform sampler2D meadow_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stones_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dice : filter_nearest, repeat_enable;

const float SLAB_TILE = 2.7; // metres of one scan: six rows of slabs, three in a row

varying vec3 v_world;
varying vec3 v_up;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// The street map, smooth between its points (its numbers are too big for half floats).
vec4 street_at(vec2 w) {
	vec2 g = (w + reach) / (2.0 * reach) * (cells - 1.0);
	ivec2 i = ivec2(clamp(floor(g), vec2(0.0), vec2(cells - 2.0)));
	vec2 f = g - vec2(i);
	vec4 a = texelFetch(street_map, i, 0);
	vec4 b = texelFetch(street_map, i + ivec2(1, 0), 0);
	vec4 c = texelFetch(street_map, i + ivec2(0, 1), 0);
	vec4 d = texelFetch(street_map, i + ivec2(1, 1), 0);
	// Where two streets meet, the points belong to different ones: take the nearest.
	if (max(max(abs(a.y - b.y), abs(a.y - c.y)), abs(a.y - d.y)) > 4.0) {
		vec4 near = f.x < 0.5 ? (f.y < 0.5 ? a : c) : (f.y < 0.5 ? b : d);
		vec4 soft = mix(mix(abs(a), abs(b), f.x), mix(abs(c), abs(d), f.x), f.y);
		return vec4(soft.x, near.y, soft.z * sign(near.z), soft.w);
	}
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = NORMAL;
}

void fragment() {
	vec2 w = v_world.xz;
	vec4 ways = texture(map, ((w + reach) / (2.0 * reach) * (cells - 1.0) + 0.5) / cells);
	vec4 on = street_at(w);
	float across = on.x;
	float along = on.y;
	float street = abs(across) - half_street;
	float slabs = on.z;
	float bank = ways.b;
	float slope = 1.0 - normalize(v_up).y;
	float inland = smoothstep(0.0, 9.0, reach - max(abs(w.x), abs(w.y)));
	float broad = noise(w * 0.13 + 7.0);
	float patchy = noise(w * 0.55);
	float fine = noise(w * 3.1);
	float width = fwidth(w.x) + fwidth(w.y);

	// Lawn: two scales against each other hide the repeat; the mower leaves soft light and dark bands.
	vec2 uv1 = w * 0.62;
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w * 0.27;
	float swap = smoothstep(0.35, 0.65, noise(w * 0.8 + 3.0));
	vec3 lawn = mix(texture(meadow_albedo, uv1).rgb, texture(meadow_albedo, uv2).rgb, swap) * vec3(0.47, 0.56, 0.36);
	lawn *= mix(vec3(0.84, 0.90, 0.84), vec3(1.14, 1.06, 0.96), broad);
	lawn *= 1.0 + 0.09 * smoothstep(-0.25, 0.25, sin(w.x * 3.14159 / 1.1));
	// Out of the town the mown lawn turns into the meadow the far land goes on with.
	float town = inland * smoothstep(16.0, 7.0, street);
	vec3 uvm = vec3(w * 0.42, 0.0);
	vec3 wild = mix(texture(meadow_albedo, uvm.xy).rgb, texture(meadow_albedo, mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w * 0.17).rgb, swap) * meadow_tint;
	wild *= mix(vec3(0.72, 0.80, 0.70), vec3(1.22, 1.10, 0.86), noise(w * 0.11 + 7.0));
	wild *= mix(vec3(1.0), vec3(0.72, 0.88, 0.72), inland);
	lawn = mix(wild, lawn, town);
	vec3 lawn_n = mix(texture(meadow_normal, uv1).rgb, texture(meadow_normal, uv2).rgb, swap);
	vec3 lawn_o = texture(meadow_orm, uv1).rgb;

	// Slabs: every stone has a tone of its own, a few are newer; dirt gathers in patches.
	bool beside = street < 1.32;
	vec2 uv3 = (beside ? vec2(along, across) : w) / SLAB_TILE;
	float row = floor(uv3.y * 6.0);
	float shift = mod(row, 2.0) < 0.5 ? 0.5 : 0.0;
	float stone = hash(vec2(floor(uv3.x * 3.0 + shift), row) + 31.0);
	vec3 slab = texture(paving_albedo, uv3).rgb * mix(vec3(0.62, 0.66, 0.70), vec3(1.0, 0.98, 0.92), stone);
	slab *= mix(0.80, 1.06, smoothstep(0.1, 0.75, patchy * 0.7 + broad * 0.3));
	slab *= mix(1.0, 0.80, smoothstep(-0.30, 0.0, slabs) * (0.5 + fine * 0.5));
	// The quay is laid with granite setts in rows, each a little proud of its joints.
	vec2 sett = w / vec2(0.30, 0.19);
	sett.x += 0.5 * mod(floor(sett.y), 2.0) + 0.2 * hash(vec2(3.0, floor(sett.y)));
	vec2 sit = abs(fract(sett) - 0.5) * vec2(0.30, 0.19);
	float gap = min(0.15 - sit.x, 0.095 - sit.y);
	float laid = step(1.32, street) * step(150.0, texelFetch(street_map, ivec2(floor((w + reach) / (2.0 * reach) * (cells - 1.0) + 0.5)), 0).a);
	float seen = clamp(1.4 - width * 14.0, 0.0, 1.0);
	float joint = mix(0.85, smoothstep(0.004, 0.022, gap + (fine - 0.5) * 0.012), seen);
	vec3 granite = texture(asphalt_albedo, w * 0.9).rgb * 2.1 * mix(vec3(0.78, 0.80, 0.84), vec3(1.16, 1.10, 1.02), hash(floor(sett) + 17.0));
	granite *= mix(0.42, 1.0, joint) * mix(0.82, 1.08, broad);
	slab = mix(slab, granite, laid);
	vec3 slab_n = texture(paving_normal, uv3).rgb;
	vec3 slab_o = texture(paving_orm, uv3).rgb;

	// Asphalt: worn pale where wheels run, dark in the gutters, with old repairs.
	vec2 uv4 = w * 0.40;
	vec3 tar = texture(asphalt_albedo, uv4).rgb;
	float wheel = abs(abs(across) - 1.25) - 0.75;
	tar *= mix(0.86, 1.10, smoothstep(0.35, -0.35, abs(wheel)) * 0.6 + broad * 0.4);
	tar *= mix(0.62, 1.0, smoothstep(0.0, 0.45, -street + (fine - 0.5) * 0.25));
	vec2 plot = floor(vec2(along / 5.3, across / 2.1));
	vec2 inside = abs(fract(vec2(along / 5.3, across / 2.1)) - 0.5) * vec2(5.3, 2.1);
	float repair = step(0.82, hash(plot + 60.0)) * step(inside.x, 1.1) * step(inside.y, 0.6);
	tar *= mix(1.0, 0.70, repair);
	// Lines: broken white in the middle, double yellow along the kerbs; feet and wheels rub them thin.
	float corner = on.w - 6.0;
	float rubbed = smoothstep(0.16, 0.42, fine * 0.55 + texture(asphalt_orm, uv4 * 2.0).g * 0.45 - 0.12 + patchy * 0.15);
	float middle = smoothstep(0.06 + width, 0.06, abs(across)) * step(fract(along / 4.0), 0.5) * step(0.0, corner);
	float edge = min(abs(-street - 0.30), abs(-street - 0.46));
	float yellow = smoothstep(0.035 + width, 0.035, edge) * step(0.0, corner);
	tar = mix(tar, vec3(0.62, 0.61, 0.57), middle * rubbed * 0.7);
	tar = mix(tar, vec3(0.62, 0.40, 0.04), yellow * rubbed * 0.85);
	// White stripes where he crosses; iron covers over the drains.
	float zebra = 0.0;
	for (int i = 0; i < 3; i++) {
		zebra = max(zebra, step(abs(along - crossings[i].z), 1.5) * step(distance(w, crossings[i].xy), 5.0));
	}
	zebra *= smoothstep(0.25 + width, 0.25, abs(fract(across + 0.5) - 0.5)) * smoothstep(0.0, 0.1, -street - 0.15);
	tar = mix(tar, vec3(0.70, 0.69, 0.65), zebra * mix(0.55, 1.0, rubbed));
	float every = floor(along / 17.0);
	vec2 lid = vec2(mod(along, 17.0) - 6.0 - 6.0 * hash(vec2(every, 5.0)), across - 1.15);
	float iron = smoothstep(0.31 + width, 0.31, length(lid)) * step(0.0, corner);
	float cast = step(0.5, fract(lid.x * 9.0 + 0.5)) + step(0.5, fract(lid.y * 9.0));
	tar = mix(tar, vec3(0.055, 0.052, 0.048) * (0.8 + 0.5 * mod(cast, 2.0)), iron);
	tar *= 1.0 - 0.5 * smoothstep(0.05, 0.0, abs(length(lid) - 0.33)) * step(0.0, corner);
	float paint = max(max(middle, yellow) * rubbed, zebra);
	vec3 tar_n = texture(asphalt_normal, uv4).rgb;
	vec3 tar_o = texture(asphalt_orm, uv4).rgb;

	// Gravel paths, the beach and bare rock.
	float path = min(ways.r, 1.4 - 2.1 * ways.a) + (patchy - 0.5) * 0.35 + (fine - 0.5) * 0.25;
	vec3 grit = mix(texture(dust_albedo, w * 0.36).rgb * vec3(0.92, 0.90, 0.86), texture(stones_albedo, w * 0.5).rgb, smoothstep(0.4, 0.75, patchy)) * 0.95;
	float sand = step(w.y, 5.0) * smoothstep(5.2, 3.2, bank + (patchy - 0.5) * 2.2) * smoothstep(0.16, 0.08, slope);
	vec3 beach = texture(dust_albedo, w * 0.30).rgb * mix(vec3(1.20, 1.10, 0.86), vec3(1.04, 0.95, 0.76), fine);
	beach = mix(beach, texture(stones_albedo, w * 0.55).rgb, smoothstep(0.62, 0.80, noise(w * 0.7 + 21.0)) * 0.8);
	float rock = smoothstep(0.24, 0.36, slope - 0.16 * smoothstep(-24.0, -18.0, w.y) + (patchy - 0.5) * 0.14 + (fine - 0.5) * 0.10);
	float layers = noise(vec2((w.x + w.y) * 0.5, v_world.y * 3.4)) * 0.7 + fine * 0.3;
	vec3 cliff = texture(stones_albedo, vec2(w.x + w.y, v_world.y * 1.4) * 0.30).rgb * mix(vec3(0.62, 0.56, 0.48), vec3(1.10, 1.02, 0.90), layers);
	float bare = max(max(smoothstep(0.10, -0.10, path), sand), rock);
	vec3 earth = mix(mix(grit, beach, sand), cliff, rock);
	earth *= mix(1.0, 0.55, smoothstep(0.8, 0.0, bank + (fine - 0.5) * 0.4));
	lawn = mix(lawn, earth, bare);
	lawn_n = mix(lawn_n, texture(dust_normal, w * 0.36).rgb, bare);
	float turf = smoothstep(-0.03, 0.05, slabs + (fine - 0.5) * 0.07);
	float road = smoothstep(0.02, -0.02, street);
	// The soil a spade cuts along the paving.
	float seam = exp(-pow((slabs - 0.03) / 0.05, 2.0)) * (1.0 - road) * (1.0 - bare);
	vec3 orm = mix(mix(slab_o, lawn_o, turf), tar_o, road);
	ALBEDO = mix(mix(slab, lawn, turf), tar, road) * (1.0 - 0.45 * seam);
	NORMAL_MAP = mix(mix(slab_n, lawn_n, turf), tar_n, road);
	NORMAL_MAP_DEPTH = mix(mix(1.3, 0.7, turf), 1.0, road);
	AO = orm.r;
	ROUGHNESS = clamp(mix(orm.g, 0.6, paint * road), 0.5, 1.0);
	SPECULAR = 0.35;
}
